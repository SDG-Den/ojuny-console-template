/*
  @menu
  displayname = "Upscaling";
  icon = "video-display-symbolic";
  order = 15;
  description = "Gamescope upscaler, FSR, NIS and sharpness";
  category = "02-Core";
*/

{ ... }:
{
  flake.modules.nixos.desktop-upscaling =
    { ... }:
    {
      config = {
        # @option widget = "dropdown"; label = "Scaler"; group = "Scaling"; groupOrder = 10; order = 10; choices = [ "auto" "integer" "fit" "fill" "stretch" ]; description = "Gamescope upscaler type passed as -S. auto keeps the gamescope default.";
        desktop.ojuny.console.display.scaler = "auto";

        # @option widget = "dropdown"; label = "Filter"; group = "Upscaler"; groupOrder = 20; order = 10; choices = [ "linear" "nearest" "fsr" "nis" "pixel" "sgsr" ]; description = "Gamescope upscaler filter passed as -F. fsr enables AMD FidelityFX Super Resolution 1.0, nis enables NVIDIA Image Scaling and sgsr enables Snapdragon Game Super Resolution. linear keeps the gamescope default.";
        desktop.ojuny.console.display.filter = "linear";

        # @option widget = "slider"; label = "Sharpness"; group = "Upscaler"; groupOrder = 20; order = 20; min = 0; max = 20; step = 1; description = "Gamescope upscaler sharpness passed as --sharpness. 0 is maximum sharpness, 20 is minimum and 2 is the gamescope default. Used by FSR, NIS and SGSR.";
        desktop.ojuny.console.display.sharpness = 2;
      };
    };
}
