# PLAN
# Control: the Network page (05-System, order 20): NetworkManager, Wi-Fi,
#   firewall, DNS, static hosts and WireGuard profiles.
# Installs: NetworkManager, WireGuard import tooling and firewall rules.
# Tools: networking.*, nix-settings-gui list/table widgets.
# Wiring: custom for the WireGuard profile watcher.
# How: port the mainline networking front module; the profile import and hosts
#   generation live in the backend.
# Backends: modules/backend/05-system/02-networking-backend.nix
#   (system-networking-backend) and wireguard-import.sh.
