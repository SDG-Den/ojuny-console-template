{ self, inputs, ... }:
{
  flake.modules.nixos.console-session-backend =
    { config, lib, pkgs, ... }:
    let
      primaryUserName =
        if config.ojuny.primaryUser != "" then config.ojuny.primaryUser else "user";

      primaryHome =
        let
          user = config.users.users.${primaryUserName};
        in
        if ((user.home or null) != null) then user.home else "/home/${primaryUserName}";

      repoPath =
        if lib.hasPrefix "/" config.ojuny.repoPath then
          config.ojuny.repoPath
        else
          "${primaryHome}/${config.ojuny.repoPath}";

      rendered = (import "${inputs.ojuny-desktop}/lib/mk-config.nix" { inherit lib; })
        .mkConfig { dux = config.desktop.ojuny.dux; };

      greeterConfig = pkgs.runCommand "ojuny-console-greeter-config" { } ''
        mkdir -p "$out"
        cp ${pkgs.writeText "settings.json" rendered.duxJson} "$out/settings.json"
        cp ${pkgs.writeText "session.json" rendered.duxSessionJson} "$out/session.json"
      '';
    in
    {
      imports = [ inputs.dux-greeter.nixosModules.default ];

      config = {
        programs.dms-greeter = {
          enable = true;
          compositor = {
            name = "sway";
            package = pkgs.sway;
          };
          configFiles = [
            "${greeterConfig}/settings.json"
            "${greeterConfig}/session.json"
          ];
        };

        services.displayManager.defaultSession = lib.mkIf config.desktop.ojuny.console.enable
          config.desktop.ojuny.console.session.name;

        desktop.ojuny.console.autoLogin.user = lib.mkIf config.desktop.ojuny.console.autoLogin.enable (
          if config.ojuny.console.autoLoginUser != "" then
            config.ojuny.console.autoLoginUser
          else
            primaryUserName
        );

        desktop.ojuny.console.settings.root = lib.mkDefault repoPath;
        desktop.ojuny.console.shortcut.enable = lib.mkDefault true;
      };
    };
}
