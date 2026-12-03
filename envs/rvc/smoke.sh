#!/usr/bin/env bash
# Prove the RVC env imports its stack and still has the feature extractors.
set -euo pipefail
BASE="${MUSIC_AI_BASE:-/zero/ai/music-ai}"
ENV_DIR="$BASE/venv-rvc"
REPO_DIR="$BASE/Retrieval-based-Voice-Conversion-WebUI"

"$ENV_DIR/bin/python" - <<'PY'
import faiss  # noqa: F401  (retrieval index for the RVC pipeline)
import gradio  # noqa: F401  (webui dependency)
import librosa  # noqa: F401
import torch

print(f"deps ok: torch {torch.__version__}, faiss ok, gradio ok, librosa ok")
PY

for f in assets/hubert/hubert_base.pt assets/rmvpe/rmvpe.pt; do
  [ -f "$REPO_DIR/$f" ] || {
    echo "missing $REPO_DIR/$f" >&2
    exit 1
  }
done
if [ -d "$REPO_DIR/assets/weights" ] && [ -z "$(ls -A "$REPO_DIR/assets/weights")" ]; then
  echo "note: assets/weights is empty, no trained voice model to convert with"
fi
echo "PASS rvc"
