{ ... }:
{
  flake.modules.nixos.console-controllers-backend =
    { config, lib, ... }:
    {
      options.ojuny.console.controllers = {
        steamHardware = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Enable hardware.steam-hardware and the Steam controller udev rules.";
        };

        xpadneo = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Install the xpadneo driver for Xbox One and Xbox Series wireless controllers.";
        };

        xpadneoRumble = lib.mkOption {
          type = lib.types.ints.between 0 100;
          default = 0;
          description = "Rumble attenuation percentage for xpadneo.";
        };

        extraUdevRules = lib.mkOption {
          type = lib.types.lines;
          default = "";
          description = "Additional udev rules for controller devices.";
        };
      };

      config = lib.mkIf config.desktop.ojuny.console.enable {
        desktop.ojuny.console.input.steamHardware = config.ojuny.console.controllers.steamHardware;
        desktop.ojuny.console.input.extraUdevRules = config.ojuny.console.controllers.extraUdevRules;

        hardware.xpadneo.enable = config.ojuny.console.controllers.xpadneo;
        hardware.xpadneo.rumbleAttenuation.overall = config.ojuny.console.controllers.xpadneoRumble;
      };
    };
}
