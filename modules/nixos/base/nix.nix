{
  config,
  lib,
  pkgs,
  inputs,
  outputs,
  ...
}:
with lib; let
  cfg = config.modules.base.nix;
in {
  options.modules.base.nix = {
    enable = mkEnableOption "Enhanced Nix configuration with optimizations and binary caches";

    maxJobs = mkOption {
      type = types.int;
      default = 4;
      description = ''
        Maximum number of build jobs to run simultaneously. Kept well below
        the core count because C++/CUDA derivations hold 2-4 GiB each; 32
        parallel jobs on a 31 GiB machine exhausts RAM, the kernel OOM killer
        then reaps whichever process scores highest (the desktop session).
      '';
    };

    garbageCollection = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Enable automatic garbage collection";
      };

      frequency = mkOption {
        type = types.str;
        default = "weekly";
        description = "Frequency of garbage collection";
      };

      deleteOlderThan = mkOption {
        type = types.str;
        default = "7d";
        description = "Delete generations older than this period";
      };
    };

    documentation = mkOption {
      type = types.bool;
      default = false;
      description = "Enable system documentation generation";
    };

    extraCaches = mkOption {
      type = types.listOf types.str;
      default = [];
      description = "Additional binary cache substituters";
    };

    extraTrustedKeys = mkOption {
      type = types.listOf types.str;
      default = [];
      description = "Additional trusted public keys for binary caches";
    };
  };

  config = mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      alejandra
      any-nix-shell
      cached-nix-shell
      cachix
      deadnix
      manix
      nix-bash-completions
      nix-binary-cache
      nix-bundle
      nix-direnv
      nix-doc
      nix-health
      nix-index
      nix-janitor
      nix-zsh-completions
      nixd
      nixel
      nixos-generators
      nixpacks
      nixt
      # node2nix # Removed - no longer maintained in nixpkgs
      nox
      nurl
      nvd
      statix
    ];

    # Documentation settings
    documentation = mkIf (!cfg.documentation) {
      enable = false;
      man.enable = false;
      dev.enable = false;
      doc.enable = false;
    };

    # Nix configuration
    nix = {
      settings = {
        # User permissions
        allowed-users = ["@wheel" "root"];
        trusted-users = ["root" "@wheel"];

        # Store optimization
        auto-optimise-store = true;
        min-free = "${toString (5 * 1024 * 1024 * 1024)}"; # 5GB
        max-free = "${toString (10 * 1024 * 1024 * 1024)}"; # 10GB

        # System features and experimental features
        system-features = mkForce ["kvm" "recursive-nix" "big-parallel"];
        experimental-features = mkForce ["recursive-nix" "cgroups" "nix-command" "flakes"];
        flake-registry = "/etc/nix/registry.json";
        use-cgroups = true;

        # Build settings
        sandbox = "relaxed"; # Allow network access for fixed-output derivations
        extra-sandbox-paths = ["/etc/resolv.conf"];
        log-lines = 50;
        builders-use-substitutes = true;
        always-allow-substitutes = true;
        keep-going = false;
        keep-derivations = true;
        keep-outputs = true;
        max-jobs = cfg.maxJobs;
        # Cap per-derivation parallelism too. Rust/C++ builders derive their
        # own -j from NIX_BUILD_CORES, so a single cargo derivation would
        # otherwise spawn one rustc per core and exhaust RAM on its own.
        cores = 6;
        warn-dirty = false;
        use-xdg-base-directories = true;
        accept-flake-config = true;

        # Binary caches
        substituters =
          [
            "https://cache.nixos.org?priority=10"
            "https://nix-community.cachix.org"
            # nix-cachyos-kernel's cache. The flake declares it in its own
            # nixConfig, but Nix only honours the top-level flake's nixConfig,
            # so without this line every kernelPackages switch is a local LTO
            # compile instead of a download.
            "https://cache.lantian.pub/lantian"
            "https://nixpkgs-unfree.cachix.org"
            "https://pre-commit-hooks.cachix.org"
            # CUDA binary cache. The legacy cuda-maintainers.cachix.org cache was
            # retired in Nov 2025 and now returns 401; the official cache moved to
            # cache.nixos-cuda.org. Only the current host is listed.
            "https://cache.nixos-cuda.org"
            "https://ai.cachix.org"
            "https://nix-gaming.cachix.org"
            "https://comfyui.cachix.org"
            "https://cache.numtide.com"
            # Pyrefox (Sanatana-Linux's Firefox fork) CI cache. Same reason as
            # the kernel cache above: the fork declares the cache in its own
            # flake's nixConfig, which a non-top-level flake cannot apply, so
            # without this line every switch recompiles Gecko locally.
            "https://sanatana.cachix.org"
          ]
          ++ cfg.extraCaches;

        # Trusted public keys
        trusted-public-keys =
          [
            "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
            "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
            "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
            "nixpkgs-unfree.cachix.org-1:hqvoInulhbV4nJ9yJOEr+4wxhDV4xq2d1DK7S6Nj6rs="
            "pre-commit-hooks.cachix.org-1:Pkk3Panw5AW24TOv6kz3PvLhlH8puAsJTBbOPmBo7Rc="
            "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
            "ai.cachix.org-1:N9dzRK+alWwoKXQlnn0H6aUx0lU/mspIoz8hMvGvbbc="
            "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4="
            "comfyui.cachix.org-1:33mf9VzoIjzVbp0zwj+fT51HG0y31ZTK3nzYZAX0rec="
            "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
            "sanatana.cachix.org-1:YXb0Q235dWcb97bUPozBPu6fsDR7by+mOJI0OmKvj3Y="
          ]
          ++ cfg.extraTrustedKeys;
      };

      # Package version
      package = pkgs.nixVersions.latest;

      # Garbage collection
      gc = mkIf cfg.garbageCollection.enable {
        automatic = true;
        dates = cfg.garbageCollection.frequency;
        options = "--delete-older-than ${cfg.garbageCollection.deleteOlderThan}";
      };

      # Registry and nixPath
      registry = mapAttrs (_: value: {flake = value;}) inputs;
      nixPath = mapAttrsToList (key: value: "${key}=${value.to.path}") config.nix.registry;
    };

    # Performance tuning
    #
    # `max-jobs` and `cores` bound how much a build *asks* for, but they do not
    # stop a granted job from monopolising the CPU: four gcc/rustc jobs on 32
    # threads still push load past 70 and make the desktop unusable. cgroup v2
    # CPU weight throttles the daemon's whole build subtree against the user
    # session instead, proportionally — builds keep making progress while the
    # interactive slice always wins the CPU it needs. IO weight does the same
    # for the compiler's disk traffic, whose page-cache churn also evicts the
    # desktop's working set.
    systemd.services.nix-daemon.serviceConfig = {
      CPUWeight = 15;
      IOWeight = 40;
    };
    nix.daemonIOSchedPriority = 4;

    # CPUWeight only divides CPU under contention. SCHED_IDLE goes further:
    # build threads yield to *any* normal-priority task immediately, so the
    # desktop never waits behind a compiler and builds soak up only genuinely
    # idle cores. This is the "use spare compute" half of the trade — builds
    # finish later when you are working, at full speed when you are not.
    # "batch" is the softer middle ground if builds stall too much under load.
    nix.daemonCPUSchedPolicy = "idle";
    nix.daemonIOSchedClass = "idle";

    # Use tmpfs for /tmp to reduce NVMe writes and heat
    boot.tmp.useTmpfs = true;
  };
}
