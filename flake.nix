{
  description = "Music-AI environments on trantor: provisioning, repair, status and the derived-state refresh";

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
      # The scripts are host operations: they write into /zero, start venvs and
      # talk to a GPU, so they are not packages. What does hold off-host is the
      # shared helper layer and the read-only contract of the model fetcher.
      checks = forAllSystems (pkgs: {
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

      formatter = forAllSystems (pkgs: pkgs.nixfmt-rfc-style);
    };
}
