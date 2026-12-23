{ pkgs, steam }:
pkgs.writeShellApplication {
  name = "ojuny-console-gamepad-desktop";
  runtimeInputs = [ (pkgs.python3.withPackages (packages: [ packages.evdev ])) ];
  text = ''
    export OJUNY_STEAM_COMMAND=${pkgs.lib.escapeShellArg "${steam}/bin/steam"}
    exec python3 ${../scripts/ojuny-console-gamepad-desktop.py} "$@"
  '';
}
