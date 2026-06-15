#!/usr/bin/env python3
import math
import os
import struct
import subprocess
import zlib

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
RESOURCES = os.path.join(ROOT, "Resources")
ICONSET = os.path.join(RESOURCES, "MoomMover.iconset")
BASE_PNG = os.path.join(RESOURCES, "MoomMover-1024.png")
STATUS_PNG = os.path.join(RESOURCES, "StatusIconTemplate.png")
ICNS = os.path.join(RESOURCES, "MoomMover.icns")


def clamp(value, lower=0.0, upper=1.0):
    return max(lower, min(value, upper))


def mix(a, b, t):
    return a + (b - a) * t


def rounded_rect_alpha(x, y, cx, cy, w, h, r):
    dx = abs(x - cx) - w / 2 + r
    dy = abs(y - cy) - h / 2 + r
    ox = max(dx, 0)
    oy = max(dy, 0)
    outside = math.hypot(ox, oy)
    inside = min(max(dx, dy), 0)
    signed_distance = outside + inside - r
    return clamp(0.5 - signed_distance)


def blend(dst, src):
    sr, sg, sb, sa = src
    dr, dg, db, da = dst
    a = sa + da * (1 - sa)
    if a == 0:
        return (0, 0, 0, 0)
    return (
        (sr * sa + dr * da * (1 - sa)) / a,
        (sg * sa + dg * da * (1 - sa)) / a,
        (sb * sa + db * da * (1 - sa)) / a,
        a,
    )


def draw_rounded_rect(pixels, size, rect, radius, color):
    x0, y0, x1, y1 = rect
    cx = (x0 + x1) / 2
    cy = (y0 + y1) / 2
    w = x1 - x0
    h = y1 - y0
    for y in range(max(0, int(y0 - 2)), min(size, int(y1 + 2))):
        for x in range(max(0, int(x0 - 2)), min(size, int(x1 + 2))):
            alpha = rounded_rect_alpha(x + 0.5, y + 0.5, cx, cy, w, h, radius) * color[3]
            if alpha <= 0:
                continue
            index = y * size + x
            pixels[index] = blend(pixels[index], (color[0], color[1], color[2], alpha))


def draw_triangle(pixels, size, points, color):
    (x1, y1), (x2, y2), (x3, y3) = points
    min_x = max(0, int(min(x1, x2, x3)))
    max_x = min(size - 1, int(max(x1, x2, x3)) + 1)
    min_y = max(0, int(min(y1, y2, y3)))
    max_y = min(size - 1, int(max(y1, y2, y3)) + 1)
    area = (x2 - x1) * (y3 - y1) - (y2 - y1) * (x3 - x1)
    if area == 0:
        return
    for y in range(min_y, max_y + 1):
        for x in range(min_x, max_x + 1):
            px = x + 0.5
            py = y + 0.5
            w1 = ((x2 - px) * (y3 - py) - (y2 - py) * (x3 - px)) / area
            w2 = ((x3 - px) * (y1 - py) - (y3 - py) * (x1 - px)) / area
            w3 = 1 - w1 - w2
            if w1 >= 0 and w2 >= 0 and w3 >= 0:
                index = y * size + x
                pixels[index] = blend(pixels[index], color)


def write_png(path, size, pixels):
    def chunk(kind, data):
        payload = kind + data
        return struct.pack(">I", len(data)) + payload + struct.pack(">I", zlib.crc32(payload) & 0xFFFFFFFF)

    rows = []
    for y in range(size):
        row = bytearray([0])
        for x in range(size):
            r, g, b, a = pixels[y * size + x]
            row.extend([
                int(clamp(r) * 255 + 0.5),
                int(clamp(g) * 255 + 0.5),
                int(clamp(b) * 255 + 0.5),
                int(clamp(a) * 255 + 0.5),
            ])
        rows.append(bytes(row))

    data = b"".join(rows)
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(data, 9))
    png += chunk(b"IEND", b"")
    with open(path, "wb") as file:
        file.write(png)


def generate_app_icon():
    size = 1024
    pixels = [(0, 0, 0, 0) for _ in range(size * size)]

    for y in range(size):
        for x in range(size):
            nx = x / (size - 1)
            ny = y / (size - 1)
            bg_alpha = rounded_rect_alpha(x + 0.5, y + 0.5, size / 2, size / 2, 930, 930, 210)
            if bg_alpha == 0:
                continue
            r = mix(0.04, 0.02, ny) + 0.05 * nx
            g = mix(0.42, 0.60, nx) - 0.08 * ny
            b = mix(0.55, 0.95, (nx + ny) / 2)
            pixels[y * size + x] = (r, g, b, bg_alpha)

    draw_rounded_rect(pixels, size, (138, 274, 508, 634), 54, (0.92, 0.97, 1.0, 0.96))
    draw_rounded_rect(pixels, size, (174, 318, 472, 546), 28, (0.08, 0.20, 0.28, 1.0))
    draw_rounded_rect(pixels, size, (516, 388, 886, 748), 54, (0.92, 0.97, 1.0, 0.96))
    draw_rounded_rect(pixels, size, (552, 432, 850, 660), 28, (0.08, 0.20, 0.28, 1.0))
    draw_rounded_rect(pixels, size, (260, 650, 386, 704), 24, (0.92, 0.97, 1.0, 0.92))
    draw_rounded_rect(pixels, size, (638, 764, 764, 818), 24, (0.92, 0.97, 1.0, 0.92))
    draw_rounded_rect(pixels, size, (324, 598, 714, 682), 42, (1.0, 0.91, 0.25, 1.0))
    draw_triangle(pixels, size, [(720, 546), (884, 640), (720, 734)], (1.0, 0.91, 0.25, 1.0))

    os.makedirs(RESOURCES, exist_ok=True)
    write_png(BASE_PNG, size, pixels)


def generate_status_icon():
    size = 36
    pixels = [(0, 0, 0, 0) for _ in range(size * size)]
    # 36px source displayed as 18pt in the menu bar. Keep it sparse and single-color
    # so macOS can tint it cleanly in light/dark mode.
    draw_rounded_rect(pixels, size, (4, 9, 14, 19), 2.5, (0, 0, 0, 1))
    draw_rounded_rect(pixels, size, (22, 17, 32, 27), 2.5, (0, 0, 0, 1))
    draw_rounded_rect(pixels, size, (12, 17, 24, 21), 2, (0, 0, 0, 1))
    draw_triangle(pixels, size, [(23, 13), (33, 19), (23, 25)], (0, 0, 0, 1))
    write_png(STATUS_PNG, size, pixels)


def build_iconset():
    os.makedirs(ICONSET, exist_ok=True)
    sizes = [
        ("icon_16x16.png", 16),
        ("icon_16x16@2x.png", 32),
        ("icon_32x32.png", 32),
        ("icon_32x32@2x.png", 64),
        ("icon_128x128.png", 128),
        ("icon_128x128@2x.png", 256),
        ("icon_256x256.png", 256),
        ("icon_256x256@2x.png", 512),
        ("icon_512x512.png", 512),
        ("icon_512x512@2x.png", 1024),
    ]
    for name, target_size in sizes:
        out = os.path.join(ICONSET, name)
        if target_size == 1024:
            subprocess.run(["cp", BASE_PNG, out], check=True)
        else:
            subprocess.run(["sips", "-z", str(target_size), str(target_size), BASE_PNG, "--out", out], check=True, stdout=subprocess.DEVNULL)
    subprocess.run(["iconutil", "-c", "icns", ICONSET, "-o", ICNS], check=True)


def main():
    generate_app_icon()
    generate_status_icon()
    build_iconset()
    print(ICNS)


if __name__ == "__main__":
    main()
