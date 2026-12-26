#!/usr/bin/env python3
from __future__ import annotations

import argparse
import os
import select
import signal
import subprocess
import time
import zlib
from pathlib import Path

import evdev
from evdev import InputDevice, UInput, ecodes
from Xlib import X, display as xdisplay, error as xerror

VIRTUAL_PREFIX = "Microsoft X-Box 360 pad"
OWN_NAME = "Ojuny Console Gamepad Desktop"
DEADZONE = 6000
POINTER_SPEED = 1100.0
SCROLL_RATE = 12.0
TRIGGER_THRESHOLD = 128
STEAM_COMMAND = os.environ.get("OJUNY_STEAM_COMMAND", "steam")
FOCUS_POLL_INTERVAL = 0.1
X_CONNECT_RETRY = 1.0
TOUCH_GRACE = 0.5

TOUCH_AXES = (
    ecodes.ABS_MT_POSITION_X,
    ecodes.ABS_MT_POSITION_Y,
    ecodes.ABS_MT_SLOT,
)

BUTTON_MAP = {
    ecodes.BTN_SOUTH: (ecodes.EV_KEY, ecodes.KEY_ESC),
    ecodes.BTN_EAST: (ecodes.EV_KEY, ecodes.KEY_ENTER),
    ecodes.BTN_NORTH: (ecodes.EV_KEY, ecodes.KEY_TAB),
    ecodes.BTN_TL: (ecodes.EV_KEY, ecodes.BTN_BACK),
    ecodes.BTN_TR: (ecodes.EV_KEY, ecodes.BTN_FORWARD),
}

TRIGGER_MAP = {
    ecodes.ABS_Z: (ecodes.EV_KEY, ecodes.BTN_LEFT),
    ecodes.ABS_RZ: (ecodes.EV_KEY, ecodes.BTN_RIGHT),
}

STEAM_URLS = {
    ecodes.BTN_WEST: "steam://open/keyboard",
}

DPAD_KEYS = {
    (-1, 0): ecodes.KEY_LEFT,
    (1, 0): ecodes.KEY_RIGHT,
    (0, -1): ecodes.KEY_UP,
    (0, 1): ecodes.KEY_DOWN,
}

UI_EVENTS = {
    ecodes.EV_KEY: [
        ecodes.BTN_LEFT,
        ecodes.BTN_RIGHT,
        ecodes.KEY_ENTER,
        ecodes.KEY_ESC,
        ecodes.KEY_SPACE,
        ecodes.KEY_UP,
        ecodes.KEY_DOWN,
        ecodes.KEY_LEFT,
        ecodes.KEY_RIGHT,
        ecodes.KEY_TAB,
        ecodes.BTN_BACK,
        ecodes.BTN_FORWARD,
    ],
    ecodes.EV_REL: [ecodes.REL_X, ecodes.REL_Y, ecodes.REL_WHEEL, ecodes.REL_HWHEEL],
}


def capabilities(device: InputDevice) -> dict:
    try:
        return device.capabilities()
    except OSError:
        return {}


def capability_axes(capabilities_map: dict) -> set[int]:
    items = capabilities_map.get(ecodes.EV_ABS, [])
    return {item[0] if isinstance(item, tuple) else item for item in items}


def device_properties(device: InputDevice) -> set[int]:
    try:
        return set(device.input_props())
    except (AttributeError, OSError):
        return set()


def is_touchscreen(device: InputDevice) -> bool:
    caps = capabilities(device)
    keys = set(caps.get(ecodes.EV_KEY, []))
    axes = capability_axes(caps)
    if ecodes.BTN_TOUCH in keys:
        return True
    if any(axis in axes for axis in TOUCH_AXES):
        return True
    direct = getattr(ecodes, "INPUT_PROP_DIRECT", 0x01)
    return direct in device_properties(device)


def is_gamepad(device: InputDevice) -> bool:
    caps = capabilities(device)
    keys = set(caps.get(ecodes.EV_KEY, []))
    axes = capability_axes(caps)
    if ecodes.BTN_TOUCH in keys:
        return False
    if any(axis in axes for axis in TOUCH_AXES):
        return False
    return ecodes.BTN_SOUTH in keys and ecodes.ABS_X in axes


def find_devices() -> list[InputDevice]:
    candidates: list[InputDevice] = []
    for path in evdev.list_devices():
        try:
            device = InputDevice(path)
        except OSError:
            continue
        if device.name == OWN_NAME or not is_gamepad(device):
            device.close()
            continue
        candidates.append(device)

    virtual = [device for device in candidates if device.name.startswith(VIRTUAL_PREFIX)]
    if virtual:
        for device in candidates:
            if device not in virtual:
                device.close()
        return virtual
    return candidates


def find_touch_devices() -> list[InputDevice]:
    devices: list[InputDevice] = []
    for path in evdev.list_devices():
        try:
            device = InputDevice(path)
        except OSError:
            continue
        if device.name == OWN_NAME or not is_touchscreen(device):
            device.close()
            continue
        devices.append(device)
    return devices


def wait_for_devices(timeout: float = 5.0) -> list[InputDevice]:
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        devices = find_devices()
        if any(device.name.startswith(VIRTUAL_PREFIX) for device in devices):
            return devices
        for device in devices:
            device.close()
        time.sleep(0.2)
    return find_devices()


def process_in_tree(pid: int, target: int) -> bool:
    seen: set[int] = set()
    current = pid
    while current > 1 and current not in seen:
        if current == target:
            return True
        seen.add(current)
        try:
            stat = Path(f"/proc/{current}/stat").read_text(encoding="utf-8", errors="replace")
            fields = stat[stat.rfind(")") + 2 :].split()
            current = int(fields[1])
        except (OSError, ValueError, IndexError):
            return False
    return False


class FocusMonitor:
    ATOM_NAMES = (
        "_NET_ACTIVE_WINDOW",
        "_NET_WM_PID",
        "WM_CLIENT_LEADER",
        "GAMESCOPE_FOCUSED_APP",
        "GAMESCOPE_FOCUSED_WINDOW",
    )

    def __init__(self, app_pid: int, app_id: int | None = None) -> None:
        self.app_pid = app_pid
        self.app_id = app_id
        self.display = None
        self.atoms: dict[str, int] = {}
        self.next_connect = 0.0

    def connect(self) -> bool:
        if self.display is not None:
            return True
        now = time.monotonic()
        if now < self.next_connect:
            return False
        self.next_connect = now + X_CONNECT_RETRY
        try:
            display = xdisplay.Display()
        except Exception:
            return False
        try:
            atoms: dict[str, int] = {}
            for name in self.ATOM_NAMES:
                atom = display.intern_atom(name, only_if_exists=True)
                if atom:
                    atoms[name] = atom
        except Exception:
            try:
                display.close()
            except Exception:
                pass
            return False
        self.display = display
        self.atoms = atoms
        return True

    def close(self) -> None:
        if self.display is not None:
            try:
                self.display.close()
            except Exception:
                pass
        self.display = None
        self.atoms = {}

    def property_value(self, window, atom: int | None) -> int | None:
        if atom is None:
            return None
        try:
            prop = window.get_full_property(atom, X.AnyPropertyType)
        except (xerror.XError, OSError):
            return None
        if prop is None or not prop.value:
            return None
        try:
            return int(prop.value[0])
        except (TypeError, ValueError):
            return None

    def window_pid(self, window_id: int | None) -> int | None:
        if window_id is None or window_id <= 1 or self.display is None:
            return None
        try:
            window = self.display.create_resource_object("window", int(window_id))
        except Exception:
            return None
        seen: set[int] = set()
        for _ in range(8):
            if window is None:
                return None
            identifier = getattr(window, "id", None)
            if identifier is None or identifier in (0, 1) or identifier in seen:
                return None
            seen.add(identifier)
            pid = self.property_value(window, self.atoms.get("_NET_WM_PID"))
            if pid:
                return pid
            leader = self.property_value(window, self.atoms.get("WM_CLIENT_LEADER"))
            if leader and leader != identifier:
                try:
                    leader_window = self.display.create_resource_object("window", leader)
                    pid = self.property_value(leader_window, self.atoms.get("_NET_WM_PID"))
                except Exception:
                    pid = None
                if pid:
                    return pid
            try:
                parent = window.query_tree().parent
            except (xerror.XError, OSError):
                return None
            window = parent
        return None

    def focused_pid(self) -> int | None:
        if self.display is None:
            return None
        root = self.display.screen().root
        gamescope_atom = self.atoms.get("GAMESCOPE_FOCUSED_WINDOW")
        if gamescope_atom is not None:
            focused = self.property_value(root, gamescope_atom)
            if focused is not None:
                return self.window_pid(focused)
        try:
            focus = self.display.get_input_focus().focus
        except (xerror.XError, OSError):
            focus = None
        if focus not in (None, X.NONE, X.PointerRoot):
            focus_id = getattr(focus, "id", focus)
            if isinstance(focus_id, int):
                pid = self.window_pid(focus_id)
                if pid:
                    return pid
        active = self.property_value(root, self.atoms.get("_NET_ACTIVE_WINDOW"))
        if active is not None:
            return self.window_pid(active)
        return None

    def focused_app(self) -> int | None:
        if self.display is None:
            return None
        atom = self.atoms.get("GAMESCOPE_FOCUSED_APP")
        if atom is None:
            return None
        return self.property_value(self.display.screen().root, atom)

    def app_active(self) -> bool:
        if not self.connect():
            return False
        try:
            pid = self.focused_pid()
            if pid is not None:
                return process_in_tree(pid, self.app_pid)
            if self.app_id is not None:
                focused_app = self.focused_app()
                if focused_app is not None and (focused_app & 0xFFFFFFFF) == self.app_id:
                    return True
            return False
        except Exception:
            self.close()
            return False


def update_key(ui: UInput, pressed: set[tuple[int, int]], target: tuple[int, int], value: int) -> None:
    if value == 0:
        if target in pressed:
            ui.write(target[0], target[1], 0)
            ui.syn()
            pressed.remove(target)
    elif target not in pressed:
        ui.write(target[0], target[1], 1)
        ui.syn()
        pressed.add(target)


def create_uinput() -> UInput:
    return UInput(
        UI_EVENTS,
        name=OWN_NAME,
        bustype=ecodes.BUS_USB,
        vendor=0x1D6B,
        product=0x0101,
        version=1,
    )


class Runner:
    def __init__(
        self,
        devices: list[InputDevice],
        touch_devices: list[InputDevice],
        focus: FocusMonitor,
        app_pid: int,
    ) -> None:
        self.devices = devices
        self.touch_devices = touch_devices
        self.focus = focus
        self.app_pid = app_pid
        self.ui: UInput | None = None
        self.pressed: set[tuple[int, int]] = set()
        self.dpad_keys: set[int] = set()
        self.axes = {ecodes.ABS_X: 0, ecodes.ABS_Y: 0, ecodes.ABS_RX: 0, ecodes.ABS_RY: 0}
        self.hat = [0, 0]
        self.move_x = 0.0
        self.move_y = 0.0
        self.scroll_x = 0.0
        self.scroll_y = 0.0
        self.running = True
        self.foreground = False
        self.active_state = False
        self.touch_down = False
        self.touch_until = 0.0
        self.next_focus_check = 0.0

    def stop(self, _signum: int, _frame: object) -> None:
        self.running = False

    def reset_state(self) -> None:
        self.axes = {ecodes.ABS_X: 0, ecodes.ABS_Y: 0, ecodes.ABS_RX: 0, ecodes.ABS_RY: 0}
        self.hat = [0, 0]
        self.move_x = 0.0
        self.move_y = 0.0
        self.scroll_x = 0.0
        self.scroll_y = 0.0

    def release_pressed(self) -> None:
        if self.ui is None:
            self.pressed.clear()
            self.dpad_keys.clear()
            return
        changed = False
        for event_type, code in list(self.pressed):
            self.ui.write(event_type, code, 0)
            changed = True
        for key in list(self.dpad_keys):
            self.ui.write(ecodes.EV_KEY, key, 0)
            changed = True
        if changed:
            self.ui.syn()
        self.pressed.clear()
        self.dpad_keys.clear()

    def open_ui(self) -> bool:
        if self.ui is not None:
            return True
        try:
            self.ui = create_uinput()
            return True
        except OSError:
            self.ui = None
            return False

    def close_ui(self) -> None:
        if self.ui is None:
            self.pressed.clear()
            self.dpad_keys.clear()
            return
        self.release_pressed()
        try:
            self.ui.close()
        except OSError:
            pass
        self.ui = None

    def handle_hat(self) -> None:
        if self.ui is None:
            return
        desired = set()
        for (x, y), key in DPAD_KEYS.items():
            if self.hat[0] == x and self.hat[1] == y:
                desired.add(key)
        changed = False
        for key in self.dpad_keys - desired:
            self.ui.write(ecodes.EV_KEY, key, 0)
            self.dpad_keys.remove(key)
            changed = True
        for key in desired - self.dpad_keys:
            self.ui.write(ecodes.EV_KEY, key, 1)
            self.dpad_keys.add(key)
            changed = True
        if changed:
            self.ui.syn()

    def handle_event(self, event: evdev.InputEvent) -> None:
        if self.ui is None:
            return
        if event.type == ecodes.EV_ABS:
            if event.code in TRIGGER_MAP:
                target = TRIGGER_MAP[event.code]
                update_key(
                    self.ui,
                    self.pressed,
                    target,
                    1 if event.value >= TRIGGER_THRESHOLD else 0,
                )
            elif event.code in self.axes:
                self.axes[event.code] = event.value
            elif event.code == ecodes.ABS_HAT0X:
                self.hat[0] = event.value
                self.handle_hat()
            elif event.code == ecodes.ABS_HAT0Y:
                self.hat[1] = event.value
                self.handle_hat()
        elif event.type == ecodes.EV_KEY and event.code in STEAM_URLS:
            if event.value == 1:
                subprocess.Popen(
                    [STEAM_COMMAND, STEAM_URLS[event.code]],
                    stdin=subprocess.DEVNULL,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                )
        elif event.type == ecodes.EV_KEY and event.code in BUTTON_MAP:
            update_key(self.ui, self.pressed, BUTTON_MAP[event.code], event.value)

    def touch_event(self, event: evdev.InputEvent, now: float) -> None:
        if event.type == ecodes.EV_KEY and event.code == ecodes.BTN_TOUCH:
            if event.value == 1:
                self.touch_down = True
            elif event.value == 0:
                self.touch_down = False
                self.touch_until = max(self.touch_until, now + TOUCH_GRACE)
            return
        if event.type in (ecodes.EV_ABS, ecodes.EV_KEY):
            self.touch_until = max(self.touch_until, now + TOUCH_GRACE)

    def update_focus(self, now: float) -> None:
        if now < self.next_focus_check:
            return
        self.next_focus_check = now + FOCUS_POLL_INTERVAL
        self.foreground = self.focus.app_active()
        if self.foreground:
            self.open_ui()
        else:
            self.close_ui()
            self.reset_state()

    def drain_touch(self, readable: list[int], now: float) -> None:
        for device in list(self.touch_devices):
            if device.fd not in readable:
                continue
            try:
                events = list(device.read())
            except OSError:
                self.touch_devices.remove(device)
                device.close()
                self.touch_down = False
                self.touch_until = 0.0
                continue
            for event in events:
                self.touch_event(event, now)

    def is_active(self, now: float) -> bool:
        return (
            self.foreground
            and self.ui is not None
            and not self.touch_down
            and now >= self.touch_until
        )

    def axis_value(self, value: int) -> float:
        if abs(value) < DEADZONE:
            return 0.0
        return value / 32768.0

    def emit_pointer(self, dt: float) -> None:
        if self.ui is None:
            return
        self.move_x += self.axis_value(self.axes[ecodes.ABS_RX]) * POINTER_SPEED * dt
        self.move_y += self.axis_value(self.axes[ecodes.ABS_RY]) * POINTER_SPEED * dt
        dx = int(self.move_x)
        dy = int(self.move_y)
        if dx == 0 and dy == 0:
            return
        self.move_x -= dx
        self.move_y -= dy
        self.ui.write(ecodes.EV_REL, ecodes.REL_X, dx)
        self.ui.write(ecodes.EV_REL, ecodes.REL_Y, dy)
        self.ui.syn()

    def emit_scroll(self, dt: float) -> None:
        if self.ui is None:
            return
        self.scroll_x += self.axis_value(self.axes[ecodes.ABS_X]) * SCROLL_RATE * dt
        self.scroll_y -= self.axis_value(self.axes[ecodes.ABS_Y]) * SCROLL_RATE * dt
        steps_x = int(self.scroll_x)
        steps_y = int(self.scroll_y)
        if steps_x == 0 and steps_y == 0:
            return
        self.scroll_x -= steps_x
        self.scroll_y -= steps_y
        if steps_x:
            self.ui.write(ecodes.EV_REL, ecodes.REL_HWHEEL, steps_x)
        if steps_y:
            self.ui.write(ecodes.EV_REL, ecodes.REL_WHEEL, steps_y)
        self.ui.syn()

    def run(self) -> None:
        signal.signal(signal.SIGTERM, self.stop)
        signal.signal(signal.SIGINT, self.stop)
        last_tick = time.monotonic()
        while self.running:
            now = time.monotonic()
            self.update_focus(now)
            if not self.devices:
                time.sleep(0.2)
                self.devices = find_devices()
                continue
            fds = [device.fd for device in self.devices] + [device.fd for device in self.touch_devices]
            try:
                readable, _, _ = select.select(fds, [], [], 0.02)
            except OSError:
                readable = []
            self.drain_touch(readable, now)
            active = self.is_active(now)
            if active != self.active_state:
                self.active_state = active
                self.release_pressed()
                self.reset_state()
            for device in list(self.devices):
                if device.fd not in readable:
                    continue
                try:
                    events = list(device.read())
                except OSError:
                    self.devices.remove(device)
                    device.close()
                    continue
                if active and self.ui is not None:
                    for event in events:
                        self.handle_event(event)
            now = time.monotonic()
            dt = min(now - last_tick, 0.1)
            last_tick = now
            if active and self.ui is not None:
                self.emit_pointer(dt)
                self.emit_scroll(dt)

    def close(self) -> None:
        self.close_ui()
        for device in self.devices + self.touch_devices:
            try:
                device.close()
            except OSError:
                pass
        self.devices = []
        self.touch_devices = []
        self.focus.close()


def parse_arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pid", type=int, default=None)
    parser.add_argument("--name")
    parser.add_argument("--exe")
    return parser.parse_args()


def shortcut_appid(exe: str, name: str) -> int:
    quoted = f'"{exe}"'
    return (zlib.crc32((quoted + name).encode("utf-8")) & 0xFFFFFFFF) | 0x80000000


def main() -> int:
    arguments = parse_arguments()
    app_pid = arguments.pid if arguments.pid is not None else os.getppid()
    app_id = None
    if arguments.name and arguments.exe:
        app_id = shortcut_appid(os.path.abspath(os.path.expanduser(arguments.exe)), arguments.name)
    devices = wait_for_devices()
    if not devices:
        return 0
    touch_devices = find_touch_devices()
    focus = FocusMonitor(app_pid, app_id)
    runner = Runner(devices, touch_devices, focus, app_pid)
    try:
        runner.run()
    finally:
        runner.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
