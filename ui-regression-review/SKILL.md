---
name: ui-regression-review
description: Review an existing web UI for regressions after changing it—multi-viewport screenshots plus mechanical checks for overflow, clipped text, contrast, touch targets and stale copy. Use whenever a change touches HTML, CSS, or DOM-rendering TypeScript/JavaScript, before claiming the change is done.
---

# UI Regression Review

Compiling and unit tests prove nothing about a page. A UI change is done only
after it has been rendered, inspected at desktop and phone widths, and checked
against the list below. Do this before asking a human to look, not after they
complain.

## Non-negotiables

1. **Render every changed page.** Start the real server with real data. Do not
   reason about CSS from source.
2. **At least two viewports.** 1440×1000 and 390×844. Mobile is not a smaller
   desktop; flex rows that look fine at 1440 squeeze at 390.
3. **Open the collapsed parts.** Details/summary, dialogs and expanded cards are
   where clipped text and stacked buttons hide.
4. **Look at the screenshots yourself.** Automated rules only catch geometry.
   Stare at the top card and at the changed region: Does the eye know where to
   go first? Is secondary text distinguishable from primary? Is any label
   colliding with another?
5. **Repeat after every fix.** A CSS fix that shrinks one box usually moves the
   overflow to the next one.

## Mechanical pass

For this repo's receipt app:

```bash
cd shop/receipts/app
bun run web                       # if not already running
bun run ui-audit --asset <asset>  # writes /tmp/shop-ui-audit/<stamp>/
```

`ui-audit` checks, per page and viewport: document and element horizontal
overflow, text clipped by `overflow:hidden`, font sizes below 12px, WCAG
contrast, touch targets under 24px on mobile, stray spaces between a time unit
and the following Chinese character, image viewers with more than 120px of dead
letterboxing, and overlapping model-annotation labels. Errors exit 1.

Use `--strict` when the change is about readability rather than layout: it
promotes warnings (small type, small targets) to failures.

## Eyeball checklist

Read the page as a user would, not as its author:

- **Hierarchy.** The thing the user must act on is the loudest element on screen.
  Rules/help text never outshout the value being reviewed.
- **Density.** Long Chinese strings wrap; short metadata does not get a whole
  row. If every line has the same weight, nothing is scannable.
- **Diff legibility.** Old value and new value are visually distinct, and long
  values break to their own line instead of being cut with an ellipsis.
- **States.** A disabled/blocked action explains what unblocks it. A stale
  notice names what is stale and what to do, not just that something changed.
- **Mobile.** No horizontal scroll. Buttons keep their label. Nothing critical
  requires hover. Tap targets are finger-sized.
- **Content.** No placeholder copy, no doubled punctuation, no time phrase with
  a stray space, no raw IDs where a name belongs.

## When the audit is noisy

Thresholds are part of the tool, not the truth. If a rule fires on a deliberate
design choice (e.g. 11px metadata), narrow the rule or annotate the exception in
the audit script. Never silence it by removing the check.

## Fix loop

```text
change → build → ui-audit → open 2–4 screenshots → fix → ui-audit → compare
```

Keep the previous run's directory. Compare two runs visually; a fix that removes
one problem often introduces another. Report remaining warnings that were
judged acceptable, with the reason.
