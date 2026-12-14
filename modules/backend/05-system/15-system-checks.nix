{ self, ... }:
{
  perSystem = { pkgs, ... }: {
    checks.console-config =
      let
        cfg = self.nixosConfigurations.ojuny.config;
      in
      pkgs.runCommand "check-console-config" { } ''
        test "${cfg.services.displayManager.defaultSession}" = "ojuny-console"
        test "${pkgs.lib.boolToString cfg.desktop.ojuny.console.enable}" = "true"
        test "${pkgs.lib.boolToString cfg.desktop.ojuny.console.autoLogin.enable}" = "true"
        touch $out
      '';
  };
}
