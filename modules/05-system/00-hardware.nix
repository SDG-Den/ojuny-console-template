# PLAN
# Control: the generated hardware and bootloader modules; no @menu, never a page.
# Installs: filesystems, swap, kernel modules, microcode, host platform and the
#   systemd-boot/rEFInd layout for this machine.
# Tools: nixos-generate-config, nixos-facter, LUKS detection.
# Wiring: generated. Do not hand-edit this file; regenerate instead.
# How: scripts/generate-hw.sh writes flake.modules.nixos.system-hardware and
#   .system-bootloader here, or falls back to modules/00-hardware.nix when the
#   module is absent. scripts/regenerate-hardware.py refreshes facter data.
# Backends: consumed by modules/backend/05-system/11-boot.nix and
#   13-recovery-backend.nix; no backend of its own.
