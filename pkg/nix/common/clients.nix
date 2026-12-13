{pkgs}:
with pkgs; [
  argocd
  awscli2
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
