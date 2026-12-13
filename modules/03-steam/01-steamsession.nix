/*
  @menu
  displayname = "Console";
  icon = "applications-games-symbolic";
  order = 10;
  description = "Default session, auto-login, recovery and the desktop target";
  category = "03-Steam";
*/

{ self, inputs, ... }:
{
  flake.modules.nixos.console-session =
    { config, lib, ... }:
    {
      imports = [
        inputs.ojuny-desktop.nixosModules.default
        inputs.ojuny-console-desktop.nixosModules.default
        self.modules.nixos.console-session-backend
      ];

      options.ojuny.console.autoLoginUser = lib.mkOption {
        type = lib.types.str;
        default = "";
        description = "Console auto-login account. Empty uses ojuny.primaryUser.";
      };

      config = {
        desktop.ojuny.enable = true;

        # @option widget = "switch"; label = "Console session"; group = "Session"; groupOrder = 10; order = 10; description = "Boot into the gamescope Steam Big Picture session instead of the desktop session.";
        desktop.ojuny.console.enable = true;

        # @option widget = "text"; label = "Desktop session"; group = "Session"; groupOrder = 10; order = 20; description = "Session id of the desktop target. The ojuny-desktop layer provides ojuny.";
        desktop.ojuny.console.desktopSession = "ojuny";

        # @option widget = "text"; label = "Recovery command"; group = "Recovery"; groupOrder = 20; order = 10; advanced = true; description = "Command run when gamescope or Steam exits non-zero. Empty returns to the greeter.";
        desktop.ojuny.console.session.recoveryCommand = "";

        # @option widget = "switch"; label = "Auto-login"; group = "Login"; groupOrder = 30; order = 10; description = "Log in to the console session without the greeter. Disable to restore the greeter and session picker.";
        desktop.ojuny.console.autoLogin.enable = true;

        # @option widget = "text"; label = "Auto-login account"; group = "Login"; groupOrder = 30; order = 20; visibleWhen.path = "desktop.ojuny.console.autoLogin.enable"; visibleWhen.equals = true; description = "Empty uses the primary account from the Users page.";
        ojuny.console.autoLoginUser = "";

        # @option widget = "switch"; label = "Console settings"; group = "Settings"; groupOrder = 40; order = 10; description = "Install the controller-first settings frontend and its non-Steam shortcut in Big Picture.";
        desktop.ojuny.console.settings.enable = true;

        # @option widget = "switch"; label = "Millennium theme"; group = "Theme"; groupOrder = 50; order = 10; description = "Use the Millennium Steam wrapper and the generated Big Picture theme. Disable if a Steam update breaks the theme.";
        desktop.ojuny.console.millennium.enable = false;
      };
    };
}
