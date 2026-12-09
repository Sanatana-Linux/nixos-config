{
  config,
  lib,
  ...
}:
with lib; let
  cfg = config.modules.desktop.umbriel;
in {
  # Ported from external/awesome (bindings/*.lua). Umbriel's `Mod` is Super,
  # matching awesome's Mod4. Divergences from awesome are commented inline;
  # where awesome had no equivalent, the binding follows Umbriel's defaults.
  config = mkIf cfg.enable {
    programs.umbriel.settings.keybinds = {
      # ── Applications and session (awesome: bindings/launcher.lua, system.lua) ──
      # awesome Mod+Return: dropdown terminal -> toggles the default scratchpad
      # (rules.nix sends the autostarted umbriel-dropdown kitty into it)
      "Mod+Return" = { action = "scratchpad-toggle"; repeat = false; };
      # awesome Mod+Ctrl+Return was bound to a standalone terminal in the
      # launcher module but to "set client as master" in the layout module,
      # which loaded later and won; kept as master below.
      # awesome Mod+Shift+Return: application launcher (was awesome menu) -> fuzzel
      "Mod+Shift+Return" = { action = "spawn fuzzel"; repeat = false; };
      # awesome Mod+p: control panel / Mod+Shift+p: menubar -> launcher both ways
      "Mod+p" = { action = "spawn fuzzel"; repeat = false; };
      "Mod+Shift+p" = { action = "spawn fuzzel"; repeat = false; };
      # awesome Mod+x: power menu -> wlogout (installed via desktop packages)
      "Mod+x" = { action = "spawn wlogout"; repeat = false; };
      # awesome Mod+Shift+q: quit awesome
      "Mod+Shift+q" = { action = "session-quit"; repeat = false; };
      # awesome Mod+r: reload config
      "Mod+r" = { action = "config-reload"; repeat = false; };
      # awesome Mod+F1: hotkeys help -> built-in cheatsheet
      "Mod+F1" = { action = "cheatsheet-toggle"; repeat = false; };

      # ── Scratchpad (awesome: bindings/scratchpad.lua) ──
      # awesome Mod+Alt+Return: toggle scratchpad
      "Mod+Alt+Return" = { action = "scratchpad-toggle"; repeat = false; };
      # awesome Mod+Shift+Alt+Return: park focused window in scratchpad
      "Mod+Shift+Alt+Return" = { action = "window-move-to-scratchpad"; repeat = false; };

      # ── Focus (awesome: bindings/focus.lua) ──
      # awesome Mod+j/k: focus next/previous by index
      "Mod+j" = "window-focus-next";
      "Mod+k" = "window-focus-previous";
      # awesome arrows were swap-by-direction; Umbriel binds focus to arrows
      # and movement to Mod+Ctrl+Shift+arrows (see below).
      "Mod+Left" = "window-focus-left";
      "Mod+Down" = "window-focus-down";
      "Mod+Up" = "window-focus-up";
      "Mod+Right" = "window-focus-right";
      # Mod+h / Mod+l resize the master area, as in awesome (see master area below)
      # awesome Mod+Tab / Alt+Tab: previously focused client
      "Mod+Tab" = "window-focus-last";
      "Alt+Tab" = "window-focus-last";
      # awesome Mod+Ctrl+j/k: focus next/previous screen
      "Mod+Ctrl+j" = "output-focus-next";
      "Mod+Ctrl+k" = "output-focus-previous";
      # awesome Mod+Ctrl+n: restore most recently minimized client
      "Mod+Ctrl+n" = { action = "window-restore-minimized"; repeat = false; };

      # ── Window management (awesome: bindings/window.lua) ──
      # awesome Mod+w: close focused client
      "Mod+w" = { action = "window-close"; repeat = false; };
      # awesome Mod+z: toggle floating
      "Mod+z" = { action = "window-toggle-floating"; repeat = false; };
      # awesome Mod+backslash: move to master (no direct action; master area is
      # the head of the master layout, so move the column to the front)
      "Mod+backslash" = "column-move-to-first";
      # awesome Mod+t: toggle always-on-top
      "Mod+t" = { action = "window-toggle-pinned"; repeat = false; };
      # awesome Mod+n: minimize
      "Mod+n" = { action = "window-minimize"; repeat = false; };
      # awesome Mod+m: toggle maximize / Mod+Shift+m: maximize horizontally
      "Mod+m" = { action = "window-toggle-maximize"; repeat = false; };
      "Mod+Shift+m" = { action = "window-toggle-maximize-to-edges"; repeat = false; };
      # No awesome equivalent; kept from the Umbriel default set
      "Mod+f" = { action = "window-toggle-fullscreen"; repeat = false; };
      "Mod+Shift+t" = { action = "window-focus-switch-floating"; repeat = false; };
      # No awesome equivalent; toggle tabbed/stacked for the focused group
      # (the slave stack is tabbed by default, see layout.nix)
      "Mod+Alt+w" = { action = "column-toggle-tabbed"; repeat = false; };
      "Mod+Alt+Left" = "column-focus-tab-previous";
      "Mod+Alt+Right" = "column-focus-tab-next";
      # awesome Mod+Ctrl+Return: set focused client as master
      "Mod+Ctrl+Return" = "column-move-to-first";

      # ── Move windows ──
      # awesome had Mod+Arrows = swap by direction and Mod+Shift+Left/Right =
      # prev/next tag. Arrows now focus (above), so column movement lives on
      # Mod+Ctrl+Shift+Left/Right and workspace nav keeps Mod+Shift+Left/Right.
      "Mod+Ctrl+Shift+Left" = "column-move-left";
      "Mod+Ctrl+Shift+Right" = "column-move-right";
      "Mod+Shift+Up" = "window-move-up";
      "Mod+Shift+Down" = "window-move-down";
      # awesome Mod+Shift+j/k: swap with next/previous client by index
      "Mod+Shift+j" = "window-move-down";
      "Mod+Shift+k" = "window-move-up";

      # ── Master area (awesome: bindings/layout.lua) ──
      # awesome Mod+h/l: master width -/+ 5%
      "Mod+h" = "window-modify-primary-extent -0.05";
      "Mod+l" = "window-modify-primary-extent +0.05";
      # awesome Mod+Shift+h/l: master count +/-
      "Mod+Shift+h" = "layout-master-count-increase";
      "Mod+Shift+l" = "layout-master-count-decrease";
      # awesome Mod+Ctrl+h/l: non-master column count -/+ (no master-mode
      # equivalent; mapped to the secondary extent, the closest analog)
      "Mod+Ctrl+h" = "window-modify-secondary-extent -0.05";
      "Mod+Ctrl+l" = "window-modify-secondary-extent +0.05";
      # awesome Mod+Space / Mod+Shift+Space: next/previous layout.
      # Cycles through all four Umbriel layouts; there is no reverse-cycle action.
      "Mod+Space" = "workspace-set-layout toggle scrolling dwindle master stacking";
      "Mod+Shift+Space" = "workspace-set-layout toggle scrolling dwindle master stacking";

      # ── Workspaces (awesome: bindings/tags.lua) ──
      # awesome Mod+1..9: view tag; Mod+Shift+1..9: move client to tag
      "Mod+1" = "workspace-switch 1";
      "Mod+2" = "workspace-switch 2";
      "Mod+3" = "workspace-switch 3";
      "Mod+4" = "workspace-switch 4";
      "Mod+5" = "workspace-switch 5";
      "Mod+6" = "workspace-switch 6";
      "Mod+7" = "workspace-switch 7";
      "Mod+8" = "workspace-switch 8";
      "Mod+9" = "workspace-switch 9";
      "Mod+Shift+1" = "window-move-to-workspace 1";
      "Mod+Shift+2" = "window-move-to-workspace 2";
      "Mod+Shift+3" = "window-move-to-workspace 3";
      "Mod+Shift+4" = "window-move-to-workspace 4";
      "Mod+Shift+5" = "window-move-to-workspace 5";
      "Mod+Shift+6" = "window-move-to-workspace 6";
      "Mod+Shift+7" = "window-move-to-workspace 7";
      "Mod+Shift+8" = "window-move-to-workspace 8";
      "Mod+Shift+9" = "window-move-to-workspace 9";
      # awesome Mod+Shift+Left/Right: view previous/next tag
      "Mod+Shift+Left" = "workspace-previous";
      "Mod+Shift+Right" = "workspace-next";
      # awesome Mod+Escape: back to previous tag (history)
      "Mod+Escape" = "workspace-previous";

      # ── Hardware keys (awesome: bindings/hardware.lua) ──
      # awesome showed an OSD via its audio/brightness services; Umbriel has no
      # built-in OSD without Noctalia, so these drive wpctl/brightnessctl directly.
      "XF86AudioRaiseVolume" = { action = "spawn wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"; allow_when_locked = true; };
      "XF86AudioLowerVolume" = { action = "spawn wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"; allow_when_locked = true; };
      "XF86AudioMute" = { action = "spawn wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"; allow_when_locked = true; repeat = false; };
      "XF86AudioPlay" = { action = "spawn playerctl play-pause"; allow_when_locked = true; repeat = false; };
      "XF86AudioNext" = { action = "spawn playerctl next"; allow_when_locked = true; };
      "XF86AudioPrev" = { action = "spawn playerctl previous"; allow_when_locked = true; };
      "XF86MonBrightnessUp" = { action = "spawn brightnessctl set +5%"; allow_when_locked = true; };
      "XF86MonBrightnessDown" = { action = "spawn brightnessctl set 5%-"; allow_when_locked = true; };
      # awesome Mod+Print: screenshot popup -> grim+slurp region shot
      "Mod+Print" = { action = "spawn sh -c 'grim -g \"$(slurp)\" \"$HOME/Pictures/screenshot-$(date +%Y%m%d-%H%M%S).png\"'"; repeat = false; };
      "Mod+Shift+Print" = { action = "spawn sh -c 'grim \"$HOME/Pictures/screenshot-$(date +%Y%m%d-%H%M%S).png\"'"; repeat = false; };
    };
  };
}
