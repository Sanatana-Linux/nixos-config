{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.modules.system.virtualization.incus;
in {
  options.modules.system.virtualization.incus = {
    enable = mkEnableOption "Incus container and VM manager";

    ui.enable = mkOption {
      type = types.bool;
      default = true;
      description = ''
        Enable the Incus web UI (incus-ui-canonical), served by the daemon at
        https://<host>:8443/ui. Requires httpsAddress to be a plain ":port" so
        the daemon listens on every interface.
      '';
    };

    httpsAddress = mkOption {
      type = types.str;
      default = ":8443";
      description = "Value for core.https_address: the Incus REST API and web UI listen here.";
    };

    pool = {
      name = mkOption {
        type = types.str;
        default = "default";
        description = "Fast Incus storage pool on the containers NVMe (mounted at /var/lib/incus).";
      };
      source = mkOption {
        type = types.str;
        default = "/var/lib/incus/storage-pools/default";
        description = "btrfs subvolume backing the pool. Lives on cryptcontainers.";
      };
    };

    bulkPool = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Create the bulk pool on the 2 TB /data disk.";
      };
      name = mkOption {
        type = types.str;
        default = "bulk";
        description = "Name of the bulk pool.";
      };
      source = mkOption {
        type = types.str;
        default = "/data/incus";
        description = "btrfs subvolume for the bulk pool. Sibling of the SMB share root.";
      };
    };

    archivePool = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Create the cold-tier pool on the LUKS-encrypted 2 TB /archive disk.";
      };
      name = mkOption {
        type = types.str;
        default = "archive";
        description = "Name of the archive pool.";
      };
      source = mkOption {
        type = types.str;
        default = "/archive/incus";
        description = "btrfs directory for the archive pool, inside the /archive LUKS mount.";
      };
    };

    tails = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = ''
          Install the `tails` command: a throwaway Tails VM that is created
          ephemeral, so stopping it destroys the machine and the next `tails up`
          boots a clean one from the ISO. The ISO path is a default only —
          `tails up /path/to/image.iso` overrides it per run because Tails
          releases change.
        '';
      };
      iso = mkOption {
        type = types.str;
        default = "/var/lib/incus/iso/tails.iso";
        description = "Path to the Tails ISO the VM boots from.";
      };
      name = mkOption {
        type = types.str;
        default = "tails";
        description = "Name of the ephemeral Incus instance.";
      };
      cpus = mkOption {
        type = types.int;
        default = 2;
        description = "vCPUs for the Tails VM.";
      };
      memory = mkOption {
        type = types.str;
        default = "4GiB";
        description = "Memory limit for the Tails VM.";
      };
      profile = mkOption {
        type = types.str;
        default = "default";
        description = "Incus profile the Tails VM is created with.";
      };
    };

    adminUsers = mkOption {
      type = types.listOf types.str;
      default = [];
      description = "Users added to the incus-admin group so `incus` works without sudo.";
    };

    extraPreseed = mkOption {
      type = types.attrs;
      default = {};
      description = "Merged into the generated preseed (instances are not preseed-able).";
    };
  };

  config = mkIf cfg.enable {
    # Incus on NixOS refuses to evaluate with the iptables firewall backend.
    # Docker is on the way out, so the host moves to nftables now; running
    # containers keep working through iptables-nft until they are migrated.
    networking.nftables.enable = true;

    virtualisation.incus = {
      enable = true;

      ui.enable = cfg.ui.enable;

      preseed =
        {
          config = {
            "core.https_address" = cfg.httpsAddress;
          };

          storage_pools =
            [
              {
                name = cfg.pool.name;
                driver = "btrfs";
                config = {
                  source = cfg.pool.source;
                };
              }
            ]
            ++ optional cfg.bulkPool.enable {
              name = cfg.bulkPool.name;
              driver = "btrfs";
              config = {
                source = cfg.bulkPool.source;
              };
            }
            ++ optional cfg.archivePool.enable {
              name = cfg.archivePool.name;
              driver = "btrfs";
              config = {
                source = cfg.archivePool.source;
              };
            };

          networks = [
            {
              name = "incusbr0";
              type = "bridge";
              config = {
                "ipv4.address" = "10.42.0.1/24";
                "ipv4.nat" = "true";
                "ipv4.dhcp.ranges" = "10.42.0.100-10.42.0.254";
                "ipv6.address" = "none";
              };
            }
          ];

          profiles =
            [
              {
                name = "default";
                devices = {
                  eth0 = {
                    name = "eth0";
                    network = "incusbr0";
                    type = "nic";
                  };
                  root = {
                    path = "/";
                    pool = cfg.pool.name;
                    type = "disk";
                  };
                };
              }
              {
                # GPU profile for the GTX 1080 (sm_61, driver 580).
                name = "gpu";
                devices = {
                  eth0 = {
                    name = "eth0";
                    network = "incusbr0";
                    type = "nic";
                  };
                  root = {
                    path = "/";
                    pool = cfg.pool.name;
                    type = "disk";
                  };
                  gpu = {
                    type = "gpu";
                  };
                };
              }
            ]
            ++ optional cfg.bulkPool.enable {
              # Same as default but everything lands on the 2 TB bulk pool.
              name = "bulk";
              devices = {
                eth0 = {
                  name = "eth0";
                  network = "incusbr0";
                  type = "nic";
                };
                root = {
                  path = "/";
                  pool = cfg.bulkPool.name;
                  type = "disk";
                };
              };
            };

          projects = [
            {
              name = "homelab";
              config = {
                "features.images" = "true";
                "features.networks" = "true";
                "features.profiles" = "true";
                "features.storage.volumes" = "true";
              };
            }
            {
              name = "ephemeral";
              config = {
                "features.images" = "true";
                "features.networks" = "false";
                "features.profiles" = "false";
                "features.storage.volumes" = "true";
              };
            }
          ];
        }
        // cfg.extraPreseed;
    };

    networking.firewall.allowedTCPPorts = [8443];

    # The pools live on /data and /archive; preseed must not run before those
    # are mounted, and /var/lib/incus is where the daemon keeps its state.
    systemd.services.incus-preseed.unitConfig.RequiresMountsFor = ["/data" "/archive" "/var/lib/incus"];

    users.users = genAttrs cfg.adminUsers (_: {
      extraGroups = ["incus-admin"];
    });

    # ISO drop for the throwaway Tails VM; `tails up` refuses to run if the
    # image is not here, so an empty directory is the honest default state.
    systemd.tmpfiles.rules = ["d /var/lib/incus/iso 0755 root root - -"];

    environment.systemPackages =
      [pkgs.incus-compose]
      ++ optional cfg.tails.enable (pkgs.writeShellScriptBin "tails" ''
        export TAILS_NAME=${escapeShellArg cfg.tails.name}
        export TAILS_ISO=${escapeShellArg cfg.tails.iso}
        export TAILS_CPUS=${escapeShellArg (toString cfg.tails.cpus)}
        export TAILS_MEMORY=${escapeShellArg cfg.tails.memory}
        export TAILS_PROFILE=${escapeShellArg cfg.tails.profile}
        exec ${pkgs.bash}/bin/bash ${./tails.sh} "$@"
      '');
  };
}
