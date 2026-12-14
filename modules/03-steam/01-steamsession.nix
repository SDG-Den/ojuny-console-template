/*
  @menu
  displayname = "Console";
  icon = "applications-games-symbolic";
  order = 10;
  description = "Auto-login, recovery and the Millennium theme. The console session is always enabled.";
  category = "03-Steam";
*/

{ self, ... }:
{
  flake.modules.nixos.console-session =
    { config, lib, ... }:
    {
      imports = [
        self.modules.nixos.console-session-backend
      ];

      options.ojuny.console.autoLoginUser = lib.mkOption {
        type = lib.types.str;
        default = "";
        description = "Console auto-login account. Empty uses ojuny.primaryUser.";
      };

      config = {
        desktop.ojuny.console.enable = true;

        # @option widget = "text"; label = "Recovery command"; group = "Recovery"; groupOrder = 20; order = 10; advanced = true; description = "Command run when gamescope or Steam exits non-zero. Empty returns to the greeter.";
        desktop.ojuny.console.session.recoveryCommand = "";

        # @option widget = "switch"; label = "Auto-login"; group = "Login"; groupOrder = 30; order = 10; description = "Log in to the console session without the greeter. Disable to restore the greeter.";
        desktop.ojuny.console.autoLogin.enable = true;

        # @option widget = "text"; label = "Auto-login account"; group = "Login"; groupOrder = 30; order = 20; visibleWhen.path = "desktop.ojuny.console.autoLogin.enable"; visibleWhen.equals = true; description = "Empty uses the primary account from the Users page.";
        ojuny.console.autoLoginUser = "";

        # @option widget = "switch"; label = "Millennium theme"; group = "Theme"; groupOrder = 50; order = 10; description = "Use the Millennium Steam wrapper and the generated Big Picture theme. Disable if a Steam update breaks the theme.";
        desktop.ojuny.console.millennium.enable = false;
      };
    };
}
