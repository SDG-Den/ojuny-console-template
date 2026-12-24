#!/usr/bin/env python3
from __future__ import annotations

import argparse
import colorsys
import io
import os
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps

HOME = Path.home()
DATA_HOME = Path(os.environ.get("XDG_DATA_HOME") or (HOME / ".local/share"))
STEAM_ROOTS = [
    DATA_HOME / "Steam",
    HOME / ".steam/steam",
    HOME / ".var/app/com.valvesoftware.Steam/data/Steam",
    HOME / ".var/app/com.valvesoftware.Steam/.local/share/Steam",
]
FLATPAK_ROOTS = [DATA_HOME / "flatpak", Path("/var/lib/flatpak")]
PORTRAIT_SIZE = (600, 900)
WIDE_SIZE = (920, 430)
ICON_SIZE = 256
ICON_MARGIN = 8
ART_EXTENSIONS = (".png", ".jpg", ".jpeg", ".webp")


def icon_roots() -> list[Path]:
    roots: list[Path] = []
    seen: set[str] = set()
    bases = [DATA_HOME]
    for entry in os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":"):
        if entry:
            bases.append(Path(entry))
    for base in bases:
        for candidate in (base / "icons/hicolor", base / "pixmaps"):
            key = str(candidate)
            if key not in seen:
                seen.add(key)
                roots.append(candidate)
    for flatpak_root in FLATPAK_ROOTS:
        candidate = flatpak_root / "exports/share/icons/hicolor"
        key = str(candidate)
        if key not in seen:
            seen.add(key)
            roots.append(candidate)
    return roots


def icon_size_value(path: Path) -> int:
    for part in reversed(path.parts[:-1]):
        if "x" in part and part[0].isdigit():
            width, _, rest = part.partition("x")
            scale = 1
            if "@" in rest:
                value = rest.partition("@")[2]
                if value.isdigit():
                    scale = int(value)
            if width.isdigit():
                return int(width) * scale
    return 0


def find_icon(name: str) -> Path | None:
    pngs: list[Path] = []
    svgs: list[Path] = []
    for root in icon_roots():
        if not root.is_dir():
            continue
        if root.name == "hicolor":
            for size_dir in root.iterdir():
                if not size_dir.is_dir():
                    continue
                apps = size_dir / "apps"
                if not apps.is_dir():
                    continue
                candidate = apps / f"{name}.png"
                if candidate.is_file():
                    pngs.append(candidate)
                for extension in (".svg", ".svgz"):
                    candidate = apps / f"{name}{extension}"
                    if candidate.is_file():
                        svgs.append(candidate)
        else:
            for extension in (".png", ".svg", ".svgz"):
                candidate = root / f"{name}{extension}"
                if candidate.is_file():
                    if extension == ".png":
                        pngs.append(candidate)
                    else:
                        svgs.append(candidate)
    if pngs:
        return max(pngs, key=icon_size_value)
    if svgs:
        return sorted(svgs, key=str)[0]
    return None


def load_image(path: Path) -> Image.Image:
    if path.suffix.lower() in (".svg", ".svgz"):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory) / "icon.png"
            subprocess.run(
                ["rsvg-convert", "-w", "1024", "-o", str(output), str(path)],
                check=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            image = Image.open(output).convert("RGBA")
            image.load()
            return image
    image = Image.open(path).convert("RGBA")
    image.load()
    return image


def trim_transparent(image: Image.Image) -> Image.Image:
    bbox = image.getchannel("A").getbbox()
    return image.crop(bbox) if bbox else image


def load_font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    candidates: list[Path] = []
    font = os.environ.get("OJUNY_COVER_FONT")
    if font:
        candidates.append(Path(font))
    font_dir = os.environ.get("OJUNY_COVER_FONT_DIR")
    if font_dir:
        root = Path(font_dir)
        if root.is_dir():
            candidates.extend(root.rglob("DejaVuSans-Bold.ttf"))
            candidates.extend(root.rglob("*.ttf"))
    for candidate in candidates:
        if candidate.is_file():
            try:
                return ImageFont.truetype(str(candidate), size)
            except OSError:
                continue
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def monogram(name: str) -> Image.Image:
    label = next((character.upper() for character in name if character.isalnum()), "?")
    seed = zlib.crc32(name.encode("utf-8")) & 0xFFFFFFFF
    hue = (seed % 360) / 360.0
    red, green, blue = colorsys.hsv_to_rgb(hue, 0.55, 0.55)
    background = (int(red * 255), int(green * 255), int(blue * 255), 255)
    image = Image.new("RGBA", (512, 512), background)
    draw = ImageDraw.Draw(image)
    font = load_font(300)
    bbox = draw.textbbox((0, 0), label, font=font)
    width = bbox[2] - bbox[0]
    height = bbox[3] - bbox[1]
    position = ((512 - width) // 2 - bbox[0], (512 - height) // 2 - bbox[1])
    draw.text(position, label, fill=(255, 255, 255, 255), font=font)
    return image


def make_icon(image: Image.Image) -> Image.Image:
    canvas = Image.new("RGBA", (ICON_SIZE, ICON_SIZE), (0, 0, 0, 0))
    inner = ICON_SIZE - 2 * ICON_MARGIN
    scaled = ImageOps.contain(image, (inner, inner), Image.Resampling.LANCZOS)
    position = ((ICON_SIZE - scaled.width) // 2, (ICON_SIZE - scaled.height) // 2)
    canvas.alpha_composite(scaled, position)
    return canvas


def make_cover(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    width, height = size
    flat = Image.new("RGBA", image.size, (24, 24, 30, 255))
    flat.alpha_composite(image)
    background = ImageOps.fit(flat.convert("RGB"), size, method=Image.Resampling.LANCZOS)
    background = background.filter(ImageFilter.GaussianBlur(radius=max(width, height) // 16))
    background = ImageEnhance.Brightness(background).enhance(0.42)
    cover = background.convert("RGBA")
    target = int(min(width, height) * 0.66)
    foreground = ImageOps.contain(image, (target, target), Image.Resampling.LANCZOS)
    position = ((width - foreground.width) // 2, (height - foreground.height) // 2)
    cover.alpha_composite(foreground, position)
    return cover.convert("RGB")


def png_bytes(image: Image.Image) -> bytes:
    buffer = io.BytesIO()
    image.save(buffer, format="PNG", optimize=True)
    return buffer.getvalue()


def write_atomic(path: Path, data: bytes, overwrite: bool) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(f".{path.name}.{os.getpid()}.ojuny-tmp")
    temporary.write_bytes(data)
    if overwrite:
        os.replace(temporary, path)
        return
    try:
        os.link(temporary, path)
    except FileExistsError:
        pass
    finally:
        try:
            os.unlink(temporary)
        except FileNotFoundError:
            pass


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


def slot_taken(grid: Path, stems: list[str]) -> bool:
    for stem in stems:
        for extension in ART_EXTENSIONS:
            if (grid / f"{stem}{extension}").is_file():
                return True
    return False


def write_grid(appids: list[int], portrait: Image.Image, wide: Image.Image, icon: Image.Image) -> None:
    portrait_bytes = png_bytes(portrait)
    wide_bytes = png_bytes(wide)
    icon_bytes = png_bytes(icon)
    for config in steam_config_dirs():
        grid = config / "grid"
        for appid in appids:
            bpid = (appid << 32) | 0x02000000
            portrait_stems = [f"{appid}p", f"{bpid}p"]
            wide_stems = [f"{appid}", f"{bpid}"]
            if not slot_taken(grid, portrait_stems):
                for stem in portrait_stems:
                    write_atomic(grid / f"{stem}.png", portrait_bytes, overwrite=False)
            if not slot_taken(grid, wide_stems):
                for stem in wide_stems:
                    write_atomic(grid / f"{stem}.png", wide_bytes, overwrite=False)
            icon_stems = [f"{appid}_icon"]
            if not slot_taken(grid, icon_stems):
                write_atomic(grid / f"{appid}_icon.png", icon_bytes, overwrite=False)


def shortcut_appid(exe: str, name: str) -> int:
    quoted = f'"{exe}"'
    return (zlib.crc32((quoted + name).encode("utf-8")) & 0xFFFFFFFF) | 0x80000000


def parse_arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--name", required=True)
    parser.add_argument("--exe")
    parser.add_argument("--appid", type=int, action="append", default=[])
    parser.add_argument("--icon")
    parser.add_argument("--icon-name", action="append", default=[])
    parser.add_argument("--icon-out")
    return parser.parse_args()


def main() -> int:
    arguments = parse_arguments()
    icon_path: Path | None = None
    if arguments.icon:
        candidate = Path(arguments.icon).expanduser()
        if candidate.is_file():
            icon_path = candidate
    if icon_path is None:
        for name in arguments.icon_name:
            icon_path = find_icon(name)
            if icon_path is not None:
                break

    image: Image.Image | None = None
    if icon_path is not None:
        try:
            image = trim_transparent(load_image(icon_path))
        except Exception as error:
            print(f"cover-art: could not load {icon_path}: {error}", file=sys.stderr)
    if image is None:
        image = monogram(arguments.name)

    icon = make_icon(image)
    if arguments.icon_out:
        write_atomic(Path(arguments.icon_out).expanduser(), png_bytes(icon), overwrite=True)

    appids = set(arguments.appid)
    if arguments.exe:
        exe = os.path.abspath(os.path.expanduser(arguments.exe))
        appids.add(shortcut_appid(exe, arguments.name))
    if appids:
        portrait = make_cover(image, PORTRAIT_SIZE)
        wide = make_cover(image, WIDE_SIZE)
        write_grid(sorted(appids), portrait, wide, icon)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
