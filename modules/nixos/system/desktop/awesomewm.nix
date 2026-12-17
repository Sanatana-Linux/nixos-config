{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
with lib; let
  cfg = config.modules.system.desktop.awesomewm;

  # LuaJIT-ABI PAM bindings, loaded as require("liblua_pam"). Awesome runs
  # LuaJIT, so the nixpkgs lua52Packages build is the wrong ABI and its
  # module name (pam.so) does not match the require in the config.
  luaPam = inputs.lua-pam.packages.${pkgs.stdenv.hostPlatform.system}.default;
in {
  options.modules.system.desktop.awesomewm = {
    enable = mkEnableOption "AwesomeWM window manager";
  };

  config = mkIf cfg.enable {
    # Pointer input is owned by the hardware input module so mouse, trackball,
    # and touchpad settings live in one place regardless of window manager
    modules.hardware.input.enable = true;

    # Common AwesomeWM configuration
    services = {
      displayManager.defaultSession = "none+awesome";

      xserver = {
        enable = true;
        autorun = true;
        exportConfiguration = true;
        updateDbusEnvironment = true;
        desktopManager.runXdgAutostartIfNone = true;

        # Force GTK/Qt/SDL onto X11 inside X sessions only. These used to be
        # global sessionVariables, which leaked into the mandir (uwsm)
        # Wayland session through the login profile and pushed pyrefox,
        # mshell and every toolkit app onto XWayland/X11.
        displayManager.sessionCommands = ''
          export GDK_BACKEND=x11
          export QT_QPA_PLATFORM=xcb
          export SDL_VIDEODRIVER=x11
        '';

        windowManager.awesome = {
          enable = true;
          package = pkgs.awesome.overrideAttrs (old: rec {
            version = "git-2024-12-08";
            # The API docs are doxygen output for developers; nothing in the
            # session closure reads them, and generating them doubles the
            # configure/build cost of every local awesome rebuild.
            cmakeFlags = [
              "-DOVERRIDE_VERSION=${version}"
              "-DGENERATE_DOC=OFF"
            ];
            src = pkgs.fetchFromGitHub {
              owner = "awesomewm";
              repo = "awesome";
              rev = "41473c05ed9e85de66ffb805d872f2737c0458b6";
              hash = "sha256-dGceJ5cAxDSUPCqXYAZgzEeC9hd7GQMYPex7nCZ8SEg=";
            };
            patches = [];
            buildInputs = old.buildInputs ++ [pkgs.glib-networking];
            postPatch = ''
              substituteInPlace {,tests/examples/}CMakeLists.txt \
                --replace-fail 'cmake_minimum_required(VERSION 3.5)' 'cmake_minimum_required(VERSION 3.10)' \
                --replace-warn 'cmake_policy(VERSION 2.6)' 'cmake_policy(VERSION 3.10)'
              mkdir -p /tmp/.cache/fontconfig
              chmod 700 /tmp/.cache/fontconfig
            '';
            preConfigure = ''
              export FONTCONFIG_PATH=/etc/fonts
              export XDG_CACHE_HOME=/tmp
              export HOME=/tmp
              substituteInPlace tests/examples/_postprocess.lua \
                --replace '/usr/bin/env lua' '${pkgs.luajit}/bin/luajit'
            '';
          });
          luaModules = with pkgs.luajitPackages;
            [
              luautf8
              luaposix
              cqueues
              cjson
              dkjson
              ldbus
              ldoc
              lgi
              lpeg
              lpeg_patterns
              lpeglabel
              lua
              lua-messagepack
              luarocks
              luasocket
              luasql-sqlite3
              mpack
              std-_debug
              std-normalize
              stdlib
              vicious
              wrapLua
            ]
            ++ [pkgs.lua52Packages.lgi];
        };
      };
    };

    programs.dconf.enable = true;
    gtk.iconCache.enable = true;
    xdg.icons.enable = true;

    environment = {
      systemPackages = with pkgs;
        [
          glib
          luabind_luajit
          lua52Packages.lua
          lua52Packages.lgi
          gsettings-desktop-schemas
          gobject-introspection-unwrapped
          eggdbus
          gdk-pixbuf-xlib
          gdk-pixbuf
          luajitPackages.luarocks
          clipse
          scrot
          maim
          satty
          menu-cache
          garcon
          libxfce4ui
          libxfce4util
          tumbler
          gdk-pixbuf
          gdk-pixbuf-xlib
          xcb-proto
          xcb-util-cursor
          xcbutilerrors
          xcbutilimage

          xcbutilxrm
          xcbutilwm
          xcbutilimage
          libxcb-cursor
          libxcb
          libxcb-wm
          libxcb-util
          libxcb-render-util
          libxcb-errors
          xdotool
          xprintidle
          xautolock
          xsel
          screenkey
          xsettingsd
          dconf-editor
          xwininfo
          xdg-launch
          xdg-utils
        ]
        ++ [
          # Additional packages for cursor theme initialization
          pkgs.xrdb
          pkgs.xsetroot
        ];

      sessionVariables = {
        LUA_PATH = "${pkgs.luajitPackages.luarocks}/share/lua/${pkgs.luajit.luaversion}/?.lua;${pkgs.luajitPackages.luarocks}/share/lua/${pkgs.luajit.luaversion}/?/init.lua;${pkgs.lua52Packages.lgi}/share/lua/5.2/?.lua;${pkgs.lua52Packages.lgi}/share/lua/5.2/?/init.lua";
        LUA_CPATH = "${pkgs.luajitPackages.luarocks}/lib/lua/${pkgs.luajit.luaversion}/?.so;${pkgs.lua52Packages.lgi}/lib/lua/5.2/?.so;${luaPam}/lib/lua/5.1/?.so";
        PATH = ["${pkgs.luajitPackages.luarocks}/bin"];
        _JAVA_AWT_WM_NONREPARENTING = "1";
        # Keep Qt logical DPI at the panel's 92 DPI baseline (X11 Xft.dpi
        # comes from /etc/X11/Xresources) so Qt text is not oversized.
        QT_FONT_DPI = "92";
        QT_SCALE_FACTOR = "1";
        QT_AUTO_SCREEN_SCALE_FACTOR = "0";
        GI_TYPELIB_PATH = lib.concatStringsSep ":" [
          "${pkgs.glib.dev}/lib/girepository-1.0"
          "${pkgs.gobject-introspection-unwrapped}/lib/girepository-1.0"
          "${pkgs.gobject-introspection}/lib/girepository-1.0"
          "${pkgs.gtk3}/lib/girepository-1.0"
          "${pkgs.networkmanager}/lib/girepository-1.0"
          "${pkgs.upower}/lib/girepository-1.0"
          "${pkgs.cairo}/lib/girepository-1.0"
          "${pkgs.pango.out}/lib/girepository-1.0"
          "${pkgs.librsvg}/lib/girepository-1.0"
          "${pkgs.goocanvas_3}/lib/girepository-1.0"
          "${pkgs.at-spi2-core}/lib/girepository-1.0"
          "${pkgs.atk}/lib/girepository-1.0"
        ];
      };
    };

    security.pam.services.i3lock.enable = true;

    # The 2560x1600 laptop panel reports ~189 DPI; without an explicit Xft.dpi
    # Xft/GTK/Awesome fonts come up oversized. xsetup.sh merges
    # /etc/X11/Xresources into every X session (Awesome included), so this
    # applies on login without a live xrdb call.
    environment.etc."X11/Xresources".text = ''
      Xft.dpi: 92
    '';

    # Create cursor theme initialization script for all sessions
    environment.etc."X11/Xsession.d/90-cursor-theme" = {
      text = ''
                # Initialize cursor theme for AwesomeWM sessions
                # This ensures cursor theme is properly set regardless of display manager
                if [ -n "$XCURSOR_THEME" ] && [ -n "$XCURSOR_SIZE" ]; then
                  # Set X11 cursor resources
                  if command -v xrdb >/dev/null 2>&1; then
                    xrdb -merge <<EOF
        Xcursor.theme: $XCURSOR_THEME
        Xcursor.size: $XCURSOR_SIZE
        EOF
                  fi

                  # Set default X11 cursor
                  if command -v xsetroot >/dev/null 2>&1; then
                    xsetroot -cursor_name left_ptr
                  fi
                fi
      '';
      mode = "0755";
    };
  };
}
