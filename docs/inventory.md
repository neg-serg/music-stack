# Inventory — what is actually in `/zero/ai/music-ai` (2026-12-03)

Every row was established by running the interpreter, not by reading a HOWTO.
The commands are reproducible; the `state` column is what they printed.

## Environments

| tool | env | Python | key packages | state |
| ---- | --- | ------ | ------------ | ----- |
| RVC voice conversion | `venv-rvc` | 3.12.14 | torch 2.13.0+rocm7.1, faiss-cpu, gradio, librosa, ffmpeg-python | imports clean; **0 CUDA devices** (the ROCm wheel registers none here), so CPU only |
| NAM amp models | `venv-nam` | 3.11.15 | neural-amp-modeler **0.12.3**, torch 2.13.0+cu130, huggingface_hub | model loads and runs headless (input `(batch, length)`); the CLI itself is a Tk GUI and dies without `$DISPLAY`; 0.13.0 and git HEAD both reject the local `.nam` (pre-0.13 layer format, `head` at the top of `config`) |
| GrooVAE | `venv-groovae` | 3.12.14 | torch 2.14.0+cu130, mido, networkx | checkpoint loads on CPU; CUDA wheels are pointless here |
| RAVE | `venv-rave311` | 3.12.14 | torch 2.13.0+cpu, librosa, soundfile | was an empty venv; rebuilt 2026-12-03. `acids-rave` itself is **not** installed: 2.3.1 pins `scipy==1.10.0` and `pytorch-lightning==1.9.0`, which do not resolve next to a current torch, and inference only needs `torch.jit.load` |
| magenta | `venv-magenta` | 3.12.14 | torch 2.13.0+cpu, transformers, tokenizers, soundfile | `bin/python` missing; no `magenta`/`note_seq`/TF anywhere — no specification, see its README |
| midi-gen | — | — | — | 12 GB of models; all three venvs (`venv`, `venv-midilm`, `venv-text2midi`) were deleted 2026-11-23; the CLI at `bin/midi-gen` points at them |

## Weights and checkpoints on disk

| path | size | belongs to |
| ---- | ---- | ---------- |
| `/zero/ai/music/rave/*.ts` | 653 MB | RAVE (`isis`, `sol_ordinario`, `VCTK`, `guitar_iil`, `crozzoli_*`) |
| `/zero/ai/music/nam-models/*.nam` | 1 file | NAM (`Ceriatone-KingKong-Ch2-80s.nam`) |
| `groovae/groovae_humanize.pt` | 16 MB | GrooVAE humanizer |
| `Retrieval-based-Voice-Conversion-WebUI/assets/{hubert,rmvpe}` | — | RVC feature extractors; `assets/weights/` is **empty**, so no trained voice exists yet |
| `midi-gen/models/{midigenai,midi-llm,midilm,text2midi}` | 12 GB | midi-gen; `repos/` holds the four upstream checkouts, each with a `requirements.txt` |

## Evidence

```bash
# imports and device visibility
/zero/ai/music-ai/venv-rvc/bin/python -c 'import torch; print(torch.__version__, torch.cuda.is_available())'
# -> 2.13.0+rocm7.1 False

# NAM is GUI-first; the headless path is the python API
/zero/ai/music-ai/venv-nam/bin/nam --help   # -> _tkinter.TclError: no display name

# the RAVE venv that had to be rebuilt
ls /zero/ai/music-ai/venv-rave311/lib/python3.12/site-packages
# -> _virtualenv.pth _virtualenv.py (nothing else)
```

## Removed 2026-12-04

`venv-midi2tidal`, the `midi_to_tidalcycles` checkout and the rest of the Tidal
integration are gone; `docs/stack.md` section 8 lists what went and what stayed
(SuperDirt stays, it is loaded from raw SuperCollider).

## Added 2026-12-06 — the three operation environments

These used to be documented only by the scripts; they got their `envs/<tool>/`
entries the same day, and every number below was measured while writing them.

| tool | env | Python | distributions | key pins | smoke |
| ---- | --- | ------ | ------------- | -------- | ----- |
| MERT/CLAP analysis | `venv-analysis` | 3.12.14 (uv-managed) | 107 | torch 2.13.0+rocm7.1, transformers 5.16.1, librosa 0.11.0 | 3.5 s: imports, reports `cuda=False` in a bare shell |
| MTG tagger | `venv-mtg` | 3.12 (uv-managed) | 4 | essentia-tensorflow 2.1b6.dev1389, numpy 2.5.4 | 0.5 s: EffNet-Discogs and 2D predictor classes |
| MOSS-Music-8B | `venv-moss` | 3.12 (uv-managed) | 48 | torch 2.9.1+cpu, transformers 4.57.1 | 0.9 s: both version pins |

`./status.sh` then reported seven environments (plus the two documentation-only
rows) and passed for all of them.

## Open questions

1. **magenta** — nothing on disk says what it was for. Rebuild only after the
   purpose is named (Google Magenta needs TensorFlow; the installed set is a
   plain transformers/torch stack).
2. **RVC** — needs a voice `.pth` in `assets/weights/` before conversion is
   possible; training is a separate workflow. The ROCm wheel registers no
   device, so plan on the CPU.
3. **NAM** — one amp model only. The launcher-style CLI is a GUI; if a wrapper
   is ever added, it needs a headless subcommand, not `nam`.
4. **midi-gen** — three venvs to rebuild from `midi-gen/repos/*/requirements.txt`
   (torch on the ROCm index). 12 GB of weights are unreachable without them.
5. **GrooVAE** — the venv carries `+cu130` wheels while the host has no CUDA;
   re-pin to the CPU wheel to cut the venv size.
