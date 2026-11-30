# Live USB

## Build the ISO

bash
nix build /etc/nixos#nixosConfigurations.chhinamasta.config.system.build.isoImage --impure


## Write it to USB

Find the drive:

bash
lsblk -f


Write (replace /dev/sdX with the actual device — this erases it):

bash
sudo dd bs=4M if=result/iso/*.iso of=/dev/sdX status=progress oflag=sync

