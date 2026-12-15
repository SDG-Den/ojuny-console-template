{ lib, pkgs, steam, steamArgs }:
let
  statusFile = "\${XDG_RUNTIME_DIR:-/tmp}/ojuny-console-session-status";

  steamLauncher = pkgs.writeShellApplication {
    name = "ojuny-console-vm-steam";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.sway
      pkgs.sway-unwrapped
    ];
    text = ''
      status_file="${statusFile}"
      set +e
      ${steam}/bin/steam ${lib.escapeShellArgs steamArgs}
      status=$?
      printf '%s\n' "$status" > "$status_file"
      swaymsg exit || true
      exit "$status"
    '';
  };

  swayConfig = pkgs.writeText "ojuny-console-vm-sway.conf" ''
    output * bg #000000 solid_color
    default_border none
    default_floating_border none
    gaps inner 0
    gaps outer 0
    exec ${steamLauncher}/bin/ojuny-console-vm-steam
  '';

  session = pkgs.writeShellApplication {
    name = "ojuny-console-vm-gamescope";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.sway
      pkgs.sway-unwrapped
    ];
    text = ''
      status_file="${statusFile}"
      rm -f "$status_file"
      set +e
      sway --unsupported-gpu -c ${swayConfig}
      status=1
      if [ -r "$status_file" ]; then
        status=$(cat "$status_file")
      fi
      set -e
      exit "$status"
    '';
  };

  ctl = pkgs.writeShellApplication {
    name = "gamescopectl";
    text = ''
      exit 0
    '';
  };
in
pkgs.runCommand "ojuny-console-vm-gamescope" { } ''
  mkdir -p "$out/bin"
  ln -s ${session}/bin/ojuny-console-vm-gamescope "$out/bin/gamescope"
  ln -s ${ctl}/bin/gamescopectl "$out/bin/gamescopectl"
''
