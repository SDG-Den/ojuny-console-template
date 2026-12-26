#!/usr/bin/env python3
"""Coordinate cast receivers with the console session and Steam Big Picture."""

from __future__ import annotations

import os
import signal
import socket
import subprocess
import threading
import time
import zlib
from pathlib import Path

RUNTIME = Path(
    os.environ.get("OJUNY_CAST_RUNTIME_DIR")
    or (Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "ojuny-console-cast")
)
RUNTIME.mkdir(parents=True, exist_ok=True)

SOCKET = RUNTIME / "control.sock"
STEAM = os.environ.get("OJUNY_STEAM_COMMAND", "steam")
SHORTCUT_NAME = os.environ.get("OJUNY_STEAM_SHORTCUT_NAME", "Ojuny Cast Player")
PLAYER_EXE = os.environ.get("OJUNY_CAST_PLAYER_EXE", "")
UPLAY_PORT = int(os.environ.get("OJUNY_UPLAY_PORT", "7000"))

STOP = threading.Event()


def steam_app_id(exe: str, name: str) -> int:
    quoted_exe = f'"{exe}"'
    return (zlib.crc32((quoted_exe + name).encode("utf-8")) & 0xFFFFFFFF) | 0x80000000


def session_environment() -> dict[str, str]:
    environment: dict[str, str] = {}
    try:
        result = subprocess.run(
            ["pgrep", "-x", "steam"],
            capture_output=True,
            text=True,
            check=False,
        )
    except OSError:
        result = None
    if result is not None:
        for line in result.stdout.splitlines():
            line = line.strip()
            if not line.isdigit():
                continue
            try:
                raw = Path(f"/proc/{line}/environ").read_bytes().split(b"\0")
            except OSError:
                continue
            for item in raw:
                key, separator, value = item.partition(b"=")
                if separator and key in (b"DISPLAY", b"XAUTHORITY") and value:
                    environment[key.decode()] = value.decode("utf-8", "replace")
            if "DISPLAY" in environment:
                break
    for key in ("DISPLAY", "XAUTHORITY"):
        if key not in environment and os.environ.get(key):
            environment[key] = os.environ[key]
    return environment


def command_environment() -> dict[str, str]:
    environment = os.environ.copy()
    environment.update(session_environment())
    environment.pop("WAYLAND_DISPLAY", None)
    return environment


def run_quiet(command: list[str]) -> None:
    try:
        subprocess.run(
            command,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
            env=command_environment(),
        )
    except OSError:
        pass


def focus_window(patterns: list[str]) -> bool:
    for pattern in patterns:
        try:
            result = subprocess.run(
                ["xdotool", "search", "--onlyvisible", "--class", pattern],
                capture_output=True,
                text=True,
                check=False,
                env=command_environment(),
            )
        except OSError:
            return False
        ids = [line.strip() for line in result.stdout.splitlines() if line.strip()]
        if ids:
            run_quiet(["xdotool", "windowactivate", "--sync", *ids])
            return True
    return False


def process_alive(path: Path) -> bool:
    try:
        pid = int(path.read_text(encoding="utf-8").strip())
        os.kill(pid, 0)
    except (OSError, ValueError):
        return False
    return True


def activate_youtube() -> None:
    if process_alive(RUNTIME / "player.pid"):
        focus_window(["mpv"])
        return
    if PLAYER_EXE and SHORTCUT_NAME:
        app_id = steam_app_id(PLAYER_EXE, SHORTCUT_NAME)
        try:
            subprocess.Popen(
                [STEAM, f"steam://rungameid/{app_id}"],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                env=command_environment(),
            )
        except OSError:
            pass


def activate_airplay() -> None:
    focus_window(["[Uu][Xx][Pp]lay"])


def restore_big_picture() -> None:
    focus_window(["[Ss]team", "[Bb]ig [Pp]icture"])


def airplay_connected() -> bool:
    try:
        result = subprocess.run(
            ["ss", "-Htn", "state", "established"],
            capture_output=True,
            text=True,
            check=False,
        )
    except OSError:
        return False
    return any(f":{UPLAY_PORT}" in line for line in result.stdout.splitlines())


def watch_airplay() -> None:
    was_connected = False
    while not STOP.is_set():
        connected = airplay_connected()
        if connected and not was_connected:
            activate_airplay()
        elif was_connected and not connected:
            restore_big_picture()
        was_connected = connected
        STOP.wait(1.0)


def handle_command(line: str) -> str:
    parts = line.strip().split()
    if not parts:
        return "error\n"
    action = parts[0]
    receiver = parts[1] if len(parts) > 1 else ""
    if action == "activate":
        if receiver == "youtube":
            activate_youtube()
        elif receiver == "airplay":
            activate_airplay()
        return "ok\n"
    if action == "deactivate":
        restore_big_picture()
        return "ok\n"
    if action == "status":
        youtube_active = process_alive(RUNTIME / "player.pid")
        return f"youtube={'active' if youtube_active else 'idle'} airplay={'active' if airplay_connected() else 'idle'}\n"
    return "error\n"


def serve() -> None:
    try:
        SOCKET.unlink()
    except FileNotFoundError:
        pass
    server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    server.bind(str(SOCKET))
    server.listen(16)
    server.settimeout(0.5)
    try:
        while not STOP.is_set():
            try:
                connection, _ = server.accept()
            except socket.timeout:
                continue
            with connection:
                connection.settimeout(0.5)
                try:
                    data = connection.recv(4096).decode("utf-8", "replace")
                except OSError:
                    continue
                response = handle_command(data)
                try:
                    connection.sendall(response.encode("utf-8"))
                except OSError:
                    pass
    finally:
        server.close()
        try:
            SOCKET.unlink()
        except FileNotFoundError:
            pass


def main() -> int:
    def stop_handler(_signum: int, _frame: object) -> None:
        STOP.set()

    signal.signal(signal.SIGTERM, stop_handler)
    signal.signal(signal.SIGINT, stop_handler)
    watcher = threading.Thread(target=watch_airplay, daemon=True)
    watcher.start()
    serve()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
