# PLAN
# Control: the Hardware profile page (05-System, order 46): detected model,
#   nixos-hardware profile, GPU ownership and the manual profile override.
# Installs: the nixos-hardware profile import and the facter widget data.
# Tools: nixos-facter, ojuny.hardware.profile, nix-settings-gui facter widget.
# Wiring: custom. The profile is regenerated with
#   `nix run .#regenerate-hardware -- --profile-only`.
# How: port the mainline facter front module; the generated quirks module and
#   profile table stay in the backend.
# Backends: modules/backend/05-system/09-facter-backend.nix
#   (system-facter-backend), 10-hardware-profile.nix
#   (system-hardware-profile), device-quirks.nix; generated modules/facter.json
#   and system-hardware-quirks.
