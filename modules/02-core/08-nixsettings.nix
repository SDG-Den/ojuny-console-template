#DRAFT notes: contains settings for ncon, nix-cache-discovery and nix-web-gui.

# PLAN
# Control: the Nix settings page (02-Core, order 110): ncon, LAN cache, remote
#   builders, the settings/update GUIs and nix-web-gui remote management.
# Installs: nix-settings-gui, nix-shell-gui, nix-regedit, simple-nix-update-gui,
#   nix-cache-discovery, nix-builder-discovery, nix-cleaner, nix-connect and
#   optional nix-web-gui.
# Tools: the input modules for those services; nix-web-gui authenticates through
#   PAM and allowedGroups, not a repository token.
# Wiring: custom for nix-web-gui (flake path, bind address, firewall, groups) and
#   for ncon device discovery.
# How: import the service modules and annotate their plain options; enable
#   nix-web-gui only on request, defaulting to loopback.
# Backends: no template backend file; the services live in their input modules.
#   Inputs: nix-web-gui, nix-cache-discovery, nix-builder-discovery, nix-cleaner,
#   nix-connect, nix-settings-gui, nix-shell-gui, nix-regedit,
#   simple-nix-update-gui, nom-cache-discovery.
