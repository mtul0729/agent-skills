# Work queue

One file per item, numbered from `0001`. The lowest number is the next to take.

- Take only `status: open`. Set `done` when the `Done when` line is observed,
  and never before.
- Append to `## Log`; do not rewrite it. Every close names the command and its
  result.
- `blocked` must name what is missing in the body, not just in the status.
- Keep `Done when` observable. An item without it is a wish, not work.
- One backlog per repository: one place where new work is recorded. Your progress
  goes in the item's `## Log`, and a handoff is a separate artifact. Do not
  create a second list of work.
- No local paths, tokens, or private URLs in an item.
- Only the owner adds items. Do not create one on your own initiative; name
  follow-up work in your reply instead. A split into several items needs the
  owner asking for it.

If nothing is open, say so and stop. Do not add work to avoid an empty queue.
