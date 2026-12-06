# music-stack

Provisioning, pins and smoke tests for the Python environments the music-AI
work on trantor runs out of `/zero/ai/music-ai`, plus the cross-cutting
operations around them: the GPU torch swap, the model mirrors, the venv repair
and the derived state (similarity index, tags, playlists).

The payload code those environments import lives in `libs/` together with the
launchers; the NixOS tree only links the launchers it actually uses and renders
their substitutions.
This repository exists so a venv, its pins and the proof that it still runs have
a home of their own instead of living in a HOWTO that disappears with the next
documentation reshuffle.

## Layout

```
envs/<tool>/
  README.md         what the tool is, how to run it, what was measured
  env.conf          ENV_DIR=<name under /zero/ai/music-ai>
  requirements.txt  exact pins (importlib.metadata dump), not a wish list
  setup.sh          create the venv from the pins (--force to wipe); only
                    where every pin replays from PyPI
  smoke.sh          cheapest offline proof that the env still works
scripts/
  music-ai-rocm.sh  swap the CUDA torch wheels for the local ROCm set
  music-ai-status.sh  one report on the whole stack, doubles as a to-do list
  music-refresh.sh  MERT index -> MTG tags -> mood/genre playlists, incremental
  music-mtg-setup.sh  create venv-mtg with essentia-tensorflow
  music-mtg-models.sh  fetch the EffNet-Discogs backbone and the MTG heads
  moss-music-setup.sh  venv-moss plus the MOSS-Music-8B bf16 weights
  audio-cpp-models.sh  fetch the Audio Flamingo Next GGUF for audio.cpp
  chordotomy-setup.sh  install the chordotomy CLI as a uv tool
  fix-music-venvs.sh  re-point the venv interpreters after a Nix GC
  lib.sh            verify_file / venv-version helpers, with lib.test.sh
status.sh           one line per env: present? smoke passing?
libs/               payloads and launchers (`libs/README.md`), rendered by
                    libs/launchers.nix
docs/inventory.md   measured state of every env, with the evidence
docs/rebuild.md     how the venvs are built and what the host has to provide
docs/stack.md       the one-page map of the whole music setup on this host
                    (playback, production, analysis, hardware, data)
flake.nix           `nix flake check`: payloads, launchers, the unit suite,
                    the helper self-test and the model fetcher contract
```

## Payload libraries and launchers

`libs/` holds the Python payloads the launchers execute and the launchers
themselves: `music-embed`, `music-tags`, `music-describe`, `music-mtg-tags`,
`moss-music`, `audio-analysis`, `audio-beats`, `pitch-f0`, `rave`, `rave-vc`,
`stems`, `demucs`, `groovae`, `midi-transcribe-gpu`, `seed-vc`, `triposr`,
`tts-clone` and `whisperx`. `libs/launchers.nix` renders them; the host supplies
the interpreter, venv and model paths, so this repository owns the scripts and
the payloads while `/etc/nixos` owns the policy. `libs/README.md` carries the
module table.

The contract the launchers rely on: every module is stdlib-only at import time,
so torch/transformers/essentia load inside the functions that need them and
`nix flake check` runs the suite without a venv, a model or a GPU.

```bash
nix build .#default     # payloads + the compileall gate
nix build .#launchers   # rendered launchers with placeholder policy
nix flake check         # payloads, launchers, unit suite, shell contracts
```

## Usage

```bash
./status.sh            # run every smoke test (a few seconds each)
./status.sh --quick    # presence only, no imports

envs/rave/setup.sh --force        # recreate one env from its pins
envs/rave/smoke.sh                # prove it works afterwards

scripts/music-ai-status.sh        # the full report: envs, GPU, index, timer
scripts/music-refresh.sh          # one incremental pass over the library
```

`setup.sh` never deletes anything without `--force`, and `smoke.sh` never
touches the network or a display: the environments are expected to work on a
headless box with the model weights that are already on `/zero`.

## Operations

`status.sh` and the `envs/` recipes answer "does this tool still work from its
pins". The scripts under `scripts/` answer the questions around that: is the
venv on the right torch build, are the model files intact, does the library
still have tags, and what is broken right now.

| script | what it does | safe modes |
| ------ | ------------ | ---------- |
| `music-ai-rocm.sh` | replaces the CUDA torch/torchaudio/torchvision wheels in `venv-analysis` with the local ROCm set so MERT/CLAP run on the AMD GPU | `--check`, `--dry-run` |
| `music-ai-status.sh` | read-only report on the whole stack: launchers, index, tags, playlists, models, venvs, GPU, timer; `--json` for machines | always read-only |
| `music-refresh.sh` | one incremental pass: MERT index, MTG tags, mood/genre playlists; the host's weekly timer runs this file | `--check`, `--dry-run` |
| `music-mtg-setup.sh` | creates `venv-mtg` with `essentia-tensorflow` (the shared venv carries a plain `essentia`) | `--check`, `--dry-run` |
| `music-mtg-models.sh` | fetches the EffNet-Discogs backbone and the trained heads from byte-identical mirrors, size + SHA-256 pinned | `--check`, `--dry-run` |
| `moss-music-setup.sh` | `venv-moss` on the model's pinned transformers plus the bf16 weights (18.1 GiB) | `--check`, `--dry-run`, `--only venv\|models` |
| `audio-cpp-models.sh` | fetches the Audio Flamingo Next GGUF that audio.cpp runs on Vulkan | `--check`, `--dry-run` |
| `chordotomy-setup.sh` | installs the chordotomy CLI (chords, key changes, Roman numerals) as a uv tool | `--check`, `--dry-run` |
| `fix-music-venvs.sh` | re-points the venv interpreters and `pyvenv.cfg` after a `nix-collect-garbage` deletes the store python they symlink to | `--check`, `--dry-run` |

`/etc/nixos` keeps the wiring: the launchers, the systemd timer and the
`features.media.audio.musicTagging.*` options. It consumes `music-refresh.sh`
from the pinned flake input, so a change here reaches the host through
`just bump-own` like every other own repository.

## Environments

| tool | env | Python | entry point | state 2026-12-03 |
| ---- | --- | ------ | ----------- | ---------------- |
| RVC voice conversion | `venv-rvc` | 3.12 | `Retrieval-based-Voice-Conversion-WebUI/webui.py` | imports its stack; no voice `.pth` installed yet |
| NAM amp models | `venv-nam` | 3.11 | `nam`/`nam-full` (Tk GUI), or `nam.models.init_from_nam()` | model loads and runs headless on 0.12.3 (0.13.0 rejects the file format) |
| GrooVAE humanizer | `venv-groovae` | 3.12 | `groovae/groove_humanize.py` | checkpoint loads through the checkout's own loader (CPU) |
| RAVE autoencoder | `venv-rave311` | 3.12 | `music_ai_libs/music_rave.py` | rebuilt: torch 2.13.0+cpu + librosa; encode/decode verified |
| MERT/CLAP analysis | `venv-analysis` | 3.12 | `music-embed`, `music-tags`, `music-describe` launchers | ROCm torch via `scripts/music-ai-rocm.sh`; CPU fallback works |
| MTG tagger | `venv-mtg` | 3.12 | `music-mtg-tags` | essentia-tensorflow plus the Discogs-400 / Jamendo heads |
| MOSS-Music-8B | `venv-moss` | 3.12 | `moss-music` | CPU torch, custom transformers 4.57.1, 18.1 GiB of weights |
| magenta | `venv-magenta` | 3.12 | — | no recoverable specification, see its README |
| midi-gen | none | — | `midi-gen/bin/midi-gen` | 12 GB of models, all three venvs deleted; task list in README |

Every row has an `envs/<tool>/` entry: `env.conf`, the measured
`requirements.txt`, `smoke.sh` and a README. `setup.sh` exists only where the
pins replay from an index: the analysis, MTG and MOSS environments are built by
the scripts in `scripts/`, which install a non-PyPI runtime (the local ROCm
wheel set, the PyTorch CPU index) and fetch the weights in the same pass, so a
venv-only replay here would be a second copy of that recipe. Their READMEs name
the command.

## Rules

- Pins live next to the env. `/zero/ai/music-ai/venv-requirements/` is a
  historical dump (package names plus stray `AUTHORS` lines), not a source of
  truth; it is useful only as evidence of what used to be installed.
- A tool without a working entry point does not get a Nix wrapper. Wire one
  in `/etc/nixos/modules/user/nix-maid/cli/local-bin/` only after `smoke.sh`
  passes, and keep the launcher's comments pointing at this repository.
- Rebuilds are recorded: after `setup.sh --force`, re-dump the pins and note
  the date in the env README.
- Scripts never write without being asked: `--check` and `--dry-run` are
  read-only, and the destructive step (`--force`, an install, an overwrite of a
  model file) needs the explicit flag.

## Verified 2026-12-06

`./status.sh` reports seven environments and passes for all of them (the two
remaining rows are documentation-only); the three newest entries were measured
while their `envs/` directories were written — see `docs/inventory.md`.

## Verified 2026-12-03

`./status.sh` passes for the four environments that have one; the rows without
an env are deliberate (`magenta` has no specification, `midi-gen` has no venvs).
Rebuilds done that day: `venv-rave311` (was empty) and `venv-nam`, dropped from
0.13.0 to 0.12.3 because the only local `.nam` model predates the 0.13
layer-array format.

The TidalCycles environment was removed on 2026-12-04 with the rest of the Tidal
integration; see `docs/stack.md`, section 8.
