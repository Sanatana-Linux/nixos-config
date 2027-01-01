{
  config,
  lib,
  ...
}:
with lib;
let
  cfg = config.modules.desktop.awesome;
in {
  options.modules.desktop.awesome = {
    enable = mkEnableOption "AwesomeWM user configuration with external symlink";
  };

  config = mkIf cfg.enable {
    # Awesome's autostart starts Picom on X11; this dependency supplies its
    # package and generated config without enabling the systemd service.
    modules.services.picom.enable = true;

    home.activation.linkAwesomeConfig = lib.hm.dag.entryAfter ["writeBoundary"] ''
      if [ -L ${config.home.homeDirectory}/.config/awesome ]; then
        rm -f ${config.home.homeDirectory}/.config/awesome
      elif [ -d ${config.home.homeDirectory}/.config/awesome ]; then
        rm -rf ${config.home.homeDirectory}/.config/awesome
      fi
      mkdir -p ${config.home.homeDirectory}/.config
      $DRY_RUN_CMD ln -sfn /etc/nixos/external/awesome ${config.home.homeDirectory}/.config/awesome
    '';
  };
}
