#!/usr/bin/env bash
# cowork: refresh the cowork rules block in AGENTS.md. Touches nothing else.
# https://github.com/LegendTql/cowork
#
# Usage (inside your git repo):
#   bash <(curl -fsSL https://raw.githubusercontent.com/LegendTql/cowork/main/update.sh)
#   bash path/to/cowork/update.sh
# Pin a release with COWORK_REF, e.g. COWORK_REF=v0.1.0.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)" || here=""
if [ -n "$here" ] && [ -f "$here/init.sh" ] && [ -f "$here/kit/VERSION" ]; then
  exec bash "$here/init.sh" --update "$@"
fi

# Run via curl: fetch init.sh from the same place and let it do the update.
base="${COWORK_BASE_URL:-https://raw.githubusercontent.com/LegendTql/cowork/${COWORK_REF:-main}}"
# Private temp dir, so nothing another user put in the shared temp dir is picked up.
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
curl -fsSL "$base/init.sh" -o "$tmp/init.sh" 2>/dev/null || {
  printf 'cowork: could not download %s; check your network or COWORK_REF\n' "$base/init.sh" >&2
  exit 1
}
bash "$tmp/init.sh" --update "$@"
