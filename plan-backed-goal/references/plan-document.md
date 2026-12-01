# Plan document template

The plan is the artifact the goal points at. Keep it in the repository, version
it with the code, and let the goal text stay short.

## Skeleton

```markdown
# <Plan name>

Status: draft | active | superseded by <link>
Owner: <human>
Last validated: <commit or date>

## Terminal state
## Non-goals
## Assumptions
## Open questions
## Boundaries
### Hard
### Contract
### Product
### Evidence
### Scope
## Pre-authorized rulings
## Stop predicates
## Phases
## Task cards
## Deviation ledger
## Revision history
```

## Writing each section

**Terminal state.** Observable conditions, not qualities. "`bun test` passes and
the CLI returns fares for the fixture" beats "the feature works".

**Non-goals.** The work that looks adjacent and will be refused. This section
prevents scope drift more cheaply than any instruction.

**Assumptions.** Each one names what would falsify it. An assumption without a
falsifier is a belief.

**Open questions.** Each names where execution stops until it is answered. An
open question with no stop is a decision to improvise.

**Phases.** Each phase has an acceptance command and expected result. A phase
without evidence is a date.

## Five boundary classes

Boundaries are classified by who may cross them, not by topic.

| Class | Examples | Rule |
| --- | --- | --- |
| Hard | delete data, publish, migrate, push to a shared branch, spend money | never cross without an explicit owner instruction in this turn |
| Contract | public API, file format, schema, protocol, saved state | stop; a change needs an owner ruling and a migration plan |
| Product | behaviour, defaults, copy, priority between goals | stop; the owner decides, the agent may propose |
| Evidence | what counts as proof, fixtures, acceptance commands | do not weaken; if evidence is impossible, stop and say so |
| Scope | files, modules, refactors, adjacent fixes | do not expand; record the finding instead |

A boundary that lives only in this table is decoration. Every task card repeats
the boundaries it can touch, in the card's own words.

## Pre-authorized rulings

This table is what makes a large goal safe. It says, in advance, which decisions
the executor may make alone.

| Situation | Class | Rule |
| --- | --- | --- |
| Test fixture lacks a field the parser needs | evidence | auto: add the field, record a ruling |
| A public response shape would change | contract | hard stop |
| Two documents disagree on a limit | product | default stop |
| Formatter or lint fix inside the touched file | scope | auto: include in the same slice |
| Dependency upgrade needed to compile | contract | default stop |

Three outcomes: **auto** (decide and record), **default stop** (stop unless the
owner has already answered this exact case), **hard stop** (never without a
fresh instruction).

## Stop predicates

Write predicates a stranger could evaluate without reading the agent's mind.

- the same command fails three times with the same error and no new hypothesis
- a required contract, field, or file does not exist, and creating it is an
  owner decision
- two sections of this plan require incompatible outcomes
- the next step needs an action outside the pre-authorized table
- an irreversible step is reached
- no commit for 45 minutes, or two compactions with no commit
- correctness requires expanding scope beyond the current phase
- the acceptance evidence cannot be produced in this environment

Avoid "stop if unsure". It either never fires or fires on everything. If
uncertainty matters, name the uncertainty: "stop if the fixture does not
represent production traffic".

## Task card

One card per committable slice. Seven fields:

```markdown
### T-<id>: <one-line outcome>

- Target state: what is true after this card
- Prior evidence: what must already be true, and where it was verified
- Boundaries touched: hard / contract / product / evidence / scope, with the specific item
- Allowed rulings: which rows of the pre-authorized table apply
- Deliverable: files and behaviour, not a activity list
- Verification: exact command and expected result
- Stop predicate: the condition that ends this card early
```

If a card cannot name its verification, it is not a card. If it touches more
than one boundary class, split it or raise it to a phase.

## Deviation ledger

The ledger is the plan's memory between sessions and the input to the next
revision. One table, appended, never rewritten.

| ID | Date | Type | Evidence | Decision | Recorded as | Status |
| --- | --- | --- | --- | --- | --- | --- |
| D-3 | 2026-12-01 | defect | fixture has no `arrival` field | add field, default null | ruling | closed |
| D-4 | 2026-12-01 | surprise | upstream returns 403 without cookie | stop, ask owner | amendment | open |

Types: **defect** (the plan was wrong), **surprise** (the world differed from
the assumption), **better** (a cheaper approach was found).

Recorded as: **ruling** (inside pre-authorization), **amendment** (owner
approved a plan change), **deferred** (out of scope, recorded for later).

## Revision history

```markdown
| Version | Date | Change | Why | Approved by |
| --- | --- | --- | --- | --- |
| 2 | 2026-12-01 | split phase 3; added cookie probe | upstream requires auth | <owner> |
```

Changing the plan is a versioned act. Editing the terminal state or a boundary
in place destroys the audit trail and lets the executor's convenience look like
the owner's decision.

A boundary amendment is a revision, not a note. The row must name the exact
exception and what remains forbidden; "relaxed the API boundary" is not
reviewable. If the goal restates the boundary, update the goal in the same
amendment.

## Before handing the plan over

- the goal text fits in one paragraph and points at this document
- every phase names a command and an expected result
- every boundary item appears on at least one task card, in the card's words
- every card has a verification command and a stop predicate
- the pre-authorized table has at least one auto row, one default stop, and one
  hard stop
- every open question names where execution stops
- the ledger exists and is empty
- an owner and a last-validated commit are recorded
