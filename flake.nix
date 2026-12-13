# PLAN
# Control: the dendritic entrypoint. Declares every flake input, collects
#   modules/ with import-tree, and exposes one x86_64-linux host.
# Installs: nothing by itself; modules/ install the system.
# Tools: flake-parts (mkFlake), import-tree, home-manager flake module.
# Wiring: inputs pin ojuny-desktop, ojuny-console-desktop, nix-settings-gui,
#   nixos-hardware, stylix, dux-greeter, lanzaboote, refind-nix,
#   nix-cachyos-kernel, ojuny-patches, ojuny-cli, nix-web-gui and the nix-* tools.
#   ojuny-console-desktop carries millennium, so it is not a direct input.
# How: mkFlake imports (import-tree ./modules); flake.modules.* and
#   flake.nixosConfigurations.<host> come from modules/05-system/00-host.nix.
#   apps, packages and checks come from modules/flake/.
# Backends/wiring: modules/flake/outputs.nix, apps.nix, packages.nix, checks.nix.
# Lock: generated with `nix flake lock`, never hand-edited.
