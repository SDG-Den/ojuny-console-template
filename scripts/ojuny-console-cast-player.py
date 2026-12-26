#!/usr/bin/env python3
"""Play the current YouTube cast in a fullscreen mpv window."""

from __future__ import annotations

import json
import os
import subprocess
import sys
from pathlib import Path

RUNTIME = Path(
    os.environ.get("OJUNY_CAST_RUNTIME_DIR")
    or (Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "ojuny-console-cast")
)
RUNTIME.mkdir(parents=True, exist_ok=True)

MPV = os.environ.get("OJUNY_MPV_COMMAND", "mpv")
YT_DLP = os.environ.get("OJUNY_YT_DLP_COMMAND", "yt-dlp")


def load_state() -> dict:
    try:
        return json.loads((RUNTIME / "youtube.json").read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def main() -> int:
    os.environ.pop("WAYLAND_DISPLAY", None)
    state = load_state()
    video_id = str(state.get("video_id") or "").strip()
    if not video_id:
        print("ojuny-console-cast-player: no video id", file=sys.stderr)
        return 2
    current_time = float(state.get("current_time") or 0)
    socket_path = RUNTIME / "mpv.sock"
    try:
        socket_path.unlink()
    except FileNotFoundError:
        pass
    command = [
        MPV,
        "--fs",
        "--no-terminal",
        "--force-window=yes",
        f"--input-ipc-server={socket_path}",
        f"--script-opts=ytdl_hook-ytdl_path={YT_DLP}",
        "--ytdl-format=bestvideo*+bestaudio/best",
    ]
    if current_time > 0:
        command.append(f"--start={current_time}")
    command.append(f"https://www.youtube.com/watch?v={video_id}")
    process = subprocess.Popen(command)
    (RUNTIME / "player.pid").write_text(str(process.pid), encoding="utf-8")
    try:
        return process.wait()
    finally:
        for path in (RUNTIME / "player.pid", socket_path):
            try:
                path.unlink()
            except FileNotFoundError:
                pass


if __name__ == "__main__":
    raise SystemExit(main())
