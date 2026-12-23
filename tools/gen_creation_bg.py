"""The character creation backdrop: the hall of the unwritten crown.
Drawn at 320 x 180 and scaled 4x.  Run: python3 tools/gen_creation_bg.py"""
import math
import os
import random

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 320, 180
FLOOR = 126
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
rng = random.Random(7)


def mix(a, b, t):
    return tuple(int(x + (y - x) * t) for x, y in zip(a, b))


def dithered(img, x, y, ramp, t):
    t = max(0.0, min(0.999, t)) * (len(ramp) - 1)
    i = int(t)
    if t - i > (BAYER[y % 4][x % 4] + 0.5) / 16 and i + 1 < len(ramp):
        i += 1
    img.putpixel((x, y), ramp[i])


def wall(img, d):
    stone = [(14, 14, 20), (22, 22, 30), (32, 32, 42), (44, 43, 54)]
    for y in range(FLOOR):
        for x in range(W):
            row = y // 9
            bx = (x + (row % 2) * 9) // 18
            tone = random.Random(row * 97 + bx).uniform(0.25, 0.75)
            if y % 9 == 0 or (x + (row % 2) * 9) % 18 == 0:
                tone = 0.05
            dithered(img, x, y, stone, tone * (0.45 + 0.55 * y / FLOOR))


def window(img, cx, top, half, moon):
    d = ImageDraw.Draw(img)
    d.pieslice([cx - half - 3, top - 3, cx + half + 3, top + half * 2 + 3], 180, 360, fill=(70, 68, 80))
    d.rectangle([cx - half - 3, top + half, cx + half + 3, 104], fill=(70, 68, 80))
    mask = Image.new("1", (W, H), 0)
    m = ImageDraw.Draw(mask)
    m.pieslice([cx - half, top, cx + half, top + half * 2], 180, 360, fill=1)
    m.rectangle([cx - half, top + half, cx + half, 100], fill=1)
    sky = [(12, 16, 34), (20, 28, 54), (36, 46, 80), (66, 70, 104), (110, 98, 120)]
    stars = {(rng.randrange(cx - half, cx + half), rng.randrange(top, top + 50)) for _ in range(half)}
    for y in range(top, 101):
        for x in range(cx - half, cx + half + 1):
            if not mask.getpixel((x, y)):
                continue
            dithered(img, x, y, sky, (y - top) / (100 - top))
            if (x, y) in stars:
                img.putpixel((x, y), (214, 214, 230))
            if moon and math.hypot(x - cx - 9, y - top - 20) < 7:
                img.putpixel((x, y), (232, 228, 206) if math.hypot(x - cx - 6, y - top - 18) >= 4 else (196, 192, 180))
            far = 78 + 6 * math.sin(x * 0.13 + cx) + 3 * math.sin(x * 0.41)
            if y > far:
                img.putpixel((x, y), (30, 36, 60))
            castle = (abs(x - cx + 8) < 3 and y > 62) or (abs(x - cx + 2) < 5 and y > 71) or (abs(x - cx - 5) < 2 and y > 66)
            if castle:
                img.putpixel((x, y), (18, 20, 36))
                if (x, y) in ((cx - 8, 68), (cx - 3, 76)):
                    img.putpixel((x, y), (228, 176, 92))
            if y > 90 + 3 * math.sin(x * 0.3):
                img.putpixel((x, y), (14, 22, 30))
    d.line([cx, top, cx, 100], fill=(58, 56, 68))
    for y in (top + half, top + half + 26):
        d.line([cx - half, y, cx + half, y], fill=(58, 56, 68))
    d.rectangle([cx - half - 6, 101, cx + half + 6, 105], fill=(96, 92, 104))


def banner(img, x, top, length):
    d = ImageDraw.Draw(img)
    d.rectangle([x - 8, top - 3, x + 8, top - 1], fill=(150, 122, 72))
    d.polygon([(x - 7, top), (x + 7, top), (x + 7, top + length), (x, top + length - 7), (x - 7, top + length)], fill=(98, 34, 36))
    d.line([(x - 5, top), (x - 5, top + length - 4)], fill=(150, 122, 72))
    d.line([(x + 5, top), (x + 5, top + length - 4)], fill=(150, 122, 72))
    d.line([(x + 2, top), (x + 2, top + length - 6)], fill=(122, 46, 44))
    cy = top + length // 2 - 6
    d.polygon([(x - 4, cy + 6), (x - 4, cy), (x - 2, cy + 3), (x, cy - 2), (x + 2, cy + 3), (x + 4, cy), (x + 4, cy + 6)], fill=(197, 163, 106))


def pillar(img, x, width):
    ramp = [(20, 20, 28), (38, 37, 48), (62, 60, 74), (86, 82, 98)]
    for y in range(0, FLOOR + 4):
        cap = 4 if y < 12 or y > FLOOR - 9 else 0
        for i in range(-cap, width + cap):
            if 0 <= x + i < W:
                light = math.sin(math.pi * (i + cap + 0.5) / (width + 2 * cap))
                dithered(img, x + i, y, ramp, light * 0.9 if y % 24 else 0.1)


def floor(img):
    ramp = [(20, 18, 24), (34, 30, 38), (48, 43, 52), (64, 58, 66)]
    for y in range(FLOOR, H):
        depth = (y - FLOOR) / (H - FLOOR)
        for x in range(W):
            u = (x - 160) / (0.55 + depth * 1.3)
            v = math.sqrt(depth) * 5
            check = (int(math.floor(u / 26)) + int(v)) % 2
            seam = abs(u / 26 - round(u / 26)) < 0.04 or v % 1 < 0.08
            dithered(img, x, y, ramp, 0.08 if seam else 0.35 + 0.25 * check + 0.3 * depth)


def dais(img, cx, cy, rx, ry):
    d = ImageDraw.Draw(img)
    d.ellipse([cx - rx, cy - ry + 5, cx + rx, cy + ry + 5], fill=(24, 22, 30))
    d.rectangle([cx - rx, cy, cx + rx, cy + 5], fill=(52, 48, 62))
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(86, 80, 96), outline=(197, 163, 106))
    d.ellipse([cx - rx + 4, cy - ry + 2, cx + rx - 4, cy + ry - 2], outline=(120, 100, 76))


def brazier(img, cx, base):
    d = ImageDraw.Draw(img)
    d.line([(cx - 5, base), (cx, base - 14), (cx + 5, base)], fill=(58, 54, 62), width=2)
    d.polygon([(cx - 7, base - 18), (cx + 7, base - 18), (cx + 4, base - 12), (cx - 4, base - 12)], fill=(78, 70, 66), outline=(150, 122, 72))
    for r, h, col in ((6, 14, (150, 56, 40)), (4, 11, (212, 108, 46)), (2, 7, (246, 196, 92))):
        d.polygon([(cx - r, base - 19), (cx - 1, base - 19 - h), (cx + 1, base - 19 - h // 2), (cx + r, base - 19)], fill=col)


def glow(img, cx, cy, radius, color, strength):
    for y in range(max(0, cy - radius), min(H, cy + radius)):
        for x in range(max(0, cx - radius), min(W, cx + radius)):
            f = 1 - math.hypot(x - cx, y - cy) / radius
            if f > 0:
                f = int(f * f * 5 + BAYER[y % 4][x % 4] / 16) / 5
                img.putpixel((x, y), mix(img.getpixel((x, y)), color, min(1, f * strength)))


def main():
    img = Image.new("RGB", (W, H))
    wall(img, None)
    floor(img)
    window(img, 51, 14, 27, True)
    window(img, 180, 22, 20, False)
    window(img, 266, 22, 20, False)
    banner(img, 109, 22, 66)
    banner(img, 222, 26, 60)
    pillar(img, -4, 12)
    pillar(img, 122, 14)
    pillar(img, 306, 14)
    glow(img, 12, 106, 34, (228, 128, 52), 0.6)
    glow(img, 114, 106, 30, (228, 128, 52), 0.55)
    brazier(img, 15, 138)
    brazier(img, 115, 138)
    dais(img, 51, 137, 34, 10)
    dais(img, 101, 134, 13, 4)
    out = img.resize((W * 4, H * 4), Image.NEAREST)
    path = os.path.join(ROOT, "assets", "ui", "creation_bg.png")
    out.save(path)
    print("wrote", path)


if __name__ == "__main__":
    main()
