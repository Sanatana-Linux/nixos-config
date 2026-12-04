{
  imports = [
    ./boot.nix
    ./cron.nix
    ./kernel-cache-guard.nix
    ./sleep.nix
    ./systemd.nix
    ./networking
    ./apps
    ./desktop
    ./multimedia
    ./performance
    ./security
    ./virtualization
  ];
}
