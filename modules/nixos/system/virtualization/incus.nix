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
            };

          networks = [
            {
              name = "incusbr0";
              type = "bridge";
              config = {
                "ipv4.address" = "10.42.0.1/24";
                "ipv4.nat" = "true";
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

    # The bulk pool lives on /data; preseed must not run before it is mounted.
    systemd.services.incus-preseed.unitConfig.RequiresMountsFor = ["/data" "/var/lib/incus"];

    users.users = genAttrs cfg.adminUsers (_: {
      extraGroups = ["incus-admin"];
    });

    environment.systemPackages = with pkgs; [
      incus
      incus-compose
    ];
  };
}
