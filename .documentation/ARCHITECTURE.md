# Architecture

How this NixOS configuration is put together.

## Project structure


/etc/nixos/
├── flake.nix               # Flake entry point — 18 inputs, 6 hosts
├── hosts/                  # Per-host configurations
│   ├── bagalamukhi/        # Lenovo Legion 5 Pro (tlh)
│   ├── kamala/             # AMD desktop, Ryzen 9 (tlh)
│   ├── matangi/            # Lenovo Legion Pro (smg)
│   ├── bhairavi/           # VM (tlh)
│   ├── dhumavati/          # Raspberry Pi 3, headless DNS (tlh)
│   └── chhinamasta/        # Live ISO installer (user)
├── modules/
│   ├── nixos/              # System-level modules (17 categories)
│   └── home-manager/       # User-level modules + per-user configs
├── overlays/               # Nixpkgs overlays (additions, modifications, stable pins)
├── pkgs/                   # Custom package derivations
├── external/               # Git submodules (awesome, nvim, firefox, secrets, etc.)
├── templates/              # 44 dev environment flake templates
└── shell.nix               # Development shell


## The module system

Every module uses the enable-by-option pattern — the same one NixOS itself uses. Importing a module does nothing until you set .enable = true.

nix
{ config, lib, pkgs, ... }:
with lib;
let
  cfg = config.modules.<category>.<name>;
in {
  options.modules.<category>.<name> = {
    enable = mkEnableOption "description of what this enables";
  };

  config = mkIf cfg.enable {
    # packages, services, kernel modules, etc.
  };
}


This means:

- All modules are imported by every host, but only the enabled ones produce configuration.
- One module can enable or configure another.
- Conflicts between modules raise clear errors instead of silently winning.
- Every available option is machine-discoverable.

### Module categories (modules/nixos/)

| Category | What's in it |
|----------|--------------|
| ai/ | Ollama, ComfyUI, CUDA |
| base/ | Nix settings, core services |
| desktop/ | Xorg, AwesomeWM, XFCE |
| environment/ | Environment variables |
| hardware/ | NVIDIA, Bluetooth, Lenovo, audio |
| packages/ | Package collections |
| performance/ | CachyOS kernel, ZRAM, systemd-oomd |
| power/ | Power management |
| printer/ | Printing |
| programs/ | Thunar, nix-ld, misc |
| security/ | doas, TPM2, SSH |
| services/ | Networking, systemd units, Android |
| shell/ | Shell configuration |
| system/ | Boot, locale, users, virtualization |

Each category directory has a default.nix that imports every module in that directory.

## How a system configuration is built

1. flake.nix defines a nixosConfigurations.<host> for each machine.
2. The host's default.nix imports all module categories and enables what it needs.
3. Each enabled module contributes its configuration.
4. NixOS merges everything — lists concatenate, attrsets merge deeply, simple values use the last definition.

A host config looks like:

nix
modules = {
  hardware = {
    nvidia.enable = true;
    bluetooth.enable = true;
  };
  desktop.awesomewm.enable = true;
};


## Home Manager integration

Home Manager runs as a NixOS module (not standalone). Each host's flake entry includes home-manager.nixosModules.home-manager and sets sharedModules to import the home-manager module tree.

Per-user configs live in modules/home-manager/users/<user>/default.nix. They manage shell configuration, programs (Firefox, Neovim, Kitty), desktop settings (GTK, cursors), and user services.

Both system and user configs apply on nixos-rebuild switch.

## Overlays and custom packages

overlays/ modifies the package set:

- additions/ — new packages not in nixpkgs
- modifications/ — patched or version-pinned packages
- stable-packages/ — packages pinned to the stable channel

pkgs/ holds custom derivations (packages built from scratch). Overlays are for modifying existing packages; pkgs/ is for new ones.

## Kernel modules and parameters

Kernel modules belong with the hardware module that needs them. If the NVIDIA module needs nvidia-drm in the initrd, it declares that itself — there's no central list to maintain.

nix
# modules/nixos/hardware/nvidia.nix
config = mkIf cfg.enable {
  boot.initrd.kernelModules = ["nvidia" "nvidia-drm"];
};


Use mkMerge for conditional configuration within a module:

nix
config = mkIf cfg.enable (mkMerge [
  { boot.kernelModules = ["i2c-dev"]; }
  (mkIf (cfg.motherboard == "intel") {
    boot.kernelModules = ["i2c-i801"];
  })
]);


## Git submodules

External configurations (Neovim, AwesomeWM, Firefox themes, secrets) live in external/ as git submodules. Each has its own repo and commit history.

Home Manager links them to their expected locations using mkOutOfStoreSymlink:

nix
xdg.configFile."nvim" = {
  source = config.lib.file.mkOutOfStoreSymlink /etc/nixos/external/nvim;
};


This creates ~/.config/nvim → /etc/nixos/external/nvim, so edits take effect immediately without a rebuild.

Do not modify files inside external/ from this repo — push changes to the submodule's own repository.

## Common commands

bash
# Build and switch
nixos-rebuild switch --flake .#bagalamukhi --impure --sudo

# Test without switching
nixos-rebuild test --flake .#bagalamukhi --impure --sudo

# Format all Nix files
alejandra .

# Build ISO
nix build .#nixosConfigurations.chhinamasta.config.system.build.isoImage --impure

# Enter dev shell
nix develop


## Adding a new module

1. Create modules/nixos/<category>/<name>.nix.
2. Add enable = mkEnableOption "...".
3. Wrap config in mkIf cfg.enable { ... }.
4. Add the file to modules/nixos/<category>/default.nix.
5. git add the new file (flakes only see tracked files).
6. Enable it in the host config: modules.<category>.<name>.enable = true;.
