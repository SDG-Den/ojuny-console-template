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
      flatpakShortcuts = import ../../../packages/flatpak-shortcuts.nix {
        inherit pkgs shortcut;
        flatpak = pkgs.flatpak;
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
        }
        ++ lib.optional cfg.osuLazer {
          id = "osu-lazer";
          name = "osu!lazer";
          exe = "${pkgs.osu-lazer-bin}/bin/osu!";
          desktopControls = true;
        }
        ++ lib.optional cfg.prismLauncher {
          id = "prismlauncher";
          name = "PrismLauncher";
          exe = "${pkgs.prismlauncher}/bin/prismlauncher";
          desktopControls = true;
        }
        ++ lib.optional cfg.flatpak {
          id = "bazaar";
          name = "Bazaar";
          exe = "${pkgs.bazaar}/bin/bazaar";
          desktopControls = true;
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

        osuLazer = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Install osu!lazer and add a Steam shortcut.";
        };

        prismLauncher = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Install PrismLauncher and add a Steam shortcut.";
        };

        flatpak = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable Flatpak, install Bazaar and add Bazaar and installed Flatpaks to Steam.";
        };
      };

      config = lib.mkIf config.desktop.ojuny.console.enable {
        services.flatpak.enable = lib.mkIf cfg.flatpak true;
        xdg.portal.enable = lib.mkIf cfg.flatpak true;
        xdg.portal.extraPortals = lib.mkIf cfg.flatpak [ pkgs.xdg-desktop-portal-gtk ];
        xdg.portal.config.common.default = lib.mkIf cfg.flatpak "gtk";

        environment.systemPackages =
          lib.optional cfg.vesktop pkgs.vesktop
          ++ lib.optional cfg.emulation pkgs.retroarch
          ++ lib.optional cfg.streaming pkgs.moonlight-qt
          ++ lib.optional cfg.osuLazer pkgs.osu-lazer-bin
          ++ lib.optional cfg.prismLauncher pkgs.prismlauncher
          ++ lib.optionals cfg.flatpak [
            pkgs.bazaar
            pkgs.flatpak
          ];

        systemd.user.services =
          lib.listToAttrs (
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
          )
          // lib.optionalAttrs cfg.flatpak {
            ojuny-console-flatpak-shortcuts = {
              description = "Add installed Flatpaks to Steam";
              wantedBy = [ "default.target" ];
              serviceConfig = {
                Type = "simple";
                ExecStart = "${flatpakShortcuts}/bin/ojuny-console-flatpak-shortcuts";
                Restart = "on-failure";
                RestartSec = 2;
              };
            };
          };
      };
    };
}
