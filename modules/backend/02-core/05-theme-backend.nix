{ self, inputs, ... }:

{
  flake.modules.nixos.desktop-style-theme-backend =
    { config, lib, ... }:

    let
      schemeName = config.ojuny.style.palette;
      schemePath = "${inputs.stylix.inputs.tinted-schemes}/base16/${schemeName}.yaml";
    in
    {
      options.ojuny.style = {
        palette = lib.mkOption {
          type = lib.types.str;
          default = "everforest-dark-hard";
          description = "base16 scheme name from the tinted-theming schemes pinned by Stylix, without the .yaml suffix.";
        };
      };

      config = {
        # Derived from the palette name; no @option so a GUI edit cannot lose the store path.
        stylix.base16Scheme = schemePath;
      };
    };

}
