# Audit Reference

## Inventory

Search for instruction and state files, then adapt to what the repository
actually uses. Do not assume every repository has the same names.

Read the entry points and state-bearing files, not the whole source tree. Open a
source file only to verify a state claim, such as a "next" item that may already
exist.

| Kind | Candidate files |
| --- | --- |
| Contract | `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, `.cursor/rules`, `docs/standards*` |
| Environment | `flake.nix`, `shell.nix`, `package.json`, `Makefile`, `justfile`, `Taskfile*`, `.agents/setup`, `.agents/resume`, `scripts/bootstrap*`, CI workflows |
| Task | `docs/plans/`, `docs/status*`, `TODO*`, issue templates, `.agents/state.md`, `.agent/` (read before classifying) |
| Handoff | `docs/handoff/`, `handoff*`, `HANDOFF*`, references to temporary handoff files |
| Evidence | `LESSONS.md`, `docs/adr/`, `docs/decisions/`, test reports, verification sections of plans |

For each file, answer:

- Who reads it: a fresh agent, the same agent mid-task, a human reviewer, or CI?
- What event updates it: a repo change, a verified task slice, a session end, or
  an incident?
- What fails when the update is skipped?
- Is it tracked by git, and should it be?

## Resume trace

The trace is the core of the audit. Read as a fresh agent would: begin at
`AGENTS.md` and follow only the pointers it gives. Do not use this conversation
to fill gaps.

Ask the six questions in order and record the evidence:

| Question | Acceptable evidence |
| --- | --- |
| Goal | A plan, issue, state file, or contract line with an observable end state and a completion test |
| Done | A state file, commit range, or plan checklist naming completed artifacts |
| Verified | A command and its result, a CI run, or a test path; "done" alone is not evidence |
| Next | One concrete action, not a theme or an area |
| Blocked | The exact missing decision, artifact, access, or dependency |
| Reproduce | The commands that rebuild, test, or inspect the current state |

Mark a question `chat-only` when the only answer lives in the current
conversation. Mark it `missing` when no artifact answers it. The first
`chat-only` or `missing` answer is the main dead end.

Also check pointer integrity:

- Does every pointer resolve to an existing file?
- Does the pointed file answer the question it was named for?
- Is the same fact stated in more than one place with different values?
- Is any state file older than the last commit that changed the work?

For an append-only ledger such as `LESSONS.md`, also check:

- Does the header pin a commit and date (`reviewed-through`), and is that marker
  behind the commits it claims to cover?
- Does each entry carry evidence, and a recurrence marker (count, date, or link)?
- Has an entry passed the repository's promotion threshold without moving into
  the standards or contract file?

## Failure catalog

| Failure | Symptom | Evidence to look for | Direction |
| --- | --- | --- | --- |
| Chat-only state | A fresh session cannot name the goal or next action | The plan exists only in transcripts; the repo has no task state | Add one small task file and a resume pointer |
| Instruction dump | `AGENTS.md` carries history, task logs, and rules for every subsystem | Long contract file; duplicate build/style rules; no routing | Keep stable rules and pointers; move task state and detail out |
| Duplicate truth | Two files state different goals, commands, or status | Conflicting `TODO`, plan, state, and README lines | Choose one source, point the others at it, delete the copy |
| Stale handoff | The next session trusts an old handoff | Handoff has no timestamp or commit; claims contradict current files | Timestamp, pin the commit, mark claims as expiring, verify before acting |
| Unverifiable done | "Done" claims have no command or artifact | Checklist items with no test, path, or commit | Require a command, path, or CI link next to each verified item |
| State sprawl | Several files claim to be the current state | `.agent/`, `docs/status*`, `TODO*`, and a plan all updated differently | Pick one task-state home; archive or delete the rest |
| Looping next | The same next action survives repeated attempts | Consecutive state updates or handoffs repeat `Next` with no new evidence | Stop, record the blocker, and ask for a decision instead of repeating the action |
| Committed scratch | Private paths, secrets, or temporary notes are tracked | Tokens, home-directory paths, private URLs in state files | Move to an ignored file or a temporary directory; rotate exposed secrets |
| Orphan template | A template exists but nothing reads or updates it | Empty `handoff/` or state template with no pointer | Add a reader and trigger, or delete it |
| Write-only state | The agent updates a file but never reads it on resume | State file is current but absent from the resume path | Put the read pointer before the update instruction |
| Automation before discipline | A hook or daemon enforces a process nobody follows | Tooling exists; state is still absent or stale | Remove the automation from the plan; fix the manual loop first |
| Unpromoted ledger | The lesson file grows; no rule reaches the contract | The same lesson appears repeatedly in `LESSONS.md` while the standards doc is unchanged | Promote on the stated threshold; keep the ledger entry as evidence |

## Severity

| Severity | Test |
| --- | --- |
| Blocker | A fresh agent cannot find the next action or cannot distinguish done from not done |
| Rework | The agent can resume but repeats work, runs the wrong command, or reopens a settled decision |
| Friction | The agent can resume but pays avoidable reading or search time |
| Risk | The state can leak secrets, mislead a public reader, or trigger a destructive action |

Risk is ranked separately. A low-frequency state file that contains a token is
more urgent than a frequent but harmless stale note.

## Report rubric

A report is ready when it contains:

1. **Scope**: repository, commit, date, and whether the repository is public or
   private.
2. **Verdict**: three sentences naming the main dead end, its cost, and the
   smallest fix.
3. **Resume trace**: the six questions with evidence and the first dead end.
4. **State map**: each kind, its current home, reader, update trigger, and
   health.
5. **Findings**: ranked, each with an ID, severity, evidence, and consequence.
6. **Plan**: itemized, ordered by leverage, each with exact files, proposed
   content, cost, verification, and rollback.
7. **Do not change**: working conventions the plan leaves alone.
8. **Decision**: a short list of item numbers the user can approve or reject.

An item is not ready if it says "improve documentation", "add a state file", or
"consider automation" without naming the file, the content, and the check.

## Fresh-resume test

After applying approved items, test the structure without the conversation:

```text
You are resuming work in this repository with no prior chat history. Read only
the repository. State the goal, what is done, what is verified, the next action,
what is blocked, and the first command you would run. Cite the file or command
for each answer.
```

Pass when every answer cites a repository artifact and the proposed next action
is concrete. Fail when the agent needs the transcript, guesses, or repeats work
that the state file already records.

Run a staleness check too: pick each state file and ask which claims would
expire, and what event would refresh them. A state file with no expiry rule will
eventually be trusted after it is wrong.
