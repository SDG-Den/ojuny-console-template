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

## Switch to the desktop

Two paths are supported:

- From Big Picture, exit Steam. The session ends and the display manager returns.
- Disable auto-login on the Console page. Reboot and choose `ojuny` in the
  greeter session picker.

The desktop target is the ojuny-desktop session. Making it the default means
setting the console session switch off and selecting the desktop session.

## Auto-login, password and disk encryption

Auto-login logs the account in without the greeter. It does not unlock a LUKS
volume; the disk password or a key file is still required at boot. If the
keyring is locked, Steam may ask for a password on first use after a reboot.

## Recovery

If gamescope or Steam exits non-zero, the session wrapper runs
`desktop.ojuny.console.session.recoveryCommand` when it is set. With an empty
command the display manager returns to the greeter, where the desktop session is
selectable. A failing session with auto-login on can loop, so set a recovery
command or turn auto-login off before relying on it.
