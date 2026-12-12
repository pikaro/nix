#!/usr/bin/env bash
# Build the system with additional packages and the locked inputs, without activating it

set -euo pipefail

usage() {
    echo "Usage: $0 [-n] PACKAGE..." >&2
    echo "  -n  Only evaluate, and list what would be built and downloaded" >&2
    exit 1
}

BUILD_ARGS=(--no-link --keep-going)
RESULT="Builds"
while getopts "n" opt; do
    case $opt in
    n)
        BUILD_ARGS+=(--dry-run)
        RESULT="Evaluates, not built"
        ;;
    *) usage ;;
    esac
done
shift "$((OPTIND - 1))"
(($# > 0)) || usage

FLAKE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export FLAKE
HOST="$(scutil --get LocalHostName)"
export HOST
export PACKAGES="$*"

# shellcheck disable=SC2016 # Nix interpolation, not shell
nix build --impure "${BUILD_ARGS[@]}" --expr '
  let
    flake = builtins.getFlake "git+file://${builtins.getEnv "FLAKE"}";
    system = flake.darwinConfigurations.${builtins.getEnv "HOST"};
    extra = {lib, pkgs, ...}: {
      environment.systemPackages = map (name:
        lib.attrByPath (lib.splitString "." name) (throw "Unknown package: ${name}") pkgs)
      (lib.splitString " " (builtins.getEnv "PACKAGES"));
    };
  in
    (system.extendModules {modules = [extra];}).system
'
echo "${RESULT}: ${HOST} with $*"
