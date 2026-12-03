#!/usr/bin/env bash
# Recreate the rave environment from the pins next to this script.
#
#   ./setup.sh           create $MUSIC_AI_BASE/venv-rave311 (refuses if it exists)
#   ./setup.sh --force   wipe it first
#
# Needs network and uv (nix shell nixpkgs#uv).
set -euo pipefail
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
BASE="${MUSIC_AI_BASE:-/zero/ai/music-ai}"
ENV_DIR="$BASE/venv-rave311"
EXISTING=0
[ -f "$ENV_DIR/pyvenv.cfg" ] && EXISTING=1
[ "$EXISTING" = 0 ] && [ -d "$ENV_DIR" ] && EXISTING=1

command -v uv > /dev/null || {
  echo "uv not found: run this inside `nix shell nixpkgs#uv`" >&2
  exit 1
}
if [ "$EXISTING" = 1 ]; then
  if [ "${1:-}" = "--force" ]; then
    rm -rf -- "$ENV_DIR"
  else
    echo "$ENV_DIR already exists; pass --force to recreate" >&2
    exit 1
  fi
fi
uv venv --python 3.12 "$ENV_DIR"
# torch==2.13.0+cpu only exists on the PyTorch CPU index, the rest on PyPI.
uv pip install --python "$ENV_DIR/bin/python" \
  --index-url https://download.pytorch.org/whl/cpu \
  --extra-index-url https://pypi.org/simple \
  -r "$HERE/requirements.txt"
echo "created $ENV_DIR"
