{
  config,
  lib,
  pkgs,
  osConfig ? {},
  ...
}:
with lib; let
  cfg = config.modules.services.swtpmLocalca;
  # Derive every store path from the package so the config follows swtpm
  # across updates instead of pinning a revision that later gets garbage
  # collected.
  swtpm = pkgs.swtpm;
  stateDir = "${config.xdg.configHome}/var/lib/swtpm-localca";
in {
  options.modules.services.swtpmLocalca = {
    enable = mkOption {
      type = types.bool;
      # Follow the host's virt-manager module: a host that offers VMs needs
      # every user's qemu:///session TPMs to be authorable.
      default = osConfig.modules.system.virtualization.virt-manager.enable or false;
      defaultText = literalExpression "config.osConfig.modules.system.virtualization.virt-manager.enable or false";
      description = ''
        Per-user swtpm_setup configuration for unprivileged (`qemu:///session`)
        VMs with a TPM. Defaults to the host's
        `modules.system.virtualization.virt-manager.enable`.
      '';
    };
  };

  config = mkIf cfg.enable {
    # swtpm_setup resolves its helper and state directory from
    # $XDG_CONFIG_HOME/swtpm_setup.conf. The packaged config points at the
    # system-wide /var/lib/swtpm-localca, which an unprivileged libvirt
    # session cannot write to ("Need read/write rights on statedir"), and
    # leaves no config behind when the user cannot author state. These files
    # keep everything inside the user's own config home.
    xdg.configFile = {
      "swtpm_setup.conf".text = ''
        create_certs_tool = ${swtpm}/bin/swtpm_localca
        create_certs_tool_config = ${config.xdg.configHome}/swtpm-localca.conf
        create_certs_tool_options = ${config.xdg.configHome}/swtpm-localca.options
        active_pcr_banks = sha256
      '';

      "swtpm-localca.conf".text = ''
        statedir = ${stateDir}
        signingkey = ${stateDir}/signkey.pem
        issuercert = ${stateDir}/issuercert.pem
        certserial = ${stateDir}/certserial
      '';

      # Platform identity written into the EK certificate. `swtpm_localca`
      # requires the file to exist; these values describe the host, not the VM.
      "swtpm-localca.options".text = ''
        --platform-manufacturer Linux
        --platform-version NixOS
        --platform-model Linux
      '';
    };

    # swtpm_localca writes the CA key material into statedir on first use and
    # fails if it does not exist, so create it during activation.
    home.activation.swtpmLocalcaStateDir = lib.hm.dag.entryAfter ["writeBoundary"] ''
      $DRY_RUN_CMD mkdir -p ${escapeShellArg stateDir}
    '';
  };
}
