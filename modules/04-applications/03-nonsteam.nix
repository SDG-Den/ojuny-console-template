/*
  @menu
  displayname = "Non-Steam apps";
  icon = "application-x-executable-symbolic";
  order = 30;
  description = "Vesktop, emulation and streaming, launchable from Big Picture";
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
    };
  };
}
