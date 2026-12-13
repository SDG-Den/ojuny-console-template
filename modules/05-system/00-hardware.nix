{ lib, ... }:
{
  flake.modules.nixos.system-hardware =
    { lib, ... }:
    {
      # Placeholder only. scripts/generate-hw.sh rewrites this module with the
      # detected filesystems and swap.
      fileSystems."/" = lib.mkDefault {
        device = "/dev/sda1";
        fsType = "ext4";
      };

      fileSystems."/boot" = lib.mkDefault {
        device = "/dev/sda2";
        fsType = "vfat";
        options = [ "umask=0077" ];
      };
    };

  flake.modules.nixos.system-bootloader =
    { lib, ... }:
    {
      boot.loader.systemd-boot.enable = lib.mkDefault true;
      boot.loader.efi.efiSysMountPoint = lib.mkDefault "/boot";
    };
}
