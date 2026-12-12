#!/usr/bin/env bash
# cowork: shared context for people and coding agents working on the same repo.
# https://github.com/LegendTql/cowork
#
# Usage (inside any git repo):
#   bash <(curl -fsSL https://raw.githubusercontent.com/LegendTql/cowork/main/init.sh)
#   bash init.sh            install the cowork kit (never overwrites existing files)
#   bash init.sh --update   refresh the cowork rules block in AGENTS.md (same as update.sh)
#   bash init.sh --help     show this help
set -euo pipefail

END_LINE='<!-- cowork:end -->'
POINTER='@AGENTS.md'
CHANGED=0
TOUCHED=""   # paths this run created or changed, for the commit hint
KIT=""
ROOT=""
BASE_URL="${COWORK_BASE_URL:-https://raw.githubusercontent.com/LegendTql/cowork/${COWORK_REF:-main}}"

say() { printf '%s\n' "$*"; }
die() { printf 'cowork: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'USAGE'
cowork: shared context for people and coding agents working on the same repo.

Usage (inside any git repo):
  bash <(curl -fsSL https://raw.githubusercontent.com/LegendTql/cowork/main/init.sh)
  bash init.sh            install the cowork kit (never overwrites existing files)
  bash init.sh --update   refresh the cowork rules block in AGENTS.md (same as update.sh)
  bash init.sh --help     show this help

Pin a release with COWORK_REF, e.g. COWORK_REF=v0.1.0.
USAGE
}

repo_root() {
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" \
    || die "not inside a git repository (run this from your project's folder)"
}

fetch() {
  curl -fsSL "$BASE_URL/$1" -o "$2" 2>/dev/null \
    || die "could not download kit from $BASE_URL (failed on $1); check your network or COWORK_REF"
}

# Sets KIT to a directory holding the kit files: the kit/ next to this script
# when run from a clone, otherwise a temp copy downloaded from BASE_URL.
# Everything is downloaded before the target repo is touched.
resolve_kit() {
  local here="" rel
  here="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)" || here=""
  # Trust a local kit only when this script is a real file inside a cowork clone.
  # Under bash <(curl ...) or curl | bash it is a pipe or stdin: download instead.
  if [ -f "${BASH_SOURCE[0]}" ] && [ -f "$here/init.sh" ] \
    && [ -f "$here/kit/MANIFEST" ] && [ -f "$here/kit/VERSION" ]; then
    KIT="$here/kit"
    return 0
  fi
  KIT="$(mktemp -d)"
  trap 'rm -rf "$KIT"' EXIT
  fetch kit/MANIFEST "$KIT/MANIFEST"
  fetch kit/VERSION "$KIT/VERSION"
  fetch kit/AGENTS.block.md "$KIT/AGENTS.block.md"
  while IFS= read -r rel || [ -n "$rel" ]; do
    rel="${rel%$'\r'}"
    [ -n "$rel" ] || continue
    mkdir -p "$(dirname "$KIT/$rel")"
    fetch "kit/$rel" "$KIT/$rel"
  done < "$KIT/MANIFEST"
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

# changed path : remember a path this run created or modified
changed() {
  CHANGED=1
  TOUCHED="$TOUCHED $1"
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
    changed AGENTS.md
  elif [ "$(marker_state "$f")" = "none" ]; then
    append_file "$f" "$KIT/AGENTS.block.md"
    say "appended cowork block to AGENTS.md"
    changed AGENTS.md
  else
    say "skipped AGENTS.md (cowork block present)"
  fi
}

ensure_pointer() {
  local rel="$1" f="$ROOT/$1"
  if [ ! -e "$f" ] && [ ! -L "$f" ]; then
    cp "$KIT/$rel" "$f"
    say "created $rel"
    changed "$rel"
  elif [ "$f" -ef "$ROOT/AGENTS.md" ]; then
    say "skipped $rel (same file as AGENTS.md)"
  elif grep -qxF -e "$POINTER" -e "$POINTER"$'\r' "$f"; then
    say "skipped $rel (already points to AGENTS.md)"
  else
    ends_with_newline "$f" || printf '\n' >> "$f"
    printf '\n%s\n' "$POINTER" >> "$f"
    say "appended $POINTER to $rel"
    changed "$rel"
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
  changed "$rel"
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

update_block() {
  local f="$ROOT/AGENTS.md" old new tmp
  [ -f "$f" ] || die "no AGENTS.md in this repo; run init.sh first"
  case "$(marker_state "$f")" in
    none) die "no cowork block in AGENTS.md; run init.sh first" ;;
    broken) die "AGENTS.md has a broken cowork block (needs exactly one begin and one end marker); fix it and re-run" ;;
  esac
  old="$(tr -d '\r' < "$f" | sed -n 's/^<!-- cowork:begin v\([^ ]*\) .*/\1/p')"
  new="$(cat "$KIT/VERSION")"
  tmp="$(mktemp "$ROOT/.cowork-update.XXXXXX")"
  # Replace begin..end (inclusive) with the kit block; keep every other byte.
  # If the file uses CRLF, write the new block with CRLF too.
  awk -v blk="$KIT/AGENTS.block.md" -v end="$END_LINE" '
    { line = $0; cr = sub(/\r$/, "", line) }
    !inblk && line ~ /^<!-- cowork:begin / {
      inblk = 1
      while ((getline b < blk) > 0) print b (cr ? "\r" : "")
      next
    }
    inblk { if (line == end) inblk = 0; next }
    { print }' "$f" > "$tmp"
  if cmp -s "$tmp" "$f"; then
    rm -f "$tmp"
    say "cowork block already up to date (v$new)"
    return 0
  fi
  cat "$tmp" > "$f"
  rm -f "$tmp"
  say "updated cowork block v$old -> v$new"
  say "Next:"
  say "  git commit -m \"chore: update cowork to v$new\" -- AGENTS.md && git push"
}

report() {
  if [ "$CHANGED" -eq 0 ]; then
    say "nothing to do: cowork is already installed"
    return 0
  fi
  say ""
  say "cowork $(cat "$KIT/VERSION") installed. Next, commit just these files:"
  say "  git add --$TOUCHED && git commit -m \"chore: add cowork\" --$TOUCHED && git push"
  say "Then tell your agent: \"start session\"."
}

main() {
  local mode=install arg
  for arg in "$@"; do
    case "$arg" in
      -h | --help) usage; exit 0 ;;
    esac
  done
  for arg in "$@"; do
    case "$arg" in
      --update) mode=update ;;
      *) printf 'cowork: unknown option: %s\n\n' "$arg" >&2; usage >&2; exit 1 ;;
    esac
  done
  repo_root
  resolve_kit
  if [ "$mode" = update ]; then
    update_block
  else
    install_all
    report
  fi
}

main "$@"
