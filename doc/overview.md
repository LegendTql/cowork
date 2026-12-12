# Overview

cowork lets several people and several coding agents work on one git repo at the same
time while sharing one context. It is a kit of plain files plus two bash scripts.

- `kit/`: the files `init.sh` installs (`MANIFEST` lists them, `VERSION` versions the rules).
  `AGENTS.block.md` is the managed rules block; `AGENTS.md` is the template it is rendered into.
- `init.sh`: installs the kit into the repo it is run in, or (`--update`) refreshes the rules
  block. Uses the `kit/` beside it, or downloads `kit/` from `COWORK_BASE_URL`
  (default: this repo on GitHub at `COWORK_REF`, default `main`) when run via curl.
- `update.sh`: thin wrapper for `init.sh --update`, local or via curl.
- `tests/`: plain bash tests (`run.sh` discovers `test_*` functions in `tests/test_*.sh`),
  including a two-clone simulation proving that parallel workstreams merge and competing claims collide.

State: v0.1.0, built and tested locally; not yet published.
