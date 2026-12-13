# DRAFT note: contains theme module and wallpaper config

# PLAN
# Control: the Theme page (02-Core, order 50): Stylix palette and polarity,
#   wallpaper and the Millennium accent for Big Picture.
# Installs: Stylix, the wallpaper set and the generated console theme.
# Tools: stylix, ojuny-desktop wallpaper presets, ojuny-console-desktop
#   millennium.theme/accent.
# Wiring: none for Stylix; the console theme enrollment is handled by
#   ojuny-console-desktop user services.
# How: import stylix and the theme backend, annotate stylix.* and
#   desktop.ojuny.wallpaper.* in a plain set, and set millennium.accent from the
#   palette when the console page enables Millennium.
# Backends: modules/backend/02-core/05-theme-backend.nix
#   (desktop-style-theme-backend), modules/backend/02-core/00-colors.nix
#   (homeManager.stylix-colors); inputs.stylix.

