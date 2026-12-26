/*
  @menu
  displayname = "Phone connect";
  icon = "phone-symbolic";
  order = 40;
  description = "KDE Connect phone pairing, remote input and firewall ports";
  category = "04-Applications";
*/

{ self, ... }:
{
  flake.modules.nixos.console-kdeconnect = { ... }: {
    imports = [ self.modules.nixos.console-kdeconnect-backend ];

    config = {
      # @option widget = "switch"; label = "KDE Connect"; group = "Phone connect"; groupOrder = 10; order = 10; description = "Install the KDE Connect daemon and run remote input on the console display.";
      programs.kdeconnect.enable = true;

      # @option widget = "switch"; label = "Open firewall"; group = "Phone connect"; groupOrder = 10; order = 20; visibleWhen.path = "programs.kdeconnect.enable"; visibleWhen.equals = true; description = "Open UDP and TCP ports 1714 to 1764 for KDE Connect.";
      programs.kdeconnect.openFirewall = true;
    };
  };
}
