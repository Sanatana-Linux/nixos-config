{
  config,
  lib,
  pkgs,
  ...
}:
with lib; {
  options.modules.services.picom = {
    enable = mkEnableOption "Picom compositor";
    backend = mkOption {
      type = types.enum ["glx" "egl" "xrender"];
      default = "glx";
      description = "Picom rendering backend";
    };
  };

  config = mkIf (config.modules.services.picom.enable && config.modules.desktop.awesome.enable) {
    services.picom = {
      enable = true;
      package = pkgs.picom-pijulius;

      settings = {
        animations = false;

        # ---- Backend: GLX for NVIDIA dGPU-only ----
        # GLX is NVIDIA's mature X11 rendering path with proper GPU power
        # state management — allows the dGPU to reach P8 at idle. EGL on
        # NVIDIA pins clocks at P0 (~30W) even at idle desktop.
        # xrender does NOT support dual_kawase blur — use GLX or EGL for blur.
        backend = "glx";

        # ---- Performance-critical: enable damage tracking ----
        # use-damage = false forces picom to redraw the entire screen every frame.
        # Setting it to true (which is now the default in picom-pijulius) means only
        # changed regions get repainted, dramatically reducing CPU/GPU load.
        use-damage = true;

        # ---- VSync — on for tear-free output in dGPU-only mode ----
        # The firmware mux routes the panel directly to the dGPU (no PRIME
        # sync in the display path), so there is no hardware-level tear-free
        # guarantee. Picom's own vsync is now the only mechanism preventing
        # tearing. The NVIDIA vblank duplicate bug from PRIME sync mode
        # does not apply here.
        vsync = true;

        # ---- Unredirect fullscreen windows ----
        # When a window goes fullscreen (e.g. games, video players), picom can skip
        # compositing it entirely, reducing overhead significantly.
        unredirect-fullscreen = true;

        # ---- Corner radius — awesome handles this natively ----
        # Picom corner-radius is redundant on awesomewm and adds per-frame
        # GPU compositing work. Disabled to reduce dGPU idle draw.

        # ---- Shadows  ----
        shadow = true;
        shadow-radius = 8;
        shadow-opacity = 0.5;
        shadow-offset-x = 8;
        shadow-offset-y = 8;

        # ---- Opacity ----
        fading = true;
        # Opacity change between steps while fading in. (0.01 - 1.0, defaults to 0.028)
        fade-in-step = 0.075;

        # Opacity change between steps while fading out. (0.01 - 1.0, defaults to 0.03)
        fade-out-step = 0.035;

        inactive-opacity = 0.90;
        frame-opacity = 0.9;
        inactive-opacity-override = false;
        active-opacity = 1.0;
        focus-exclude = [];

        opacity-rule = [
          "100:class_g = 'i3lock'"
          "100:class_g = 'firefox'"
          "100:class_g = 'firefox-nightly'"
          "100:class_g = 'pyrefox'"
          "60:class_g = 'Dunst'"
          "85:class_g = 'kitty' && focused"
          "80:class_g = 'kitty' && !focused"
          "95:class_g = 'awesome'"
        ];

        # ---- Blur (keep functionality, reduce overhead) ----
        blur = {
          method = "dual_kawase";
          strength = 8;
        };

        mark-wmwin-focused = true;
        mark-ovredir-focused = true;
        detect-client-opacity = true;
        detect-transient = true;
        detect-client-leader = true;
        detect-rounded-corners = true;
        xrender-sync-fence = true;
        glx-no-rebind-stencil = true;

        shadow-exclude = [
          "class_g = 'firefox'"
          "class_g = 'firefox-nightly'"
          "class_g = 'pyrefox'"
          "class_g = 'Dunst'"
          "class_g = 'awesome'"
        ];

        blur-background-exclude = [
          "class_g = 'Dunst'"
          "class_g = 'slop'"
          "window_type = 'desktop'"
          "class_g = 'Cairo-clock'"
          "class_g = 'pop_report'"
          "class_g = 'Gnome-screenshot'"
          "class_g = 'peek'"
          "_GTK_FRAME_EXTENTS@"
        ];

        # Window rules for blur
        blur-background-rule = [
          "name = 'awesome-backdrop'"
        ];

        log-level = "warn";

        wintypes = {
          normal = {
            fade = true;
            shadow = true;
            blur = true;
          };
          tooltip = {
            fade = true;
            shadow = true;
            opacity = 0.8;
            focus = true;
            full-shadow = true;
          };
          dock = {
            shadow = true;
            rounded-corners = false;
            clip-shadow-above = true;
            opacity = 1;
          };
          utility = {
            shadow = false;
            blur = true;
          };
          dnd = {shadow = false;};
          popup_menu = {opacity = 0.9;};
          dropdown_menu = {opacity = 0.9;};
        };
      };
    };

    # Picom is an X11 compositor. In a Wayland session it cannot acquire
    # compositing ownership, and Restart=always would spin forever while
    # Mandir is already compositing the XWayland display.
    systemd.user.services.picom.Unit.ConditionEnvironment = "!WAYLAND_DISPLAY";
  };
}
