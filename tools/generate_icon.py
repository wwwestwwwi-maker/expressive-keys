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


# Gradient background: violet -> magenta
row = bytearray()
for x in range(S):
    t = x / S
    row += bytes((int(103 + 152 * t * 0.55), int(80 + 27 * t * 0.35), int(164 - 4 * t)))
for y in range(S):
    img[y * S * 3:(y + 1) * S * 3] = row

# Expressive blobs
fill_ellipse(900, 80, 340, 340, (255, 216, 228), 0.85)
fill_ellipse(30, 950, 330, 330, (234, 221, 255), 0.8)
fill_ellipse(930, 930, 210, 210, (255, 180, 84), 0.85)

# Keyboard card
fill_rounded_rect(100, 210, 924, 830, 110, (254, 247, 255))

# Keys
rows = [(285, 5), (425, 4), (565, 4)]
for ri, (y, n) in enumerate(rows):
    margin, gap = 165, 28
    w = (S - 2 * margin - gap * (n - 1)) // n
    x = margin + (42 if ri == 1 else 0)
    for ci in range(n):
        fill = (255, 255, 255)
        if ri == 0 and ci == 4:
            fill = (169, 62, 38)
        if ri == 2 and ci == 0:
            fill = (232, 222, 248)
        if ri == 2 and ci == n - 1:
            fill = (103, 80, 164)
        fill_rounded_rect(x, y, x + w, y + 105, 52, fill)
        stroke_rounded_rect(x, y, x + w, y + 105, 52, (220, 210, 235))
        x += w + gap

# Space pill
fill_rounded_rect(280, 705, 744, 775, 35, (232, 222, 248))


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
