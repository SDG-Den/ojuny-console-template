#!/usr/bin/env python3
"""Attach the MiracleCast sink to the first available Wi-Fi Direct link."""

from __future__ import annotations

import os
import pty
import re
import select
import signal
import subprocess
import sys
import time

INTERFACE = os.environ.get("OJUNY_MIRACAST_INTERFACE", "")
SINKCTL = os.environ.get("OJUNY_MIRACAST_SINKCTL", "miracle-sinkctl")
ANSI_RE = re.compile(r"\x1b\[[0-9;?]*[ -/]*[@-~]")
LINK_RE = re.compile(r"Link:\s*([0-9A-Za-z_.-]+)")

STOP = False


def stop_handler(_signum: int, _frame: object) -> None:
    global STOP
    STOP = True


def session_environment() -> dict[str, str]:
    environment: dict[str, str] = {}
    try:
        entries = os.listdir("/proc")
    except OSError:
        return environment
    for entry in entries:
        if not entry.isdigit():
            continue
        try:
            comm = open(f"/proc/{entry}/comm", encoding="utf-8").read().strip()
        except OSError:
            continue
        if comm != "steam":
            continue
        try:
            raw = open(f"/proc/{entry}/environ", "rb").read().split(b"\0")
        except OSError:
            continue
        for item in raw:
            key, separator, value = item.partition(b"=")
            if separator and key in (b"DISPLAY", b"XAUTHORITY") and value:
                environment[key.decode()] = value.decode("utf-8", "replace")
        if "DISPLAY" in environment:
            break
    environment.pop("WAYLAND_DISPLAY", None)
    return environment


def main() -> int:
    signal.signal(signal.SIGTERM, stop_handler)
    signal.signal(signal.SIGINT, stop_handler)

    master, slave = pty.openpty()
    environment = os.environ.copy()
    environment.update(session_environment())
    process = subprocess.Popen(
        [SINKCTL],
        stdin=slave,
        stdout=slave,
        stderr=slave,
        close_fds=True,
        start_new_session=True,
        env=environment,
    )
    os.close(slave)

    bound = False
    started = time.monotonic()
    try:
        while not STOP and process.poll() is None:
            ready, _, _ = select.select([master], [], [], 0.5)
            if ready:
                try:
                    data = os.read(master, 4096)
                except OSError:
                    break
                if not data:
                    break
                sys.stdout.buffer.write(data)
                sys.stdout.buffer.flush()
                clean = ANSI_RE.sub("", data.decode("utf-8", "replace"))
                if not bound:
                    match = LINK_RE.search(clean)
                    if match:
                        link = match.group(1)
                        os.write(master, f"set-managed {link} yes\n".encode("utf-8"))
                        os.write(master, f"bind {link}\n".encode("utf-8"))
                        bound = True
            if not bound and INTERFACE and time.monotonic() - started > 8:
                os.write(master, f"set-managed {INTERFACE} yes\n".encode("utf-8"))
                os.write(master, f"bind {INTERFACE}\n".encode("utf-8"))
                bound = True
    finally:
        if process.poll() is None:
            process.terminate()
            try:
                process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                process.kill()
        os.close(master)
    return process.returncode or 0


if __name__ == "__main__":
    raise SystemExit(main())
