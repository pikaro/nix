{
  lib,
  utils,
  sysInfo,
  ...
}: let
  zshNamedDirectoriesCommonMap = {
    "c" = "$HOME/.config";
    "b" = "$HOME/src/dre/dotfiles/dotbin";
    "i" = "$HOME/src/dre/dotfiles/dotinc";
    "a" = "$HOME/src/dre/dotfiles/agents";
    "v" = "$HOME/src/dre/dotfiles/nvim";
    "n" = "$HOME/src/dre/dotfiles/nix";
    "bar" = "$HOME/src/dre/dotfiles/sketchybar";
    "kitty" = "$HOME/src/dre/dotfiles/kitty";
  };
  zshNamedDirectoriesHostMaps = {
    home = {
      "k" = "$HOME/src/dre/k8s";
      "t" = "$HOME/src/dre/terraform";
    };
    work = {
      "t" = "$HOME/src/gdn/terraform";
      "lz" = "$HOME/src/gdn/terraform/landing-zone";
    };
  };
  zshNamedDirectoriesMap = zshNamedDirectoriesCommonMap // zshNamedDirectoriesHostMaps.${sysInfo.profile};
  zshNamedDirectories =
    utils.misc.formatListJoin "hash -d %s"
    (lib.mapAttrsToList (name: path: ''${name}="${path}"'') zshNamedDirectoriesMap)
    "\n";
in {
  enable = true;
  enableCompletion = true;
  # FIXME: What is this from docs?
  # environment.pathsToLink = [ "/share/zsh" ];

  autosuggestion = {
    enable = true;
  };

  history = {
    append = true;
    expireDuplicatesFirst = true;
    extended = true;
    findNoDups = true;
    ignoreAllDups = true;
    ignoreSpace = true;
    save = 10000;
    saveNoDups = true;
    share = false;
    size = 10000;
  };

  initContent = ''
    stty -ixon

    bindkey '^[[3~' delete-char

    ${zshNamedDirectories}

    . ~/.local/shell-include/entrypoint.sh

    if [ -f ~/.zshrc.local ]; then
      . ~/.zshrc.local
    fi
  '';

  envExtra = ''
    PATH_ORIG="$PATH"
    PATH_SYS="/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
    PATH_NIX="''${PATH_ORIG%''${PATH_SYS}}"
    eval "$(/opt/homebrew/bin/brew shellenv)"
    PATH_BREW="''${PATH%''${PATH_ORIG}}"
    PATH="$PATH_NIX$PATH_BREW:$PATH_SYS"
    PATH="$HOME/.bin:$PATH"
    PATH="$HOME/.local/bin:$PATH"
    PATH="$HOME/.local/gitbin:$PATH"
    export PATH
  '';

  syntaxHighlighting = {
    enable = true;
  };
}
