# 2026-12-12 · Install as a copy-in kit, not a submodule or template

**Chosen:** `init.sh` copies a small kit into the host repo; `update.sh` refreshes only the
marked rules block in `AGENTS.md`.

**Over:**
- *Git submodule* (meta-agent's way): one-command updates, but every collaborator needs
  `--recursive` clones or an extra `submodule update`, and the rules live in a nested folder.
  That friction works against "anyone can join with a plain `git clone`".
- *GitHub template repo*: only helps brand-new projects and has no update path. Also, this repo
  uses its own protocol, so "Use this template" would copy cowork's own logs and status.

**Cost:** each project carries its own copy of the rules; updates are pulled with `update.sh`,
not automatic.
