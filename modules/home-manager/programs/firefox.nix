{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
with lib; let
  cfg = config.modules.programs.firefox;
  profile = config.home.username;

  # Map variant to desktop file name, binary name, and WM class
  # stable → firefox, beta → firefox-beta, devedition → firefox-devedition, nightly → firefox-nightly
  firefoxSuffix =
    if cfg.variant == "stable"
    then ""
    else "-${cfg.variant}";
  firefoxDesktopName = "firefox${firefoxSuffix}.desktop";
  firefoxBinaryName = "firefox${firefoxSuffix}";

  firefox-with-autoconfig =
    (cfg.package.override {
      extraPrefsFiles = [
        (builtins.fetchurl {
          url = "https://raw.githubusercontent.com/MrOtherGuy/fx-autoconfig/master/program/config.js";
          sha256 = "1mx679fbc4d9x4bnqajqx5a95y1lfasvf90pbqkh9sm3ch945p40";
        })
      ];
    })
    .overrideAttrs (oldAttrs: {
      buildCommand =
        (oldAttrs.buildCommand or "")
        + ''
          firefoxDir=$(find "$out/lib/" -type d -name 'firefox*' -print -quit)

          replaceSymlink() {
            local symlink_path="$firefoxDir/$1"
            local target_path=$(readlink -f "$symlink_path")
            rm "$symlink_path"
            cp "$target_path" "$symlink_path"
          }
        '';
    });
in {
  options.modules.programs.firefox = {
    enable = mkEnableOption "Firefox browser with extensions";

    variant = mkOption {
      type = types.enum ["stable" "beta" "devedition" "nightly"];
      default = "stable";
      description = "Firefox release channel to use";
    };

    package = mkOption {
      type = types.package;
      default =
        if cfg.variant == "nightly"
        then pkgs.firefox-nightly-bin
        else if cfg.variant == "beta"
        then pkgs.firefox-beta-bin
        else if cfg.variant == "devedition"
        then pkgs.firefox-devedition-bin
        else pkgs.firefox;
      defaultText = literalExpression "pkgs.firefox";
      description = "Firefox package to use (e.g. pkgs.firefox, pkgs.firefox-beta-bin, pkgs.firefox-devedition-bin, pkgs.firefox-nightly-bin)";
    };

    defaultBrowser = mkOption {
      type = types.bool;
      default = true;
      description = "Set Firefox as the default browser";
    };

    withAutoconfig = mkOption {
      type = types.bool;
      default = false;
      description = "Enable fx-autoconfig for userChrome.js support and symlink external chrome config";
    };

    searxngUrl = mkOption {
      type = types.str;
      default = "";
      description = "URL of SearXNG instance (e.g. http://localhost:8080). When set, adds SearXNG as a search engine.";
    };

    defaultSearchEngine = mkOption {
      type = types.str;
      default = "google";
      description = "Default search engine name (must match an engine in the engines list)";
    };
  };

  config = mkIf cfg.enable {
    home.packages = with pkgs; [
      foxmarks
      firefox_decrypt
    ];

    home.sessionVariables = {
      MOZ_USE_XINPUT2 = "1";
      MOZ_DISABLE_RDD_SANDBOX = "1";
      BROWSER = firefoxBinaryName;
    };

    xdg.mimeApps = mkIf cfg.defaultBrowser {
      enable = true;
      defaultApplications = {
        "text/html" = [firefoxDesktopName];
        "text/xml" = [firefoxDesktopName];
        "x-scheme-handler/http" = [firefoxDesktopName];
        "x-scheme-handler/https" = [firefoxDesktopName];
      };
    };

    programs.firefox = {
      enable = true;
      package =
        if cfg.withAutoconfig
        then firefox-with-autoconfig
        else cfg.package;

      configPath = "${config.home.homeDirectory}/.mozilla/firefox";

      profiles.${profile} = {
        id = 0;
        extensions.packages = with pkgs.nur.repos.rycee.firefox-addons; [
          about-sync
          absolute-enable-right-click
          auto-referer
          auto-tab-discard
          cookie-quick-manager
          copy-selection-as-markdown
          don-t-fuck-with-paste
          dont-track-me-google1
          export-cookies-txt
          export-tabs-urls-and-titles
          fastforwardteam
          firemonkey
          form-history-control
          gaoptout
          flagfox
          header-editor
          ipfs-companion
          justdeleteme
          link-gopher
          mailvelope
          markdownload
          multi-account-containers
          raindropio
          refined-github
          tab-stash
          temporary-containers-plus

          ublock-origin
          view-image
        ];

        settings = {
          "security.allow_unsafe_dangerous_privileged_evil_eval" = true;
          "accessibility.tabfocus_applies_to_xul" = true;
          "app.normandy.enabled" = false;
          "app.normandy.first_run" = false;
          "app.shield.optoutstudies.enabled" = false;
          "browser.aboutConfig.showWarning" = false;
          "browser.bookmarks.restore_default_bookmarks" = false;
          "browser.compactmode.show" = true;
          "browser.ctrlTab.sortByRecentlyUsed" = true;
          "browser.discovery.enabled" = false;
          "browser.display.use_system_colors" = true;
          "browser.download.autohideButton" = false;
          "browser.download.dir" = "${config.home.homeDirectory}/Downloads";
          "browser.download.folderList" = 2;
          "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
          "browser.newtabpage.activity-stream.newtabWallpapers.v2.enabled" = false;
          "browser.privatebrowsing.enable-new-indicator" = false;
          "browser.proton.enabled" = true;
          "browser.proton.places-tooltip.enabled" = true;
          "browser.safebrowsing.downloads.enabled" = false;
          "browser.safebrowsing.downloads.remote.block_dangerous_host" = false;
          "browser.safebrowsing.downloads.remote.block_dangerous" = false;
          "browser.safebrowsing.downloads.remote.block_potentially_unwanted" = false;
          "browser.safebrowsing.downloads.remote.block_uncommon" = false;
          "browser.safebrowsing.downloads.remote.enabled" = false;
          "browser.safebrowsing.downloads.remote.url" = false;
          "browser.safebrowsing.enabled" = false;
          "browser.safebrowsing.malware.enabled" = false;
          "browser.shell.checkDefaultBrowser" = false;
          "browser.startup.blankWindow" = false;
          # 3 = restore previous session. Was "0" (blank) — that prevented any
          # session resume, so restarts reopened a stale recovery snapshot
          # instead of the live session (lost tabs / scrambled tab groups).
          "browser.startup.page" = "3";
          "browser.startup.preXulSkeletonUI" = true;
          "browser.tabs.hoverPreview.enabled" = true;
          "browser.tabs.splitView.enabled" = true;
          "browser.tabs.tabmanager.enabled" = true;
          "browser.uiCustomization.navBarWhenVerticalTabs" = "[ \"alltabs-button\",\"firefox-view-button\",\"sync-button\",\"back-button\",\"forward-button\",\"urlbar-container\",\"unified-extensions-button\"]";
          "browser.uitour.enabled" = false;
          "browser.urlbar.suggest.calculator" = true;
          "browser.urlbar.suggest.quicksuggest.sponsored" = false;
          "browser.urlbar.unitConversion.enabled" = true;
          "datareporting.healthreport.service.enabled" = false;
          "datareporting.healthreport.uploadEnabled" = false;
          "datareporting.policy.dataSubmissionEnabled" = false;
          "devtools.chrome.enabled" = true;
          "devtools.debugger.prompt-connection" = false;
          "devtools.debugger.remote-enabled" = true;
          "browser.dom.window.dump.enabled" = true;
          "experiments.enabled" = true;
          "experiments.supported" = true;
          "extensions.autoDisableScopes" = 0;
          "extensions.pocket.enabled" = false;
          "extensions.pocket.onSaveRecs" = false;
          "extensions.shield-recipe-client.enabled" = false;
          "general.config.filename" = "config.js";
          "general.config.obscure_value" = 0;
          "general.config.sandbox_enabled" = false;
          "general.smoothScroll" = true;
          "gfx.canvas.accelerated" = true;
          "gfx.webrender.all" = true;
          "gfx.webrender.enabled" = true;
          "gfx.webrender.svg-images" = true;
          "layers.acceleration.force-enabled" = true;
          "layout.css.backdrop-filter.enabled" = true;
          "layout.css.cached-scrollbar-styles.enabled" = false;
          "layout.css.color-mix.enabled" = true;
          "layout.css.font-visibility.private" = 3;
          "layout.css.font-visibility.resistFingerprinting" = 3;
          "layout.css.has-selector.enabled" = true;
          "layout.css.light-dark.enabled" = true;
          "layout.css.moz-document.content.enabled" = true;
          "layout.css.moz-outline-radius.enabled" = true;
          "layout.css.xul-box-display-values.content.enabled" = true;
          "layout.css.xul-display-values.content.enabled" = true;
          "layout.css.xul-tree-pseudos.content.enabled" = true;
          "loop.logDomains" = false;
          "media.av1.enabled" = true;
          "media.ffmpeg.vaapi.enabled" = true;
          "media.hardware-video-decoding.force-enabled" = true;
          "media.rdd-ffmpeg.enabled" = true;
          "media.videocontrols.picture-in-picture.enable-when-switching-tabs.enabled" = false;
          "network.cookie.cookieBehavior" = 1;
          "privacy.globalprivacycontrol.enabled" = true;
          "privacy.globalprivacycontrol.functionality.enabled" = true;
          "privacy.popups.disable_from_plugins" = 0;
          "privacy.resistFingerprinting" = false;
          "sidebar.revamp" = true;
          "sidebar.verticalTabs" = true;
          "svg.context-properties.content.enabled" = true;
          "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
          "toolkit.tabbox.switchByScrolling" = false;
          "toolkit.telemetry.archive.enabled" = false;
          "toolkit.telemetry.enabled" = false;
          "toolkit.telemetry.unified" = false;
          "ui.systemUsesDarkTheme" = 1;
          "dom.webgpu.workers.enabled" = true;
          "dom.webgpu.enabled" = true;
          "gfx.webgpu.force-enabled" = true;
          "widget.dmabuf.force-enabled" = true;
          "widget.gtk.rounded-bottom-corners.enabled" = true;
          "widget.content.gtk-theme-override" = "sharabha-gtk-theme";
          "widget.use-xdg-desktop-portal" = true;
          "widget.use-xdg-desktop-portal.mime-handler" = true;
          "xpinstall.signatures.required" = false;
          "extensions.webextensions.restrictedDomains" = " ";
          # Performance Boosting
          #
          # Values track the RapidFox "medium" (8GB RAM) user.js preset, not its
          # 16GB+ preset: on a 32GB machine the browser still gets the modest
          # budget, because the goal is a fast browser, not one that hoards RAM.
          # Entries from that preset that only apply elsewhere are left out:
          # Windows-only prefs (config.trim_on_minimize, timer.*, media.wmf.*,
          # dom.ipc.processPriorityManager.backgroundUsesEcoQoS), Wayland-only
          # widget.wayland.* (this session is X11), Zen-only zen.* prefs, the
          # search-suggestion and AI/ML prefs, and gfx.webrender.software = false
          # which would break rendering on GPU-less hosts (bhairavi).
          # Nothing here touches toolkit.legacyUserProfileCustomizations or
          # general.config.*, so the userChrome.css / fx-autoconfig loading path
          # is unaffected.
          "browser.preferences.defaultPerformanceSettings.enabled" = false;

          # Network — wider parallelism, no idle prefetching or predictor sockets
          "network.http.max-connections" = 1800;
          "network.http.max-persistent-connections-per-server" = 8;
          "network.http.max-urgent-start-excessive-connections-per-host" = 5;
          "network.http.request.max-start-delay" = 5;
          "network.http.pacing.requests.enabled" = false;
          "network.http.pacing.requests.burst" = 32;
          "network.http.pacing.requests.min-parallelism" = 10;
          "network.http.speculative-parallel-limit" = 0;
          "network.dnsCacheExpiration" = 600;
          "network.dnsCacheExpirationGracePeriod" = 120;
          "network.dnsCacheEntries" = 10000;
          "network.ssl_tokens_cache_capacity" = 32768;
          "network.dns.disablePrefetch" = true;
          "network.dns.disablePrefetchFromHTTPS" = true;
          "network.prefetch-next" = false;
          "network.predictor.enabled" = false;
          "network.predictor.enable-prefetch" = false;
          "browser.urlbar.speculativeConnect.enabled" = false;
          "browser.places.speculativeConnect.enabled" = false;

          # Memory & caching — 2 GiB disk cache, 64 MiB in-process cache, disk
          # writes batched instead of per-navigation
          "javascript.options.mem.high_water_mark" = 128;
          "browser.cache.disk.enable" = true;
          "browser.cache.disk.capacity" = 2097152;
          "browser.cache.disk.smart_size.enabled" = false;
          "browser.cache.disk.metadata_memory_limit" = 16384;
          "browser.cache.memory.capacity" = 65536;
          "browser.cache.memory.max_entry_size" = 32768;
          "browser.cache.max_shutdown_io_lag" = 100;
          "image.mem.max_decoded_image_kb" = 512000;
          "image.cache.size" = 10485760;
          "image.mem.decode_bytes_at_a_time" = 65536;
          "image.mem.shared.unmap.min_expiration_ms" = 90000;
          "media.memory_cache_max_size" = 524288;
          "media.memory_caches_combined_limit_kb" = 2097152;
          "media.cache_readahead_limit" = 600;
          "media.cache_resume_threshold" = 300;
          "browser.sessionstore.interval" = 60000;
          "browser.sessionhistory.max_total_viewers" = 10;
          "browser.sessionstore.max_tabs_undo" = 10;
          "browser.sessionstore.max_entries" = 10;

          # GPU & rendering — compositor and shader/paint caches sized for a
          # discrete GPU (webrender.all / .enabled already set above)
          "gfx.webrender.compositor" = true;
          "gfx.webrender.precache-shaders" = true;
          "gfx.canvas.accelerated.cache-items" = 32768;
          "gfx.canvas.accelerated.cache-size" = 4096;
          "gfx.canvas.max-size" = 16384;
          "webgl.max-size" = 16384;

          # UI responsiveness — no scroll momentum/deceleration physics, shorter
          # wheel-scroll animation, no rubber-band overscroll
          "ui.submenuDelay" = 0;
          "dom.element.animate.enabled" = true;
          "apz.overscroll.enabled" = false;
          "general.smoothScroll.msdPhysics.enabled" = false;
          "general.smoothScroll.currentVelocityWeighting" = 0;
          "general.smoothScroll.stopDecelerationWeighting" = 1;
          "general.smoothScroll.mouseWheel.durationMaxMS" = 150;
          "general.smoothScroll.mouseWheel.durationMinMS" = 50;
          "mousewheel.min_line_scroll_amount" = 15;
          "mousewheel.scroll_series_timeout" = 10;

          # Processes & tabs — 4 content processes instead of 8, two prewarmed;
          # accessibility service forced off (drop this line if a screen reader
          # or other AT-SPI consumer is ever needed)
          "dom.ipc.processCount" = 4;
          "dom.ipc.keepProcessesAlive.web" = 2;
          "accessibility.force_disabled" = 1;

          # Media — HEVC WebCodecs decode (vaapi/hardware decoding already set)
          "dom.media.webcodecs.h265.enabled" = true;
        };

        search = {
          default = cfg.defaultSearchEngine;
          force = true;
          engines =
            {
              "Nix Packages" = {
                urls = [
                  {
                    template = "https://search.nixos.org/packages";
                    params = [
                      {
                        name = "type";
                        value = "packages";
                      }
                      {
                        name = "query";
                        value = "{searchTerms}";
                      }
                    ];
                  }
                ];
                icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
                definedAliases = ["@np"];
              };
              "Nix Options" = {
                urls = [
                  {
                    template = "https://search.nixos.org/options";
                    params = [
                      {
                        name = "type";
                        value = "options";
                      }
                      {
                        name = "query";
                        value = "{searchTerms}";
                      }
                    ];
                  }
                ];
                icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
                definedAliases = ["@no"];
              };
              "NixOS Wiki" = {
                urls = [{template = "https://nixos.wiki/index.php?search={searchTerms}";}];
                icon = "https://nixos.wiki/favicon.png";
                updateInterval = 24 * 60 * 60 * 1000;
                definedAliases = ["@nw"];
              };
              "Home Manager Options" = {
                urls = [{template = "https://home-manager-options.extranix.com/?query={searchTerms}";}];
                icon = "https://home-manager-options.extranix.com/images/favicon.png";
                definedAliases = ["hm"];
              };
              "Firefox Addons" = {
                urls = [{template = "https://addons.mozilla.org/en-US/firefox/search/?q={searchTerms}";}];
                icon = "https://en.wikipedia.org/wiki/File:Firefox_logo,_2017.svg";
                definedAliases = ["af"];
              };
              Searchfox = {
                urls = [{template = "https://searchfox.org/mozilla-central/search?q={searchTerms}";}];
                icon = "https://searchfox.org/favicon.ico";
                definedAliases = ["sf"];
              };
              "ddg" = {
                urls = [{template = "https://duckduckgo.com/?q={searchTerms}";}];
                icon = "https://duckduckgo.com/assets/icons/meta/DDG-icon_256x256.png";
                definedAliases = ["ddg"];
              };
              "Yandex" = {
                urls = [{template = "https://yandex.com/search/?text={searchTerms}";}];
                icon = "https://i.pinimg.com/474x/64/cf/8b/64cf8bb59b5339f8c309dfc0368bf4ea.jpg";
                definedAliases = ["ya"];
              };
              "StartPage" = {
                urls = [{template = "https://startpage.com/search?q={searchTerms}";}];
                icon = "https://www.startpage.com/sp/cdn/images/startpage-logo-dark-new.svg";
                definedAliases = ["s"];
              };
              "Brave" = {
                urls = [{template = "https://search.brave.com/search?q={searchTerms}";}];
                icon = "https://brave.com/static-assets/images/brave-logo-dark.svg";
                definedAliases = ["b"];
              };
              "Anna's Archive" = {
                urls = [{template = "https://annas-archive.gl/search?q={searchTerms}";}];
                icon = "https://annas-archive.gl/favicon-32x32.png?hash=989ac03e6b8daade6d2d";
                definedAliases = ["a"];
              };
              "youtube" = {
                urls = [{template = "https://www.youtube.com/results?search_query={searchTerms}";}];
                definedAliases = ["yt"];
              };
              "Github Users" = {
                urls = [{template = "https://github.com/search?q={searchTerms}&type=users";}];
                icon = "https://www.svgrepo.com/show/68072/github-logo-face.svg";
                definedAliases = ["gu"];
              };
              "Github Repos" = {
                urls = [{template = "https://github.com/search?q={searchTerms}&type=repositories";}];
                icon = "https://www.svgrepo.com/show/68072/github-logo-face.svg";
                definedAliases = ["gr"];
              };
              "bing".metaData.alias = "@b";
              "google".metaData.alias = "@g";
            }
            // lib.optionalAttrs (cfg.searxngUrl != "") {
              "SearXNG" = {
                urls = [{template = "${cfg.searxngUrl}/search?q={searchTerms}";}];
                icon = "${cfg.searxngUrl}/favicon.ico";
                definedAliases = ["@sx"];
              };
            };
        };
      };
    };

    home.activation.linkFirefoxChrome = mkIf cfg.withAutoconfig (lib.hm.dag.entryAfter ["writeBoundary"] ''
      chrome_dir="${config.home.homeDirectory}/.mozilla/firefox/${profile}/chrome"
      if [ -L "$chrome_dir" ]; then
        rm -f "$chrome_dir"
      elif [ -d "$chrome_dir" ]; then
        rm -rf "$chrome_dir"
      fi
      mkdir -p "$(dirname "$chrome_dir")"
      $DRY_RUN_CMD ln -sfn /etc/nixos/external/firefox "$chrome_dir"
    '');
  };
}
