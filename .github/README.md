<h1 align="center"> Sanatana Linux</h1>

<div style="display: inline-bock; width: 100%;">

<img width="672px"  align="center"  src="https://github.com/Sanatana-Linux/nixos-config/blob/main/.github/assets/sanatana-linux-icon.png?raw=true" alt="Om Puurnnam-Adah Puurnnam-Idam Puurnnaat-Puurnnam-Udacyate | Puurnnasya Puurnnam-Aadaaya Puurnnam-Eva-Avashissyate || Om Shaantih Shaantih Shaantih "/>
</div>
<br> 
<strong><h3><em><big><b>सनातन (SANATANA)</b></big>: <br></em></h3>
<pre style=" display: block; margin-left: 45px;"><q>Perpetual, constant, eternal, permanent; Firm, fixed, settled; Primeval, ancient.</q></strong>  - <a href="https://dsal.uchicago.edu/cgi-bin/app/apte_query.py?qs=Sanatana&matchtype=default">DSAL Online Sanskrit Dictionary</a></pre>

<br>

<hr>

<br>

[![built with nix](https://builtwithnix.org/badge.svg)](https://builtwithnix.org)

> [!Warning]
>
> This is my personal NixOS configuration. It changes without notice, breaks between long stretches of stability, and exists to serve my workflow. You're welcome to read through it and borrow ideas, but treat it as a reference, not a template.

## Firefox

The Firefox UI customizations previously maintained in `Thomashighbaugh/firefox` are continued in [Sanatana-Linux/pyrefox](https://github.com/Sanatana-Linux/pyrefox). Pyrefox forks Firefox and applies these UI modifications during compilation, avoiding the security vulnerabilities associated with `userChrome.js` engines and providing a more seamless developer experience, at the expense of rapid iteration.

## Hosts

| Host | Machine | Description |
| ------------- | ----------------------- | ----------------------------------------------- |
| bagalamukhi | Lenovo Legion 16IRX9H | Primary workstation (NVIDIA + Intel, AwesomeWM) |
| kamala | AMD desktop (ASUS Pro WS, Ryzen 9) | Desktop workstation (NVIDIA GTX 1080, AwesomeWM) |
| matangi | Lenovo Legion Pro | Secondary laptop (NVIDIA + Intel, XFCE) |
| bhairavi | QEMU VM | VM test bed |
| dhumavati | Raspberry Pi 3 | Headless DNS/ad-blocker (aarch64, Blocky) |
| chhinamasta | Live USB / ISO | Portable installer and rescue environment |

bash
# Build and switch
nixos-rebuild switch --flake .#bagalamukhi --impure --sudo

# Test without switching
nixos-rebuild test --flake .#bagalamukhi --impure --sudo

# Build ISO
nix build .#nixosConfigurations.chhinamasta.config.system.build.isoImage --impure


## Module architecture

Every module exposes config.modules.<category>.<name>.enable and guards its configuration behind mkIf. Hosts import all modules but only activate what they need.


modules/
  nixos/                        # System-level modules
    ai/                         # AI/ML tooling (Ollama, CUDA)
    base/                       # Core system (Nix settings, services)
    desktop/                    # Desktop environments (AwesomeWM, XFCE)
    environment/                # Environment variables, session
    hardware/                   # NVIDIA, audio (PipeWire), Lenovo, Bluetooth
    packages/                   # Package collections
    performance/                # ZRAM, systemd-oomd, CachyOS kernel
    power/                      # Power management
    printer/                    # Printing
    programs/                   # Thunar, nix-ld, misc programs
    security/                   # SSH, doas, TPM2
    services/                   # Networking, systemd units, Android
    shell/                      # Shell configuration
    system/                     # Boot, locale, users, virtualization
  home-manager/                 # User-level modules (Home Manager)
    desktop/                    # Per-user desktop config (GTK, cursors)
    environment/                # Per-user env vars
    packages/                   # Per-user package sets
    programs/                   # Firefox, Neovim, Kitty, Vesktop
    services/                   # User services
    shell/                      # Zsh, Starship
    users/                      # Per-user configs (tlh, smg, user)


Module structure:

nix
{ config, lib, ... }:
let
  cfg = config.modules.category.name;
in {
  options.modules.category.name = {
    enable = lib.mkEnableOption "description";
  };
  config = lib.mkIf cfg.enable {
    # ...
  };
}


## Documentation

<img width="150px" height="150px"  src="./assets/nix.svg" alt="prettier nixos label" align="right" />

### Quickstart

**[Installation quickstart](../.documentation/quickstart.md)** — single-command install with disko + LUKS2 + TPM2 auto-unlock.

### Installation and setup

1. [Encrypted root setup](../.documentation/encrypted-root.md)
1. [Live USB / ISO](../.documentation/live-usb.md)

### Nix reference

1. [Nix commands](../.documentation/nix-commands.md)
1. [Nix modules explained coherently](../.documentation/Nix_Modules_Explained_Coherently.md) — how NixOS modules actually work, from a Reddit post worth saving.
1. [Flakes](../.documentation/FLAKES.md)
1. [flake.nix walkthrough](../.documentation/flake.nix.md)
1. [Repository templates](../.documentation/using-repository-templates.md) — 44 dev shell templates.
1. [Searching and installing packages](../.documentation/searching-and-installing-packages.md)

### Hardware and desktop

1. [NVIDIA settings](../.documentation/nvidia-settings.md)
1. [Advanced BIOS for Lenovo Legion](../.documentation/archived/advanced_bios/lenovo-advanced-bios.md) (archived — use the UEFI Firmware Settings entry in GRUB instead).

### Secrets

1. [Secrets research](../.documentation/secrets-research.md)
1. [Secrets](../.documentation/secrets.md)
1. [SOPS](../.documentation/sops.md)

### Debugging

1. [Debugging journal](../.documentation/debugging/index.md)
1. [NVIDIA reinstallation](../.documentation/debugging/nvidia-reinstallation-nightmare.md)
1. [CUDA compatibility](../.documentation/debugging/cuda-compat.md)
1. [Nix store issues](../.documentation/debugging/nix-store-issue.md)
1. [CPU/memory overload](../.documentation/debugging/cpu-mem-overload-install.md)
1. [Display manager troubleshooting](../.documentation/debugging/display-manager.md)
1. [Zsh slowdown](../.documentation/debugging/zsh-slowdown.md)
1. [Systemd VConsole](../.documentation/debugging/systemd-vconsole-setup-font.md)
1. [GCC compilation](../.documentation/debugging/gcc-cannot-compile-during-rebuild.md)
1. [Not enough memory](../.documentation/debugging/not-enough-memory.md)
1. [Annoying permissions](../.documentation/debugging/annoying-permissions-errors.md)
1. [Neovim](../.documentation/debugging/nvim.md)

### Credits

1. [Inspiration and credits](../.documentation/credits.md)

## Swarm engineering

The module refactoring — migrating dozens of NixOS and Home Manager modules from activate-by-import to enable-by-option — was done with swarm engineering: multiple coding agents working in parallel on isolated worktrees, each handling one module conversion with a review gate before merge.

The work was mechanical but context-sensitive. Every file needed the same structural change, but each one had different options, different cross-module dependencies, and different ways to get subtly wrong. Agents handled the repetition; review gates caught the regressions. The agents carried Nix-specific prompts (see [AGENTS.md](../AGENTS.md)), and current Claude and Gemini models handle Nix well enough to do this kind of structured refactoring without constant hand-holding.

<figure>
<img src = "./assets/nix-trinity.svg" alt="Nix Trinity" width="100%" height="100%" align="center">

<figcaption> 
<a href="https://writerit.nl/software/nixos/my-personal-journey-into-nixos/">Image Sourced from the Writer IT Blog</a>
</figcaption>
</figure>
