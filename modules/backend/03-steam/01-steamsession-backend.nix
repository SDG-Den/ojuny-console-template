{ ... }:
{
  flake.modules.nixos.console-session-backend =
    { config, lib, ... }:
    let
      primaryUserName =
        if config.ojuny.primaryUser != "" then config.ojuny.primaryUser else "user";
    in
    {
      config = {
        services.displayManager.defaultSession = config.desktop.ojuny.console.session.name;

        desktop.ojuny.console.autoLogin.user = lib.mkIf config.desktop.ojuny.console.autoLogin.enable (
          if config.ojuny.console.autoLoginUser != "" then
            config.ojuny.console.autoLoginUser
          else
            primaryUserName
        );
      };
    };
}
