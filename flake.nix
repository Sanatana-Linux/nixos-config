{
  description = "The ShizNix Upon Which I Constantly Nit Pick";

  inputs = {
    stable.url = "github:nixos/nixpkgs/nixos-26.05";
    # nixos-unstable, not nixos-unstable-small. The -small channel is a reduced
    # Hydra jobset: anything outside its subset has no store path and builds
    # locally (opencv, peakperf, gimp's deps, the kernel). CUDA substituters do
    # not require -small either — cache.nixos-cuda.org served every CUDA path at
    # the same revision this flake tracked.
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-generators = {
      url = "github:nix-community/nixos-generators";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nps = {
      url = "github:OleMussmann/Nix-Package-Search";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # New Albion GRUB2 themes. One module, per-host variant: the derivation is
    # built from theme/style/side/color/screen, so every host gets its own
    # generated theme directory rather than a shared fixed one.
    new-albion-grub = {
      url = "github:Sanatana-Linux/new-albion-grub2-themes";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-nightly = {
      url = "github:nix-community/flake-firefox-nightly";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pyrefox: Linux-only Firefox fork with the userChrome theme compiled in.
    # nixpkgs is deliberately NOT followed: the fork pins the Firefox 161.0
    # source and builds it with the buildMozillaMach from the nixpkgs revision
    # it was written against.
    pyrefox = {
      url = "github:Sanatana-Linux/pyrefox";
    };

    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Umbriel Wayland compositor (Noctalia). Tracks the `cachix` branch: CI
    # only advances it after a successful cache upload, so a switch downloads
    # prebuilt binaries instead of compiling the compositor. nixpkgs is
    # deliberately NOT followed: the cache is keyed to the nixpkgs revision
    # Umbriel was built against, and following ours would invalidate it.
    umbriel.url = "github:noctalia-dev/umbriel/cachix";

    sharabha-gtk = {
      url = "github:Sanatana-Linux/sharabha-gtk-theme";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # The private secrets checkout. A git flake's store copy leaves gitlink
    # directories empty, so the submodule's scripts are unreachable from pure
    # evaluation. The submodule is its own repo (and its own flake), so it is
    # declared as a local git input: its committed tree is copied into the
    # store and pure evaluation can import scripts.nix from sourceInfo.
    secrets = {
      url = "git+file:///etc/nixos/external/secrets";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # PAM authentication bindings for Lua, loaded by awesome as
    # require("liblua_pam"). nixpkgs' lua-pam is marked broken under LuaJIT
    # (awesome runs LuaJIT, so a 5.2-ABI build will not load) and installs as
    # pam.so rather than the liblua_pam.so this config expects. This fork
    # builds against LuaJIT and installs liblua_pam.so under lib/lua/5.1.
    lua-pam = {
      url = "github:Thomashighbaugh/lua-pam";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    om = {
      url = "github:Sanatana-Linux/om";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # mandir — Sanatana Linux Wayland compositor + mshell desktop. The
    # source also lives in the external/mandir submodule (same pin
    # discipline as om/pyrefox). nixpkgs MUST be followed: mlogind dlopens
    # the system's PAM modules, so it has to link the same glibc as the
    # system. Cache hits come from mandir's flake.lock pinning the same
    # nixpkgs rev as this repo.
    mandir = {
      url = "github:Sanatana-Linux/mandir";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # CachyOS kernels. Deliberately does NOT follow our nixpkgs: the lantian
    # Hydra cache only holds builds made with this flake's own pinned revision,
    # and the overlay's derivation hashes are keyed to it. The `release` branch
    # only advances after Hydra has built and cached the kernel, so pinning to
    # it is what keeps a switch a download rather than a compile.
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";
  };

  outputs = {
    self,
    nixpkgs,
    stable,
    home-manager,
    stylix,
    new-albion-grub,
    sharabha-gtk,
    om,
    ...
  } @ inputs: let
    inherit (self) outputs;
    # Supported systems for your flake packages, shell, etc.
    systems = [
      "aarch64-linux"
      "x86_64-linux"
    ];
    # This is a function that generates an attribute by calling a function you
    # pass to it, with each system as an argument
    forAllSystems = nixpkgs.lib.genAttrs systems;

    # Stylix master hardcodes release "26.11" and home-manager tracks
    # release-26.05 while our nixpkgs is 27.05 (unstable). Both follow
    # our nixpkgs input, so the code is in sync — only the version
    # strings lag. Silence until upstream catches up. Checked: 2026-11-29.
    releaseCheckOverrides = {
      stylix.enableReleaseChecks = false;
    };
    hmReleaseOverride = {home.enableNixpkgsReleaseCheck = false;};
  in {
    # Alejandra formatting
    formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.alejandra);
    # The extra packages and replacements that make this configuration tick
    overlays = import ./overlays {inherit inputs;};
    # Flake Templates Easing the  Development Process and Taking Advantage of Nix in It
    templates = import ./templates;
    # Packages themselves
    packages = forAllSystems (
      system: let
        pkgs = nixpkgs.legacyPackages.${system};
      in
        import ./pkgs {inherit pkgs;}
    );

    # Development Environment for This Project, Most Useful During Fresh Installs
    devShells = forAllSystems (
      system: let
        pkgs = nixpkgs.legacyPackages.${system};
      in
        import ./shell.nix {inherit pkgs;}
    );

    checks = forAllSystems (system: let
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    in {
      alejandra =
        pkgs.runCommand "check-formatting" {
          buildInputs = [pkgs.alejandra];
        } ''
          cd ${self}
          # Only check files we own; external/ is a submodule with its own repo.
          find . -name '*.nix' -not -path './external/*' -print0 \
            | xargs -0 alejandra --check >&2 \
            || (echo "Formatting check failed. Run: alejandra ." >&2; exit 1)
          touch $out
        '';
      # Evaluation gate: forces each host's toplevel derivation path to be
      # resolved at check time. If any host has an evaluation error the
      # check fails. This does NOT build the hosts — .drvPath is a string.
      eval-all-hosts = let
        hostDrvPaths = nixpkgs.lib.concatStringsSep "\n" (
          map
          (host: "${host}: ${self.nixosConfigurations.${host}.config.system.build.toplevel.drvPath}")
          (builtins.attrNames self.nixosConfigurations)
        );
      in
        pkgs.runCommand "eval-all-hosts" {} ''
          cat <<'MANIFEST'
          ${hostDrvPaths}
          MANIFEST
          touch $out
        '';
      # Assert every host sets stateVersion and it has not drifted from the
      # original install value. Add new hosts here as they are provisioned.
      stateVersion-assertions = let
        expected = {
          bagalamukhi = "24.11";
          kamala = "24.11";
          matangi = "24.11";
          bhairavi = "24.11";
          dhumavati = "24.11";
          chhinamasta = "24.11";
        };
        checks = nixpkgs.lib.concatStringsSep "\n" (
          nixpkgs.lib.mapAttrsToList (host: ver: let
            actual = self.nixosConfigurations.${host}.config.system.stateVersion;
          in ''
            if [ "${actual}" != "${ver}" ]; then
              echo "FAIL: ${host} stateVersion is ${actual}, expected ${ver}" >&2
              exit 1
            fi
          '')
          expected
        );
      in
        pkgs.runCommand "stateVersion-assertions" {} ''
          ${checks}
          echo "All stateVersions match." >&2
          touch $out
        '';
    });

    nixosConfigurations = {
      # ┣━━━━━━━━━━━━━━━━━━━━━━┫ My Lenovo Legion 5 Pro ┣━━━━━━━━━━━━━━━━━━━━━━┫

      bagalamukhi = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs;};
        modules = [
          inputs.sops-nix.nixosModules.sops
          inputs.stylix.nixosModules.stylix
          releaseCheckOverrides
          inputs.nur.modules.nixos.default
          inputs.nixos-hardware.nixosModules.lenovo-legion-16irx9h
          inputs.nix-index-database.nixosModules.nix-index
          inputs.home-manager.nixosModules.home-manager
          inputs.om.nixosModules.om
          ./modules/nixos
          {
            home-manager = {
              useUserPackages = true;
              backupFileExtension = "bak";
              overwriteBackup = true;
              extraSpecialArgs = {inherit inputs outputs;};
              sharedModules = [
                hmReleaseOverride
                ./modules/home-manager
              ];
              users = {
                tlh = {imports = [./modules/home-manager/users/tlh/default.nix];};
              };
            };
          }
          ./hosts/bagalamukhi
        ];
      };
      # ┣━━━━━━━━━━━━━━━━━━┫ AMD Desktop — Kamala ┣━━━━━━━━━━━━━━━━━━━┫
      # Ryzen 9 3000-series desktop, ASUS Pro WS AM4 board, single NVIDIA
      # GTX 1080 (Pascal). Wired as closely to bagalamukhi as the hardware
      # allows: same modules, kernel, theming and security, minus the
      # laptop-only (Lenovo/Intel) hardware modules and PRIME.
      kamala = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs;};
        modules = [
          inputs.sops-nix.nixosModules.sops
          inputs.stylix.nixosModules.stylix
          releaseCheckOverrides
          inputs.nur.modules.nixos.default
          inputs.disko.nixosModules.disko
          inputs.nixos-hardware.nixosModules.asus-pro-ws-x570-ace
          inputs.nix-index-database.nixosModules.nix-index
          inputs.home-manager.nixosModules.home-manager
          inputs.om.nixosModules.om
          ./modules/nixos
          {
            home-manager = {
              useUserPackages = true;
              backupFileExtension = "bak";
              overwriteBackup = true;
              extraSpecialArgs = {inherit inputs outputs;};
              sharedModules = [
                hmReleaseOverride
                ./modules/home-manager
              ];
              users = {
                tlh = {imports = [./modules/home-manager/users/tlh/default.nix];};
              };
            };
          }
          ./hosts/kamala
        ];
      };
      # ┣━━━━━━━━━━━━━━━━━━┫ Sara's Lenovo Legion Pro ┣━━━━━━━━━━━━━━━━━━┫
      matangi = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs;};
        modules = [
          inputs.sops-nix.nixosModules.sops
          inputs.stylix.nixosModules.stylix
          releaseCheckOverrides
          inputs.nur.modules.nixos.default
          inputs.nixos-hardware.nixosModules.lenovo-legion-16irx9h
          inputs.home-manager.nixosModules.home-manager
          inputs.om.nixosModules.om
          ./modules/nixos
          {
            home-manager = {
              useUserPackages = true;
              backupFileExtension = "bak";
              overwriteBackup = true;
              extraSpecialArgs = {inherit inputs outputs;};
              sharedModules = [hmReleaseOverride ./modules/home-manager];
              users = {
                smg = {imports = [./modules/home-manager/users/smg/default.nix];};
              };
            };
          }
          ./hosts/matangi
        ];
      };

      bhairavi = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs;};
        modules = [
          inputs.sops-nix.nixosModules.sops
          inputs.stylix.nixosModules.stylix
          releaseCheckOverrides
          inputs.nur.modules.nixos.default
          inputs.home-manager.nixosModules.home-manager
          inputs.nixos-generators.nixosModules.all-formats
          inputs.om.nixosModules.om
          ./modules/nixos
          {
            home-manager = {
              useUserPackages = true;
              backupFileExtension = "bak";
              overwriteBackup = true;
              extraSpecialArgs = {inherit inputs outputs;};
              sharedModules = [hmReleaseOverride ./modules/home-manager];
              users = {
                tlh = {imports = [./modules/home-manager/users/tlh/default.nix];};
              };
            };
          }
          ./hosts/bhairavi
        ];
      };

      # ┣━━━━━━━━━━━━━━━━━┫ Dhumavati — Headless DNS Adblocker ┣━━━━━━━━━━━━━━━━━┫
      # Raspberry Pi 3 Model B (BCM2837, AArch64), 32 GB SD card. Headless
      # AdGuard Home DNS adblocker for the LAN.
      dhumavati = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        specialArgs = {
          inherit inputs outputs;
          format = "sdImage";
        };
        modules = [
          # The SD image module belongs to this configuration rather than to a
          # second, inline system. It is what defines fileSystems."/" in terms of
          # sdImage.rootVolumeLabel and installs the firmware + extlinux layout,
          # so every bootable generation has to be evaluated with it present —
          # otherwise the labels it writes and the labels the host config looks up
          # are free to drift, and the card boots into emergency mode.
          "${nixpkgs}/nixos/modules/installer/sd-card/sd-image-aarch64.nix"
          inputs.sops-nix.nixosModules.sops
          inputs.nur.modules.nixos.default
          inputs.nixos-hardware.nixosModules.raspberry-pi-3
          inputs.stylix.nixosModules.stylix
          releaseCheckOverrides
          inputs.home-manager.nixosModules.home-manager
          inputs.om.nixosModules.om
          ./modules/nixos
          {
            home-manager = {
              useUserPackages = true;
              backupFileExtension = "bak";
              overwriteBackup = true;
              extraSpecialArgs = {inherit inputs outputs;};
              sharedModules = [
                hmReleaseOverride
                ./modules/home-manager/desktop
                ./modules/home-manager/environment
                ./modules/home-manager/packages
                ./modules/home-manager/programs
                ./modules/home-manager/services
                ./modules/home-manager/shell
                # stylix excluded — headless Pi has no use for GTK/Qt theming
              ];
              users = {
                tlh = {imports = [./modules/home-manager/users/tlh-dhumavati/default.nix];};
              };
            };
          }
          # The Pi 3 firmware installer copies the whole vendor overlay set, so
          # the FAT partition needs more room than the 30 MiB default. USB and
          # Ethernet wiring lives in the host config so the activation-time
          # config.txt rewrite keeps it.
          ({...}: {
            sdImage.firmwareSize = 64;
          })
          ./hosts/dhumavati
        ];
      };

      # ┣━━━━━━━━━━━━━━━━━━┫ NixOS Live USB ┣━━━━━━━━━━━━━━━━━━━━━┫
      chhinamasta = nixpkgs.lib.nixosSystem {
        specialArgs = {
          inherit inputs outputs self;
          format = "isoImage";
        };
        modules = [
          inputs.sops-nix.nixosModules.sops
          inputs.stylix.nixosModules.stylix
          releaseCheckOverrides
          inputs.nur.modules.nixos.default
          inputs.home-manager.nixosModules.home-manager
          inputs.om.nixosModules.om
          ./modules/nixos
          {
            home-manager = {
              useUserPackages = true;
              backupFileExtension = "bak";
              overwriteBackup = true;
              extraSpecialArgs = {inherit inputs outputs;};
              sharedModules = [
                hmReleaseOverride
                ./modules/home-manager
              ];
              users.user = {imports = [./modules/home-manager/users/user/default.nix];};
            };
          }
          ./hosts/chhinamasta
        ];
      };
    };
    # ┣━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┫

    # Raspberry Pi 3 SD card image for Dhumavati. The image is built by
    # nixosConfigurations.dhumavati itself (aarch64-linux, with the SD-image
    # module in its own module list); this alias only preserves the old attribute
    # name. Build either way:
    #   nix build --impure .#nixosConfigurations.dhumavati.config.system.build.sdImage
    #   nix build --impure --system aarch64-linux .#dhumavatiSdImage
    dhumavatiSdImage = self.nixosConfigurations.dhumavati.config.system.build.sdImage;
  };
}
