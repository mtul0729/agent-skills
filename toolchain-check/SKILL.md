---
name: toolchain-check
description: "Use at the start of a session in a new environment or on a new project: inventory the tools the agent actually reaches for, record how it invokes them and what it falls back to, check whether each resolves on PATH and runs, and write a Markdown report file that another agent can use to provision the gaps. Not for installing, configuring, or deciding where a tool should be declared."
---

# Toolchain Check

The failure this skill prevents is silent downgrade: an agent starts a new
project, reaches for a familiar tool, finds it missing, and quietly uses a
slower or less reliable one instead. Check the habitual toolchain before the
work starts, and report what is missing. The same failure happens when the
binary is present but the agent never learned its invocation and keeps
avoiding it.

Run it at the start of a session on a new machine, before a new project, or
when the agent adopts a new tool. This skill inspects; its only write is the
report file. It does not install or configure anything.

## 1. Inventory the habits

The source is the agent's own behavior, not a generic "standard tools" list
and not only what the project manifest happens to name. For each workflow,
answer three questions: What do I reach for first? What command do I actually
type? What do I use when it is absent?

Name the tools the agent actually reaches for, the invocation it would use,
and the fallback it would use if they were missing. Record all three; the
point is to see the preferred/fallback pair and the real command, not to ban
the traditional tool.

Ground every row in evidence: a command typed in this session, an entry in
shell history or a session log, a recipe or script in the repository, or an
explicit project instruction. Cite the observation, not the tool's reputation.
A row with no evidence is an intention, not a habit; mark it `unfamiliar` or
leave it out. Do not copy the prompt list below into the report.

Prompts: `rg` over `grep`, `fd` over `find`, `sd` over `sed`, `bat` over
`cat`, `jq`/`yq` over manual parsing, `delta` over plain `git diff`, `just`
over ad-hoc shell, `direnv` over manual exports, `uv`/`ruff` over
`pip`/`venv`, `bun`/`biome` over `npm`/`eslint`, `shellcheck`/`shfmt` over
none, `nixfmt` over none, `gh` over browser/`curl` for GitHub issues, pull
requests, and API calls (`glab` for GitLab). These are memory joggers, not
requirements. Keep the ones you actually use and add the rest.

Also record tools the agent knows are better but avoids because it is unsure
of the flags, and mark them `unfamiliar`. Exposing that gap is the point; do
not leave it out because the tool happens to be installed.

Completion: a table of workflow, preferred tool, invocation, evidence,
fallback, and why the preferred tool is preferred, including when the fallback
is the better choice. If you cannot write the invocation from memory, mark the
tool `unfamiliar`; do not invent flags. Record a version constraint when the
user or project has one.

## 2. Resolve and run

For each tool:

- `command -v <tool>` — does it resolve, and to what path?
- `type -a <tool>` — also catches aliases, functions, and shell builtins.
- `readlink -f <path>` — resolve symlinks when the path matters.
- `<tool> --version` — does it run, and what version does it report?

Prefer `command -v` over `which`; it is POSIX and sees shell builtins. Use a
timeout for version checks; a hanging tool is not an available tool.
For an `unfamiliar` tool, a bounded `--help` confirms the entry point but does
not make the agent fluent; report it as unfamiliar anyway.
For a tool whose workflow needs credentials, `--version` only proves the
binary exists. Run its non-interactive auth check, such as `gh auth status`,
and report `unauthenticated` when it fails.

`scripts/probe.sh` does this in batch:

```bash
printf '%s\n' rg fd bat jq sd just direnv uv bun | scripts/probe.sh --markdown
```

It reports `ok`, `no-version`, `missing`, `broken`, `timeout`, and
`shell-only`. It cannot detect `unfamiliar` or `unauthenticated`; check those
yourself. It does not decide requirements or version constraints.

The input file may carry the habit as a comment; the script ignores it:

```text
rg      # code search
fd      # file discovery
just    # project commands
```

## 3. Classify

| Status | Meaning |
|---|---|
| `ok` | resolves and runs |
| `missing` | no executable found on `PATH` |
| `broken` | resolves but exits non-zero |
| `timeout` | does not finish a version check |
| `no-version` | runs but prints no version |
| `shell-only` | alias, function, or builtin, not an executable |
| `unfamiliar` | resolves, but the agent cannot state the invocation it would use |
| `unauthenticated` | resolves and runs, but its required auth check fails |
| `wrong-version` | runs but violates a stated constraint |
| `unverified` | no safe non-interactive check; say what would verify it |

Only mark `wrong-version` when the user or project states a constraint. Do not
guess one. `unfamiliar` is not a defect in the tool; it is a gap in the agent
that the report must make visible.

## 4. Report contents

The report must contain:

1. Scope: date, working directory, host, OS and architecture, shell, and the
   full `PATH`.
2. The habit inventory: workflow, preferred tool, invocation, the evidence for
   the habit, fallback, why it is preferred, and when the fallback wins.
3. A status table: tool, status, path, version, evidence.
4. A gaps table: tool, status, workflow it blocks, current fallback, risk,
   version constraint, and a read-only acceptance check that proves the gap is
   closed.
5. What was not checked, and why.
6. A handoff note: the report records availability and gaps only; package
   choice and provisioning method belong to the receiving agent and the owner.

Do not include install commands, package recommendations, or configuration
changes. The report is the deliverable; provisioning belongs to the owner.
Write it so a human can see the silent substitution at a glance.

## 5. Write the report file

Write the report to the path the user names. If the user names no path, use:

```text
${XDG_STATE_HOME:-$HOME/.local/state}/toolchain-check/<slug>-<hash>.md
```

Use the project root for both `<slug>` and `<hash>`. The project root is the
Git top level when the directory is inside a work tree, otherwise the physical
working directory. Derive both parts from the same root:

```bash
root=$(git rev-parse --show-toplevel 2>/dev/null || pwd -P)
slug=$(basename "$root" | tr 'A-Z' 'a-z' \
  | sed 's/[^a-z0-9._-]/-/g; s/--*/-/g; s/^-//; s/-$//')
[ -n "$slug" ] || slug=root
hash=$(printf '%s' "$root" | sha256sum | cut -c1-8)
```

The slug is lowercased, every character outside `[a-z0-9._-]` becomes `-`,
and repeated or edge `-` are trimmed. The hash is the first 8 hex characters
of `sha256` over the root, with no trailing newline or slash. Do not
substitute another algorithm, length, or root; two runs on the same project
must produce the same filename. Existing reports keep the names they were
written with.

Start from `assets/report-template.md`, fill every section, and remove the
placeholders. Print the absolute report path in the chat. A chat summary alone
is not the deliverable; the file is what the next agent reads.

If the user explicitly asks for a chat-only answer, give the report in chat
and still offer the file path. If the report cannot be written, say so and
print the full report in chat; do not claim a file exists.

## Evidence rules

- A resolved path is not a working tool; run it.
- A version string is not a capability; run the command the workflow needs
  when it is safe to do so.
- An installed CLI is not an authenticated CLI; check credentials when the
  workflow depends on them.
- A tool whose invocation the agent cannot write is a gap even when the
  binary is present.
- A habit with no evidence is a guess; cite the observation or drop the row.
- Report the `PATH` used when a tool is missing; the command may exist outside
  the current `PATH`.
- Do not search the whole filesystem for a missing command by default.
- Do not mutate the environment to make a check pass.
- Do not copy secrets, tokens, or credential files into the report. Use the
  tool's masked auth output.
