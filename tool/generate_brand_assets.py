"""Generate the Kumusha Pay app icon without third-party image libraries."""

import struct
import zlib
from pathlib import Path


def write_png(path: Path, width: int, height: int, pixels: bytes) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw.extend(pixels[y * stride : (y + 1) * stride])
    png = b"\x89PNG\r\n\x1a\n" + chunk(
        b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    )
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    path.write_bytes(png)


def icon(size: int) -> bytes:
    pixels = bytearray(size * size * 4)
    for y in range(size):
        for x in range(size):
            index = (y * size + x) * 4
            pixels[index : index + 4] = bytes((15, 23, 42, 255))
    margin = int(size * 0.28)
    thickness = max(2, int(size * 0.075))

    def set_pixel(px: int, py: int, color: tuple[int, int, int]) -> None:
        if 0 <= px < size and 0 <= py < size:
            index = (py * size + px) * 4
            pixels[index : index + 4] = bytes((*color, 255))

    def disk(cx: int, cy: int, radius: int, color: tuple[int, int, int]) -> None:
        for y in range(cy - radius, cy + radius + 1):
            for x in range(cx - radius, cx + radius + 1):
                if (x - cx) ** 2 + (y - cy) ** 2 <= radius**2:
                    set_pixel(x, y, color)

    left = margin
    right = size - margin
    top = margin
    bottom = size - margin
    for t in range(thickness):
        for y in range(top, bottom):
            set_pixel(left + t, y, (248, 250, 252))
            set_pixel(right - t, y, (248, 250, 252))
        span = max(1, bottom - top)
        for step in range(span):
            x = left + int((right - left) * step / span)
            y = top + step
            for offset in range(thickness):
                set_pixel(x + offset, y, (248, 250, 252))
    disk(int(size * 0.78), int(size * 0.22), max(2, size // 28), (20, 184, 166))
    return bytes(pixels)


def downscale(pixels: bytes, size: int, target: int) -> bytes:
    output = bytearray(target * target * 4)
    for y in range(target):
        for x in range(target):
            src_x = min(size - 1, int(x * size / target))
            src_y = min(size - 1, int(y * size / target))
            src = (src_y * size + src_x) * 4
            dst = (y * target + x) * 4
            output[dst : dst + 4] = pixels[src : src + 4]
    return bytes(output)


def main() -> None:
    root = Path(__file__).resolve().parents[1]
    master = icon(1024)
    images = root / "assets" / "images"
    images.mkdir(parents=True, exist_ok=True)
    write_png(images / "nova_icon.png", 1024, 1024, master)
    icons = root / "assets" / "icons"
    icons.mkdir(parents=True, exist_ok=True)
    for size in (48, 72, 96, 144, 192, 512, 1024):
        write_png(icons / f"nova_{size}.png", size, size, downscale(master, 1024, size))


if __name__ == "__main__":
    main()
