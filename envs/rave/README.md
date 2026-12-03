# RAVE — neural audio autoencoder

- **venv**: `$MUSIC_AI_BASE/venv-rave311` (Python 3.12, acids-rave 2.3.1)
- **models**: `/zero/ai/music/rave/*.ts` — `isis.ts`, `sol_ordinario.ts`,
  `VCTK.ts`, `guitar_iil_b2048_r48000_z16.ts`, `crozzoli_*` (653 MB total)
- **payload**: `music-ai-libs/music_rave.py` (encode → decode to a wav) and
  `music_rave_vc.py` (voice conversion between two models)

## Run

```bash
# through the payload (interpreter, LD_LIBRARY_PATH and sample rate handled there)
/zero/ai/music-ai/venv-rave311/bin/python \
    "$(nix build --no-link --print-out-paths /etc/nixos#music-ai-libs)/lib/music_rave.py" \
    /zero/ai/music/rave/isis.ts in.wav out.wav

# or the model API directly
/zero/ai/music-ai/venv-rave311/bin/python - <<'PY'
import torch
m = torch.jit.load("/zero/ai/music/rave/isis.ts", map_location="cpu")
with torch.no_grad():
    print(tuple(m.decode(m.encode(torch.randn(1, 1, m.sr // 2))).shape))
PY
```

## Measured (2026-12-03)

The venv held only `_virtualenv.pth` and `_virtualenv.py` (the old
`venv-rave311`, while the working `venv-rave` was a python-3.14 astropy stack
with no `rave` at all), so `rave`/`rave-vc` failed with
`ModuleNotFoundError: librosa` and were removed from `/etc/nixos`. The env was
rebuilt from the old pins (`acids_rave-2.3.1` in
`venv-requirements/venv-rave311.txt`) with the CPU torch wheel; the smoke test
does one encode/decode through `isis.ts`.

The models are TorchScript exports, so `acids-rave` must match the export
version; 2.3.1 loads all five on disk.
