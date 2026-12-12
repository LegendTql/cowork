# shellcheck shell=bash
# Consistency checks on the kit templates.

test_block_version_matches() {
  local v
  v="$(cat "$COWORK_ROOT/kit/VERSION")"
  head -n 1 "$COWORK_ROOT/kit/AGENTS.block.md" | grep -qF "<!-- cowork:begin v$v " \
    || fail "block begin marker does not carry v$v"
}

test_block_markers_once() {
  local b="$COWORK_ROOT/kit/AGENTS.block.md"
  assert_eq 1 "$(grep -c '^<!-- cowork:begin ' "$b")" "begin markers"
  assert_eq 1 "$(grep -cx '<!-- cowork:end -->' "$b")" "end markers"
  head -n 1 "$b" | grep -q '^<!-- cowork:begin v[0-9.]* (managed by update.sh, edit outside these markers) -->$' \
    || fail "line 1 is not the exact begin marker"
  assert_eq '<!-- cowork:end -->' "$(tail -n 1 "$b")" "last line"
}

test_block_short() {
  local n
  n="$(wc -l < "$COWORK_ROOT/kit/AGENTS.block.md")"
  [ "$n" -le 80 ] || fail "block has $n lines (max 80)"
}

test_manifest_files_exist() {
  local p
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    assert_file "$COWORK_ROOT/kit/$p"
  done < "$COWORK_ROOT/kit/MANIFEST"
}

test_agents_template_placeholder() {
  assert_count "$COWORK_ROOT/kit/AGENTS.md" '{{COWORK_BLOCK}}' 1
}

test_block_names_workstream_format() {
  assert_contains "$COWORK_ROOT/kit/AGENTS.block.md" 'kebab-case'
}
