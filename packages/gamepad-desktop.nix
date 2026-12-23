{ pkgs }:
pkgs.writeShellApplication {
  name = "ojuny-console-gamepad-desktop";
  runtimeInputs = [ (pkgs.python3.withPackages (packages: [ packages.evdev ])) ];
  text = ''
    exec python3 ${../scripts/ojuny-console-gamepad-desktop.py} "$@"
  '';
}
