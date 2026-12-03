---
name: toolchain-check
description: "Use when provisioning or auditing system-level tools on a new machine, rebuilt host, or unfamiliar environment: read the declared baseline, compare it with what is actually installed, classify missing, wrong-version, broken, and unmanaged tools, and produce an idempotent install-and-verify plan through the system's native package mechanism. Not for task-level tool resolution, project build dependencies, or one-off tool execution."
---

# Toolchain Check

Bring the system to an explicit, reviewable baseline of system-level tools, and
prove it. This is provisioning, not a project environment check.

## 1. Separate the scopes

Three scopes; only the first two belong here:

- **System** — available to all users and services, survives reboot, installed
  through the system package manager or declarative config.
- **User** — interactive convenience for one account; Home Manager or the user
  package manager.
- **Project** — build, test, or runtime dependency of one repository; devShell,
  container, virtualenv, `bunx`/`uvx`, or a temporary `nix shell`.

A tool needed by only one project is not a system tool. Installing it
system-wide couples unrelated projects and hides the dependency.

Task-level tool resolution is a different problem: finding which package
provides a command, or running a tool once without installing it, does not
belong here. This skill decides only what belongs in the persistent system
baseline.

## 2. Find the declared baseline

The baseline must be explicit and reviewable. It is not "tools the agent
commonly uses."

- **NixOS** — `environment.systemPackages` in the flake, plus the declared
  user-package mechanism if the system has one: Home Manager `home.packages`
  or `users.users.<name>.packages`. The config is the source of truth; the
  running system is a build output. Inspect both.
- **Conventional Linux** — the repository's provisioning manifest, meta-package,
  Ansible/Puppet role, or package list. If none exists, propose one.
- **macOS** — `Brewfile` or equivalent.
- **Container image** — the `Dockerfile` or devcontainer package list.

If the baseline does not exist, the first deliverable is a proposed baseline
with provenance, not an install command.

## 3. Give every entry provenance

Each entry needs:

- **Why** — the service, script, operator workflow, or compatibility
  requirement that needs it.
- **Scope** — system or user.
- **Verification** — the command that proves it works, not just that the name
  resolves.
- **Version constraint**, if any.
- **Package name per platform**, when it differs.

A universal list is a valid starting point for system provisioning. The failure
mode is an *implicit* list from the model's habits, with no owner and no
reason. Make the list explicit, versioned, and reviewable.

The agent's own habits are not provenance. `rg`, `sed`, `jq`, and similar tools
enter the baseline only when a workflow, script, or project instruction names
them; otherwise they are an implementation choice for a task.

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
| `unmanaged` | installed but not declared; decide whether to adopt or leave it |
| `not-applicable` | platform-specific and not expected here |
| `unverified` | no safe non-interactive check; state what would verify it |

Also check the system-level edges: services enabled, ports opened, units
running, and whether a reboot or reload is required.

## 5. Choose the mechanism

Prefer declarative and idempotent:

- **NixOS** — edit the config, then build and switch through the repository's
  documented task when it has one. Do not use imperative installs that vanish
  on the next rebuild.
- **Conventional Linux** — the provisioning manifest or package manager; honor
  version pins and lockfiles.
- **User scope** — Home Manager, a per-user package declaration, or the user
  package manager.
- **Temporary** — `nix shell`, `bunx`, `uvx`; do not persist.

Privilege and safety:

- Consolidate privileged commands into one call.
- Dry-run first: `nixos-rebuild dry-build`, the package manager's `--dry-run`,
  or an explicit diff.
- Before a bulk or production change, establish and test the rollback path on
  non-production data: snapshot → change → restore → verify. An untested
  rollback is not a rollback.
- Keep exposure minimal: do not install or enable a daemon that opens a port
  unless the baseline requires it.

## 6. Plan, approve, apply

Present:

1. System facts: OS, package manager, config path, current generation or
   package-manager state.
2. The diff table: tool, scope, declared by, installed, status, verification.
3. Exact changes: files to edit or commands to run.
4. Side effects: services, ports, reboot or reload, download or closure size
   when relevant.
5. Rollback: the exact command or generation to return to.
6. What will not be installed, and why.

Do not mutate a shared or production system before the plan is approved. The
plan is the approval artifact; checking does not include installing.

## 7. Apply and verify

After applying:

- re-run the diff; every `missing` or `wrong-version` is resolved or explicitly
  waived;
- run each verification command;
- confirm the running system matches the declared config (NixOS: current
  generation; conventional: package-manager state);
- confirm services are healthy and ports are as intended;
- report installed, skipped, failed, and residual gaps, with the rollback
  command.

A package-manager exit code is not verification. A successful build is not
activation. An activation is not a working service.

## Evidence rules

- The baseline needs an owner and a reason per entry; "standard tools" is not a
  reason.
- Prefer the declared config over the running system, and the running system
  over assumptions.
- Distinguish "not installed" from "installed but not declared", and "missing
  tool" from "missing permission, credential, service, or network".
- Do not remove `unmanaged` tools as part of provisioning; removal is a separate
  decision with its own rollback.
- Keep the report proportional to the change.

## Script

`scripts/probe.sh` checks a list of tool names and prints resolution, path, and
version. It supplies the actual-state column of the diff; it does not decide
requirements, scope, or verification.

```bash
printf '%s\n' rg jq just | scripts/probe.sh
scripts/probe.sh --markdown tools.txt
```

See `references/platforms.md` for package-manager and config-path details.
