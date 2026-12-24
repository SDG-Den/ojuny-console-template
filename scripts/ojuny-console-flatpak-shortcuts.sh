#!/usr/bin/env python3
from __future__ import annotations

import configparser
import json
import os
import re
import shlex
import shutil
import subprocess
import tempfile
import time
import zlib
from pathlib import Path
from urllib.parse import quote

FLATPAK = os.environ.get("OJUNY_FLATPAK_COMMAND", "flatpak")
SHORTCUT = os.environ.get("OJUNY_SHORTCUT_COMMAND", "ojuny-console-shortcut")
STEAM = os.environ.get("OJUNY_STEAM_COMMAND", "steam")
POLL_INTERVAL = 2

HOME = Path.home()
DATA_HOME = Path(os.environ.get("XDG_DATA_HOME") or (HOME / ".local/share"))
STATE_HOME = Path(os.environ.get("XDG_STATE_HOME") or (HOME / ".local/state"))
STATE_FILE = STATE_HOME / "ojuny-console" / "flatpak-shortcuts.json"
WRAPPER_DIR = DATA_HOME / "ojuny-console" / "flatpak"
LAUNCHER_DIR = DATA_HOME / "applications" / "steam-add-nonsteam-game"
FLATPAK_ROOTS = [DATA_HOME / "flatpak", Path("/var/lib/flatpak")]
STEAM_ROOTS = [
    DATA_HOME / "Steam",
    HOME / ".steam/steam",
    HOME / ".var/app/com.valvesoftware.Steam/data/Steam",
    HOME / ".var/app/com.valvesoftware.Steam/.local/share/Steam",
]


def steam_pids() -> list[int]:
    result = subprocess.run(
        ["pgrep", "-x", "steam"],
        capture_output=True,
        text=True,
        check=False,
    )
    pids: list[int] = []
    for line in result.stdout.splitlines():
        line = line.strip()
        if line.isdigit():
            pids.append(int(line))
    pids.sort()
    return pids


def steam_session() -> str | None:
    pids = steam_pids()
    if not pids:
        return None
    pid = pids[0]
    try:
        stat = Path(f"/proc/{pid}/stat").read_text(encoding="utf-8", errors="replace")
        fields = stat[stat.rfind(")") + 2 :].split()
        return f"{pid}:{fields[19]}"
    except (OSError, IndexError):
        return str(pid)


def flatpak_apps() -> dict[str, str]:
    result = subprocess.run(
        [FLATPAK, "list", "--app", "--columns=application,name"],
        capture_output=True,
        text=True,
        check=False,
    )
    if result.returncode != 0:
        return {}
    apps: dict[str, str] = {}
    for line in result.stdout.splitlines():
        if not line.strip():
            continue
        parts = line.split("\t", 1)
        app_id = parts[0].strip()
        if not app_id:
            continue
        name = parts[1].strip() if len(parts) > 1 and parts[1].strip() else app_id
        apps[app_id] = name
    return apps


def desktop_value(value: str) -> str:
    return (
        value.replace("\\", "\\\\")
        .replace("\n", "\\n")
        .replace("\r", "\\r")
        .replace("\t", "\\t")
    )


def desktop_exec_arg(value: str) -> str:
    escaped = (
        value.replace("\\", "\\\\")
        .replace('"', '\\"')
        .replace("`", "\\`")
        .replace("$", "\\$")
    )
    return f'"{escaped}"'


def write_if_changed(path: Path, content: str, mode: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    try:
        if path.read_text(encoding="utf-8") == content:
            return
    except OSError:
        pass
    temporary = path.with_name(f".{path.name}.ojuny-tmp")
    temporary.write_text(content, encoding="utf-8")
    os.chmod(temporary, mode)
    os.replace(temporary, path)


def find_desktop_entry(app_id: str) -> Path | None:
    for root in FLATPAK_ROOTS:
        path = root / "exports/share/applications" / f"{app_id}.desktop"
        if path.is_file():
            return path
    return None


def find_icon(app_id: str, desktop_path: Path | None) -> Path | None:
    icon_name = app_id
    if desktop_path is not None:
        desktop = configparser.RawConfigParser(interpolation=None, strict=False)
        desktop.optionxform = str
        try:
            desktop.read(desktop_path, encoding="utf-8")
            icon_name = desktop.get("Desktop Entry", "Icon", fallback=app_id).strip() or app_id
        except (configparser.Error, OSError, UnicodeError):
            pass
    if os.path.isabs(icon_name):
        icon = Path(icon_name)
        if icon.is_file():
            return icon

    candidates: list[Path] = []
    for root in FLATPAK_ROOTS:
        icons = root / "exports/share/icons/hicolor"
        if not icons.is_dir():
            continue
        for size_dir in icons.iterdir():
            if not size_dir.is_dir():
                continue
            for name in (icon_name, app_id):
                path = size_dir / "apps" / f"{name}.png"
                if path.is_file():
                    candidates.append(path)
    if not candidates:
        return None

    def size_value(path: Path) -> int:
        match = re.match(r"(\d+)x(\d+)", path.parent.parent.name)
        return int(match.group(1)) if match else 0

    return max(candidates, key=size_value)


def app_id_variants(exe: str, name: str) -> set[int]:
    result: set[int] = set()
    for candidate in (f'"{exe}"', exe):
        value = (zlib.crc32((candidate + name).encode("utf-8")) & 0xFFFFFFFF) | 0x80000000
        result.add(value)
    return result


def steam_config_dirs():
    seen: set[Path] = set()
    for root in STEAM_ROOTS:
        userdata = root / "userdata"
        if not userdata.is_dir():
            continue
        for entry in userdata.iterdir():
            if not entry.is_dir() or not entry.name.isdigit():
                continue
            config = entry / "config"
            if not config.is_dir():
                continue
            resolved = config.resolve()
            if resolved in seen:
                continue
            seen.add(resolved)
            yield config


def copy_icon(icon: Path | None, name: str, exe_candidates: list[str]) -> None:
    if icon is None or icon.suffix.lower() != ".png":
        return
    try:
        icon_bytes = icon.read_bytes()
    except OSError:
        return
    for config in steam_config_dirs():
        grid = config / "grid"
        for exe in exe_candidates:
            for app_id in app_id_variants(exe, name):
                destination = grid / f"{app_id}_icon.png"
                try:
                    if destination.is_file() and destination.read_bytes() == icon_bytes:
                        continue
                    grid.mkdir(parents=True, exist_ok=True)
                    shutil.copyfile(icon, destination)
                except OSError:
                    pass


def shortcut_contains(wrapper: Path) -> bool:
    needle = os.fsencode(str(wrapper))
    for config in steam_config_dirs():
        try:
            if needle in (config / "shortcuts.vdf").read_bytes():
                return True
        except OSError:
            continue
    return False


def load_state() -> tuple[str | None, dict[str, str]]:
    try:
        data = json.loads(STATE_FILE.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None, {}
    if not isinstance(data, dict):
        return None, {}
    session = data.get("session")
    apps = data.get("apps")
    if not isinstance(session, str) or not isinstance(apps, dict):
        return None, {}
    if not all(isinstance(key, str) and isinstance(value, str) for key, value in apps.items()):
        return None, {}
    return session, apps


def save_state(session: str | None, apps: dict[str, str]) -> None:
    STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
    temporary = STATE_FILE.with_name(f".{STATE_FILE.name}.ojuny-tmp")
    payload = {"session": session, "apps": apps if session is not None else {}}
    temporary.write_text(json.dumps(payload, indent=2, sort_keys=True), encoding="utf-8")
    os.replace(temporary, STATE_FILE)


def add_live(desktop: Path) -> bool:
    sentinel = Path(tempfile.gettempdir()) / "addnonsteamgamefile"
    try:
        sentinel.touch(mode=0o600, exist_ok=True)
        url = "steam://addnonsteamgame/" + quote(str(desktop), safe="")
        result = subprocess.run(
            [STEAM, url],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
            timeout=15,
        )
        return result.returncode == 0
    except subprocess.TimeoutExpired:
        return True
    except OSError:
        return False


def sync_pending(
    apps: dict[str, str],
    pending: set[str],
    live: bool,
    live_added: dict[str, str],
) -> set[str]:
    remaining: set[str] = set()
    for app_id in sorted(pending):
        name = apps.get(app_id)
        if name is None:
            continue
        wrapper = WRAPPER_DIR / app_id
        desktop = LAUNCHER_DIR / f"{app_id}.desktop"
        desktop_entry = find_desktop_entry(app_id)
        icon = find_icon(app_id, desktop_entry)

        wrapper_text = (
            "#!/bin/sh\n"
            "unset WAYLAND_DISPLAY\n"
            f"exec {shlex.quote(FLATPAK)} run {shlex.quote(app_id)} \"$@\"\n"
        )
        write_if_changed(wrapper, wrapper_text, 0o755)

        desktop_text = (
            "[Desktop Entry]\n"
            "Type=Application\n"
            f"Name={desktop_value(name)}\n"
            f"Exec={desktop_exec_arg(str(wrapper))}\n"
            f"Icon={desktop_value(str(icon) if icon is not None else app_id)}\n"
            "Terminal=false\n"
        )
        write_if_changed(desktop, desktop_text, 0o644)

        copy_icon(icon, name, [str(wrapper), str(desktop), FLATPAK])

        if shortcut_contains(wrapper):
            live_added.pop(app_id, None)
            continue
        if live:
            if app_id in live_added:
                continue
            if add_live(desktop):
                live_added[app_id] = name
            else:
                remaining.add(app_id)
        else:
            command = [SHORTCUT, "--name", name, "--exe", str(wrapper)]
            if icon is not None:
                command += ["--icon", str(icon)]
            result = subprocess.run(
                command,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                check=False,
            )
            if result.returncode == 0 and shortcut_contains(wrapper):
                live_added.pop(app_id, None)
            else:
                remaining.add(app_id)
    return remaining


def main() -> int:
    session = steam_session()
    saved_session, saved_apps = load_state()
    live_added = saved_apps if session is not None and saved_session == session else {}
    saved_live = dict(live_added)
    previous: dict[str, str] | None = None
    pending: set[str] = set()
    while True:
        apps = flatpak_apps()
        if apps != previous:
            previous = apps
            pending = set(apps)
        current_session = steam_session()
        if current_session != session:
            session = current_session
            if session is None:
                live_added = {}
            else:
                saved_session, saved_apps = load_state()
                live_added = saved_apps if saved_session == session else {}
            saved_live = dict(live_added)
            pending = set(apps)
        if pending:
            pending = sync_pending(apps, pending, session is not None, live_added)
            if session is not None and live_added != saved_live:
                save_state(session, live_added)
                saved_live = dict(live_added)
        time.sleep(POLL_INTERVAL)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
