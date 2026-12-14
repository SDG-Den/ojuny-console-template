{ inputs, ... }:
{
  perSystem = { pkgs, system, ... }: {
    packages = {
      generate-hw = pkgs.writeShellApplication {
        name = "generate-hw";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.gnugrep
          pkgs.gnused
          pkgs.nixos-facter
          pkgs.nixos-install-tools
          pkgs.python3
          pkgs.sudo
          pkgs.util-linux
        ];
        text = builtins.readFile ../../scripts/generate-hw.sh;
      };

      generate-user = pkgs.writeShellApplication {
        name = "generate-user";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.mkpasswd
          pkgs.python3
        ];
        text = builtins.readFile ../../scripts/generate-user.sh;
      };

      create-new-system = pkgs.writeShellApplication {
        name = "create-new-system";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.python3
        ];
        text = builtins.readFile ../../scripts/create-new-system.sh;
      };

      prepare-repo = pkgs.writeShellApplication {
        name = "prepare-repo";
        runtimeInputs = [ pkgs.python3 ];
        text = ''
          export PYTHONPATH=${../../scripts}''${PYTHONPATH:+:$PYTHONPATH}
          exec python3 ${../../scripts}/prepare-repo.py "$@"
        '';
      };

      regenerate-hardware = pkgs.writeShellApplication {
        name = "regenerate-hardware";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.gnugrep
          pkgs.gnused
          pkgs.nixos-facter
          pkgs.nixos-install-tools
          pkgs.python3
          pkgs.util-linux
        ];
        text = ''
          export PYTHONPATH=${../../scripts}''${PYTHONPATH:+:$PYTHONPATH}
          exec python3 ${../../scripts}/regenerate-hardware.py "$@"
        '';
      };

      ojuny-bootorder = pkgs.writeShellApplication {
        name = "ojuny-bootorder";
        runtimeInputs = with pkgs; [
          coreutils
          efibootmgr
          findutils
          gawk
          gnugrep
          gnused
          util-linux
        ];
        text = builtins.readFile ../../modules/backend/05-system/bootorder.sh;
      };

      ojuny-ukify = pkgs.writeShellApplication {
        name = "ukify";
        runtimeInputs = [
          (pkgs.python3.withPackages (ps: [
            ps.cryptography
            ps.pefile
          ]))
          pkgs.binutils
        ];
        text = ''
          exec python3 ${pkgs.systemd.src}/src/ukify/ukify.py "$@" \
            --stub ${pkgs.systemd}/lib/systemd/boot/efi/linuxx64.efi.stub
        '';
      };

      nix-settings-gui = inputs.nix-settings-gui.packages.${system}.default;
      ojuny-welcome = inputs.ojuny-welcome.packages.${system}.default;
      nix-regedit = inputs.nix-regedit.packages.${system}.default;
      nix-shell-gui = inputs.nix-shell-gui.packages.${system}.default;
      nix-cache-discovery = inputs.nix-cache-discovery.packages.${system}.default;
      nix-builder-discovery = inputs.nix-builder-discovery.packages.${system}.default;
      nix-cleaner = inputs.nix-cleaner.packages.${system}.default;
      simple-nix-update-gui = inputs.simple-nix-update-gui.packages.${system}.default;
      simple-nix-update-gui-daemon = inputs.simple-nix-update-gui.packages.${system}.daemon;
      mango = inputs.ojuny-desktop.inputs.mangowm.packages.${system}.mango;
      dux = inputs.ojuny-desktop.inputs.dux-shell.packages.${system}.default;
      dms-greeter = inputs.dux-greeter.packages.${system}.dms-greeter;
      ojuny-cli = inputs.ojuny-cli.packages.${system}.ojuny-cli;
      ojuny-patches-cli = inputs.ojuny-cli.packages.${system}.ojuny-patches-cli;
      ojuny-manual = inputs.ojuny-manual.packages.${system}.default;
    };
  };
}
