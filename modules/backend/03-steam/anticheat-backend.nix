{ ... }:
{
  flake.modules.nixos.console-anticheat-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.console.anticheat;
    in
    {
      options.ojuny.console.anticheat = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Apply the runtime settings used by Linux-native anti-cheat.";
        };

        userNamespaces = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Enable unprivileged user namespaces.";
        };

        thirtyTwoBit = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Enable 32-bit graphics libraries.";
        };

        maxMapCount = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Raise vm.max_map_count.";
        };
      };

      config = lib.mkIf (config.desktop.ojuny.console.enable && cfg.enable) {
        security.unprivilegedUsernsClone = cfg.userNamespaces;
        hardware.graphics.enable32Bit = cfg.thirtyTwoBit;

        boot.kernel.sysctl."vm.max_map_count" = lib.mkIf cfg.maxMapCount 2147483642;
      };
    };
}
