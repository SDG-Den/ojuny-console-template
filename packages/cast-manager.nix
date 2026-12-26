{ pkgs, steam, player, shortcutName ? "Ojuny Cast Player" }:
pkgs.writeShellApplication {
  name = "ojuny-console-cast-manager";
  runtimeInputs = [
    pkgs.python3
    pkgs.coreutils
    pkgs.iproute2
    pkgs.xdotool
    pkgs.procps
  ];
  text = ''
    export OJUNY_STEAM_COMMAND=${pkgs.lib.escapeShellArg "${steam}/bin/steam"}
    export OJUNY_STEAM_SHORTCUT_NAME=${pkgs.lib.escapeShellArg shortcutName}
    export OJUNY_CAST_PLAYER_EXE=${pkgs.lib.escapeShellArg "${player}/bin/ojuny-console-cast-player"}
    exec python3 ${../scripts/ojuny-console-cast-manager.py} "$@"
  '';
}
