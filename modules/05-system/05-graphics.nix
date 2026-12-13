# PLAN
# Control: the Graphics page (05-System, order 40): GPU vendor and driver
#   selection, 32-bit graphics, firmware, compute accelerators and offload.
# Installs: Mesa, Vulkan, NVIDIA/AMD/Intel drivers, 32-bit libraries, firmware
#   and the offload wrapper.
# Tools: facter-detected GPU flags, ojuny.gpu options, nixos-hardware profiles.
# Wiring: custom. Console defaults force 32-bit graphics on for Steam.
# How: port the mainline graphics front module; keep the facter-owned GPU
#   definitions in the backend so the profile can override the page.
# Backends: modules/backend/05-system/04-graphics-backend.nix
#   (system-graphics-backend), 09-facter-backend.nix (system-facter-backend),
#   10-hardware-profile.nix (system-hardware-profile).
