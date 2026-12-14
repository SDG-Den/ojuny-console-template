/*
  @menu
  displayname = "Theme";
  icon = "applications-graphics-symbolic";
  order = 50;
  description = "Palette and polarity";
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
        ojuny.style.palette = "everforest-dark-hard";
      };
    };

}
