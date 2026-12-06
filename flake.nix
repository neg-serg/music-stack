{
  description = "Music-AI on trantor: payload libraries, launchers, environments and operations";

  # The revision /etc/nixos pins, so a standalone build here resolves against
  # the package set the host actually runs. Consumers pass
  # `inputs.nixpkgs.follows = "nixpkgs"` anyway; this default keeps a bare
  # `nix flake check` from pulling a second nixpkgs.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/c5688f72f465acd2dc53167e410f19fd599a9533";

  outputs =
    { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      # The payloads and their shell launchers. The host calls `libs/package.nix`
      # and `libs/launchers.nix` through callPackage and supplies the venv and
      # model policy itself; these builds only prove the tree renders with
      # placeholder values.
      packages = forAllSystems (pkgs: {
        default = pkgs.callPackage ./libs/package.nix { };

        launchers = pkgs.callPackage ./libs/launchers.nix {
          musicAiLibs = pkgs.callPackage ./libs/package.nix { };
          python = pkgs.python312;
          midiTranscribePayload = pkgs.runCommand "midi-transcribe-payload-stub" { } ''
            mkdir -p $out/lib/midi-transcribe
          '';
          gccLibDir = "${pkgs.gcc.cc.lib}/lib";
          zlibLibDir = "${pkgs.zlib}/lib";
          zstdLibDir = "${pkgs.zstd.out}/lib";
          musicAiBase = "/tmp/music-ai";
          hfHome = "/tmp/music-ai/hf";
          mtgVenv = "/tmp/music-ai/venv-mtg";
          mtgModels = "/tmp/music-ai/models/mtg";
          describeModel = "test/model";
          describeDevice = "cpu";
          describeEngine = "transformers";
          describeGpuModel = "test/gpu";
        };
      });

      checks = forAllSystems (pkgs: {
        build = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
        launchers = self.packages.${pkgs.stdenv.hostPlatform.system}.launchers;

        # Stdlib-only at import time by design — the heavy wheels live in the
        # venv and load inside the functions that need them — so the suite runs
        # without torch, a model or a GPU.
        unit = pkgs.runCommand "music-ai-libs-tests" { nativeBuildInputs = [ pkgs.python3 ]; } ''
          cp -r ${./libs} src
          cd src
          python3 -m unittest discover -v
          touch $out
        '';

        lib-self-test = pkgs.runCommand "check-lib-self-test" { } ''
          scripts=${./scripts}
          bash "$scripts/lib.test.sh"
          touch $out
        '';

        # A read-only query must not create its target directory: `--check` on
        # a missing model tree reports and exits 1, `--dry-run` prints and
        # leaves nothing behind. This is what makes `music-ai-status` safe to
        # run on a fresh box.
        audio-cpp-read-only = pkgs.runCommand "check-audio-cpp-read-only" { } ''
          # The whole directory, not one file: the script sources lib.sh from
          # its own location.
          scripts=${./scripts}
          work="$TMPDIR/audio-cpp-read-only"
          mkdir -p "$work"
          set +e
          bash "$scripts/audio-cpp-models.sh" --check --dir "$work/missing"
          check_rc=$?
          set -e
          [ "$check_rc" -eq 1 ]
          [ ! -e "$work/missing" ]
          bash "$scripts/audio-cpp-models.sh" --dry-run --dir "$work/dry-missing"
          [ ! -e "$work/dry-missing" ]
          touch $out
        '';
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [
            pkgs.python3
            pkgs.nixfmt-rfc-style
          ];
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt-rfc-style);
    };
}
