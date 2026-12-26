# Console user journey

## Power on

The machine boots through Plymouth into the console session. With auto-login on,
the primary account is logged in without the greeter and gamescope starts Steam
Big Picture Mode full screen.

## Pair a controller

1. Enable Bluetooth on the Bluetooth page, or connect the controller over USB.
2. Pair it in the Steam Big Picture settings, with the Bluetooth manager app in
   the Big Picture library, or with `bluetoothctl`.
3. Steam Input maps the controller for Big Picture and for games.

The Controllers page installs the Steam hardware rules and can install xpadneo
for Xbox One and Xbox Series controllers over Bluetooth. Wired USB and most other
controllers work without xpadneo. Bluetooth powers the adapter on at boot by
default; an Xbox controller paired over Bluetooth needs xpadneo and a working
Bluetooth adapter.

## Pair a phone

1. Enable KDE Connect on the Phone connect page. It installs the daemon and
   pairing app, opens the KDE Connect ports and starts the daemon on
   gamescope's Xwayland display.
2. Launch the KDE Connect pairing app from the Big Picture library.
3. Pair the phone in the app or in the phone's KDE Connect app. Use the phone's
   Remote input touchpad and keyboard to control Steam and games.

The daemon runs with `QT_QPA_PLATFORM=xcb` on the display exported by the
running `steam` process, so remote input is injected through XTest. Native
Wayland applications that do not use gamescope's Xwayland display are not
covered. Turn KDE Connect off on the Phone connect page to disable the daemon
and its firewall ports.

## Sign in to Steam

Steam asks for an account on first launch. The repository does not store a Steam
account. Sign in once; Steam keeps its own credentials in the user's home.

## Play

Launch a game from the Big Picture library. Compatibility tools are selected per
game under Properties > Compatibility. The Compatibility page installs Proton GE,
Proton-CachyOS and optionally DXVK-Sarek for older Vulkan GPUs.

## Change settings

The Nix settings page owns the console settings surface. `nix-web-gui` is
enabled by default on port 8787, bound to all interfaces and open in the
firewall, so open `http://<console-address>:8787/` from a browser on the phone
or another computer on the LAN, or add it as a web app on the Web apps page.
Sign in with a wheel account over PAM. It edits the same `@menu` / `@option`
annotations as the rest of the template. Set the listen address to `127.0.0.1`
or close the firewall port to restrict it to the console. `nix-connect` is also
enabled by default for LAN device discovery and management.

## Cast to the console

The Casting receiver page enables the always-on receivers while the console
account session is running, which auto-login provides by default. The friendly
name defaults to the hostname. A sender that starts a cast opens playback in the
console session; when the cast stops, the console returns to Steam Big Picture.

- AirPlay uses UxPlay with `-hls` for the YouTube iOS app and screen mirroring.
- Android YouTube uses a DIAL server and the YouTube Lounge API, so the stock
  YouTube app lists the console like a smart TV.
- Spotify Connect uses librespot and AirPlay audio uses shairport-sync; both
  play through the user PipeWire instance and need no window.
- Miracast uses miraclecast and needs a Wi-Fi Direct capable adapter and the
  `miracastInterface` setting. Enabling it marks that interface unmanaged by
  NetworkManager, checks the adapter for P2P support and starts miracle-wifid
  and miracle-sinkctl.

The Android YouTube DIAL receiver depends on YouTube's Lounge API and is not a
certified Google Cast receiver. Certified Cast apps that require device
certificates, such as Netflix, and DRM-protected content are not supported.
With auto-login off, casting starts only after the console account logs in.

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
