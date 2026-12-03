#!/usr/bin/env bash
# Report the state of every environment this repository owns.
#
#   ./status.sh           presence + smoke test per env
#   ./status.sh --quick   presence only
#
# Exit code: 0 when every env with a smoke test passes, 1 otherwise.
set -uo pipefail

BASE="${MUSIC_AI_BASE:-/zero/ai/music-ai}"
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
quick=0
[ "${1:-}" = "--quick" ] && quick=1

fail=0
printf '%-12s %-14s %-8s %s\n' TOOL ENV PRESENT CHECK
for dir in "$HERE"/envs/*/; do
  tool=$(basename "$dir")
  if [ ! -f "$dir/env.conf" ]; then
    printf '%-12s %-14s %-8s %s\n' "$tool" - - "docs only (no env)"
    continue
  fi
  # shellcheck source=/dev/null
  . "$dir/env.conf"
  if [ -d "$BASE/$ENV_DIR" ]; then present=yes; else present=no; fail=1; fi
  check=-
  out=""
  if [ "$quick" = 0 ]; then
    if [ ! -x "$dir/smoke.sh" ]; then
      check="no smoke"
    elif out=$("$dir/smoke.sh" 2>&1); then
      check=pass
    else
      check=FAIL
      fail=1
    fi
  fi
  printf '%-12s %-14s %-8s %s\n' "$tool" "$ENV_DIR" "$present" "$check"
  if [ "$check" = FAIL ]; then
    printf '%s\n' "$out" | tail -3 | sed 's/^/    /'
  fi
done
exit "$fail"
