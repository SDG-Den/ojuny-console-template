{ inputs, ... }:
{
  flake.modules.nixos.console-nonsteam-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.console.nonSteam;
      shortcut = inputs.ojuny-console-desktop.packages.${pkgs.stdenv.hostPlatform.system}.ojuny-console-shortcut;
      gamepadDesktop = import ../../../packages/gamepad-desktop.nix {
        inherit pkgs;
        steam = config.programs.steam.package;
      };

      wrapper =
        app:
        if app.desktopControls then
          pkgs.writeShellScript "ojuny-console-app-${app.id}" ''
            unset WAYLAND_DISPLAY
            ${gamepadDesktop}/bin/ojuny-console-gamepad-desktop &
            gamepad_pid=$!
            trap 'kill "$gamepad_pid" 2>/dev/null || true' EXIT
            ${lib.escapeShellArg app.exe} "$@"
          ''
        else
          pkgs.writeShellScript "ojuny-console-app-${app.id}" ''
            unset WAYLAND_DISPLAY
            exec ${lib.escapeShellArg app.exe} "$@"
          '';

      apps =
        lib.optional cfg.vesktop {
          id = "vesktop";
          name = "Vesktop";
          exe = "${pkgs.vesktop}/bin/vesktop";
          desktopControls = true;
        }
        ++ lib.optional cfg.emulation {
          id = "retroarch";
          name = "RetroArch";
          exe = "${pkgs.retroarch}/bin/retroarch";
          desktopControls = false;
        }
        ++ lib.optional cfg.streaming {
          id = "moonlight";
          name = "Moonlight";
          exe = "${pkgs.moonlight-qt}/bin/moonlight";
          desktopControls = false;
        };
    in
    {
      options.ojuny.console.nonSteam = {
        vesktop = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Install Vesktop and add a Steam shortcut.";
        };

        emulation = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Install RetroArch and add a Steam shortcut.";
        };

        streaming = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Install Moonlight and add a Steam shortcut.";
        };
      };

      config = lib.mkIf config.desktop.ojuny.console.enable {
        environment.systemPackages =
          lib.optional cfg.vesktop pkgs.vesktop
          ++ lib.optional cfg.emulation pkgs.retroarch
          ++ lib.optional cfg.streaming pkgs.moonlight-qt;

        systemd.user.services = lib.listToAttrs (
          map (app: {
            name = "ojuny-console-shortcut-${app.id}";
            value = {
              description = "Add ${app.name} to Steam";
              wantedBy = [ "default.target" ];
              before = [ "graphical-session.target" ];
              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
                ExecStart = "${shortcut}/bin/ojuny-console-shortcut --name ${lib.escapeShellArg app.name} --exe ${lib.escapeShellArg (wrapper app)}";
              };
            };
          }) apps
        );
      };
    };
}
