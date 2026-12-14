/*
  @menu
  displayname = "Installed applications";
  icon = "system-software-install-symbolic";
  order = 10;
  description = "Applications installed system-wide";
  category = "04-Applications";
*/

{ self, ... }:
{
  flake.modules.nixos.applications-applist =
    { config, lib, pkgs, ... }:
    {
      imports = [ self.modules.nixos.applications-mount-image ];

      options.ojuny.apps.mimeDefaults = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options.desktop = lib.mkOption {
              type = lib.types.str;
              description = "Desktop entry that opens this MIME type.";
            };
          }
        );
        default = { };
        description = "Default desktop entries keyed by MIME type, applied to xdg.mime.defaultApplications.";
      };

      config = {
        # @option widget = "packages"; label = "Base packages"; group = "Installed applications"; description = "Small command line and utility tools available to every user.";
        environment.systemPackages = with pkgs; [
          wget
          curl
          micro
          brightnessctl
          playerctl
          fzf
          bat
          eza
          jq
          netcat-openbsd
          dnsmasq
          libnotify
          wtype
          ydotool
          gnome-disk-utility
        ];
        services.upower.enable = true;
        services.udisks2.enable = true;

        xdg.mime.enable = true;

        # @option widget = "table-attrset"; label = "MIME defaults"; group = "Default applications"; columns = [ "desktop" ]; columnTypes = [ "str" ]; keyEditable = true; description = "Desktop entries for MIME types. xdg-open uses these defaults.";
        ojuny.apps.mimeDefaults = { };

        # Derived from the table above; no @option.
        xdg.mime.defaultApplications = lib.mapAttrs (_: entry: entry.desktop) config.ojuny.apps.mimeDefaults;
      };
    };
}
