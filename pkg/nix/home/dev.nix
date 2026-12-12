{pkgs}:
with pkgs; [
  protobuf
  android-tools
  arduino-cli
  ninja
  # FIXME: BROKEN PACKAGE (CSTD23 incompatibility)
  # protoc-gen-js
]
