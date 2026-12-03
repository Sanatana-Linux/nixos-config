# Declarative disk layout for Kamala (AMD desktop).
#
#   nix run github:nix-community/disko/latest -- --mode disko \
#     /etc/nixos/hosts/kamala/disko.nix
#
# WARNING: this WIPES the disks declared below and nothing else.
#
#   nvme0n1 (970 EVO …574756N)  ->  512M ESP (/boot/efi) + 1G /boot + LUKS2 root (ext4 /)
#   sdc     (Seagate 2TB)       ->  LUKS2 data       (ext4  /home/tlh/Data)
#   nvme1n1 (970 EVO …545721D)  ->  LUKS2 containers (btrfs /var/lib/incus)
#
# /data (2 TB Toshiba) and /backup (3 TB Hitachi) are deliberately NOT here.
# /data is a restic source and /backup holds the repository; both are created
# by hand and mounted from hosts/kamala/default.nix. disko wipes what it owns,
# so a reinstall must not be able to reach either one.
#
# BOTH LUKS volumes are formatted from the SAME passphrase file
# (/root/luks.key) so disko asks for NOTHING and the two share one password.
# Create it on the live ISO before running disko:
#
#   printf '%s' 'YOUR-PASSPHRASE' > /root/luks.key && chmod 600 /root/luks.key
#
# At boot the volumes unlock automatically via TPM2 (crypttabExtraOpts =
# tpm2-device=auto) once enrolled with `systemd-cryptenroll`; until then the
# initrd falls back to prompting for the passphrase.
#
# disko owns the mount layout, so generate the hardware config with:
#   nixos-generate-config --root /mnt --no-filesystems
{
  disko.devices.disk = {
    nvme = {
      type = "disk";
      device = "/dev/disk/by-id/nvme-Samsung_SSD_970_EVO_500GB_S5H7NS0N574756N";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            size = "512M";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot/efi";
              mountOptions = ["fmask=0022" "dmask=0022"];
            };
          };
          boot = {
            size = "1G";
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/boot";
            };
          };
          root = {
            size = "100%";
            content = {
              type = "luks";
              name = "cryptroot";
              passwordFile = "/root/luks.key";
              settings = {
                allowDiscards = true;
                crypttabExtraOpts = ["tpm2-device=auto"];
              };
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/";
              };
            };
          };
        };
      };
    };

    data = {
      type = "disk";
      device = "/dev/disk/by-id/ata-ST2000LM003_HN-M201RAD_S362J9AG918066";
      content = {
        type = "gpt";
        partitions.data = {
          size = "100%";
          content = {
            type = "luks";
            name = "cryptdata";
            passwordFile = "/root/luks.key";
            settings = {
              allowDiscards = true;
              crypttabExtraOpts = ["tpm2-device=auto"];
            };
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/home/tlh/Data";
            };
          };
        };
      };
    };

    # Second NVMe is Incus's state + fast storage pool. btrfs (not ext4) because
    # the pool driver needs subvolumes for snapshots and clones; an ext4 source
    # forces the snapshot-less "dir" driver. Unlocks from the keyfile copied
    # into the initrd by boot.initrd.secrets (see default.nix), so it never
    # prompts.
    nvme1 = {
      type = "disk";
      device = "/dev/disk/by-id/nvme-Samsung_SSD_970_EVO_500GB_S5H7NS0N545721D";
      content = {
        type = "gpt";
        partitions.containers = {
          size = "100%";
          label = "containers";
          content = {
            type = "luks";
            name = "cryptcontainers";
            settings = {
              allowDiscards = true;
              keyFile = "/etc/cryptkeys/luks.key";
            };
            content = {
              type = "filesystem";
              format = "btrfs";
              mountpoint = "/var/lib/incus";
              mountOptions = ["compress=zstd:3" "noatime"];
            };
          };
        };
      };
    };
  };
}
