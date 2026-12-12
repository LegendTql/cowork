#!/usr/bin/env bash
# cowork: refresh the cowork rules block in AGENTS.md. Touches nothing else.
# https://github.com/LegendTql/cowork
#
# Usage (inside your git repo):
#   bash update.sh
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)" || here=""
if [ -n "$here" ] && [ -f "$here/init.sh" ] && [ -f "$here/kit/VERSION" ]; then
  exec bash "$here/init.sh" --update "$@"
fi
printf 'cowork: init.sh not found next to update.sh\n' >&2
exit 1
