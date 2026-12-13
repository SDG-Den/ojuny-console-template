# PLAN
# Control: the Plymouth page (05-System, order 70): boot splash and branding.
# Installs: the Ojuny Plymouth theme package and the console splash assets.
# Tools: Plymouth, Stylix colors, ojuny-desktop mkRecoloredImage.
# Wiring: custom for the console artwork and the greeter hand-off.
# How: port the mainline Plymouth page; replace the logo assets and keep the
#   quit-before-greeter services so gamescope can take the DRM device.
# Backends: modules/05-system/plymouth/{ojuny.plymouth,ojuny.script.in,
#   ojuny-logo.png,_theme.nix}; no separate backend module.
