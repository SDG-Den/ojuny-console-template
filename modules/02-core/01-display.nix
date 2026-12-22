/*
  @menu
  displayname = "Display";
  icon = "preferences-desktop-display-symbolic";
  order = 10;
  description = "Gamescope display, HDR, VRR and rendering flags for the console session";
  category = "02-Core";
*/

{ ... }:
{
  flake.modules.nixos.desktop-display =
    { ... }:
    {
      config = {
        # @option widget = "switch"; label = "HDR"; group = "TV output"; groupOrder = 10; order = 10; description = "Add --hdr-enabled to gamescope. Requires a GPU, kernel, Mesa and display that support HDR.";
        desktop.ojuny.console.display.hdr = false;

        # @option widget = "switch"; label = "VRR"; group = "TV output"; groupOrder = 10; order = 20; description = "Add --adaptive-sync to gamescope. Requires a display and GPU that support adaptive sync.";
        desktop.ojuny.console.display.vrr = false;

        # @option widget = "switch"; label = "Inverse tone mapping"; group = "HDR"; groupOrder = 15; order = 10; visibleWhen.path = "desktop.ojuny.console.display.hdr"; visibleWhen.equals = true; description = "Add --hdr-itm-enabled to gamescope for SDR to HDR tone mapping.";
        desktop.ojuny.console.display.hdrItmEnabled = false;

        # @option widget = "slider"; label = "SDR gamut wideness"; group = "HDR"; groupOrder = 15; order = 20; min = 0.0; max = 1.0; step = 0.05; visibleWhen.path = "desktop.ojuny.console.display.hdr"; visibleWhen.equals = true; description = "Add --sdr-gamut-wideness. 1.0 keeps the gamescope default.";
        desktop.ojuny.console.display.sdrGamutWideness = 1.0;

        # @option widget = "spin"; label = "SDR content nits"; group = "HDR"; groupOrder = 15; order = 30; min = 0; max = 10000; unit = "nits"; visibleWhen.path = "desktop.ojuny.console.display.hdr"; visibleWhen.equals = true; description = "Add --hdr-sdr-content-nits. 400 is the gamescope default.";
        desktop.ojuny.console.display.hdrSdrContentNits = 400;

        # @option widget = "spin"; label = "ITM SDR nits"; group = "HDR"; groupOrder = 15; order = 40; min = 0; max = 1000; unit = "nits"; visibleWhen.path = "desktop.ojuny.console.display.hdrItmEnabled"; visibleWhen.equals = true; description = "Add --hdr-itm-sdr-nits. 100 is the gamescope default.";
        desktop.ojuny.console.display.hdrItmSdrNits = 100;

        # @option widget = "spin"; label = "ITM target nits"; group = "HDR"; groupOrder = 15; order = 50; min = 0; max = 10000; unit = "nits"; visibleWhen.path = "desktop.ojuny.console.display.hdrItmEnabled"; visibleWhen.equals = true; description = "Add --hdr-itm-target-nits. 1000 is the gamescope default.";
        desktop.ojuny.console.display.hdrItmTargetNits = 1000;

        # @option widget = "spin"; label = "Width"; group = "Resolution"; groupOrder = 20; order = 10; min = 0; max = 16384; unit = "px"; description = "Add -W to gamescope. Zero uses the display mode.";
        desktop.ojuny.console.display.width = 0;

        # @option widget = "spin"; label = "Height"; group = "Resolution"; groupOrder = 20; order = 20; min = 0; max = 16384; unit = "px"; description = "Add -H to gamescope. Zero uses the display mode.";
        desktop.ojuny.console.display.height = 0;

        # @option widget = "spin"; label = "Refresh rate"; group = "Resolution"; groupOrder = 20; order = 30; min = 0; max = 1000; unit = "Hz"; description = "Add -r to gamescope. Zero uses the display mode.";
        desktop.ojuny.console.display.refresh = 0;

        # @option widget = "dropdown"; label = "Scaler"; group = "Rendering"; groupOrder = 30; order = 10; choices = [ "auto" "integer" "fit" "fill" "stretch" ]; description = "Gamescope upscaler type passed as -S. auto keeps the gamescope default.";
        desktop.ojuny.console.display.scaler = "auto";

        # @option widget = "dropdown"; label = "Filter"; group = "Rendering"; groupOrder = 30; order = 20; choices = [ "linear" "nearest" "fsr" "nis" "pixel" "sgsr" ]; description = "Gamescope upscaler filter passed as -F. linear keeps the gamescope default.";
        desktop.ojuny.console.display.filter = "linear";

        # @option widget = "spin"; label = "Framerate limit"; group = "Rendering"; groupOrder = 30; order = 30; min = 0; max = 1000; unit = "fps"; description = "Add --framerate-limit to gamescope. Zero disables the limit.";
        desktop.ojuny.console.display.framerateLimit = 0;

        # @option widget = "switch"; label = "Fullscreen all windows"; group = "Rendering"; groupOrder = 30; order = 40; description = "Add --force-windows-fullscreen so normal applications and games fill the output.";
        desktop.ojuny.console.display.forceWindowsFullscreen = true;

        # @option widget = "switch"; label = "Immediate flips"; group = "Rendering"; groupOrder = 30; order = 50; advanced = true; description = "Add --immediate-flips to gamescope. May result in tearing.";
        desktop.ojuny.console.display.immediateFlips = false;

        # @option widget = "switch"; label = "Force composition"; group = "Rendering"; groupOrder = 30; order = 60; advanced = true; description = "Add --force-composition to disable direct scan-out.";
        desktop.ojuny.console.display.forceComposition = false;

        # @option widget = "dropdown"; label = "Orientation"; group = "Rendering"; groupOrder = 30; order = 70; advanced = true; choices = [ "normal" "left" "right" "upsidedown" ]; description = "Add --force-orientation to rotate the gamescope output. normal keeps the default.";
        desktop.ojuny.console.display.forceOrientation = "normal";
      };
    };
}
