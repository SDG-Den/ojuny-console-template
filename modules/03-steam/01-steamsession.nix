# DRAFT notes: contains the configuration for the steam session

# PLAN
# Control: the Console page (03-Steam, order 10): default session, auto-login,
#   the desktop target, session name, recovery command and the settings frontend.
# Installs: the ojuny-console-session package, the Big Picture session entry,
#   the greeter path and the console settings shortcut.
# Tools: ojuny-console-desktop nixos/home-manager modules, gamescope, Steam,
#   dux-greeter/greetd and the ojuny-desktop session (id "ojuny").
# Wiring: custom. The page enables the desktop layer and points
#   desktop.ojuny.console.desktopSession at its session id; auto-login off must
#   leave a working greeter.
# How: import both console-desktop modules and the ojuny-desktop module, then
#   annotate desktop.ojuny.console.{enable,desktopSession,session,autoLogin} in a
#   plain set. Template glue (greeter, defaultSession) is in the backend.
# Backends: modules/backend/03-steam/01-steamsession-backend.nix
#   (console-session-backend); inputs.ojuny-console-desktop.nixosModules.default,
#   inputs.ojuny-console-desktop.homeManagerModules.default,
#   inputs.ojuny-desktop.nixosModules.default, inputs.dux-greeter.

