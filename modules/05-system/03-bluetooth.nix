# PLAN
# Control: the Bluetooth page (05-System, order 30): adapter power, controller
#   pairing and Bluetooth audio.
# Installs: BlueZ, Blueman and the Bluetooth media bridge.
# Tools: hardware.bluetooth, services.blueman, nix-settings-gui switches.
# Wiring: none; the page uses plain NixOS options.
# How: port the mainline Bluetooth page and keep the rfkill/power apply
#   commands; no backend file is needed.
# Backends: none.
