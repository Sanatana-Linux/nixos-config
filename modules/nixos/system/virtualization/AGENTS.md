<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-06-29 | Updated: 2026-06-29 -->

# modules/nixos/system/virtualization/

## Purpose
Virtualization and container support — Incus, Docker, LXC, libvirt/QEMU, Waydroid, and Quickemu.

## Key Files

| File | Description |
|------|-------------|
| `default.nix` | Re-exports virtualization submodules |
| `incus.nix` | Incus daemon, storage pools, preseed networks/profiles, web UI, `tails` command |
| `tails.sh` | Body of the `tails` wrapper: ephemeral Tails VM, ISO path accepted per run |
| `docker.nix` | Docker engine and docker-compose (hosts only; kamala keeps it off) |
| `lxc.nix` | LXC/LXD container support |
| `qemu-base.nix` | Shared virtualization base (libvirt, qemu) |
| `virt-manager.nix` | virt-manager GUI for libvirt VMs |
| `waydroid.nix` | Waydroid Android container |
| `quickemu.nix` | Quickemu VM launcher |

## Option Paths

All options are under `modules.system.virtualization.*`:

- `modules.system.virtualization.incus.enable` — Incus container/VM host
- `modules.system.virtualization.core.enable` — Core virtualization (Docker, containerd, libvirt)
- `modules.system.virtualization.docker.enable` — Docker container runtime
- `modules.system.virtualization.lxc.enable` — LXC/LXD container virtualization
- `modules.system.virtualization.virt-manager.enable` — Virtual machine management with virt-manager
- `modules.system.virtualization.waydroid.enable` — Android apps with Waydroid
- `modules.system.virtualization.quickemu.enable` — Quickemu simple QEMU wrapper

## For AI Agents

### Working In This Directory
- `core.nix` provides the base; other modules depend on it
- Docker users need to be added to the `docker` group
- Waydroid requires Wayland session and kernel binderfs support
- `incus.nix` enables nftables (Incus refuses the iptables backend) and preseed pools/profiles. Docker on the same host must tolerate nftables; kamala disables Docker instead.
- `tails` is only installed where Incus is enabled. `tails up <iso>` accepts a path so a new Tails release needs no rebuild; `down` destroys the ephemeral VM.
- `dockerhost` imports the `hosts/dockerhost` image and launches it with the `docker` profile (privileged, nesting, GPU, Incus proxy on 8080). Build the image with `nix build .#packages.x86_64-linux.dockerhost`, then `dockerhost up ./result`.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->