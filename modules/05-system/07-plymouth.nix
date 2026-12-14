/*
  @menu
  displayname = "Plymouth";
  icon = "preferences-desktop-theme-symbolic";
  order = 70;
  description = "Boot splash and branding";
  category = "05-System";
  hidden = true;
*/

{ self, ... }:
{
  flake.modules.nixos.system-plymouth =
    { config, lib, pkgs, ... }:
    let
      colors = self.colors config.lib.stylix.colors;

      logo = pkgs.runCommand "ojuny-plymouth-logo.png" {
        nativeBuildInputs = [ pkgs.imagemagick ];
      } ''
        magick -size 512x512 xc:none \
          -fill "${colors.defaultForeground.hex}" \
          -draw "roundrectangle 96,96 416,416 64,64" \
          "$out"
      '';

      theme = pkgs.callPackage ./plymouth/_theme.nix {
        background = colors.defaultBackground.hex;
        foreground = colors.defaultForeground.hex;
        inherit logo;
        logoSize = 512;
      };
    in
    {
      options.ojuny.plymouth.enable = lib.mkEnableOption "the Ojuny Plymouth theme";

      config = {
        # @option widget = "switch"; label = "Plymouth"; group = "Plymouth"; description = "Use the Ojuny boot splash generated from Stylix colors.";
        ojuny.plymouth.enable = true;

        boot.plymouth = lib.mkIf config.ojuny.plymouth.enable {
          enable = true;
          theme = lib.mkForce "ojuny";
          themePackages = [ theme ];
        };

        services.greetd.greeterManagesPlymouth = lib.mkIf config.ojuny.plymouth.enable true;

        systemd.services.greetd.preStart = lib.mkIf config.ojuny.plymouth.enable ''
          ${lib.getExe' config.boot.plymouth.package "plymouth"} quit --retain-splash || true
        '';

        systemd.services.plymouth-quit.enable = lib.mkIf config.ojuny.plymouth.enable false;
        systemd.services.plymouth-quit-wait.enable = lib.mkIf config.ojuny.plymouth.enable false;

        systemd.services.ojuny-plymouth-quit = lib.mkIf config.ojuny.plymouth.enable {
          description = "Quit Plymouth if the greeter did not";
          unitConfig.ConditionPathExists = "/run/plymouth/pid";
          serviceConfig = {
            Type = "oneshot";
            ExecStart = "-${lib.getExe' config.boot.plymouth.package "plymouth"} quit --retain-splash";
          };
        };

        systemd.timers.ojuny-plymouth-quit = lib.mkIf config.ojuny.plymouth.enable {
          wantedBy = [ "multi-user.target" ];
          timerConfig = {
            OnActiveSec = "30s";
            Unit = "ojuny-plymouth-quit.service";
          };
        };
      };
    };
}
