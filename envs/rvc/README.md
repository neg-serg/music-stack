# RVC — retrieval-based voice conversion

- **venv**: `$MUSIC_AI_BASE/venv-rvc` (Python 3.12, torch 2.13.0+rocm7.1, faiss-cpu, gradio)
- **upstream checkout**: `$MUSIC_AI_BASE/Retrieval-based-Voice-Conversion-WebUI`
- **weights**: `assets/hubert/hubert_base.pt` and `assets/rmvpe/rmvpe.pt` are
  present; `assets/weights/` is empty, so there is no trained voice model yet.

## Run

```bash
cd /zero/ai/music-ai/Retrieval-based-Voice-Conversion-WebUI
../venv-rvc/bin/python webui.py          # gradio UI, prints a local URL
../venv-rvc/bin/python realtime_gui.py   # needs a display
```

`infer/` holds the batch pipeline if the web UI is not wanted.

## Measured (2026-12-03)

`import torch, faiss, librosa, gradio` succeeds. `torch.cuda.is_available()`
is **False** with and without `/run/opengl-driver/lib` in `LD_LIBRARY_PATH`,
even though the wheel is the ROCm one: the host registers 0 devices for this
build. Treat the env as CPU-only until that is investigated; 30 s of audio on
the CPU is the realistic budget.

Before conversion is possible, train or fetch a voice model into
`assets/weights/` (that directory being empty is the one missing piece).
