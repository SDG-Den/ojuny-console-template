/* @menu
   displayname = "Users";
   icon = "avatar-default-symbolic";
   order = 10;
   description = "User Accounts";
   category = "01-Users";
*/

{ self, inputs, ... }: {

  flake.modules.nixos.users = { pkgs, ... }: {

    imports = [ inputs.home-manager.nixosModules.home-manager ];

    config = {
      /* @option widget = "users"; label = "Accounts"; homeManager = true; */
      users.users = {
        user = {
          isNormalUser = true;
          uid = 1000;
          description = "user";
          extraGroups = [ "networkmanager" "wheel" "video" "input" ];
          hashedPassword = "$y$j9T$SUAUqIE8GB0PgCDpdvWoG1$pDei3p1yQDzTvebooEabB6vFmtPoD3VpH6AZ/h0sAq.";
          openssh.authorizedKeys.keys = [ ];

        };
      };
      ojuny.primaryUser = "user";

      home-manager.users = {
        user = {
          home.stateVersion = "26.11";
        };
      };
    };

  };

}
