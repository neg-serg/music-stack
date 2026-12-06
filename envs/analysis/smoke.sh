#!/usr/bin/env bash
# Prove the analysis env imports its runtime: torch (the ROCm build in normal
# use), transformers for the MERT/CLAP heads and librosa for decoding.
#
# The GPU path is deliberately not asserted: `torch.cuda.is_available()` is
# false in a bare shell because the ROCm libraries reach the process through
# LD_LIBRARY_PATH, which the music-* launchers export. The CPU fallback is a
# supported mode (music-describe defaults to it), so the smoke reports the
# device instead of failing on it.
set -euo pipefail
BASE="${MUSIC_AI_BASE:-/zero/ai/music-ai}"
ENV_DIR="$BASE/venv-analysis"

"$ENV_DIR/bin/python" - <<'PY'
import librosa  # noqa: F401  (decoding for the MERT/CLAP payloads)
import torch
import transformers  # noqa: F401  (the model heads)

print(f"deps ok: torch {torch.__version__}, transformers {transformers.__version__}")
print(f"device: cuda={torch.cuda.is_available()} (the launchers export the ROCm LD_LIBRARY_PATH)")
PY
echo "PASS analysis"
