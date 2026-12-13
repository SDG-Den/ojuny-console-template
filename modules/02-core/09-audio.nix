# DRAFT notes: contains audio configuration

# PLAN
# Control: the Audio page (02-Core, order 25): PipeWire clock/quantum/JACK,
#   HDMI or DisplayPort output and channel layout for the TV.
# Installs: PipeWire, WirePlumber, ALSA/Pulse compatibility; exports PULSE_SINK
#   and PULSE_CHANNEL_MAP into the gaming session.
# Tools: ojuny.audio options, ojuny-console-desktop audio options.
# Wiring: none; the console module exports the session variables.
# How: combine the mainline audio front module with the console audio
#   annotations; the backend installs PipeWire.
# Backends: modules/backend/02-core/12-audio-backend.nix
#   (desktop-audio-backend); inputs.ojuny-console-desktop.nixosModules.default.

