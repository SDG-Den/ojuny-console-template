# DRAFT note: provides applications such as vesktop, and configures them to be launchable from within steam.

# PLAN
# Control: the Non-Steam apps page (04-Applications, order 30): Vesktop,
#   emulation and streaming clients, and which of them appear in Big Picture.
# Installs: the selected packages and one Steam shortcut per app.
# Tools: mainline vesktop/multimedia module patterns, console steam-shortcut
#   reconciler, Steam Input for controller-only apps.
# Wiring: custom. Each app needs a desktop entry plus a shortcuts.vdf row; the
#   reconciler runs before Steam starts.
# How: annotated enable switches in a plain set; the backend installs the
#   packages and writes shortcuts for enabled entries only.
# Backends: modules/backend/04-applications/03-nonsteam-backend.nix
#   (console-nonsteam-backend);
#   inputs.ojuny-console-desktop packages/steam-shortcut. 

