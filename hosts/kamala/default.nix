{
  inputs,
  lib,
  outputs,
  pkgs,
  ...
}: {
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    ./sops.nix
    ../../modules/nixos/system/users/tlh.nix
  ];

  # Overlays
  nixpkgs.overlays = [
    outputs.overlays.additions
    outputs.overlays.modifications
    outputs.overlays.stable-packages
    inputs.nur.overlays.default
    # llm-agents packages under the llm-agents namespace, built against this
    # repo's pinned nixpkgs (binaries substitute from cache.numtide.com).
    inputs.llm-agents.overlays.shared-nixpkgs
  ];

  # om — NixOS Operations Manager (Zig), replaces the old bash wrapper
  programs.om.enable = true;

  modules = {
    # System
    system = {
      systemd.enable = true;
      # Cron GC disabled — nix garbage collection is CPU/disk intensive.
      # Run manually when needed.
      cron.enable = false;
      boot = {
        enable = true;
        # New Albion artwork: the 580W shot on the left edge, window frame.
        theme = {
          enable = true;
          variant = "580W";
          style = "window";
          side = "left";
          color = "dark";
        };
        advancedBios.enable = true;
        development.enable = true;
        configurationLimit = 10;
        # Headless: no display is normally attached, so GRUB boots the default
        # entry on its own after the countdown.
        headless.enable = true;
      };
      networking = {
        enable = true;
        hostName = "kamala";
        # Wired desktop — always on the LAN dhumavati serves. Ignore the
        # router's public fallbacks and resolve through Blocky only.
        lanDns.enable = true;
        wifi = {
          randomMac = true;
          powersave = false;
        };
      };
      virtualization = {
        # Docker does not run on the host. It runs in the NixOS VM that
        # modules.system.virtualization.dockerVm builds and Incus starts.
        docker.enable = false;
        incus = {
          enable = true;
          ui.enable = true;
          adminUsers = ["tlh"];
        };
        dockerVm = {
          enable = true;
          cpus = 6;
          memory = "12GiB";
          diskSize = 122880;
        };
        virt-manager.enable = true;
        quickemu.enable = true;
        waydroid = {
          enable = true;
          users = ["tlh"];
        };
        lxc.enable = true;
      };
      apps = {
        nix-ld.enable = true;
        appimage = {
          enable = true;
          binfmt = true;
        };
        # SearXNG is a Docker image; it lives in the Incus docker guest, not
        # on the host.
        searxng.enable = false;
        thunar.enable = true;
        browsers = {
          googleChrome = true;
        };
        ai = {
          # Ollama stays on loopback: nothing off-box reaches it, in Docker or on the LAN, so the firewall needs no opening for it.
          ollama = {
            enable = true;
            package = pkgs.ollama-pascal;
          };
          core.enable = true;
        };
      };
      desktop = {
        awesomewm.enable = true;
        lightdm = {
          enable = true;
          # Headless most of the time: boot to the console, and start LightDM
          # from a tty once video is attached.
          autostart = false;
        };
      };
      performance = {
        default.enable = true;
        # undervolt is the Intel-only intel-undervolt/throttled stack; the
        # Ryzen 9 uses amd_pstate (guided mode) instead.
        undervolt.enable = false;
        cachy.enable = true;
        oomd.enable = true;
        zram.enable = true;
      };
      multimedia.enable = true;
      sleep = {
        enable = true;
        # Desktop: no lid, and the box must stay reachable over SSH, so no
        # idle suspend. Power button behaviour mirrors the laptops.
        lidCloseAction = "ignore";
        idleAction = null;
        powerKeyAction = "suspend";
        powerKeyLongPressAction = "poweroff";
      };
      security = {
        doas = {
          enable = true;
          adminUser = "tlh";
        };
        sudo.enable = true;
        polkit.enable = true;
        tpm.enable = true;
        # Secrets CLI tooling, installed into the system profile from the
        # external/secrets submodule so it is always the current build and
        # works from any directory.
        secretsTools.enable = true;

        # Firewall configuration
        firewall = {
          enable = true;
          allowSSH = true;
          allowHTTP = true; # Port 80
          allowHTTPS = true; # Port 443
          allowDevelopment = true; # Ports 3000, 5173, 8000, 8080 (SearXNG/dev), 8443
          # ComfyUI LAN access: ui-proxy binds 0.0.0.0:8188 in host network
          # mode, so it needs an explicit firewall opening — network_mode:
          # host does not get Docker's automatic NAT pass-through the way
          # published bridge ports do.
          customTcpPorts = [8188];
          logRefusedConnections = true;
          trustedInterfaces = ["lo" "localhost" "127.0.0.1"];
        };

        # SSH server — same port and policy as bagalamukhi so administration
        # from the laptop is uniform across the fleet.
        ssh = {
          enable = true;
          passwordAuthentication = true;
          permitRootLogin = "no";
          maxAuthTries = 3;
          port = 2222;
        };

        # Fail2ban for intrusion prevention
        fail2ban = {
          enable = true;
          maxRetry = 5;
          banTime = "1h";
          findTime = "10m";
          enableSSH = true;
          ignoreIPs = ["127.0.0.1/8" "::1" "192.168.1.0/24"];
        };
      };
    };

    base = {
      enable = true;
      fonts.enable = true;
      timezone = "America/Los_Angeles";
      nix.enable = true;
      permittedPackages.enable = true;
      services.enable = true;
      packages = {
        archives = {
          enable = true;
          basicFormats = true;
          modernCompression = true;
          parallelTools = true;
          specializedFormats = true;
          integrationLibs = true;
        };
        core.enable = true;
        development = {
          enable = true;
          linters = true;
          versionControl = true;
          buildTools = true;
          runtimeLanguages = true;
          luaEcosystem = true;
          rustEcosystem = true;
          nixUtilities = true;
          systemCompilers = true;
          webDevelopment = true;
          databases = true;
          editors = true;
          treeSitterGrammars = true;
          languageServers = true;
        };
        gui = {
          enable = true;
          applicationLauncher = true;
          mediaTools = true;
          developmentTools = true;
          windowManagement = true;
          messaging = true;
          fileTransfer = true;
          libs = {
            enable = true;
            coreGraphics = true;
            gobjectSupport = true;
            desktopIntegration = true;
            xfceSupport = true;
            audioTerminal = true;
            pythonBindings = true;
            fontSupport = true;
          };
        };
        python = {
          enable = true;
          development = true;
          webDevelopment = true;
          dataProcessing = true;
          systemIntegration = true;
          graphics = true;
        };
        system = {
          enable = true;
          filesystem = true;
          hardware = true;
          network = true;
          performance = true;
          desktop = true;
          multimedia = true;
        };
      };
    };

    # User
    users.tlh.enable = true;
    base.shell = {
      enable = true;
      zsh = true;
      variables.enable = true;
    };

    # Hardware
    hardware = {
      # AMD Ryzen 9 (Zen 2) + X570 platform — CPU/chipset kernel modules,
      # sensors (k10temp, nct6775, asus_ec_sensors) and AMD-V/IOMMU.
      amd.enable = true;
      # amd_pstate=guided, not active: Zen 2 has no reliable CPPC EPP support,
      # so active mode can pin the cores at the lowest non-linear frequency.
      amd.pstateMode = "guided";
      # Full kernel preemption for the lowest scheduling latency under load.
      amd.preemptFull = true;
      # Side-channel mitigations off — maximum throughput on a physically
      # trusted, single-tenant workstation behind the firewall.
      amd.mitigations = "off";
      # power-profiles-daemon is off: on Zen 2 its EPP hints are inert and it
      # pins the governor to powersave, which fights the responsiveness goal.
      # The static governor set at the bottom of this file drives frequency
      # scaling instead.
      amd.powerProfilesDaemon = false;
      # If amd_pstate fails to load ("_CPC object is not present in SBIOS"),
      # set BIOS APIC to XAPIC (not X2APIC/Auto) or update the BIOS, or set
      # amd.x2apicWorkaround = true to append nox2apic.

      nvidia = {
        enable = true;
        # ZOTAC GeForce GTX 1080 AMP — Pascal (GP104). The 590+ driver branches
        # dropped Maxwell/Pascal/Volta, so this card must stay on the 580 legacy
        # branch (legacy_580), which is the last to support it.
        driver = "legacy_580";
        # Pascal predates GSP firmware, runtime-D3 dynamic power management and
        # PCIe Resizable BAR — none of those parameters are emitted.
        turingOrNewer = false;
        cuda = {
          enable = true;
          # GTX 1080 is Pascal (compute capability 6.1). nixpkgs' default
          # capability list starts at 7.5, so without this every cudaSupport
          # package lacks sm_61 kernels and dies with "no kernel image available
          # for this device" at runtime.
          capabilities = ["6.1"];
          # Generates the CDI spec and installs the NVIDIA container
          # toolkit. Docker is off on the host; the toolkit stays because
          # Incus/other runtimes can consume the same spec and driver paths.
          containerRuntime = true;
        };
        lact.enable = true;
        # Single discrete GPU — the GTX 1080 (Pascal) drives every output
        # directly, so there is no Intel iGPU and PRIME must stay off.
        prime.enable = false;
        # Always-on CUDA workstation: keep the driver loaded between jobs so the
        # first kernel launch is not re-paid per process.
        nvidiaPersistenced = true;
      };
      # No Intel CPU/GPU on this machine (Ryzen 9 + NVIDIA only).
      # intel.enable is intentionally omitted.
      bluetooth.enable = true;
      udev.enable = true;
      devices = {
        android.enable = true;
      };
      sound.enable = true;
    };

    # Stylix
    stylix.enable = true;
  };

  # ── NIC bonding: enp5s0 + enp6s0f1 -> bond0 (192.168.1.203) ─────────
  # Both NICs sit on the same L2 segment and each flaps independently. Any
  # service that pinned a host address to .203 died with "cannot assign
  # requested address" the moment enp5s0 dropped — Docker's published ports in
  # particular. Bonding them active-backup gives the host one stable address
  # and survives a single NIC or cable failing. active-backup needs no
  # switch-side LACP configuration; 802.3ad is a later switch-config change.
  #
  # The bond clones enp5s0's MAC (d4:5d:64:d7:6d:2c) so the router's existing
  # .203 DHCP reservation still applies, and primary=enp5s0 keeps traffic on
  # the original NIC until it actually goes down.
  networking.networkmanager.ensureProfiles.profiles = {
    bond0 = {
      connection = {
        id = "bond0";
        type = "bond";
        interface-name = "bond0";
        autoconnect = "true";
        autoconnect-priority = "100";
      };
      bond = {
        mode = "active-backup";
        miimon = "100";
        primary = "enp5s0";
      };
      ethernet.cloned-mac-address = "d4:5d:64:d7:6d:2c";
      ipv4.method = "auto";
      # Never take the router's public fallbacks; dhumavati is the LAN resolver.
      ipv4.ignore-auto-dns = "true";
      ipv4.dns = "192.168.1.230";
      ipv6.method = "auto";
    };

    bond0-port-enp5s0 = {
      connection = {
        id = "bond0-port-enp5s0";
        type = "ethernet";
        interface-name = "enp5s0";
        master = "bond0";
        slave-type = "bond";
        autoconnect = "true";
        autoconnect-priority = "100";
      };
    };

    bond0-port-enp6s0f1 = {
      connection = {
        id = "bond0-port-enp6s0f1";
        type = "ethernet";
        interface-name = "enp6s0f1";
        master = "bond0";
        slave-type = "bond";
        autoconnect = "true";
        autoconnect-priority = "100";
      };
    };
  };

  # `ensureProfiles` only writes the keyfiles and reloads NetworkManager — it
  # never activates anything. Without this, NM would keep the auto-created
  # "Wired connection N" profiles on the ports and the bond would sit idle.
  # Activating bond0 first lets NM deactivate those profiles by enslaving the
  # NICs; deleting them afterwards stops them from winning the next boot race.
  systemd.services.nm-bond0-activate = {
    description = "Activate bond0 and drop NetworkManager's auto-created wired profiles";
    after = ["NetworkManager.service" "NetworkManager-ensure-profiles.service"];
    wants = ["NetworkManager-ensure-profiles.service"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${pkgs.networkmanager}/bin/nmcli connection up bond0 || true
      ${pkgs.networkmanager}/bin/nmcli connection delete "Wired connection 1" "Wired connection 2" 2>/dev/null || true
    '';
  };

  # Static CPU governor. With power-profiles-daemon disabled the amd_pstate
  # driver is driven by this governor; `performance` pins the clock for maximum
  # desktop responsiveness on this always-on workstation.
  powerManagement.cpuFreqGovernor = "performance";

  # ASUS Pro WS boards often need ACPI to relax resource checks so lm_sensors
  # and fan control daemons can read/write to the Nuvoton Super I/O PWM registers.
  boot.kernelParams = lib.mkAfter ["acpi_enforce_resources=lax"];

  # Modern cooling & fan curve daemon + GUI. Automatically detects hwmon sensors
  # (k10temp, asus_ec_sensors, nct6775, nvidia) and allows defining custom fan curves.
  programs.coolercontrol.enable = true;

  # Classic lm_sensors fancontrol service. Kept disabled by default until
  # generated with `sudo pwmconfig /tmp/fancontrol`. Once populated below, set enable = true.
  hardware.fancontrol = {
    enable = false;
    config = ''
      # /etc/fancontrol
      # Run 'sudo pwmconfig' to automatically generate this file.
      # Example:
      # INTERVAL=10
      # DEVPATH=hwmon2=devices/platform/nct6775.2592 hwmon1=devices/pci0000:00/0000:00:18.3
      # DEVNAME=hwmon2=nct6798 hwmon1=k10temp
      # FCTEMPS=hwmon2/pwm1=hwmon1/temp1_input
      # FCFANS=hwmon2/pwm1=hwmon2/fan1_input
      # MINTEMP=hwmon2/pwm1=30
      # MAXTEMP=hwmon2/pwm1=60
      # MINSTART=hwmon2/pwm1=150
      # MINSTOP=hwmon2/pwm1=0
    '';
  };

  # Pyrefox carries the userChrome theme inside the browser binary, so it
  # replaces the stock Firefox package outright — no profile chrome symlink.
  home-manager.users.tlh.modules.programs.firefox.package =
    inputs.pyrefox.packages.${pkgs.stdenv.hostPlatform.system}.default;

  # Host-specific display configuration — the NVIDIA GPU is the only adapter.
  services.xserver = {
    enable = true;
    videoDrivers = ["nvidia"];
    dpi = lib.mkForce 96;
  };

  # Suspend support: with powerManagement enabled, the nvidia-suspend/resume
  # services save and restore VRAM (NVreg_PreserveVideoMemoryAllocations), which
  # the power-key suspend this desktop uses needs. Runtime D3 (finegrained) stays
  # off — the GTX 1080 is the sole display adapter and must not drop to a low
  # power state.
  hardware.nvidia.powerManagement.enable = true;

  # /boot is a plaintext partition, so GRUB never cryptomounts (no prompt).
  # The root and data LUKS volumes are unlocked in the systemd initrd; TPM2
  # (AMD fTPM) auto-unlock is enrolled post-install, giving zero prompts.
  boot.initrd.systemd.tpm2.enable = true;

  # Shared LUKS keyfile, copied into the initrd (which lives on plaintext
  # /boot) so the containers volume unlocks without a prompt. The key lives at
  # /etc/cryptkeys/luks.key on the host — root-only directory (0700), outside
  # the repo, so it can never be committed. The absolute path is why every
  # build here needs --impure.
  boot.initrd.secrets = {
    "/etc/cryptkeys/luks.key" = /etc/cryptkeys/luks.key;
  };

  # The containers volume on the second NVMe is optional for booting: nothing
  # the system needs to reach multi-user lives on it. Without these, a missing
  # or slow-enumerating disk parks stage 1 on the device unit until systemd's
  # 90 s DefaultDeviceTimeoutSec expires, then drops to the emergency shell.
  # `nofail` keeps systemd-cryptsetup@cryptcontainers and the /var/lib/incus
  # mount from failing cryptsetup.target / the boot transaction, and the short
  # device timeout bounds the wait when the disk is absent entirely.
  boot.initrd.luks.devices.cryptcontainers = {
    crypttabExtraOpts = ["nofail" "x-systemd.device-timeout=10s"];
  };

  fileSystems."/var/lib/incus".options = [
    "nofail"
    "x-systemd.device-timeout=10s"
    "x-systemd.mount-timeout=10s"
  ];

  # Encrypted btrfs data and backup disks. Both unlock from the fTPM at boot;
  # nofail keeps a missing disk from blocking the boot transaction.
  boot.initrd.luks.devices.cryptwork = {
    device = "/dev/disk/by-uuid/0e3f17ba-cda4-4b2f-94a4-4c791f8e92ac";
    crypttabExtraOpts = ["tpm2-device=auto" "nofail" "x-systemd.device-timeout=10s"];
  };

  boot.initrd.luks.devices.cryptbackup = {
    device = "/dev/disk/by-uuid/e5148cab-c415-4a9b-923f-ebf6c0137890";
    crypttabExtraOpts = ["tpm2-device=auto" "nofail" "x-systemd.device-timeout=10s"];
  };

  fileSystems."/data" = {
    device = "/dev/mapper/cryptwork";
    fsType = "btrfs";
    options = [
      "subvol=@data"
      "compress=zstd:3"
      "noatime"
      "nofail"
      "x-systemd.device-timeout=10s"
      "x-systemd.mount-timeout=10s"
    ];
  };

  fileSystems."/backup" = {
    device = "/dev/mapper/cryptbackup";
    fsType = "btrfs";
    options = [
      "subvol=@backup"
      "compress=zstd:3"
      "noatime"
      "nofail"
      "x-systemd.device-timeout=10s"
      "x-systemd.mount-timeout=10s"
    ];
  };

  environment.systemPackages = [pkgs.btrfs-progs];

  # Monthly btrfs scrub catches bitrot on the two data disks.
  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = ["/data" "/backup"];
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  services = {
    displayManager.defaultSession = "none+awesome";
    # mDNS so `ssh kamala.local` (and avahi-browse) works from bagalamukhi
    # and the rest of the LAN without a DNS entry or static /etc/hosts line.
    avahi = {
      enable = true;
      nssmdns4 = true;
      settings.publish = {
        "disable-publishing" = false;
        "publish-addresses" = true;
      };
    };

    # Restic is cancelled for now. It was backing up /home/tlh/Data and /data
    # onto /backup on the same machine — same box, same PSU, same week; no
    # protection against the failures that actually happen. The repository is
    # intact at /backup/restic/main and still restorable via
    # /backup/restic-access.sh. Re-enable only when the repo lives off-box.
    #
    # A one-shot rescued the files that had been deleted from /home/tlh/Data:
    # /home/tlh/restic-recovery (unique content, 31 GiB, deduped against disk).

    # Authenticated LAN share for the storage disk.
    samba = {
      enable = true;
      openFirewall = true;
      settings = {
        global = {
          "server string" = "kamala storage";
          "workgroup" = "WORKGROUP";
          "security" = "user";
          "map to guest" = "never";
          "server min protocol" = "SMB2";
          "usershare allow guests" = "no";
          "publish shares" = "yes";
        };
        share = {
          path = "/data/share";
          comment = "kamala storage";
          browseable = "yes";
          "read only" = "no";
          "valid users" = "tlh";
          "create mask" = "0644";
          "directory mask" = "0755";
          "force group" = "users";
        };
      };
    };
  };

  # The share root lives on the empty 2 TB disk; the Incus bulk pool sits
  # beside it at /data/incus so VM images never show up in the SMB share. The
  # cold tier gets the same treatment on /archive.
  systemd.tmpfiles.rules = [
    "d /data/share 0775 tlh users - -"
    "d /data/incus 0700 root root -"
    "d /archive/incus 0700 root root -"
  ];

  system.stateVersion = "24.11";
}
