# MIDI to TidalCycles

- **venv**: `$MUSIC_AI_BASE/venv-midi2tidal` (Python 3.12, mido, python-rtmidi, midi)
- **checkout**: `$MUSIC_AI_BASE/midi_to_tidalcycles`

## Run

```bash
cd /zero/ai/music-ai/midi_to_tidalcycles
../venv-midi2tidal/bin/python src/midi_to_tidalcycles.py loop.mid
../venv-midi2tidal/bin/python src/midi_to_tidalcycles.py loop.mid --amp --legato -q 4
../venv-midi2tidal/bin/python src/extract_chords.py song.mid   # chord pass
../venv-midi2tidal/bin/python src/extract_melody.py song.mid   # melody pass
```

The converter prints Tidal patterns on stdout; `--name` wraps them in a
variable, `--brackets` adds `{:` / `:}`.

## Measured (2026-12-03)

Broken until this date: `src/midi_to_tidalcycles.py` imports the PyPI `midi`
package (vishnubob), which was not installed — every call died with
`ModuleNotFoundError: No module named 'midi'` while `mido` and `python-rtmidi`
sat unused in the venv. `midi` is now pinned in `requirements.txt` and
`smoke.sh` converts a four-note loop.
