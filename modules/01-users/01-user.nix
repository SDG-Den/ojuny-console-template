# DRAFT note: contains users (copy template)

# PLAN
# Control: the Users page (01-Users, order 10): the single console account,
#   its groups, shell, hashed password and home-manager block.
# Installs: the account, zsh, home-manager for that user; runs the user editor.
# Tools: home-manager.nixosModules.home-manager, nix-settings-gui users widget.
# Wiring: custom. scripts/generate-user.sh rewrites this file for the primary
#   account; the console session reads the same name.
# How: flake.modules.nixos.users declares users.users and home-manager.users with
#   an annotated users widget in a plain config set. The console page sets
#   ojuny.primaryUser and desktop.ojuny.console.autoLogin.user from this account.
# Backends: modules/backend/01-users/03-user-editor.nix
#   (flake.modules.nixos.users-user-editor and homeManager.users-user-editor).