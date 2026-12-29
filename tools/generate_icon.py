#!/usr/bin/env python3
"""Generate the 1024x1024 app icon with the Python standard library only.

The icon PNG is generated during CI so the repository contains only text
sources. Run from anywhere: python3 tools/generate_icon.py
"""
import os
import struct
import zlib

S = 1024
img = bytearray(S * S * 3)


def blend(x, y, color, alpha=1.0):
    if 0 <= x < S and 0 <= y < S:
        i = (y * S + x) * 3
        if alpha >= 1.0:
            img[i:i + 3] = bytes(color)
        else:
            for c in range(3):
                img[i + c] = int(img[i + c] * (1 - alpha) + color[c] * alpha)


def fill_ellipse(cx, cy, rx, ry, color, alpha=1.0):
    for y in range(max(0, cy - ry), min(S, cy + ry)):
        dy = (y - cy) / ry
        span = int(rx * (1 - dy * dy) ** 0.5) if abs(dy) < 1 else 0
        for x in range(max(0, cx - span), min(S, cx + span)):
            blend(x, y, color, alpha)


def fill_rounded_rect(x0, y0, x1, y1, radius, color, alpha=1.0):
    for y in range(y0, y1):
        for x in range(x0, x1):
            cx = min(max(x, x0 + radius), x1 - radius)
            cy = min(max(y, y0 + radius), y1 - radius)
            if (x - cx) ** 2 + (y - cy) ** 2 <= radius * radius:
                blend(x, y, color, alpha)


def stroke_rounded_rect(x0, y0, x1, y1, radius, color, width=4):
    for y in range(y0, y1):
        for x in range(x0, x1):
            cx = min(max(x, x0 + radius), x1 - radius)
            cy = min(max(y, y0 + radius), y1 - radius)
            dist2 = (x - cx) ** 2 + (y - cy) ** 2
            if (radius - width) ** 2 < dist2 <= radius * radius:
                blend(x, y, color)


# Minimalist icon: near-black background, a small grid of slate keys
# and one mint space pill. Nothing else.
BG = (16, 18, 22)
KEY = (62, 72, 88)
MINT = (126, 224, 178)
for y in range(S):
    img[y * S * 3:(y + 1) * S * 3] = bytes(BG) * S

# 3 x 2 grid of keys
key_w, key_h, gap = 190, 150, 44
grid_w = key_w * 3 + gap * 2
x0 = (S - grid_w) // 2
y0 = 252
for row in range(2):
    for col in range(3):
        x = x0 + col * (key_w + gap)
        y = y0 + row * (key_h + gap)
        fill_rounded_rect(x, y, x + key_w, y + key_h, 48, KEY)

# Mint space pill under the grid
pill_w = grid_w
pill_y = y0 + 2 * (key_h + gap)
fill_rounded_rect(x0, pill_y, x0 + pill_w, pill_y + 110, 55, MINT)


def chunk(tag, data):
    return (struct.pack(">I", len(data)) + tag + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))


raw = b"".join(b"\x00" + bytes(img[y * S * 3:(y + 1) * S * 3]) for y in range(S))
png = (b"\x89PNG\r\n\x1a\n"
       + chunk(b"IHDR", struct.pack(">IIBBBBB", S, S, 8, 2, 0, 0, 0))
       + chunk(b"IDAT", zlib.compress(raw, 9))
       + chunk(b"IEND", b""))

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..",
                   "ExpressiveKeys", "Assets.xcassets",
                   "AppIcon.appiconset", "icon-1024.png")
os.makedirs(os.path.dirname(out), exist_ok=True)
with open(out, "wb") as f:
    f.write(png)
print("icon written:", os.path.normpath(out), len(png), "bytes")
