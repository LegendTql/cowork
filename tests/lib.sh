# shellcheck shell=bash
# shellcheck disable=SC2034  # COWORK_ROOT/RC/OUT/ERR are used by test files
# Test helpers. Sourced by tests/run.sh and by every tests/test_*.sh.

COWORK_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_TMP="${TEST_TMP:-$(mktemp -d)}"

fail() {
  printf 'assertion failed: %s\n' "$*" >&2
  exit 1
}

# new_repo [name] -> prints path of a fresh git repo (default name has a space)
new_repo() {
  local name="${1:-my repo}" parent
  parent="$(mktemp -d "$TEST_TMP/r.XXXXXX")"
  mkdir -p "$parent/$name"
  git -C "$parent/$name" init -q -b main
  git -C "$parent/$name" config user.name "Test User"
  git -C "$parent/$name" config user.email "test@example.com"
  git -C "$parent/$name" config commit.gpgsign false
  printf '%s\n' "$parent/$name"
}

# run cmd... -> sets RC, OUT (stdout), ERR (stderr); never aborts the test
run() {
  local errf
  errf="$(mktemp "$TEST_TMP/err.XXXXXX")"
  RC=0
  OUT="$("$@" 2>"$errf")" || RC=$?
  ERR="$(cat "$errf")"
}

assert_eq() {
  [ "$1" = "$2" ] || fail "${3:-values differ}: expected [$1] got [$2]"
}

assert_file() {
  [ -e "$1" ] || fail "expected file to exist: $1"
}

assert_no_file() {
  [ ! -e "$1" ] || fail "expected file to be absent: $1"
}

assert_contains() {
  grep -qF -- "$2" "$1" || fail "expected $1 to contain: $2"
}

assert_not_contains() {
  ! grep -qF -- "$2" "$1" || fail "expected $1 not to contain: $2"
}

# assert_count file line n : exact whole-line matches
assert_count() {
  local c
  c="$(grep -cxF -- "$2" "$1" || true)"
  assert_eq "$3" "$c" "count of line [$2] in $1"
}

assert_text_contains() {
  case "$1" in
    *"$2"*) ;;
    *) fail "expected text to contain [$2]; got: $1" ;;
  esac
}
