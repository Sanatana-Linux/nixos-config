{
  config,
  lib,
  inputs,
  osConfig ? {},
  ...
}:
with lib; let
  cfg = config.modules.desktop.umbriel;
in {
  imports = [
    inputs.umbriel.homeModules.default
    ./general.nix
    ./input.nix
    ./layout.nix
    ./keybinds.nix
    ./rules.nix
  ];

  options.modules.desktop.umbriel = {
    enable = mkOption {
      type = types.bool;
      # Follow the host's NixOS-level umbriel module: any home-manager user
      # on a host that enables `modules.system.desktop.umbriel` gets the
      # session config; everywhere else it stays off.
      default = osConfig.modules.system.desktop.umbriel.enable or false;
      defaultText = literalExpression "config.osConfig.modules.system.desktop.umbriel.enable or false";
      description = "Umbriel Wayland session user configuration (ported from the AwesomeWM setup). Defaults to the host's NixOS-level `modules.system.desktop.umbriel.enable`.";
    };

    dropdownTerminal = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Spawn a kitty instance into the `terminal` scratchpad at login and toggle it with Mod+Return, replacing the AwesomeWM dropdown terminal.";
      };
    };
  };

  config = mkIf cfg.enable {
    programs.umbriel.enable = true;
  };
}
