# DRAFT note: allows the user to add web applications, webapps appear as non-steam games inside steam and can be launched fullscreen from steam big picture.

# PLAN
# Control: the Web apps page (04-Applications, order 20): Chromium web apps that
#   appear as non-Steam games in Big Picture.
# Installs: chromium-webapps, one desktop entry per app and one Steam shortcut
#   per app.
# Tools: chromium-webapps home-manager module, the console steam-shortcut
#   reconciler.
# Wiring: custom. The stock reconciler adds one fixed shortcut; this page needs
#   one shortcut per enabled web app, skipped while Steam runs.
# How: home-manager module maps the annotated ojuny.webapps table to
#   programs.chromium-webapps.webApps; the backend reconciles shortcuts.vdf.
# Backends: modules/backend/04-applications/02-webapps-backend.nix
#   (console-webapps-backend);
#   inputs.chromium-webapps.homeManagerModules.default;
#   inputs.ojuny-console-desktop packages/steam-shortcut.

