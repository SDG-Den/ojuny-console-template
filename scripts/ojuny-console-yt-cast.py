#!/usr/bin/env python3
"""DIAL and YouTube Lounge receiver for the Android YouTube app."""

from __future__ import annotations

import json
import os
import queue
import random
import re
import signal
import socket
import ssl
import struct
import threading
import time
import urllib.parse
import urllib.request
import uuid
from email.utils import formatdate
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from xml.sax.saxutils import escape

RUNTIME = Path(
    os.environ.get("OJUNY_CAST_RUNTIME_DIR")
    or (Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "ojuny-console-cast")
)
RUNTIME.mkdir(parents=True, exist_ok=True)

NAME = os.environ.get("OJUNY_CAST_NAME") or "Ojuny Console"
PORT = int(os.environ.get("OJUNY_YT_CAST_PORT", "8099"))
MANAGER_SOCKET = Path(
    os.environ.get("OJUNY_CAST_MANAGER_SOCKET") or (RUNTIME / "control.sock")
)
MPV_SOCKET = Path(os.environ.get("OJUNY_MPV_SOCKET") or (RUNTIME / "mpv.sock"))

PAIRING_BASE = "https://www.youtube.com/api/lounge/pairing"
BIND_URL = "https://www.youtube.com/api/lounge/bc/bind"
DIAL_ST = "urn:dial-multiscreen-org:service:dial:1"
DIAL_DEVICE_ST = "urn:dial-multiscreen-org:device:dial:1"
SSDP_ADDR = ("239.255.255.250", 1900)

SSL_CONTEXT = ssl.create_default_context()


def log(message: str) -> None:
    print(f"[ojuny-yt-cast] {message}", flush=True)


def local_ip() -> str:
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        sock.connect(("8.8.8.8", 80))
        return sock.getsockname()[0]
    except OSError:
        return "127.0.0.1"
    finally:
        sock.close()


def load_or_create(path: Path, factory) -> str:
    try:
        value = path.read_text(encoding="utf-8").strip()
        if value:
            return value
    except OSError:
        pass
    value = factory()
    path.write_text(value + "\n", encoding="utf-8")
    return value


def post_form(url: str, fields: list[tuple[str, str]] | dict[str, str], timeout: int = 20) -> tuple[int, str]:
    body = urllib.parse.urlencode(fields).encode("utf-8")
    request = urllib.request.Request(
        url,
        data=body,
        headers={"Content-Type": "application/x-www-form-urlencoded"},
        method="POST",
    )
    with urllib.request.urlopen(request, timeout=timeout, context=SSL_CONTEXT) as response:
        return response.status, response.read().decode("utf-8", "replace")


def get_text(url: str, timeout: int = 20) -> str:
    with urllib.request.urlopen(url, timeout=timeout, context=SSL_CONTEXT) as response:
        return response.read().decode("utf-8", "replace").strip()


def generate_screen_id() -> tuple[str, str]:
    url = f"{PAIRING_BASE}/generate_screen_id?enable_screen_id_secret_generation=true"
    text = get_text(url)
    try:
        data = json.loads(text)
    except ValueError:
        return text, ""
    if isinstance(data, dict) and data.get("screenId"):
        return str(data["screenId"]), str(data.get("screenIdSecret") or "")
    return text, ""


def load_screen_credentials() -> tuple[str, str]:
    id_path = RUNTIME / "screen.id"
    secret_path = RUNTIME / "screen.secret"
    try:
        screen_id = id_path.read_text(encoding="utf-8").strip()
        screen_secret = secret_path.read_text(encoding="utf-8").strip()
    except OSError:
        screen_id = ""
        screen_secret = ""
    if not screen_id or not screen_secret:
        screen_id, screen_secret = generate_screen_id()
        id_path.write_text(screen_id + "\n", encoding="utf-8")
        secret_path.write_text(screen_secret + "\n", encoding="utf-8")
    return screen_id, screen_secret


def get_lounge_token(screen_id: str) -> str:
    status, body = post_form(
        f"{PAIRING_BASE}/get_lounge_token_batch",
        {"screen_ids": screen_id},
    )
    if status // 100 != 2:
        raise RuntimeError(f"get_lounge_token_batch returned {status}: {body}")
    data = json.loads(body)
    screens = data.get("screens") or []
    if not screens:
        raise RuntimeError(f"missing lounge token in response: {body}")
    return str(screens[0]["loungeToken"])


def register_pairing_code(
    screen_id: str,
    screen_secret: str,
    device_id: str,
    screen_name: str,
    code: str,
) -> None:
    fields = [
        ("access_type", "permanent"),
        ("app", "ytcr"),
        ("pairing_code", code),
        ("screen_id", screen_id),
        ("screen_name", screen_name),
        ("device_id", device_id),
    ]
    if screen_secret:
        fields.extend(
            [
                ("screenIdSecret", screen_secret),
                ("screen_id_secret", screen_secret),
                ("enforce_screen_id_secret_validation", "true"),
            ]
        )
    status, body = post_form(f"{PAIRING_BASE}/register_pairing_code", fields)
    if status // 100 != 2:
        raise RuntimeError(f"register_pairing_code returned {status}: {body}")
    log(f"registered pairing code {code}")


def parse_messages(raw: object) -> list[tuple[int, str, dict[str, str]]]:
    messages: list[tuple[int, str, dict[str, str]]] = []
    if not isinstance(raw, list):
        return messages
    for entry in raw:
        if not isinstance(entry, list) or len(entry) < 2 or not isinstance(entry[1], list):
            continue
        inner = entry[1]
        if not inner:
            continue
        command = str(inner[0])
        args: dict[str, str] = {}
        if len(inner) > 1:
            value = inner[1]
            if isinstance(value, dict):
                for key, item in value.items():
                    if isinstance(item, str):
                        args[str(key)] = item
                    elif isinstance(item, (dict, list)):
                        args[str(key)] = json.dumps(item)
                    elif item is None:
                        args[str(key)] = ""
                    else:
                        args[str(key)] = str(item).lower() if isinstance(item, bool) else str(item)
            elif isinstance(value, str):
                args[""] = value
            elif value is not None:
                args[""] = str(value).lower() if isinstance(value, bool) else str(value)
        try:
            index = int(entry[0])
        except (TypeError, ValueError):
            index = 0
        messages.append((index, command, args))
    return messages


class ChunkParser:
    def __init__(self) -> None:
        self.buffer = b""

    def feed(self, data: bytes) -> list[tuple[int, str, dict[str, str]]]:
        self.buffer += data
        messages: list[tuple[int, str, dict[str, str]]] = []
        while True:
            self.buffer = self.buffer.lstrip(b" \r\n")
            if not self.buffer:
                break
            newline = self.buffer.find(b"\n")
            if newline < 0:
                break
            try:
                length = int(self.buffer[:newline].decode("utf-8").strip())
            except (ValueError, UnicodeDecodeError):
                self.buffer = self.buffer[newline + 1 :]
                continue
            start = newline + 1
            end = start + length
            if len(self.buffer) < end:
                break
            chunk = self.buffer[start:end]
            self.buffer = self.buffer[end:]
            try:
                messages.extend(parse_messages(json.loads(chunk.decode("utf-8"))))
            except (ValueError, UnicodeDecodeError):
                continue
        return messages


def encode_outgoing(messages: list[tuple[str, list[tuple[str, str]]]], offset: int) -> str:
    parts = [f"count={len(messages)}", f"ofs={offset}"]
    for index, (command, args) in enumerate(messages):
        parts.append(f"req{index}__sc={urllib.parse.quote(command, safe='')}")
        for key, value in args:
            parts.append(f"req{index}_{key}={urllib.parse.quote(str(value), safe='')}")
    return "&".join(parts)


def mpv_command(command: list[object]) -> bool:
    try:
        sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        sock.settimeout(1.0)
        sock.connect(str(MPV_SOCKET))
        sock.sendall((json.dumps({"command": command}) + "\n").encode("utf-8"))
        sock.close()
        return True
    except OSError:
        return False


class Receiver:
    def __init__(self) -> None:
        self.lock = threading.Lock()
        self.shutdown = threading.Event()
        self.screen_id, self.screen_secret = load_screen_credentials()
        self.device_id = load_or_create(RUNTIME / "device.uuid", lambda: str(uuid.uuid4()))
        self.running = False
        self.playlist: list[str] = []
        self.index = 0
        self.current_video_id = ""
        self.current_time = 0.0
        self.current_duration = 0.0
        self.playback_state = -1
        self.paused = False
        self.lounge_ready = False
        self.lounge_token = ""
        self.sid = ""
        self.gsessionid = ""
        self.aid = -1
        self.rid = random.randrange(10000, 100000)
        self.ofs = 0
        self.pairing_queue: "queue.Queue[str]" = queue.Queue()
        self.manager_queue: "queue.Queue[str]" = queue.Queue()

    def next_rid(self) -> int:
        value = self.rid
        self.rid += 1
        return value

    def bind_query_base(self) -> list[tuple[str, str]]:
        query = [
            ("device", "LOUNGE_SCREEN"),
            ("id", self.device_id),
            ("obfuscatedGaiaId", ""),
            ("name", NAME),
            ("app", "ytcr"),
            ("theme", "cl"),
            ("capabilities", "dsp,mic,dpa,ntb"),
            ("cst", "m"),
            ("mdxVersion", "2"),
            ("loungeIdToken", self.lounge_token),
            ("VER", "8"),
            ("v", "2"),
            ("zx", "".join(random.choice("abcdefghijklmnopqrstuvwxyz") for _ in range(12))),
            ("t", "1"),
        ]
        if self.screen_secret:
            query.extend(
                [
                    ("screenIdSecret", self.screen_secret),
                    ("enforce_screen_id_secret_validation", "true"),
                ]
            )
        return query

    def device_info_json(self) -> str:
        return json.dumps(
            {
                "brand": "ojuny-console",
                "model": "Ojuny Console",
                "year": 0,
                "os": "Linux",
                "osVersion": "1.0",
                "chipset": "",
                "clientName": "TVHTML5",
                "dialAdditionalDataSupportLevel": "unsupported",
                "mdxDialServerType": "MDX_DIAL_SERVER_TYPE_UNKNOWN",
            },
            separators=(",", ":"),
        )

    def manager_command(self, command: str) -> None:
        self.manager_queue.put(command)

    def manager_loop(self) -> None:
        while not self.shutdown.is_set():
            try:
                command = self.manager_queue.get(timeout=0.5)
            except queue.Empty:
                continue
            try:
                sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
                sock.settimeout(1.0)
                sock.connect(str(MANAGER_SOCKET))
                sock.sendall((command + "\n").encode("utf-8"))
                sock.close()
            except OSError:
                pass

    def pairing_loop(self) -> None:
        while not self.shutdown.is_set():
            try:
                code = self.pairing_queue.get(timeout=0.5)
            except queue.Empty:
                continue
            try:
                register_pairing_code(
                    self.screen_id,
                    self.screen_secret,
                    self.device_id,
                    f"YouTube on {NAME}",
                    code,
                )
            except Exception as error:  # noqa: BLE001
                log(f"pairing registration failed: {error}")

    def write_youtube_state(self, video_id: str, current_time: float = 0.0) -> None:
        state = {
            "video_id": video_id,
            "current_time": current_time,
            "name": NAME,
        }
        target = RUNTIME / "youtube.json"
        temporary = target.with_suffix(".tmp")
        temporary.write_text(json.dumps(state), encoding="utf-8")
        temporary.replace(target)

    def send_lounge(self, messages: list[tuple[str, list[tuple[str, str]]]]) -> None:
        if not self.sid or not self.lounge_ready:
            return
        query = self.bind_query_base() + [
            ("deviceInfo", self.device_info_json()),
            ("SID", self.sid),
            ("RID", str(self.next_rid())),
            ("AID", str(self.aid)),
            ("gsessionid", self.gsessionid),
        ]
        body = encode_outgoing(messages, self.ofs)
        self.ofs += len(messages)
        url = f"{BIND_URL}?{urllib.parse.urlencode(query)}"
        try:
            request = urllib.request.Request(
                url,
                data=body.encode("utf-8"),
                headers={"Content-Type": "application/x-www-form-urlencoded"},
                method="POST",
            )
            with urllib.request.urlopen(request, timeout=20, context=SSL_CONTEXT) as response:
                response.read()
        except Exception as error:  # noqa: BLE001
            log(f"lounge send failed: {error}")

    def now_playing_args(self) -> list[tuple[str, str]]:
        if not self.current_video_id:
            return []
        return [
            ("videoId", self.current_video_id),
            ("state", str(self.playback_state)),
            ("currentTime", f"{self.current_time:g}"),
            ("duration", f"{self.current_duration:g}"),
            ("playlistId", ""),
            ("currentIndex", str(self.index)),
        ]

    def ready_messages(self) -> list[tuple[str, list[tuple[str, str]]]]:
        return [
            ("onHasPreviousNextChanged", [("hasPrevious", "false"), ("hasNext", "false")]),
            ("nowPlaying", self.now_playing_args()),
            ("onStateChange", [("state", str(self.playback_state))]),
            ("onAutoplayModeChanged", [("autoplayMode", "UNSUPPORTED")]),
        ]

    def handle_session_message(self, index: int, command: str, args: dict[str, str]) -> None:
        if command == "c" and args.get(""):
            self.sid = args[""]
        elif command == "S" and args.get(""):
            self.gsessionid = args[""]
        if index > self.aid:
            self.aid = index

    def play_video(self, video_id: str, current_time: float = 0.0) -> None:
        with self.lock:
            self.running = True
            self.current_video_id = video_id
            self.current_time = current_time
            self.playback_state = 1
        self.write_youtube_state(video_id, current_time)
        url = f"https://www.youtube.com/watch?v={video_id}"
        if mpv_command(["loadfile", url, "replace"]):
            if current_time > 0:
                mpv_command(["seek", current_time, "absolute"])
        self.manager_command("activate youtube")
        self.send_lounge(
            [
                ("nowPlaying", self.now_playing_args()),
                ("onStateChange", [("state", "1")]),
            ]
        )

    def stop_player(self) -> None:
        with self.lock:
            self.running = False
            self.playback_state = 0
        mpv_command(["quit"])
        self.manager_command("deactivate")
        self.send_lounge(
            [
                ("nowPlaying", self.now_playing_args()),
                ("onStateChange", [("state", "0")]),
            ]
        )

    def dispatch(self, messages: list[tuple[int, str, dict[str, str]]]) -> None:
        responses: list[tuple[str, list[tuple[str, str]]]] = []
        for index, command, args in messages:
            self.handle_session_message(index, command, args)
            if command in ("c", "S", "noop"):
                continue
            if command == "remoteConnected":
                responses.extend(self.ready_messages())
            elif command == "loungeStatus":
                if "REMOTE_CONTROL" in args.get("devices", ""):
                    responses.extend(self.ready_messages())
            elif command == "remoteDisconnected":
                log("remote disconnected")
            elif command in ("setPlaylist", "setVideo"):
                video_ids = [
                    part
                    for part in (args.get("videoIds") or args.get("videoId") or "").split(",")
                    if part
                ]
                index = int(args.get("currentIndex") or 0)
                video_id = args.get("videoId") or (video_ids[index] if video_ids else "")
                if not video_id:
                    continue
                if video_ids:
                    with self.lock:
                        self.playlist = video_ids
                        self.index = min(max(index, 0), len(video_ids) - 1)
                current_time = float(args.get("currentTime") or 0)
                self.play_video(video_id, current_time)
            elif command == "play":
                mpv_command(["set_property", "pause", False])
                self.paused = False
                self.playback_state = 1
                responses.extend(
                    [
                        ("nowPlaying", self.now_playing_args()),
                        ("onStateChange", [("state", "1")]),
                    ]
                )
            elif command == "pause":
                mpv_command(["set_property", "pause", True])
                self.paused = True
                self.playback_state = 2
                responses.extend(
                    [
                        ("nowPlaying", self.now_playing_args()),
                        ("onStateChange", [("state", "2")]),
                    ]
                )
            elif command == "seekTo":
                try:
                    position = float(args.get("newTime") or 0)
                except ValueError:
                    position = 0.0
                mpv_command(["seek", position, "absolute"])
                self.current_time = position
            elif command == "getNowPlaying":
                responses.append(("nowPlaying", self.now_playing_args()))
            elif command == "getDiscoveryDeviceId":
                responses.append(("onSetDiscoveryDeviceId", [("discoveryDeviceId", self.device_id)]))
            elif command == "setVolume":
                try:
                    volume = int(float(args.get("volume") or 100))
                except ValueError:
                    volume = 100
                mpv_command(["set_property", "volume", volume])
            elif command == "stopVideo":
                self.stop_player()
            elif command in ("next", "previous"):
                with self.lock:
                    if not self.playlist:
                        continue
                    self.index = min(
                        max(self.index + (1 if command == "next" else -1), 0),
                        len(self.playlist) - 1,
                    )
                    video_id = self.playlist[self.index]
                self.play_video(video_id, 0.0)
            elif command == "forceDisconnect":
                log(f"forceDisconnect: {args.get('reason', 'unknown')}")
            else:
                log(f"unhandled lounge command: {command}")
        if responses:
            self.send_lounge(responses)

    def initial_bind(self) -> list[tuple[int, str, dict[str, str]]]:
        query = self.bind_query_base() + [
            ("deviceInfo", self.device_info_json()),
            ("RID", str(self.next_rid())),
            ("CVER", "1"),
        ]
        url = f"{BIND_URL}?{urllib.parse.urlencode(query)}"
        request = urllib.request.Request(
            url,
            data=b"count=0",
            headers={"Content-Type": "application/x-www-form-urlencoded"},
            method="POST",
        )
        with urllib.request.urlopen(request, timeout=30, context=SSL_CONTEXT) as response:
            body = response.read()
        parser = ChunkParser()
        messages = parser.feed(body)
        for index, command, args in messages:
            self.handle_session_message(index, command, args)
        if not self.sid:
            raise RuntimeError("initial bind did not return a SID")
        return messages

    def poll_once(self) -> None:
        query = self.bind_query_base() + [
            ("SID", self.sid),
            ("CI", "0"),
            ("AID", str(self.aid)),
            ("gsessionid", self.gsessionid),
            ("TYPE", "xmlhttp"),
            ("RID", "rpc"),
        ]
        url = f"{BIND_URL}?{urllib.parse.urlencode(query)}"
        request = urllib.request.Request(url, method="GET")
        parser = ChunkParser()
        with urllib.request.urlopen(request, timeout=50, context=SSL_CONTEXT) as response:
            while not self.shutdown.is_set():
                try:
                    data = response.read(4096)
                except (TimeoutError, socket.timeout):
                    return
                except OSError:
                    return
                if not data:
                    return
                messages = parser.feed(data)
                if messages:
                    self.dispatch(messages)

    def lounge_loop(self) -> None:
        while not self.shutdown.is_set():
            try:
                self.lounge_token = get_lounge_token(self.screen_id)
                self.sid = ""
                self.gsessionid = ""
                self.aid = -1
                self.ofs = 0
                self.lounge_ready = False
                initial = self.initial_bind()
                self.lounge_ready = True
                log(f"lounge bound: {self.sid}")
                self.dispatch(initial)
                while not self.shutdown.is_set():
                    self.poll_once()
                    time.sleep(0.2)
            except Exception as error:  # noqa: BLE001
                self.lounge_ready = False
                log(f"lounge reconnect: {error}")
                time.sleep(2.0)

    def ssdp_loop(self) -> None:
        ip = local_ip()
        location = f"http://{ip}:{PORT}/ssdp/device-desc.xml"
        usn = f"uuid:{self.device_id}::{DIAL_ST}"
        try:
            receive = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            receive.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            if hasattr(socket, "SO_REUSEPORT"):
                try:
                    receive.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEPORT, 1)
                except OSError:
                    pass
            receive.bind(("", 1900))
            membership = struct.pack(
                "4s4s",
                socket.inet_aton(SSDP_ADDR[0]),
                socket.inet_aton(ip),
            )
            try:
                receive.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, membership)
            except OSError:
                membership = struct.pack(
                    "4s4s",
                    socket.inet_aton(SSDP_ADDR[0]),
                    socket.inet_aton("0.0.0.0"),
                )
                receive.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, membership)
            receive.settimeout(1.0)
            send = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            send.bind((ip, 0))
            send.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_TTL, 2)
        except OSError as error:
            log(f"SSDP unavailable: {error}")
            return

        def alive() -> None:
            message = (
                "NOTIFY * HTTP/1.1\r\n"
                f"HOST: {SSDP_ADDR[0]}:{SSDP_ADDR[1]}\r\n"
                "CACHE-CONTROL: max-age=1800\r\n"
                f"LOCATION: {location}\r\n"
                f"NT: {DIAL_ST}\r\n"
                "NTS: ssdp:alive\r\n"
                f"USN: {usn}\r\n"
                "SERVER: Linux/1.0 UPnP/1.1 ojuny-console-yt-cast/1.0\r\n"
                "\r\n"
            )
            try:
                send.sendto(message.encode("utf-8"), SSDP_ADDR)
            except OSError:
                pass

        alive()
        last_alive = time.monotonic()
        while not self.shutdown.is_set():
            if time.monotonic() - last_alive > 60:
                alive()
                last_alive = time.monotonic()
            try:
                packet, address = receive.recvfrom(2048)
            except socket.timeout:
                continue
            except OSError:
                break
            text = packet.decode("utf-8", "replace")
            lines = text.splitlines()
            if not lines or not lines[0].startswith("M-SEARCH * HTTP/1.1"):
                continue
            headers = {}
            for line in lines[1:]:
                if ":" in line:
                    key, value = line.split(":", 1)
                    headers[key.strip().lower()] = value.strip()
            search_target = headers.get("st", "")
            if search_target not in (DIAL_ST, DIAL_DEVICE_ST, "ssdp:all", "upnp:rootdevice"):
                continue
            response = (
                "HTTP/1.1 200 OK\r\n"
                "CACHE-CONTROL: max-age=1800\r\n"
                f"DATE: {formatdate(usegmt=True)}\r\n"
                "EXT:\r\n"
                f"LOCATION: {location}\r\n"
                f"ST: {DIAL_ST}\r\n"
                f"USN: {usn}\r\n"
                "SERVER: Linux/1.0 UPnP/1.1 ojuny-console-yt-cast/1.0\r\n"
                "CONFIGID.UPNP.ORG: 7337\r\n"
                "BOOTID.UPNP.ORG: 7337\r\n"
                "\r\n"
            )
            try:
                send.sendto(response.encode("utf-8"), address)
            except OSError:
                pass
        receive.close()
        send.close()


def make_handler(receiver: Receiver):
    class Handler(BaseHTTPRequestHandler):
        server_version = "ojuny-console-yt-cast/1.0"

        def log_message(self, _format: str, *_args: object) -> None:
            return

        def send_xml(self, status: int, body: str, headers: dict[str, str] | None = None) -> None:
            data = body.encode("utf-8")
            self.send_response(status)
            self.send_header("Content-Type", "application/xml; charset=utf-8")
            self.send_header("Content-Length", str(len(data)))
            for key, value in (headers or {}).items():
                self.send_header(key, value)
            self.end_headers()
            self.wfile.write(data)

        def do_GET(self) -> None:  # noqa: N802
            path = urllib.parse.urlsplit(self.path).path
            ip = local_ip()
            if path == "/ssdp/device-desc.xml":
                body = f"""<?xml version="1.0" encoding="UTF-8"?>
<root xmlns="urn:schemas-upnp-org:device-1-0">
  <specVersion><major>1</major><minor>0</minor></specVersion>
  <URLBase>http://{escape(ip)}:{PORT}</URLBase>
  <device>
    <deviceType>{DIAL_DEVICE_ST}</deviceType>
    <friendlyName>{escape(NAME)}</friendlyName>
    <manufacturer>ojuny-console</manufacturer>
    <modelName>Ojuny Console</modelName>
    <UDN>uuid:{escape(receiver.device_id)}</UDN>
  </device>
</root>
"""
                self.send_xml(
                    200,
                    body,
                    {"Application-URL": f"http://{ip}:{PORT}/apps/"},
                )
                return
            if path == "/apps/YouTube":
                state = "running" if receiver.running else "stopped"
                body = f"""<?xml version="1.0" encoding="UTF-8"?>
<service xmlns="urn:dial-multiscreen-org:schemas:dial" dialVer="1.7">
  <name>YouTube</name>
  <options allowStop="true"/>
  <state>{state}</state>
  <link rel="run" href="run"/>
  <additionalData>
    <screenId>{escape(receiver.screen_id)}</screenId>
  </additionalData>
</service>
"""
                self.send_xml(200, body)
                return
            self.send_error(404)

        def do_POST(self) -> None:  # noqa: N802
            path = urllib.parse.urlsplit(self.path).path
            if path != "/apps/YouTube":
                self.send_error(404)
                return
            try:
                length = int(self.headers.get("Content-Length") or 0)
            except ValueError:
                length = 0
            raw = self.rfile.read(length).decode("utf-8", "replace")
            params = urllib.parse.parse_qs(raw)
            code = (params.get("pairingCode") or [""])[0]
            procedure = (params.get("dialLaunch") or [""])[0]
            log(f"DIAL launch: pairing={bool(code)} launch={procedure}")
            if code:
                receiver.pairing_queue.put(code)
            receiver.running = True
            self.send_response(201)
            self.send_header("Location", "/apps/YouTube/run")
            self.send_header("Content-Length", "0")
            self.end_headers()

        def do_DELETE(self) -> None:  # noqa: N802
            path = urllib.parse.urlsplit(self.path).path
            if path not in ("/apps/YouTube/run", "/apps/YouTube"):
                self.send_error(404)
                return
            receiver.stop_player()
            self.send_response(200)
            self.send_header("Content-Length", "0")
            self.end_headers()

    return Handler


def main() -> int:
    receiver = Receiver()
    stop = threading.Event()

    def stop_handler(_signum: int, _frame: object) -> None:
        stop.set()
        receiver.shutdown.set()

    signal.signal(signal.SIGTERM, stop_handler)
    signal.signal(signal.SIGINT, stop_handler)

    for target in (
        receiver.lounge_loop,
        receiver.ssdp_loop,
        receiver.manager_loop,
        receiver.pairing_loop,
    ):
        threading.Thread(target=target, daemon=True).start()

    server = ThreadingHTTPServer(("0.0.0.0", PORT), make_handler(receiver))
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    log(f"DIAL receiver for {NAME} on port {PORT}")
    while not stop.wait(0.5):
        pass
    receiver.shutdown.set()
    server.shutdown()
    server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
