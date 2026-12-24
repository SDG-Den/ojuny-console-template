{ pkgs, shortcut, flatpak, steam, coverArt }:
pkgs.writeShellApplication {
  name = "ojuny-console-flatpak-shortcuts";
  runtimeInputs = [
    pkgs.python3
    pkgs.procps
  ];
  text = ''
    export OJUNY_FLATPAK_COMMAND=${pkgs.lib.escapeShellArg "${flatpak}/bin/flatpak"}
    export OJUNY_SHORTCUT_COMMAND=${pkgs.lib.escapeShellArg "${shortcut}/bin/ojuny-console-shortcut"}
    export OJUNY_STEAM_COMMAND=${pkgs.lib.escapeShellArg "${steam}/bin/steam"}
    export OJUNY_COVER_ART_COMMAND=${pkgs.lib.escapeShellArg "${coverArt}/bin/ojuny-console-cover-art"}
    exec python3 ${../scripts/ojuny-console-flatpak-shortcuts.sh} "$@"
  '';
}
