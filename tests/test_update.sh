# shellcheck shell=bash disable=SC2164  # tests run under set -e; a failed cd aborts the test
# update.sh / init.sh --update.

UPDATE="$COWORK_ROOT/update.sh"

old_block() {
  printf '%s\n' '<!-- cowork:begin v0.0.1 (managed by update.sh, edit outside these markers) -->' \
    'old rule' '<!-- cowork:end -->'
}

test_update_replaces_only_block() {
  local r v
  v="$(cat "$COWORK_ROOT/kit/VERSION")"
  r="$(new_repo)"
  { printf 'TOP\nmy notes\n'; old_block; printf 'BOTTOM\nmore\n'; } > "$r/AGENTS.md"
  cd "$r"
  run bash "$UPDATE"
  assert_eq 0 "$RC" "exit code ($ERR)"
  assert_eq "$(printf 'TOP\nmy notes')" "$(head -n 2 AGENTS.md)" "content above block"
  assert_eq "$(printf 'BOTTOM\nmore')" "$(tail -n 2 AGENTS.md)" "content below block"
  assert_not_contains AGENTS.md 'old rule'
  assert_count AGENTS.md "$(head -n 1 "$COWORK_ROOT/kit/AGENTS.block.md")" 1
  assert_text_contains "$OUT" "v0.0.1 -> v$v"
  # block is byte-identical to the kit's
  assert_eq "$(cat "$COWORK_ROOT/kit/AGENTS.block.md")" "$(sed -n '3,$p' AGENTS.md | sed '$d' | sed '$d')" "block content"
}

test_update_noop() {
  local r
  r="$(new_repo)"
  cd "$r"
  bash "$COWORK_ROOT/init.sh" >/dev/null
  git add -A && git commit -q -m init
  run bash "$UPDATE"
  assert_eq 0 "$RC" "exit code ($ERR)"
  assert_text_contains "$OUT" "already up to date"
  assert_eq "" "$(git status --porcelain)" "files changed"
}

test_update_without_markers() {
  local r
  r="$(new_repo)"
  printf 'hello\n' > "$r/AGENTS.md"
  cd "$r"
  run bash "$UPDATE"
  assert_eq 1 "$RC" "exit code"
  assert_text_contains "$ERR" "run init.sh first"
  assert_eq "hello" "$(cat AGENTS.md)" "AGENTS.md modified"
}

test_update_missing_agents_md() {
  local r
  r="$(new_repo)"
  cd "$r"
  run bash "$UPDATE"
  assert_eq 1 "$RC" "exit code"
  assert_text_contains "$ERR" "run init.sh first"
}

test_update_crlf() {
  local r
  r="$(new_repo)"
  { printf 'TOP\r\n'; old_block | sed 's/$/\r/'; printf 'BOTTOM\r\n'; } > "$r/AGENTS.md"
  cd "$r"
  run bash "$UPDATE"
  assert_eq 0 "$RC" "exit code ($ERR)"
  assert_not_contains AGENTS.md 'old rule'
  assert_contains AGENTS.md 'Cowork protocol'
  assert_eq "$(printf 'TOP\r')" "$(head -n 1 AGENTS.md)" "line above kept byte-identical"
}

test_update_broken_block() {
  local r
  r="$(new_repo)"
  { old_block; old_block; } > "$r/AGENTS.md"
  cp "$r/AGENTS.md" "$TEST_TMP/before"
  cd "$r"
  run bash "$UPDATE"
  assert_eq 1 "$RC" "exit code"
  assert_text_contains "$ERR" "broken cowork block"
  cmp -s "$TEST_TMP/before" AGENTS.md || fail "AGENTS.md modified"
}

test_update_help_does_not_update() {
  local r
  r="$(new_repo)"
  old_block > "$r/AGENTS.md"
  cd "$r"
  run bash "$UPDATE" --help
  assert_eq 0 "$RC" "exit code"
  assert_text_contains "$OUT" "Usage"
  assert_contains AGENTS.md 'old rule'
}

test_update_commit_hint_only_agents_md() {
  local r
  r="$(new_repo)"
  old_block > "$r/AGENTS.md"
  cd "$r"
  run bash "$UPDATE"
  assert_text_contains "$OUT" '-- AGENTS.md'
  case "$OUT" in *"commit -am"*|*"git add -A"*) fail "update hint stages unrelated files" ;; esac
}
