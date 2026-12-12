#!/usr/bin/env bash
# Run all tests: bash tests/run.sh [name-filter]
set -u
cd "$(dirname "$0")/.." || exit 1
TEST_TMP="$(mktemp -d)"
export TEST_TMP
trap 'rm -rf "$TEST_TMP"' EXIT

filter="${1:-}"
pass=0
failed=0

for file in tests/test_*.sh; do
  for t in $(grep -oE '^test_[A-Za-z0-9_]+\(\)' "$file" | tr -d '()'); do
    case "$t" in *"$filter"*) ;; *) continue ;; esac
    if out="$(bash -c 'set -euo pipefail; . tests/lib.sh; . "$1"; "$2"' _ "$file" "$t" 2>&1)"; then
      printf 'PASS %s\n' "$t"
      pass=$((pass + 1))
    else
      printf 'FAIL %s: %s\n' "$t" "$(printf '%s' "$out" | tail -n 5)"
      failed=$((failed + 1))
    fi
  done
done

if [ -z "$filter" ] && command -v shellcheck >/dev/null 2>&1; then
  scripts=""
  for s in init.sh update.sh tests/*.sh; do [ -f "$s" ] && scripts="$scripts $s"; done
  # shellcheck disable=SC2086
  if out="$(shellcheck -x $scripts 2>&1)"; then
    printf 'PASS shellcheck\n'
    pass=$((pass + 1))
  else
    printf 'FAIL shellcheck:\n%s\n' "$out"
    failed=$((failed + 1))
  fi
fi

printf '\n%d passed, %d failed\n' "$pass" "$failed"
[ "$failed" -eq 0 ]
