---
name: work-queue
description: "Set up and run an offline, file-backed work queue in a repository with no forge: one Markdown file per item, three front-matter fields, an append-only log, owner-curated. Use when a private or local-only repo needs a backlog agents can pick up across sessions, when next actions keep getting lost between sessions, or when there is no issue tracker to point at."
---

# Work Queue

The failure this prevents: next actions live in transcripts. Every session
re-decides the goal, and an agent with nothing to point at invents work instead
of stopping.

A forge issue gives three things: a stable ID, a queue any session can query,
and a claim. A repository without a forge can have all three as plain files, and
needs the third only when two sessions drain at once.

Do not add a runner, daemon, database, or CLI. A queue that needs a service is a
queue nobody drains. Scheduled execution is a separate decision with its own
trigger; a timer that fires into an untested loop only burns tokens faster.

## 1. Decide the shape

Three questions, in this order:

| Question | Default | Change the default when |
| --- | --- | --- |
| Who drains it? | One session at a time, no claim | Two or more sessions or subagents: add a claim directory |
| Tracked by git? | Tracked in a private repo | Items carry local paths or secrets: ignore the directory |
| Is there already a home? | `work/` | The repo has `docs/plans/`, `.scratch/`, or `TODO.md`: put items there |

One **backlog** per repository: one place where new work is recorded. Two
backlogs are two truths, and the next agent will read the wrong one.

That rule is about wanted work, not about files. An agent draining an item
records its progress in that item's `## Log`; at a context boundary it writes a
handoff for the next session; an investigation may leave a scratch file. None of
those is a backlog — the log describes one item, the handoff describes where a
session stopped, scratch is deleted or folded back into the two. What must not
exist is a second list of work to do.

## 2. Create

```bash
mkdir -p work
cp <skill>/assets/queue-README.md work/README.md
cp <skill>/assets/item.md work/0001-<slug>.md
```

Then add the pointer to the contract file. Two lines, not a copy of the rules:

```markdown
## Work queue

Open items live in `work/*.md`. Read `work/README.md`, take the lowest-numbered
`status: open` item, and update it before you stop. Never add an item unless the
owner asked for that work by name. If none are open, say so and stop.
```

If `CLAUDE.md` exists, point it at `AGENTS.md` rather than repeating the
pointer. Do not create a second entry file with the same content.

Completion: `rg -l '^status: open' work/*.md` lists the seed item, and
`git status` shows whether the queue is tracked.

The seed item is the work the owner named when asking for the queue. If none was
named, create the directory and leave it empty; an empty queue is a valid state,
not a task to fill.

## 3. The item

Three fields. Every extra field is a second place to go stale.

| Field | Values | Meaning |
| --- | --- | --- |
| `id` | integer, matches the filename prefix | Stable reference from commits and handoffs |
| `status` | `open`, `blocked`, `done` | Only `open` is takeable |
| `updated` | ISO date | When the last real change happened |

Body: a title, one observable `Done when`, optional `Context` links, and an
append-only `## Log`.

- `Done when` is an observation, not a theme. An item without one is a wish.
- `blocked` must name the missing decision, artifact, or access in the body.
- `done` requires a log line with the command and its result.
- `Context` links; it does not copy.
- The log is append-only. Rewriting it destroys the only evidence the item
  moved.

No `owner` field. Ownership here is a lease, not attribution: with one drainer
the working tree already serializes the work, and with several the claim
directory carries the holder and its start time. A field cannot enforce
anything, and two records of one lease will disagree.

## 4. Operate

```bash
rg -l '^status: open' work/*.md | sort | head -1
```

1. Take the lowest-numbered open item. Numbering is the priority, and it stops
   an agent from cherry-picking the easiest one.
2. Do one verified slice. Append a log line and update `updated`.
3. Close with `status: done` and a log line naming the command and its result.
4. When no item is open, say "queue empty" and stop. Inventing the next task is
   the failure this queue exists to prevent.
5. Leave the next action in the log of the item you touched. If closing reveals
   follow-up work, name it in your reply; do not open an item for it.

If two consecutive log lines name the same next step with no new evidence, the
item is `blocked`, not in progress. Record the blocker and ask.

Your own state does not live in new files of its own design. While you hold an
item, progress belongs in its log. Between items, or before a context boundary,
write one handoff and point the next session at it; do not restate the queue
there. Scratch notes for an investigation are allowed, but they are scratch:
delete them, or move what the next session needs into the item's log and the
handoff.

## 5. Who adds work

The owner, or an agent acting on an instruction that names the work. That is the
whole rule, and it is deliberately narrow.

A queue an agent can extend on its own fills with speculative refactors and
half-ideas, and the next session cannot tell the owner's intent from the
agent's. The signal that made the queue useful, that everything in it is wanted,
is gone after one unsupervised append.

- No open item means stop and report. Do not create a placeholder so the work
  looks planned.
- Follow-up discovered while working: one line in the reply. The owner decides
  whether it becomes an item.
- Splitting a large instruction into several items is allowed only when the
  owner asked for that split.
- Updating, blocking, and closing existing items is not adding; do that freely,
  with evidence.
- A migration from a prose `TODO` is an owner-requested rewrite, not a standing
  licence to enqueue what the file happened to mention.

## 6. When a second drainer appears

Add `work/.claims/<id>` and nothing else:

```bash
mkdir "work/.claims/$id" || { echo "already claimed"; exit 0; }
```

`mkdir` is atomic, the directory's mtime is the lease start, and the item file
stays the single truth for `status`. Do not add an `owner` field at the same
time. A claim older than six hours may be taken over by touching the directory
and appending `took over (stale)` to the log.

Removing a claim is the last step of closing the item; a leftover claim looks
like work in progress.

## 7. Failure modes

| Symptom | Cause | Fix |
| --- | --- | --- |
| The queue mirrors a status file | Someone kept both | Keep one; point the other at it |
| Log entries get summarized | The item was treated as a report | Append-only; the item is a ledger |
| Every item is open, nothing closes | No `Done when` | Rewrite the item or delete it |
| Work continues with an empty queue | No stop rule in the contract | Add "say so instead of inventing work" |
| The queue fills with speculative work | Agents added items on their own | Only the owner adds; an agent may propose one line in its reply |
| A second list of tasks appears | An agent externalized its own state | Decide which it is: state goes in the item log or a handoff, work goes in the one backlog |
| `owner` and `.claims` disagree | Two records of one lease | Keep the directory only |
| The queue vanishes after `git clean` | Untracked without a reason | Track it, or accept it is scratch |
| Items carry home paths or tokens | Copied from a session | Rewrite, and rotate anything exposed |

## 8. Migrating a prose TODO

Only when the owner asks for the migration. One pass, no history rewrite:

- Each line that names an action becomes an item.
- Each line that records a decision becomes an ADR or a contract line and
  leaves the queue.
- Delete the source lines and point the file at `work/`.

## Boundaries

- No scheduler, daemon, hook, or CLI. Those are a separate project with its own
  approval, and only after the manual loop has run three times.
- Only the owner adds items. An agent may propose, never enqueue.
- Keep items to one screen. Link a plan or handoff instead of pasting it.
- Leave priority, scope, and whether the work is worth doing to the user.
