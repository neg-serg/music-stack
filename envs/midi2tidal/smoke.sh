#!/usr/bin/env bash
# Convert a tiny MIDI loop to TidalCycles code.
set -euo pipefail
BASE="${MUSIC_AI_BASE:-/zero/ai/music-ai}"
ENV_DIR="$BASE/venv-midi2tidal"
REPO_DIR="$BASE/midi_to_tidalcycles"

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
"$ENV_DIR/bin/python" - "$tmp/loop.mid" <<'PY'
import sys

import mido

mid = mido.MidiFile(ticks_per_beat=480)
track = mido.MidiTrack()
mid.tracks.append(track)
for note in (60, 62, 63, 67):
    track.append(mido.Message("note_on", note=note, velocity=90, time=0))
    track.append(mido.Message("note_off", note=note, velocity=0, time=240))
mid.save(sys.argv[1])
PY
out=$("$ENV_DIR/bin/python" "$REPO_DIR/src/midi_to_tidalcycles.py" "$tmp/loop.mid")
[ -n "$out" ] || {
  echo "converter printed nothing" >&2
  exit 1
}
printf '%s\n' "$out" | head -3
echo "PASS midi2tidal"
