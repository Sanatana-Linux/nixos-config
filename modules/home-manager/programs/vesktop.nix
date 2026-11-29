{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.modules.programs.vesktop;
in {
  options.modules.programs.vesktop = {
    enable = lib.mkEnableOption "Vesktop";
  };

  config = lib.mkIf cfg.enable {
    programs.vesktop = {
      enable = true;
      # Vesktop 1.7.2 from pkgs/, built against nixpkgs' Vencord. The Vencord
      # that ships inside the upstream build no longer matches Discord's web
      # bundle: its patches throw inside module factories and the window stays
      # blank.
      package = pkgs.callPackage ../../../pkgs/vesktop {};
      vencord.useSystem = true;
      settings = {
        discordBranch = "stable";
        minimizeToTray = false;
        arRPC = true;
        customTitleBar = false;
      };
      vencord = {
        settings = {
          autoUpdate = true;
          autoUpdateNotification = false;
          useQuickCss = true;
          themeLinks = [];
          # Leave off. Eager patching applies every patch at module-load time,
          # and against Discord's current web bundle one of those patches
          # throws inside a module factory: the app never mounts and Vesktop
          # ends up in a blank-window relaunch loop.
          eagerPatches = false;
          enableReactDevtools = true;
          frameless = false;
          transparent = true;
          winCtrlQ = false;
          disableMinSize = true;
          winNativeTitleBar = false;
          plugins = {
            CommandsAPI = {enabled = true;};
            MessageAccessoriesAPI = {enabled = true;};
            UserSettingsAPI = {enabled = true;};
            AlwaysAnimate = {enabled = true;};
            AlwaysExpandRoles = {enabled = true;};
            AlwaysTrust = {enabled = true;};
            BetterSessions = {enabled = true;};
            CrashHandler = {enabled = true;};
            FixImagesQuality = {enabled = true;};
            PlatformIndicators = {enabled = true;};
            ReplyTimestamp = {enabled = true;};
            ShowHiddenChannels = {enabled = true;};
            ShowHiddenThings = {enabled = true;};
            VencordToolbox = {enabled = true;};
            WebKeybinds = {enabled = true;};
            WebScreenShareFixes = {enabled = true;};
            YoutubeAdblock = {enabled = true;};

            BadgeAPI = {enabled = true;};
            NoTrack = {
              enabled = true;
              disableAnalytics = true;
            };
            Settings = {
              enabled = true;
              settingsLocation = "aboveNitro";
            };
          };
          notifications = {
            timeout = 5000;
            position = "bottom-right";
            useNative = "not-focused";
            logLimit = 50;
          };
        };
      };
    };
  };
}
