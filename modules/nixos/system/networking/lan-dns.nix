{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.modules.system.networking.lanDns;

  # Connection IDs are case patterns, so "*dreadnet*" also matches the
  # auto-created profile NetworkManager names after the SSID. Wired links are
  # always included: the point of the option is "when this machine is on the
  # LAN that dhumavati serves", and every wired link here is that LAN.
  matchCase = concatStringsSep "|" cfg.match;

  dispatcher = pkgs.writeShellScript "lan-dns-dispatcher" ''
    set -u

    case "$2" in
      up | dhcp4-change | dhcp6-change) ;;
      *) exit 0 ;;
    esac

    apply=0
    ${optionalString (cfg.match == []) "apply=1"}

    if [ "$CONNECTION_TYPE" = "802-3-ethernet" ]; then
      apply=1
    fi

    ${optionalString (cfg.match != []) ''
      case "$CONNECTION_ID" in
        ${matchCase}) apply=1 ;;
      esac
    ''}

    [ "$apply" = 1 ] || exit 0

    # Ignore what DHCP offers and ask the LAN resolver directly. Both families
    # are pinned: an IPv6 resolver handed out by the router would otherwise
    # bypass the filter whenever a query goes out over IPv6.
    ${pkgs.networkmanager}/bin/nmcli connection modify "$CONNECTION_UUID" \
      ipv4.ignore-auto-dns yes \
      ipv6.ignore-auto-dns yes \
      ipv4.dns "${concatStringsSep "," cfg.servers}" \
      >/dev/null 2>&1 || exit 0

    ${pkgs.networkmanager}/bin/nmcli device reapply "$1" >/dev/null 2>&1 || true
  '';
in {
  options.modules.system.networking.lanDns = {
    enable = mkEnableOption "pin the LAN resolver (dhumavati/Blocky) instead of DHCP-supplied DNS";

    servers = mkOption {
      type = types.listOf types.str;
      default = ["192.168.1.230"];
      description = ''
        Resolvers written onto matching NetworkManager connections. Defaults to
        dhumavati, the LAN's Blocky resolver. No public fallback is added on
        purpose: a fallback is a bypass.
      '';
    };

    match = mkOption {
      type = types.listOf types.str;
      default = [];
      description = ''
        Connection IDs that get the pinned resolver, as shell case patterns
        ("*dreadnet*" matches an auto-created Wi-Fi profile named after the
        SSID). Empty means every connection. Wired connections are always
        included regardless of this list.
      '';
      example = ["*dreadnet*"];
    };
  };

  config = mkIf cfg.enable {
    # Covers the non-NetworkManager paths (initrd, manual interfaces) and gives
    # the same answer before the dispatcher has run once.
    networking.nameservers = cfg.servers;

    networking.networkmanager.dispatcherScripts = [
      {
        type = "basic";
        source = dispatcher;
      }
    ];
  };
}
