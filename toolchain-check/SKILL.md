---
name: toolchain-check
description: "Use when auditing system-level tools on a new machine, rebuilt host, or unfamiliar environment: read the declared baseline, compare it with what is actually installed, classify missing, wrong-version, broken, and unmanaged tools, and report the gaps. Not for installing, configuring, or resolving task-level tool needs."
---

# Toolchain Check

Audit the system against an explicit tool baseline and report the difference.
This skill reads and checks; it does not install, edit configuration, or choose
a provisioning mechanism.

## 1. Separate the scopes

- **System** — available to all users and services; declared in the system
  configuration.
- **User** — interactive convenience for one account; declared in a user
  configuration.
- **Project** — build, test, or runtime dependency of one repository; devShell,
  container, virtualenv, or temporary tool.

A tool needed by only one project is not a system tool. Report it as project
scope; do not treat it as a system gap.

## 2. Find the declared baseline

- **NixOS** — `environment.systemPackages` in the flake, plus the declared
  user-package mechanism if present: Home Manager `home.packages` or
  `users.users.<name>.packages`.
- **Conventional Linux** — the provisioning manifest, meta-package,
  Ansible/Puppet role, or package list.
- **macOS** — `Brewfile` or equivalent.
- **Container image** — the `Dockerfile` or devcontainer package list.

If no baseline is declared, report that; do not invent one.

## 3. Give every entry provenance

Each entry needs:

- **Why** — the service, script, operator workflow, or compatibility
  requirement that needs it.
- **Scope** — system or user.
- **Verification** — the command that proves it works, not just that the name
  resolves.
- **Version constraint**, if any.
- **Package name per platform**, when it differs.

A universal list is a valid starting point. The failure mode is an implicit
list from the agent's habits, with no owner and no reason. `rg`, `sed`, `jq`,
and similar tools enter the baseline only when a workflow, script, or project
instruction names them.

## 4. Diff declared against actual

For each entry:

- resolve the package name for this platform;
- check installed state and version;
- run the verification command;
- classify:

| Status | Meaning |
|---|---|
| `ok` | installed, runs, meets the constraint |
| `missing` | not installed |
| `wrong-version` | installed but violates a pin |
| `broken` | installed but fails to run |
| `unmanaged` | installed but not declared; report it, do not remove it |
| `not-applicable` | platform-specific and not expected here |
| `unverified` | no safe non-interactive check; state what would verify it |

If the baseline includes a service, check the unit and the intended port as
part of verification.

## 5. Report

Present:

1. System facts: OS, package manager, config path, current generation or
   package-manager state.
2. The diff table: tool, scope, declared by, installed, status, verification.
3. Findings: missing, wrong-version, broken, unmanaged, unverified.
4. What was not checked, and why.
5. Project-scope tools that were left out.

Do not include install commands, config edits, or a provisioning plan. The
report is the deliverable; acting on it belongs to the system owner.

## Evidence rules

- The baseline needs an owner and a reason per entry; "standard tools" is not a
  reason.
- Prefer the declared config over the running system, and the running system
  over assumptions.
- Distinguish "not installed" from "installed but not declared", and "missing
  tool" from "missing permission, credential, service, or network".
- Keep the report proportional to the question.

## Script

`scripts/probe.sh` checks a list of tool names and prints resolution, path, and
version. It supplies the actual-state column of the diff; it does not decide
requirements, scope, or verification.

```bash
printf '%s\n' rg jq just | scripts/probe.sh
scripts/probe.sh --markdown tools.txt
```

See `references/platforms.md` for how to read the declared baseline and
installed state on each platform.
