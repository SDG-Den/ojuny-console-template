# DRAFT note: contains the monitor configuration, wired to the ojuny-console-desktop session

# PLAN
# Control: the Display page (02-Core, order 10): TV output mode, resolution,
#   refresh, HDR, VRR, overscan and TV-safe margins.
# Installs: gamescope display flags for the gaming session and monitor rules for
#   the desktop target.
# Tools: ojuny-console-desktop display options (gamescope -W/-H/-r,
#   --hdr-enabled, --adaptive-sync), nix-settings-gui monitors widget.
# Wiring: custom only for the desktop target monitors; the gaming session flags
#   are owned by ojuny-console-desktop.
# How: annotate desktop.ojuny.console.display.* in a plain set and import the
#   console display module; the monitors widget writes
#   services.nix-settings-gui.monitors.
# Backends: modules/backend/02-core/01-display-backend.nix
#   (desktop-display-backend); inputs.ojuny-console-desktop.nixosModules.default.
