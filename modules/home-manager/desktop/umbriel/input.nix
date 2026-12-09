{
  config,
  lib,
  ...
}:
with lib; let
  cfg = config.modules.desktop.umbriel;
in {
  config = mkIf cfg.enable {
    programs.umbriel.settings.input = {
      keyboard.numlock_toggle = true;

      focus = {
        # AwesomeWM focus follows the pointer (core/client/focus.lua).
        follows_mouse = "sloppy";
        hover_raises = true;
        refocus_raises = true;
      };
    };
  };
}
