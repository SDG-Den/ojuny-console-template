{ pkgs, name ? "Ojuny Console", port ? 7000 }:
pkgs.writeShellApplication {
  name = "ojuny-console-uxplay";
  runtimeInputs = [
    pkgs.bash
    pkgs.coreutils
    pkgs.gnused
    pkgs.procps
    pkgs.uxplay
  ];
  text = ''
    export OJUNY_CAST_NAME=${pkgs.lib.escapeShellArg name}
    export OJUNY_UPLAY_PORT=${toString port}
    exec ${pkgs.bash}/bin/bash ${../scripts/ojuny-console-uxplay.sh} "$@"
  '';
}
