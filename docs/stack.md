# The music setup on trantor — one map

Scope: everything music-related on this host — playback, production, analysis,
the audio plumbing and the data. This file is the single entry point; each
component still owns its code and its own README. Compiled 2026-12-04 from a
read-only inventory; claims are marked `not confirmed` where they were taken
from a file's own description and never exercised.

Owner boundaries (important):

- `/etc/nixos` wires things: modules, units, launchers in
  `packages/local-bin/bin`, package lists.
- `~/src/nix/nixos-music` = `pkgs.music.*` — SuperCollider quarks/UGens,
  Dirt-Samples, SuperDirt(+Mixer), VSTPlugin, Protoplug, midi-transcribe,
  virtual-midi, the `renoise-redux` recipe.
- `~/src/nix/music-ai-libs` = the Python payloads (`music_*.py`,
  `speech_clone.py`) the launchers execute.
- `~/src/nix/music-stack` = this repo: the `/zero` environments, their pins,
  their smoke tests, the operations scripts (`scripts/`: ROCm torch swap, model
  mirrors, venv repair, the index/tags refresh), and this map.
- `~/src/nix/rust-pkgs` = the Rust music tools (`music-index-tools`,
  `local-bin-audio`, `music-apply-tags`, `mpd-voice`, `renoise-osc`, `pwroute`,
  `questyle-ctl`).
- `github:neg-serg/aurora`, `aurora-plugins` = the MPD front-end and its
  out-of-process plugins.

## 1. The signal path

```
files/media/pipewire/clock-rate.conf   48000 Hz graph, power-of-two quantum
     │
  RME HDSPe AIO Pro  ── out-of-tree snd-hdspe, init mixer, AES route
     │
  sinks: game-stereo / headphones        virtual loopbacks with routable ports
     │
  CamillaDSP :1234 speakers, :1235 headphones   two inserts + route scripts
     │
  Genelec SAM over AES  ── genlc (GLM lease, volume from XF86Audio keys)
```

DSP inserts: `modules/hardware/audio/dsp.nix`, configs
`modules/hardware/audio/dsp/{default,headphones}.yml`, routing
`files/media/hdspe-routing.yaml`, sink choice `pwout speakers|headphones|dac`.

## 2. Playback

- **MPD** — socket-activated, loopback or LAN (:6600; LAN flag is on for trantor),
  `PULSE_SINK=game-stereo`, software mixer, pulse + fifo outputs:
  `modules/servers/mpd/default.nix`, `modules/media/audio/mpd-packages.nix`.
  Command: `mpc`.
- **aurora** — Vulkan MPD front-end, own special workspace (class `player`),
  plugins autodj/lyrics/mpris/musicbrainz/notify/remaining/scrobble/spectroscope;
  `aurora-scope` is a `pw-record` FIFO feed for the spectrum plugin
  (`modules/media/audio/aurora.nix`, `files/media/aurora-scope-feed.py`).
  Command: `aurora-focus` (Super+F).
- **mpd-voice** — one spoken utterance → MPD intent, spoken confirmation;
  config `/etc/xdg/mpd-voice/config.toml`, STT at :8002:
  `modules/media/audio/mpd-voice.nix`. Command: `mpd-voice once` (Super+Shift+Q).
- **Scrobbling** — `listenbrainz-mpd` and `mpdas` user units (both have SOPS
  secrets), plus the local Koito hub on :4110 for the LAN.
- **Other inputs** — `shairport-sync` (AirPlay) as an unconditional user unit;
  `beet` runs beets inside a `cachyos-beets` distrobox;
  clients: `euphonica`, `mpd-mpris`, `playerctl`.
- **Hyprland music submap** — Super+Shift+P: mpc verbs and `q` =
  `music-similar --queue -k 5` (`files/gui/hypr/hyprland.lua:846-885`).

## 3. Production and live coding

- **SuperCollider** — `supercollider` (the `nixos-music` override drops
  QtWebEngine), `sc3-plugins`, PipeWire JACK, session-wide `SC_PLUGIN_PATH`
  (`modules/media/audio/creation-packages.nix`,
  `modules/user/nix-maid/apps/supercollider.nix`).
- **Live-coding scene** — `sc-live` (Super+Shift+T, scnvim) and `sclang-pwj`;
  `supercollider-link` is a user unit that links `scsynth` outs to
  `game-stereo` (pipewire-jack never auto-connects).
- **Session control** — `sc-session start|stop|restart|status|record|monitor|patch`
  boots the engine (`sclang` + `scsynth` under pw-jack, waits for the
  SUPERDIRT READY marker, cleans up scsynth on stop), records into
  `~/notes/music/supercollider/recordings/sc-<ts>.wav` and shows the
  PipeWire graph. The editor half is `sc-live`.
- **Quarks/UGens** — SuperDirt + Vowel + SuperDirtMixer + EQui + JSONlib,
  Dirt-Samples at a stable path, and ~25 Quarks (f0plugins, Steroids,
  SuperBufRd, XPlayBuf, mi-UGens, GutterSynth, MyUGens, TimeStretch, PitchShiftPA,
  Softcut, SignalBox, crucial-library, SCMIR, ATK-sc3, VSTPlugin, SafetyNet,
  ddwPlug, miSCellaneous, FluCoMa, DWGReverb, MDUGens, portedplugins, sc-faust,
  Protoplug). The full list and purposes: `nixos-music/overlay.nix`.
- **Private startup** — `superdirt_startup.scd`, buffer scripts and `ir/` live in
  `~/notes/music/supercollider` (deliberately not in the repo).
- **Renoise** — `renoise` materialises the Redux/Surge/LSP roots and plugin
  paths (Super+Shift+A), `renoise-pwj` for JACK, `renoise-link` watcher, plus
  `renoise-osc` and `renoise-record` from `rust-pkgs`.
- **Instruments** — Vital (`vital-standalone`), VCV Rack (`rack`), Surge XT,
  dexed, stochas, glicol-cli, vmpk; yabridge on demand.
- **Strudel** — the browser engine driven from Neovim (`strudel.nvim` in
  `nvim-config`); `shabda` prints a `samples('...')` line for a Shabda Freesound
  pack and `shabda -a PACK` collects it in `~/notes/music/strudel/`.
- **MIDI** — `virtual-midi` (4 ALSA-sequencer slots that survive unplugs),
  `a2jmidid`, `midi-bridge`.
- **Assets** — the `audio-assets` login oneshot materialises Dirt-Samples,
  sc-faust, Renoise Redux and FluCoMa as GC roots under
  `~/.local/state/nix-apps` (`modules/media/audio/assets.nix`).

## 4. Analysis, transcription, tagging, voice

The library pipeline runs as a **weekly user timer** (`music-index.timer`,
Sunday 04:00, Persistent): `scripts/dev/music-refresh.sh` does
index → MTG tags → describe → mood/genre playlists (`just music-refresh`).

| piece | launcher | env / model |
| ----- | -------- | ----------- |
| embeddings + index + similarity | `music-embed`, `music-index`, `music-similar` (Rust) | `venv-analysis`, MERT-v1-95M |
| zero-shot tags | `music-tags` | CLAP via `venv-analysis`, first run downloads |
| trained MTG tags | `music-mtg-tags` | `venv-mtg`, EffNet + heads in `/zero/ai/music-ai/mtg-models` |
| free-form description | `music-describe` | `mf` = Music Flamingo (16G) by default, `afnext` = audio.cpp GGUF on the GPU |
| key/tempo/beats/mastering | `audio-analysis`, `audio-beats` | `venv-analysis`, `venv-beat` |
| f0 tracking | `pitch-f0` | `venv-beat` (CREPE) |
| MOSS analysis | `moss-music` | `venv-moss`, 17G weights, CPU |
| source separation | `demucs` (HT-Demucs), `stems` (BS-RoFormer) | `venv-demucs` |
| audio→MIDI | `midi-transcribe-gpu` (`--model robust` piano, `hft` general) | packaged payload + `venv-denoise` |
| RAVE encode/decode + voice conversion | `rave`, `rave-vc` | `venv-rave311` |
| voice conversion / cloning | `seed-vc`, `tts-clone` (XTTS-v2) | `venv-seedvc`, `venv-xtts` |
| drum humanize | `groovae` | `venv-groovae` |
| speech | `speech-stack whisper` (:8002), `whisperx` (diarization), sherpa-onnx | `modules/media/audio/speech.nix` |

Measured quality (2026-12-03, 50 ms note F1 on three MAESTRO windows and a
synthetic band): `midi-transcribe-gpu --model robust` 0.92-0.99 / 0.86,
`hft` 0.92-0.99 / 0.68; `mt3` was 0.16-0.25 / 0.09 and was removed. `robust` is
piano-textured and writes nothing on a distorted mix — split with `stems` first.

Environments live on `/zero/ai/music-ai` (see `docs/inventory.md`, `status.sh`);
`rvc`, `nam`, `groovae`, `rave` are documented and smoke-tested there but only
`groovae`/`rave` have launchers.

## 5. Hardware and plumbing

- **RME HDSPe AIO Pro** — out-of-tree `snd-hdspe` module signed by
  `neg.signKernelModule`, `hdspe-init-mixer` (system), `wp-hdspe-default`,
  `pwroute-aes` (user); `just hdspe-reset` for a stuck DMA; `hdspmixer`/`hdspconf`.
- **CamillaDSP** — two instances plus routers; `camillaeq-ui` on :8788.
- **Genelec SAM** — `genlc` daemon (GLM lease cycle) + CLI; `glm-usbmon-priv`
  root helper behind NOPASSWD sudo.
- **Questyle QCC dongle** — `questyle-ctl info|watch|raw`.
- **PipeWire** — clock rate owned by `files/media/pipewire/pipewire.conf.d/`,
  LAN audio (TCP 4713 + RTP), rnnoise **off** on trantor, PulseAudio module
  present but its enable is false and nothing consumes it (SUSPECT).
- **Kernel** — MIDI must come up early (`aconnect`, Vital/SuperDirt);
  PREEMPT_RT is off.

## 6. Data

| path | size | what |
| ---- | ---- | ---- |
| `~/music` | 965G, 49,201 files (21,990 flac, 9,437 wav, 5,383 mp3) | the library; MPD `music_directory` |
| `~/.cache/music-index` | 606M, 97,259 cached vectors, 37,722 rows | Rust index; the two counts disagree (stale keys, not confirmed) |
| `~/.cache/music-mtg` | 5.6M, 34,206 tag rows + 120 failures | MTG tags |
| `~/.cache/music-describe` | 332K | describe ledger |
| `~/.config/mpd/playlists` | 46 `.m3u` (+ `mf/`) | generated + hand-made lists |
| `/zero/ai/music-ai` | 87G | envs, models, checkouts (breakdown in `docs/inventory.md`) |
| `/zero/ai/music` | 32G | instruments 7.5G, tmp-dl 21G, ir-library, rave models, renoise `.xrni` |
| `/zero/maestro` | 124G | MAESTRO v3: 1,276 wav + 1,276 midi, plus `eval/`; only its own eval scripts read it |
| `/zero/ai/asr`, `/zero/ai/3d` | 942M, 1.6G | GigaAM/Parakeet; TripoSR weights |
| `~/.local/share/nixos-src/renoise` | outside the repo | licensed Renoise/Redux sources |

## 7. Repositories

| repo | role |
| ---- | ---- |
| `nixos-music` | `pkgs.music.*`: SC plugins/quarks/samples, SuperDirt(+Mixer), VSTPlugin, Protoplug, midi-transcribe(+payload), virtual-midi, renoise-redux recipe |
| `music-ai-libs` | payloads executed by the launchers; 57-test suite |
| `music-stack` | this repo: `/zero` envs, pins, smoke tests, the operations scripts, this stack map |
| `rust-pkgs` | `music-index-tools`, `local-bin-audio` (12 commands), `music-apply-tags`, `mpd-voice`, `renoise-osc`, `pwroute`, `questyle-ctl` |
| `aurora`, `aurora-plugins` | player renderer, plugins |
| `nvim-config` | editor; the Tidal plugin was a manual `lazy` clone, not repo-declared |

## 8. Tidal removal (2026-12-04)

TidalCycles is no longer part of the setup. Removed:
`midi2tidal` launcher, `venv-midi2tidal`, the `midi_to_tidalcycles` checkout,
`tidal-cycles-mcp-server`, the `SuperDirtMixer/tidal` symlink,
`~/.local/bin/tidal-edit`, `~/.local/state/tidalctl`, `~/.config/tidal`
(a symlink to the project's BootTidal.hs) and the `tidal.nvim` plugin clone.

The `tidalctl` crate was not lost: its Tidal workspace commands (`code`, `new`,
`demo`) went away with the rest, and the engine/record/monitor core came back as
`sc-session` (state under `~/.local/state/sc-session`, recordings in the private
SuperCollider workspace).

`shabda` was **not** removed: it is a Freesound-pack browser that also speaks
Strudel, so its Tidal `!reslist` output was dropped and the Strudel
`samples('...')` line became the default (`--append` now writes to
`~/notes/music/strudel/`, `-s` is accepted as a no-op).

Deliberately kept:

- `~/notes/music/tidal/` — the actual Tidal projects (they are the user's work,
  not wiring);
- SuperDirt, Dirt-Samples and SuperDirtMixer — the host loads SuperDirt from
  raw SuperCollider (`creation-packages.nix`), so these are not Tidal-only here;
- `tidal.com` entries in `hosts/trantor/unbound-hosts.nix` — the streaming
  service in the malware list, unrelated to TidalCycles.

## 9. Known stale spots

- `midi-gen` (`/zero/ai/music-ai`, 12G) — its three venvs were deleted
  2026-11-23; rebuild recipe in `envs/midi-gen/README.md`.
- `venv-rave` (785M) — the pre-rebuild copy; `rave`/`rave-vc` use `venv-rave311`.
- `venv-magenta` — no specification (`envs/magenta/README.md`).
- `music_stems.py`, `music_transcribe.py`, `music_mt3.py` — payloads without a
  launcher; `mt3` was removed after measurement.
- `/zero/ai/music-ai/{nn.ar,bin/audio2tidal,models,venv-requirements}` and
  `/zero/ai/music/{sc-src,nn-ar-build,renders,rave-live,separation}` — no command
  reference found.
- `Cider`, `Spicetify`, `aurora-headphones` — packaged or flaged off; no
  launcher/keybind/doc found.

## 10. Cookbook

- **Add a command**: a script in `/etc/nixos/packages/local-bin/bin` is rendered
  to `~/.local/bin` automatically; `@MUSIC_AI_BASE@`, `@MUSIC_AI_LIB@` and the
  lib dirs are substituted from `modules/user/nix-maid/cli/local-bin.nix`.
- **Add/repair an environment**: `envs/<tool>/{env.conf,requirements.txt,
  setup.sh,smoke.sh,README.md}`, then `./status.sh` must pass.
- **After `nix-collect-garbage`**: venv `bin/python` links die —
  `just fix-music-venvs`; launch scripts that need writable caches
  (`NUMBA_CACHE_DIR`, `HF_HOME`) fail under a sandboxed shell, not on the host.
- **Refresh the library**: `just music-refresh` (the timer runs the same script).
- **Change what the timer does**: `modules/media/audio/music-tagging.nix` +
  `hosts/trantor/default.nix` (`music-index.timer`).
- **Gates**: `just fmt`, `just lint`, `just check`; `just music-selftest` for the
  payloads, `just music-ai-status` for a read-only report of the whole stack.
