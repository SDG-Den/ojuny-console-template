{ inputs, ... }:
{
  perSystem =
    {
      config,
      pkgs,
      ...
    }:
    let
      checkSrc = pkgs.runCommand "ojuny-check-src" { } ''
        mkdir -p $out
        cp ${../../scripts/check-template.py} $out/check-template.py
        cp ${../../scripts/flake_structure.py} $out/flake_structure.py
      '';

      checkTemplate = pkgs.writeShellApplication {
        name = "check-template";
        runtimeInputs = [
          pkgs.nix
          pkgs.python3
        ];
        text = ''
          export TEMPLATE_ROOT=${../..}
          exec python3 ${checkSrc}/check-template.py --root "$TEMPLATE_ROOT" "$@"
        '';
      };
    in
    {
      apps = {
        generate-hw = {
          type = "app";
          program = "${config.packages.generate-hw}/bin/generate-hw";
        };

        generate-user = {
          type = "app";
          program = "${config.packages.generate-user}/bin/generate-user";
        };

        create-new-system = {
          type = "app";
          program = "${config.packages.create-new-system}/bin/create-new-system";
        };

        prepare-repo = {
          type = "app";
          program = "${config.packages.prepare-repo}/bin/prepare-repo";
        };

        seed-home = {
          type = "app";
          program = "${config.packages.seed-home}/bin/seed-home";
        };

        regenerate-hardware = {
          type = "app";
          program = "${config.packages.regenerate-hardware}/bin/regenerate-hardware";
        };

        ojuny-bootorder = {
          type = "app";
          program = "${config.packages.ojuny-bootorder}/bin/ojuny-bootorder";
        };

        check = {
          type = "app";
          program = "${checkTemplate}/bin/check-template";
        };

        ci = {
          type = "app";
          program = "${
            pkgs.writeShellApplication {
              name = "ci";
              runtimeInputs = [ pkgs.nix ];
              text = ''
                exec nix flake check "$@"
              '';
            }
          }/bin/ci";
        };

        setup = {
          type = "app";
          program = "${
            pkgs.writeShellApplication {
              name = "setup";
              runtimeInputs = [
                pkgs.coreutils
                pkgs.git
                pkgs.gnugrep
                pkgs.gnused
                pkgs.mkpasswd
                pkgs.nix
                pkgs.nixos-facter
                pkgs.nixos-install-tools
                pkgs.nixos-option
                pkgs.nixos-rebuild
                pkgs.python3
                config.packages.generate-hw
                config.packages.generate-user
                config.packages.create-new-system
                config.packages.seed-home
              ];
              text = builtins.readFile ../../scripts/setup.sh;
            }
          }/bin/setup";
        };
      };
    };
}
