{ ... }:
{
  flake.modules.nixos.console-session-backend =
    { config, lib, pkgs, ... }:
    let
      primaryUserName =
        if config.ojuny.primaryUser != "" then config.ojuny.primaryUser else "user";
      virtualSteamArgs =
        lib.filter (arg: !(lib.elem arg [ "-steamos" "-pipewire-dmabuf" ]))
          config.desktop.ojuny.console.session.steamArgs
        ++ config.desktop.ojuny.console.steam.extraArgs;
      vmGamescope = pkgs.callPackage ../../../packages/console-vm-gamescope.nix {
        steam = config.programs.steam.package;
        steamArgs = virtualSteamArgs;
      };
    in
    {
      config = {
        services.displayManager.defaultSession = config.desktop.ojuny.console.session.name;

        programs.gamescope.package = lib.mkIf config.ojuny.hardware.virtualized vmGamescope;

        desktop.ojuny.console.autoLogin.user = lib.mkIf config.desktop.ojuny.console.autoLogin.enable (
          if config.ojuny.console.autoLoginUser != "" then
            config.ojuny.console.autoLoginUser
          else
            primaryUserName
        );
      };
    };
}
