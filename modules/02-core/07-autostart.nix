/*
  @menu
  displayname = "Startup";
  icon = "system-run-symbolic";
  order = 90;
  description = "Commands started inside the console session";
  category = "02-Core";
*/

{ self, ... }:
{
  flake.modules.nixos.console-autostart = { ... }: {
    imports = [ self.modules.nixos.console-autostart-backend ];

    config = {
      # @option widget = "list"; label = "Session commands"; group = "Console session"; itemLabel = "command"; addLabel = "Add command"; description = "Commands started as user services with the gamescope Steam Big Picture session. One command per entry.";
      ojuny.console.autostart.commands = [ ];
    };
  };
}
