"""The player character, drawn entirely in code.

Run from the repository root:  python3 tools/gen_characters.py
Requires: Pillow, numpy

The player is built from layers so every appearance option combines:

  class_back -> hair_back -> body -> outfit | class -> face -> class_over -> hair_front -> weapon

Recolourable pixels are stored as keys instead of final colours, and the
game swaps them for the chosen palette with a shader:
  (i, 0, 255)  -> skin ramp entry i
  (i, 255, 0)  -> hair ramp entry i
where i = 0, 64, 128, 192, 255 selects ramp entry 0..4
(outline, dark, shadow, base, highlight). Every other colour is final.

Each sheet is 2 frames of 32x48 (idle breathing), left to right.

Outputs under assets/characters/player/ and assets/ui/icons/.
"""
import math
import os


import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "characters", "player")
ICONS = os.path.join(ROOT, "assets", "ui", "icons")
FW, FH = 32, 48
CX = 16.0
LIGHT = np.array([-0.6, -0.5, 0.62])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
KEYS = [0, 64, 128, 192, 255]
OUTLINE = (24, 18, 24)
GOLD = [(92, 66, 34), (138, 104, 58), (197, 163, 106), (222, 194, 140), (246, 226, 182)]


def skin(i):
    return (KEYS[i], 0, 255)


def hair(i):
    return (KEYS[i], 255, 0)


# ---------------------------------------------------------------------------
# Palettes the game offers. Five entries each: outline, dark, shadow, base, light.
# ---------------------------------------------------------------------------
SKIN_TONES = {
    "porcelain": [(64, 36, 38), (176, 128, 116), (214, 168, 150), (240, 204, 184), (252, 230, 214)],
    "fair": [(62, 34, 32), (170, 112, 92), (208, 150, 122), (232, 184, 152), (246, 212, 186)],
    "olive": [(54, 32, 26), (142, 96, 64), (178, 128, 90), (206, 160, 118), (228, 190, 150)],
    "tan": [(50, 28, 22), (124, 76, 50), (160, 106, 72), (190, 136, 98), (214, 166, 126)],
    "brown": [(40, 22, 18), (92, 54, 36), (124, 78, 52), (154, 104, 72), (182, 134, 98)],
    "deep": [(26, 14, 12), (58, 34, 24), (82, 50, 36), (108, 70, 50), (138, 98, 72)],
}
HAIR_COLORS = {
    "black": [(12, 10, 14), (28, 26, 32), (42, 38, 48), (62, 58, 70), (96, 92, 108)],
    "dark_brown": [(22, 12, 8), (50, 32, 22), (72, 48, 32), (98, 68, 46), (134, 100, 72)],
    "chestnut": [(32, 14, 8), (90, 44, 22), (126, 66, 34), (158, 92, 50), (196, 132, 80)],
    "auburn": [(34, 10, 10), (98, 32, 24), (140, 50, 34), (174, 76, 50), (208, 116, 80)],
    "ash_blonde": [(54, 42, 28), (148, 126, 90), (186, 164, 122), (214, 196, 156), (240, 228, 196)],
    "copper": [(46, 14, 6), (138, 48, 18), (184, 74, 30), (214, 106, 48), (240, 150, 86)],
    "silver": [(38, 38, 44), (118, 120, 128), (160, 162, 170), (194, 196, 204), (230, 232, 238)],
    "white": [(58, 56, 60), (174, 170, 168), (206, 202, 198), (228, 226, 222), (250, 248, 244)],
}

# Fixed cloth and material ramps (outline, dark, shadow, base, light)
BROWN = [(36, 22, 18), (72, 48, 34), (98, 68, 46), (124, 90, 60), (152, 116, 82)]
DARK_CLOTH = [(22, 18, 18), (44, 38, 36), (58, 50, 46), (74, 64, 58), (94, 82, 74)]
LINEN = [(58, 54, 48), (160, 152, 134), (192, 184, 164), (218, 210, 190), (238, 232, 216)]
FOREST = [(16, 24, 20), (36, 56, 46), (50, 74, 60), (66, 96, 78), (88, 120, 98)]
ASHEN = [(24, 24, 28), (60, 60, 66), (80, 80, 88), (102, 102, 110), (128, 128, 136)]
SLATE = [(20, 24, 32), (46, 54, 70), (62, 72, 92), (80, 92, 114), (102, 114, 136)]
EMBER = [(40, 14, 14), (96, 36, 34), (128, 50, 46), (152, 68, 60), (184, 98, 86)]
LEATHER = [(28, 18, 12), (70, 44, 26), (96, 62, 36), (122, 82, 50), (150, 108, 70)]
BOOT = [(20, 14, 12), (46, 32, 24), (62, 44, 32), (80, 58, 42), (104, 78, 58)]
METAL = [(28, 30, 36), (84, 88, 98), (124, 128, 138), (166, 170, 178), (220, 224, 230)]
MAIL = [(28, 30, 34), (70, 72, 80), (96, 98, 106), (122, 124, 132), (156, 158, 166)]
WOOD = [(30, 18, 10), (78, 50, 28), (104, 70, 40), (132, 94, 58), (164, 124, 82)]
JERKIN = [(24, 26, 16), (58, 62, 36), (78, 82, 48), (100, 104, 62), (126, 128, 82)]
ROBE = [(12, 16, 30), (28, 38, 68), (40, 54, 94), (56, 74, 122), (80, 102, 154)]
SHADOW = [(8, 8, 12), (24, 24, 30), (34, 34, 42), (48, 48, 58), (66, 66, 78)]
TABARD = [(60, 56, 50), (170, 164, 150), (206, 200, 186), (230, 224, 212), (248, 244, 236)]
CAPE = [(14, 18, 32), (34, 44, 76), (46, 60, 100), (62, 80, 128), (86, 106, 156)]

PRESENTATIONS = {
    #             shoulder, waist, hip, arm radius, head rx
    "masculine": dict(sh=7.4, wa=5.4, hip=5.8, arm=1.55, hrx=6.7),
    "feminine": dict(sh=6.0, wa=4.4, hip=6.0, arm=1.3, hrx=6.3),
    "neutral": dict(sh=6.7, wa=5.0, hip=5.8, arm=1.45, hrx=6.5),
}
HEAD_CY = 13.0
HEAD_RY = 7.0


# ---------------------------------------------------------------------------
# geometry helpers
# ---------------------------------------------------------------------------
YY, XX = np.mgrid[0:FH, 0:FW] + 0.5


def ellipse_mask(cx, cy, rx, ry):
    return ((XX - cx) / rx) ** 2 + ((YY - cy) / ry) ** 2 <= 1


def capsule_mask(x0, y0, x1, y1, r):
    px, py = XX - x0, YY - y0
    dx, dy = x1 - x0, y1 - y0
    t = np.clip((px * dx + py * dy) / (dx * dx + dy * dy), 0, 1)
    return (px - t * dx) ** 2 + (py - t * dy) ** 2 <= r * r


def poly_mask(pts):
    m = Image.new("L", (FW, FH), 0)
    ImageDraw.Draw(m).polygon([(float(x), float(y)) for x, y in pts], fill=255)
    return np.array(m) > 0


def tone(nx, ny, bias=0.0):
    nz = math.sqrt(max(0.0, 1 - nx * nx - ny * ny))
    d = float(np.dot(LIGHT, [nx, ny, nz])) + bias
    return 4 if d > 0.8 else 3 if d > 0.42 else 2 if d > 0.1 else 1


class Sprite:
    """One 32x48 frame. Pixels hold RGB tuples or None."""

    def __init__(self):
        self.px = [[None] * FW for _ in range(FH)]

    def put(self, x, y, c):
        x, y = int(x), int(y)
        if 0 <= x < FW and 0 <= y < FH and c is not None:
            self.px[y][x] = c

    def fill(self, mask, fn):
        ys, xs = np.nonzero(mask)
        for y, x in zip(ys, xs):
            self.put(x, y, fn(x + 0.5, y + 0.5))

    def mask(self):
        return np.array([[c is not None for c in row] for row in self.px])

    def outline(self, color, only_outside=None):
        """Outline the filled area; `only_outside` limits it to pixels
        outside another mask (so a sleeve edge does not cut the body)."""
        f = self.mask()
        pad = np.pad(f, 1)
        grow = np.zeros_like(f)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            grow |= pad[1 + dy:1 + dy + FH, 1 + dx:1 + dx + FW]
        edge = grow & ~f
        if only_outside is not None:
            edge &= ~only_outside
        for y, x in zip(*np.nonzero(edge)):
            self.px[y][x] = color

    def image(self):
        img = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        p = img.load()
        for y in range(FH):
            for x in range(FW):
                if self.px[y][x] is not None:
                    p[x, y] = (*self.px[y][x], 255)
        return img


def cyl(ramp_fn, cx, half, bias=0.0):
    """Shade across a vertical cylinder centred on cx."""
    def f(x, y):
        nx = max(-0.98, min(0.98, (x - cx) / max(0.5, half)))
        return ramp_fn(tone(nx, -0.15, bias))
    return f


def sphere(ramp_fn, cx, cy, rx, ry, bias=0.0):
    def f(x, y):
        nx, ny = (x - cx) / rx, (y - cy) / ry
        if nx * nx + ny * ny > 1:
            nx, ny = nx * 0.99, ny * 0.99
        return ramp_fn(tone(nx, ny, bias))
    return f


def r_of(ramp):
    return lambda i: ramp[i]


# ---------------------------------------------------------------------------
# body parts as masks, shared by the body and every outfit
# ---------------------------------------------------------------------------
def torso_points(p, top=22.5, bottom=34.0, grow=0.0):
    sh, wa, hip = p["sh"] + grow, p["wa"] + grow, p["hip"] + grow
    return [(CX - sh + 1, top), (CX + sh - 1, top), (CX + sh, top + 2), (CX + wa, 30.0),
            (CX + hip, bottom), (CX - hip, bottom), (CX - wa, 30.0), (CX - sh, top + 2)]


def torso_mask(p, top=22.5, bottom=34.0, grow=0.0):
    return poly_mask(torso_points(p, top, bottom, grow))


def arm_line(p, side):
    sx = CX + side * (p["sh"] - 0.6)
    return (sx, 24.6, sx + side * 0.9, 33.0)


def arm_mask(p, side, grow=0.0, y_from=0.0, y_to=99.0):
    x0, y0, x1, y1 = arm_line(p, side)
    m = capsule_mask(x0, y0, x1, y1, p["arm"] + grow)
    return m & (YY >= y_from) & (YY <= y_to)


def hand_mask(p, side):
    _, _, x1, y1 = arm_line(p, side)
    return ellipse_mask(x1, y1 + 1.3, 1.6, 1.7)


def leg_mask(p, side, grow=0.0, y_from=0.0, y_to=99.0):
    x = CX + side * 2.5
    m = capsule_mask(x, 33.0, x + side * 0.3, 44.2, 2.15 + grow)
    return m & (YY >= y_from) & (YY <= y_to)


def foot_mask(side, grow=0.0):
    return ellipse_mask(CX + side * 3.0, 45.4, 2.6 + grow, 1.5 + grow * 0.5)


def head_mask(p):
    return ellipse_mask(CX, HEAD_CY, p["hrx"], HEAD_RY)


# ---------------------------------------------------------------------------
# body (skin keyed)
# ---------------------------------------------------------------------------
def body(p):
    s = Sprite()
    for side in (-1, 1):
        s.fill(leg_mask(p, side), cyl(skin, CX + side * 2.6, 2.2))
        s.fill(foot_mask(side), cyl(skin, CX + side * 3, 2.6))
    s.fill(torso_mask(p), lambda x, y: skin(tone((x - CX) / (p["sh"] + 1), -0.1)))
    neck = poly_mask([(CX - 2, 18.5), (CX + 2, 18.5), (CX + 2, 23.5), (CX - 2, 23.5)])
    s.fill(neck, lambda x, y: skin(2 if y < 21.5 else 3 if x < CX else 2))
    torso = s.mask()
    for side in (-1, 1):
        ax = arm_line(p, side)[0]
        s.fill(arm_mask(p, side), cyl(skin, ax, p["arm"] + 0.4))
        s.fill(hand_mask(p, side), sphere(skin, arm_line(p, side)[2], 34.3, 1.6, 1.7))
        # a dark seam where the arm meets the torso
        am = arm_mask(p, side)
        for y, x in zip(*np.nonzero(am)):
            nx = x - side
            if 0 <= nx < FW and torso[y][nx] and not am[y][nx] and y > 25:
                s.px[y][x] = skin(1)
    for side in (-1, 1):  # ears
        s.fill(ellipse_mask(CX + side * (p["hrx"] - 0.2), 14.2, 1.2, 1.6), lambda x, y: skin(2))
    s.fill(head_mask(p), sphere(skin, CX, HEAD_CY, p["hrx"], HEAD_RY))
    s.put(CX - 1, 21, skin(1))  # shadow under the chin
    s.put(CX, 21, skin(1))
    s.outline(skin(0))
    return s


# ---------------------------------------------------------------------------
# faces (eyes fixed colour, brows keyed to hair, mouth keyed to skin)
# ---------------------------------------------------------------------------
EYE = (34, 24, 30)
GLINT = (250, 248, 244)


SCLERA = (232, 226, 216)


def face(preset):
    """Three-pixel eyes (white, iris, pupil+glint), brows, lids, nose and mouth."""
    s = Sprite()
    lx, rx = 12, 18  # left pixel of each iris
    top = {"bright": 13, "calm": 14, "sharp": 14, "gentle": 13}[preset]
    for side, x0 in ((-1, lx), (1, rx)):
        white = x0 - 1 if side < 0 else x0 + 2  # the white sits on the outer side
        for y in range(top, 16):
            s.put(x0, y, EYE)
            s.put(x0 + 1, y, EYE)
            s.put(white, y, SCLERA if y > top or preset != "sharp" else skin(1))
        s.put(x0 + (0 if side < 0 else 1), top, GLINT if preset in ("bright", "gentle") else EYE)
        for x in range(x0 - 1, x0 + 3):  # upper lid
            s.put(x, top - 1, skin(1))
        if preset == "calm":  # heavy lids half over the iris
            s.put(x0, top, skin(2))
            s.put(x0 + 1, top, skin(2))
            s.put(white, top, skin(2))
        if preset == "gentle":  # lash flick at the outer corner
            s.put(white + side, top - 1, skin(0))
        s.put(x0 + (1 if side < 0 else 0), 16, skin(2))  # lower lid shadow
    brows = {
        "bright": [(11, 11), (12, 10), (13, 10), (18, 10), (19, 10), (20, 11)],
        "calm": [(11, 11), (12, 11), (13, 11), (18, 11), (19, 11), (20, 11)],
        "sharp": [(11, 11), (12, 11), (13, 12), (18, 12), (19, 11), (20, 11)],
        "gentle": [(11, 11), (12, 10), (13, 11), (18, 11), (19, 10), (20, 11)],
    }[preset]
    for x, y in brows:
        s.put(x, y, hair(1))
    s.put(16, 15, skin(2))  # nose: shadow side and lit tip
    s.put(16, 16, skin(2))
    s.put(15, 16, skin(4))
    s.put(15, 18, skin(1))  # mouth
    s.put(16, 18, skin(1))
    s.put(15, 19, skin(4))  # lower-lip highlight
    if preset in ("bright", "gentle"):
        s.put(14, 17 if preset == "bright" else 18, skin(2))  # smile corners
        s.put(17, 17 if preset == "bright" else 18, skin(2))
    if preset == "sharp":
        s.put(17, 18, skin(2))
    if preset == "gentle":
        s.put(11, 17, skin(4))  # blush highlight
        s.put(20, 17, skin(2))
    return s


# ---------------------------------------------------------------------------
# hair (keyed to hair ramp): a front layer and a back layer per style
# ---------------------------------------------------------------------------
def hair_shade(cx=CX, cy=11.0, rx=7.8, ry=7.2):
    def f(x, y):
        nx, ny = (x - cx) / rx, (y - cy) / ry
        i = tone(max(-0.98, min(0.98, nx)), max(-0.98, min(0.98, ny)))
        if (int(x) * 2 + int(y // 3)) % 5 == 0 and i > 1:  # strands
            i -= 1
        d = math.hypot(x - (cx - 2.2), y - (cy - 3.0))
        if 2.2 < d < 3.6 and x < cx + 1 and (int(x) + int(y)) % 2 == 0:
            i = 4  # sheen
        return hair(i)
    return f


def cap_mask(p, fringe_y, side_y=15.5, top=3.6):
    cap = ellipse_mask(CX, 11.2, p["hrx"] + 1.2, 11.2 - top)
    xs = np.abs(XX - CX)
    line = np.where(xs < 4.6, fringe_y, np.where(xs < p["hrx"] - 0.4, fringe_y + (xs - 4.6) * 1.6, side_y))
    return cap & (YY <= line)


def hair_style(p, style):
    front, back = Sprite(), Sprite()
    sh = hair_shade()
    if style == "short":
        m = cap_mask(p, 10.2, 14.5)
        jag = ((XX.astype(int) % 3) == 0) & (YY < 11.6) & (np.abs(XX - CX) < 5)
        front.fill(m | (jag & ellipse_mask(CX, 11, 6, 2)), sh)
    elif style == "messy":
        m = cap_mask(p, 10.6, 15.0, top=3.0)
        spikes = poly_mask([(9, 7), (8, 3), (12, 5), (13, 1.5), (16, 4), (19, 1.8), (20, 5), (24, 3.5), (23, 8)])
        fringe = poly_mask([(10, 9), (12, 12.6), (13.5, 9.5), (15.5, 12.4), (17, 9.5), (18.8, 12.0), (20, 9.3), (22, 11.2), (22, 8)])
        front.fill(m | spikes | fringe, sh)
    elif style == "long":
        m = cap_mask(p, 9.8, 16.0)
        curtains = poly_mask([(CX - p["hrx"] - 1.6, 11), (CX - p["hrx"] + 1.0, 11), (CX - p["hrx"] + 0.6, 26), (CX - p["hrx"] - 2.0, 27.5)]) \
            | poly_mask([(CX + p["hrx"] - 1.0, 11), (CX + p["hrx"] + 1.6, 11), (CX + p["hrx"] + 2.0, 27.5), (CX + p["hrx"] - 0.6, 26)])
        front.fill(m | curtains, sh)
        back.fill(poly_mask([(CX - 8.4, 10), (CX + 8.4, 10), (CX + 8.8, 30), (CX, 31.5), (CX - 8.8, 30)]), hair_shade(CX, 18, 9, 14))
    elif style == "ponytail":
        m = cap_mask(p, 9.2, 13.5)
        front.fill(m, sh)
        tail = capsule_mask(CX + 6.5, 10.5, CX + 9.0, 24.0, 2.4) | ellipse_mask(CX + 7.5, 9.5, 2.8, 2.8)
        back.fill(tail, hair_shade(CX + 8, 16, 3, 9))
        for y in (11, 12):
            for x in (22, 23, 24):
                back.put(x, y, EMBER[2])
    elif style == "braid":
        m = cap_mask(p, 9.6, 15.5)
        part = (np.abs(XX - (CX - 2.5)) < 0.6) & (YY < 9) & (YY > 4.5)
        front.fill(m, sh)
        for y, x in zip(*np.nonzero(part & m)):
            front.px[y][x] = hair(1)
        for i in range(7):  # braid over the left shoulder, links alternating
            bx = CX - p["hrx"] + 0.4 - i * 0.15 + (0.6 if i % 2 else -0.6)
            by = 16.5 + i * 2.0
            front.fill(ellipse_mask(bx, by, 1.9, 1.4), hair_shade(bx, by, 2, 1.5))
        for x in (int(CX - p["hrx"]) - 1, int(CX - p["hrx"])):
            front.put(x, 30, EMBER[2])
    elif style == "shaved":
        m = cap_mask(p, 9.0, 13.0, top=5.4) & head_mask(p)
        front.fill(m, lambda x, y: hair(2) if (int(x) + int(y)) % 2 else hair(1))
        front.outline(None)
        return front, back
    # Outline the hair, but never across the face below the forehead.
    front.outline(hair(0), head_mask(p) & (YY > 11.5))
    back.outline(hair(0))
    return front, back


# ---------------------------------------------------------------------------
# clothing
# ---------------------------------------------------------------------------
def shade_part(ramp, cx, half):
    return cyl(r_of(ramp), cx, half)


def trousers(s, p, ramp, y_from=33.0, y_to=44.0):
    for side in (-1, 1):
        s.fill(leg_mask(p, side, 0.45, y_from, y_to), shade_part(ramp, CX + side * 2.6, 2.6))
    for y in range(int(y_from), int(y_to)):  # the gap between the legs
        if s.px[y][16] is not None and y > 36:
            s.px[y][16] = ramp[0] if s.px[y][15] and s.px[y][17] else s.px[y][16]


def boots(s, p, ramp, top=41.0):
    for side in (-1, 1):
        s.fill(leg_mask(p, side, 0.55, top, 46) | foot_mask(side, 0.4), shade_part(ramp, CX + side * 3, 3.0))
        s.put(CX + side * 2.6, top, ramp[4] if side < 0 else ramp[3])


def sleeves(s, p, ramp, y_to):
    for side in (-1, 1):
        ax = arm_line(p, side)[0]
        s.fill(arm_mask(p, side, 0.5, 0, y_to), shade_part(ramp, ax, p["arm"] + 0.8))


def tunic(s, p, ramp, bottom=37.0, flare=1.0):
    pts = torso_points(p, 22.0, 34.0, 0.5)
    pts = pts[:4] + [(CX + p["hip"] + 0.5 + flare, bottom), (CX - p["hip"] - 0.5 - flare, bottom)] + pts[6:]
    s.fill(poly_mask(pts), lambda x, y: ramp[tone((x - CX) / (p["sh"] + 1.5), -0.1)])


def belt(s, p, ramp, y=31, buckle=None):
    for x in range(int(CX - p["wa"] - 1), int(CX + p["wa"] + 2)):
        if s.px[y][x] is not None:
            s.px[y][x] = ramp[3] if x < CX else ramp[2]
    if buckle:
        s.put(CX - 1, y, buckle[4])
        s.put(CX, y, buckle[2])
        s.put(CX - 1, y + 1, buckle[2])
        s.put(CX, y + 1, buckle[1])


def folds(s, p, ramp, bottom):
    """Two vertical folds below the waist and a crease toward each armpit."""
    for x, y0 in ((CX - 2.0, 33), (CX + 2.0, 34)):
        for y in range(y0, int(bottom)):
            if s.px[y][int(x)] in ramp:
                s.px[y][int(x)] = ramp[1] if x < CX else ramp[2]
    for side in (-1, 1):
        for k in range(3):
            x, y = int(CX + side * (p["sh"] - 2 - k * 0.6)), 24 + k
            if s.px[y][x] in ramp:
                s.px[y][x] = ramp[2]


def seam(s, ramp, color):
    """Stitch dots along the side seams of a garment."""
    for y in range(FH):
        row = [x for x in range(FW) if s.px[y][x] in ramp]
        if len(row) > 4 and y % 2 == 0:
            for x in (row[1], row[-2]):
                s.px[y][x] = color


def finish(s, protect=None):
    s.outline(OUTLINE, protect)
    return s


def outfit(p, oid, body_mask):
    s = Sprite()
    if oid == "patched_tunic":
        trousers(s, p, DARK_CLOTH)
        boots(s, p, BOOT)
        tunic(s, p, BROWN)
        sleeves(s, p, BROWN, 29.5)
        folds(s, p, BROWN, 37)
        seam(s, BROWN, BROWN[1])
        belt(s, p, [(0,) * 3, (110, 92, 60), (140, 118, 80), (170, 146, 104), (196, 174, 132)], 31)
        for (x0, y0, w, h) in ((11, 26, 3, 3), (18, 33, 3, 2)):  # patches with stitches
            for y in range(y0, y0 + h):
                for x in range(x0, x0 + w):
                    s.put(x, y, ASHEN[3] if (x + y) % 2 else ASHEN[2])
            s.put(x0 - 1, y0, BROWN[1])
            s.put(x0 + w, y0 + h - 1, BROWN[1])
    elif oid == "farmhand":
        trousers(s, p, FOREST)
        boots(s, p, BOOT)
        s.fill(torso_mask(p, 22.0, 34.0, 0.5), lambda x, y: LINEN[tone((x - CX) / (p["sh"] + 1.5), -0.1)])
        sleeves(s, p, LINEN, 28.0)
        folds(s, p, LINEN, 34)
        bib = poly_mask([(CX - 3.6, 26.5), (CX + 3.6, 26.5), (CX + p["hip"] + 0.5, 34.5), (CX - p["hip"] - 0.5, 34.5)])
        s.fill(bib, lambda x, y: FOREST[tone((x - CX) / (p["sh"] + 1.5), -0.1)])
        for side in (-1, 1):  # straps
            for y in range(22, 27):
                s.put(CX + side * 3 - (1 if side > 0 else 0), y, FOREST[2])
        s.put(CX - 3, 27, GOLD[2])
        s.put(CX + 2, 27, GOLD[2])
        for x in range(int(CX - 1), int(CX + 1)):  # pocket
            s.put(x, 29, FOREST[1])
    elif oid == "traveler":
        trousers(s, p, LEATHER)
        boots(s, p, BOOT, 40.0)
        tunic(s, p, ASHEN, 36.0, 0.5)
        sleeves(s, p, ASHEN, 33.0)
        folds(s, p, ASHEN, 36)
        # a short travelling cape over the shoulders, open at the front
        cape = ellipse_mask(CX, 23.5, p["sh"] + 2.2, 6.0) & (YY >= 21.0) & ~(np.abs(XX - CX) < 2.2)
        s.fill(cape, lambda x, y: SLATE[tone((x - CX) / (p["sh"] + 3), (y - 24) / 8)])
        for x in range(FW):  # hem
            for y in range(26, 31):
                if s.px[y][x] in SLATE and (y + 1 >= FH or s.px[y + 1][x] not in SLATE):
                    s.px[y][x] = SLATE[1]
        for x in range(int(CX - 3), int(CX + 3)):  # scarf
            for y in (21, 22):
                s.put(x, y, EMBER[3] if x < CX else EMBER[2])
        s.put(CX + 1, 23, EMBER[2])
        s.put(CX + 1, 24, EMBER[1])
    elif oid == "laborer":
        trousers(s, p, DARK_CLOTH)
        boots(s, p, BOOT)
        shirt = [(70, 72, 76), (150, 152, 158), (178, 182, 188), (204, 208, 212), (226, 230, 234)]
        s.fill(torso_mask(p, 22.0, 34.0, 0.5), lambda x, y: shirt[tone((x - CX) / (p["sh"] + 1.5), -0.1)])
        sleeves(s, p, shirt, 31.0)
        vest = torso_mask(p, 22.5, 34.5, 0.6) & (np.abs(XX - CX) > 1.6)
        s.fill(vest, lambda x, y: LEATHER[tone((x - CX) / (p["sh"] + 1.5), -0.1)])
        seam(s, LEATHER, LEATHER[1])
        belt(s, p, DARK_CLOTH, 32, GOLD)
        s.fill(ellipse_mask(CX + 4.5, 34.0, 1.6, 1.6), lambda x, y: LEATHER[2])  # pouch
    return finish(s, None)


def class_gear(p, cid):
    """Returns (main, back, over) sprites for a class's starting look."""
    s, back, over = Sprite(), Sprite(), Sprite()
    if cid == "warrior":
        trousers(s, p, DARK_CLOTH)
        boots(s, p, METAL, 40.5)
        tunic(s, p, MAIL, 37.5, 1.2)  # mail skirt
        for y in range(34, 38):
            for x in range(FW):
                if s.px[y][x] in MAIL[1:] and (x + y) % 2 == 0:
                    s.px[y][x] = MAIL[1]
        sleeves(s, p, MAIL, 31.0)
        plate = torso_mask(p, 22.5, 33.0, 0.6)
        s.fill(plate, lambda x, y: METAL[min(4, tone((x - CX) / (p["sh"] + 1.2), -0.1) + (1 if abs(x - CX + 0.5) < 0.6 else 0))])
        for side in (-1, 1):  # pauldrons
            s.fill(ellipse_mask(CX + side * (p["sh"] - 0.2), 24.2, 3.0, 2.3), sphere(r_of(METAL), CX + side * (p["sh"] - 0.2), 24.2, 3, 2.3))
        belt(s, p, LEATHER, 33, GOLD)
    elif cid == "archer":
        trousers(s, p, LEATHER)
        boots(s, p, BOOT, 39.5)
        tunic(s, p, JERKIN, 36.5, 0.6)
        sleeves(s, p, JERKIN, 29.0)
        for side in (-1, 1):  # bracers
            ax = arm_line(p, side)[0]
            s.fill(arm_mask(p, side, 0.55, 30.0, 33.0), shade_part(LEATHER, ax, 2))
        hood = poly_mask([(CX - 5, 20.5), (CX + 5, 20.5), (CX + 6, 23.5), (CX, 25.5), (CX - 6, 23.5)])
        s.fill(hood, lambda x, y: FOREST[tone((x - CX) / 7, -0.4)])
        for i in range(14):  # quiver strap, right shoulder to left hip
            s.put(CX + 4 - i * 0.75, 23 + i * 0.75, LEATHER[1])
            s.put(CX + 5 - i * 0.75, 23 + i * 0.75, LEATHER[3])
        belt(s, p, LEATHER, 32)
    elif cid == "mage":
        boots(s, p, BOOT, 43.0)
        robe = poly_mask(torso_points(p, 22.0, 34.0, 0.5)[:4] + [(CX + p["hip"] + 2.6, 45.0), (CX - p["hip"] - 2.6, 45.0)] + torso_points(p, 22.0, 34.0, 0.5)[6:])
        s.fill(robe, lambda x, y: ROBE[tone((x - CX) / (p["sh"] + 3), -0.1)])
        for side in (-1, 1):  # wide sleeves
            ax = arm_line(p, side)[0]
            s.fill(capsule_mask(ax, 24.5, ax + side * 1.6, 32.0, 2.3), shade_part(ROBE, ax, 3))
        for y in range(23, 45):  # gold trim down the front, used sparingly
            s.put(CX, y, GOLD[2] if y % 3 else GOLD[1])
        for x in range(int(CX - p["hip"] - 2), int(CX + p["hip"] + 3)):
            if s.px[44][x] in ROBE:
                s.px[44][x] = GOLD[1]
        belt(s, p, EMBER, 30)
    elif cid == "assassin":
        trousers(s, p, SHADOW)
        boots(s, p, SHADOW, 39.0)
        tunic(s, p, SHADOW, 35.5, 0.4)
        sleeves(s, p, SHADOW, 33.0)
        for i in range(12):  # crossed belts
            s.put(CX - 5 + i * 0.85, 23 + i * 0.9, LEATHER[2])
            s.put(CX + 5 - i * 0.85, 23 + i * 0.9, LEATHER[1])
        for side in (-1, 1):  # wrapped forearms
            for y in range(29, 33, 2):
                ax = arm_line(p, side)[0] + side * 0.6
                for dx in (-1, 0, 1):
                    s.put(ax + dx, y, ASHEN[3])
        mask = ellipse_mask(CX, 18.2, p["hrx"] - 0.4, 3.0) & (YY > 16.2)
        over.fill(mask, lambda x, y: SHADOW[tone((x - CX) / 7, 0.2)])
        over.outline(OUTLINE)
    elif cid == "paladin":
        trousers(s, p, MAIL)
        boots(s, p, METAL, 40.5)
        tunic(s, p, MAIL, 36.0, 0.8)
        sleeves(s, p, MAIL, 32.0)
        tabard = poly_mask([(CX - 3.8, 22.8), (CX + 3.8, 22.8), (CX + 4.4, 39.0), (CX - 4.4, 39.0)])
        s.fill(tabard, lambda x, y: TABARD[tone((x - CX) / 6, -0.1)])
        for (dx, dy) in ((0, -2), (0, 2), (-2, 0), (2, 0), (0, -1), (0, 1), (-1, 0), (1, 0), (0, 0)):
            s.put(CX - 0.5 + dx, 28 + dy, GOLD[2] if abs(dx) + abs(dy) < 2 else GOLD[1])
        for side in (-1, 1):
            s.fill(ellipse_mask(CX + side * (p["sh"] - 0.2), 24.2, 2.6, 2.0), sphere(r_of(METAL), CX + side * (p["sh"] - 0.2), 24.2, 2.6, 2))
        belt(s, p, LEATHER, 33, GOLD)
        cape = poly_mask([(CX - p["sh"] + 0.5, 22.5), (CX + p["sh"] - 0.5, 22.5), (CX + p["sh"] + 0.8, 41.5), (CX - p["sh"] - 0.8, 41.5)])
        back.fill(cape, lambda x, y: CAPE[tone((x - CX) / (p["sh"] + 4), -0.3)])
        back.outline(OUTLINE)
    return finish(s), back, over


def weapon(p, cid):
    s = Sprite()
    lhx, lhy = arm_line(p, -1)[2], 34.3   # hand on the viewer's left
    rhx = arm_line(p, 1)[2]
    if cid == "warrior":
        bx = int(lhx)
        for y in range(36, 47):  # blade pointing down
            s.put(bx, y, METAL[4] if y < 44 else METAL[3])
            s.put(bx + 1, y, METAL[2])
        s.put(bx, 47, METAL[1])
        for x in range(bx - 2, bx + 4):  # crossguard
            s.put(x, 35, GOLD[1] if x in (bx - 2, bx + 3) else METAL[2])
        s.put(bx, 33, LEATHER[2])
        s.put(bx, 32, GOLD[2])
        shield = ellipse_mask(rhx + 2.0, 31.5, 5.2, 5.6)
        s.fill(shield, lambda x, y: (METAL[2] if ((x - rhx - 2) / 5.2) ** 2 + ((y - 31.5) / 5.6) ** 2 > 0.62
                                     else WOOD[tone((x - rhx - 2) / 5.2, (y - 31.5) / 5.6)]))
        s.fill(ellipse_mask(rhx + 2.0, 31.5, 1.3, 1.3), lambda x, y: GOLD[3] if x < rhx + 2 else GOLD[1])
        for y in range(27, 36, 3):  # planks
            for x in range(int(rhx - 1), int(rhx + 6)):
                if s.px[y][x] in WOOD:
                    s.px[y][x] = WOOD[1]
    elif cid == "archer":
        bx = rhx + 3.2
        for y in range(17, 46):  # bow limb curving outward
            t = (y - 31) / 14
            x = bx + 2.6 * (1 - t * t)
            s.put(x, y, WOOD[3] if y < 31 else WOOD[2])
            s.put(x + 1, y, WOOD[1])
        for y in range(18, 45):  # string
            s.put(bx, y, (210, 204, 190))
        s.put(bx + 2, 31, LEATHER[3])
        for i, x in enumerate((8, 10, 12)):  # arrows peeking over the left shoulder
            s.put(x, 19 - i % 2, (230, 226, 216))
            s.put(x, 20 - i % 2, EMBER[3])
            s.put(x, 21, WOOD[2])
    elif cid == "mage":
        sx = int(lhx)
        for y in range(7, 47):
            s.put(sx, y, WOOD[3] if y % 5 else WOOD[2])
            s.put(sx + 1, y, WOOD[1])
        crystal = [(150, 190, 226), (196, 226, 246), (246, 252, 255)]
        for (x, y, c) in ((sx, 3, 1), (sx + 1, 3, 0), (sx - 1, 4, 1), (sx, 4, 2), (sx + 1, 4, 1), (sx + 2, 4, 0),
                          (sx, 5, 1), (sx + 1, 5, 0), (sx, 6, 0)):
            s.put(x, y, crystal[c])
        for (x, y) in ((sx - 1, 6), (sx + 2, 6)):  # prongs
            s.put(x, y, WOOD[2])
    elif cid == "assassin":
        for hx, side in ((lhx, -1), (rhx, 1)):
            x = int(hx)
            for y in range(36, 42):
                s.put(x, y, METAL[4] if side < 0 else METAL[3])
            s.put(x, 42, METAL[2])
            for dx in (-1, 0, 1):
                s.put(x + dx, 35, LEATHER[1])
    elif cid == "paladin":
        mx = int(lhx)
        for y in range(25, 37):
            s.put(mx, y, WOOD[2])
        head = ellipse_mask(mx + 0.5, 23.0, 2.6, 2.6)
        s.fill(head, sphere(r_of(METAL), mx + 0.5, 23, 2.6, 2.6))
        for (x, y) in ((mx - 2, 21), (mx + 3, 21), (mx + 0.5, 19.5)):  # flanges
            s.put(x, y, METAL[3])
        s.put(mx, 37, GOLD[2])
    s.outline(OUTLINE)
    return s


# ---------------------------------------------------------------------------
# icons (ASCII maps)
# ---------------------------------------------------------------------------
ICON_COLORS = {
    "k": OUTLINE, "s": METAL[4], "m": METAL[3], "d": METAL[1], "g": GOLD[2], "G": GOLD[3], "o": GOLD[1],
    "w": WOOD[3], "W": WOOD[1], "e": EMBER[3], "E": EMBER[1], "b": (150, 190, 226), "B": (246, 252, 255),
    "f": FOREST[3], "F": FOREST[1], "l": LEATHER[3], "L": LEATHER[1], "n": (232, 226, 214), "a": ASHEN[3],
    "r": (232, 110, 60), "y": (250, 200, 90),
}
CLASS_ICONS = {
    "warrior": """
........................
....................kk..
...................ksk..
..................kssk..
.................kssk...
................kssk....
...............kssk.....
..............kssk......
.............kssk.......
............kssk........
...........kssk.........
..........kssk..........
....kk...kssk...........
....kgk.kssk............
.....kgkssk.............
......kgsk..............
.....kkkgk..............
....kllk.kgk............
...kllk...kok...........
..kllk.....kk...........
.kllk...................
.kGk....................
..k.....................
........................""",
    "archer": """
........................
.........kkk............
........kwwWk...........
.......kwWk.k...........
......kwWk...k..........
.....kwWk.....k.........
.....kwk.......k........
....kwWk.........k......
....kwk...........k.kk..
....kwk......kkkkkkkknk.
...klLk.kkkkkssssssknnk.
....kwk......kkkkkkkknk.
....kwk...........k.kk..
....kwWk.........k......
.....kwk.......k........
.....kwWk.....k.........
......kwWk...k..........
.......kwWk.k...........
........kwwWk...........
.........kkk............
........................
........................
........................
........................""",
    "mage": """
........................
..........kkk...........
.........kbBbk..........
........kbBBbbk.........
........kbbbbbk.........
........kWbbbWk.........
.........kWbWk..........
..........kwk...........
..........kwk...........
..........kwWk..........
..........kwk...........
..........kwk...........
..........kwWk..........
..........kgk...........
..........kwk...........
..........kwk...........
..........kwWk..........
..........kwk...........
..........kwk...........
..........kwWk..........
..........kwk...........
..........kok...........
...........k............
........................""",
    "assassin": """
........................
..kk................kk..
..ksk..............ksk..
...ksk............ksk...
....ksk..........ksk....
.....ksk........ksk.....
......ksk......ksk......
.......ksk....ksk.......
........ksk..ksk........
.........ksk.sk.........
..........kssk..........
..........ksdk..........
.........ksk.dk.........
........kkkk..kkk.......
.......kLlk....kLlk.....
......kLlk......kLlk....
.....kLlk........kLlk...
....kLlk..........kLlk..
....kok............kok..
.....k..............k...
........................
........................
........................
........................""",
    "paladin": """
........................
..........kk............
.........kmsk...........
.......kkmsssk..........
......kmsk.kssk.........
......kssk.kssk.........
......kmssssssdk........
.......kmsssddk.........
........kkddkk..........
..........kwk...........
..........kwWk..........
..........kwk...........
..........kwk...........
..........kwWk..........
..........kwk...........
..........kwk...........
..........kwWk..........
..........kgk...........
..........kwk...........
..........kwWk..........
..........kok...........
..........kgk...........
...........k............
........................""",
}
TRAIT_ICONS = {
    "brave": """
................
..kkkkkkkkkkkk..
..kmmmmmmmmmdk..
..kmsssggsssdk..
..kmssgeegssdk..
..kmsgeeeegsdk..
..kmssgeegssdk..
..kmsssggsssdk..
...kmssssssdk...
...kmssssssdk...
....kmssssdk....
.....kmssdk.....
......kmdk......
.......kk.......
................
................""",
    "intelligent": """
................
................
..kkkkkk.kkkkkk.
.knnnnnnknnnnnnk
.knaaannknaaannk
.knnnnnnknnnnnnk
.knaaaanknaaaank
.knnnnnnknnnnnnk
.knaaannknaaannk
.knnnnnnknnnnnnk
.knnnnnnknnnnnnk
.kLLLLLLkLLLLLLk
..kkkkkkkkkkkkk.
................
................
................""",
    "agile": """
................
...........kkk..
.........kknnk..
........knnnk...
.......knnnak...
......knnnak....
.....knnnak.....
....knnnak......
....knnak.......
...knnak........
...knak.........
..knak..........
..kak...........
.kak............
.kk.............
................""",
    "disciplined": """
................
...kkkkkkkkkk...
...kwwwwwwwwk...
....knnnnnnk....
....kknyynkk....
.....kknykk.....
......kkyk......
.......kk.......
......kkyk......
.....kknnkk.....
....kknyynkk....
....knyyyynk....
...kwwwwwwwwk...
...kkkkkkkkkk...
................
................""",
    "greedy": """
................
.....kkkkkk.....
...kkGGGGGgkk...
..kGGggggggook..
..kGgkkggkkgok..
.kGggkgggkggoGk.
.kGggkkkkggggok.
.kGgggggkkgggok.
.kGggkgggkggook.
.kGggkkkkkgggok.
..kGgggkgggggok.
..kGGgggggggok..
...kkooooookk...
.....kkkkkk.....
................
................""",
    "charismatic": """
................
..kkkkkkkkkkkk..
.knnnnnnnnnnnnk.
.knnkknnkknnnnk.
.knnnnnnnnnnnnk.
.knkkkkkkkkknnk.
.knnnnnnnnnnnnk.
.knkkkkkkknnnnk.
.knnnnnnnnnnnnk.
..kknnnkkkkkkk..
....knnk........
....knk.........
....kk..........
................
................
................""",
    "resourceful": """
................
................
...kkkkk........
..kmmmmmkk......
..kssssmmmk.....
...kkkkksmmk....
.......kkmsk....
........kwkmk...
.......kwWk.k...
......kwWk......
.....kwWk.......
....kwWk........
...kwWk.........
..kwWk..........
..kkk...........
................""",
    "determined": """
................
.......k........
......kek.......
......krek......
.....kryrek.....
....kryyyrek....
....kryyyyrek...
...kryyyyyrek...
...kryyByyyrek..
...kryyByyyrek..
...kryyyyyyrek..
....kryyyyrek...
.....krrrrek....
......kkkkk.....
................
................""",
}


def ascii_icon(art, scale_to=None):
    rows = [r for r in art.strip("\n").split("\n")]
    h, w = len(rows), max(len(r) for r in rows)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    p = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in ICON_COLORS:
                p[x, y] = (*ICON_COLORS[ch], 255)
    return img


# ---------------------------------------------------------------------------
# sheets
# ---------------------------------------------------------------------------
def breathe(img):
    """Second idle frame: the upper body settles one pixel."""
    out = img.copy()
    upper = img.crop((0, 0, FW, 33))
    out.paste((0, 0, 0, 0), (0, 0, FW, 34))
    out.alpha_composite(upper, (0, 1))
    lower = img.crop((0, 34, FW, FH))
    out.paste(lower, (0, 34))
    return out


def sheet(sprite_img, animate=True):
    s = Image.new("RGBA", (FW * 2, FH), (0, 0, 0, 0))
    s.paste(sprite_img, (0, 0))
    s.paste(breathe(sprite_img) if animate else sprite_img, (FW, 0))
    return s


def save(img, *parts):
    path = os.path.join(*parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)


OUTFITS = ["patched_tunic", "farmhand", "traveler", "laborer"]
CLASSES = ["warrior", "archer", "mage", "assassin", "paladin"]
FACES = ["bright", "calm", "sharp", "gentle"]
HAIRSTYLES = ["short", "messy", "long", "ponytail", "braid", "shaved"]


def main():
    count = 0
    for pid, p in PRESENTATIONS.items():
        b = body(p)
        save(sheet(b.image()), OUT, "body", f"{pid}.png")
        bm = b.mask()
        for oid in OUTFITS:
            save(sheet(outfit(p, oid, bm).image()), OUT, "outfit", f"{oid}_{pid}.png")
        for cid in CLASSES:
            main_s, back, over = class_gear(p, cid)
            save(sheet(main_s.image()), OUT, "class", f"{cid}_{pid}.png")
            save(sheet(back.image()), OUT, "class", f"{cid}_{pid}_back.png")
            save(sheet(over.image()), OUT, "class", f"{cid}_{pid}_over.png")
            save(sheet(weapon(p, cid).image()), OUT, "weapon", f"{cid}_{pid}.png")
        for hs in HAIRSTYLES:
            f, bk = hair_style(p, hs)
            save(sheet(f.image()), OUT, "hair", f"{hs}_{pid}_front.png")
            save(sheet(bk.image()), OUT, "hair", f"{hs}_{pid}_back.png")
        count += 1
    for fid in FACES:
        save(sheet(face(fid).image()), OUT, "face", f"{fid}.png")
    for cid, art in CLASS_ICONS.items():
        save(ascii_icon(art), ICONS, "class", f"{cid}.png")
    for tid, art in TRAIT_ICONS.items():
        save(ascii_icon(art), ICONS, "trait", f"{tid}.png")
    write_appearance_data()
    print("wrote character layers for", count, "presentations, plus icons")


PRESENTATION_NAMES = {"masculine": "Masculine", "feminine": "Feminine", "neutral": "Androgynous"}
OUTFIT_NAMES = {"patched_tunic": "Patched Tunic", "farmhand": "Farmhand's Overalls",
                "traveler": "Traveller's Cape", "laborer": "Labourer's Vest"}


def write_appearance_data():
    """The appearance options and colour ramps the game reads (data/appearance.json)."""
    import json

    def hexes(ramp):
        return ["#%02x%02x%02x" % c for c in ramp]

    def named(ids, names=None):
        return [{"id": i, "name": (names or {}).get(i, i.replace("_", " ").title())} for i in ids]

    data = {
        "_comment": "Generated by tools/gen_characters.py. Do not edit by hand.",
        "keys": list(KEYS),
        "presentations": named(PRESENTATIONS, PRESENTATION_NAMES),
        "hairstyles": named(HAIRSTYLES),
        "hair_colors": [dict(id=k, name=k.replace("_", " ").title(), ramp=hexes(v)) for k, v in HAIR_COLORS.items()],
        "skin_tones": [dict(id=k, name=k.title(), ramp=hexes(v)) for k, v in SKIN_TONES.items()],
        "faces": named(FACES),
        "outfits": named(OUTFITS, OUTFIT_NAMES),
    }
    path = os.path.join(ROOT, "data", "appearance.json")
    with open(path, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
