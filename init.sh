#!/usr/bin/env bash
# cowork: shared context for people and coding agents working on the same repo.
# https://github.com/LegendTql/cowork
#
# Usage (inside any git repo):
#   bash init.sh            install the cowork kit (never overwrites existing files)
#   bash init.sh --help     show this help
set -euo pipefail

END_LINE='<!-- cowork:end -->'
POINTER='@AGENTS.md'
CHANGED=0
KIT=""
ROOT=""

say() { printf '%s\n' "$*"; }
die() { printf 'cowork: %s\n' "$*" >&2; exit 1; }

usage() {
  sed -n '2,8p' "${BASH_SOURCE[0]}" 2>/dev/null | sed 's/^# \{0,1\}//'
}

repo_root() {
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" \
    || die "not inside a git repository (run this from your project's folder)"
}

# Sets KIT to a directory holding the kit files.
resolve_kit() {
  local here=""
  here="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)" || here=""
  if [ -n "$here" ] && [ -f "$here/kit/VERSION" ]; then
    KIT="$here/kit"
    return 0
  fi
  die "kit/ not found next to init.sh"
}

# Prints none | ok | broken for the cowork markers in a file (CR-tolerant).
marker_state() {
  awk -v end="$END_LINE" '
    { sub(/\r$/, "") }
    /^<!-- cowork:begin / { b++; if (!bl) bl = NR }
    $0 == end { e++; el = NR }
    END {
      if (b == 0 && e == 0) print "none"
      else if (b == 1 && e == 1 && bl < el) print "ok"
      else print "broken"
    }' "$1"
}

ends_with_newline() {
  [ ! -s "$1" ] || [ -z "$(tail -c 1 "$1")" ]
}

# append_file target source : blank line, then source's content, on fresh lines
append_file() {
  ends_with_newline "$1" || printf '\n' >> "$1"
  printf '\n' >> "$1"
  cat "$2" >> "$1"
}

render_agents() {
  awk -v blk="$KIT/AGENTS.block.md" '
    $0 == "{{COWORK_BLOCK}}" { while ((getline line < blk) > 0) print line; next }
    { print }' "$KIT/AGENTS.md" > "$1"
}

ensure_agents_block() {
  local f="$ROOT/AGENTS.md"
  if [ ! -e "$f" ]; then
    render_agents "$f"
    say "created AGENTS.md"
    CHANGED=1
  elif [ "$(marker_state "$f")" = "none" ]; then
    append_file "$f" "$KIT/AGENTS.block.md"
    say "appended cowork block to AGENTS.md"
    CHANGED=1
  else
    say "skipped AGENTS.md (cowork block present)"
  fi
}

ensure_pointer() {
  local rel="$1" f="$ROOT/$1"
  if [ ! -e "$f" ]; then
    cp "$KIT/$rel" "$f"
    say "created $rel"
    CHANGED=1
  elif tr -d '\r' < "$f" | grep -qxF "$POINTER"; then
    say "skipped $rel (already points to AGENTS.md)"
  else
    ends_with_newline "$f" || printf '\n' >> "$f"
    printf '\n%s\n' "$POINTER" >> "$f"
    say "appended $POINTER to $rel"
    CHANGED=1
  fi
}

install_file() {
  local rel="$1" f="$ROOT/$1"
  if [ -e "$f" ]; then
    say "skipped $rel (exists)"
    return 0
  fi
  mkdir -p "$(dirname "$f")"
  cp "$KIT/$rel" "$f"
  say "created $rel"
  CHANGED=1
}

# Stops (writing nothing) if .gitignore would hide cowork files from git.
check_ignored() {
  local fixes="" probe
  for probe in log/README.md doc/README.md STATUS.md; do
    if git -C "$ROOT" check-ignore -q "$probe"; then
      case "$probe" in
        log/*) fixes="$fixes!/log/"$'\n''!/log/*.md'$'\n' ;;
        doc/*) fixes="$fixes!/doc/"$'\n''!/doc/**'$'\n' ;;
        STATUS.md) fixes="$fixes!/STATUS.md"$'\n' ;;
      esac
    fi
  done
  if [ -n "$fixes" ]; then
    printf 'cowork: your .gitignore would hide cowork files from git, so they would never be shared.\n' >&2
    printf 'cowork: nothing was changed. add these lines to .gitignore and re-run:\n%s' "$fixes" >&2
    exit 1
  fi
}

# Fails before anything is written if the install cannot be done cleanly.
preflight() {
  check_ignored
  if [ -e "$ROOT/AGENTS.md" ] && [ "$(marker_state "$ROOT/AGENTS.md")" = "broken" ]; then
    die "AGENTS.md has a broken cowork block (needs exactly one begin and one end marker); fix it and re-run"
  fi
}

install_all() {
  local rel
  preflight
  while IFS= read -r rel || [ -n "$rel" ]; do
    rel="${rel%$'\r'}"
    [ -n "$rel" ] || continue
    case "$rel" in
      AGENTS.md) ensure_agents_block ;;
      CLAUDE.md | GEMINI.md) ensure_pointer "$rel" ;;
      *) install_file "$rel" ;;
    esac
  done < "$KIT/MANIFEST"
}

report() {
  if [ "$CHANGED" -eq 0 ]; then
    say "nothing to do: cowork is already installed"
    return 0
  fi
  say ""
  say "cowork $(cat "$KIT/VERSION") installed. Next:"
  say "  git add -A && git commit -m \"chore: add cowork\" && git push"
  say "Then tell your agent: \"start session\"."
}

main() {
  case "${1:-}" in
    "") ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; exit 1 ;;
  esac
  repo_root
  resolve_kit
  install_all
  report
}

main "$@"
