# GrooVAE — drum groove humanizer

- **venv**: `$MUSIC_AI_BASE/venv-groovae` (Python 3.12, torch 2.14.0+cu130, mido, networkx)
- **checkout**: `$MUSIC_AI_BASE/groovae` (`groove_humanize.py`, `groove.py`, `model.py`)
- **checkpoint**: `$MUSIC_AI_BASE/groovae/groovae_humanize.pt` (16 MB)

## Run

```bash
cd /zero/ai/music-ai/groovae
../venv-groovae/bin/python groove_humanize.py loop.mid -o out.mid \
    --tempo 120 --temperature 1.0
```

It prints the mean change in velocity and timing offsets, then writes the
humanized MIDI.

## Measured (2026-12-03)

The TorchScript checkpoint loads on the CPU and `mido` is importable. The venv
carries `+cu130` torch wheels while the host has no CUDA device: a forward pass
runs on the CPU, and re-pinning to the CPU wheel would cut the venv size without
changing behaviour.
