# DRAFT note: contains git configuration

# PLAN
# Control: the Git page (02-Core, order 70): git identity, LFS, pager, merge and
#   credential helpers for editing the flake from the console.
# Installs: git, gh, lazygit, delta and the configured helpers.
# Tools: programs.git, nix-settings-gui text/dropdown/list widgets.
# Wiring: none.
# How: port the mainline applications-git front module unchanged; the backend
#   supplies the askpass/credential packages.
# Backends: modules/backend/02-core/07-git-backend.nix
#   (applications-git-backend).