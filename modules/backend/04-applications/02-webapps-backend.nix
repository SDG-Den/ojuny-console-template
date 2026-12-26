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
      coverArt = import ../../../packages/cover-art.nix { inherit pkgs; };

      wrapper =
        id: app:
        pkgs.writeShellScript "ojuny-webapp-${id}" ''
          unset WAYLAND_DISPLAY
          ${pkgs.chromium}/bin/chromium --ozone-platform=x11 --start-fullscreen --app=${lib.escapeShellArg app.url} "$@" &
          app_pid=$!
          ${gamepadDesktop}/bin/ojuny-console-gamepad-desktop --pid "$app_pid" --name ${lib.escapeShellArg app.name} --exe "$0" &
          gamepad_pid=$!
          trap 'kill "$gamepad_pid" "$app_pid" 2>/dev/null || true' EXIT
          wait "$app_pid"
          status=$?
          exit "$status"
        '';

      shortcutService =
        id: app:
        let
          exe = wrapper id app;
          iconOut = "$HOME/.local/share/ojuny-console/icons/webapp-${id}.png";
          iconArgs = lib.optionalString (app.icon != null) "--icon ${lib.escapeShellArg (toString app.icon)}";
        in
        pkgs.writeShellApplication {
          name = "ojuny-console-webapp-shortcut-${id}";
          runtimeInputs = [ pkgs.coreutils ];
          text = ''
            icon_out="${iconOut}"
            ${coverArt}/bin/ojuny-console-cover-art \
              --name ${lib.escapeShellArg app.name} \
              --exe ${lib.escapeShellArg exe} \
              --icon-out "$icon_out" \
              ${iconArgs} || true
            if [ -f "$icon_out" ]; then
              exec ${shortcut}/bin/ojuny-console-shortcut \
                --name ${lib.escapeShellArg app.name} \
                --exe ${lib.escapeShellArg exe} \
                --icon "$icon_out"
            fi
            exec ${shortcut}/bin/ojuny-console-shortcut \
              --name ${lib.escapeShellArg app.name} \
              --exe ${lib.escapeShellArg exe}
          '';
        };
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
              ExecStart = "${shortcutService id app}/bin/ojuny-console-webapp-shortcut-${id}";
            };
          }
        ) enabled;
      };
    };
}
