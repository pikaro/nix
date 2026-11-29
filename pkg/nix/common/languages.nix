{pkgs}:
with pkgs; [
  cargo
  go
  gopls
  lua54Packages.luacheck
  (
    lua55Packages.lua.withPackages
    (
      ps:
        with ps; [
          sbarlua
          cjson
          luarocks
        ]
    )
  )
  nodejs
  pnpm
  pkgconf
  poetry
  (
    python314.withPackages
    (
      ps:
        with ps; [
          ansible-core
          boto3
          customtkinter
          gitpython
          # FIXME: BROKEN
          # datamodel-code-generator
          mdformat
          mdformat-gfm
          mdformat-mkdocs
          mdformat-frontmatter
          pip
          pydantic
          pydantic-settings
          pyobjc-framework-Cocoa
          tabulate
          tkinter
          numpy
          rich
        ]
    )
  )
  rustc
  uv
  yarn
]
