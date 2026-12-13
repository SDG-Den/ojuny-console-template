# DRAFT note: contains environment.systemPackages to enable the user to add packages to the device.

# PLAN
# Control: the Installed applications page (04-Applications, order 10): base
#   packages, MIME defaults and the file manager for the desktop target.
# Installs: command-line tools (wget, curl, jq, micro, playerctl), upower,
#   udisks2, ydotool/wtype and the default desktop entries.
# Tools: environment.systemPackages, xdg.mime, nix-settings-gui packages widget.
# Wiring: none.
# How: port the mainline applist front module; the packages widget edits the
#   systemPackages assignment directly. Optional larger apps stay on their own
#   pages.
# Backends: modules/backend/04-applications/12-mount-image.nix
#   (applications-mount-image) for mounted images; no other backend.