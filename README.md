# ojuny-console-template

The living-room console edition of the Ojuny template. It boots into a gamescope
Steam Big Picture session, logs in automatically, and uses the ojuny-console
desktop layer for the session and greeter. It has no desktop
session. It targets a TV, a controller and one local account.

## Requirements

- `x86_64-linux`.
- NixOS with the `nix-command` and `flakes` experimental features enabled.
- `git` on `PATH`.
- Steam from nixpkgs; unfree packages are allowed by the Nix settings page.
- A Steam account. The repository stores none.
- A GPU and display that Steam and gamescope support.

## Install

Fork the repository, then run the setup app from the flake:

```console
$ nix run .#setup
```

The script asks for the git URL of your fork and a clone location, then runs
`generate-hw`, `generate-user` and `create-new-system`, which find the
`system-hardware`, `users` and host modules by name. It then runs the template's
`seed-home` app, which writes `<home>/.config/nix-settings-gui/config.json` with
only `flake_path` and `rebuild_command` (no desktop terminal or reload fields),
and offers a rebuild.

To check a fork before installing it:

```console
$ nix run .#check
$ nix run .#check -- --system
```

## Session

- The console session is always enabled. It is `ojuny-console`, a gamescope
  wrapper around `steam -steamos -pipewire-dmabuf -gamepadui`.
- Auto-login logs the primary account into the console session.
- Disabling auto-login leaves the dux greeter.
- A non-zero exit from gamescope or Steam runs the configured recovery command,
  or returns to the greeter when it is empty.

The Console page controls auto-login and the recovery command. It does not
offer a console-session off switch.

## Configure

Every settings page is a `@menu` module under `modules/`. `nix-web-gui` is the
settings surface and is enabled by default on port 8787 on all interfaces with
the firewall port open. Open it from a browser on the LAN or through a local web
app; it uses PAM authentication and `allowedGroups`. `nix-connect` is also
enabled by default for LAN device discovery and management.

## Controllers and Steam

- The Controllers page owns `hardware.steam-hardware`, xpadneo, Steam Input on
  Wayland and extra udev rules.
- The Display page owns the gamescope nested game resolution, refresh rate, HDR,
  VRR, framerate limit, orientation and fullscreen behavior. Output resolution
  follows the display mode.
- The Upscaling page owns the gamescope scaler, filter, FSR, NIS, SGSR and
  sharpness.
- The Input page owns the gamescope touch mode, XKB keyboard layout and mouse
  sensitivity.
- The Compatibility page owns Proton GE, Proton-CachyOS, DXVK-Sarek and GameMode.
- The Capture page runs a gpu-screen-recorder replay buffer. Bind
  `ojuny-console-save-replay` to a controller button in Steam Input.
- The Non-Steam apps page installs Vesktop, RetroArch, Moonlight, osu!lazer and
  PrismLauncher, adds the Blueman Bluetooth manager by default, and adds them
  to Big Picture. The KDE Connect pairing app is added to Big Picture while
  the Phone connect page has KDE Connect enabled. Its Flatpak switch enables
  Flatpak, installs Bazaar, and adds Bazaar and installed Flatpaks to Steam,
  updating live while Steam is running. Non-Steam apps, web apps and Flatpaks
  get portrait and wide Steam grid cover art generated from their icons when
  available, with a monogram fallback for apps without an icon.
- The Phone connect page installs the KDE Connect daemon and pairing app, opens
  the KDE Connect ports and runs the daemon on gamescope's Xwayland display so
  phone Remote input controls Big Picture and games.
- The Casting receiver page runs always-on receivers while the console account
  session is running: AirPlay video and audio through UxPlay with `-hls` for the
  YouTube iOS app, Android YouTube through a DIAL server and the YouTube Lounge
  API, Spotify Connect through librespot, AirPlay audio through shairport-sync
  and Miracast through miraclecast. A cast opens playback in the gamescope
  session and returns to Big Picture when it stops.
- Web apps and external applications run fullscreen inside the gamescope
  session; Chromium web apps also start with `--start-fullscreen`. Chromium web
  apps, Vesktop and Bazaar run `ojuny-console-gamepad-desktop` while open,
  translating controller input to mouse and keyboard. The daemon only injects
  input while its application window is focused, using gamescope's focused
  window atom and `_NET_WM_PID`, and it ignores touchscreen devices. RetroArch,
  Moonlight, osu!lazer and PrismLauncher keep direct gamepad input. Desktop
  controller binds: right stick moves the pointer, left stick scrolls, left
  trigger clicks left, right trigger clicks right, left and right bumper send
  browser back and forward, d-pad sends arrow keys, X sends Tab, A sends Enter,
  B sends Escape and Y opens the Steam on-screen keyboard.

## Limits

- Steam is required for the primary experience. No DRM circumvention.
- HDR and VRR depend on the GPU, kernel, Mesa and the display.
- Game compatibility varies by title; Proton results are not guaranteed.
- Text fields in a browser settings page need a keyboard from the controller or
  another device.
- KDE Connect remote input uses gamescope's Xwayland display; native Wayland
  applications outside it are not covered.
- Cast receivers cover AirPlay, Android YouTube DIAL and Lounge, Spotify
  Connect, AirPlay audio and Miracast. Certified Google Cast receivers and DRM
  content are not supported.
- No desktop session and no multi-user console mode.
- The flake is not hardware-tested. No version is tagged; pin a commit.

## Documentation

- `docs/console.md`: the console user journey and settings access.
- `docs/sessions.md`: session id, launch path, greeter and recovery.
- `docs/anti-cheat.md`: EAC/BattlEye runtime preparation and the EACv2
  CachyOS-signed kernel boot mode.
- `docs/management.md`: remote management with nix-web-gui and nix-connect.
- `docs/module-tree.md`: every module file, generated by
  `scripts/gen-module-tree.sh`.

## License

GNU General Public License version 3. See `LICENSE`.
