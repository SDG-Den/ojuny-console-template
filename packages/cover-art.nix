{ pkgs }:
pkgs.writeShellApplication {
  name = "ojuny-console-cover-art";
  runtimeInputs = [
    (pkgs.python3.withPackages (packages: [ packages.pillow ]))
    pkgs.librsvg
  ];
  text = ''
    export OJUNY_COVER_FONT=${pkgs.lib.escapeShellArg "${pkgs.dejavu_fonts}/share/fonts/truetype/DejaVuSans-Bold.ttf"}
    export OJUNY_COVER_FONT_DIR=${pkgs.lib.escapeShellArg "${pkgs.dejavu_fonts}/share/fonts/truetype"}
    exec python3 ${../scripts/ojuny-console-cover-art.py} "$@"
  '';
}
