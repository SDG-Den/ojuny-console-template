{ inputs, ... }:
{
  flake.modules.nixos.console-compat-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.console.compat;
    in
    {
      options.ojuny.console.compat = {
        protonGE = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Add Proton GE to Steam's compatibility tools.";
        };

        protonCachy = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Add Proton-CachyOS to Steam's compatibility tools.";
        };

        dxvkSarek = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Add DW-Proton with DXVK-Sarek for older Vulkan 1.1 and 1.2 GPUs.";
        };

        extest = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Deprecated alias for desktop.ojuny.console.input.extest, kept so existing host settings evaluate.";
        };

        gamemode = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Enable GameMode.";
        };
      };

      config = lib.mkIf config.desktop.ojuny.console.enable {
        desktop.ojuny.console.steam.extraCompatPackages =
          lib.optionals cfg.protonGE [ pkgs.proton-ge-bin ]
          ++ lib.optionals cfg.protonCachy [
            inputs.proton-cachyos.packages.${pkgs.stdenv.hostPlatform.system}.proton-cachyos
          ]
          ++ lib.optionals cfg.dxvkSarek [ pkgs.dwproton-bin ];

        desktop.ojuny.console.input.extest = lib.mkIf cfg.extest (lib.mkForce true);
        programs.gamemode.enable = cfg.gamemode;
        programs.steam.localNetworkGameTransfers.openFirewall = true;
      };
    };
}
