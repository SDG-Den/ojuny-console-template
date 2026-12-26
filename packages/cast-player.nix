{ pkgs }:
pkgs.writeShellApplication {
  name = "ojuny-console-cast-player";
  runtimeInputs = [
    pkgs.python3
    pkgs.mpv
    pkgs.yt-dlp
  ];
  text = ''
    export OJUNY_MPV_COMMAND=${pkgs.lib.escapeShellArg "${pkgs.mpv}/bin/mpv"}
    export OJUNY_YT_DLP_COMMAND=${pkgs.lib.escapeShellArg "${pkgs.yt-dlp}/bin/yt-dlp"}
    exec python3 ${../scripts/ojuny-console-cast-player.py} "$@"
  '';
}
