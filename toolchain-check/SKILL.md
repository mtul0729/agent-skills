---
name: toolchain-check
description: "Use when checking whether the tools a task needs are available in the current environment: resolve each command on PATH, verify it runs, compare versions when a constraint is given, and report missing, broken, or unverified tools. Not for installing, configuring, or deciding where a tool should be declared."
---

# Toolchain Check

Check whether the tools the task needs are available and runnable. This skill
inspects the current environment; it does not install or configure anything.

## 1. Get the list

The list comes from the user, the task, a repository instruction, or a project
manifest. If no list is given, derive it from the commands the task will run
and state where each entry came from.

A general baseline is fine when it is explicit. The failure mode is an implicit
list from the agent's habits, with no owner and no reason.

## 2. Resolve and run

For each name:

- `command -v <tool>` — does it resolve, and to what path?
- `type -a <tool>` — also catches aliases, functions, and shell builtins.
- `readlink -f <path>` — resolve symlinks when the path matters.
- `<tool> --version` — does it run, and what version does it report?

Prefer `command -v` over `which`; it is POSIX and sees shell builtins. Use a
timeout for version checks; a hanging tool is not an available tool.

`scripts/probe.sh` does this in batch:

```bash
printf '%s\n' rg jq just | scripts/probe.sh
scripts/probe.sh --markdown tools.txt
```

It reports `ok`, `no-version`, `missing`, `broken`, `timeout`, and
`shell-only`. It does not decide requirements or version constraints.

## 3. Classify

| Status | Meaning |
|---|---|
| `ok` | resolves and runs |
| `missing` | no executable found on `PATH` |
| `broken` | resolves but exits non-zero |
| `timeout` | does not finish a version check |
| `no-version` | runs but prints no version |
| `shell-only` | alias, function, or builtin, not an executable |
| `wrong-version` | runs but violates a stated constraint |
| `unverified` | no safe non-interactive check; say what would verify it |

Only mark `wrong-version` when the task states a constraint. Do not guess one.

## 4. Report

Present:

1. The source of the tool list.
2. A table: tool, status, path, version, evidence.
3. Missing or broken tools, with the exact command that failed.
4. What was not checked, and why.

Do not include install commands, package recommendations, or configuration
changes. The report is the deliverable; acting on it belongs to the owner.

## Evidence rules

- A resolved path is not a working tool; run it.
- A version string is not a capability; run the command the task needs when it
  is safe to do so.
- Report the `PATH` used when a tool is missing; the command may exist outside
  the current `PATH`.
- Do not search the whole filesystem for a missing command by default.
- Do not mutate the environment to make a check pass.
