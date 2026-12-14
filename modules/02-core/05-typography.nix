/*
  @menu
  displayname = "Typography";
  icon = "preferences-desktop-font-symbolic";
  order = 51;
  description = "Fonts, text rendering, icons and cursors";
  category = "02-Core";
*/

{ self, inputs, ... }: {

  flake.modules.nixos.desktop-style-typography =
    { pkgs, ... }:
    {
      imports = [ self.modules.nixos.desktop-style-typography-backend ];

      config = {
        # Fonts
        # @option widget = "font"; label = "Monospace font"; packageOption = "stylix.fonts.monospace.package"; monospace = true; group = "Fonts"; groupOrder = 20; order = 10; applyCommand = "gsettings set org.gnome.desktop.interface monospace-font-name %%val%%";
        stylix.fonts.monospace.name = "CaskaydiaCove Nerd Font Mono";

        # @option widget = "package"; label = "Monospace package"; group = "Fonts"; hidden = true; groupOrder = 20; order = 20;
        stylix.fonts.monospace.package = pkgs.nerd-fonts.caskaydia-cove;

        # @option widget = "font"; label = "Sans-serif font"; packageOption = "stylix.fonts.sansSerif.package"; group = "Fonts"; groupOrder = 20; order = 30; applyCommand = "gsettings set org.gnome.desktop.interface font-name %%val%%";
        stylix.fonts.sansSerif.name = "CaskaydiaCove Nerd Font";

        # @option widget = "package"; label = "Sans-serif package"; group = "Fonts"; hidden = true; groupOrder = 20; order = 40;
        stylix.fonts.sansSerif.package = pkgs.nerd-fonts.caskaydia-cove;

        # @option widget = "font"; label = "Serif font"; packageOption = "stylix.fonts.serif.package"; hidden = true; groupOrder = 20; order = 50; applyCommand = "gsettings set org.gnome.desktop.interface document-font-name %%val%%";
        stylix.fonts.serif.name = "CaskaydiaCove Nerd Font";

        # @option widget = "package"; label = "Serif package"; group = "Fonts"; hidden = true; groupOrder = 20; order = 60;
        stylix.fonts.serif.package = pkgs.nerd-fonts.caskaydia-cove;

        # @option widget = "submodule"; label = "Script fallbacks"; group = "Fallbacks"; groupOrder = 25; order = 10;
        ojuny.fonts.fallbacks = {
          # @option widget = "switch"; label = "CJK (Chinese, Japanese, Korean)";
          cjk = false;

          # @option widget = "switch"; label = "Arabic";
          arabic = false;

          # @option widget = "switch"; label = "Hebrew";
          hebrew = false;

          # @option widget = "switch"; label = "Devanagari";
          devanagari = false;

          # @option widget = "switch"; label = "Thai";
          thai = false;

          # @option widget = "switch"; label = "Emoji"; hidden = true;
          emoji = false;
        };

        # @option widget = "switch"; label = "Icon theme"; group = "Icons and cursor"; groupOrder = 30; order = 10; hidden = true;
        stylix.icons.enable = true;

        # @option widget = "icon-theme"; label = "Icon theme (dark)"; packageOption = "stylix.icons.package"; variant = "dark"; group = "Icons and cursor"; groupOrder = 30; order = 20; applyCommand = "gsettings set org.gnome.desktop.interface icon-theme %%val%%";
        stylix.icons.dark = "Papirus-Dark";

        # @option widget = "icon-theme"; label = "Icon theme (light)"; packageOption = "stylix.icons.package"; variant = "light"; group = "Icons and cursor"; groupOrder = 30; order = 30; applyCommand = "gsettings set org.gnome.desktop.interface icon-theme %%val%%";
        stylix.icons.light = "Papirus-Light";

        # @option widget = "package"; label = "Icon theme package"; group = "Icons and cursor"; hidden = true; groupOrder = 30; order = 40;
        stylix.icons.package = pkgs.papirus-icon-theme;

        # @option widget = "cursor-theme"; label = "Cursor theme"; packageOption = "stylix.cursor.package"; group = "Icons and cursor"; groupOrder = 30; order = 50; applyCommand = "gsettings set org.gnome.desktop.interface cursor-theme %%val%%; mmsg dispatch setoption,cursor_theme,%%val%%";
        stylix.cursor.name = "Bibata-Modern-Classic";

        # @option widget = "package"; label = "Cursor package"; group = "Icons and cursor"; hidden = true; groupOrder = 30; order = 60;
        stylix.cursor.package = pkgs.bibata-cursors;

        # @option widget = "spin"; label = "Cursor size"; group = "Icons and cursor"; min = 16; max = 64; groupOrder = 30; order = 70; applyCommand = "gsettings set org.gnome.desktop.interface cursor-size %%val%%; mmsg dispatch setoption,cursor_size,%%val%%";
        stylix.cursor.size = 24;
      };
    };

}
