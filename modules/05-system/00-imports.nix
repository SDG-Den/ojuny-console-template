# PLAN
# Control: the host-imports module, the single place that wires pages together.
# Installs: every page module, the generated hardware/user modules, the
#   console-desktop modules and the shared home-manager modules.
# Tools: flake-parts module imports, home-manager.sharedModules.
# Wiring: custom. The list is the console page set, not the full desktop list:
#   no local compositor, bar, dock or desktop pages; those come from
#   ojuny-desktop.
# How: import self.modules.nixos.{users,system-*,desktop-*,console-*} plus
#   system-hardware-quirks, and add the console home-manager module to
#   home-manager.sharedModules.
# Backends: all page modules; the generated modules system-hardware,
#   system-bootloader, system-hardware-quirks and users.
