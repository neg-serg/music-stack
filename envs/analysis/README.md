# analysis — MERT/CLAP embedding, tagging and description

The runtime behind the `music-embed`, `music-tags`, `music-describe` and
`audio-analysis` launchers: torch for the checkpoints, transformers for the
MERT and CLAP heads, librosa for decoding.

| | |
| --- | --- |
| env | `/zero/ai/music-ai/venv-analysis` |
| Python | 3.12.14, uv-managed (`~/.local/share/uv/python`) |
| size | 7.3 GiB |
| distributions | 107 |

Measured 2026-12-06: `torch 2.13.0+rocm7.1`, `torchaudio 2.11.0+rocm7.1`,
`torchvision 0.28.0+rocm7.1`, `transformers 5.16.1`, `librosa 0.11.0`,
`numpy 2.5.3`. The import takes about 5 s (ROCm libraries).

## Why there is no `setup.sh` here

The three torch packages are **local wheels**, not PyPI releases: they come from
the ROCm wheel set on `/zero/ai/music/tmp-dl`, and `scripts/music-ai-rocm.sh`
selects and installs them (matching `+rocm7.1` torchaudio/torchvision go with
it). `requirements.txt` is therefore the measured record of the environment —
`torch==2.13.0+rocm7.1` cannot be replayed from an index.

Rebuild path (the `+rocm7.1` lines are skipped on purpose — they are what the
last step installs, from the wheels):

```bash
nix shell nixpkgs#uv
uv venv --python 3.12 /zero/ai/music-ai/venv-analysis
grep -vE '^(torch|torchaudio|torchvision)==' envs/analysis/requirements.txt > /tmp/analysis-pins.txt
uv pip install --python /zero/ai/music-ai/venv-analysis/bin/python -r /tmp/analysis-pins.txt
scripts/music-ai-rocm.sh --venv /zero/ai/music-ai/venv-analysis
```

The last step is not optional: without it the venv has no `torch` at all, and
`pick_device()` in the payloads silently falls back to CPU.

## Notes

- The interpreter is a uv-managed 3.12, so `nix-collect-garbage` cannot break
  `bin/python` the way it broke the store-python venvs (that is what
  `scripts/fix-music-venvs.sh` repairs).
- `torch.cuda.is_available()` is false in a bare shell: the launchers export
  `LD_LIBRARY_PATH` into the ROCm tree. `smoke.sh` reports the device and does
  not fail on it — CPU is a supported mode.
