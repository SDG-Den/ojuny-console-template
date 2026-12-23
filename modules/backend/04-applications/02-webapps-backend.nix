{ inputs, ... }:
{
  flake.modules.nixos.applications-webapps-backend =
    { config, lib, pkgs, ... }:
    let
      primaryUserName =
        if config.ojuny.primaryUser != "" then config.ojuny.primaryUser else "user";

      apps = config.home-manager.users.${primaryUserName}.ojuny.webapps or { };
      enabled = lib.filterAttrs (_: app: app.enable) apps;

      shortcut = inputs.ojuny-console-desktop.packages.${pkgs.stdenv.hostPlatform.system}.ojuny-console-shortcut;
      gamepadDesktop = import ../../../packages/gamepad-desktop.nix {
        inherit pkgs;
        steam = config.programs.steam.package;
      };

      wrapper =
        id: app:
        pkgs.writeShellScript "ojuny-webapp-${id}" ''
          unset WAYLAND_DISPLAY
          ${gamepadDesktop}/bin/ojuny-console-gamepad-desktop &
          gamepad_pid=$!
          trap 'kill "$gamepad_pid" 2>/dev/null || true' EXIT
          ${pkgs.chromium}/bin/chromium --ozone-platform=x11 --start-fullscreen --app=${lib.escapeShellArg app.url} "$@"
        '';
    in
    {
      config = lib.mkIf config.desktop.ojuny.console.enable {
        systemd.user.services = lib.mapAttrs' (
          id: app:
          lib.nameValuePair "ojuny-console-webapp-${id}" {
            description = "Add ${app.name} to Steam";
            wantedBy = [ "default.target" ];
            before = [ "graphical-session.target" ];
            serviceConfig = {
              Type = "oneshot";
              RemainAfterExit = true;
              ExecStart = "${shortcut}/bin/ojuny-console-shortcut --name ${lib.escapeShellArg app.name} --exe ${lib.escapeShellArg (wrapper id app)}";
            };
          }
        ) enabled;
      };
    };
}
