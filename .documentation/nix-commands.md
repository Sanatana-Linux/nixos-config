# Nix commands

Quick reference. The om wrapper handles most of these, but the raw commands are here when you need them.

## Flake operations

bash
# Validate the flake
nix flake check --impure

# Update all inputs
nix flake update

# Update a single input
nix flake lock --update-input nixpkgs

# Show flake outputs
nix flake show

# Show flake metadata
nix flake info


## Building and switching

bash
# Build without applying
nix build .#nixosConfigurations.bagalamukhi.config.system.build.toplevel --impure

# Switch to new config
nixos-rebuild switch --flake .#bagalamukhi --impure --sudo

# Test config (activate without adding to boot menu)
nixos-rebuild test --flake .#bagalamukhi --impure --sudo


## Running packages

bash
# Run a flake app
nix run .#my-app

# Run a package from nixpkgs
nix run nixpkgs#python3 -- --version

# Temporary shell with a package
nix shell nixpkgs#nodejs


## Garbage collection

bash
# List GC roots
nix-store --gc --print-roots

# Delete unused store paths
nix-collect-garbage

# Delete unused store paths + old generations
sudo nix-collect-garbage -d


## Misc

bash
# Format all nix files
alejandra .

# Prefetch a flake for packaging
nix flake prefetch github:owner/repo/rev

# Delete a specific store path
nix store delete /nix/store/...

# Enter project dev shell
nix develop

