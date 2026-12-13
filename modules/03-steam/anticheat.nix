# DRAFT notes: contains configuration to make the console compatible with linux-native anticheats like EACv2

# PLAN
# Control: the Anti-cheat page (03-Steam, order 40): Linux-native EAC/BattlEye
#   compatibility switches and the 32-bit runtime requirements.
# Installs: Steam's EAC runtime support, 32-bit graphics libraries, the
#   unprivileged user-namespace setting and steam-hardware.
# Tools: programs.steam, hardware.graphics.enable32Bit,
#   security.unprivilegedUsernsClone, pressure-vessel/Steam Linux Runtime.
# Wiring: custom. No DRM circumvention and no per-game guarantee; the page only
#   prepares the runtime.
# How: front switches in a plain set; the backend applies the kernel and runtime
#   settings behind lib.mkIf.
# Backends: modules/backend/03-steam/anticheat-backend.nix
#   (console-anticheat-backend); inputs.ojuny-console-desktop.nixosModules.default.

