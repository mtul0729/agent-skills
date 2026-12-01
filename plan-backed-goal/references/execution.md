# Executing a plan

The goal authorizes the plan. Execution is the loop that keeps the work inside
it and makes every claim checkable.

## Session start

Do not re-read the whole plan. Read:

1. the status line and current phase
2. the last few ledger rows
3. the next task card

Then verify the card's "prior evidence" in the environment. A plan resumed after
a gap is a hypothesis about the current tree, not a fact.

## Preflight

Before the first edit on a card, answer five questions in one line each:

- hard: does this touch anything irreversible?
- contract: does this change a shape someone else consumes?
- product: does this decide behaviour the owner has not decided?
- evidence: can the stated verification actually run here?
- scope: which files may change, and which may not?

If any answer is unclear, the card is not ready. Fix the card or stop; do not
start and discover the boundary mid-edit.

## Work loop

1. One action with one checkable result.
2. Run the check immediately; do not batch checks to the end.
3. At green, commit. A commit is the only safe point to drop context.
4. Append anything learned that is not in the plan to the ledger.
5. Move to the next card, or stop if a predicate matched.

Keep discovery, implementation, verification, and documentation in separate
commits when they are separate intents. A slice that mixes them cannot be
reviewed or reverted cleanly.

## Evidence

| Claim | Proof | Not proof |
| --- | --- | --- |
| Tests pass | the command and its summary line, run this turn | "tests should pass" |
| Bug fixed | failing test now passes, or repro before/after | reading the diff |
| Refactor is safe | same suite before and after, no behaviour change | "looks equivalent" |
| Requirement met | the acceptance command or demo named in the plan | the code exists |
| Regression covered | the test fails on the old code | a test was added |
| Build works | build command exits 0 | typecheck alone |

Completion claims are about this turn. A previous session's green run is
evidence about the previous tree.

## Stop protocol

Stopping is a deliverable, not a failure. When a predicate matches:

1. Commit the last slice that is green. Do not leave a compiling tree
   uncommitted.
2. Write the blocker in the progress record: what was attempted, what happened,
   which predicate matched.
3. List the options with their costs. Two or three, not an essay.
4. State the exact decision needed from the owner, in one question.
5. End the turn. Do not leave a TODO-shaped stub that pretends the work
   continues.

A phase boundary is not the only place to stop. Stop whenever the next correct
action is not authorized by the plan.

## Changing the approach vs changing the plan

**Change the approach** when the terminal state, boundaries, acceptance, and
order stay the same. This is inside pre-authorization: decide, record a ruling,
continue.

**Change the plan** when any of those five move. Then:

1. Propose the amendment: what changes, why, and what it costs.
2. Wait for the owner. Silence is not approval.
3. Re-version the plan and record the approval.
4. Update the ledger and any task cards the change invalidates.

### Boundary amendments

A boundary that stops work is doing its job. The owner may still decide it is
too strict for the current slice. That is an amendment, not a general
relaxation.

Record four things:

- the old boundary, as written, and the evidence that it was hit
- the exact exception: what is allowed, in which interface, for which phase
- what remains frozen: schema, existing signatures, behaviour, other modules
- the expiry: the event that removes the exception

Example: a migration plan froze a shared library's public API. A read-only
status endpoint needed two aggregate queries the library did not expose. The
agent stopped and offered options. The owner allowed exactly two new read-only
functions for that phase; the schema and every existing signature stayed
frozen. That scope belongs in the plan and the ledger. "The API boundary was
relaxed" does not: the next session would not know where the new permission
ends.

If the goal text restates the boundary, update the goal in the same amendment.
Otherwise the plan and the goal disagree, and the next executor has to guess
which one is current.

An agent that edits the plan to match what it already did has inverted the
authority chain. The plan is allowed to be wrong; it is not allowed to be
quietly rewritten.

## Handoff

End a session or a stop with a short record the next session can use:

```text
State: <branch> at <commit>; <what is green>
Evidence: <commands run and results>
Ledger: <new entries and their IDs>
Next: <card id and why it is next>
Blocker: <predicate, options, question>
```

The next session should not need the conversation that produced this record.

## Phase review

At the end of a phase, before starting the next:

- re-check each assumption; mark invalid ones and their consequences
- fold repeated rulings into the pre-authorized table or into an automated check
- delete resolved open questions
- look for ledger patterns that deserve a preflight item
- update the status line and last-validated commit

The goal of the review is a shorter plan. A plan that only grows is accumulating
exceptions instead of decisions.

## Context hygiene

- Search with `rg -n -C`; read a long file once, from the region you need.
- Keep one module, one fixture, and one test file in the working set.
- Commit before a long file read that may force compaction.
- If compaction happens twice without a commit, stop and write the next step
  down; continuing burns context without producing evidence.
- If the same search fails twice, switch from searching to testing a hypothesis.
- Split files over the repository limit before adding to them, as a separate
  no-behaviour-change commit.
