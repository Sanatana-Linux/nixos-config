{
  config,
  lib,
  osConfig ? {},
  ...
}:
with lib; let
  cfg = config.modules.programs.virt-manager;
in {
  options.modules.programs.virt-manager = {
    enable = mkOption {
      type = types.bool;
      default = osConfig.modules.system.virtualization.virt-manager.enable or false;
      defaultText = literalExpression "config.osConfig.modules.system.virtualization.virt-manager.enable or false";
      description = ''
        Pre-select and autoconnect the privileged libvirt connection in
        virt-manager. Defaults to the host's
        `modules.system.virtualization.virt-manager.enable`.
      '';
    };
  };

  config = mkIf cfg.enable {
    # Virtual networks need the privileged connection. On qemu:///session a
    # NAT bridge cannot be created ("error creating bridge interface ...:
    # Operation not permitted"), which surfaces in the GUI as a permission
    # error when starting a network. Point the manager at qemu:///system,
    # where the libvirt module's default network already exists.
    dconf.settings."org.virt-manager.virt-manager.connections" = {
      uris = ["qemu:///system"];
      autoconnect = ["qemu:///system"];
    };
  };
}
