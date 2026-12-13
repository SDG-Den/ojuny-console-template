{ self, inputs, ... }:
{
  flake.modules.nixos.host-imports = {
    imports = [
      inputs.ojuny-desktop.nixosModules.default
      inputs.ojuny-console-desktop.nixosModules.default
      inputs.ojuny-welcome.nixosModules.default

      self.modules.nixos.system-configuration
      self.modules.nixos.system-hardware
      self.modules.nixos.system-hardware-profile
      self.modules.nixos.system-facter
      self.modules.nixos.system-bootloader
      self.modules.nixos.system-bootloader-limits
      self.modules.nixos.system-secureboot
      self.modules.nixos.system-multiboot-backend
      self.modules.nixos.system-recovery-backend
      self.modules.nixos.system-bootorder
      self.modules.nixos.system-networking
      self.modules.nixos.system-bluetooth
      self.modules.nixos.system-graphics
      self.modules.nixos.system-plymouth
      self.modules.nixos.system-power
      self.modules.nixos.system-mounts
      self.modules.nixos.system-nixsettings
      self.modules.nixos.system-first-boot
      self.modules.nixos.system-hardware-quirks

      self.modules.nixos.users
      self.modules.nixos.users-user-editor

      self.modules.nixos.desktop-display
      self.modules.nixos.desktop-input
      self.modules.nixos.desktop-input-method
      self.modules.nixos.desktop-style-theme
      self.modules.nixos.desktop-style-typography
      self.modules.nixos.applications-git
      self.modules.nixos.desktop-audio
      self.modules.nixos.console-controllers
      self.modules.nixos.console-autostart
      self.modules.nixos.console-session
      self.modules.nixos.console-compat
      self.modules.nixos.console-capture
      self.modules.nixos.console-anticheat
      self.modules.nixos.applications-applist
      self.modules.nixos.applications-webapps-backend
      self.modules.nixos.applications-nonsteam
    ];

    services.ojuny-welcome.enable = true;

    home-manager.sharedModules = [
      inputs.ojuny-desktop.homeManagerModules.default
      self.modules.homeManager.stylix-colors
      self.modules.homeManager.users-user-editor
      self.modules.homeManager.applications-webapps
      self.modules.homeManager.first-boot
    ];
  };
}
