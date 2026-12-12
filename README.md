# cowork

**English** · [中文](README.zh-CN.md)

Shared context for people and coding agents working on the same repo — at the same time.

## Why

Coding agents are capable enough; what they usually lack is context. Every new session, every new
collaborator, and every switch between Claude Code, Codex, Cursor or Gemini starts from zero:
*what is this project, how far along is it, who is doing what, and why was it built this way?*

cowork keeps that context **in the repo itself**, as a few plain files every agent reads and writes:

- **People share context.** A collaborator who joins, or comes back after a week, reads `STATUS.md`
  and the latest logs instead of asking for a meeting.
- **Agents share context.** Whatever agent runs the next session starts from what the last one
  learned, because the rules and the history live in files, not in one tool's memory.
- **People work in parallel.** Each person claims a workstream; logs are one file per session; git
  itself catches two people claiming the same thing.

No server, no bot, no queue. Just files and git.

## Quick start

In the root of any git repo, new or existing:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/LegendTql/cowork/main/init.sh)
```

It lists what it created and prints the exact `git add -- … && git commit …` command for just
those files (nothing else in your working tree gets committed). Run it, and push.

Prefer to read the script first? Clone and run it locally — same result:

```bash
git clone https://github.com/LegendTql/cowork ~/cowork
cd your-project && bash ~/cowork/init.sh
```

Collaborators don't install anything. They `git clone` the project as usual; the files are already there.

`init.sh` never overwrites a file. If you already have an `AGENTS.md` or `CLAUDE.md`, it appends to them.

## What gets installed

```
your-project/
├── AGENTS.md    rules every agent follows (between cowork markers) + your own project notes
├── CLAUDE.md    "@AGENTS.md" pointer (Claude Code)
├── GEMINI.md    "@AGENTS.md" pointer (Gemini CLI)
├── STATUS.md    live board: one section per workstream
├── log/         one file per session: log/2026-12-12-alice-auth.md
└── doc/         lasting knowledge
    ├── README.md      index
    ├── overview.md    what the project is and how it is built now
    ├── decisions/     one file per decision
    ├── sop/           repeatable procedures
    └── roadmap/       future ideas — a pool, not a queue
```

`STATUS.md` looks like this once people are working:

```markdown
## auth
owner: Alice · Claude Code · since 2026-12-12
state: token refresh done; logout pending
next: connect logout to the new session store
blocked: none
last log: log/2026-12-12-alice-auth.md
```

## Daily workflow

Talk to your agent in plain words; the rules in `AGENTS.md` tell it what to do.

| You say | The agent does |
|---|---|
| "start session on auth" | `git pull`, reads `STATUS.md` and the latest auth logs, asks your name if it doesn't know it, **claims** the workstream in `STATUS.md` and pushes right away, opens a session log |
| "record this in the log" | writes the finding into your session log now, not at the end |
| "end session" | finishes the log (done / decisions / open problems / next), updates or releases your `STATUS.md` section, `git pull --rebase`, commit, push |

**Claims.** Claiming means writing your name on a workstream's `owner:` line and pushing at once.
If two people claim the same workstream at the same moment, git rejects the second push; that agent
pulls, sees the claim, and asks its human what to do. Git is the lock.

**Stale claims.** A claim whose workstream has had no new log for longer than `stale-after`
(default `7d`, in the header of `STATUS.md`) may be taken over — the new owner records
`took over "billing" from Bob; last activity 2026-12-01` in their log. Nothing is deleted.

**Two people at once:**

```
Alice + Claude Code ── claim "auth" ──── work ── log ── release ──┐
Bob   + Codex       ── claim "billing" ── work ── log ────────────┴──▶ both push cleanly
```

Log files never collide (one per session), decisions never collide (one file each), and each person
edits only their own `STATUS.md` section, so git merges these automatically. The test suite proves it.

## Supported agents

Anything that reads `AGENTS.md` or follows an `@AGENTS.md` import: Claude Code, Codex, Cursor,
GitHub Copilot, Gemini CLI, and others. The rules live in one place, `AGENTS.md`.

## Updating

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/LegendTql/cowork/main/update.sh)
```

This replaces only the text between the `cowork:begin` / `cowork:end` markers in `AGENTS.md`.
Your project notes, logs, status and docs are never touched. Commit and push; everyone gets it on
their next pull.

Pin a release instead of `main`:

```bash
COWORK_REF=v0.1.0 bash <(curl -fsSL https://raw.githubusercontent.com/LegendTql/cowork/v0.1.0/init.sh)
```

## FAQ

**I already have an `AGENTS.md`.** `init.sh` appends the cowork block and keeps everything you wrote.
Your own notes can go above or below the markers.

**My `.gitignore` ignores `log/`** (Rails does). `init.sh` notices, changes nothing, and prints the
exact lines to add to `.gitignore`. Logs that git ignores would never be shared.

**I already have a `docs/` folder.** Keep it. `docs/` is usually public documentation for users;
`doc/` is the working knowledge shared by the people and agents on the repo.

**Can I change the 7 days?** Yes — edit `stale-after:` at the top of `STATUS.md`
(e.g. `2d` for a fast team, `30d` for a part-time project).

**Why no server, queue or task scheduler?** Every extra moving part is something a collaborator
has to install and trust. Files plus git already give history, merging and a lock.

## Contributing

`bash tests/run.sh` runs the whole test suite (uses `shellcheck` if installed).
Every change to the rules edits `kit/AGENTS.block.md` and bumps `kit/VERSION`; a test checks they match.
This repo follows its own protocol — see `AGENTS.md`, `STATUS.md` and `log/`.

## Credits

cowork is inspired by [meta-agent](https://github.com/ErvinXie/meta-agent), which showed that a
git repo can be an agent's memory and any coding agent its runtime. meta-agent focuses on one
person handing work to the next session; cowork adds what parallel work needs: an agent-neutral
`AGENTS.md`, a live `STATUS.md`, claims that git enforces, and a file layout that merges cleanly.

## License

[MIT](LICENSE)
