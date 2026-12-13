# DRAFT note: contains typography and icon configuration

# PLAN
# Control: the Typography page (02-Core, order 51): fonts, script fallbacks,
#   icon theme, cursor theme and TV-scaled text for the settings frontend.
# Installs: font packages, Nerd Fonts, Papirus icons and Bibata cursors.
# Tools: stylix fonts/icons/cursor, nix-settings-gui font/icon/cursor widgets.
# Wiring: none; the console settings frontend inherits the GTK settings.
# How: port the mainline typography front module; annotated options stay in a
#   plain set and the font package options stay hidden but editable.
# Backends: modules/backend/02-core/05-typography-backend.nix
#   (desktop-style-typography-backend); inputs.stylix.