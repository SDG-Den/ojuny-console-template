{ ... }:
{
  perSystem = { pkgs, ... }: {
    checks.template =
      let
        checkSrc = pkgs.runCommand "check-template-src" { } ''
          mkdir -p $out
          cp ${../../scripts/check-template.py} $out/check-template.py
          cp ${../../scripts/flake_structure.py} $out/flake_structure.py
        '';
      in
      pkgs.runCommand "check-template-static"
        {
          nativeBuildInputs = [ pkgs.python3 ];
        }
        ''
          python3 ${checkSrc}/check-template.py --root ${../..} --static
          touch $out
        '';

    checks.module-tree-current =
      pkgs.runCommand "check-module-tree"
        {
          nativeBuildInputs = [ pkgs.diffutils ];
        }
        ''
          cp -r ${../..} work
          chmod -R u+w work
          cd work
          sh scripts/gen-module-tree.sh
          diff -u ${../..}/docs/module-tree.md docs/module-tree.md
          touch $out
        '';
  };
}
