# moss — MOSS-Music-8B understanding

The runtime behind the `moss-music` launcher: the model's custom transformers
code on CPU torch, plus the bf16 weights the launcher loads.

| | |
| --- | --- |
| env | `/zero/ai/music-ai/venv-moss` |
| Python | 3.12 (uv-managed) |
| size | 620 MiB |
| distributions | 48 |

Measured 2026-12-06: `torch 2.9.1+cpu`, `torchaudio 2.9.1+cpu`,
`transformers 4.57.1`, `librosa 1.0.0`, `numpy 2.5.4`; import takes ~0.6 s.

## The version contract

The weights ship a custom `modeling_*.py` that imports `Qwen3Model` and
`WhisperEncoderLayer`, which exist in transformers **4.57.1** only; the shared
`venv-analysis` carries 5.16.1 for the MERT/CLAP stack, and the two cannot share
site-packages. `smoke.sh` asserts both pins, because a resolver upgrade that
looks harmless would break the model at load time with an ImportError.

`torch==2.9.1+cpu` comes from the PyTorch CPU index
(`https://download.pytorch.org/whl/cpu`) on purpose: the plain `torch==2.9.1`
resolves to the CUDA wheel and pulls ~3 GB of CUDA libraries onto a machine
without a CUDA device.

## Why there is no `setup.sh` here

The venv is a side effect of the install that also fetches the weights:
`scripts/moss-music-setup.sh` creates the venv (with the CPU index for torch),
installs transformers and the audio stack, and then downloads the Instruct
weights (18.1 GiB; `--set thinking|both` adds the chain-of-thought variant).
A `setup.sh` replaying `requirements.txt` would get torch from PyPI — the CUDA
wheel — and be a second copy of the recipe.

Use:

```bash
scripts/moss-music-setup.sh --only venv      # venv only
scripts/moss-music-setup.sh --only models    # weights only
scripts/moss-music-setup.sh --check          # read-only state report
```

There is no llama.cpp or audio.cpp path for this model (checked 2026-11-07), so
it runs the reference PyTorch code on CPU.
