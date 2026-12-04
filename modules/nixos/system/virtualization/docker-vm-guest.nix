# Guest side of the Incus Docker VM.
#
# This file is never imported by a host. modules.system.virtualization.dockerVm
# evaluates it as its own NixOS system and turns its disk image into an Incus
# VM image. It uses the upstream incus-virtual-machine module, which provides
# the systemd-repart disk, systemd-boot, growPartition and the Incus agent
# (so `incus exec` works without a login).
{
  config,
  lib,
  modulesPath,
  pkgs,
  ...
}: {
  imports = ["${modulesPath}/virtualisation/incus-virtual-machine.nix"];

  options.services.dockerVmGuest = {
    searxngPort = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "Port SearXNG listens on inside the VM.";
    };

    gpu = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Install the NVIDIA driver and container toolkit for a GPU passed
        through by the host. The host must have bound the card to vfio-pci, so
        the host driver no longer uses it while the VM runs.
      '';
    };
  };

  config = let
    cfg = config.services.dockerVmGuest;
  in {
    system.stateVersion = "24.11";

    networking.hostName = "dockerhost";
    # Fixed address on incusbr0 so the host-side proxy device has a stable
    # target. The Incus DHCP range starts at .100, so .10 is never handed out.
    networking.useNetworkd = true;
    networking.useDHCP = false;
    systemd.network.networks."10-incus" = {
      matchConfig.Name = "en*";
      address = ["10.42.0.10/24"];
      gateway = ["10.42.0.1"];
      dns = ["10.42.0.1"];
    };

    nixpkgs.config.allowUnfree = true;

    users.users.tlh = {
      isNormalUser = true;
      extraGroups = ["wheel" "docker"];
      initialPassword = "docker";
    };
    security.sudo.wheelNeedsPassword = false;

    virtualisation.docker = {
      enable = true;
      daemon.settings.features.cdi = true;
      autoPrune = {
        enable = true;
        dates = "weekly";
      };
    };
    virtualisation.oci-containers.backend = "docker";

    virtualisation.oci-containers.containers.searxng = {
      image = "searxng/searxng:latest";
      ports = ["${toString cfg.searxngPort}:8080"];
      autoStart = true;
      volumes = [
        "${./docker-vm-searxng.yml}:/etc/searxng/settings.yml:ro"
      ];
      environment.SEARXNG_SECRET = "7f3a1c9e-docker-vm-searxng-not-a-public-instance";
    };

    networking.firewall.enable = false;

    # Only meaningful together with modules.system.virtualization.dockerVm.gpuAddress:
    # the host binds the card to vfio-pci before Incus starts the VM.
    services.xserver.videoDrivers = lib.mkIf cfg.gpu ["nvidia"];
    hardware.nvidia = lib.mkIf cfg.gpu {
      package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
      modesetting.enable = true;
      open = false;
    };
    hardware.nvidia-container-toolkit.enable = lib.mkIf cfg.gpu true;

    documentation.enable = false;
    programs.command-not-found.enable = false;
  };
}
