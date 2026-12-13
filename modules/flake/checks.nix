{ ... }:
{
  perSystem = { pkgs, ... }: {
    checks.template =
      pkgs.runCommand "check-template-static"
        {
          nativeBuildInputs = [ pkgs.python3 ];
        }
        ''
          python3 ${../../scripts/check-template.py} --root ${../..} --static
          touch $out
        '';
  };
}
