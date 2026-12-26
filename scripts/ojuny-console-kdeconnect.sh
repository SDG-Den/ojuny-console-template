#!/usr/bin/env bash
set -euo pipefail

export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/$(id -u)/bus}"

while true; do
  if ! pgrep -x kdeconnectd >/dev/null; then
    steam_pid=$(pgrep -x steam | head -n 1 || true)
    gamescope_pid=$(pgrep -x 'gamescope|gamescope-wl' | head -n 1 || true)
    if [ -n "$steam_pid" ] && [ -n "$gamescope_pid" ]; then
      environ=$(tr '\0' '\n' < "/proc/$steam_pid/environ" 2>/dev/null || true)
      display=$(printf '%s\n' "$environ" | sed -n 's/^DISPLAY=//p')
      xauthority=$(printf '%s\n' "$environ" | sed -n 's/^XAUTHORITY=//p')
      if [ -n "$display" ]; then
        env_args=("DISPLAY=$display" "QT_QPA_PLATFORM=xcb")
        if [ -n "$xauthority" ]; then
          env_args+=("XAUTHORITY=$xauthority")
        fi
        env -u WAYLAND_DISPLAY "${env_args[@]}" kdeconnectd &
        wait "$!" || true
        sleep 2
      fi
    fi
  fi
  sleep 5
done
