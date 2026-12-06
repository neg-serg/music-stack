# libs — music-AI payloads and launchers

This tree was `github:neg-serg/music-ai-libs` until 2026-12-06; it moved into
`music-stack/libs` so the payloads, the launchers and the operations around
them live in one repository.

The Python payloads behind the music/audio-AI launchers on trantor:

| module              | what it does                                                                |
| ------------------- | --------------------------------------------------------------------------- |
| `music_analysis.py` | key/tempo/beat analysis, f0 curves, matchering mastering |
| `music_embed.py`    | MERT/CLAP embeddings, layer picking, windowed decoding for the similarity index |
| `music_mt3.py`      | multi-instrument audio-to-MIDI through mt3-infer |
| `music_rave.py`     | RAVE TorchScript encode/decode pass |
| `music_rave_vc.py`  | RAVE voice conversion (encode/decode across two models) |
| `music_roformer.py` | BS-RoFormer vocal/instrumental separation |
| `music_stems.py`    | HT-Demucs stem split, flat layout and instrumental mix |
| `music_tags.py`     | CLAP zero-shot tagging over a preset vocabulary or explicit labels, resumable JSONL batches |
| `music_transcribe.py` | denoise/MIDI/tempo helpers and the transcribe-high pipeline |
| `music_mtg.py`      | MTG tagger heads (genre/mood/instrument + danceability/voice), playlists by tag |
| `music_describe.py` | audio-flamingo-next description into tags, spectrogram-backed; `--selftest` |
| `moss_music.py`     | MOSS-Music captioning/analysis over the same decode path                    |
| `speech_clone.py`   | XTTS-v2 zero-shot voice cloning                                             |

The launchers (`music-embed`, `music-tags`, `music-describe`, `music-mtg-tags`,
`moss-music`, `audio-analysis`, `audio-beats`, `pitch-f0`, `rave`, `rave-vc`,
`stems`, `tts-clone`, `whisperx`, `demucs`, `groovae`, `midi-transcribe-gpu`,
`seed-vc`, `triposr`) and the shared preamble live in `launchers/` and are
rendered by `launchers.nix`. The host supplies the policy — interpreter, venv
and model directories, the payload path — as arguments; this repository owns
the scripts, the payloads and the tests.

The contract the launchers rely on:

- every module is **stdlib-only at import time**; torch/transformers/essentia
  load inside the functions that need them, which is what lets `nix flake check`
  run the suite without a venv, a model or a GPU;
- a launcher runs `"$PY" "$LIB/<module>.py"` (or puts `$LIB` on `PYTHONPATH`),
  where `$LIB` is this package's `lib/` directory.

## Build and test

```bash
nix build .#default   # lib/ + a compileall gate
nix build .#launchers # the rendered shell entry points
nix flake check       # both builds and the 60-test suite
python3 -m unittest discover -v   # the suite alone
```

## How the host consumes it

```nix
music-ai-libs = final.callPackage (inputs.music-stack + "/libs/package.nix") { };

launchers = pkgs.callPackage (inputs.music-stack + "/libs/launchers.nix") {
  musicAiLibs = pkgs.neg.music-ai-libs;
  python = pkgs.python312;
  # ... the venv/model paths from features.media.audio.musicTagging
};
```

`modules/user/nix-maid/cli/local-bin.nix` links every name in the package's
`bin/` into `~/.local/bin`; the scripts source `_music_ai_env.sh` by its
rendered store path, so a symlink is enough.
