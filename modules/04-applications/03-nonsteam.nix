/*
  @menu
  displayname = "Non-Steam apps";
  icon = "application-x-executable-symbolic";
  order = 30;
  description = "Vesktop, emulation, streaming, external apps, Bluetooth, KDE Connect and Flatpak, launchable from Big Picture";
  category = "04-Applications";
*/

{ self, ... }:
{
  flake.modules.nixos.applications-nonsteam = { ... }: {
    imports = [ self.modules.nixos.console-nonsteam-backend ];

    config = {
      # @option widget = "switch"; label = "Vesktop"; group = "Applications"; groupOrder = 10; order = 10; description = "Install the Vesktop Discord client and add it to Steam as a non-Steam game.";
      ojuny.console.nonSteam.vesktop = true;

      # @option widget = "switch"; label = "RetroArch"; group = "Applications"; groupOrder = 10; order = 20; description = "Install RetroArch and add it to Steam as a non-Steam game.";
      ojuny.console.nonSteam.emulation = false;

      # @option widget = "switch"; label = "Moonlight"; group = "Applications"; groupOrder = 10; order = 30; description = "Install the Moonlight game streaming client and add it to Steam as a non-Steam game.";
      ojuny.console.nonSteam.streaming = false;

      # @option widget = "switch"; label = "osu!lazer"; group = "Applications"; groupOrder = 10; order = 40; description = "Install osu!lazer and add it to Steam as a non-Steam game.";
      ojuny.console.nonSteam.osuLazer = false;

      # @option widget = "switch"; label = "PrismLauncher"; group = "Applications"; groupOrder = 10; order = 50; description = "Install PrismLauncher for Minecraft and add it to Steam as a non-Steam game.";
      ojuny.console.nonSteam.prismLauncher = false;

      # @option widget = "switch"; label = "Flatpak"; group = "Applications"; groupOrder = 10; order = 60; description = "Enable Flatpak, install Bazaar and make Bazaar and installed Flatpaks immediately available in Steam.";
      ojuny.console.nonSteam.flatpak = false;

      # @option widget = "switch"; label = "Bluetooth manager"; group = "Applications"; groupOrder = 10; order = 70; description = "Add the Blueman Bluetooth manager to Steam as a non-Steam game for pairing controllers and devices.";
      ojuny.console.nonSteam.bluetooth = true;

      # @option widget = "switch"; label = "KDE Connect"; group = "Applications"; groupOrder = 10; order = 80; description = "Add the KDE Connect pairing app to Steam as a non-Steam game.";
      ojuny.console.nonSteam.kdeconnect = true;
    };
  };
}
