#!/usr/bin/env bash
set -euo pipefail

: "${OJUNY_CAST_NAME:=Ojuny Console}"
UPLAY_PORT="${OJUNY_UPLAY_PORT:-7000}"

while true; do
  if ! pgrep -x uxplay >/dev/null; then
    steam_pid=$(pgrep -x steam | head -n 1 || true)
    gamescope_pid=$(pgrep -x gamescope | head -n 1 || true)
    if [ -z "$gamescope_pid" ]; then
      gamescope_pid=$(pgrep -x gamescope-wl | head -n 1 || true)
    fi
    if [ -n "$steam_pid" ] && [ -n "$gamescope_pid" ]; then
      environ=$(tr '\0' '\n' < "/proc/$steam_pid/environ" 2>/dev/null || true)
      display=$(printf '%s\n' "$environ" | sed -n 's/^DISPLAY=//p')
      xauthority=$(printf '%s\n' "$environ" | sed -n 's/^XAUTHORITY=//p')
      if [ -n "$display" ]; then
        env_args=("DISPLAY=$display")
        if [ -n "$xauthority" ]; then
          env_args+=("XAUTHORITY=$xauthority")
        fi
        env -u WAYLAND_DISPLAY "${env_args[@]}" uxplay \
          -n "$OJUNY_CAST_NAME" \
          -hls \
          -p "$UPLAY_PORT" \
          -vs ximagesink \
          -as pipewiresink &
        wait "$!" || true
        sleep 2
      fi
    fi
  fi
  sleep 3
done
