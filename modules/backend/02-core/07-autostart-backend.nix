{ ... }:
{
  flake.modules.nixos.console-autostart-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.console.autostart;
    in
    {
      options.ojuny.console.autostart.commands = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Commands started with the console session.";
      };

      config = lib.mkIf (config.desktop.ojuny.console.enable && cfg.commands != [ ]) {
        systemd.user.services = lib.listToAttrs (
          lib.imap0
            (
              index: command:
              let
                name = "ojuny-console-autostart-${toString index}";
              in
              {
                inherit name;
                value = {
                  description = "Ojuny console autostart ${toString index}";
                  partOf = [ "graphical-session.target" ];
                  after = [ "graphical-session.target" ];
                  wantedBy = [ "graphical-session.target" ];
                  serviceConfig = {
                    Type = "simple";
                    ExecStart = "${pkgs.writeShellScript name command}";
                    Restart = "on-failure";
                    RestartSec = 5;
                  };
                };
              }
            )
            cfg.commands
        );
      };
    };
}
