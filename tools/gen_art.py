"""Pixel art for The Unwritten Crown, drawn entirely in code.

Run from the repository root:  python3 tools/gen_art.py
Requires: Pillow, numpy

Outputs
  assets/ui/crown_logo.png                 the unfinished crown, 128x88
  assets/ui/crown_symbol.png               framed symbol, 128x128
  icon.png                                 project / window icon, 256x256
  assets/environments/menu/<layer>.png     parallax layers, 640x360
      sky, mountains, castle, village, trees

One light rules every image: the moon, high on the left. Warm light comes
only from windows, the ember glow on the horizon and the gold accents.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Official palette (GDD section 50)
OBSIDIAN = (23, 25, 30)
ASHEN = (85, 86, 91)
SILVER = (174, 178, 183)
GOLD = (197, 163, 106)
EMBER = (142, 57, 53)
BONE = (232, 226, 214)
FOREST = (40, 61, 50)

# Working ramps built around the palette
METAL = [(46, 48, 56), (74, 77, 86), (112, 116, 125), (148, 152, 159), SILVER, (206, 210, 214), (238, 240, 242)]
GOLDR = [(92, 66, 34), (138, 104, 58), GOLD, (222, 194, 140), (246, 226, 182)]
EMBR = [(54, 20, 24), (84, 30, 32), (112, 42, 42), EMBER, (176, 84, 74), (214, 132, 116)]
OUTLINE = (10, 11, 15)
LIGHT = np.array([-0.62, -0.58, 0.53])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


# ---------------------------------------------------------------------------
# helpers
# ---------------------------------------------------------------------------
def save(img, *parts):
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print("wrote", os.path.relpath(path, ROOT), img.size)


def mix(a, b, t):
    return tuple(int(round(int(a[i]) + (int(b[i]) - int(a[i])) * t)) for i in range(3))


def ramp(colors, t, x=0, y=0, dither=True):
    t = min(max(t, 0.0), 0.9999) * (len(colors) - 1)
    i = int(t)
    f = t - i
    if dither:
        return colors[i + 1] if f > BAYER[y % 4][x % 4] else colors[i]
    return colors[i + 1] if f > 0.5 else colors[i]


class Layer:
    """RGBA pixel layer with shape helpers."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)

    def mask_poly(self, pts):
        m = Image.new("L", (self.w, self.h), 0)
        ImageDraw.Draw(m).polygon([(float(x), float(y)) for x, y in pts], fill=255)
        return np.array(m) > 0

    def mask_ellipse(self, cx, cy, rx, ry):
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        return ((xx + 0.5 - cx) / rx) ** 2 + ((yy + 0.5 - cy) / ry) ** 2 <= 1

    def fill(self, mask, fn):
        ys, xs = np.nonzero(mask)
        for y, x in zip(ys, xs):
            c = fn(int(x), int(y))
            if c is not None:
                self.a[y, x] = (*c[:3], c[3] if len(c) > 3 else 255)

    def put(self, x, y, c, alpha=255):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = (*c, alpha)

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h and self.a[y, x, 3]:
            return tuple(int(v) for v in self.a[y, x, :3])
        return None

    def filled(self):
        return self.a[:, :, 3] > 0

    def outline(self, color=OUTLINE, diagonal=False):
        f = self.filled()
        grow = np.zeros_like(f)
        shifts = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        if diagonal:
            shifts += [(1, 1), (1, -1), (-1, 1), (-1, -1)]
        pad = np.pad(f, 1)
        for dy, dx in shifts:  # shift without wrapping around the edges
            grow |= pad[1 + dy:1 + dy + self.h, 1 + dx:1 + dx + self.w]
        edge = grow & ~f
        self.a[edge] = (*color, 255)

    def image(self, scale=1):
        img = Image.fromarray(self.a, "RGBA")
        if scale > 1:
            img = img.resize((self.w * scale, self.h * scale), Image.NEAREST)
        return img


def value_noise(w, h, cell, seed):
    rng = np.random.default_rng(seed)
    gw, gh = w // cell + 2, h // cell + 2
    g = rng.random((gh, gw))
    yy, xx = np.mgrid[0:h, 0:w] / cell
    x0, y0 = xx.astype(int), yy.astype(int)
    fx, fy = xx - x0, yy - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = g[y0, x0], g[y0, x0 + 1]
    c, d = g[y0 + 1, x0], g[y0 + 1, x0 + 1]
    return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy


def fbm(w, h, cell, seed, octaves=4):
    out = np.zeros((h, w))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        out += value_noise(w, h, max(1, cell >> o), seed + o) * amp
        tot += amp
        amp *= 0.5
    return out / tot


def ridge_line(w, base, amp, freq, seed, octaves=4, sharp=True):
    rng = random.Random(seed)
    ph = [rng.random() * 100 for _ in range(octaves)]
    out = []
    for x in range(w):
        v = 0.0
        for o in range(octaves):
            s = math.sin(x * freq * (2.1 ** o) + ph[o])
            v += (1 - abs(s) if sharp and o < 2 else s) / (2.0 ** o)
        out.append(base - v * amp)
    return out


# ---------------------------------------------------------------------------
# The unfinished crown, 128x88
# ---------------------------------------------------------------------------
CW, CH = 128, 88
CX = 64


def band_edges(x):
    u = (x - CX) / 58
    curve = 1 - u * u
    return 56 + 4 * curve, 74 + 5 * curve


def sphere(layer, cx, cy, r, colors):
    m = layer.mask_ellipse(cx, cy, r, r)

    def col(x, y):
        nx, ny = (x + 0.5 - cx) / r, (y + 0.5 - cy) / r
        nz = math.sqrt(max(0, 1 - nx * nx - ny * ny))
        d = float(np.dot(LIGHT, [nx, ny, nz]))
        return ramp(colors, 0.15 + d * 0.85, x, y, dither=False)
    layer.fill(m, col)


def gem(layer, cx, cy, rx, ry, colors, setting=True):
    """Faceted oval stone in a gold bezel."""
    if setting:
        sm = layer.mask_ellipse(cx, cy, rx + 1.6, ry + 1.6)
        layer.fill(sm, lambda x, y: ramp(GOLDR, 0.7 - (x - cx + y - cy) / (rx + ry) * 0.5, x, y, False))
    m = layer.mask_ellipse(cx, cy, rx, ry)

    def col(x, y):
        nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
        # facets: quantise the normal into a few planes
        ang = math.atan2(ny, nx)
        facet = round(ang / (math.pi / 3))
        fx, fy = math.cos(facet * math.pi / 3), math.sin(facet * math.pi / 3)
        r = math.hypot(nx, ny)
        if r < 0.45:  # table facet
            return colors[-2]
        d = -(fx * LIGHT[0] + fy * LIGHT[1])
        return ramp(colors, 0.45 - d * 0.45, x, y, False)
    layer.fill(m, col)
    layer.put(cx - rx * 0.4, cy - ry * 0.45, colors[-1])
    layer.put(cx - rx * 0.4 + 1, cy - ry * 0.45, colors[-1])


def crown():
    L = Layer(CW, CH)
    xs = range(CW)

    # velvet cap behind the points, ember red
    cap = L.mask_ellipse(CX, 60, 46, 34) & (np.mgrid[0:CH, 0:CW][0] < 60)

    def velvet(x, y):
        nx, ny = (x + 0.5 - CX) / 46, (y + 0.5 - 60) / 34
        nz = math.sqrt(max(0, 1 - nx * nx - ny * ny))
        d = float(np.dot(LIGHT, [nx, ny, nz]))
        fold = 0.08 * math.sin(x * 0.55)  # soft pleats
        return ramp(EMBR, 0.1 + d * 0.65 + fold, x, y)
    L.fill(cap, velvet)
    sphere(L, CX, 25, 4, METAL)          # orb on the cap
    for i, (dx, dy) in enumerate(((0, -5), (0, -6), (0, -7), (-1, -6), (1, -6))):
        L.put(CX + dx, 25 + dy - 1, METAL[5] if i < 3 else METAL[3])

    # points: centre x, tip y, half width; the fifth is left unwritten
    points = [(14, 32, 9), (39, 19, 11), (CX, 9, 12), (89, 19, 11)]
    for cx, tip, hw in points:
        base = band_edges(cx)[0] + 1
        # gently concave sides
        left = [(cx - hw + (hw) * t, base - (base - tip) * (t ** 0.8)) for t in np.linspace(0, 1, 9)]
        right = [(cx + hw * t, base - (base - tip) * ((1 - t) ** 0.8)) for t in np.linspace(0, 1, 9)]
        m = L.mask_poly(left + right[1:])

        def steel(x, y, cx=cx, hw=hw, tip=tip, base=base):
            d = (x + 0.5 - cx) / hw
            v = (y - tip) / max(1, base - tip)
            if d < -0.05:   # lit face
                t = 0.95 - (-d) * 0.45 - v * 0.15
            else:           # shadow face
                t = 0.42 - d * 0.35 - v * 0.1
            return ramp(METAL, t, x, y, dither=False)
        L.fill(m, steel)
        # ridge highlight
        for y in range(tip + 2, int(base) - 2):
            L.put(cx - 1, y, METAL[6] if y < tip + 10 else METAL[5])
        sphere(L, cx, tip - 2, 3.4 if cx != CX else 4.2, METAL)
        # small stone in each point
        if cx == CX:
            gem(L, cx, 36, 3.2, 4.6, EMBR)
        else:
            gem(L, cx, base - 11, 2.2, 3.2, GOLDR, setting=False)

    # band
    yy, xx = np.mgrid[0:CH, 0:CW]
    top = np.array([band_edges(x)[0] for x in xs])
    bot = np.array([band_edges(x)[1] for x in xs])
    band = (xx >= 6) & (xx <= 121) & (yy >= top[xx]) & (yy <= bot[xx])

    def band_col(x, y):
        t_, b_ = band_edges(x)
        u = (x - CX) / 58
        # cylinder: brightest a third of the way in from the left
        lit = 1 - abs(u + 0.35) * 0.75
        v = (y - t_) / (b_ - t_)
        if v < 0.13:        # raised upper rim
            return ramp(METAL, lit * 0.9 + 0.15, x, y, False)
        if v > 0.86:        # raised lower rim, falls into shadow
            return ramp(METAL, lit * 0.55, x, y, False)
        if v < 0.19 or v > 0.80:
            return METAL[1]  # groove under the rims
        return ramp(METAL, lit * 0.72 + 0.05, x, y, False)
    L.fill(band, band_col)

    # pearls along both rims
    for x in range(10, 120, 5):
        t_, b_ = band_edges(x)
        for py in (t_ + 1.2, b_ - 1.6):
            L.put(x, py, METAL[6] if x < 70 else METAL[4])
            L.put(x + 1, py, METAL[3])

    # engraved vine across the middle of the band
    for x in range(10, 119):
        t_, b_ = band_edges(x)
        mid = (t_ + b_) / 2
        y = mid + 2.6 * math.sin(x * 0.42)
        if any(abs(x - g) < 8 for g in (28, CX, 100)):
            continue
        L.put(x, y + 1, METAL[1])
        L.put(x, y, METAL[5] if x < 80 else METAL[4])
        if x % 7 == 0:  # little leaves
            L.put(x + 1, y - 1.5 * math.copysign(1, math.cos(x * 0.42)), METAL[2])

    # stones on the band
    gem(L, 28, (band_edges(28)[0] + band_edges(28)[1]) / 2, 3.4, 4.2, GOLDR)
    gem(L, CX, (band_edges(CX)[0] + band_edges(CX)[1]) / 2, 5.0, 6.2, EMBR)
    gem(L, 100, (band_edges(100)[0] + band_edges(100)[1]) / 2, 3.4, 4.2, GOLDR)

    L.outline(OUTLINE)

    # the fifth point: a gold ink sketch, still being written
    cx, tip, hw = 114, 32, 9
    base = band_edges(cx)[0] + 1
    sketch = []
    for t in np.linspace(0, 1, 16):
        sketch.append((cx - hw + hw * t, base - (base - tip) * (t ** 0.8)))
    for t in np.linspace(0, 0.55, 9):
        sketch.append((cx + hw * t, tip + (base - tip) * (t ** 1.25)))
    for i, (x, y) in enumerate(sketch):
        if i % 2 == 0 or i > len(sketch) - 5:
            fade = i / len(sketch)
            L.put(x, y, GOLDR[3] if fade > 0.75 else GOLDR[2] if fade > 0.35 else GOLDR[1])
    # quill writing it: feather sweeping up and to the right
    nib_x, nib_y = sketch[-1]
    for i in range(34):
        x = nib_x + 1 + i * 0.36
        y = nib_y - 1 - i * 0.94
        shaft = (BONE if i > 3 else GOLDR[3])
        L.put(x, y, shaft)
        if 4 <= i <= 33:
            width = int(4.6 * math.sin((i - 4) / 30 * math.pi) ** 0.7 + 1)
            for k in range(1, width + 1):
                c = BONE if k == 1 else (206, 198, 184) if k < width else (150, 144, 134)
                L.put(x - k, y + k * 0.35, c)           # left vane, lit
                if k <= max(1, width - 1):
                    L.put(x + k * 0.9, y + k * 0.55 + 0.5, (176, 168, 156) if k < width - 1 else (122, 116, 108))
            if i % 4 == 0:  # barb gaps
                L.put(x - width, y + width * 0.35, (150, 144, 134))
    for (x, y, c) in ((nib_x, nib_y, GOLDR[4]), (nib_x + 0.6, nib_y - 0.8, GOLDR[2])):
        L.put(x, y, c)
    # one drop of ink falling
    for (x, y) in ((nib_x + 3, nib_y + 9), (nib_x + 3, nib_y + 10), (nib_x + 4, nib_y + 10)):
        L.put(x, y, GOLDR[1])
    L.put(nib_x + 3, nib_y + 8, GOLDR[3])
    return L


def framed_symbol(logo):
    S = 128
    L = Layer(S, S)
    r = 18

    def plate(x, y):
        dx = max(r - x, x - (S - 1 - r), 0)
        dy = max(r - y, y - (S - 1 - r), 0)
        d = math.hypot(dx, dy)
        if d > r:
            return None
        edge_dist = min(r - d if (dx or dy) else 99, x, y, S - 1 - x, S - 1 - y)
        if edge_dist < 1.5:
            return METAL[2]
        if edge_dist < 3:
            return METAL[5] if x + y < S else METAL[1]
        if edge_dist < 5:
            return OUTLINE
        g = max(0, 1 - math.hypot(x - 64, y - 70) / 80)
        return ramp([(14, 15, 20), OBSIDIAN, (34, 34, 42), (48, 40, 46)], 0.2 + g * 0.8, x, y)
    L.fill(np.ones((S, S), bool), plate)
    off_y = 22
    for y in range(logo.h):
        for x in range(logo.w):
            c = logo.a[y, x]
            if c[3] and 0 <= y + off_y < S:
                L.a[y + off_y, x] = c
    return L


# ---------------------------------------------------------------------------
# Menu background, 640x360: night over Valedorn
# ---------------------------------------------------------------------------
W, H = 640, 360
MOON = (122, 74, 24)
GLOW = (430, 300)


def sky():
    L = Layer(W, H)
    cols = [(9, 10, 14), (14, 15, 20), OBSIDIAN, (31, 31, 40), (44, 38, 47), (68, 44, 48), (98, 54, 48), (128, 68, 50)]
    band = fbm(W, H, 64, 3)
    for y in range(H):
        for x in range(W):
            glow = max(0.0, 1 - math.hypot((x - GLOW[0]) / 380, (y - GLOW[1]) / 150))
            halo = max(0.0, 1 - math.hypot(x - MOON[0], y - MOON[1]) / 90) ** 2
            t = (y / H) * 0.42 + glow ** 1.6 * 0.62 + halo * 0.22
            L.a[y, x] = (*ramp(cols, t, x, y), 255)
    rng = random.Random(7)
    # a faint river of stars running diagonally
    for _ in range(2600):
        x, y = rng.randrange(W), rng.randrange(int(H * 0.62))
        along = abs((y - 10) - (x * 0.32)) / 60
        if rng.random() < math.exp(-along * along) * band[y, x]:
            L.put(x, y, mix(tuple(L.a[y, x, :3]), (96, 98, 112), 0.6))
    for _ in range(520):
        x, y = rng.randrange(W), rng.randrange(int(H * 0.66))
        if math.hypot(x - MOON[0], y - MOON[1]) < MOON[2] + 14:
            continue
        b = rng.random()
        c = BONE if b > 0.95 else SILVER if b > 0.75 else (110, 112, 124) if b > 0.4 else (70, 72, 84)
        L.put(x, y, c)
        if b > 0.985:   # a few bright stars with a soft cross
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                L.put(x + dx, y + dy, (110, 112, 124))
            for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2)):
                L.put(x + dx, y + dy, (54, 56, 66))
    # moon with craters and a dark limb toward the lower right
    mx, my, r = MOON
    craters = [(-8, -6, 5), (6, 4, 4), (-2, 10, 3), (9, -9, 3), (-12, 5, 2.5), (2, -2, 2)]
    for y in range(my - r - 1, my + r + 2):
        for x in range(mx - r - 1, mx + r + 2):
            nx, ny = (x + 0.5 - mx) / r, (y + 0.5 - my) / r
            if nx * nx + ny * ny > 1:
                continue
            nz = math.sqrt(1 - nx * nx - ny * ny)
            lit = -0.45 * nx - 0.3 * ny + 0.84 * nz
            c = ramp([(118, 116, 116), (168, 164, 158), (204, 199, 190), BONE, (246, 242, 234)], 0.15 + lit * 0.8, x, y)
            for cx, cy, cr in craters:
                d = math.hypot(x + 0.5 - mx - cx, y + 0.5 - my - cy)
                if d < cr:
                    c = mix(c, (130, 126, 122), 0.45 if d < cr - 1 else 0.2)
                    if d >= cr - 1 and (x - mx - cx) > 0:
                        c = mix(c, (250, 246, 238), 0.5)
            L.put(x, y, c)
    # clouds: long thin streaks, moonlit on top, ember-warm underneath near the glow
    coarse = fbm(W // 6 + 2, H, 10, 31, 4)
    for y in range(96, 214):
        for x in range(W):
            fx = x / 6
            i = int(fx)
            v = coarse[y, i] + (coarse[y, i + 1] - coarse[y, i]) * (fx - i)
            dens = v - 0.56 - abs(y - 150) / 300 - 0.04 * math.sin(y * 0.5)
            if dens <= 0 and not (dens > -0.02 and BAYER[y % 4][x % 4] < 0.3):
                continue
            above = coarse[y - 2, i] - 0.56 - abs(y - 2 - 150) / 300 - 0.04 * math.sin((y - 2) * 0.5)
            below = coarse[min(H - 1, y + 2), i] - 0.56 - abs(y + 2 - 150) / 300
            warm = max(0.0, 1 - abs(x - GLOW[0]) / 260)
            c = mix((30, 30, 40), (40, 33, 40), warm)
            if above <= 0:
                c = mix((70, 72, 86), (84, 62, 62), warm)
            elif below <= 0:
                c = mix((34, 32, 42), (78, 46, 46), warm)
            L.put(x, y, c)
    return L


def mountains():
    """Two ranges. Each peak splits into a moonlit left face and a shadowed
    right face along a diagonal ridge, with jagged snow near the summits."""
    L = Layer(W, H)
    far = ridge_line(W, 222, 52, 0.0072, 12)
    near = ridge_line(W, 246, 22, 0.016, 44, sharp=False)
    jag = fbm(W, H, 5, 5, 2)
    # summits: local minima of the ridge line
    peaks = [x for x in range(W) if far[x] == min(far[max(0, x - 30):x + 31])]

    def nearest_peak(x):
        return min(peaks, key=lambda p: abs(p - x)) if peaks else x

    for x in range(W):
        px = nearest_peak(x)
        py = far[px]
        height = 230 - py  # how tall this summit is
        for y in range(int(far[x]), H):
            depth = y - far[x]
            # the ridge line runs down and slightly right from each summit
            ridge_x = px + (y - py) * 0.18 + (jag[y, x] - 0.5) * 6
            lit = x < ridge_x
            snow = depth < max(0.0, height * 0.55 - abs(x - px) * 0.12) + (jag[y, x] - 0.5) * 10
            if snow:
                c = (186, 190, 202) if lit else (98, 102, 120)
                if lit and depth < 2:
                    c = (220, 224, 232)
            else:
                c = (66, 66, 80) if lit else (40, 40, 52)
                # rock strata
                if int(y + x * (0.5 if lit else -0.5)) % 9 == 0:
                    c = mix(c, (30, 30, 40), 0.5)
                c = mix(c, (30, 31, 40), min(1.0, depth / 80))
            L.put(x, y, c)
    for x in range(W):
        slope = near[min(W - 1, x + 6)] - near[max(0, x - 6)]
        for y in range(int(near[x]), H):
            c = (40, 41, 52) if slope > 0 else (28, 29, 38)
            if y - near[x] < 1:
                c = (64, 64, 78) if slope > 0 else (44, 44, 56)
            if (x * 7 + y * 3) % 11 == 0 and y - near[x] > 6:
                c = (22, 26, 30)
            L.put(x, y, mix(c, (26, 27, 34), min(1, (y - near[x]) / 70)))
    for y in range(230, 266):
        for x in range(W):
            a = max(0.0, 1 - abs(y - 248) / 18) * 0.55
            if a > BAYER[y % 4][x % 4] and L.a[y, x, 3]:
                L.a[y, x, :3] = mix(tuple(L.a[y, x, :3]), (70, 70, 84), 0.4)
    return L


STONE = (27, 28, 36)
STONE_LIT = (50, 52, 64)
STONE_DK = (18, 19, 25)
MORTAR = (20, 21, 27)
ROOF = [(26, 22, 30), (36, 30, 40), (52, 44, 56), (72, 64, 78)]


def castle():
    L = Layer(W, H)
    # the hill and the road that climbs it
    hill = [(250, H), (290, 300), (330, 276), (380, 262), (540, 258), (590, 270), (630, 300), (W, 320), (W, H)]
    rock = fbm(W, H, 10, 9, 3)
    L.fill(L.mask_poly(hill), lambda x, y: (34, 36, 40) if rock[y, x] > 0.62 else (24, 26, 30) if rock[y, x] > 0.4 else (19, 21, 25))
    for i in range(220):
        t = i / 220
        x = 470 - 150 * t + 26 * math.sin(t * 9)
        y = 270 + 88 * t
        for k in range(int(2 + t * 5)):
            if (i + k) % 3:
                L.put(x + k, y, (48, 46, 50) if k < 2 else (38, 37, 42))

    def wall(x0, x1, top, bottom, crenel=True):
        m = L.mask_poly([(x0, bottom), (x0, top), (x1, top), (x1, bottom)])

        def stone(x, y):
            row = (y - top) // 4
            if (y - top) % 4 == 3:
                return MORTAR
            if (x + (row % 2) * 5) % 10 == 0:
                return MORTAR
            if x - x0 < 2:
                return STONE_LIT
            if x1 - x < 3:
                return STONE_DK
            n = rock[y % H, x % W]
            return mix(STONE, STONE_LIT, 0.35) if n > 0.66 else STONE
        L.fill(m, stone)
        if crenel:
            for cx in range(int(x0), int(x1), 7):
                for yy in range(int(top) - 4, int(top)):
                    for xx in range(cx, min(cx + 4, int(x1) + 1)):
                        L.put(xx, yy, STONE_LIT if xx == cx else STONE)

    def cone(x0, x1, base, height):
        cx = (x0 + x1) / 2
        m = L.mask_poly([(x0 - 3, base), (cx, base - height), (x1 + 3, base)])

        def tile(x, y):
            d = (x - cx) / ((x1 - x0) / 2 + 3)
            t = 0.75 - d * 0.6
            if (y - base) % 3 == 0:
                t -= 0.25
            return ramp(ROOF, t, x, y)
        L.fill(m, tile)
        for yy in range(int(base - height) - 7, int(base - height)):
            L.put(cx, yy, (60, 60, 72))

    def window(x, y, lit=True):
        for dy in range(5):
            for dx in range(3):
                if dy == 0 and dx != 1:
                    continue
                c = (GOLD if dy < 3 else GOLDR[1]) if lit else (12, 12, 16)
                L.put(x + dx, y + dy, c)
        if lit:  # soft glow on the stone around it
            for dx, dy in ((-1, 2), (3, 2), (1, -1), (-1, 3), (3, 3)):
                c = L.get(x + dx, y + dy)
                if c:
                    L.put(x + dx, y + dy, mix(c, GOLDR[0], 0.6))

    # curtain wall and gatehouse
    wall(330, 560, 214, 272)
    towers = [  # x0, x1, top, roof height (0 = battlements)
        (318, 340, 176, 30), (372, 392, 160, 0), (402, 446, 118, 52),
        (452, 470, 148, 0), (480, 504, 140, 36), (528, 548, 170, 24), (552, 566, 190, 0),
    ]
    for x0, x1, top, roof in towers:
        wall(x0, x1, top, 262, crenel=roof == 0)
        if roof:
            cone(x0, x1, top, roof)
    # gate: arched opening with firelight and a portcullis
    gx, gy = 424, 246
    for y in range(gy - 18, gy + 12):
        for x in range(gx - 9, gx + 10):
            if y > gy - 10 or math.hypot(x - gx, y - (gy - 10)) < 9:
                inner = y > gy - 8 or math.hypot(x - gx, y - (gy - 10)) < 7
                c = GOLDR[1] if inner else STONE_DK
                if inner and (x % 3 == 0 or (y - gy) % 4 == 0):
                    c = (36, 28, 24)
                L.put(x, y, c)
    # windows - antique gold used sparingly
    rng = random.Random(5)
    for x0, x1, top, _ in towers:
        for k in range(3):
            wx = rng.randrange(int(x0) + 3, max(int(x0) + 4, int(x1) - 5))
            wy = top + 10 + k * 22 + rng.randrange(6)
            if wy < 250:
                window(wx, wy, rng.random() < 0.65)
    for wx in (350, 362, 506, 518, 540):
        window(wx, 228, rng.random() < 0.6)
    # banner on the keep
    pole_x = 424
    for y in range(52, 66):
        L.put(pole_x, y, (60, 60, 72))
    for i in range(14):
        wave = math.sin(i * 0.6) * 1.2
        for j in range(6 - i // 4):
            L.put(pole_x + 1 + i, 54 + j + wave, EMBR[3] if j < 2 else EMBR[2])
        L.put(pole_x + 1 + i, 54 + wave - 1, EMBR[4] if i < 8 else EMBR[3])
    return L


def village():
    """The protagonist's poor village: thatched cottages, smoke, a fence and fields."""
    L = Layer(W, H)
    ground = [300 + 10 * math.sin(x * 0.012 + 1) for x in range(W)]
    field = fbm(W, H, 8, 77, 2)
    for x in range(150, 360):
        for y in range(int(ground[x]), H):
            row = (y + int(x * 0.25)) % 5 == 0  # ploughed rows
            c = (34, 34, 32) if row else (27, 29, 28)
            if field[y, x] > 0.6:
                c = (40, 40, 34)
            L.put(x, y, c)

    def cottage(x, y, w, h, roof_h, lit, chimney):
        # walls: rough plaster and timber
        for yy in range(y - h, y):
            for xx in range(x, x + w):
                beam = xx in (x, x + w - 1, x + w // 2) or yy == y - h
                c = (46, 38, 34) if beam else (66, 60, 56) if xx - x < w * 0.5 else (52, 48, 46)
                L.put(xx, yy, c)
        # thatch: overhanging, striped, lighter on the moon side
        for i in range(roof_h):
            yy = y - h - i
            span = (w / 2 + 3) * (1 - i / roof_h)
            for xx in range(int(x + w / 2 - span), int(x + w / 2 + span) + 1):
                left = xx < x + w / 2
                c = (82, 70, 50) if left else (54, 46, 36)
                if (xx + i) % 4 == 0:
                    c = mix(c, (30, 26, 22), 0.5)
                if i == 0 and xx % 2:
                    c = (40, 34, 28)
                L.put(xx, yy, c)
        # door and window
        for yy in range(y - 7, y):
            for xx in range(x + 2, x + 5):
                L.put(xx, yy, (30, 22, 18))
        wx = x + w - 7
        for yy in range(y - h + 4, y - h + 8):
            for xx in range(wx, wx + 4):
                L.put(xx, yy, GOLD if lit else (16, 16, 20))
        if lit:
            L.put(wx + 1, y - h + 5, GOLDR[3])
            for xx in range(wx, wx + 4):
                L.put(xx, y - h + 6, GOLDR[1])
        if chimney:
            cx = x + w - 6
            for yy in range(y - h - roof_h + 2, y - h - 1):
                for xx in (cx, cx + 1, cx + 2):
                    L.put(xx, yy, (44, 40, 40))
            # smoke drifting toward the right
            for i in range(60):
                sx = cx + 1 + i * 0.5 + 3 * math.sin(i * 0.25)
                sy = y - h - roof_h - i * 0.9
                a = max(0, 1 - i / 60)
                for k in range(1 + i // 12):
                    if BAYER[int(sy) % 4][int(sx + k) % 4] < a * 0.8:
                        L.put(sx + k, sy, (84, 84, 94), 150)
    cottage(196, 318, 30, 14, 12, True, True)
    cottage(236, 322, 24, 12, 10, False, False)
    cottage(272, 318, 34, 15, 13, True, True)
    cottage(166, 324, 22, 11, 9, False, True)
    # fence
    for x in range(160, 340, 6):
        y = int(ground[x]) + 22
        for yy in range(y - 6, y):
            L.put(x, yy, (50, 42, 36))
        L.put(x, y - 6, (74, 64, 54))
    for x in range(160, 336):
        y = int(ground[x]) + 22
        L.put(x, y - 4, (44, 36, 30))
    return L


def pine(L, x, base, height, rng, dark, mid, lit):
    """A layered conifer: jagged tiers, moonlight on the left edges."""
    tiers = max(4, height // 9)
    for yy in range(int(base - 6), int(base)):
        for xx in (x - 1, x, x + 1):
            L.put(xx, yy, (26, 20, 18))
    for t in range(tiers):
        frac = t / tiers
        top = base - height + frac * height * 0.86
        bottom = top + height / tiers * 1.7
        width = (0.18 + frac * 0.42) * height * 0.5
        for yy in range(int(top), int(bottom)):
            p = (yy - top) / max(1, bottom - top)
            half = width * p
            jag = rng.random() * 1.5
            for xx in range(int(x - half - jag), int(x + half + jag) + 1):
                rel = (xx - x) / max(1, half)
                if rel < -0.6 and p > 0.2:
                    c = lit
                elif rel < -0.1:
                    c = mid
                else:
                    c = dark
                if p > 0.85 and rng.random() < 0.5:  # ragged bottom fringe
                    c = dark
                L.put(xx, yy, c)
        # needle speckles
        for _ in range(int(width)):
            xx = x - rng.random() * width * 0.8
            yy = top + rng.random() * (bottom - top)
            L.put(xx, yy, lit)
    L.put(x, base - height - 1, mid)


def trees():
    L = Layer(W, H)
    rng = random.Random(3)
    ground = [344 - 8 * math.sin(x * 0.01) for x in range(W)]
    # back row, smaller and greyer
    for x in list(range(-10, 160, 13)) + list(range(570, W + 10, 12)):
        pine(L, x + rng.randint(-3, 3), ground[min(W - 1, max(0, x))] - 4, rng.randint(40, 62), rng,
             (18, 28, 26), (26, 40, 34), (44, 62, 54))
    # front row, darker and larger at the edges
    for x in list(range(-14, 130, 22)) + list(range(596, W + 20, 20)):
        pine(L, x + rng.randint(-4, 4), ground[min(W - 1, max(0, x))] + 6, rng.randint(80, 118), rng,
             (10, 17, 15), (18, 30, 25), FOREST)
    for x in range(W):
        for y in range(int(ground[x]), H):
            L.put(x, y, (11, 16, 14))
        if rng.random() < 0.5:  # grass tufts
            for k in range(rng.randint(1, 4)):
                L.put(x, ground[x] - k, (20, 34, 28) if k < 2 else FOREST)
    # low fog in front of everything
    fog = fbm(W, H, 32, 99, 3)
    for y in range(300, H):
        for x in range(W):
            a = max(0.0, 1 - abs(y - 336) / 30) * (fog[y, x] * 1.2 - 0.2)
            if a > BAYER[y % 4][x % 4]:
                if L.a[y, x, 3]:
                    L.a[y, x, :3] = mix(tuple(L.a[y, x, :3]), (74, 76, 88), 0.3)
                else:
                    L.put(x, y, (74, 76, 88), 110)
    return L


def main():
    logo = crown()
    save(logo.image(), "assets", "ui", "crown_logo.png")
    sym = framed_symbol(logo)
    save(sym.image(), "assets", "ui", "crown_symbol.png")
    save(sym.image(2), "icon.png")
    for name, fn in (("sky", sky), ("mountains", mountains), ("castle", castle),
                     ("village", village), ("trees", trees)):
        save(fn().image(), "assets", "environments", "menu", name + ".png")


if __name__ == "__main__":
    main()
