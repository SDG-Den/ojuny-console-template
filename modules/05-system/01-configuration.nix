# PLAN
# Control: the System page (05-System, order 10): hostname, time zone, locale,
#   console keymap, state version, kernel, patches and package sources.
# Installs: the base system identity, kernel packages and the update GUI.
# Tools: nix-settings-gui dropdown/text widgets, nix-cachyos-kernel,
#   simple-nix-update-gui.
# Wiring: custom. This page also owns the patches switch, because the console
#   template has no separate updates page.
# How: port the mainline system-configuration and bootloader-limits front
#   modules, then annotate the console defaults; no annotated option goes inside
#   mkMerge or a list.
# Backends: modules/backend/05-system/01-configuration-backend.nix
#   (system-configuration-backend), 11-boot.nix (system-first-boot,
#   system-bootorder), 12-derived-kernel.nix (system-derived-kernel),
#   15-system-checks.nix.
