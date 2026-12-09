{
  config,
  lib,
  ...
}:
with lib; let
  cfg = config.modules.desktop.umbriel;
in {
  config = mkIf cfg.enable {
    programs.umbriel.settings.layout = {
      # AwesomeWM tags defaulted to the first layout in the rotation, mstab
      # (master + tabbed stack). `master` is the closest Umbriel equivalent.
      mode = "master";
      # AwesomeWM useless_gap = dpi(5).
      gap = 5;
      extent_presets = [0.333 0.5 0.667];

      # New columns and master areas start as tab groups: the stack side of
      # the master layout shows one window at a time with a tab bar, like
      # AwesomeWM's mstab slave area. `hide_when_single` (see general.nix)
      # keeps single-window master slots bar-free.
      tabs = {
        default_display = "tabbed";
      };

      master = {
        position = "left";
        # AwesomeWM master_width_factor default is 0.55.
        default_width_fraction = 0.55;
        new_on_top = true;
        new_becomes_master = false;
      };

      # Kept at the packaged default so switching `layout.mode` to scrolling
      # (Mod+Space) lands on the same half-width columns the example config
      # ships.
      scrolling.default_extent_fraction = 0.5;
    };
  };
}
