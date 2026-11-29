{pkgs}:
with pkgs; [
  ansible-lint
  # FIXME: BROKEN
  # hadolint
  kubeconform
  kubent
  shellcheck
  yamllint
]
