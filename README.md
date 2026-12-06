# Agent Skills

Personal agent skills, authored here and deployed to the agents on this machine
through magpie. Each top-level directory is one skill; grouping is by topic, not
by client.

## Skills

### Jujutsu

#### `jj-atomic-workflow`

Use this skill to decide what to do with the current `@` while working:

- start by inspecting the current change with `jj status`
- keep `@` aligned with one coherent intent
- decide when to update descriptions
- decide when to start a fresh change
- decide when a mixed change should be split
- spot when boundary drift is already visible
- prefer `jj new` after completing coherent work so later edits do not pollute
  the finished change
- know that a push does not seal `@`: run `jj new` before any edit that follows a
  push, because editing `@` rewrites the published commit
- start unrelated work from `@-` when the current `@` is someone else's unfinished
  change
- handle interactive or path-based split/commit decisions carefully
- treat `jj commit` as a low-frequency convenience command rather than the center of the workflow

#### `jj-local-help`

Use this skill for runtime command, concept, and troubleshooting help:

- confirm exact `jj` command syntax
- confirm flags and subcommands
- look up keyword topics with `jj help -k <topic>`
- explain stable `jj` concepts with local help as the source of truth
- answer version-specific behavior questions from local `jj help`
- troubleshoot command usage without hardcoding unstable docs

#### `jj-workspaces`

Use this skill when work needs a second working copy in a jj repository:

- decide between a workspace and `jj new`
- avoid two agents snapshotting into the same `@`
- create, use, and remove a workspace without leaving 300 MB behind
- recover when `jj rebase` refuses to rewrite an immutable commit
- make a freshly created file visible to `nix flake`
- reclaim space with `jj util gc` instead of `git gc --prune=now`

#### Status

These skills stay available for repositories that are already managed by jj.
Agents should not introduce jj into a git repository; every repository an agent
touches uses plain git.

### Nix

#### `nix-flake-env`

Use this skill when the user explicitly wants a Nix flake to define a
project's reproducible development environment:

- decide whether a flake is the right tool, or whether `nix shell`/`nix run`
  is enough
- shape `devShells`, `packages`, `apps`, `checks`, and `formatter` without
  adding unused outputs
- pin `nixpkgs`, commit `flake.lock`, and keep inputs minimal
- write an idempotent `shellHook` and integrate with direnv and CI
- validate with `nix flake show`, `nix flake check`, and the project's real
  commands
- migrate a `shell.nix` or ad-hoc setup to `devShells`

#### `nix-temporary-tools`

Use this skill when a command, tool, or app is needed for one task:

- use `nix shell nixpkgs#pkg -c cmd` for one-off commands
- use `nix run nixpkgs#app -- args` for an app, and `--` for its arguments
- wrap pipelines in `-c bash -c '...'`
- choose between `nix shell`, `nix run`, `nix develop`, and `nix build`
- decide when to stop being temporary: `home.packages` or
  `environment.systemPackages`
- keep registry (`nixpkgs#`) and pinned flake (`.#`) package sets straight

#### `nixos-system-model`

Use this skill whenever you touch a NixOS machine or flake:

- treat the running system as a build output, not editable state
- locate the config source and the running closure before changing anything
- find the option that owns a concern with `nixos-option`,
  `man configuration.nix`, `nix eval`, or an MCP such as `mcp-nixos`
- translate traditional Linux actions (apt, `/etc` edits, `systemctl enable`,
  crontab, fstab, iptables) into module options
- understand option merging, `mkDefault` / `mkForce`, and overlays
- separate evaluation, build, activation, and generation rollback
- keep mutable state and secrets outside the Nix store
- debug from a generated unit or store path back to the module
- understand the `nix` CLI itself: installables, common subcommands, legacy
  equivalents, and which commands change state

#### `nix-package-lookup`

Use this skill when a command, library, or file is missing and you need to know
which Nix package provides it:

- locate the providing package with `nix-locate` before guessing a name
- run a command temporarily with an explicit `nix shell nixpkgs#<pkg> -c ...`
- decide when a tool should move into NixOS or Home Manager configuration instead
- avoid `nix-channel --update` workflows on this flakes + `nix-index-database` system

### Agent toolchain

#### `toolchain-check`

Use this skill before starting in a new environment or on a new project:

- inventory the tools the agent actually reaches for, how it invokes them,
  and the fallback
- check each command on `PATH` and run a version check
- classify missing, broken, timeout, shell-only, unfamiliar, unauthenticated,
  and wrong-version tools
- report the workflow, invocation, fallback, path, version, and exact failing
  command
- write the report to a stable Markdown file and return its absolute path, so
  a provisioning agent can consume it instead of scraping the chat
- do not install, configure, or recommend packages

### System design

#### `sync-debt`

Use this skill while designing a system whose parts must evolve together:

- find the places where one change requires another and nothing errors when you forget
- keep a ledger of only the couplings no automated check covers yet
- for each entry, name the check that will replace it and the artifact that unblocks that check
- write the cheap check immediately, then delete the row
- keep the ledger shrinking; its length is the number of unguarded couplings
- recognize the patterns: producer/consumer, one rule in two implementations,
  chained invariants, one fact in several documents, serialized state formats

### Agent collaboration

#### `instruction-triage`

Use this skill before acting on a complex or ambiguous human instruction:

- split the message into goal, hard constraint, proposed means, and status claim
- verify status claims in the environment instead of accepting them
- never use tool evidence to overrule a value preference
- act at the cheapest reversible layer; confirm only irreversible or expensive steps
- treat review feedback by what it changes: behaviour, form, or design
- restate the goal and the verified fact in one line before editing

### Planning

#### `plan-backed-goal`

Use this skill when a long intention needs to become a goal and a plan:

- elicit the owner-only decisions and the evidence before writing a goal
- write a plan that is a decision set, not a step list
- point the goal at the plan instead of narrowing it to a phase
- expose hard, contract, product, evidence, and scope boundaries on task cards
- pre-authorize small rulings and name the stops that need the owner
- run task cards with fresh evidence, a deviation ledger, and a revision protocol
- keep the working set bounded so long plans do not collapse into context thrash

### Repository state

#### `repo-state-audit`

Use this skill when a repository's agent state has drifted or a fresh session
cannot resume cheaply:

- audit contract, environment, task, handoff, and evidence state as separate kinds
- trace a fresh resume through `AGENTS.md` and record the first dead end
- write a report and a minimal, itemized plan outside the repository
- stop for approval, then apply only the approved items
- keep task state small and high-churn, and link evidence instead of copying it
- do not add a CLI, hook, or daemon to enforce state

### Work queue

#### `work-queue`

Use this skill when a repository with no forge needs a backlog that survives
across sessions:

- keep one Markdown file per item, numbered in priority order
- hold three front-matter fields: `id`, `status`, and `updated`
- append to the log instead of rewriting it
- add a claim directory only when two sessions drain at once
- let only the owner, or work the owner named, create items
- stop when the queue is empty instead of inventing work
- do not add a runner, daemon, database, or CLI

### Source reading

#### `upstream-source`

Use this skill when a question depends on how an installed tool actually behaves:

- resolve the installed version to an upstream commit before reading
- locate candidate paths with `gh search code`, then verify them at that commit
- read one file with `gh api` and the raw media type
- fetch several blobs in one GraphQL query
- use a blobless sparse clone for cross-file `rg` or control flow
- cite `owner/repo@commit:path:line`, never `main`
- treat binary strings as leads, not proof of control flow

## Recommended Use

- Use plain `git` for version control: inspect with `git status` and `git diff`
  before editing, keep one coherent intent per commit, and use
  `--force-with-lease` for any rewrite of a published branch.
- Use `nix-temporary-tools` when a command is needed for one task; it keeps
  one-off tools out of the system config.
- Use `nixos-system-model` before changing a NixOS machine, so traditional
  Linux reflexes are translated into options and a rebuild.
- Use `nix-package-lookup` for command-not-found and package-provision questions.
- Use `nix-flake-env` when a project should get a reproducible `devShell` from
  a Nix flake, rather than installing its tools globally.
- Use `toolchain-check` before starting in a new environment, so the agent's
  habitual tools are available instead of silently falling back to weaker ones.
- Use `sync-debt` when a change spans schema, code, prompts, or docs, so silent
  drift becomes a check instead of a review habit.
- Use `instruction-triage` before a complex or high-cost request, when the
  user's premise may be stale, or when review feedback is ambiguous.
- Use `plan-backed-goal` before setting a goal for multi-phase work, or when a
  long plan starts drifting, stalling, or losing its decisions.
- Use `repo-state-audit` when sessions keep rediscovering context, or when a
  repository has no durable task or handoff state.
- Use `work-queue` when a private or local-only repository needs a backlog
  agents can pick up, and there is no issue tracker to point at.
- Use `upstream-source` before answering from docs or binary strings when the
  exact installed version matters.

## Recommended AGENTS.md Guidance

For version control, a repository `AGENTS.md` needs one line:

```markdown
Use plain git. Make one coherent commit per intent, put the rationale in the body, and use `--force-with-lease` when rewriting a branch you have already pushed.
```

For NixOS repositories, point agents at `nixos-system-model` before they
change packages, services, users, networking, boot, or generated files:

```markdown
When changing a NixOS system, use the `nixos-system-model` skill: the config is the source of truth, generated files and units are outputs, and a change is not done until it is in a module and the new generation is verified.
```

## Portability Note

These skills provide general-purpose guidance, not a complete repository policy.
Repository `AGENTS.md` files and local contributor policies should override
skill defaults where they conflict.
