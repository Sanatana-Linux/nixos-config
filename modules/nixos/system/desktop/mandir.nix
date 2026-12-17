{
  config,
  lib,
  pkgs,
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

    # Declaring systemd.services.mlogind (in the mandir module / below)
    # makes NixOS emit an overrides.conf pinning PATH to coreutils/systemd.
    # mlogind resolves `mandir`/`mgreet`/`mctl` via PATH and silently falls
    # back to the TTY greeter when they vanish. Keep the mandir package (and
    # the system profile for the optional cage/foot fallback) on its PATH.
    # The graphical greeter opens its own logind session so mandir gets DRM
    # and XDG_RUNTIME_DIR. The upstream package installs a raw PAM file with
    # bare module names (`pam_systemd.so`); NixOS PAM has no default module
    # directory, so the optional line silently fails to load and mandir aborts
    # with "XDG_RUNTIME_DIR is not set". Generate the same stack with absolute
    # module paths.
    environment.etc."pam.d/mlogind-greeter".source = lib.mkForce (pkgs.writeText "mlogind-greeter.pam" ''
      #%PAM-1.0
      auth        required    ${config.security.pam.package}/lib/security/pam_env.so
      auth        required    ${config.security.pam.package}/lib/security/pam_permit.so
      account     required    ${config.security.pam.package}/lib/security/pam_permit.so
      password    required    ${config.security.pam.package}/lib/security/pam_deny.so
      session     optional    ${config.security.pam.package}/lib/security/pam_keyinit.so force revoke
      session     required    ${config.security.pam.package}/lib/security/pam_limits.so
      session     required    ${config.security.pam.package}/lib/security/pam_loginuid.so
      -session    optional    ${config.systemd.package}/lib/security/pam_systemd.so
    '');

    systemd.services.mlogind.path = [
      config.programs.mandir.package
      config.system.path
    ];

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
