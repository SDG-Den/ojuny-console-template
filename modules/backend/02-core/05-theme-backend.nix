{ self, inputs, ... }:

{
  flake.modules.nixos.desktop-style-theme-backend =
    {
      config,
      lib,
      options,
      pkgs,
      ...
    }:

    let
      schemeName = config.ojuny.style.palette;
      schemePath = "${inputs.stylix.inputs.tinted-schemes}/base16/${schemeName}.yaml";

      wallpaperPresets = import ../../../lib/wallpaper-presets.nix;
      presetNames = builtins.attrNames wallpaperPresets;
      wallpaperValue = config.ojuny.style.wallpaperPreset;
      wallpaperIsPreset = builtins.isString wallpaperValue && builtins.elem wallpaperValue presetNames;
      wallpaperSet = import ../../../lib/mk-wallpaper-set.nix { inherit lib pkgs; } {
        presets = wallpaperPresets;
        colors = config.lib.stylix.colors;
        userDirectory = ../../02-core/wallpapers;
        selectedPreset = if wallpaperIsPreset then wallpaperValue else "default";
        selectedImage = if wallpaperIsPreset then null else wallpaperValue;
      };

      dankTheme =
        name: colors:
        let
          theme = {
            inherit name;
            primary = colors.withHashtag.base0D;
            primaryText = colors.withHashtag.base00;
            primaryContainer = colors.withHashtag.base0C;
            secondary = colors.withHashtag.base0E;
            surface = colors.withHashtag.base01;
            surfaceText = colors.withHashtag.base05;
            surfaceVariant = colors.withHashtag.base02;
            surfaceVariantText = colors.withHashtag.base04;
            surfaceTint = colors.withHashtag.base0D;
            background = colors.withHashtag.base00;
            backgroundText = colors.withHashtag.base05;
            outline = colors.withHashtag.base03;
            surfaceContainer = colors.withHashtag.base01;
            surfaceContainerHigh = colors.withHashtag.base02;
            surfaceContainerHighest = colors.withHashtag.base03;
            error = colors.withHashtag.base08;
            warning = colors.withHashtag.base0A;
            info = colors.withHashtag.base0C;
          };
        in
        {
          dark = theme;
          light = theme;
        };

      greeterThemeFile = pkgs.writeText "ojuny-console-dms-theme.json" (
        builtins.toJSON (dankTheme "Stylix" config.lib.stylix.colors)
      );

      greeterSettings = pkgs.writeText "ojuny-console-dms-settings.json" (
        builtins.toJSON {
          currentThemeName = "custom";
          customThemeFile = "${greeterThemeFile}";
        }
      );

      greeterSession = pkgs.writeText "ojuny-console-dms-session.json" (
        builtins.toJSON {
          configVersion = 7;
          wallpaperPath = wallpaperSet.selected;
          wallpaperPathLight = wallpaperSet.selected;
          wallpaperPathDark = wallpaperSet.selected;
        }
      );

      greeterConfig = pkgs.runCommand "ojuny-console-greeter-config" { } ''
        mkdir -p "$out"
        cp ${greeterSettings} "$out/settings.json"
        cp ${greeterSession} "$out/session.json"
      '';
    in
    {
      options.ojuny.style = {
        palette = lib.mkOption {
          type = lib.types.str;
          default = "nova";
          description = "base16 scheme name from the tinted-theming schemes pinned by Stylix, without the .yaml suffix.";
        };
        wallpaperPreset = lib.mkOption {
          type = lib.types.oneOf [
            (lib.types.enum presetNames)
            lib.types.path
          ];
          default = "default";
          description = "Bundled wallpaper preset name or a custom image path. Presets are recolored with the active palette; paths are used as-is.";
        };
      };

      config = {
        # Derived from the palette name; no @option so a GUI edit cannot lose the store path.
        stylix.base16Scheme = schemePath;

        stylix.image = lib.mkDefault wallpaperSet.selected;
      }
      // lib.optionalAttrs (options ? programs.dms-greeter.configFiles) {
        programs.dms-greeter.configFiles = [
          "${greeterConfig}/settings.json"
          "${greeterConfig}/session.json"
        ];
      };
    };

}
