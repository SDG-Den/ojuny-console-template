{ ... }:
{
  flake.modules.nixos.console-kdeconnect-backend =
    { config, lib, pkgs, ... }:
    let
      kdeconnectSession = import ../../../packages/kdeconnect-session.nix { inherit pkgs; };
    in
    {
      config = lib.mkIf (config.desktop.ojuny.console.enable && config.programs.kdeconnect.enable) {
        services.dbus.enable = true;

        systemd.user.services.ojuny-kdeconnect = {
          description = "KDE Connect daemon on the gamescope Xwayland display";
          wantedBy = [ "default.target" ];
          serviceConfig = {
            Type = "simple";
            ExecStart = "${kdeconnectSession}/bin/ojuny-console-kdeconnect";
            Restart = "on-failure";
            RestartSec = 5;
          };
        };
      };
    };
}
