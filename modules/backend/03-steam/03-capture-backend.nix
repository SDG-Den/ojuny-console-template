{ ... }:
{
  flake.modules.nixos.console-capture-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.console.capture;

      primaryUserName =
        if config.ojuny.primaryUser != "" then config.ojuny.primaryUser else "user";

      primaryHome =
        let
          user = config.users.users.${primaryUserName};
        in
        if ((user.home or null) != null) then user.home else "/home/${primaryUserName}";

      outputDir =
        if cfg.outputDirectory == "" then
          "${primaryHome}/Videos/ojuny-console"
        else if lib.hasPrefix "/" cfg.outputDirectory then
          cfg.outputDirectory
        else
          "${primaryHome}/${cfg.outputDirectory}";

      replayFile = "${outputDir}/replay.mp4";

      saveReplay = pkgs.writeShellApplication {
        name = "ojuny-console-save-replay";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.libnotify
          pkgs.systemd
        ];
        text = ''
          output=${lib.escapeShellArg outputDir}
          file=${lib.escapeShellArg replayFile}

          mkdir -p "$output"
          systemctl --user kill --signal=SIGUSR1 --kill-whom=main ojuny-console-replay.service

          last=0
          for _ in $(seq 1 60); do
            size=$(stat -c%s "$file" 2>/dev/null || echo 0)
            if [ "$size" -gt 0 ] && [ "$size" = "$last" ]; then
              break
            fi
            last="$size"
            sleep 0.5
          done

          destination="$output/ojuny-replay-$(date +%Y-%m-%d_%H-%M-%S).mp4"
          cp --reflink=auto "$file" "$destination" 2>/dev/null || cp "$file" "$destination"
          notify-send "Ojuny console" "Replay saved to $destination" || true
        '';
      };

      screenshot = pkgs.writeShellApplication {
        name = "ojuny-console-screenshot";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.grim
        ];
        text = ''
          output=${lib.escapeShellArg outputDir}
          mkdir -p "$output"
          grim "$output/ojuny-screenshot-$(date +%Y-%m-%d_%H-%M-%S).png"
        '';
      };
    in
    {
      options.ojuny.console.capture = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run the gpu-screen-recorder replay buffer in the console session.";
        };

        replaySeconds = lib.mkOption {
          type = lib.types.ints.between 15 600;
          default = 60;
          description = "Seconds kept in the replay buffer.";
        };

        outputDirectory = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "Capture directory, relative to the primary user's home or absolute. Empty uses Videos/ojuny-console.";
        };
      };

      config = lib.mkIf (config.desktop.ojuny.console.enable && cfg.enable) {
        assertions = [
          {
            assertion = lib.meta.availableOn pkgs.stdenv.hostPlatform pkgs.gpu-screen-recorder;
            message = "The replay buffer needs gpu-screen-recorder, which is not available on this platform.";
          }
        ];

        environment.systemPackages = [
          saveReplay
          screenshot
          pkgs.wl-clipboard
        ];

        systemd.user.services.ojuny-console-replay = {
          description = "Ojuny console replay buffer";
          partOf = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          wantedBy = [ "graphical-session.target" ];
          serviceConfig = {
            ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p ${lib.escapeShellArg outputDir}";
            ExecStart = "${pkgs.gpu-screen-recorder}/bin/gpu-screen-recorder -w screen -k auto -f 60 -fm cfr -fallback-cpu-encoding yes -o ${lib.escapeShellArg replayFile} -r ${toString cfg.replaySeconds}";
            Restart = "on-failure";
            RestartSec = 5;
          };
        };
      };
    };
}
