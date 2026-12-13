# PLAN
# Control: the Power page (05-System, order 50): idle action and timeout on a
#   TV, lid behavior, power profiles and charge limits.
# Installs: UPower, tuned/power-profiles-daemon and logind settings.
# Tools: ojuny-console-desktop power options, the mainline power backend.
# Wiring: custom. Console defaults are idleAction = ignore and lidSwitch =
#   ignore so a controller does not suspend the machine.
# How: annotate desktop.ojuny.console.power.* and the desktop power options in a
#   plain set; gated services live in the backend.
# Backends: modules/backend/05-system/05-power-backend.nix
#   (system-power-backend); inputs.ojuny-console-desktop.nixosModules.default.
