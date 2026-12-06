---
name: repo-state-audit
description: "Audit how a repository externalizes agent state and write a report with a minimal improvement plan for the user to approve. Use when long-running or multi-session work loses context, when sessions rediscover the same facts after compaction, or when the user asks to improve a repository's state management. Read-only by default; do not modify the target repository before approval."
---

# Repo State Audit

The failure this skill prevents is the **resume tax**: every fresh session pays
turns to rediscover the goal, the last verified step, and the next action. More
prose rarely fixes it. The fix is to give each kind of state a home with the
right churn rate, reader, and update trigger.

The discipline in one line: before continuing, write down where you are; before
stopping, write down how to resume.

Run the audit, write a report, and stop. The report proposes exact changes; the
user approves them item by item. Apply approved items in a later turn.

## Five kinds of state

| Kind | Question it answers | Typical home | Churn |
| --- | --- | --- | --- |
| Contract | What must every agent do here? | `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md` | Low |
| Environment | How do I reproduce and verify the repo? | `flake.nix`, `package.json`, `Makefile`, `.agents/setup`, `.agents/resume` | Medium |
| Task | Where does the current work stand? | an issue, a plan, one untracked scratch file | High |
| Handoff | What does the next session need at a context boundary? | `docs/handoff/`, a temporary handoff file | Episodic |
| Evidence | What proves a claim, and what was decided? | tests, CI, ADRs, `LESSONS.md` | Append-only |

Most state failures are category errors: a task log inside `AGENTS.md`, a rule
inside a handoff, a handoff copied into a plan. The reader and update trigger
differ, so one copy goes stale.

A contract file is a router, not a store: one short section per topic, each
pointing at the artifact that holds the detail. A client-specific entry file
imports it (`CLAUDE.md` containing `@AGENTS.md`) instead of restating it.

`.agents/` (plural) is where executable environment hooks live, not where state
goes. The magpie repository keeps `.agents/setup` to rebuild the toolchain and
`.agents/resume` to confirm it survived the wake, and no task or handoff file
there. `.agent/` (singular) has no such convention behind it; if a repository
has one, read what it holds and treat it as a found path, not a default.

An append-only ledger needs a promotion rule and a reviewed-through commit, or
it becomes sediment. Promote a lesson that recurs into the standards doc and
leave the entry behind as evidence.

## Audit

Work read-only. Read the repository's instruction files, docs, plans, handoff
files, state directories, CI, and the commands that prove the build. Then trace
a resume rather than trusting what the docs claim.

### 1. Inventory the state

List every file that carries one of the five kinds. For each, record its reader,
update trigger, and whether it is tracked by git. A file with no named reader or
no update trigger is a candidate for deletion, not a template.

Completion: every state-bearing file is classified, and every kind has a home
or is marked missing.

### 2. Trace a fresh resume

Start where a fresh agent starts: `AGENTS.md`, then follow its pointers. Answer
six questions using only repository artifacts:

1. What is the goal, and what test says it is done?
2. What is done?
3. What is verified, and by which command or path?
4. What is the next action?
5. What is blocked or awaiting a decision?
6. Which commands reproduce the current state?

Record the first question that has no repository answer. That dead end is the
main finding; do not fill it from this conversation.

Completion: each question is answered from a cited path, or marked missing.

### 3. Diagnose

Name one dominant failure and at most three secondary ones. Cite `path:line`
and the consequence for the next session. Use the failure catalog and severity
rubric in [references/audit.md](references/audit.md).

Do not propose a fix you cannot tie to a dead end in the trace.

If the trace succeeds, say so. A healthy repository gets a short report and a
zero-item plan; do not manufacture work.

Completion: every finding has evidence, a consequence, and a severity.

### 4. Write the report and plan

Use [assets/audit-report.md](assets/audit-report.md). Write the report outside
the target repository, by default:

```text
${TMPDIR:-/tmp}/repo-state-audit/<repo>-<YYYY-MM-DD-HHMM>.md
```

Return the absolute path. The report must contain the resume trace, the state
map, ranked findings, and an improvement plan the user can approve by item
number without further research.

When a task or handoff file is part of the plan, reproduce the proposed content
from [assets/state.md](assets/state.md) and
[assets/handoff.md](assets/handoff.md) in the report instead of creating the
files. If the user asked for a repository copy of the report, write it only to
the path they name.

Plan constraints:

- Order items by leverage and group them into at most three phases: remove
  stale state; add the pointer and the smallest file; add automation last.
- Every item names the exact file, the proposed content or diff, the cost, the
  verification, and the rollback.
- A new file must name its reader and update trigger. A new always-loaded line
  must replace or remove another line, or earn its cost explicitly.
- Prefer a pointer to an existing artifact over a copy.
- Rank by resume tax removed per line added, not by completeness.

See [references/layouts.md](references/layouts.md) for default layouts, pointer
examples, and migration order.

Completion: the user can accept or reject each item without asking what it
means.

### 5. Stop for approval

Present the report path and a short summary: the main dead end, the three
highest-leverage items, and what you recommend not changing. Ask which item
numbers to apply.

Do not edit the target repository in this turn.

## Apply an approved plan

Only after the user approves specific items:

1. Record the baseline: `git status`, the current commit, and the relevant test
   or build command.
2. Apply only the approved items. Add to existing files instead of rewriting
   them; preserve the user's wording and structure.
3. Write repository artifacts in the repository's working language. Keep the
   skill's own prose in English.
4. Re-run the fresh resume trace and the repository's verification command.
5. Report the files changed, the commands run, the result, and any item left
   undone.

If approval is partial, stop after the approved items. Do not infer approval for
the rest of the plan. Leave the changes uncommitted unless the user asks for a
commit.

## Boundaries

- The deliverable is a report and a plan; the only write in audit mode is
  outside the target repository.
- Put high-churn task state in one small file, updated after each verified
  slice. Put stable rules in the contract file. Link evidence; do not copy it.
- When the repository already has a work queue, that file is the `## Log` of the
  item in hand. Do not add a parallel status file; the handoff is a separate
  artifact for the next session.
- Keep state that contains secrets, absolute local paths, or private URLs out of
  tracked files.
- Redact secrets, tokens, and private URLs in the report; cite the file and line,
  not the value.
- Leave judgments about whether the work is worthwhile, what the goal should be,
  and which tradeoff to accept to the user.
- Add automation only after a repeated manual failure is visible in the
  repository. A CLI, hook, daemon, watcher, or scheduler is a separate project
  with its own approval.
