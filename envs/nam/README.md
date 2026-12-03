# NAM — neural amp modeler

- **venv**: `$MUSIC_AI_BASE/venv-nam` (Python 3.11, neural-amp-modeler **0.12.3**, torch 2.13.0+cu130)
- **models**: `/zero/ai/music/nam-models/*.nam` — currently one file,
  `Ceriatone-KingKong-Ch2-80s.nam`
- **entry point**: `venv-nam/bin/nam` and `nam-full` are **Tk GUIs**: they die
  with `_tkinter.TclError: no display name` even for `--help`. Headless use is
  the python API.

## Run

```bash
# GUI (needs $DISPLAY)
/zero/ai/music-ai/venv-nam/bin/nam

# headless: load a model and run a buffer through it
/zero/ai/music-ai/venv-nam/bin/python - <<'PY'
import torch
from nam.models import init_from_nam
model = init_from_nam("/zero/ai/music/nam-models/Ceriatone-KingKong-Ch2-80s.nam")
with torch.no_grad():
    print(tuple(model(torch.zeros(1, 4096)).shape))  # input is (batch, samples)
PY
```

## Measured (2026-12-03)

The model loads and the forward pass returns `(batch, samples)` on the CPU.

**Version constraint**: the only local `.nam` is in the pre-0.13 format (`head`
sits at the top of `config`, layers carry `head_bias`), so 0.13.0 and the git
HEAD reject it with
`KeyError: Each layer array config must include a 'head' object ...`.
0.12.3 loads it; keep the pin until the model is re-exported with a newer
trainer. `torch` is the `+cu130` wheel and sees no device, which is fine: NAM
inference is a plain convolution stack.

If a `nam`-style command ever goes into `$PATH`, it has to wrap the python API
(and take a model path), not the Tk entry point.
