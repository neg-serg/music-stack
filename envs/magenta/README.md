# magenta — no recoverable specification

`venv-magenta` exists but is not what its name says:

- no `magenta`, no `note_seq`, no TensorFlow anywhere in the venv;
- what is installed is a generic `torch 2.13.0+cpu` audio stack —
  `transformers`, `tokenizers`, `safetensors`, `soundfile`, `huggingface_hub`;
- `bin/python` is missing, so every invocation fails before importing anything;
- the saved dump `/zero/ai/music-ai/venv-requirements/venv-magenta.txt` has the
  same shape (package names mixed with `AUTHORS` and `entry_points.txt` lines),
  so it cannot be used to rebuild either.

## Decision (2026-12-03)

Not rebuilt blindly. Two honest options:

1. **Name the purpose** and rebuild to it: Google Magenta (`note_seq`,
   TensorFlow) is a different stack from what was installed; an HF audio model
   env (MusicGen, AudioLDM) would reuse the installed set.
2. **Delete it** — nothing on disk references it, and no wrapper ever did.

Until one of those is chosen the env has no `env.conf`, so `status.sh` lists it
as documentation only.
