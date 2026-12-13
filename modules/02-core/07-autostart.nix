# DRAFT notes: contains additional background autostarts that run under the gamescope steam big picture session

# PLAN
# Control: the Startup page (02-Core, order 90): background commands started
#   inside the gamescope Steam Big Picture session.
# Installs: template-selected user services and commands, such as a controller
#   helper or a capture daemon.
# Tools: systemd user units, ojuny-console-desktop session wrapper.
# Wiring: custom. The console session is not a desktop session, so the mainline
#   mango execOnce list cannot be reused.
# How: the front declares an annotated list; the backend renders each entry as a
#   systemd user service bound to graphical-session.target and gated on
#   console-session.enable.
# Backends: modules/backend/02-core/07-autostart-backend.nix
#   (console-autostart-backend); inputs.ojuny-console-desktop.nixosModules.default.

