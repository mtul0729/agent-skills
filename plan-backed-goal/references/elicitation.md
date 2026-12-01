# Elicitation: preparing a goal

Preparation exists to find two things before any plan text is written: the
decisions only the owner can make, and the facts that are cheap to verify.

## Inventory before asking

Read first, ask second. Most questions a human would answer badly are already
answered in the repository:

- `README`, `AGENTS.md`, and the docs that claim current behaviour
- entry points, module layout, and the tests that define the contract
- `git log` for prior attempts and reversals
- schema migrations, generated files, and deployment configuration
- open TODOs, `FIXME` markers, and issues that name known defects

What remains after reading is the real question list. Asking the human to repeat
what the repo already says spends their attention and signals that the agent has
not looked.

## Classify what you learned

| Class | Meaning | Action |
| --- | --- | --- |
| Known | Verified in the environment | Put it in the plan as fact with the evidence |
| Assumed | Plausible but unverified | Write it in the assumptions section; name what would falsify it |
| Unknown | Not discoverable cheaply | Either the first slice is a probe, or it becomes a stop predicate |

An unknown that is never resolved and never named is how a plan becomes
fiction.

## The question bank

Ask in small batches, only what the environment cannot answer. Every question
should change the plan if the answer changes.

**Outcome**

- What is true when this is done that is not true now?
- What would you demo, and to whom?
- What is explicitly *not* part of this?

**Constraints**

- What must not change: public API, data format, saved state, UX, performance?
- Which is more important when they conflict: X or Y?
- What may break temporarily, and for how long?

**Authority**

- What may the agent decide without asking?
- What must it never decide alone?
- Who else has to agree before a contract changes?

**Evidence**

- Which command or demo would convince you it works?
- What would count as a regression?
- Is there a fixture, golden file, or production sample we can replay?

**Budget**

- Is there a deadline or token/time budget?
- If the budget runs out, what gets cut first?
- Is a partial result useful, and in what shape?

## Design the slices

A slice is the smallest unit that produces evidence and can be committed.

Bad slices are horizontal: "write all the types", "add all the tests", "refactor
the module". They produce no runnable state until the end.

Good slices are vertical and falsifiable:

- one input, one path, one assertion
- a command that fails before the slice and passes after it
- no dependency on a later slice to be meaningful
- small enough that its diff can be reviewed without the plan open

Order slices by what they de-risk, not by what is easiest to type. A probe that
answers an unknown belongs before the work that depends on the answer.

## Budget the context

Estimate the working set before committing to the plan:

- which files must be read together to make one correct change?
- which of them exceed the repo's line limit?
- which generated or vendored files will pollute search results?

Rules of thumb, adjust to the repository:

- more than about three modules in view at once: introduce a contract or split
  the phase
- any file near the repo's line limit: split it first, as its own commit
- a task that requires reading the same long file repeatedly: the file is the
  problem, not the task

## Readiness test

The task is ready for a goal when all of these can be answered in one line each:

- terminal state, observable
- non-goals
- owner-only decisions, resolved or explicitly deferred
- evidence command for the first slice
- first three slices, each independently committable
- stop predicates, decidable by a stranger
- reporting format the owner can act on

If any is missing, do not write a goal that hides the gap. Write the smallest
preparatory task instead, and say which answer it produces.

## Anti-patterns

- **Goal from one sentence:** the request is treated as a specification, so
  every unstated decision is made silently later.
- **Interview instead of inventory:** twenty questions whose answers were in the
  repository.
- **Planning around a missing decision:** the plan assumes an answer the owner
  never gave, and the executor discovers it at the worst moment.
- **Horizontal slicing:** months of work with no runnable state.
- **"We will figure it out":** an unknown with no probe and no stop, which is a
  decision to be surprised.
