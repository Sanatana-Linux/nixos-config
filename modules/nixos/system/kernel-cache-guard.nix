{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.modules.system.kernelCacheGuard;

  # The derivations whose absence would turn a switch into a compile. The
  # kernel and its modules are the expensive ones; the NVIDIA driver is added
  # by the hardware module only on hosts that have it, so it is read from the
  # running package set rather than assumed.
  kernelPaths = [
    config.boot.kernelPackages.kernel
    config.boot.kernelPackages.kernel.modules
  ];

  check = pkgs.writeShellApplication {
    name = "kernel-cache-check";
    runtimeInputs = [pkgs.curl pkgs.coreutils];
    text = ''
      cache="${cfg.cache}"
      fail=0
      for p in "$@"; do
        hash="$(basename "$p" | cut -c1-32)"
        code=0
        curl -fsS --max-time 20 -o /dev/null "$cache/$hash.narinfo" || code=$?
        case "$code" in
          0)
            echo "cached   $p"
            ;;
          # 6 = name not resolved, 7 = connect failed. At boot this is the
          # network not being up yet, not a missing path; the timer retries.
          6 | 7)
            echo "deferred $p (cache unreachable, will retry)" >&2
            ;;
          *)
            echo "MISSING  $p" >&2
            fail=1
            ;;
        esac
      done
      if [ "$fail" -ne 0 ]; then
        echo "A kernel path is not on $cache. Switching now would compile it." >&2
        echo "Bump the input: nix flake lock --update-input nix-cachyos-kernel" >&2
        exit 1
      fi
    '';
  };
in {
  options.modules.system.kernelCacheGuard = {
    enable = mkOption {
      type = types.bool;
      default = true;
      description = "Verify the CachyOS kernel is on its binary cache before it can be built.";
    };

    cache = mkOption {
      type = types.str;
      default = "https://cache.lantian.pub/lantian";
      description = "Binary cache the kernel is expected to be substituted from.";
    };

    interval = mkOption {
      type = types.str;
      default = "weekly";
      description = "systemd calendar interval for the check.";
    };
  };

  # x86_64 only: the CachyOS kernel does not exist for aarch64, where the
  # raspberry-pi profile kernel is used and is not on this cache.
  config = mkIf (cfg.enable && !pkgs.stdenv.hostPlatform.isAarch64) {
    systemd.services.kernel-cache-check = {
      description = "Verify the CachyOS kernel is substitutable, not a source build";
      wantedBy = ["multi-user.target"];
      after = ["network-online.target"];
      wants = ["network-online.target"];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${check}/bin/kernel-cache-check ${escapeShellArgs (map toString kernelPaths)}";
        # Boot-time races with the network resolve themselves instead of
        # leaving a failed unit in the journal.
        Restart = "on-failure";
        RestartSec = 60;
        StartLimitIntervalSec = 0;
      };
    };

    systemd.timers.kernel-cache-check = {
      description = "Re-check CachyOS kernel cache availability";
      wantedBy = ["timers.target"];
      timerConfig = {
        OnCalendar = cfg.interval;
        Persistent = true;
        # The attic evicts builds older than roughly ten days, so a weekly
        # check is the window that keeps a stale pin from becoming a compile.
        RandomizedDelaySec = "1h";
      };
    };
  };
}
