# music-ai-launchers — the shell entry points over the payload libraries.
#
# The host owns the policy (which venv, which model, which interpreter) and
# passes it as arguments; this derivation only renders the scripts and installs
# them next to the sourced preamble. The payloads come from package.nix in the
# same repository, so the launchers and the Python modules they exec share one
# pin.
{
  lib,
  stdenvNoCC,
  python,
  musicAiLibs,
  midiTranscribePayload,
  gccLibDir,
  zlibLibDir,
  zstdLibDir,
  musicAiBase,
  hfHome,
  mtgVenv,
  mtgModels,
  describeModel,
  describeDevice,
  describeEngine,
  describeGpuModel,
}:
stdenvNoCC.mkDerivation {
  pname = "music-ai-launchers";
  version = "0.1.0";

  src = ./launchers;
  dontBuild = true;
  dontConfigure = true;
  # Keep the portable `#!/bin/sh` shebang: NixOS provides it, and the scripts
  # stay runnable from a checkout as well as from the store.
  dontPatchShebangs = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin
    cp -a . $out/bin/
    chmod +x $out/bin/*

    # `--replace` (not --replace-fail): each pattern lives in a subset of the
    # scripts, and substituteInPlace is called once over the whole directory.
    substituteInPlace $out/bin/* \
      --replace '@MUSIC_AI_BASE@' '${musicAiBase}' \
      --replace '@MUSIC_AI_LIB@' '${musicAiLibs}/lib' \
      --replace '@MUSIC_AI_PY@' '${lib.getExe python}' \
      --replace '@MIDI_TRANSCRIBE_PAYLOAD@' '${midiTranscribePayload}/lib/midi-transcribe' \
      --replace '@GCC_LIB_DIR@' '${gccLibDir}' \
      --replace '@ZLIB_LIB_DIR@' '${zlibLibDir}' \
      --replace '@ZSTD_LIB_DIR@' '${zstdLibDir}' \
      --replace '@MUSIC_AI_HF_HOME@' '${hfHome}' \
      --replace '@MUSIC_MTG_VENV@' '${mtgVenv}' \
      --replace '@MUSIC_MTG_MODELS@' '${mtgModels}' \
      --replace '@MUSIC_DESCRIBE_MODEL@' '${describeModel}' \
      --replace '@MUSIC_DESCRIBE_DEVICE@' '${describeDevice}' \
      --replace '@MUSIC_DESCRIBE_ENGINE@' '${describeEngine}' \
      --replace '@MUSIC_AFNEXT_MODEL@' '${describeGpuModel}' \
      --replace '@MUSIC_AI_ENV@' "$out/bin/_music_ai_env.sh"

    runHook postInstall
  '';

  meta = {
    description = "The shell launchers over the music-AI payload libraries";
    platforms = lib.platforms.unix;
  };
}
