# PLAN
# Control: the Mounts page (05-System, order 75): extra internal mounts,
#   removable media and the network share used for captures.
# Installs: udisks2, devmon, gvfs, filesystem tools and the selected mounts.
# Tools: fileSystems widget, services.udisks2/devmon/gvfs, CIFS/NFS clients.
# Wiring: custom for the capture target, which the Capture page consumes.
# How: port the mainline mounts page and add a template option for the capture
#   directory; network shares stay plain fileSystems entries.
# Backends: no backend file for mounts;
#   modules/backend/03-steam/03-capture-backend.nix
#   (console-capture-backend) reads the selected target.
