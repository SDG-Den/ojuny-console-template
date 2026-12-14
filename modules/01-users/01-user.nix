/*
  @menu
  displayname = "Users";
  icon = "avatar-default-symbolic";
  order = 10;
  description = "User Accounts";
  category = "01-Users";
*/

{ inputs, ... }:
{
  flake.modules.nixos.users = { pkgs, ... }: {
    imports = [ inputs.home-manager.nixosModules.home-manager ];

    config = {
      /* @option widget = "users"; label = "Accounts"; homeManager = true; description = "Console account and its home-manager settings. scripts/generate-user.sh fills the primary account at install time."; */
      users.users = {
        user = {
          isNormalUser = true;
          uid = 1000;
          description = "Primary account";
          extraGroups = [
            "networkmanager"
            "wheel"
            "video"
            "input"
          ];
          hashedPassword = "!";
          openssh.authorizedKeys.keys = [ ];
          shell = pkgs.zsh;
        };
      };

      ojuny.primaryUser = "user";

      programs.zsh.enable = true;

      home-manager.users = {
        user = {
          home.stateVersion = "26.11";
        };
      };
    };
  };
}
