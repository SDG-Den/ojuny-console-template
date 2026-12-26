{ pkgs, name ? "Ojuny Console" }:
{
  check = pkgs.writeShellApplication {
    name = "ojuny-console-miracast-check";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.iw
    ];
    text = builtins.readFile ../scripts/ojuny-console-miracast-check.sh;
  };

  sinkctl = pkgs.writeShellApplication {
    name = "ojuny-console-miracast-sinkctl";
    runtimeInputs = [
      pkgs.miraclecast
      pkgs.python3
    ];
    text = ''
      export OJUNY_CAST_NAME=${pkgs.lib.escapeShellArg name}
      exec python3 ${../scripts/ojuny-console-miracast-sinkctl.py} "$@"
    '';
  };
}
