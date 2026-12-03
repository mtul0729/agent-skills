#!/usr/bin/env bash
# Probe tool availability without deciding whether a tool is required.
#
# Usage:
#   probe.sh [--markdown] [file ...]
#
# Reads one tool name per line from the files, or from stdin. Blank lines and
# '#' comments are ignored. Prints: tool, status, path, version.
#
# Status values: ok, no-version, missing, broken, timeout, shell-only.
# The script checks resolution and `--version`; it does not check version
# constraints or capabilities.

set -u

markdown=0
files=()

while (($#)); do
  case "$1" in
    --markdown)
      markdown=1
      shift
      ;;
    -h|--help)
      sed -n '2,13p' "$0"
      exit 0
      ;;
    --)
      shift
      files+=("$@")
      break
      ;;
    -*)
      printf 'probe.sh: unknown option: %s\n' "$1" >&2
      exit 2
      ;;
    *)
      files+=("$1")
      shift
      ;;
  esac
done

if ((${#files[@]})); then
  input=$(cat -- "${files[@]}")
else
  input=$(cat)
fi

have_timeout=0
command -v timeout >/dev/null 2>&1 && have_timeout=1

row() {
  if ((markdown)); then
    printf '| %s | %s | %s | %s |\n' "$1" "$2" "$3" "$4"
  else
    printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4"
  fi
}

if ((markdown)); then
  printf '| Tool | Status | Path | Version |\n'
  printf '|---|---|---|---|\n'
else
  printf 'tool\tstatus\tpath\tversion\n'
fi

while IFS= read -r line || [ -n "$line" ]; do
  line=${line%%#*}
  line=${line#"${line%%[![:space:]]*}"}
  line=${line%"${line##*[![:space:]]}"}
  [ -z "$line" ] && continue

  tool=$line
  path=$(command -v "$tool" 2>/dev/null || true)

  if [ -z "$path" ]; then
    row "$tool" missing "" ""
    continue
  fi

  case "$path" in
    /*) ;;
    *)
      path=${path%%$'\n'*}
      row "$tool" shell-only "$path" ""
      continue
      ;;
  esac

  resolved=$path
  if command -v readlink >/dev/null 2>&1; then
    resolved=$(readlink -f -- "$path" 2>/dev/null || printf '%s' "$path")
  fi

  if ((have_timeout)); then
    version=$(timeout 5 "$tool" --version 2>&1)
    rc=$?
  else
    version=$("$tool" --version 2>&1)
    rc=$?
  fi
  version=${version%%$'\n'*}
  version=${version//$'\t'/ }

  if [ "$rc" -eq 124 ]; then
    row "$tool" timeout "$resolved" "$version"
  elif [ "$rc" -ne 0 ]; then
    row "$tool" broken "$resolved" "$version"
  elif [ -z "$version" ]; then
    row "$tool" no-version "$resolved" ""
  else
    row "$tool" ok "$resolved" "$version"
  fi
done <<< "$input"
