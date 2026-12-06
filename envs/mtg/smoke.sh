#!/usr/bin/env bash
# Prove the MTG tagger env can build the EffNet-Discogs predictors.
#
# TensorFlow prints a "failed call to cuInit" warning on this host (its build
# has CUDA support, there is no NVIDIA driver); the import still succeeds, so
# only the classes the tagger calls are asserted.
set -euo pipefail
BASE="${MUSIC_AI_BASE:-/zero/ai/music-ai}"
ENV_DIR="$BASE/venv-mtg"

"$ENV_DIR/bin/python" - <<'PY'
import essentia
from essentia.standard import (  # noqa: F401  (the classes music-mtg-tags builds)
    TensorflowPredict2D,
    TensorflowPredictEffnetDiscogs,
)

print(f"deps ok: essentia {essentia.__version__}, EffNet-Discogs + 2D predictors present")
PY
echo "PASS mtg"
