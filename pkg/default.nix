{
  lib,
  utils,
  inputs,
  ...
}: {pkgs, ...}: let
  # Top-level packages to install from the stable branch while unstable does not build them
  fromStable = [];
  pkgsStable = import inputs.nixpkgs-stable {
    inherit (pkgs.stdenv.hostPlatform) system;
    inherit (pkgs) config;
  };
  packages = pkgs // lib.getAttrs fromStable pkgsStable;
in {
  environment.systemPackages = lib.concatMap (file: import file {pkgs = packages;}) (utils.imp.getImports' ./nix);

  homebrew = let
    casks = lib.concatMap (path: import path) (utils.imp.getImports' ./brew/casks);
    brews = lib.concatMap (path: import path) (utils.imp.getImports' ./brew/brews);
    taps = lib.concatMap (path: import path) (utils.imp.getImports' ./brew/taps);
    masApps = utils.imp.doImports' ./appstore {};
  in {
    enable = true;
    onActivation = {
      # apply.sh -u upgrades Homebrew and App Store packages
      autoUpdate = false;
      cleanup = "uninstall";
      upgrade = false;
      extraFlags = [
        "--force-cleanup"
      ];
    };
    casks = casks;
    brews = brews;
    taps = taps;
    masApps = masApps;
  };
}
