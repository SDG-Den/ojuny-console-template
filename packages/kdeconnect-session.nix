{ pkgs }:
pkgs.writeShellApplication {
  name = "ojuny-console-kdeconnect";
  runtimeInputs = [
    pkgs.coreutils
    pkgs.procps
    pkgs.gnused
    pkgs.kdePackages.kdeconnect-kde
  ];
  text = builtins.readFile ../scripts/ojuny-console-kdeconnect.sh;
}
