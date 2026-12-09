{
  config,
  lib,
  inputs,
  ...
}:
with lib; let
  cfg = config.modules.system.desktop.umbriel;
in {
  imports = [inputs.umbriel.nixosModules.default];

  options.modules.system.desktop.umbriel = {
    enable = mkEnableOption "Umbriel Wayland session, selectable from LightDM";
  };

  config = mkIf cfg.enable {
    # Umbriel is a Wayland session, so it complements rather than replaces the
    # display manager and X11 setup: LightDM keeps owning the greeter, and the
    # awesome X11 session stays selectable next to Umbriel. The module registers
    # the session via services.displayManager.sessionPackages, which lightdm's
    # sessions-directory already points at, so the greeter lists it as-is.
    programs.umbriel.enable = true;

    # Do not install xdg-desktop-portal-umbriel system-wide. xdg-desktop-portal
    # probes every implementation discoverable in XDG_DATA_DIRS at startup, and
    # the Umbriel backend cannot come up without the compositor: each interface
    # it declares costs a 25s D-Bus timeout, which pushed the portal past its
    # 90s start timeout and failed user activation on the awesome X11 session.
    # Screen capture and sharing inside Umbriel are served by
    # xdg-desktop-portal-wlr, which targets wlroots compositors generally.
    programs.umbriel.portalPackage = null;

    # A compositor session expects the Wayland utility set (portals, wlr
    # tools, clipboard and input helpers). Pull it in by default while
    # leaving it independently switchable.
    modules.system.desktop.packages.wayland.enable = mkDefault true;

    # Select the generic portal backends explicitly instead of letting
    # xdg-desktop-portal fall back to whatever it finds first.
    xdg.portal = {
      enable = true;
      config.common = mkDefault {
        default = ["gtk"];
        "org.freedesktop.impl.portal.Secret" = ["gnome-keyring"];
      };
    };

    # Prebuilt Umbriel comes from Noctalia's Cachix cache. extra-* appends to
    # the substituters base/nix.nix already defines, so nothing there is lost.
    nix.settings = {
      extra-substituters = ["https://noctalia.cachix.org"];
      extra-trusted-public-keys = ["noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="];
    };
  };
}
