# DRAFT notes: contains compatibility tool configuration for steam and proton

# PLAN
# Control: the Compatibility page (03-Steam, order 20): Proton GE, DXVK-Sarek,
#   extra compat tools, Steam Input/extest, GameMode, Remote Play and LAN
#   transfers.
# Installs: proton-ge-bin, DW-Proton, extest, gamemode and the Steam firewall
#   openings selected on the page.
# Tools: ojuny.steam.* from the mainline Steam backend, ojuny-console-desktop
#   steam.extraCompatPackages/remotePlay/extraArgs.
# Wiring: custom. The console page owns Steam enablement; the backend installs
#   only the selected tools.
# How: annotate the console steam options and the template switches in a plain
#   set; gated package installs live in the backend.
# Backends: modules/backend/03-steam/02-compattools-backend.nix
#   (console-compattools-backend), mainline analog
#   modules/backend/05-applications/05-steam-backend.nix
#   (applications-steam-backend); inputs.ojuny-console-desktop.nixosModules.default.