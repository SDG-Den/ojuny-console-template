# DRAFT note: contains configuration for mice and keyboards as well as touchscreens and pen/tablet devices/trackpads

# PLAN
# Control: the Input page (02-Core, order 20): keyboards, mice, trackpads,
#   touchscreens and pen/tablet devices for the desktop target.
# Installs: libinput/XKB configuration and the input-method stack.
# Tools: ojuny.input options, mango input backend, fcitx5/ibus from the
#   input-method backend.
# Wiring: none beyond the shared backend.
# How: port the mainline desktop-input and desktop-input-method front modules
#   into one file; annotated options stay in plain sets; gated device logic
#   remains in the backend.
# Backends: modules/backend/02-core/02-input-backend.nix
#   (desktop-input-backend), modules/backend/02-core/02-input-method-backend.nix
#   (desktop-input-method-backend).

