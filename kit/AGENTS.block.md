<!-- cowork:begin v0.1.0 (managed by update.sh, edit outside these markers) -->
## Cowork protocol

Several people and several coding agents work in this repo, often at the same
time. Everything needed to continue the work lives in this repo. Keep it that way.

**Files**
- `STATUS.md`: who is working on what right now. Read it first.
- `log/`: one file per session, `log/YYYY-MM-DD-<operator>-<workstream>.md`
  (add `-2`, `-3` for more sessions that day). Append-only.
- `doc/`: lasting knowledge (`overview.md`, `decisions/`, `sop/`, `roadmap/`).
  Edit in place; it describes the current truth. `doc/README.md` is the index.

**Start of session** (the human says "start session" or gives you a task)
1. `git pull --rebase`.
2. Read `STATUS.md`. Ask who the operator (the human you work with) is, unless
   they already told you this session. Never guess from git config or the environment.
3. Agree on the workstream. Read its latest 2-3 logs and the `doc/` pages they point to.
4. Claim it: in its `STATUS.md` section set `owner: <operator> · <agent> · since <YYYY-MM-DD>`,
   commit `claim: <workstream>`, and push right away.
   - Push rejected: pull and re-read. If someone else claimed it, stop and ask the human.
   - Owned by someone else: ask the human. If its last log is older than the
     `stale-after` value in `STATUS.md`, you may take it over; write
     `took over "<workstream>" from <owner>; last activity <date>` in your log.
5. Create your session log file (header: `operator: <name> · agent: <tool> (<model>)`).

**During the session**
- Write findings, decisions and dead ends into your log as they happen, not only at the end.
- Move anything that will stay true into `doc/`; one file per decision in `doc/decisions/`.
- Edit only your own section of `STATUS.md`.
- A new idea outside the current task goes in `doc/roadmap/<topic>.md`; then carry on.

**Workstreams** (short kebab-case names, e.g. `auth`, `billing-refunds`)
- Anyone may start one: append a new section at the end of `STATUS.md`, already
  claimed by you, and push.
- When it is finished, its owner says so in a final log and deletes their own section.
  History stays in `log/` and git. Never delete someone else's section.

**End of session** (the human says "end session")
1. Finish your log: Done / Decisions / Open problems / Next.
2. Update your `STATUS.md` section (state, next, blocked, last log). Release it
   (`owner: (free)`) or leave it claimed and paused.
3. `git pull --rebase`. On a conflict keep both sides; never drop other people's
   lines. Then commit and push.

**Always**
- Never edit other people's log entries. Put a dated correction in your own log.
- Never commit secrets.
<!-- cowork:end -->
