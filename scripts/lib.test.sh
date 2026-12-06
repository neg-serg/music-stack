#!/usr/bin/env bash
# Self-test for scripts/lib.sh. It runs through `nix flake check` and can also
# be run directly after touching a shared helper:
#
#   bash scripts/lib.test.sh
#
# What it proves, and why each case exists:
#   1. every supported pyvenv.cfg/version-link shape recovers the right version
#      (a venv repaired from the wrong shape gets a link that never resolves);
#   2. repair_venv updates all interpreter links and the stdlib home, both for
#      an existing `home` line and for one that has to be appended;
#   3. verify_file checks both size and SHA-256, and a missing sha256sum cannot
#      silently skip a requested hash.
#
# No `set -e` on purpose: several cases assert non-zero statuses, and the test
# has to read those instead of dying on them.
set -uo pipefail

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

pass=0
fail=0
# ck DESC COMMAND...: assert that a command succeeded. The output is shown on
# failure only, so a green run stays short.
ck() {
  local desc=$1
  shift
  if "$@" > "$TMP/ck.out" 2>&1; then
    pass=$((pass + 1))
    echo "  ok   $desc"
  else
    fail=$((fail + 1))
    echo "  FAIL $desc"
    sed 's/^/       /' "$TMP/ck.out"
  fi
}
ck_fails() {
  local desc=$1
  shift
  if "$@" > "$TMP/ck.out" 2>&1; then
    fail=$((fail + 1))
    echo "  FAIL $desc (expected a non-zero status)"
    sed 's/^/       /' "$TMP/ck.out"
  else
    pass=$((pass + 1))
    echo "  ok   $desc"
  fi
}

echo "1. Python version recovery accepts every supported fixture"
ck "patch version becomes major.minor" [ "$(short_version 3.12.14)" = "3.12" ]
ck "major.minor stays unchanged" [ "$(short_version 3.12)" = "3.12" ]

mkdir -p "$TMP/venv-current/bin"
printf 'version_info = 3.12.14\nversion = 3.11.9\nhome = /old/python3.10/bin\n' > "$TMP/venv-current/pyvenv.cfg"
ck "version_info has priority" [ "$(venv_version "$TMP/venv-current")" = "3.12.14" ]

mkdir -p "$TMP/venv-version/bin"
printf 'version = 3.11.9\n' > "$TMP/venv-version/pyvenv.cfg"
ck "plain version is accepted" [ "$(venv_version "$TMP/venv-version")" = "3.11.9" ]

mkdir -p "$TMP/venv-home/bin"
printf 'home = /old/python3.10.12/bin\n' > "$TMP/venv-home/pyvenv.cfg"
ck "legacy home records major.minor" [ "$(venv_version "$TMP/venv-home")" = "3.10" ]

mkdir -p "$TMP/venv-link/bin"
: > "$TMP/venv-link/pyvenv.cfg"
ln -s /nix/store/gone/bin/python3.13 "$TMP/venv-link/bin/python"
ck "dangling link is the last fallback" [ "$(venv_version "$TMP/venv-link")" = "3.13" ]

mkdir -p "$TMP/venv-empty/bin"
: > "$TMP/venv-empty/pyvenv.cfg"
ck "unknown version stays empty" [ -z "$(venv_version "$TMP/venv-empty")" ]

echo "2. repair_venv updates links and pyvenv.cfg"
mkdir -p "$TMP/repair/bin" "$TMP/python/bin"
printf 'home = /old/bin\n' > "$TMP/repair/pyvenv.cfg"
: > "$TMP/python/bin/python3.12"
repair_venv "$TMP/repair" "$TMP/python/bin/python3.12" 3.12
ck "python points at the selected interpreter" [ "$(readlink "$TMP/repair/bin/python")" = "$TMP/python/bin/python3.12" ]
ck "python3 uses the local trampoline" [ "$(readlink "$TMP/repair/bin/python3")" = "python" ]
ck "versioned python uses the local trampoline" [ "$(readlink "$TMP/repair/bin/python3.12")" = "python" ]
ck "existing home is replaced" [ "$(head -n 1 "$TMP/repair/pyvenv.cfg")" = "home = $TMP/python/bin" ]

mkdir -p "$TMP/repair-append/bin"
printf 'version = 3.12.14\n' > "$TMP/repair-append/pyvenv.cfg"
repair_venv "$TMP/repair-append" "$TMP/python/bin/python3.12" 3.12
ck "missing home is appended" [ "$(tail -n 1 "$TMP/repair-append/pyvenv.cfg")" = "home = $TMP/python/bin" ]

echo "3. verify_file enforces size and requested SHA-256"
printf bad > "$TMP/model"
model_sha=$(sha256sum -- "$TMP/model" | cut -d' ' -f1)
zeros=0000000000000000000000000000000000000000000000000000000000000000
ck "matching size and SHA-256 pass" verify_file "$TMP/model" 3 "$model_sha"
ck_fails "same-size content with the wrong SHA-256 fails" verify_file "$TMP/model" 3 "$zeros"
ck_fails "wrong size fails before hashing" verify_file "$TMP/model" 4 "$model_sha"
mkdir "$TMP/no-sha"
ln -s "$(command -v stat)" "$TMP/no-sha/stat"
sha_rc=0
(
  # shellcheck disable=SC2123 # Isolate PATH so sha256sum is genuinely absent.
  PATH="$TMP/no-sha"
  verify_file "$TMP/model" 3 "$zeros"
) || sha_rc=$?
ck "missing sha256sum cannot skip a requested hash" [ "$sha_rc" -ne 0 ]

echo
echo "lib.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
