# Sessions

## Console session

The console layer registers one session package through
`services.displayManager.sessionPackages`:

```text
/run/current-system/sw/share/wayland-sessions/ojuny-console.desktop
```

The desktop file carries `providedSessions = [ "ojuny-console" ]`. Its Exec line
runs `ojuny-console-session`, which starts:

```text
gamescope --steam -f <display flags> -- steam -steamos -pipewire-dmabuf -gamepadui
```

The display flags come from `desktop.ojuny.console.display.*`, set on the
Display page. The console session is always enabled in this template.

When `facter.json` reports a virtual machine (`virtualisation` other than
`none`), `ojuny.hardware.virtualized` is true and the template replaces the
gamescope package with a sway wrapper. The session then starts sway and runs
Steam Big Picture directly, then exits sway when Steam exits. This avoids the
gamescope Vulkan device check failing on software-only VM graphics.

## Default session

The template sets `services.displayManager.defaultSession` to the console session
id.

## Greeter and auto-login

The console layer provides the dux greeter. `desktop.ojuny.console.autoLogin.enable`
and `autoLogin.user` set `services.displayManager.autoLogin`. The Console page
exposes the switch and an account field; an empty field uses `ojuny.primaryUser`
from the Users page.

When auto-login is off, the greeter lists the console session.

## Recovery

When gamescope or Steam exits with status 0, the session ends and the display
manager returns. A non-zero exit runs
`desktop.ojuny.console.session.recoveryCommand` when set.

There is no desktop target session. `programs.steam.gamescopeSession` is refused
by an assertion because it writes `steam.desktop` and claims the `steam` session
id.
