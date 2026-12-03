# midi-gen — 12 GB of weights without the venvs that drive them

`$MUSIC_AI_BASE/midi-gen` is a self-contained workspace:

```
bin/midi-gen          text-to-MIDI CLI, four backends
models/{midigenai,midi-llm,midilm,text2midi}
repos/{midigenai,MIDI-LLM,MIDILM,Text2midi}   each with its own requirements.txt
scripts/              run_*.py / test_*.py helpers
hf/                   1.4 GB of HuggingFace cache
```

The CLI resolves three interpreters that no longer exist
(`midi-gen/venv`, `venv-text2midi`, `venv-midilm`): they were removed on
2026-11-23 together with the other discarded venvs, so every backend currently
dies on a missing interpreter. There is no launcher in `/etc/nixos` and no
reference anywhere else.

## Rebuild task (not done)

```bash
cd /zero/ai/music-ai/midi-gen
uv venv --python 3.12 venv-text2midi && uv pip install --python venv-text2midi/bin/python -r repos/Text2midi/requirements.txt
uv venv --python 3.12 venv-midilm    && uv pip install --python venv-midilm/bin/python    -r repos/MIDILM/requirements.txt
uv venv --python 3.12 venv           && uv pip install --python venv/bin/python           -r repos/MIDI-LLM/requirements.txt
bin/midi-gen --help
```

Each backend wants torch; the CLI comments claim all four run on the card
through ROCm. Start with one backend (text2midi is the smallest), verify a
generation, and only then decide about the other 11 GB.
