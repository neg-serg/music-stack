#!/usr/bin/env bash
# Shared helpers for the music-stack scripts. Source it; never execute it.
# Source after `set -uo pipefail`.
#
# These four helpers lived in /etc/nixos/scripts/dev/lib.sh next to the music
# scripts; they only serve the venv-repair and model-download paths, so they
# moved with the scripts. Everything else in that file is a lint-gate harness
# and stayed on the host.

# Verify a file against a pinned size and optional SHA-256. A requested hash is
# mandatory: missing sha256sum must never silently degrade integrity checking.
verify_file() {
  local path="$1" want_size="$2" want_sha="$3" got_size got_sha
  [[ -f "$path" ]] || return 1
  got_size=$(stat -c %s -- "$path" 2> /dev/null) || return 1
  [[ "$got_size" == "$want_size" ]] || return 1
  if [[ -n "$want_sha" ]]; then
    command -v sha256sum > /dev/null 2>&1 || return 1
    got_sha=$(sha256sum -- "$path" | cut -d' ' -f1) || return 1
    [[ "$got_sha" == "$want_sha" ]] || return 1
  fi
  return 0
}

# "3.12.14" -> "3.12"; a bare "3.12" stays as is.
short_version() {
  local version="$1"
  if [[ "$version" == *.*.* ]]; then
    printf '%s\n' "${version%.*}"
  else
    printf '%s\n' "$version"
  fi
}

# Recover the interpreter version from both current and older pyvenv.cfg shapes.
# The dangling link is the last resort: its target name still records the version.
venv_version() {
  local venv="$1" version
  version=$(sed -n 's/^version_info *= *\([0-9][0-9.]*\).*/\1/p' "$venv/pyvenv.cfg" 2> /dev/null | head -1)
  if [[ -z "$version" ]]; then
    version=$(sed -n 's/^version *= *\([0-9][0-9.]*\).*/\1/p' "$venv/pyvenv.cfg" 2> /dev/null | head -1)
  fi
  if [[ -z "$version" ]]; then
    version=$(sed -n 's#^home *= *.*python\([0-9]\+\.[0-9]\+\).*#\1#p' "$venv/pyvenv.cfg" 2> /dev/null | head -1)
  fi
  if [[ -z "$version" ]]; then
    version=$(readlink "$venv/bin/python" 2> /dev/null | grep -o 'python3\.[0-9]*' | head -1 | sed 's/^python//' || true)
  fi
  printf '%s\n' "$version"
}

# Re-point the interpreter links and the stdlib home after the old Nix store
# interpreter was garbage-collected. Callers own interpreter selection/dry-run.
repair_venv() {
  local venv="$1" interpreter="$2" short="$3" prefix
  [[ -n "$venv" && -n "$interpreter" && -n "$short" ]] || return 2
  prefix=$(dirname "$(dirname "$interpreter")")
  ln -sfn "$interpreter" "$venv/bin/python"
  ln -sfn python "$venv/bin/python3"
  ln -sfn python "$venv/bin/python$short"
  if grep -q '^home *=' "$venv/pyvenv.cfg"; then
    sed -i "s#^home *= *.*#home = $prefix/bin#" "$venv/pyvenv.cfg"
  else
    printf 'home = %s/bin\n' "$prefix" >> "$venv/pyvenv.cfg"
  fi
}
