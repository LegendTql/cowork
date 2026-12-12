# shellcheck shell=bash disable=SC2164  # tests run under set -e; a failed cd aborts the test
# Proves the file layout lets people work in parallel: claims on the same
# workstream collide (the lock), different workstreams merge cleanly.

# setup_remote_two_clones -> sets REMOTE, A, B
setup_remote_two_clones() {
  local seed base
  seed="$(new_repo seed)"
  base="$(dirname "$seed")"
  (
    cd "$seed"
    bash "$COWORK_ROOT/init.sh" >/dev/null
    for ws in auth billing; do
      printf '\n## %s\nowner: (free)\nstate: not started\nnext: tbd\nblocked: none\nlast log: none\n' "$ws" >> STATUS.md
    done
    git add -A && git commit -q -m "chore: add cowork"
  )
  REMOTE="$base/remote.git"
  git clone -q --bare "$seed" "$REMOTE"
  A="$base/alice"
  B="$base/bob"
  git clone -q "$REMOTE" "$A"
  git clone -q "$REMOTE" "$B"
  for c in "$A" "$B"; do
    git -C "$c" config user.name "$(basename "$c")"
    git -C "$c" config user.email "$(basename "$c")@example.com"
    git -C "$c" config commit.gpgsign false
  done
}

# set_field file section field value : rewrite one field inside one section
set_field() {
  awk -v sec="## $2" -v key="$3" -v val="$4" '
    /^## / { insec = ($0 == sec) }
    insec && index($0, key ": ") == 1 { $0 = key ": " val }
    { print }' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

# work_on clone who workstream : a whole session's worth of edits, committed
work_on() {
  local c="$1" who="$2" ws="$3" f
  f="$c/STATUS.md"
  set_field "$f" "$ws" owner "$who · Claude Code · since 2026-12-12"
  set_field "$f" "$ws" state "in progress by $who"
  set_field "$f" "$ws" next "$who's next step"
  set_field "$f" "$ws" blocked "none ($who)"
  set_field "$f" "$ws" "last log" "log/2026-12-12-$who-$ws.md"
  printf '# 2026-12-12 · %s\noperator: %s\n' "$ws" "$who" > "$c/log/2026-12-12-$who-$ws.md"
  printf '# decision by %s\n' "$who" > "$c/doc/decisions/2026-12-12-$who-$ws.md"
  git -C "$c" add -A
  git -C "$c" commit -q -m "$ws: session by $who"
}

test_same_workstream_claim_conflicts() {
  setup_remote_two_clones
  set_field "$A/STATUS.md" auth owner "alice · Claude Code · since 2026-12-12"
  git -C "$A" commit -q -am "claim: auth"
  set_field "$B/STATUS.md" auth owner "bob · Codex · since 2026-12-12"
  git -C "$B" commit -q -am "claim: auth"
  git -C "$A" push -q origin main
  if git -C "$B" push -q origin main 2>/dev/null; then fail "second claim push was accepted"; fi
  if git -C "$B" pull -q --rebase origin main >/dev/null 2>&1; then fail "rebase of a competing claim did not conflict"; fi
  assert_contains "$B/STATUS.md" '<<<<<<<'
  assert_contains "$B/STATUS.md" 'owner: alice · Claude Code'
}

test_parallel_workstreams_merge_cleanly() {
  setup_remote_two_clones
  work_on "$A" alice auth
  work_on "$B" bob billing
  git -C "$A" push -q origin main
  git -C "$B" pull -q --rebase origin main || fail "rebase conflicted on parallel workstreams"
  git -C "$B" push -q origin main || fail "push after rebase failed"
  assert_contains "$B/STATUS.md" 'owner: alice · Claude Code'
  assert_contains "$B/STATUS.md" 'owner: bob · Claude Code'
  assert_file "$B/log/2026-12-12-alice-auth.md"
  assert_file "$B/log/2026-12-12-bob-billing.md"
  assert_not_contains "$B/STATUS.md" '<<<<<<<'
}
