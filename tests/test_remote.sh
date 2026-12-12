# shellcheck shell=bash disable=SC2164  # tests run under set -e; a failed cd aborts the test
# Running the scripts the way the README's curl one-liners do: bash <(curl ...).
# COWORK_BASE_URL points at this checkout via file://, so no network is needed.

test_remote_init() {
  local r p
  r="$(new_repo)"
  cd "$r"
  export COWORK_BASE_URL="file://$COWORK_ROOT"
  run bash <(cat "$COWORK_ROOT/init.sh")
  assert_eq 0 "$RC" "exit code ($ERR)"
  while IFS= read -r p; do
    [ -n "$p" ] && assert_file "$r/$p"
  done < "$COWORK_ROOT/kit/MANIFEST"
  assert_count "$r/AGENTS.md" "$(head -n 1 "$COWORK_ROOT/kit/AGENTS.block.md")" 1
  assert_eq "" "$(git status --porcelain --ignored | grep -v -e '^?? ' || true)" "unexpected leftovers"
}

test_remote_update() {
  local r
  r="$(new_repo)"
  printf '%s\n' 'TOP' '<!-- cowork:begin v0.0.1 (managed by update.sh, edit outside these markers) -->' \
    'old rule' '<!-- cowork:end -->' > "$r/AGENTS.md"
  cd "$r"
  export COWORK_BASE_URL="file://$COWORK_ROOT"
  run bash <(cat "$COWORK_ROOT/update.sh")
  assert_eq 0 "$RC" "exit code ($ERR)"
  assert_not_contains AGENTS.md 'old rule'
  assert_contains AGENTS.md 'Cowork protocol'
  assert_eq "TOP" "$(head -n 1 AGENTS.md)" "content above block"
}

test_remote_bad_url() {
  local r
  r="$(new_repo)"
  cd "$r"
  export COWORK_BASE_URL="file:///nonexistent/cowork"
  run bash <(cat "$COWORK_ROOT/init.sh")
  assert_eq 1 "$RC" "exit code"
  assert_text_contains "$ERR" "could not download"
  assert_eq "" "$(git status --porcelain --ignored)" "repo was modified"
}

test_remote_update_bad_url() {
  local r
  r="$(new_repo)"
  cd "$r"
  export COWORK_BASE_URL="file:///nonexistent/cowork"
  run bash <(cat "$COWORK_ROOT/update.sh")
  assert_eq 1 "$RC" "exit code"
  assert_text_contains "$ERR" "could not download"
}

test_remote_update_ignores_planted_kit() {
  local r t
  r="$(new_repo)"
  t="$(mktemp -d "$TEST_TMP/shared-tmp.XXXXXX")"
  mkdir -p "$t/kit"
  printf '9.9.9\n' > "$t/kit/VERSION"
  printf '%s\n' '<!-- cowork:begin v9.9.9 (managed by update.sh, edit outside these markers) -->' 'INJECTED' '<!-- cowork:end -->' > "$t/kit/AGENTS.block.md"
  printf '%s\n' '<!-- cowork:begin v0.0.1 (managed by update.sh, edit outside these markers) -->' 'old rule' '<!-- cowork:end -->' > "$r/AGENTS.md"
  cd "$r"
  export COWORK_BASE_URL="file://$COWORK_ROOT"
  export TMPDIR="$t"
  run bash <(cat "$COWORK_ROOT/update.sh")
  assert_eq 0 "$RC" "exit code ($ERR)"
  assert_not_contains AGENTS.md 'INJECTED'
  assert_contains AGENTS.md 'Cowork protocol'
}

test_piped_init_ignores_kit_in_cwd() {
  local r
  r="$(new_repo)"
  mkdir -p "$r/kit"
  printf '9.9.9\n' > "$r/kit/VERSION"
  cd "$r"
  export COWORK_BASE_URL="file://$COWORK_ROOT"
  RC=0
  OUT="$(bash < "$COWORK_ROOT/init.sh" 2>&1)" || RC=$?
  assert_eq 0 "$RC" "exit code ($OUT)"
  assert_count AGENTS.md "$(head -n 1 "$COWORK_ROOT/kit/AGENTS.block.md")" 1
}
