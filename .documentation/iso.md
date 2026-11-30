# ISO / Live USB

Build the chhinamasta live image:

bash
nix build /etc/nixos#nixosConfigurations.chhinamasta.config.system.build.isoImage --impure


The result lands in result/iso/. Write it to a USB drive:

bash
lsblk -f
sudo dd bs=4M if=result/iso/*.iso of=/dev/sdX status=progress oflag=sync


Replace /dev/sdX with the actual device. Double-check with lsblk — this erases the target.
