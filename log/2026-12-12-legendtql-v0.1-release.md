# 2026-12-12 · v0.1-release
operator: LegendTql · agent: Claude Code (Opus 5.5)

## Notes (written as it happened)
- Studied meta-agent (github.com/ErvinXie/meta-agent): repo = the agent's context, any coding
  agent = runtime; `meta-log/` + `doc/`; session start/end rituals. Its collaboration model is
  serial hand-off; a claim/queue for concurrent work was tried and removed. It has no license,
  so cowork's text is original and meta-agent is credited with a link.
- Owner's goal: share context between collaborators, and between different agents, so nobody
  starts from scratch or is unsure how the project is progressing.
- Owner chose: people and agents working **at the same time** (not only taking turns).

## Done
- Design (`doc/design.md`), reviewed by a fresh "builder" reader; six gaps settled.
- Plan (`doc/plans/2026-12-12-cowork-v0.1-plan.md`) executed task by task, tests first:
  kit templates, `init.sh` (install, gitignore clash check, curl mode), `update.sh`,
  concurrency simulation, README in English and Chinese, this repo adopting its own protocol.

## Decisions
- Copy-in kit over submodule/template: `doc/decisions/2026-12-12-copy-in-kit.md`.
- `AGENTS.md` is the single rules file; `CLAUDE.md` / `GEMINI.md` are `@AGENTS.md` pointers.
- One log file per session and one file per decision, so parallel work merges cleanly.
- Claims are a pushed `owner:` line; git's push rejection is the lock.
- Stale claims: no new log for `stale-after` (default 7d) → may be taken over, recorded in the log.
- Finished workstreams: the owner deletes their own `STATUS.md` section; history stays in `log/`.
- Operator identity is asked each session, never inferred from git config; not stored outside logs.
- `init.sh` refuses (changing nothing) when `.gitignore` would hide cowork files, and prints the fix.
- Not published as a GitHub template (this repo dogfoods its own protocol).

## Open problems
- Not yet verified by hand with agents other than Claude Code.

## Next
- Owner reviews the repo. On explicit approval: create `github.com/LegendTql/cowork` (public),
  push `main` and tag `v0.1.0`, then run the README curl one-liner against the live URL.

## Notes (continued)
- Final review (independent reviewer): 0 critical. Fixed with tests: commit hints no longer stage
  unrelated files; curl-run update uses a private temp dir; large-file pointer check; symlinked
  CLAUDE.md; `--help` no longer runs the update; kebab-case workstream rule added to the kit.
- Owner checked both install methods (curl and clone) in a live demo before approving.
- Owner approved publishing. History rewritten locally first so a name taken from account
  details (never given by the owner) does not appear; operator recorded as LegendTql.

## Done (continued)
- Merged to `main`, tagged `v0.1.0`, published at https://github.com/LegendTql/cowork (public).
- Verified the README's curl commands against the live repo: install, update, pinned v0.1.0.

## Next
- Workstream `v0.1-release` is finished; its STATUS.md section is removed.
- Deferred review items: `doc/roadmap/v0.2-hardening.md` (first: a macOS run).
