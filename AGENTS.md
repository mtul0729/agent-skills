# Repository Guidelines

Source of truth for personal agent skills. Skills only — no application code.

## Preflight

A skill is not done when `SKILL.md` validates; it is done when an agent can
load the deployed copy. Before writing the body, settle and write down three
things:

- **Channel** — where agents read the skill from, and which copy is canonical.
- **Update command** — how a change moves from this repository into that copy.
- **Verification command** — how you prove the deployed copy matches the source.

For skills in this repository the three are fixed: GitHub
`mtul0729/agent-skills` → magpie's library → each agent;
`magpie library skill update <name>` then `magpie library sync`; compare the
library hash and diff the library copy against this repository.

If a skill belongs in another repository, record its channel and both commands
in that repository before writing the body. Do not discover the delivery path
at deployment time.

## Writing freedom

The hard requirements are narrow:

- a directory named after the skill, containing `SKILL.md`;
- valid `name` and `description` front matter;
- English prose in the artifact.

Everything else is a design choice: length, headings, whether the body is steps
or reference, whether to add `references/`, `scripts/`, or `agents/`, and
whether to use a script at all. Existing skills are examples, not templates;
copy a shape only when it serves the task. A single short `SKILL.md` is a
complete skill; no skill needs to resemble an existing one.

The bar is whether the skill changes an agent's behavior on the task it
describes, not whether it matches a house style.

## Layout

- `jj-atomic-workflow/` — change-boundary decisions while working in a jj-backed repo
- `jj-local-help/` — jj command syntax, flags, keyword topics, concepts, troubleshooting
- `jj-workspaces/` — when to use a second working copy, how to avoid `@` collisions, and how to clean up
- `nix-temporary-tools/` — run a command or app for one task without installing it, and decide when to persist it
- `nixos-system-model/` — how NixOS differs from a conventional Linux system, and how to make changes survive a rebuild
- `nix-package-lookup/` — find the Nix package behind a missing command/library/file, and run it temporarily
- `nix-flake-env/` — author a project-level reproducible development environment with a Nix flake, devShells, pins, and validation
- `sync-debt/` — keep a shrinking ledger of couplings that fail silently, and turn each entry into an automated check
- `instruction-triage/` — read a human instruction as evidence: split goal, constraints, means and status claims, verify the claims, and leave values to the human
- `plan-backed-goal/` — turn a long intention into a plan-backed goal, expose boundaries and stop predicates, and run the plan without silent drift
- `repo-state-audit/` — audit how a repo externalizes agent state and write a report plus a minimal plan for approval
- `work-queue/` — run an offline file-backed backlog in a repo with no forge: one file per item, owner-curated, no runner
- `upstream-source/` — read an installed tool's upstream source at the version actually running, with a pinned commit and citable lines
- `toolchain-check/` — inventory the agent's habitual tools, check whether they resolve and run, and write a handoff report so new projects do not silently fall back to weaker tools

Grouping is by topic, not by agent: a skill lives here because it belongs to a subject
area (jujutsu, nix), never because it targets a particular client.

The dividing line is transferable method versus one program's API surface. A skill that is
the manual for a single tool belongs in that tool's repository, where a renamed flag and the
skill edit land in the same commit — `cosmic-desktop-ops` lives in `cosmic-desktop-mcp` for
exactly that reason. What belongs here is knowledge that outlives any one binary.

Each skill is a directory named after it and holding `SKILL.md`. The
`description` in front matter is what agents match on — keep it accurate and
trigger-oriented.

Write skills in **English**. They are read by models that reason in English and are
shared publicly; mixing languages inside one file costs tokens and invites drift.
Conversation with the user stays Chinese, the artifacts do not.

## Source of truth

- Edit skills here. This repository is the only place they are authored.
- Never edit deployed copies directly: `~/.agents/skills/`, `~/.config/magpie/library/skills/`,
  `~/.workbuddy/skills/`, `~/.codex/skills/`. Those are user-managed installs and are
  overwritten on the next sync.

## Publishing a skill change

The data flow is: this repository → GitHub → magpie's library → each agent.
`magpie library sync` only performs the last hop; it does not fetch GitHub or
refresh the library copy.

After committing and pushing a skill change:

```bash
magpie library skill update <name>   # fetch the pushed revision into the library
magpie library sync                  # write the library copy into the agents
```

With `autoUpdateSkills` enabled, the update may already have happened after the
push; `skill update` is still the deterministic step. Verify before reporting
success:

```bash
jq '.skills[] | select(.name=="<name>") | {hash, commit}' ~/.config/magpie/library.json
readlink -f ~/.codex/skills/<name>
diff -r <repo>/<name> ~/.config/magpie/library/skills/<name>
```

If only the library copy was edited by hand, `sync` is enough. If the source
repository changed, `skill update` is required. Do not report a change as
deployed until the library copy matches the repository and the agent path
resolves to it.

## Cross-agent compatibility

Skills here are deployed to more than one agent. Treat `SKILL.md` as the shared
contract: keep its instructions and `name` / `description` usable by every
client, and put client-specific metadata or invocation policy in that client's
supported location. Do not assume a field understood by one agent has meaning
in another.

In particular, Codex reads UI metadata and invocation policy from
`agents/openai.yaml`, while Claude Code reads invocation controls such as
`disable-model-invocation` from `SKILL.md` frontmatter. A skill that must be
user-invoked across agents needs both:

```yaml
# Claude Code, SKILL.md frontmatter
disable-model-invocation: true
```

```yaml
# Codex, agents/openai.yaml
policy:
  allow_implicit_invocation: false
```

Default to model invocation unless the skill is genuinely useful only when the
human asks for it.

Upstream specifications, when checking whether a field or front matter rule
exists and what it means:

- Agent Skills format: <https://agentskills.io/specification>
- Codex skills: <https://developers.openai.com/codex/skills>
- Codex skill authoring: <https://developers.openai.com/codex/skills/create-skill>
- Claude Code skills: <https://code.claude.com/docs/en/skills>

## Commit Guidelines

- Subject: `<topic>: <summary>`, for example `skills: document track-editing`. Topics in use:
  `skills`, `docs`, `agents`. Do not use Conventional Commits.
- Include rationale in commit messages, not just what changed. One coherent intent per commit.
- Author: `myul <hdx0729@gmail.com>`.

## Version Control Workflow

- Use plain `git`. Inspect with `git status` and `git diff` before committing, keep
  one coherent intent per commit, and never rewrite a pushed branch without
  `--force-with-lease`.
- Do not initialize or drive a repository with jj. The `jj-*` skills are kept for
  repositories already managed that way; they are not the default workflow.
