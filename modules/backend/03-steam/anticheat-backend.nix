{ inputs, ... }:
{
  flake.modules.nixos.console-anticheat-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.console.anticheat;
      cachyos = inputs.nix-cachyos-kernel;
    in
    {
      imports = [
        inputs.nix-cachyos-kernel.nixosModules.cachyos-eac
        inputs.nix-cachyos-kernel.nixosModules.epic-eac
      ];

      options.ojuny.console.anticheat = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Apply the device settings used by Linux-native anti-cheat runtimes.";
        };

        userNamespaces = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Set user.max_user_namespaces for Proton and the anti-cheat runtimes.";
        };

        thirtyTwoBit = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Enable 32-bit graphics libraries.";
        };

        maxMapCount = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Set vm.max_map_count to 1048576.";
        };

        eacV2 = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Install the CachyOS-signed EAC kernel and signed systemd-boot as an eac-gaming specialisation.";
        };

        protonLog = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Export PROTON_LOG=1 for diagnostics.";
        };
      };

      config = lib.mkMerge [
        (lib.mkIf (config.desktop.ojuny.console.enable && cfg.enable) {
          assertions = [
            {
              assertion = config.programs.steam.enable;
              message = "Anti-cheat preparation requires Steam. Enable the Console session or disable the anti-cheat page.";
            }
          ];

          boot.kernel.sysctl."user.max_user_namespaces" = if cfg.userNamespaces then 2147483647 else 0;
          boot.kernel.sysctl."vm.max_map_count" = lib.mkIf cfg.maxMapCount 1048576;

          hardware.graphics.enable32Bit = cfg.thirtyTwoBit;

          environment.sessionVariables.PROTON_LOG = lib.mkIf cfg.protonLog "1";
        })

        (lib.mkIf (config.desktop.ojuny.console.enable && cfg.enable && cfg.eacV2) {
          nixpkgs.overlays = [ cachyos.overlays.pinned ];

          boot.lanzaboote.enable = lib.mkForce false;
          cachyos-eac.enableBootloader = true;
          security.tpm2.enable = true;
          boot.loader.efi.canTouchEfiVariables = true;

          environment.systemPackages = [
            pkgs.mokutil
            pkgs.sbctl
            pkgs.cachyosKernels.cachyos-eac-signing-key
          ];

          systemd.tmpfiles.rules = [
            "d /var/lib/sbctl/keys/custom 0700 root root -"
            "C /var/lib/sbctl/keys/custom/cachyos-eac-ca.der 0600 root root - ${pkgs.cachyosKernels.cachyos-eac-signing-key}/cachyos-eac-ca.der"
          ];

          specialisation.eac-gaming.configuration = {
            cachyos-eac.enable = true;
            services.epic-eac.enable = true;
            # The System page sets boot.kernelPackages with mkOverride 99.
            # EACv2 must use the signed CachyOS kernel, so force it here.
            boot.kernelPackages = lib.mkForce pkgs.cachyosKernels.linuxPackages-cachyos-eac;
          };
        })
      ];
    };
}
