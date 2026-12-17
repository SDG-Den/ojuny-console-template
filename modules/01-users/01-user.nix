/* @menu
   displayname = "Users";
   icon = "avatar-default-symbolic";
   order = 10;
   description = "User Accounts";
   category = "01-Users";
*/

{ self, inputs, ... }: {

  flake.modules.nixos.users = { pkgs, ... }: {

    imports = [ inputs.home-manager.nixosModules.home-manager self.modules.nixos.system-ssh-test ];

    config = {
      /* @option widget = "users"; label = "Accounts"; homeManager = true; */
      users.users = {
        den = {
          isNormalUser = true;
          uid = 1000;
          description = "den";
          extraGroups = [ "networkmanager" "wheel" "video" "input" ];
          hashedPassword = "$y$j9T$oCpXoRtJcRumX/13jUTBT0$DDWRwg0YKBXsCJfB/zq0eYGNC1x7.6g.SRBgyP2gClA";
          openssh.authorizedKeys.keys = [ ];
          shell = pkgs.zsh;
        };
      };
      ojuny.primaryUser = "den";

      home-manager.users = {
        den = {
          home.stateVersion = "26.11";
        };
      };
    };

  };

}
