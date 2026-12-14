# Remote management

The Nix settings page owns the management services. All are off by default.

## nix-web-gui

`services.nix-web-gui.enable` installs the browser settings GUI. It scans the
template's `@menu` / `@option` annotations and writes the configuration files
through its settings backend.

Defaults:

- `listenAddress = "127.0.0.1"` and `port = 8787`.
- `openFirewall = false`.
- `allowRemote = false`.
- `allowedGroups = [ "wheel" ]`.

Binding a non-loopback address requires `allowRemote = true` and a non-empty
`allowedGroups`. Open the port only when the listener is reachable; for anything
beyond a trusted LAN, put a TLS reverse proxy in front and enable `secureCookie`.

Authentication is a device account over PAM. There is no repository token.

## nix-connect

`services.nix-connect.enable` discovers and manages NixOS devices on the LAN. The
page sets the registration repository to the installed flake path, the hostname
and the `main` branch. `ncon` is the command-line client.

## LAN cache and builders

- `services.nix-cache-discovery` shares store paths with other devices on the
  LAN and can act as the only substituter.
- `services.nix-builder-discovery` discovers and pairs remote builders.
- `services.nix-cleaner` runs on demand from the desktop tools.

## Security limits

- The web GUI is a root service account frontend; a signed-in user can edit the
  flake and rebuild.
- Keep it on loopback unless a TLS proxy and a restricted group list are in
  place.
- The console account can rebuild through the settings apply command only when
  an apply command is configured. The template does not add a passwordless
  rebuild helper.
