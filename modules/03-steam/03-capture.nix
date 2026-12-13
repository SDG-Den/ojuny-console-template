# DRAFT notes: contains configuration for automatic game capture (press button > capture last n minutes and save to Y location) as well as screenshots.

# PLAN
# Control: the Capture page (03-Steam, order 30): replay buffer length, save
#   location, controller hotkey, screenshots and an optional network mount target.
# Installs: a capture daemon (OBS replay buffer or ReplaySorcery), a screenshot
#   helper, and the save directory.
# Tools: OBS/ReplaySorcery, grim/Steam screenshots, Steam Input, the Mounts page.
# Wiring: custom. Steam's own recording state is mutable user data, so the
#   template installs a separate buffer service instead of rewriting it.
# How: front options in a plain set; the backend renders a systemd user service
#   in the gaming session and points it at the save directory.
# Backends: modules/backend/03-steam/03-capture-backend.nix
#   (console-capture-backend); modules/05-system/09-mounts.nix for the target.


