# music-ai-envs

Provisioning, pins and smoke tests for the Python environments the music-AI
work on trantor runs out of `/zero/ai/music-ai`.

The payload code those environments import lives in `music-ai-libs`; the NixOS
tree only links the launchers it actually uses (`packages/local-bin/bin`). This
repository exists so a venv, its pins and the proof that it still runs have a
home of their own instead of living in a HOWTO that disappears with the next
documentation reshuffle.

## Layout

```
envs/<tool>/
  README.md         what the tool is, how to run it, what was measured
  env.conf          ENV_DIR=<name under /zero/ai/music-ai>
  requirements.txt  exact pins (importlib.metadata dump), not a wish list
  setup.sh          create the venv from the pins (--force to wipe)
  smoke.sh          cheapest offline proof that the env still works
status.sh           one line per env: present? smoke passing?
docs/inventory.md   measured state of every env, with the evidence
docs/rebuild.md     how the venvs are built and what the host has to provide
docs/stack.md       the one-page map of the whole music setup on this host
                    (playback, production, analysis, hardware, data)
```

## Usage

```bash
./status.sh            # run every smoke test (a few seconds each)
./status.sh --quick    # presence only, no imports

envs/rave/setup.sh --force        # recreate one env from its pins
envs/rave/smoke.sh                # prove it works afterwards
```

`setup.sh` never deletes anything without `--force`, and `smoke.sh` never
touches the network or a display: the environments are expected to work on a
headless box with the model weights that are already on `/zero`.

## Environments

| tool | env | Python | entry point | state 2026-12-03 |
| ---- | --- | ------ | ----------- | ---------------- |
| RVC voice conversion | `venv-rvc` | 3.12 | `Retrieval-based-Voice-Conversion-WebUI/webui.py` | imports its stack; no voice `.pth` installed yet |
| NAM amp models | `venv-nam` | 3.11 | `nam`/`nam-full` (Tk GUI), or `nam.models.init_from_nam()` | model loads and runs headless on 0.12.3 (0.13.0 rejects the file format) |
| GrooVAE humanizer | `venv-groovae` | 3.12 | `groovae/groove_humanize.py` | checkpoint loads through the checkout's own loader (CPU) |
| RAVE autoencoder | `venv-rave311` | 3.12 | `music_ai_libs/music_rave.py` | rebuilt: torch 2.13.0+cpu + librosa; encode/decode verified |
| magenta | `venv-magenta` | 3.12 | — | no recoverable specification, see its README |
| midi-gen | none | — | `midi-gen/bin/midi-gen` | 12 GB of models, all three venvs deleted; task list in README |

## Rules

- Pins live next to the env. `/zero/ai/music-ai/venv-requirements/` is a
  historical dump (package names plus stray `AUTHORS` lines), not a source of
  truth; it is useful only as evidence of what used to be installed.
- A tool without a working entry point does not get a Nix wrapper. Wire one
  in `/etc/nixos/packages/local-bin/bin` only after `smoke.sh` passes, and keep
  the launcher's comments pointing at this repository.
- Rebuilds are recorded: after `setup.sh --force`, re-dump the pins and note
  the date in the env README.

## Verified 2026-12-03

`./status.sh` passes for the four environments that have one; the rows without
an env are deliberate (`magenta` has no specification, `midi-gen` has no venvs).
Rebuilds done that day: `venv-rave311` (was empty) and `venv-nam`, dropped from
0.13.0 to 0.12.3 because the only local `.nam` model predates the 0.13
layer-array format.

The TidalCycles environment was removed on 2026-12-04 with the rest of the Tidal
integration; see `docs/stack.md`, section 8.
