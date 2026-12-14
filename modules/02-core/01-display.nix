/*
  @menu
  displayname = "Display";
  icon = "preferences-desktop-display-symbolic";
  order = 10;
  description = "Gamescope display flags for the console session";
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
      };
    };
}
