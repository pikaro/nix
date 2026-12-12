{pkgs}:
with pkgs; [
  argocd
  claude-code
  gh
  kubectl
  mariadb
  postgresql
  talosctl
  # Prebuilt, unlike vault
  vault-bin
  wireguard-tools
]
