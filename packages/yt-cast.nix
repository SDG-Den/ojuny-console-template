{ pkgs, name ? "Ojuny Console", port ? 8099 }:
pkgs.writeShellApplication {
  name = "ojuny-console-yt-cast";
  runtimeInputs = [
    pkgs.python3
    pkgs.cacert
  ];
  text = ''
    export OJUNY_CAST_NAME=${pkgs.lib.escapeShellArg name}
    export OJUNY_YT_CAST_PORT=${toString port}
    export SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt
    exec python3 ${../scripts/ojuny-console-yt-cast.py} "$@"
  '';
}
