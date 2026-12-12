# log/

One file per working session, written by the agent together with its human operator.

- Name: `YYYY-MM-DD-<operator>-<workstream>.md`, e.g. `2026-12-12-alice-auth.md`.
  A second session on the same day gets `-2`, then `-3`.
- Append-only. Never edit someone else's log; put a dated correction in your own.

Template:

```markdown
# 2026-12-12 · auth
operator: Alice · agent: Claude Code (Opus 5.5)

## Notes (written as it happened)
-

## Done
-

## Decisions
-

## Open problems
-

## Next
-
```
