/*
  @menu
  displayname = "Input";
  icon = "input-keyboard-symbolic";
  order = 20;
  description = "Gamescope touch mode, keyboard layout and mouse behavior";
  category = "02-Core";
*/

{ ... }:
{
  flake.modules.nixos.desktop-input =
    { ... }:
    {
      config = {
        # @option widget = "dropdown"; label = "Touch mode"; group = "Touch"; groupOrder = 10; order = 10; choices = [ "hover" "left" "right" "middle" "passthrough" ]; description = "Gamescope --default-touch-mode. passthrough sends touch events to the application and matches the SteamOS session default, left turns a touch into a left click, hover moves the pointer without clicking.";
        desktop.ojuny.console.input.touchMode = "passthrough";

        # @option widget = "text"; label = "Layout"; group = "Keyboard"; groupOrder = 20; order = 10; description = "XKB layout codes, comma separated, for example us,de.";
        desktop.ojuny.console.input.xkb.layout = "us";

        # @option widget = "text"; label = "Variant"; group = "Keyboard"; groupOrder = 20; order = 20; description = "XKB variant for the selected layout.";
        desktop.ojuny.console.input.xkb.variant = "";

        # @option widget = "text"; label = "Options"; group = "Keyboard"; groupOrder = 20; order = 30; description = "XKB options, comma separated, for example caps:escape.";
        desktop.ojuny.console.input.xkb.options = "";

        # @option widget = "text"; label = "Model"; group = "Keyboard"; groupOrder = 20; order = 40; advanced = true; description = "XKB keyboard model. Empty uses the default model.";
        desktop.ojuny.console.input.xkb.model = "";

        # @option widget = "text"; label = "Rules"; group = "Keyboard"; groupOrder = 20; order = 50; advanced = true; description = "XKB rules file. Empty uses the default rules.";
        desktop.ojuny.console.input.xkb.rules = "";

        # @option widget = "slider"; label = "Mouse sensitivity"; group = "Mouse"; groupOrder = 30; order = 10; min = 0.1; max = 10.0; step = 0.05; description = "Gamescope mouse sensitivity multiplier passed as -s. 1.0 keeps the gamescope default.";
        desktop.ojuny.console.input.mouseSensitivity = 1.0;

        # @option widget = "switch"; label = "Force grab cursor"; group = "Mouse"; groupOrder = 30; order = 20; description = "Add --force-grab-cursor to always use relative mouse mode.";
        desktop.ojuny.console.input.forceGrabCursor = false;
      };
    };
}
