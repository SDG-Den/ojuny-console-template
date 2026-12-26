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
      coverArt = import ../../../packages/cover-art.nix { inherit pkgs; };
      flatpakShortcuts = import ../../../packages/flatpak-shortcuts.nix {
        inherit pkgs shortcut coverArt;
        flatpak = pkgs.flatpak;
        steam = config.programs.steam.package;
      };

      wrapper =
        app:
        if app.desktopControls then
          pkgs.writeShellScript "ojuny-console-app-${app.id}" ''
            unset WAYLAND_DISPLAY
            ${lib.escapeShellArg app.exe} "$@" &
            app_pid=$!
            ${gamepadDesktop}/bin/ojuny-console-gamepad-desktop --pid "$app_pid" --name ${lib.escapeShellArg app.name} --exe "$0" &
            gamepad_pid=$!
            trap 'kill "$gamepad_pid" "$app_pid" 2>/dev/null || true' EXIT
            wait "$app_pid"
            status=$?
            exit "$status"
          ''
        else
          pkgs.writeShellScript "ojuny-console-app-${app.id}" ''
            unset WAYLAND_DISPLAY
            exec ${lib.escapeShellArg app.exe} "$@"
          '';

      iconArgs = app: lib.concatMapStringsSep " " (name: "--icon-name ${lib.escapeShellArg name}") app.iconNames;

      shortcutService =
        app:
        let
          exe = wrapper app;
          iconOut = "$HOME/.local/share/ojuny-console/icons/app-${app.id}.png";
        in
        pkgs.writeShellApplication {
          name = "ojuny-console-app-shortcut-${app.id}";
          runtimeInputs = [ pkgs.coreutils ];
          text = ''
            icon_out="${iconOut}"
            ${coverArt}/bin/ojuny-console-cover-art \
              --name ${lib.escapeShellArg app.name} \
              --exe ${lib.escapeShellArg exe} \
              --icon-out "$icon_out" \
              ${iconArgs app} || true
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

      apps =
        lib.optional cfg.vesktop {
          id = "vesktop";
          name = "Vesktop";
          exe = "${pkgs.vesktop}/bin/vesktop";
          desktopControls = true;
          iconNames = [ "vesktop" ];
        }
        ++ lib.optional cfg.emulation {
          id = "retroarch";
          name = "RetroArch";
          exe = "${pkgs.retroarch}/bin/retroarch";
          desktopControls = false;
          iconNames = [
            "retroarch"
            "com.libretro.RetroArch"
          ];
        }
        ++ lib.optional cfg.streaming {
          id = "moonlight";
          name = "Moonlight";
          exe = "${pkgs.moonlight-qt}/bin/moonlight";
          desktopControls = false;
          iconNames = [
            "moonlight"
            "com.moonlight_stream.Moonlight"
          ];
        }
        ++ lib.optional cfg.osuLazer {
          id = "osu-lazer";
          name = "osu!lazer";
          exe = "${pkgs.osu-lazer-bin}/bin/osu!";
          desktopControls = false;
          iconNames = [
            "osu"
            "osu-lazer"
          ];
        }
        ++ lib.optional cfg.prismLauncher {
          id = "prismlauncher";
          name = "PrismLauncher";
          exe = "${pkgs.prismlauncher}/bin/prismlauncher";
          desktopControls = false;
          iconNames = [
            "org.prismlauncher.PrismLauncher"
            "prismlauncher"
          ];
        }
        ++ lib.optional cfg.flatpak {
          id = "bazaar";
          name = "Bazaar";
          exe = "${pkgs.bazaar}/bin/bazaar";
          desktopControls = true;
          iconNames = [
            "io.github.kolunmi.Bazaar"
            "bazaar"
          ];
        }
        ++ lib.optional (cfg.bluetooth && config.services.blueman.enable) {
          id = "bluetooth";
          name = "Bluetooth";
          exe = "${pkgs.blueman}/bin/blueman-manager";
          desktopControls = true;
          iconNames = [
            "blueman"
            "blueman-manager"
            "preferences-system-bluetooth"
            "bluetooth"
          ];
        }
        ++ lib.optional (
          cfg.kdeconnect
          && config.programs.kdeconnect.enable
          && config.programs.kdeconnect.package != null
        ) {
          id = "kdeconnect";
          name = "KDE Connect";
          exe = "${config.programs.kdeconnect.package}/bin/kdeconnect-app";
          desktopControls = true;
          iconNames = [
            "kdeconnect"
            "org.kde.kdeconnect"
          ];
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

        bluetooth = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Add the Blueman Bluetooth manager to Steam as a non-Steam game.";
        };

        kdeconnect = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Add the KDE Connect pairing app to Steam as a non-Steam game.";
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
                  ExecStart = "${shortcutService app}/bin/ojuny-console-app-shortcut-${app.id}";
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
