# DRAFT - ojuny-console-template

Status: scope summary. The repository is the source of truth for the
implemented behavior.

## Purpose

The living-room console edition of the Ojuny template. It behaves like a
console: the machine boots into Steam Big Picture Mode, can log in
automatically, and has no desktop target. `nix-web-gui` is the settings surface
and `nix-connect` handles LAN device discovery and management.

It targets a TV, a controller and a single local account. It is not a general
desktop template with Steam added.

## What the repository will contain

```text
ojuny-console-template/
  flake.nix                  dendritic entrypoint
  flake.lock
  modules/
    01-users/                console account and auto-login
    02-core/                 display, audio, input, theme and management
    03-steam/                console session, compatibility and capture
    04-applications/         web apps and non-Steam apps
    05-system/               console hardware, networking, power and boot
    backend/                 session, theme and hardware backends
    patches/                 automatic patch modules
  scripts/                   setup, generators, lifecycle
  docs/                      console UX, sessions, first boot
  tests/                     evaluation and VM checks
```

### Defaults

- The console session is the only session, running Steam Big Picture Mode
  full-screen. On a VM detected by facter, it runs Steam Big Picture under sway.
- The account logs in automatically to that session.
- The Console page controls auto-login, the recovery command and the Millennium
  theme.
- Steam is installed and signed in on first use. No Steam account is stored in
  the repository.
- The console UI is controller-first and readable from a couch.
- `nix-web-gui` and `nix-connect` are enabled by default. `nix-web-gui` binds to
  all interfaces on port 8787 with its firewall port open and PAM
  authentication restricted to `allowedGroups`.
- `nix-settings-gui` is not part of the console template.

### Settings pages

- Console: auto-login, recovery command and Millennium theme.
- Display: resolution, refresh rate, HDR and VRR.
- Audio: output device, channel layout and volume.
- Controllers: pairing, layout and per-controller profiles.
- Steam: compatibility tools and capture.
- Nix settings: device management, `nix-web-gui`, LAN cache and Nix daemon.
- System: hardware report, networking, power, graphics and recovery.
- Theme: palette, polarity and wallpaper.

### Sessions

- A gaming session running Steam Big Picture under gamescope, with a sway
  fallback on virtual machines detected by facter.
- A greeter path for logging in when auto-login is off.
- A first-boot path that creates the console account and starts Steam.
- A recovery command run when the gaming session exits non-zero.

### Compatibility

- Satisfies the minimum template requirements defined by
  `ojuny-minimal-template`.
- Same generated hardware, host and user paths.
- Same setup prompts and installer injection.
- Same patch switch and settings annotation rules.
- The console desktop layer is a separate input, not copied into the template.

### Documentation

- The console user journey: power on, pair a controller, sign in, play.
- How to switch to the desktop and make it the default.
- How auto-login interacts with the account password and disk encryption.
- How to reach `nix-web-gui` and how to secure it.
- The supported display, audio and controller hardware.

### Tests

- The flake evaluates and the console session builds.
- A VM boots to the gaming session with auto-login enabled.
- The desktop target starts when selected.
- `nix-web-gui` is enabled by default and reachable on port 8787.
- The installer installs this template through the generic path.
- Disabling auto-login produces a working greeter.
- A VM detected by facter runs the console session under sway.

## Limits and non-goals

- `x86_64-linux` only.
- Steam is required for the primary experience. No DRM circumvention.
- No game compatibility guarantee. Proton results vary by title.
- No cloud gaming account provisioning.
- No handheld-specific hardware support in the first scope.
- No multi-user console mode by default.
- No replacement for SteamOS update channels or Valve certification.
- `nix-web-gui` and `nix-connect` are enabled by default; restrict them on the
  Nix settings page or in the firewall when not wanted.

## Open questions

- Does auto-login also unlock the keyring, or does Steam ask for a password?
- Is the desktop target the full Ojuny desktop, a minimal GNOME session, or a
  console-specific shell?
- Is gamescope the required compositor, or can the session run nested?
- Does the template support more than one local console account?
- Should the console template ship emulation and streaming clients, or keep
  them as patches?

## Sources

- `nixos-configs/notes/Ojuny Deployment Methods.md`.
- `ojuny-template/docs/00-overview.md`, `01-architecture.md`,
  `03-host-setup.md`.
- `ojuny-docs/08-scope-and-non-goals.md`.
