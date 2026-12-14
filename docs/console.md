# Console user journey

## Power on

The machine boots through Plymouth into the console session. With auto-login on,
the primary account is logged in without the greeter and gamescope starts Steam
Big Picture Mode full screen.

## Pair a controller

1. Enable Bluetooth on the Bluetooth page, or connect the controller over USB.
2. Pair it in the Steam Big Picture settings or with `bluetoothctl`.
3. Steam Input maps the controller for Big Picture and for games.

The Controllers page installs the Steam hardware rules and can install xpadneo
for Xbox One and Xbox Series controllers over Bluetooth. Wired USB and most other
controllers work without xpadneo.

## Sign in to Steam

Steam asks for an account on first launch. The repository does not store a Steam
account. Sign in once; Steam keeps its own credentials in the user's home.

## Play

Launch a game from the Big Picture library. Compatibility tools are selected per
game under Properties > Compatibility. The Compatibility page installs Proton GE
and optionally DXVK-Sarek for older Vulkan GPUs.

## Change settings

Enable `nix-web-gui` on the Nix settings page and open it from a browser on the
phone or another computer on the LAN, or add it as a web app on the Web apps
page. It edits the same `@menu` / `@option` annotations as the rest of the
template. It is off by default and listens on loopback until remote access is
configured.

## Auto-login, password and disk encryption

Auto-login logs the account in without the greeter. It does not unlock a LUKS
volume; the disk password or a key file is still required at boot. If the
keyring is locked, Steam may ask for a password on first use after a reboot.

## Recovery

If gamescope or Steam exits non-zero, the session wrapper runs
`desktop.ojuny.console.session.recoveryCommand` when it is set. With an empty
command the greeter is started, where the console session is selectable. A
failing session with auto-login on can loop, so set a recovery command or turn
auto-login off before relying on it.
