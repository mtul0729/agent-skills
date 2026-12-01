---
name: plan-backed-goal
description: Turn a long-running intention into a goal that authorizes a plan document, then run that plan without drifting - elicit the decisions only the human can make, expose boundaries on task cards, write decidable stop predicates, and feed discoveries back as amendments. Use when someone asks to set a goal, scope a multi-phase task, write a plan for an agent, or resume a long plan across sessions.
---

# Plan-backed goal

A goal is not a slice of work. It is an authorization: *execute this plan, inside
these boundaries, until one of these stop conditions*. The plan owns the
decisions; the goal points at it.

A slice goal ("finish phase 1") expires when phase 1 ends and leaves every later
decision to whoever is holding the keyboard. A plan-backed goal stays valid
because the plan already answers what the next phase may decide, what it must
ask, and what would make it stop.

A goal may cover a year of work. Size is not what makes it safe; the plan's
boundaries and stop predicates are.

Three claims drive the rest:

1. A plan is a decision set, not a step list.
2. A boundary is real only where the work happens: on the task card, not in an
   appendix.
3. The human owns the plan. The agent owns execution inside it and must escalate
   outside it.

## Who owns what

| Decision | Owner |
| --- | --- |
| Terminal state, priorities, product behaviour, acceptable trade-offs, plan amendments | human, the plan owner |
| Means, order inside a phase, task-card detail within pre-authorization | agent |
| Anything not covered, conflicting, or crossing a hard boundary | stop; the owner decides |

"Plan owner" is not the person who wrote the first draft. It is whoever can
change the terminal state or the boundaries. If the agent starts deciding those,
the plan has silently changed owners.

## Before writing the goal

Do not write a goal from the sentence that requested it. Prepare first; the
question bank and readiness test are in `references/elicitation.md`.

1. **Name the terminal state.** What will be true when this is done that is not
   true now? Observable, not "better".
2. **Inventory reality.** Read the repo, the docs, the existing implementation,
   the prior attempts. Separate known, assumed, and unknown.
3. **Extract owner-only decisions.** Product behaviour, contracts, schemas,
   priorities, acceptable regressions, names that outlive the task.
4. **Find irreversible steps.** Deletes, publishes, migrations, pushes,
   payments. Each gets a hard stop.
5. **Name the evidence.** Which command proves each kind of progress? If none
   exists, the first slice is a probe that creates it.
6. **Budget the context.** Which modules must be in view at once? More than
   about three modules, or a file over the repo's line limit, means split before
   starting.
7. **Slice by verifiable unit.** A slice compiles, tests, and can be committed.
   "Parse the fixture and assert the fields", not "write the parser".
8. **Agree on stops and reporting.** The owner should be able to rule on a
   blocker without reading the diff.

If the human cannot answer 1, 3, or 5, that is the finding. The task is not
ready for a goal; propose the smallest step that would make it ready.

## Write the plan, then the goal

The plan is the durable artifact. Use `references/plan-document.md` for the
template; the minimum is:

- terminal state and non-goals
- assumptions, and open questions that each name a stop
- phases with acceptance evidence
- five boundary classes: hard, contract, product, evidence, scope
- pre-authorized rulings: auto-decide, default-stop, hard-stop
- stop predicates
- task cards
- deviation ledger

The goal text should be short and point at the plan:

```text
Execute docs/<plan>.md.
That document owns the terminal state, boundaries, pre-authorized rulings, and stop predicates.
Work in slices that compile and pass their tests; commit each and update the ledger.
When a stop predicate matches, end the turn: report the blocker, the options and their costs, and the decision needed.
Do not widen scope, invent product behaviour, or cross a hard boundary.
```

Rules for the goal:

- It points at the plan; it does not restate it. Two copies drift.
- It is not narrowed to a phase unless later phases are already decided in the
  plan.
- It says what the agent may decide and what it may not.
- It says how to stop, not only what to do.
- Keep boundaries in the plan, not in the goal. Boundaries change; a goal that
  embeds "do not touch the public API" becomes stale the moment the owner
  approves one exception. A plan-backed goal only needs the plan amended.

If the owner asks for a slice goal, write it, but first check whether the plan
already fixes the decisions that slice would otherwise force. If not, say what
will be left dangling and offer the plan-backed form.

## Execute

Details, including the stop protocol and evidence table, are in
`references/execution.md`.

- Preflight every task card against the five boundary classes before the first
  edit.
- One action, one checkable result. Commit every slice that compiles and passes;
  a commit is the safe point to drop context.
- Claim completion only with evidence produced this turn: the command and its
  output.
- Record out-of-plan discoveries; fix them only when they block the current
  card's correctness.
- Separate changing the approach (inside pre-authorization, record a ruling)
  from changing the plan (terminal state, boundaries, acceptance, order,
  pre-authorization: propose, wait, re-version).
- Stop when a predicate matches, not when a phase ends.

## The plan is a hypothesis

The plan will be wrong somewhere. That is expected and is not a licence to
improvise silently. When execution contradicts it:

1. Record the contradiction and the evidence in the ledger.
2. Classify it: plan defect, world surprise, or better approach.
3. If it changes an owner-reserved decision, stop and propose an amendment with
   the cost of each option.
4. If it is inside pre-authorization, decide, record a ruling, continue.
5. At a phase boundary, fold repeated rulings into the plan or into an
   executable check, so the plan gets shorter.

A boundary change is an amendment, not a general relaxation. Record the exact
exception, what remains frozen, and when it expires. Approval of one function
is not approval of the whole interface.

An old plan whose assumptions no longer hold is a liability. Re-validate
assumptions at phase boundaries, not continuously.

## Context economy

Long plans usually fail on context before they fail on logic. Symptoms:
compaction every other command, the same file re-read, the same tree searched
repeatedly.

- Keep the working set small: one module, one fixture, one test file.
- Locate with `rg -n -C`; do not read a long file in full twice.
- Split files over the repo's limit before adding to them; the split is its own
  commit with no behaviour change.
- Commit and summarize before context is forced out; the commit and ledger are
  the memory.
- If the same search fails twice, stop searching and test a hypothesis.
- If a card needs many modules in view at once, the card is too big.

## Failure modes

- **Goal as slice:** the goal ends at a phase boundary and later decisions have
  no owner.
- **Plan as step list:** the steps encode decisions nobody examined.
- **Boundary in the appendix:** the executor meets it and does not recognise it.
- **Stop as sentiment:** "stop if unsure" either never fires or always fires.
- **Silent deviation:** the agent improves the plan by rewriting it in its head.
- **Evidence-free completion:** "done" from memory rather than a command run
  this turn.
- **Discovery mixed with delivery:** cleanup smuggled into a feature slice.
- **Context thrash:** repeated compaction because the working set was never
  bounded.
