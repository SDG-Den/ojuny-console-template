{
  self,
  inputs,
  lib,
  ...
}:
{
  flake.modules.nixos.liveimg-base = {
    imports = [
      inputs.ojuny-console-desktop.nixosModules.default

      self.modules.nixos.system-configuration
      self.modules.nixos.system-hardware-profile
      self.modules.nixos.system-facter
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
      self.modules.nixos.desktop-upscaling
      self.modules.nixos.desktop-input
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
      self.modules.nixos.console-kdeconnect
      self.modules.nixos.applications-casting
    ];

    home-manager.sharedModules = [
      self.modules.homeManager.stylix-colors
      self.modules.homeManager.users-user-editor
      self.modules.homeManager.applications-webapps
      self.modules.homeManager.first-boot
    ];

    ojuny.gpu = lib.mkForce "generic";
    ojuny.patches = lib.mkForce true;
  };
}
