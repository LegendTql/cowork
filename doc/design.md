# Cowork — Design

Status: draft for approval · 2026-12-12 · operator: LegendTql · agent: Claude Code (Opus 5.5)

## 1. Intent

Cowork is a small, open-source workflow that lets **several people and several coding agents work on the same git repository at the same time while sharing one context**.

It is inspired by [meta-agent](https://github.com/ErvinXie/meta-agent): the repository *is* the agent's memory ("context body"), and any coding agent is just a runtime on top of it. Meta-agent's collaboration model is serial hand-off; it tried a claim/queue mechanism for concurrent work and removed it. Cowork keeps the core idea and focuses on what meta-agent left open.

Why (in the user's words): the biggest value is **sharing context with collaborators**, and **sharing context between different agents**, so nobody — human or agent — starts from scratch or is unsure how the project is progressing.

## 2. Goals

1. **Any agent, same context.** Claude Code, Codex, Cursor, Copilot, Gemini CLI all pick up the same rules and the same state with no per-tool setup beyond plain files.
2. **Project state in one minute.** A newcomer (human or agent) reads `STATUS.md` and knows what is in progress, who owns it, what is blocked, what is next.
3. **Parallel work without collisions.** Two people working on different workstreams at the same time can both push without manual merge-conflict resolution in normal use.
4. **Safe claiming.** Two people cannot unknowingly start the same workstream; git push rejection acts as the lock.
5. **Easy adoption and updates.** One command installs into a new or existing repo; one command updates the rules without touching project content.

## 3. Non-goals

- No server, daemon, bot, database, GitHub Action or web UI. Plain files + git only.
- No task queue or scheduler. Agents do not auto-pick work. (`doc/roadmap/` is a pool of ideas, not a queue.)
- Not a replacement for issues/PRs/code review; it complements them.
- No dependency on any specific agent, model or vendor.

## 4. Anti-goals (would be failure even if it "works")

- Rules so long that agents skim or ignore them. The managed rules block stays short (target ≤ ~80 lines).
- Normal parallel use producing merge conflicts people must hand-resolve. Small "both appended a line" conflicts that the agent resolves by keeping both sides are acceptable; the layout is chosen to make even those rare (one file per log, one file per decision). A same-line conflict on an `owner:` line is intentional — it is the claim lock. *(builder-check call)*
- Any file only one agent brand can read as the source of truth.
- The installer or updater overwriting or deleting a user's existing content.
- Copying meta-agent's text (it has no license). Cowork's text is original; meta-agent is credited with a link.

## 5. Approaches considered

| | Approach | Trade-off | Decision |
|---|---|---|---|
| **A** | **Copy-in kit installed by `init.sh`, rules refreshed by `update.sh`** | Collaborators just clone; every agent reads plain root files. Rules are copied per project, so updates are pulled, not automatic. | **Chosen** |
| B | Git submodule (as meta-agent does) | One-command updates, but submodules add friction for every collaborator (extra clone flags, pinned stale versions) — against the "join with zero friction" goal. | Rejected |
| C | GitHub template repo only | Simplest, but only for brand-new projects and no update path. | Rejected. Also not offered as an extra: the cowork repo dogfoods its own protocol, so "Use this template" would copy cowork's own logs and status into the new project. `git init && init.sh` covers new projects. *(builder-check call)* |

## 6. What a project looks like after install

```
your-project/
├── AGENTS.md    rules every agent follows (managed block between markers) + project's own notes
├── CLAUDE.md    "@AGENTS.md" pointer
├── GEMINI.md    "@AGENTS.md" pointer
├── STATUS.md    live board: one section per workstream
├── log/         one file per session; README.md explains naming
└── doc/         lasting knowledge
    ├── README.md      index, one line per page
    ├── overview.md    what the project is / how it is built now (snapshot)
    ├── decisions/     one file per decision: YYYY-MM-DD-<slug>.md — chose X over Y because …
    ├── sop/           repeatable procedures (when / steps / done-when)
    └── roadmap/       future ideas, one file per topic; a pool, not a queue
```

### 6.1 `AGENTS.md`

The managed block is delimited by
`<!-- cowork:begin vX.Y.Z (managed by update.sh, edit outside these markers) -->` … `<!-- cowork:end -->`.
Everything outside the markers belongs to the project. Contents of the block (wording is the builder's, rules are fixed):

**Files** — `STATUS.md` read first; `log/` one file per session, append-only; `doc/` edited in place, describes current truth.

**Start of session** (human says "start session" or gives a task):
1. `git pull --rebase`.
2. Read `STATUS.md`. Ask who the operator is unless the human has already said so in this session — never infer from git config or environment. Nothing about the operator is stored on disk outside the logs. *(builder-check call)*
3. Agree on the workstream with the human. Read its latest 2–3 logs and the `doc/` pages they point to.
4. Claim it: set that section's `owner:` to `<operator> · <agent> · since <YYYY-MM-DD>`, commit `claim: <workstream>`, push immediately.
   - Push rejected → pull, re-read; if someone else claimed it, stop and ask the human.
   - Owned by someone else and fresh → ask the human.
   - Owned but stale (see 6.3) → may take over; must write `took over "<ws>" from <owner>; last activity <date>` in its own log.
5. Create the session log file.

**During** — write findings/decisions/dead ends into the log as they happen; move lasting knowledge into `doc/`; edit only your own `STATUS.md` section; new out-of-scope ideas go to `doc/roadmap/<topic>.md`, then continue.

**End of session** (human says "end session"):
1. Finish the log: Done / Decisions / Open problems / Next.
2. Update own `STATUS.md` section (state, next, blocked, last log); release (`owner: (free)`) or leave as paused.
3. `git pull --rebase`; on conflict keep both sides, never delete others' sections; commit; push.

**Workstream lifecycle** — anyone may add a new workstream: append a section at the end of `STATUS.md` (already claimed by them) and push. When a workstream is finished, its owner writes a final log saying so and **deletes its own section**; the history stays in `log/` and git. Nobody deletes another person's section (stale ones are taken over, not deleted).

**Always** — never edit others' log entries (add a dated correction in your own log); never commit secrets.

### 6.2 `CLAUDE.md` / `GEMINI.md`

Contain the line `@AGENTS.md` (both Claude Code and Gemini CLI resolve `@file` imports). Codex, Cursor and Copilot read `AGENTS.md` natively. Builder should verify the `@` import behaviour of each tool against current docs and add a plain-language fallback line ("Read and follow AGENTS.md.") if needed.

### 6.3 `STATUS.md`

```markdown
# Status
stale-after: 7d
One section per workstream. Edit only your own section.

## <workstream>
owner: <operator> · <agent> · since <YYYY-MM-DD>   |   (free)
state: …
next: …
blocked: … | none
last log: log/<file>.md
```

- Workstream names: short kebab-case.
- **Stale rule:** a claim is stale when that workstream has had no new log file for longer than `stale-after` (default `7d`, measured from the last log, not the claim date). Teams change the number in the header.
- Fresh install contains the header, the one-line instruction, and a commented-out example section.

### 6.4 `log/`

- Filename: `YYYY-MM-DD-<operator>-<workstream>.md`; a second session the same day gets `-2`, `-3`.
- Header: `# <date> · <workstream>` then `operator: <name> · agent: <tool> (<model>)`.
- Sections: `Notes (as it happened)`, `Done`, `Decisions`, `Open problems`, `Next`.
- Append-only; corrections are dated notes in a later log.
- `log/README.md` explains the above.

### 6.5 `doc/`

As in the tree above. `doc/README.md` is the index agents read to learn what exists. `overview.md` starts as a short placeholder; `decisions/`, `sop/` and `roadmap/` start empty (`.gitkeep`). `doc/` is the agents' working knowledge; it coexists with a project's public `docs/` if one exists (README explains the difference).

## 7. Scripts

### `init.sh`
- Usage: `bash <(curl -fsSL https://raw.githubusercontent.com/LegendTql/cowork/main/init.sh)` or `bash path/to/cowork/init.sh`, run anywhere inside the target git repo (operates on repo root).
- Errors out if not inside a git repo.
- Creates missing files from §6. **Never overwrites** an existing file.
  - `AGENTS.md` exists without markers → append the managed block (keep existing content).
  - `CLAUDE.md` / `GEMINI.md` exist without an `@AGENTS.md` line → append it.
- **Idempotent:** running twice changes nothing the second time.
- **Clash check:** before writing, checks with `git check-ignore` whether `log/`, `doc/` or `STATUS.md` would be gitignored (common: Rails ignores `/log/*`). If so, it stops without changing anything and prints the exact `.gitignore` exception line to add (e.g. `!/log/*.md`). It never edits `.gitignore` itself. *(builder-check call)*
- Does not commit; prints what it created/changed and a suggested `git add … && git commit -m "chore: add cowork"`.

### `update.sh`
- Same two usage forms.
- Replaces only the content between the cowork markers in `AGENTS.md` with the latest block (new version in the begin marker). Touches nothing else.
- Markers missing → error telling the user to run `init.sh`.
- Prints old → new version; does not commit.

### Shared constraints
- **Single source of truth:** the files in `kit/` (including the managed block) and `kit/VERSION`. The block's begin marker carries the version from `kit/VERSION`; a test fails if they differ, so every rules change bumps the version.
- **Where scripts get the kit:** if run from a local clone, from the `kit/` next to the script; if run via curl, they download `kit/` files from `raw.githubusercontent.com/LegendTql/cowork/$COWORK_REF/kit/…`, with `COWORK_REF` defaulting to `main`. Users can pin, e.g. `COWORK_REF=v0.1.0`. `main` only receives released, tested changes. *(builder-check call)*
- Dependencies: bash, git, coreutils, curl only. Must run on Linux and macOS (mind GNU vs BSD `sed`).

## 8. The cowork repository itself

```
cowork/
├── README.md          what/why, quick start, daily workflow, FAQ, credit to meta-agent
├── README.zh-CN.md    Chinese version of the README
├── LICENSE            MIT
├── init.sh, update.sh
├── kit/               the template files (source of truth for the block and placeholders)
├── doc/design.md      this document
├── tests/             bash tests for the scripts
└── AGENTS.md, CLAUDE.md, GEMINI.md, STATUS.md, log/, doc/   ← cowork uses its own protocol (dogfooding)
```

- Hosted at `github.com/LegendTql/cowork`, public, first release tag `v0.1.0`. Not marked as a template (see §5).
- The first `log/` entry records this design session.

## 9. Success criteria / tests

Automated (`tests/`, runnable with one command, on temp repos):
1. `init.sh` on an empty git repo creates exactly the §6 tree.
2. `init.sh` on a repo with existing `AGENTS.md` / `CLAUDE.md` keeps their content and adds block/pointer once.
3. Running `init.sh` twice → second run changes nothing.
4. `update.sh` replaces only the block; content above and below is byte-identical.
5. `update.sh` without markers fails with a helpful message.
6. Not in a git repo → clean error.
7. Concurrency simulation: a bare remote + two clones; both claim the same workstream; second push is rejected and the rebase shows an `owner:` conflict. Two clones on different existing workstreams editing their own `STATUS.md` sections, writing different log and decision files, both rebase and push with no conflict.
8. `init.sh` in a repo whose `.gitignore` ignores `log/` stops, changes nothing, and prints the exception line.
9. The version in the managed block equals `kit/VERSION`.

Manual: walk the README quick start in a fresh repo with at least two different agents.

## 10. Process constraints

- Nothing is pushed to GitHub, and no remote repo is created, until the user reviews the finished local repo and explicitly approves.

## 11. Left to the builder

- Exact wording of rules, README and placeholders (must respect the fixed rules above and stay short).
- Script internals (single combined script with `init.sh`/`update.sh` entry points is fine).
- Test harness style.
