#!/usr/bin/env bash
# Prove the MOSS-Music env still holds the two versions its modeling code
# imports from. This is the whole reason the env owns its site-packages: the
# weights ship a custom `modeling_*.py` that imports Qwen3Model and
# WhisperEncoderLayer, which only exist in transformers 4.57.1.
set -euo pipefail
BASE="${MUSIC_AI_BASE:-/zero/ai/music-ai}"
ENV_DIR="$BASE/venv-moss"

"$ENV_DIR/bin/python" - <<'PY'
import torch
import transformers

if transformers.__version__ != "4.57.1":
    raise SystemExit(f"transformers {transformers.__version__} != 4.57.1 (the modeling code needs this pin)")
if not torch.__version__.startswith("2.9.1"):
    raise SystemExit(f"torch {torch.__version__} != 2.9.1")

print(f"deps ok: torch {torch.__version__}, transformers {transformers.__version__}")
PY
echo "PASS moss"
