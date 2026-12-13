# DRAFT note: contains controller configuration

# PLAN
# Control: the Controllers page (02-Core, order 30): controller pairing, Steam
#   Input, xpadneo, dead zones, rumble and per-controller udev rules.
# Installs: steam-hardware, xpadneo, gamepad kernel modules and udev rules.
# Tools: hardware.steam-hardware, hardware.xpadneo, ojuny-console-desktop
#   input.steamHardware/input.extraUdevRules, steam-devices.
# Wiring: custom. A template backend turns the annotated options into kernel
#   module options and udev rules; the console session inherits them.
# How: options and defaults in the front file; the backend wraps install logic in
#   lib.mkIf with no @option annotations.
# Backends: modules/backend/02-core/03-controllers-backend.nix
#   (console-controllers-backend); inputs.ojuny-console-desktop.nixosModules.default.
