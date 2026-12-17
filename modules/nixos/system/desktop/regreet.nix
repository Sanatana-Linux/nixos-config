{
  config,
  lib,
  ...
}:
with lib; let
  cfg = config.modules.system.desktop.regreet;
in {
  options.modules.system.desktop.regreet = {
    enable = mkEnableOption "ReGreet display manager (greetd with the GTK4 ReGreet greeter)";

    autostart = mkOption {
      type = types.bool;
      default = true;
      description = ''
        Whether greetd is pulled in at boot via the graphical target.
        Disable it on a host that runs headless and reaches a graphical
        session only with a display attached: greetd stays installed and
        configured, and is started from a console with
        `systemctl start display-manager`.
      '';
    };
  };

  config = mkIf cfg.enable {
    # The upstream module enables greetd, runs ReGreet under cage as the
    # greeter user, and points it at the session files NixOS assembles in
    # the desktops store path (exported through XDG_DATA_DIRS), so both
    # X11 and Wayland sessions are listed. Theming (GTK theme, fonts,
    # icons, cursor, CSS, background) comes from Stylix's regreet target.
    services.displayManager.regreet.enable = true;

    # ReGreet launches X11 sessions through `startx /usr/bin/env <cmd>`.
    # The startx pseudo-display-manager installs xinit and the system
    # xserverrc that makes that prefix work; without it, X11 entries in
    # the greeter cannot start an X server.
    services.xserver.displayManager.startx.enable = true;

    # greetd is wanted by graphical.target, so leaving multi-user.target
    # as the boot unit keeps the console in front and starts greetd only
    # when something asks for the graphical target.
    systemd.defaultUnit = mkIf (!cfg.autostart) (mkForce "multi-user.target");
  };
}
