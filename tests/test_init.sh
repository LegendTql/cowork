# shellcheck shell=bash disable=SC2164  # tests run under set -e; a failed cd aborts the test
# init.sh install mode.

INIT="$COWORK_ROOT/init.sh"

begin_line() {
  head -n 1 "$COWORK_ROOT/kit/AGENTS.block.md"
}

test_not_git_repo() {
  local d
  d="$(mktemp -d "$TEST_TMP/plain.XXXXXX")"
  cd "$d"
  run bash "$INIT"
  assert_eq 1 "$RC" "exit code"
  assert_text_contains "$ERR" "not inside a git repository"
  assert_eq "" "$(ls -A "$d")" "nothing written"
}

test_fresh_repo_tree() {
  local r p
  r="$(new_repo)"
  cd "$r"
  run bash "$INIT"
  assert_eq 0 "$RC" "exit code ($ERR)"
  while IFS= read -r p; do
    [ -n "$p" ] && assert_file "$r/$p"
  done < "$COWORK_ROOT/kit/MANIFEST"
  assert_count "$r/AGENTS.md" "$(begin_line)" 1
  assert_count "$r/AGENTS.md" '<!-- cowork:end -->' 1
  assert_not_contains "$r/AGENTS.md" '{{COWORK_BLOCK}}'
  assert_contains "$r/AGENTS.md" '## Project notes'
  assert_text_contains "$OUT" "created STATUS.md"
  assert_text_contains "$OUT" 'git commit -m "chore: add cowork"'
}

test_existing_files_kept() {
  local r
  r="$(new_repo)"
  printf '# Mine\nkeep me' > "$r/AGENTS.md"
  printf 'my rules' > "$r/CLAUDE.md"
  cd "$r"
  run bash "$INIT"
  assert_eq 0 "$RC" "exit code ($ERR)"
  assert_count "$r/AGENTS.md" 'keep me' 1
  assert_count "$r/AGENTS.md" '# Mine' 1
  assert_count "$r/AGENTS.md" "$(begin_line)" 1
  assert_count "$r/CLAUDE.md" 'my rules' 1
  assert_count "$r/CLAUDE.md" '@AGENTS.md' 1
  assert_text_contains "$OUT" "appended cowork block to AGENTS.md"
  assert_text_contains "$OUT" "appended @AGENTS.md to CLAUDE.md"
}

test_idempotent() {
  local r
  r="$(new_repo)"
  cd "$r"
  run bash "$INIT"
  assert_eq 0 "$RC" "first run ($ERR)"
  git add -A && git commit -q -m init
  run bash "$INIT"
  assert_eq 0 "$RC" "second run ($ERR)"
  assert_eq "" "$(git status --porcelain)" "second run changed files"
  assert_text_contains "$OUT" "nothing to do"
}

test_from_subdirectory() {
  local r
  r="$(new_repo)"
  mkdir -p "$r/sub/dir"
  cd "$r/sub/dir"
  run bash "$INIT"
  assert_eq 0 "$RC" "exit code ($ERR)"
  assert_file "$r/STATUS.md"
  assert_no_file "$r/sub/dir/STATUS.md"
}

test_broken_block() {
  local r
  r="$(new_repo)"
  printf '%s\nhalf a block\n' "$(begin_line)" > "$r/AGENTS.md"
  cp "$r/AGENTS.md" "$TEST_TMP/before"
  cd "$r"
  run bash "$INIT"
  assert_eq 1 "$RC" "exit code"
  assert_text_contains "$ERR" "broken cowork block"
  cmp -s "$TEST_TMP/before" "$r/AGENTS.md" || fail "AGENTS.md was modified"
  assert_no_file "$r/STATUS.md"
}

# Lines init.sh suggests after "add these lines to .gitignore and re-run:"
suggested_lines() {
  printf '%s\n' "$1" | awk 'found { print } /add these lines to \.gitignore/ { found = 1 }'
}

# check_ignore_cycle pattern [apply-fix]
check_ignore_cycle() {
  local pattern="$1" apply="${2:-}" r
  r="$(new_repo)"
  printf '%s\n' "$pattern" > "$r/.gitignore"
  cd "$r"
  run bash "$INIT"
  assert_eq 1 "$RC" "exit code with $pattern ignored"
  assert_text_contains "$ERR" '!/log/*.md'
  assert_no_file "$r/STATUS.md"
  assert_no_file "$r/AGENTS.md"
  [ -n "$apply" ] || return 0
  suggested_lines "$ERR" >> "$r/.gitignore"
  run bash "$INIT"
  assert_eq 0 "$RC" "exit code after applying suggestion ($ERR)"
  if git check-ignore -q log/README.md; then fail "log/README.md still ignored"; fi
}

test_ignored_log_blocks() {
  check_ignore_cycle '/log/*'
}

test_suggested_fix_works() {
  check_ignore_cycle '/log/*' apply
}

test_ignored_dir_form() {
  check_ignore_cycle 'log/' apply
}

test_ignored_doc_and_status() {
  local r
  r="$(new_repo)"
  printf 'doc/\nSTATUS.md\n' > "$r/.gitignore"
  cd "$r"
  run bash "$INIT"
  assert_eq 1 "$RC" "exit code"
  assert_text_contains "$ERR" '!/doc/**'
  assert_text_contains "$ERR" '!/STATUS.md'
  suggested_lines "$ERR" >> "$r/.gitignore"
  run bash "$INIT"
  assert_eq 0 "$RC" "after fix ($ERR)"
  if git check-ignore -q doc/README.md; then fail "doc/README.md still ignored"; fi
  if git check-ignore -q STATUS.md; then fail "STATUS.md still ignored"; fi
}

test_help() {
  run bash "$INIT" --help
  assert_eq 0 "$RC" "exit code"
  assert_text_contains "$OUT" "--update"
  case "$OUT" in *"set -euo"*) fail "help leaks script code" ;; esac
  run bash <(cat "$INIT") --help
  assert_text_contains "$OUT" "--update"
}
