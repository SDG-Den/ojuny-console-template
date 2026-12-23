#!/usr/bin/env python3
from __future__ import annotations

import os
import select
import signal
import subprocess
import time

import evdev
from evdev import InputDevice, UInput, ecodes

VIRTUAL_PREFIX = "Microsoft X-Box 360 pad"
OWN_NAME = "Ojuny Console Gamepad Desktop"
DEADZONE = 6000
POINTER_SPEED = 1100.0
SCROLL_RATE = 12.0
TRIGGER_THRESHOLD = 128
STEAM_COMMAND = os.environ.get("OJUNY_STEAM_COMMAND", "steam")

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


def is_gamepad(device: InputDevice) -> bool:
    try:
        capabilities = device.capabilities()
    except OSError:
        return False
    keys = set(capabilities.get(ecodes.EV_KEY, []))
    axes = {item[0] if isinstance(item, tuple) else item for item in capabilities.get(ecodes.EV_ABS, [])}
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


class Runner:
    def __init__(self, devices: list[InputDevice], ui: UInput) -> None:
        self.devices = devices
        self.ui = ui
        self.pressed: set[tuple[int, int]] = set()
        self.dpad_keys: set[int] = set()
        self.axes = {ecodes.ABS_X: 0, ecodes.ABS_Y: 0, ecodes.ABS_RX: 0, ecodes.ABS_RY: 0}
        self.hat = [0, 0]
        self.move_x = 0.0
        self.move_y = 0.0
        self.scroll_x = 0.0
        self.scroll_y = 0.0
        self.running = True

    def stop(self, _signum: int, _frame: object) -> None:
        self.running = False

    def handle_hat(self) -> None:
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

    def axis_value(self, value: int) -> float:
        if abs(value) < DEADZONE:
            return 0.0
        return value / 32768.0

    def emit_pointer(self, dt: float) -> None:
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
            if not self.devices:
                time.sleep(0.2)
                self.devices = find_devices()
                continue
            try:
                readable, _, _ = select.select([device.fd for device in self.devices], [], [], 0.02)
            except OSError:
                readable = []
            for device in list(self.devices):
                if device.fd not in readable:
                    continue
                try:
                    events = list(device.read())
                except OSError:
                    self.devices.remove(device)
                    device.close()
                    continue
                for event in events:
                    self.handle_event(event)
            now = time.monotonic()
            dt = min(now - last_tick, 0.1)
            last_tick = now
            self.emit_pointer(dt)
            self.emit_scroll(dt)

    def close(self) -> None:
        for event_type, code in list(self.pressed):
            self.ui.write(event_type, code, 0)
        for key in self.dpad_keys:
            self.ui.write(ecodes.EV_KEY, key, 0)
        if self.pressed or self.dpad_keys:
            self.ui.syn()
        for device in self.devices:
            try:
                device.close()
            except OSError:
                pass
        self.ui.close()


def main() -> int:
    devices = wait_for_devices()
    if not devices:
        return 0
    ui = UInput(
        UI_EVENTS,
        name=OWN_NAME,
        bustype=ecodes.BUS_USB,
        vendor=0x1D6B,
        product=0x0101,
        version=1,
    )
    runner = Runner(devices, ui)
    try:
        runner.run()
    finally:
        runner.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
