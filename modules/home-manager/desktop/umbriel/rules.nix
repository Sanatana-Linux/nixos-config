{
  config,
  lib,
  ...
}:
with lib; let
  cfg = config.modules.desktop.umbriel;
in {
  config = mkIf cfg.enable {
    programs.umbriel.settings.window_rule =
      # kitty spawned with --class umbriel-dropdown lands in the implicit
      # default scratchpad, hidden until Mod+Return (see general.nix autostart).
      (lib.optional cfg.dropdownTerminal.enable {
        match.app_id = "^umbriel-dropdown$";
        default_scratchpad = "default";
        default_floating_size = {
          width = 0.75;
          height = 0.75;
        };
      })
      # Dialogs and network/audio/bluetooth managers float, as awesome did
      # for these app classes.
      ++ [
        {
          match.app_id = "^(pavucontrol|pwvucontrol|nm-connection-editor|blueman-manager)$";
          default_floating = true;
        }
      ];
  };
}
