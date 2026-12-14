# Sessions

## Gaming session

The console input registers one session package through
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
Display page.

## Desktop target

`desktop.ojuny.console.desktopSession` names the desktop session id and defaults
to `ojuny`. The ojuny-desktop input provides that session; the console template
does not create it.

## Default session

The console session is the default while `desktop.ojuny.console.enable` is on.
The template sets `services.displayManager.defaultSession` to the console session
id, above the ojuny-desktop and ojuny-console-desktop defaults.

## Auto-login

`desktop.ojuny.console.autoLogin.enable` and `autoLogin.user` set
`services.displayManager.autoLogin`. The Console page exposes the switch and an
account field; an empty field uses `ojuny.primaryUser` from the Users page.

When auto-login is off, the dux greeter lists both `ojuny-console` and `ojuny`.

## Recovery

When gamescope or Steam exits with status 0, the session ends and the display
manager returns. A non-zero exit runs
`desktop.ojuny.console.session.recoveryCommand` when set.

`programs.steam.gamescopeSession` is refused by an assertion. It writes
`steam.desktop` and claims the `steam` session id, which the console session does
not use.
