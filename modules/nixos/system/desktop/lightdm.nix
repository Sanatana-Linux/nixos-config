{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
with lib; let
  cfg = config.modules.system.desktop.lightdm;
in {
  options.modules.system.desktop.lightdm = {
    enable = mkEnableOption "LightDM display manager";

    autoNumlock = mkOption {
      type = types.bool;
      default = false;
      description = "Enable numlock automatically";
    };

    autostart = mkOption {
      type = types.bool;
      default = true;
      description = ''
        Whether LightDM is pulled in at boot. Disable it on a host that runs
        headless and reaches a graphical session only with a display attached:
        LightDM stays installed and configured, and is started from a console
        with `systemctl start display-manager`.
      '';
    };
  };

  config = mkIf cfg.enable {
    services.xserver.displayManager.lightdm = {
      enable = true;
      background = ./assets/wallpaper.png;
    };

    # The display manager is wanted by graphical.target, so leaving
    # multi-user.target as the boot unit keeps the console in front and starts
    # LightDM only when something asks for the graphical target.
    systemd.defaultUnit = mkIf (!cfg.autostart) (mkForce "multi-user.target");

    # slick-greeter is the only greeter wired here; the gruvbox-styled
    # sharabha GTK theme and the wallpaper below are what the login screen
    # actually renders.
    services.xserver.displayManager.lightdm.greeters.slick = {
      enable = true;
      theme.name = "sharabha-gtk-theme";
    };

    # Install sharabha-gtk-theme system-wide so the greeter can find it
    environment.systemPackages = [
      inputs.sharabha-gtk.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];

    # Configure LightDM settings if numlock is enabled
    services.xserver.displayManager.lightdm.extraConfig = mkIf cfg.autoNumlock ''
      [Seat:*]
      greeter-setup-script=${pkgs.numlockx}/bin/numlockx on
    '';
  };
}
