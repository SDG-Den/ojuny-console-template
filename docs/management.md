# Remote management

The Nix settings page owns the management services. `nix-connect` and
`nix-web-gui` are enabled by default.

## nix-web-gui

`services.nix-web-gui.enable` installs the browser settings GUI. It scans the
template's `@menu` / `@option` annotations and writes the configuration files
through its settings backend.

The template owns an optional `seed-home` app that setup and installers run to
create `<home>/.config/nix-settings-gui/config.json`. The console payload has
only `flake_path` and `rebuild_command = "sudo ojuny rebuild"`; it has no
desktop terminal, reload or DMS fields.

Defaults:

- `listenAddress = "0.0.0.0"` and `port = 8787`.
- `openFirewall = true`.
- `allowRemote = true`.
- `allowedGroups = [ "wheel" ]`.

Binding a non-loopback address requires `allowRemote = true` and a non-empty
`allowedGroups`. Both are set by default so the console settings surface is
reachable from another device on the LAN at `http://<console-address>:8787/`.
Set the listen address to `127.0.0.1` or close the firewall port to restrict it
to the console. For anything beyond a trusted LAN, put a TLS reverse proxy in
front and enable `secureCookie`.

Authentication is a device account over PAM. There is no repository token.

## nix-connect

`services.nix-connect.enable` discovers and manages NixOS devices on the LAN.
The page sets the registration repository to the installed flake path and the
hostname; the registration branch resolves from the checked-out branch of that
repository. `ncon` is the command-line client. The service is enabled by default
and opens its information, control and SSH ports on the
LAN.

## LAN cache

- `services.nix-cache-discovery` shares store paths with other devices on the
  LAN and can act as the only substituter.

## Security limits

- The web GUI is a root service account frontend; a signed-in user can edit the
  flake and rebuild.
- `allowedGroups` restricts sign-in to the listed groups. Set the listen address
  to loopback or close the firewall port when LAN access is not wanted, and put
  a TLS proxy in front outside a trusted LAN.
- The console account can rebuild through the settings apply command only when
  an apply command is configured. The template does not add a passwordless
  rebuild helper.
