#!/usr/bin/env bash
# Extract shell commands the agent actually ran, from its own session logs.
#
# Usage:
#   agent-habits.sh [--days N] [--limit N] [--folder PATH] [--agent NAME]
#                   [--failures]
#
# Reads sessions through `magpie sessions`, keeps shell tool calls, and prints
# a heuristic first-token count with a sample command and the sessions that
# used it. The count is a candidate generator: open the cited session before
# treating a row as a habit.
#
# This reads agent session logs, not the owner's interactive shell history.
# Commands the owner typed into fish, bash, or zsh are not agent evidence.
#
# `--failures` also searches recent sessions for "command not found" and
# "exit code 127". A hit is a stronger gap signal than a frequency count.

set -u

days=30
limit=40
folder=""
agent=""
failures=0

while (($#)); do
  case "$1" in
    --days)
      days=${2:-}
      shift 2
      ;;
    --limit)
      limit=${2:-}
      shift 2
      ;;
    --folder)
      folder=${2:-}
      shift 2
      ;;
    --agent)
      agent=${2:-}
      shift 2
      ;;
    --failures)
      failures=1
      shift
      ;;
    -h|--help)
      sed -n '2,20p' "$0"
      exit 0
      ;;
    *)
      printf 'agent-habits.sh: unknown option: %s\n' "$1" >&2
      exit 2
      ;;
  esac
done

if ! command -v magpie >/dev/null 2>&1; then
  printf 'agent-habits.sh: magpie is not on PATH\n' >&2
  exit 1
fi
if ! command -v jq >/dev/null 2>&1; then
  printf 'agent-habits.sh: jq is not on PATH\n' >&2
  exit 1
fi

session_args=(--json --limit "$limit")
[ -n "$folder" ] && session_args+=(--folder "$folder")

sessions=$(magpie sessions "${session_args[@]}" 2>/dev/null) || {
  printf 'agent-habits.sh: magpie sessions failed\n' >&2
  exit 1
}

cutoff=$(jq -rn --argjson days "$days" \
  'now - ($days * 86400) | strftime("%Y-%m-%dT%H:%M:%SZ")')

ids=$(jq -r --arg agent "$agent" --arg cutoff "$cutoff" '
  .[]
  | select($agent == "" or .agent == $agent)
  | select($cutoff == "" or .last >= $cutoff)
  | "\(.agent):\(.id)"
' <<<"$sessions")

if [ -z "$ids" ]; then
  printf 'agent-habits.sh: no sessions matched (days=%s, limit=%s%s%s)\n' \
    "$days" "$limit" "${folder:+, folder=$folder}" "${agent:+, agent=$agent}" >&2
  exit 1
fi

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

while IFS= read -r id; do
  [ -z "$id" ] && continue
  magpie sessions show "$id" --json --max-chars 100000 2>/dev/null \
    | jq -r --arg id "$id" '
        .transcript.parts[]
        | select(.kind == "tool_use")
        | select(.name | test("^(exec_command|Bash|bash|shell|run_command|terminal)$"))
        | (.text | fromjson? // .text) as $t
        | ($t.cmd // $t.command // $t.script
           // (if ($t | type) == "string" then $t else empty end)) as $c
        | select($c != null and $c != "")
        | [$id, .name, ($c | gsub("[\\n\\r\\t]+"; " "))] | @tsv
      ' >>"$tmp" 2>/dev/null || true
done <<<"$ids"

if [ ! -s "$tmp" ]; then
  printf 'agent-habits.sh: no shell tool calls found in %s session(s)\n' \
    "$(wc -l <<<"$ids")" >&2
  exit 1
fi

awk -F '\t' '
function trim(s) {
  sub(/^[ \t]+/, "", s)
  sub(/[ \t]+$/, "", s)
  return s
}

function strip_wrappers(s,    p) {
  # Leading variable assignments.
  while (match(s, /^[A-Za-z_][A-Za-z0-9_]*=("[^"]*"|'\''[^'\'']*'\''|[^ \t$()]*)[ \t]+/)) {
    s = substr(s, RLENGTH + 1)
  }
  # env [OPTIONS] [ASSIGNMENTS] COMMAND
  if (match(s, /^env([ \t]+-[^ \t]+)*([ \t]+[A-Za-z_][A-Za-z0-9_]*=[^ \t]*)*[ \t]+/)) {
    s = substr(s, RLENGTH + 1)
  }
  # timeout [OPTIONS] DURATION COMMAND
  if (match(s, /^timeout([ \t]+-[^ \t]+)*[ \t]+[0-9.]+[smhd]?[ \t]+/)) {
    s = substr(s, RLENGTH + 1)
  }
  # sudo, run0, and similar prefixes.
  while (match(s, /^(sudo|run0|command|exec|builtin|nohup|nice|ionice|stdbuf)[ \t]+/)) {
    s = substr(s, RLENGTH + 1)
  }
  # nix shell/run ... -c COMMAND
  if (match(s, /^nix[ \t]+(shell|run)[^ \t]*[^\n]*[ \t]-c[ \t]+/)) {
    s = substr(s, RLENGTH + 1)
  }
  # xargs [OPTIONS] COMMAND
  if (match(s, /^xargs([ \t]+-[^ \t]+)*[ \t]+/)) {
    p = substr(s, RLENGTH + 1)
    if (p !~ /^[ \t]*$/) s = p
  }
  return trim(s)
}

function split_unquoted(s, out,    i, n, c, q, start) {
  n = 0
  q = ""
  start = 1
  for (i = 1; i <= length(s); i++) {
    c = substr(s, i, 1)
    if (q == "") {
      if (c == "\\") { i++; continue }
      if (c == "\047" || c == "\"") { q = c; continue }
      if (c == ";" || c == "&" || (c == "|" && substr(s, i + 1, 1) ~ /[|&]/)) {
        out[++n] = substr(s, start, i - start)
        while (i < length(s) && substr(s, i + 1, 1) ~ /[;&|]/) i++
        start = i + 1
      }
    } else if (c == "\\" && q == "\"") {
      i++
    } else if (c == q) {
      q = ""
    }
  }
  out[++n] = substr(s, start)
  return n
}

function first_command(s,    n, parts, i, seg, tok) {
  sub(/\n.*/, "", s)
  n = split_unquoted(s, parts)
  for (i = 1; i <= n; i++) {
    seg = strip_wrappers(trim(parts[i]))
    sub(/^[({!]+[ \t]*/, "", seg)
    if (seg ~ /^(for|if|while|until|case|function|select|coproc|do|then|else|elif|fi|done)[ \t(]/) return ""
    tok = seg
    sub(/[ \t].*/, "", tok)
    gsub(/^["\047`]+|["\047`]+$/, "", tok)
    sub(/^.*\//, "", tok)
    if (tok == "") continue
    if (tok ~ /^-/) continue
    if (tok ~ /^(cd|echo|printf|set|export|unset|source|\.|read|local|return|exit|test|true|false|:|sleep|wait|trap|eval|exec|command|type|hash|umask|ulimit|pwd|shift|getopts|time|bash|sh|zsh|fish|nu|xargs|\||\[|\]|\[\[|\]\]|\{|\}|\(|\)|!)$/) continue
    if (tok ~ /[=$()]/) continue
    return tok
  }
  return ""
}

BEGIN {
  FS = "\t"
}
{
  id = $1
  cmd = $3
  tok = first_command(cmd)
  if (tok == "") next
  count[tok]++
  if (!(tok in sample)) sample[tok] = cmd
  if (index(" " seen[tok] " ", " " id " ") == 0) {
    seen[tok] = seen[tok] (seen[tok] == "" ? "" : ", ") id
    nses[tok]++
  }
}
END {
  for (t in count) {
    s = sample[t]
    if (length(s) > 120) s = substr(s, 1, 117) "..."
    printf "%d\t%s\t%s\t%s\n", count[t], t, s, seen[t]
  }
}
' "$tmp" \
| {
  printf '| Count | Command | Example | Sessions |\n'
  printf '|---|---|---|---|\n'
  sort -t $'\t' -k1,1nr \
    | awk -F '\t' '{
        n = split($4, ids, ", ")
        shown = ids[1]
        for (i = 2; i <= n && i <= 2; i++) shown = shown ", " ids[i]
        if (n > 2) shown = shown ", +" (n - 2) " more"
        printf "| %s | `%s` | `%s` | %s |\n", $1, $2, $3, shown
      }'
}

if ((failures)); then
  printf '\n## Attempted but missing\n'
  printf '| Signal | Session | Folder | Context |\n'
  printf '|---|---|---|---|\n'
  for signal in "command not found" "exit code 127"; do
    magpie sessions search "$signal" --days "$days" --limit "$limit" --json 2>/dev/null \
      | jq -r --arg signal "$signal" '
          .hits[]
          | select(
              if $signal == "command not found" then
                ((.hit.before + .hit.match + .hit.after)
                  | test("(^|\\n)[^\\n]*(bash|sh|zsh|fish|dash|ksh): ((line [0-9]+: )?[^\\n]*: )?command not found"))
              else
                ((.hit.before + .hit.match + .hit.after)
                  | test("(^|\\n)(Process exited with code 127|exit status 127)"))
              end
            )
          | [ $signal,
              (.session.agent + ":" + .session.id),
              .session.cwd,
              ((.hit.before + .hit.match + .hit.after) | gsub("\\|"; "\\|") | gsub("[\\n\\r\\t]+"; " "))
            ]
          | @tsv
        ' \
      | awk -F '\t' '{
          printf "| %s | `%s` | `%s` | %s |\n", $1, $2, $3, $4
        }'
  done
fi
