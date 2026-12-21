/*
  @menu
  displayname = "Theme";
  icon = "applications-graphics-symbolic";
  order = 50;
  description = "Palette, polarity and wallpaper";
  category = "02-Core";
*/

{ self, inputs, ... }:

{
  flake.modules.nixos.desktop-style-theme =
    { lib, ... }:

    {
      imports = [
        inputs.stylix.nixosModules.stylix
        self.modules.nixos.desktop-style-theme-backend
      ];

      config = {
        # @option widget = "switch"; label = "Stylix"; group = "Theme"; advanced = true; groupOrder = 10; order = 20;
        stylix.enable = true;

        stylix.enableReleaseChecks = false;

        stylix.targets.gtksourceview.enable = false;

        # @option widget = "dropdown"; label = "Polarity"; group = "Theme"; choices = [ "dark" "light" ]; groupOrder = 10; order = 30;
        stylix.polarity = "dark";

        # @option widget = "theme"; label = "Color palette"; group = "Theme"; description = "A base16 scheme."; groupOrder = 10; order = 40;
        ojuny.style.palette = "blueish";

        # @option widget = "wallpaper"; wallpaperDir = "./wallpapers"; label = "Wallpaper"; group = "Wallpaper"; nullable = false; groupOrder = 15; order = 10; description = "Bundled preset recolored from the active palette, or a custom image used as-is.";
        ojuny.style.wallpaperPreset = "default";
      };
    };

}
