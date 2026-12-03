#!/usr/bin/env bash
# Encode/decode a buffer through a RAVE TorchScript model.
set -euo pipefail
BASE="${MUSIC_AI_BASE:-/zero/ai/music-ai}"
ENV_DIR="$BASE/venv-rave311"
MODEL="${RAVE_MODEL:-/zero/ai/music/rave/isis.ts}"

[ -f "$MODEL" ] || {
  echo "missing model: $MODEL" >&2
  exit 1
}
"$ENV_DIR/bin/python" - "$MODEL" <<'PY'
import sys

import torch

model = torch.jit.load(sys.argv[1], map_location="cpu")
sr = int(getattr(model, "sr", 48000))
with torch.no_grad():
    z = model.encode(torch.randn(1, 1, sr // 2))
    y = model.decode(z)
print(f"encode/decode ok: latent {tuple(z.shape)} -> audio {tuple(y.shape)}")
PY
echo "PASS rave"
