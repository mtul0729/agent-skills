# Layouts and Migration

## Default shape

Use this as a starting point, not a mandatory tree. Reuse an existing state
directory when the repository already has one.

```text
AGENTS.md                     contract and resume pointer
.agents/setup                 rebuild the environment (optional)
.agents/resume                verify it on wake (optional)
.agents/state.md              local task scratch, ignored by git (optional)
docs/handoff/YYYY-MM-DD-slug.md   durable handoffs, tracked only when useful
```

The state file is local scratch until the work is shared. If the team needs the
same task state, commit it deliberately and remove local paths first. Handoffs
are tracked only when they carry decisions that outlive the session; otherwise
write them to the OS temporary directory.

`.agents/` holds executable environment hooks, not prose state. Magpie's
`.agents/setup` installs the toolchain idempotently and its `.agents/resume`
fails loudly when a wake lost it; neither file carries task status. Putting task
or handoff files in that directory couples an episodic write to a directory
whose reader is a machine.

For a repository with no agent instructions at all, the contract file is
`AGENTS.md`. Do not create both `AGENTS.md` and `CLAUDE.md` with the same
content; point one at the other if both clients need an entry point.

## Choosing a home

| Question | Consequence |
| --- | --- |
| Who reads it? | A fresh agent needs a pointer; a human reviewer needs a tracked file; CI needs an executable command |
| How often does it change? | High churn belongs in one small task file; low churn belongs in the contract |
| Is it useful after the task ends? | Durable decisions go to a tracked handoff, ADR, or lesson; scratch goes to a temporary file |
| Can it contain secrets or local paths? | Keep it untracked, or redact it before committing |
| What event updates it? | No trigger means no file; a file without a trigger is sediment |

## The contract pointer

Keep the always-loaded addition to one or two lines. Front-load the trigger
word, name the file, and state the update rule.

```markdown
## Resume
Read `.agents/state.md` before continuing. Update it after each verified slice,
and write a handoff under `docs/handoff/` before ending a session.
```

Avoid pointers that only name a directory ("see docs for details"), pointers
that duplicate the state file's content, and pointers to files that do not
exist.

The whole file follows the same rule. Magpie's `AGENTS.md` is a router: one
short section per topic, each pointing at the page that holds the detail, and
its `CLAUDE.md` is two import lines (`@AGENTS.md`, `@LESSONS.md`) rather than a
second copy. Import the contract; do not restate it.

## Task state

Any single path works: an issue, a plan, a tracked `docs/status.md` when humans
read it, or an untracked `.agents/state.md` for local scratch. The file answers
the resume questions and nothing else:

- What is the goal, as an observable end state, and what test says it is done?
- What is done, with artifact paths?
- What is verified, with the command and result?
- What is next, as one action small enough to start now?
- What is blocked or awaiting a decision?

Rules that keep it useful:

- One task file per active task. Archive or clear it when the task ends.
- Update after each verified slice, not after each thought.
- Before a long or irreversible step, write what you are about to do and how you
  will know it worked; then proceed.
- If two consecutive updates leave `Next` unchanged, stop and record the loop
  under `Blocked` instead of repeating the action.
- On resume, refresh a state file that is older than the work before taking the
  next action. Stale state is a blocker, not a note.
- Keep it to one screen. Move narrative and history to a plan or handoff and
  link them.
- Put a timestamp on it. On resume, compare the timestamp to the last commit
  that touched the work; older state is suspect.
- Write "none" for empty sections so absence is distinguishable from an
  unfilled template.
- Keep secrets, tokens, absolute home paths, and private URLs out of tracked
  state.
- Add the ignore rule in the same change as a local state file, and verify it
  with `git check-ignore -v .agents/state.md`.
- Use one status from `active`, `blocked`, `paused`, or `done`; "in progress"
  without a status field is ambiguous on resume.

## Handoff

A handoff is written at a context boundary: the session is ending, the context
window is nearly full, or another agent takes over. It is not a second status
file updated every turn.

Include:

- when it was written and the commit it describes;
- the state file and plan it points to;
- what is done, verified, next, and blocked;
- the order in which to read the referenced artifacts;
- what not to reread because it is already summarized.

Point at artifacts instead of copying them. Mark claims as true at the time of
writing and require the next agent to verify the commit, tests, and external
state before acting.

## Evidence

Evidence belongs next to the claim it supports:

- a test command and result in the task state or plan;
- CI output linked from the handoff;
- an ADR for a decision that will be questioned later;
- a lesson ledger entry only when the same failure has recurred.

Do not create a separate evidence file when a test name or commit already
carries the proof. A "done" line without a command, path, or commit is a claim,
not evidence.

A lesson ledger is append-only only in its entries, not in its rules. Magpie's
`LESSONS.md` opens with `<!-- reviewed-through: <commit> (<date>) -->`, records
each lesson as rule, why, and evidence, counts the days a review saw it again,
and moves a lesson seen on three or more days into `docs/code-standards.md`.
Without the marker nobody knows what was reviewed; without the promotion rule
the ledger only grows.

## Migration order

Apply the cheapest change that removes the dead end, then stop and re-run the
resume trace.

1. **Delete or redirect.** Remove stale duplicates, fix broken pointers, and
   choose the single source for each fact. This adds no context.
2. **Add the pointer.** Put the read-before-work and update-after-slice rule in
   the contract file.
3. **Add the task file.** Create the smallest template that answers the resume
   questions. Ignore it by default if it contains local state.
4. **Add a handoff only if sessions cross boundaries.** Use the template, write
   one real handoff, and delete the template if it goes unused.
5. **Add evidence or a lesson ledger only after recurrence.** One incident is a
   note; three incidents are a pattern.
6. **Add automation last.** A check, hook, or script is justified only after the
   manual loop is working and a repeated failure shows what to enforce.

## Anti-patterns

- A `STATE.md` that restates the README and is never updated.
- A handoff that copies the plan, the diff, and the test output instead of
  linking them.
- A checklist with items nobody marks, or marks without evidence.
- Two agents writing different state files for the same task.
- A pointer to a file that does not exist, or a file with no pointer.
- A twenty-field template that no real task fills.
- A hook that blocks work before the team has agreed on the manual discipline.
- Committing a state file with a token, a private URL, or an absolute path.
