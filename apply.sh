#!/usr/bin/env bash

if [ ! -e "${HOME}/.local/gitbin" ]; then
    echo "WARNING: Re-linking gitbin"
    ln -s ~/src/dre/dotfiles/dotbin ~/.local/gitbin
fi

if [ ! -e "${HOME}/.local/shell-include" ]; then
    echo "WARNING: Re-linking shell-include"
    ln -s ~/src/dre/dotfiles/dotinc ~/.local/shell-include
fi

# shellcheck source=../dotinc/entrypoint.sh
. "${HOME}/.local/shell-include/entrypoint.sh"

set -eEuo pipefail

SYSTEM_FLAKES=(
    "root"
    "nixpkgs"
    "nix-darwin"
    "home-manager"
)

UPDATE_ALL=0
UPDATE_REPOS=0

while getopts "uU" opt; do
    case $opt in
    u)
        UPDATE_ALL=1
        ;;
    U)
        UPDATE_REPOS=1
        ;;
    *)
        echo "Usage: $0 [-u] [-U] [-- darwin-rebuild arguments]" >&2
        exit 1
        ;;
    esac
done
shift "$((OPTIND - 1))"

# Use the same checkout for stash push and pop across the generation switch
NIXLINK="${HOME}/src/dre/dotfiles/dotbin/nixlink"
stash_status=0
"${NIXLINK}" stash push --exit-code || stash_status=$?
if ((stash_status == 2)); then
    trap '"${NIXLINK}" stash pop || _error "Could not restore local links. Retry nixlink stash pop."' EXIT
    _log "Restoring Home Manager links before the rebuild"
    "${NIXLINK}" clean
elif ((stash_status != 0)); then
    exit "${stash_status}"
fi

_log "Updating nix channels"

if [ "${UPDATE_ALL}" -eq 1 ]; then
    git pull
    _log "Updating all flakes"
    nix flake update
fi

if [ "${UPDATE_REPOS}" -eq 1 ]; then
    git pull
    SYSTEM_FLAKES_JSON="$(printf '%s\n' "${SYSTEM_FLAKES[@]}" | jq -R . | jq -s .)"
    FLAKES="$(nix flake metadata --json |
        jq -r --argjson system "${SYSTEM_FLAKES_JSON}" '(.locks.nodes | keys -
  $system)[]' |
        tr '\n' ' ')"

    _log "Updating flakes: ${FLAKES:-none}"

    # shellcheck disable=SC2086
    nix flake update $FLAKES || { _fatal "Failed to update flakes: $FLAKES"; }
fi

_log "Rebuilding nix-darwin configuration"
sudo darwin-rebuild switch --flake . "$@"
if ((stash_status == 2)); then
    trap - EXIT
    "${NIXLINK}" stash pop
fi

if git diff --quiet flake.lock; then
    _log "No changes in flake.lock"
else
    _log "flake.lock has changed, committing the changes"
    git add flake.lock
    git commit -m "Update flake.lock"
fi

_log "Cleaning up brew"
brew cleanup --prune=all
_log "Deleting old profile entries"
sudo -i nix profile wipe-history --profile /nix/var/nix/profiles/system --older-than 7d
_log "Cleaning up old nix generations"
nix-env --delete-generations old
sudo nix-env --delete-generations old
_log "Collecting nix garbage"
nix-collect-garbage -d
sudo nix-collect-garbage -d
_log "Optimising nix store"
nix-store --optimise
