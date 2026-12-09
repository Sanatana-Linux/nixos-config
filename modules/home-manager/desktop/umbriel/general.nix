{
  config,
  lib,
  ...
}:
with lib; let
  cfg = config.modules.desktop.umbriel;
in {
  config = mkIf cfg.enable {
    programs.umbriel.settings = {
      general = {
        # Replaces the AwesomeWM autostart list: picom is X11-only and
        # xrandr layout is X11-only, clipster becomes cliphist. The dropdown
        # kitty lands in the `terminal` scratchpad via the window rule in
        # rules.nix and starts hidden.
        autostart =
          [
            "wl-paste --type text --watch cliphist store"
          ]
          ++ lib.optional cfg.dropdownTerminal.enable "kitty --class umbriel-dropdown";
      };

      appearance = {
        # AwesomeWM used beautiful dpi(1) borders.
        border_width = 1;
        tab_bar = {
          # No tab bar for single-window groups (i.e. the master area with
          # one master); stacks with 2+ windows keep their bar. Pairs with
          # layout.tabs.default_display = "tabbed".
          hide_when_single = true;
        };
      };

      colors.border = {
        focused = "#55555555"; # AwesomeWM border_color_active
        unfocused = "#00000000"; # AwesomeWM border_color_normal (invisible)
      };
    };
  };
}
