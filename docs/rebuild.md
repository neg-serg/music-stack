# How the environments are built

Everything lives under `/zero/ai/music-ai` (ZFS `zero`, user `neg`). The Nix
side is not involved: these are `uv` venvs over upstream repositories, plus
model weights on the same pool. The launchers in `/etc/nixos/packages/local-bin`
only carry `LD_LIBRARY_PATH` and point at the pins below.

## Bootstrapping

```bash
nix shell nixpkgs#uv
export MUSIC_AI_BASE=/zero/ai/music-ai
envs/<tool>/setup.sh --force
```

`setup.sh` runs `uv venv --python <X.Y>` and installs the exact pins from
`requirements.txt`. Python versions are per env and matter: `venv-nam` is 3.11
because `neural-amp-modeler` 0.13.0 is pinned there, everything else is 3.12.

## Pins

`requirements.txt` files are `importlib.metadata` dumps from the working venv,
one `name==version` per line, sorted case-insensitively. They are generated,
not written by hand:

```bash
"$MUSIC_AI_BASE/venv-rvc/bin/python" - <<'PY' > envs/rvc/requirements.txt
from importlib.metadata import distributions
for name, version in sorted(
    {(d.metadata["Name"], d.version) for d in distributions() if d.metadata["Name"]},
    key=lambda p: p[0].lower(),
):
    print(f"{name}=={version}")
PY
```

`/zero/ai/music-ai/venv-requirements/*.txt` predates this and is a directory
listing (package directories plus `AUTHORS`, `entry_points.txt`); it proved
useful only to recover intent, e.g. `acids_rave-2.3.1` in `venv-rave311.txt`.

## torch on this host

The AMD card has no CUDA: a `+rocmXX` wheel is the GPU path, a `+cuXXX` wheel
runs on the CPU. Measured on 2026-12-03:

- `venv-rvc`: `torch 2.13.0+rocm7.1`, `torch.cuda.is_available()` is true,
  wheels come from `https://download.pytorch.org/whl/rocm7.1`;
- `venv-groovae`: `torch 2.14.0+cu130`, i.e. CPU only — GrooVAE inference is a
  single forward pass, so this is acceptable;
- `venv-rave311`: rebuilt on 2026-12-03 with the CPU wheel from PyPI; RAVE is
  an amortised autoencoder and encode/decode of a 30 s clip is fast enough on
  the CPU. Switch the pins to a ROCm wheel only with a measurement.

## Runtime libraries

pip torch wheels link against the system `libstdc++`, `libz` and `libzstd`,
which NixOS does not provide on the default loader path. The launchers export:

```
LD_LIBRARY_PATH=<gcc.cc.lib>/lib:<zlib>/lib:<zstd.out>/lib:$LD_LIBRARY_PATH
```

Reproducing an env by hand therefore needs the same, otherwise `import torch`
fails with `libstdc++.so.6: cannot open shared object file`. `smoke.sh` scripts
do not set it: they are meant to run under the same shell as the launchers, so
a missing library shows up as a failure instead of being masked.

## caches and side effects

- `NUMBA_CACHE_DIR` must be writable. Under a sandboxed session with a
  read-only `$HOME` numba cannot create its locator and librosa/pymatting die
  with `cannot cache function ... no locator available`; that is a sandbox
  artifact, not a broken env (`NUMBA_CACHE_DIR=/tmp/numba` fixes it).
- `HF_HOME` for the music envs points at `$MUSIC_AI_BASE/hf`; the audio caption
  models (`music-flamingo`) live in `$MUSIC_AI_BASE/music-flamingo`.
- Weights are never downloaded by `smoke.sh`: every test uses what is on disk.

## Adding an environment

1. `envs/<tool>/env.conf` with `ENV_DIR=venv-<name>`.
2. `requirements.txt` dumped from a working venv.
3. `setup.sh` from an existing env (same body, different `ENV_DIR`/Python).
4. `smoke.sh` that fails loudly and prints one `PASS` line on success.
5. `README.md`: entry point, weights, measured notes, date of the last rebuild.
6. `./status.sh` must show `pass` before anything in `/etc/nixos` links it.
