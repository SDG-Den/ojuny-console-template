# PLAN
# Control: the single host registration; no @menu.
# Installs: nothing directly; imports host-imports into one x86_64-linux system.
# Tools: inputs.nixpkgs.lib.nixosSystem, flake-parts.
# Wiring: generated/rewritten by scripts/create-new-system.sh.
# How: declare flake.nixosConfigurations.<host> with
#   self.modules.nixos.host-imports and the template's default flake URI.
# Backends: modules/05-system/00-imports.nix for the import list; no backend.
