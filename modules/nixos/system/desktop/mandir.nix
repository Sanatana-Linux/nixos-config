{
  config,
  lib,
  inputs,
  ...
}:
with lib; let
  cfg = config.modules.system.desktop.mandir;
in {
  imports = [inputs.mandir.nixosModules.default];

  options.modules.system.desktop.mandir = {
    enable = mkEnableOption "mandir as a selectable Wayland session (compositor + mshell desktop shell)";
    greeter.enable = mkEnableOption "mlogind as the display manager (replaces regreet/greetd) — see programs.mandir.greeter";
    autologinUser = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "User mlogind logs in automatically once per boot (see programs.mandir.greeter.autologinUser).";
    };
  };

  config = mkIf cfg.enable {
    # The mandir flake's NixOS module registers the UWSM session
    # (services.displayManager.sessionPackages), starts mshell/mpower
    # with the session, wires the mandir portal, and declares the mlock
    # PAM service the lock screen authenticates through.
    programs.mandir = {
      enable = true;
      greeter = {
        enable = cfg.greeter.enable;
        autologinUser = cfg.autologinUser;
      };
    };

    # mandir is the default session when this module is on. mkForce beats
    # the awesomewm module's plain assignment (and the host's), while the
    # awesome session itself stays selectable in the greeter.
    services.displayManager.defaultSession = mkForce "mandir-uwsm";

    # programs.mandir turns programs.uwsm on (mkDefault), and uwsm needs
    # its D-Bus broker implementation; the base module's plain "dbus"
    # definition would otherwise conflict with uwsm's. Broker is the
    # uwsm/upstream default on NixOS, so it wins here.
    services.dbus.implementation = mkForce "broker";

    # mlogind is the only greeter when it is on. The xserver module turns
    # LightDM on by default whenever X is enabled (awesome needs X), and the
    # lightdm/xfce modules enable it too, so force every path to it off.
    modules.system.desktop.lightdm.enable = mkIf cfg.greeter.enable (mkForce false);
    services.xserver.displayManager.lightdm.enable = mkIf cfg.greeter.enable (mkForce false);
  };
}
