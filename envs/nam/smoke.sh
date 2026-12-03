#!/usr/bin/env bash
# Load a .nam model and push a buffer through it, headless.
set -euo pipefail
BASE="${MUSIC_AI_BASE:-/zero/ai/music-ai}"
ENV_DIR="$BASE/venv-nam"
MODEL="${NAM_MODEL:-/zero/ai/music/nam-models/Ceriatone-KingKong-Ch2-80s.nam}"

[ -f "$MODEL" ] || {
  echo "missing model: $MODEL" >&2
  exit 1
}
"$ENV_DIR/bin/python" - "$MODEL" <<'PY'
import json
import sys

import torch
from nam.models import init_from_nam

with open(sys.argv[1]) as fp:
    config = json.load(fp)
model = init_from_nam(config)
with torch.no_grad():
    out = model(torch.zeros(1, 4096))
assert tuple(out.shape) == (1, 4096), out.shape
print(f"forward ok: {tuple(out.shape)}")
PY
echo "PASS nam"
