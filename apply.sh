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
    "nixpkgs-stable"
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

if ((UPDATE_ALL || UPDATE_REPOS)); then
    git pull
fi

# Updates go to a copy, which replaces flake.lock only once the system builds
# Nix rejects lock file paths through symlinks, such as /var on macOS
LOCK_CANDIDATE="$(realpath "$(mktemp)")"
cp flake.lock "${LOCK_CANDIDATE}"

if [ "${UPDATE_ALL}" -eq 1 ]; then
    _log "Updating all flakes"
    nix flake update --reference-lock-file "${LOCK_CANDIDATE}" --output-lock-file "${LOCK_CANDIDATE}"
fi

if [ "${UPDATE_REPOS}" -eq 1 ]; then
    SYSTEM_FLAKES_JSON="$(printf '%s\n' "${SYSTEM_FLAKES[@]}" | jq -R . | jq -s .)"
    FLAKES="$(nix flake metadata --json |
        jq -r --argjson system "${SYSTEM_FLAKES_JSON}" '(.locks.nodes | keys -
  $system)[]' |
        tr '\n' ' ')"

    _log "Updating flakes: ${FLAKES:-none}"

    # shellcheck disable=SC2086
    nix flake update --reference-lock-file "${LOCK_CANDIDATE}" --output-lock-file "${LOCK_CANDIDATE}" $FLAKES || { _fatal "Failed to update flakes: $FLAKES"; }
fi

_log "Building nix-darwin configuration"
if ! nix build ".#darwinConfigurations.$(scutil --get LocalHostName).system" \
    --reference-lock-file "${LOCK_CANDIDATE}" --output-lock-file "${LOCK_CANDIDATE}" --keep-going --no-link; then
    rm -f "${LOCK_CANDIDATE}"
    _fatal "Build failed. The system and flake.lock are unchanged."
fi
cat "${LOCK_CANDIDATE}" >flake.lock
rm -f "${LOCK_CANDIDATE}"

if [ "${UPDATE_ALL}" -eq 1 ]; then
    _log "Updating Homebrew"
    brew update
fi

_log "Activating nix-darwin configuration"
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

if [ "${UPDATE_ALL}" -eq 1 ]; then
    _log "Upgrading Homebrew packages"
    brew upgrade
    _log "Upgrading App Store apps"
    mas upgrade
fi

_log "Cleaning up brew"
brew cleanup --prune=all
_log "Deleting nix generations older than 7 days and collecting garbage"
nix-collect-garbage --delete-older-than 7d
sudo nix-collect-garbage --delete-older-than 7d
_log "Optimising nix store"
nix-store --optimise
