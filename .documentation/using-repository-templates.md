# Project templates

This repository ships 44 flake templates for dev environments, one per language or toolchain. They live in templates/ and are exposed as outputs.templates in the flake.

## Usage

bash
# 1. Init from a template
nix flake init -t /etc/nixos#templateName

# 2. Set up git (flakes need it)
git init

# 3. Replace placeholder names with your project name

# 4. Track the files so nix sees them
git add .

# 5. Enter the dev shell
nix develop


## Available templates

bun, c/c++, clojure, csharp, cue, dhall, elixir, elm, empty, gleam, go, hashi, haskell, haxe, java, jupyter, kotlin, latex, lean4, nickel, nim, nix, node, ocaml, opa, php, platformio, protobuf, pulumi, purescript, python, r, ruby, rust, rust-toolchain, scala, shell, swi-prolog, swift, vlang, zig.

Each template gives you a flake.nix with a dev shell containing the language toolchain, build tools, and common dependencies. Modify the flake if a project needs something specific.
