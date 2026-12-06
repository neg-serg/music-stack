# mtg — trained MTG/Essentia taggers

The runtime behind `music-mtg-tags`: `essentia-tensorflow` (the TensorFlow
build of essentia, which carries the `TensorflowPredict*` classes) plus the
model files in `/zero/ai/music-ai/mtg-models`.

| | |
| --- | --- |
| env | `/zero/ai/music-ai/venv-mtg` |
| Python | 3.12 (uv-managed) |
| size | 414 MiB |
| distributions | 4: `essentia-tensorflow 2.1b6.dev1389`, `numpy 2.5.4`, `PyYAML 6.0.3`, `six 1.17.0` |

Measured 2026-12-06: import plus both predictor classes work in ~1.3 s; the
models on disk are `discogs-effnet-bs64-1.pb` (backbone) with the
`genre_discogs400`, `mtg_jamendo_moodtheme` and `mtg_jamendo_instrument` heads.

## Why there is no `setup.sh` here

The venv is a side effect of the install that also fetches the models:
`scripts/music-mtg-setup.sh` creates the venv, installs
`essentia-tensorflow==2.1b6.dev1389` and then runs
`scripts/music-mtg-models.sh` against `mtg-models`. A `setup.sh` that only
replayed `requirements.txt` would be a second, drift-prone copy of that recipe
and would leave the tagger unusable without the heads.

Use:

```bash
scripts/music-mtg-setup.sh            # venv + model files
scripts/music-mtg-setup.sh --check    # read-only state report
```

The separate venv exists because the shared `venv-analysis` carries a plain
`essentia` build without the TensorFlow predictor classes, and swapping it
there would change the other music-AI tools.

## Notes

- TensorFlow's build has CUDA support and this host has no NVIDIA driver, so
  every import prints `failed call to cuInit` on stderr. It is noise, not a
  failure — `smoke.sh` asserts the classes, not the absence of the warning.
- `requirements.txt` is the pinned record, re-dumped after a rebuild.
