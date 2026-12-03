#!/usr/bin/env bash
# Load the GrooVAE humanize checkpoint through the checkout's own loader (CPU).
set -euo pipefail
BASE="${MUSIC_AI_BASE:-/zero/ai/music-ai}"
ENV_DIR="$BASE/venv-groovae"
REPO_DIR="$BASE/groovae"

[ -f "$REPO_DIR/groovae_humanize.pt" ] || {
  echo "missing checkpoint: $REPO_DIR/groovae_humanize.pt" >&2
  exit 1
}
"$ENV_DIR/bin/python" - "$REPO_DIR" <<'PY'
import sys

sys.path.insert(0, sys.argv[1])
import torch  # noqa: F401  (the loader builds a torch model)
from groove_humanize import load_model

model = load_model()
print(f"checkpoint loads: {type(model).__name__}")
PY
echo "PASS groovae"
