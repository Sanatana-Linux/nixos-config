# NixOS Docker VM under Incus.
#
# The guest is evaluated as a separate NixOS system (docker-vm-guest.nix) and
# its disk is built by the upstream incus-virtual-machine module (systemd-repart
# + qcow2). That qcow2 is wrapped in the Incus unified image format
# (metadata.yaml + rootfs.img) and imported by a systemd oneshot, which then
# creates the VM if it does not exist and starts it.
#
# The image is not rebuilt on every host switch: `incus rebuild` replaces the
# root disk. Use `dockervm rebuild` when you want the new image and accept that
# data on the VM root disk is discarded.
{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.modules.system.virtualization.dockerVm;

  guest = import (pkgs.path + "/nixos/lib/eval-config.nix") {
    system = pkgs.stdenv.hostPlatform.system;
    modules = [
      ./docker-vm-guest.nix
      {
        services.dockerVmGuest = {
          searxngPort = cfg.searxngPort;
          gpu = cfg.gpuAddress != null;
        };
      }
    ];
  };

  # Incus VM images are a unified tarball: metadata.yaml plus rootfs.img, which
  # must be a qcow2. The tarball hash becomes the image fingerprint, so the
  # oneshot only imports a new image when the derivation changes.
  incusImage =
    pkgs.runCommand "docker-vm-incus-image.tar.xz" {
      nativeBuildInputs = [pkgs.coreutils pkgs.gnutar pkgs.qemu-utils pkgs.xz];
    } ''
      mkdir -p image
      cp ${guest.config.system.build.repartImage}/${guest.config.image.baseName}.qcow2 \
        image/rootfs.img
      chmod u+w image/rootfs.img
      ${optionalString (cfg.diskSize > 0) ''
        qemu-img resize image/rootfs.img ${toString cfg.diskSize}M
      ''}
      cat > image/metadata.yaml <<EOF
      architecture: ${pkgs.stdenv.hostPlatform.parsed.cpu.name}
      creation_date: 1
      properties:
        description: NixOS Docker VM
        os: nixos
        release: ${guest.config.system.nixos.release}
      EOF
      tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner \
        -C image -cJf $out metadata.yaml rootfs.img
    '';

  incusCli = config.virtualisation.incus.clientPackage;

  # Shared by the boot oneshot and `dockervm rebuild`. Both are idempotent.
  importImage = ''
    want=$(sha256sum ${incusImage} | cut -d' ' -f1)
    if ! incus image info "$want" >/dev/null 2>&1; then
      incus image import ${incusImage} --alias docker-vm
    fi
    incus image alias delete docker-vm >/dev/null 2>&1 || true
    incus image alias create docker-vm "$want"
  '';

  ensureProfile = ''
    if ! incus profile show docker-vm >/dev/null 2>&1; then
      incus profile create docker-vm
      incus profile device add docker-vm root disk path=/ pool=${escapeShellArg cfg.pool}
      incus profile device add docker-vm eth0 nic name=eth0 network=incusbr0
    fi
  '';

  ensureVm = ''
    name=${escapeShellArg cfg.name}
    if ! incus info "$name" >/dev/null 2>&1; then
      incus init docker-vm "$name" --vm --no-profiles -p docker-vm
      incus config set "$name" limits.cpu ${toString cfg.cpus}
      incus config set "$name" limits.memory ${escapeShellArg cfg.memory}
      # Unsigned guest kernel/driver: the VM firmware never enforces
      # Secure Boot, so no keys are enrolled.
      incus config set "$name" security.secureboot false
      # Plain TCP forward, not a reverse proxy: LAN clients reach SearXNG at
      # kamala:8080 and the guest's fixed 10.42.0.10 never has to be exposed.
      incus config device add "$name" searxng proxy \
        listen=tcp:0.0.0.0:${toString cfg.searxngPort} \
        connect=tcp:10.42.0.10:${toString cfg.searxngPort}
      ${optionalString (cfg.gpuAddress != null) ''
      incus config device add "$name" gpu pci address=${escapeShellArg cfg.gpuAddress}
    ''}
    fi
    incus start "$name" >/dev/null 2>&1 || true
  '';
in {
  options.modules.system.virtualization.dockerVm = {
    enable = mkEnableOption "NixOS Docker VM managed by Incus";

    name = mkOption {
      type = types.str;
      default = "dockerhost";
      description = "Incus instance name.";
    };

    pool = mkOption {
      type = types.str;
      default = "default";
      description = "Incus storage pool for the VM root disk.";
    };

    cpus = mkOption {
      type = types.int;
      default = 4;
      description = "vCPUs assigned to the VM.";
    };

    memory = mkOption {
      type = types.str;
      default = "8GiB";
      description = "Memory limit for the VM.";
    };

    diskSize = mkOption {
      type = types.int;
      default = 122880;
      description = ''
        VM root disk size in MiB. The qcow2 stays sparse; the guest grows the
        root partition to fill it on first boot. Set to 0 to keep the size of
        the built image.
      '';
    };

    searxngPort = mkOption {
      type = types.port;
      default = 8080;
      description = "Host/LAN port forwarded to SearXNG in the VM.";
    };

    gpuAddress = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "0000:01:00.0";
      description = ''
        PCI address of a GPU to pass through. The host must already bind that
        device to vfio-pci; while the VM runs, the host NVIDIA driver cannot use
        the card (so host Ollama has no GPU). Leave null to keep the GPU on the
        host.
      '';
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = config.modules.system.virtualization.incus.enable;
        message = "modules.system.virtualization.dockerVm requires Incus";
      }
    ];

    systemd.services.incus-docker-vm = {
      description = "Import the NixOS Docker VM image and create/start the Incus VM";
      after = ["incus.service" "network-online.target"];
      requires = ["incus.service"];
      wants = ["network-online.target"];
      wantedBy = ["multi-user.target"];
      unitConfig.RequiresMountsFor = ["/var/lib/incus"];
      path = [incusCli pkgs.coreutils pkgs.gawk];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        set -eu
        # incus.service is up, but the daemon may still be binding the socket.
        for _ in $(seq 1 30); do
          incus info >/dev/null 2>&1 && break
          sleep 1
        done
        ${importImage}
        ${ensureProfile}
        ${ensureVm}
      '';
    };

    networking.firewall.allowedTCPPorts = [cfg.searxngPort];

    environment.systemPackages = [
      (pkgs.writeShellScriptBin "dockervm" ''
        set -eu
        case ''${1:-status} in
          up) incus start ${escapeShellArg cfg.name} >/dev/null 2>&1 || true ;;
          down) incus stop ${escapeShellArg cfg.name} --force ;;
          status) incus info ${escapeShellArg cfg.name} | sed -n '1,8p' ;;
          rebuild)
            printf 'Rebuilding %s; the VM root disk is replaced.\n' ${escapeShellArg cfg.name} >&2
            incus stop ${escapeShellArg cfg.name} --force >/dev/null 2>&1 || true
            ${importImage}
            incus rebuild ${escapeShellArg cfg.name} docker-vm
            incus start ${escapeShellArg cfg.name} >/dev/null 2>&1 || true
            ;;
          *) printf 'usage: dockervm up|down|status|rebuild\n' >&2; exit 2 ;;
        esac
      '')
    ];
  };
}
