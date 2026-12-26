{ inputs, ... }:
{
  flake.modules.nixos.console-casting-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.console.casting;
      enabled = config.desktop.ojuny.console.enable && cfg.enable;
      friendlyName =
        if cfg.name != "" then
          cfg.name
        else if config.networking.hostName != "" then
          config.networking.hostName
        else
          "ojuny-console";

      shortcut = inputs.ojuny-console-desktop.packages.${pkgs.stdenv.hostPlatform.system}.ojuny-console-shortcut;
      castPlayer = import ../../../packages/cast-player.nix { inherit pkgs; };
      castManager = import ../../../packages/cast-manager.nix {
        inherit pkgs;
        steam = config.programs.steam.package;
        player = castPlayer;
      };
      ytCast = import ../../../packages/yt-cast.nix {
        inherit pkgs;
        name = friendlyName;
        port = 8099;
      };

      uxplayReceiver = import ../../../packages/uxplay.nix {
        inherit pkgs;
        name = friendlyName;
        port = 7000;
      };

      miracast = import ../../../packages/miracast.nix {
        inherit pkgs;
        name = friendlyName;
      };

      shairportConfig = (pkgs.formats.libconfig { }).generate "shairport-sync.conf" {
        general = {
          name = friendlyName;
          output_backend = "pipewire";
        };
      };
    in
    {
      options.ojuny.console.casting = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Enable the always-on casting receiver services in the console session.";
        };

        name = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "Friendly name advertised to senders. Empty uses the hostname.";
        };

        airplay = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run UxPlay for AirPlay video, audio and iOS YouTube HLS.";
        };

        youtubeDial = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run the DIAL and YouTube Lounge receiver for the Android YouTube app.";
        };

        spotify = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run librespot for Spotify Connect.";
        };

        airplayAudio = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run shairport-sync for AirPlay audio.";
        };

        miracast = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run miraclecast for Miracast screen mirroring.";
        };

        miracastInterface = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "Wireless interface used by miracle-wifid for Wi-Fi Direct.";
        };
      };

      config = lib.mkIf enabled {
        assertions = [
          {
            assertion = !cfg.miracast || cfg.miracastInterface != "";
            message = "ojuny.console.casting.miracastInterface must be set when Miracast is enabled.";
          }
        ];

        services.avahi = {
          enable = true;
          openFirewall = true;
          settings.publish = {
            "disable-publishing" = false;
            "disable-user-service-publishing" = false;
            "publish-addresses" = true;
          };
        };

        networking.firewall.allowedTCPPorts =
          lib.optionals cfg.airplay [
            7000
            7001
            7002
          ]
          ++ lib.optionals cfg.airplayAudio [ 5000 ]
          ++ lib.optionals cfg.youtubeDial [ 8099 ]
          ++ lib.optionals cfg.spotify [ 4070 ];

        networking.firewall.allowedUDPPorts =
          lib.optionals cfg.airplay [
            7000
            7001
            7002
          ]
          ++ lib.optionals cfg.airplayAudio (lib.range 6001 6011)
          ++ lib.optionals cfg.youtubeDial [ 1900 ];

        networking.networkmanager.unmanaged = lib.optionals cfg.miracast [
          "interface-name:${cfg.miracastInterface}"
        ];

        environment.systemPackages =
          lib.optionals cfg.airplay [ pkgs.uxplay ]
          ++ lib.optionals cfg.spotify [ pkgs.librespot ]
          ++ lib.optionals cfg.airplayAudio [ pkgs.shairport-sync ]
          ++ lib.optionals cfg.miracast [ pkgs.miraclecast ]
          ++ lib.optionals (cfg.airplay || cfg.youtubeDial || cfg.miracast) [ castManager ]
          ++ lib.optionals cfg.youtubeDial [
            castPlayer
            ytCast
          ];

        systemd.user.services =
          lib.optionalAttrs (cfg.airplay || cfg.youtubeDial || cfg.miracast) {
            ojuny-console-cast-manager = {
              description = "Ojuny console cast receiver manager";
              partOf = [ "graphical-session.target" ];
              after = [ "graphical-session.target" ];
              wantedBy = [ "graphical-session.target" ];
              serviceConfig = {
                ExecStart = "${castManager}/bin/ojuny-console-cast-manager";
                Restart = "on-failure";
                RestartSec = 2;
              };
            };
          }
          // lib.optionalAttrs cfg.airplay {
            ojuny-console-uxplay = {
              description = "Ojuny console AirPlay receiver";
              partOf = [ "graphical-session.target" ];
              after = [ "graphical-session.target" ];
              wantedBy = [ "graphical-session.target" ];
              serviceConfig = {
                ExecStart = "${uxplayReceiver}/bin/ojuny-console-uxplay";
                Restart = "on-failure";
                RestartSec = 3;
              };
            };
          }
          // lib.optionalAttrs cfg.airplayAudio {
            ojuny-console-shairport-sync = {
              description = "Ojuny console AirPlay audio receiver";
              partOf = [ "graphical-session.target" ];
              after = [ "graphical-session.target" ];
              wantedBy = [ "graphical-session.target" ];
              serviceConfig = {
                ExecStart = "${lib.getExe pkgs.shairport-sync} -c ${shairportConfig}";
                Restart = "on-failure";
                RestartSec = 3;
              };
            };
          }
          // lib.optionalAttrs cfg.spotify {
            ojuny-console-librespot = {
              description = "Ojuny console Spotify Connect receiver";
              partOf = [ "graphical-session.target" ];
              after = [ "graphical-session.target" ];
              wantedBy = [ "graphical-session.target" ];
              serviceConfig = {
                ExecStart = "${lib.getExe pkgs.librespot} --name ${lib.escapeShellArg friendlyName} --backend pulseaudio";
                Restart = "on-failure";
                RestartSec = 3;
              };
            };
          }
          // lib.optionalAttrs cfg.youtubeDial {
            ojuny-console-cast-shortcut-youtube = {
              description = "Add the Ojuny Cast Player to Steam";
              wantedBy = [ "default.target" ];
              before = [ "graphical-session.target" ];
              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
                ExecStart = "${shortcut}/bin/ojuny-console-shortcut --name ${lib.escapeShellArg "Ojuny Cast Player"} --exe ${castPlayer}/bin/ojuny-console-cast-player";
              };
            };
            ojuny-console-yt-cast = {
              description = "Ojuny console YouTube DIAL receiver";
              partOf = [ "graphical-session.target" ];
              after = [ "graphical-session.target" ];
              wantedBy = [ "graphical-session.target" ];
              serviceConfig = {
                ExecStart = "${ytCast}/bin/ojuny-console-yt-cast";
                Restart = "on-failure";
                RestartSec = 3;
              };
            };
          };

        systemd.services.miracle-wifid = lib.mkIf cfg.miracast {
          description = "Miraclecast Wi-Fi Display daemon";
          after = [ "network.target" "dbus.service" ];
          wantedBy = [ "multi-user.target" ];
          serviceConfig = {
            ExecStartPre = "${miracast.check}/bin/ojuny-console-miracast-check ${lib.escapeShellArg cfg.miracastInterface}";
            ExecStart = "${pkgs.miraclecast}/bin/miracle-wifid --interface ${lib.escapeShellArg cfg.miracastInterface}";
            Restart = "on-failure";
            RestartSec = 3;
          };
        };

        systemd.services.ojuny-console-miracast-sinkctl = lib.mkIf cfg.miracast {
          description = "Ojuny console Miracast sink control";
          after = [ "miracle-wifid.service" "dbus.service" ];
          wants = [ "miracle-wifid.service" ];
          wantedBy = [ "multi-user.target" ];
          environment = {
            OJUNY_MIRACAST_INTERFACE = cfg.miracastInterface;
          };
          serviceConfig = {
            ExecStartPre = "${miracast.check}/bin/ojuny-console-miracast-check ${lib.escapeShellArg cfg.miracastInterface}";
            ExecStart = "${miracast.sinkctl}/bin/ojuny-console-miracast-sinkctl";
            Restart = "on-failure";
            RestartSec = 5;
          };
        };
      };
    };
}
