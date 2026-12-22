/*
  @menu
  displayname = "Controllers";
  icon = "input-gaming-symbolic";
  order = 30;
  description = "Controller pairing, Steam Input and the Xbox wireless driver";
  category = "02-Core";
*/

{ self, ... }:
{
  flake.modules.nixos.console-controllers = { ... }: {
    imports = [ self.modules.nixos.console-controllers-backend ];

    config = {
      # @option widget = "switch"; label = "Steam controller support"; group = "Controllers"; groupOrder = 10; order = 10; description = "Install the Steam hardware udev rules and enable controller input in Steam.";
      ojuny.console.controllers.steamHardware = true;

      # @option widget = "switch"; label = "Xbox wireless driver"; group = "Controllers"; groupOrder = 10; order = 20; description = "Install xpadneo for Xbox One and Xbox Series controllers over Bluetooth. Wired USB and most other controllers work without it.";
      ojuny.console.controllers.xpadneo = false;

      # @option widget = "slider"; label = "Rumble attenuation"; group = "Controllers"; groupOrder = 10; order = 30; min = 0; max = 100; step = 1; unit = "%"; visibleWhen.path = "ojuny.console.controllers.xpadneo"; visibleWhen.equals = true; description = "Reduce main and trigger rumble together. 0 keeps full rumble and 100 disables it.";
      ojuny.console.controllers.xpadneoRumble = 0;

      # @option widget = "switch"; label = "Steam Input on Wayland"; group = "Steam Input"; groupOrder = 15; order = 10; description = "Load the extest library into Steam so Steam Input translates X11 input events to uinput events on Wayland. Enable this when controller input does not reach normal applications.";
      desktop.ojuny.console.input.extest = false;

      # @option widget = "raw"; label = "Extra udev rules"; group = "Advanced"; groupOrder = 20; order = 10; rows = 8; advanced = true; description = "Additional udev rules for controllers, for example a per-device dead-zone workaround.";
      ojuny.console.controllers.extraUdevRules = "";
    };
  };
}
