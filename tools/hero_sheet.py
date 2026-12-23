#!/usr/bin/env python3
"""Turns the hero's PixelLab frames into game sheets, with real weapons in hand.

  python3 -I tools/hero_sheet.py hero_source/boy_1.zip assets/hero/boy_1 [weapon...]

The attacks were animated with flat stand-ins: magenta for the main weapon and
cyan for the other hand. This finds the stand-in in every frame, takes it out of
the body and puts a weapon from hero_source/weapons in its place, so one attack
serves every weapon of its kind. For each weapon it writes:

  base.png            the body: idle 0-7, walk 8-15; rows down, up, side, down-side, up-side
  base_sword.png      the same with the other arm steady, holding the shield
  dodge.png           the roll: 8 frames; rows down, up, side
  attack_KIND.png     the body attacking: 8 frames; rows down, up, side
  NAME_base.png, NAME_attack.png   the weapon alone, laid out the same way
  skill_MOVE.png, NAME_MOVE.png    a class skill (see SKILLS), laid out like an attack

Cells are 144x136 with the feet on row 112. All positions below are measured
from the middle of the frame.
"""
import io
import json
import math
import os
import sys
import zipfile
from PIL import Image

W, H, FEET = 144, 136, 112
GROUND = 45
WAYS = ["south", "north", "east", "south-east", "north-east"]
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WEAPONS = json.load(open(os.path.join(ROOT, "hero_source/weapons/weapons.json")))
# The skills painted so far, and the weapon they are done with.
SKILLS = {"heavy": "iron_sword", "guard": "iron_sword", "rush": "iron_sword"}
# Hand-measured frames, for each hero.
# trails: the stand-in is a slash trail: kind/way/frame/colour -> hand, tip.
# blades: it is smeared into a fan while the blade is still: hand, tip.
# under: the body behind a big trail comes from the frame after it.
# behind: the whole body and the shield come from the frame after it (sparks cover them).
# slim: a falling trail too wide to see him behind; it is drawn as a thin wedge.
# same: the frame is redrawn as another frame.
# clips: a clip that was drawn again under another name.
# shield: how the shield is carried while walking (and standing, from the side).
#   cut: boxes of the swinging far arm, by side-view column; arm: the column and
#   box of the arm that takes its place, and how far it moves; grip: the shield's
#   middle there; down, up: its middle in the eight steps of the slanting walks.
HEROES = {
    "boy_1": {
        "trails": {
            "sword/south/2/m": ((-32, -12), (-43, -44)), "sword/south/3/m": ((23, 9), (52, 39)),
            "sword/east/2/m": ((13, -27), (-28, -33)), "sword/east/3/m": ((-9, 16), (-25, 50)),
            "sword/north/3/m": ((25, 4), (57, -11)), "sword/north/4/m": ((-16, 14), (-57, 48)),
            "daggers/south/2/m": ((14, 28), (29, 46)), "daggers/south/2/c": ((-22, 16), (-40, 20)),
            "daggers/south/3/m": ((10, 20), (28, 39)), "daggers/south/5/c": ((14, 14), (24, 31)),
            "daggers/south/6/c": ((15, 11), (33, 28)), "daggers/east/2/m": ((34, 14), (54, 31)),
            "daggers/east/2/c": None, "daggers/east/3/c": ((40, 2), (60, 1)), "daggers/east/3/m": ((34, 14), (53, 31)),
            "daggers/north/0/m": ((26, 8), (39, 27)), "daggers/north/1/m": ((-24, -11), (-45, -14)),
            "daggers/north/3/c": ((25, 6), (43, 0)), "mace/east/5/m": ((19, 18), (39, 45)),
            "mace/north/4/m": ((-20, 12), (-45, 22)), "mace/south/3/m": ((0, 18), (0, 58)),
            "heavy/south/2/m": ((1, 38), (4, 66)), "heavy/east/3/m": ((22, 33), (56, 45)),
        },
        "blades": {"heavy/north/0/m": ((23, 7), (60, 12)), "heavy/north/1/m": ((20, -17), (23, -56)), "heavy/north/2/m": ((15, -35), (-26, -40))},
        "under": {"sword/south/3", "sword/east/3", "sword/north/4", "daggers/south/2", "daggers/east/2", "mace/south/3", "mace/east/5"},
        "behind": {"heavy/south/2"},
        "slim": {"heavy/south/2/m"},
        "same": {},
        "shield": {
            "cut": {8: [(10, 0, 19, 15)], 9: [(11, -9, 25, 14)], 10: [(10, -1, 18, 16)], 12: [(-12, -6, -8, 3), (-12, 4, -10, 15)],
                    13: [(-16, -13, -10, 3), (-17, 4, -10, 16)], 14: [(-12, -7, -8, 3), (-12, 4, -9, 15)]},
            "arm": (9, (11, -9, 25, 14), -5), "grip": (16, 7),
            "down": [(13, 6), (11, 6), (10, 6), (11, 6), (13, 6), (16, 7), (18, 7), (17, 7)],
            "up": [(-12, 4), (-14, 4), (-16, 6), (-16, 6), (-13, 4), (-10, 3), (-8, 3), (-9, 3)],
        },
        "clips": {},
    },
    "girl_1": {
        "trails": {
            "sword/south/4/m": ((-17, 18), (-39, 51)), "sword/south/5/m": ((-25, 17), (-50, 43)),
            "sword/east/3/m": ((-32, -12), (-50, -46)), "sword/east/4/m": ((23, 13), (52, 45)),
            "sword/east/5/m": ((16, 12), (52, 36)), "sword/north/2/m": ((30, -9), (44, -46)),
            "sword/north/3/m": ((-15, 14), (-46, 38)), "daggers/south/1/m": ((26, 9), (46, 20)),
            "daggers/south/2/m": ((27, 9), (47, 18)), "daggers/south/3/c": ((-27, 9), (-47, 20)),
            "daggers/east/1/c": ((28, 3), (51, 4)), "daggers/east/2/m": ((29, -23), (15, -42)),
            "daggers/east/2/c": ((-28, -4), (-50, -5)), "daggers/north/2/m": ((21, 15), (40, 28)),
            "daggers/north/4/m": ((-25, -3), (-46, 1)), "daggers/north/4/c": ((-21, 15), (-41, 28)),
            "mace/south/2/m": ((7, 25), (24, 55)), "mace/south/3/m": ((7, 24), (25, 55)),
            "mace/east/3/m": ((14, -34), (-29, -42)), "mace/east/4/m": ((15, 19), (39, 42)),
            "heavy/south/2/m": ((1, 37), (3, 66)), "heavy/east/3/m": ((23, 31), (57, 45)),
            "heavy/north/1/m": ((12, -35), (49, -28)),
        },
        "blades": {"heavy/east/2/m": ((14, -36), (-30, -43))},
        "under": {"sword/south/4", "sword/east/4", "sword/north/3", "daggers/south/1", "daggers/south/3", "daggers/east/2", "mace/south/2"},
        "behind": {"heavy/south/2"},
        "same": {"bow/north/5": 6},
        "skin": {"green": 215, "blue": 180, "top": -2, "low": 19, "reach": 2},
        "shield": {
            "cut": {8: [(-15, -9, -7, 3), (-20, 0, -11, 15)], 9: [(-12, -7, -7, 3), (-14, 0, -9, 15)], 11: [(10, -1, 16, 12)],
                    12: [(9, -8, 21, 13)], 13: [(10, -8, 18, 13)], 15: [(-11, -8, -7, 3), (-14, 0, -9, 15)]},
            "arm": (12, (9, -8, 21, 13), -2), "grip": (15, 6),
            "down": [(10, 6), (9, 6), (11, 6), (14, 6), (17, 7), (15, 6), (12, 6), (10, 6)],
            "up": [(-17, 7), (-14, 6), (-11, 4), (-8, 3), (-7, 3), (-8, 3), (-10, 4), (-13, 6)],
        },
        "clips": {"rush_south": "rush2_south", "staff_south": "staff2_south", "idle/north": "idle_north"},
    },
}
# How a weapon is carried: degrees, counter-clockwise from the right.
CARRY = {"south": 225, "north": -45, "east": -30, "south-east": -65, "north-east": -35}
CARRY_OTHER = {"south": -45, "north": 225, "east": -40, "south-east": -30, "north-east": 215}
BEHIND = ("north", "north-east")
TRAIL = [(255, 255, 255, 240), (226, 236, 246, 215), (178, 200, 226, 175), (134, 160, 200, 120)]


STRING = (206, 192, 160, 255)


def key(p):
    r, g, b, a = p
    if a < 60:
        return ""
    if r > g + 32 and b > g + 32 and abs(r - b) < 90:
        return "m"
    if g > r + 40 and b > r + 40:
        return "c"
    return ""


# How light the hero's skin gets, and how the hands are told from the rest.
SKIN = {"green": 185, "blue": 140, "top": 4, "low": 30, "reach": 1}


def is_skin(p):
    return p[3] > 100 and p[0] > 150 and 75 < p[1] < SKIN["green"] and p[2] < SKIN["blue"] and p[0] - p[1] > 40


def polar(p, deg, r):
    t = math.radians(deg)
    return p[0] + r * math.cos(t), p[1] - r * math.sin(t)


def pieces(points, reach=1):
    left, out = set(points), []
    while left:
        todo = [left.pop()]
        part = set(todo)
        while todo:
            x, y = todo.pop()
            for dx in range(-reach, reach + 1):
                for dy in range(-reach, reach + 1):
                    q = (x + dx, y + dy)
                    if q in left:
                        left.remove(q)
                        part.add(q)
                        todo.append(q)
        out.append(part)
    return sorted(out, key=len, reverse=True)


def load(z, clip, way):
    names = sorted(n for n in z.namelist() if "/animations/%s/%s/" % (clip, way) in n and n.endswith(".png"))
    assert len(names) == 8, (clip, way, len(names))
    out = []
    for n in names:
        im = Image.open(io.BytesIO(z.read(n))).convert("RGBA")
        px, d = im.load(), {}
        for y in range(im.height):
            for x in range(im.width):
                if px[x, y][3] >= 60:
                    d[(x - im.width // 2, y - im.height // 2)] = px[x, y][:3] + (255,)
        out.append(d)
    return out


def split(frame):
    """A frame -> the body, the magenta points and the cyan points."""
    body, m, c = {}, set(), set()
    for p, v in frame.items():
        k = key(v)
        if k == "m":
            m.add(p)
        elif k == "c":
            c.add(p)
        else:
            body[p] = v
    for part in pieces(body)[1:]:
        if len(part) < 14 and not any(is_skin(body[p]) for p in part):
            for p in part:
                del body[p]
    return body, m, c


def mend(body, gone, under=None):
    """Fills what the stand-in hid, where the body clearly goes on behind it."""
    out = dict(body)
    for x, y in gone:
        if under is not None:
            if (x, y) in under:
                out[(x, y)] = under[(x, y)]
            continue
        for a, b in (((-1, 0), (1, 0)), ((0, -1), (0, 1))):
            hit = []
            for dx, dy in (a, b):
                for i in range(1, 9):
                    q = (x + dx * i, y + dy * i)
                    if q in body:
                        hit.append((i, body[q]))
                        break
            if len(hit) == 2:
                out[(x, y)] = min(hit)[1]
                break
    return out


class Art:
    """A weapon picture, pointing up."""

    def __init__(self, name):
        spec = WEAPONS[name]
        im = Image.open(os.path.join(ROOT, "hero_source/weapons", spec["art"] + ".png")).convert("RGBA")
        if spec.get("clean"):  # a drawn string and a shadow on the ground
            px = im.load()
            for y in range(im.height):
                for x in range(im.width):
                    r, g, b, a = px[x, y]
                    if a < 200 or (abs(r - g) < 12 and abs(g - b) < 12 and 50 < r < 110):
                        px[x, y] = (0, 0, 0, 0)
                run = [x for x in range(im.width) if px[x, y][3]]
                if run and len(run) > 0:
                    cut = [i for i in range(1, len(run)) if run[i] - run[i - 1] > 2]
                    for x in run[cut[0]:] if cut else []:
                        px[x, y] = (0, 0, 0, 0)
        im = im.crop(im.getbbox())
        self.im, self.px, self.w, self.h = im, im.load(), im.width, im.height
        self.grip = spec.get("grip", 7)
        self.mid = []
        for y in range(self.h):
            run = [x for x in range(self.w) if self.px[x, y][3] > 100]
            self.mid.append((run[0] + run[-1]) / 2.0 if run else self.w / 2.0)

    def at(self, x, y):
        x, y = int(math.floor(x)), int(math.floor(y))
        if 0 <= x < self.w and 0 <= y < self.h and self.px[x, y][3] > 100:
            return self.px[x, y][:3] + (255,)
        return None


def rigid(art, hand, deg, stretch=1.0, grip=None):
    """Points of a straight weapon held at `hand`, pointing `deg`: {point: (colour, distance from the hand)}."""
    grip = art.grip if grip is None else grip
    t = math.radians(deg)
    ax, ay = math.cos(t), -math.sin(t)
    out, R = {}, art.h + art.w
    for y in range(int(hand[1]) - R, int(hand[1]) + R):
        for x in range(int(hand[0]) - R, int(hand[0]) + R):
            dx, dy = x - hand[0], y - hand[1]
            along, side = (dx * ax + dy * ay) / stretch, -dx * ay + dy * ax
            v = art.at(art.w / 2.0 + side, art.h - grip - along)
            if v:
                out[(x, y)] = (v, along * stretch)
    return out


def touching(points, body, reach=2):
    s = [(x + dx, y + dy) for x, y in points for dx in range(-reach, reach + 1) for dy in range(-reach, reach + 1)]
    return [p for p in set(s) if p in body and is_skin(body[p])]


def mean(ps):
    ps = list(ps)
    return sum(p[0] for p in ps) / len(ps), sum(p[1] for p in ps) / len(ps)


def axis(points):
    cx, cy = mean(points)
    xx = sum((p[0] - cx) ** 2 for p in points)
    yy = sum((p[1] - cy) ** 2 for p in points)
    xy = sum((p[0] - cx) * (p[1] - cy) for p in points)
    t = 0.5 * math.atan2(2 * xy, xx - yy)
    ax, ay = math.cos(t), math.sin(t)
    along = [(p[0] - cx) * ax + (p[1] - cy) * ay for p in points]
    lo, hi = min(along), max(along)
    return (cx + ax * lo, cy + ay * lo), (cx + ax * hi, cy + ay * hi)


def shown(drawn, hand, deg, points, body):
    """Hides the parts of a drawn weapon that were behind the body in the stand-in."""
    t = math.radians(deg)
    ax, ay = math.cos(t), -math.sin(t)
    seen = {}
    for x, y in points:
        seen[int(round((x - hand[0]) * ax + (y - hand[1]) * ay))] = True
    out = {}
    for p, (v, along) in drawn.items():
        a = int(round(along))
        if p not in body or p in points or any(a + i in seen for i in (0,)) and not is_skin(body[p]):
            out[p] = v
    return out


def straight(art, kind, points, body, long=False):
    """Places a straight weapon on its stand-in."""
    if len(points) < 40:  # a corner peeping out from behind the body
        return {p: (120, 126, 140, 255) for p in points}
    if kind != "staff":  # the hand splits a staff in two, and both halves count
        points = pieces(points, 3)[0]
    a, b = axis(points)
    if kind in ("staff", "mace"):  # the round head is the top
        near = lambda e: sum(1 for p in points if math.dist(p, e) < 9)
        tip, end = (a, b) if near(a) > near(b) else (b, a)
        if kind == "staff" and abs(a[1] - b[1]) > 40:  # held upright
            tip, end = (a, b) if a[1] < b[1] else (b, a)
    else:
        tip, end = a, b
    skin = touching(points, body)
    if kind not in ("staff", "mace") and skin:
        s = mean(skin)
        tip, end = (a, b) if math.dist(a, s) > math.dist(b, s) else (b, a)
    deg = math.degrees(math.atan2(-(tip[1] - end[1]), tip[0] - end[0]))
    if kind == "staff":
        stretch = min(1.05, math.dist(tip, end) / float(art.h))
        return shown(rigid(art, end, deg, stretch, 0), end, deg, points, body)
    hand = end
    skin = [p for p in skin if math.dist(p, end) < 14]  # the fist, not a face behind the weapon
    if skin:  # where the fist is along the weapon
        s = mean(skin)
        t = math.radians(deg)
        along = (s[0] - end[0]) * math.cos(t) - (s[1] - end[1]) * math.sin(t)
        hand = polar(end, deg, min(max(along, 0.0), 12.0))
    size = math.dist(hand, tip) / float(art.h - art.grip)
    stretch = 1.0 if size > 0.8 else max(size, 0.5)
    return shown(rigid(art, hand, deg, stretch), hand, deg, points, body)


def trail(points, hand, tip):
    """A slash trail: bright by the blade, fading behind it."""
    def far(p):
        dx, dy = tip[0] - hand[0], tip[1] - hand[1]
        t = max(0.0, min(1.4, ((p[0] - hand[0]) * dx + (p[1] - hand[1]) * dy) / float(dx * dx + dy * dy)))
        return math.dist(p, (hand[0] + dx * t, hand[1] + dy * t))
    d = {p: far(p) for p in points}
    top = max(d.values()) or 1.0
    return {p: TRAIL[min(3, int(4.0 * (v / top) ** 0.8))] for p, v in d.items()}


def curve(points):
    """The bow's limbs as a bend over the line between its tips."""
    limb = {p for p in points if any(all((p[0] + sx * i, p[1] + sy * j) in points for i in (0, 1) for j in (0, 1)) for sx in (-1, 1) for sy in (-1, 1))}
    limb = set().union(*[p for p in pieces(limb, 3) if len(p) > 12])
    top, bottom = min(limb, key=lambda p: p[1]), max(limb, key=lambda p: p[1])
    return limb, top, bottom


def bend(art, points, body, way, tidy=False):
    """`tidy`: her stand-in has a thick string of its own, to be told from the limbs."""
    limb, top, bottom = curve(points)
    L = math.dist(top, bottom)
    ax, ay = (bottom[0] - top[0]) / L, (bottom[1] - top[1]) / L
    rows = {}
    for x, y in limb:
        s = (x - top[0]) * ax + (y - top[1]) * ay
        rows.setdefault(int(round(s)), []).append(-(x - top[0]) * ay + (y - top[1]) * ax)
    if tidy:  # the limbs are the outer edge: to the right, or the left from behind
        out_side = 1 if (-ay if way != "north" else ay) > 0 else -1
        for s, us in rows.items():
            edge = max(u * out_side for u in us)
            rows[s] = [u for u in us if u * out_side > edge - 6]
    # least squares for u = k * s(L-s) + tilt, through the tips
    num = den = 0.0
    for s, us in rows.items():
        f = s * (L - s)
        num += f * (sum(us) / len(us))
        den += f * f
    k = num / den
    sign = 1 if k > 0 else -1
    seen = set(rows)
    out = {}
    for y in range(int(top[1]) - 4, int(bottom[1]) + 5):
        for x in range(min(top[0], bottom[0]) - 40, max(top[0], bottom[0]) + 41):
            s = (x - top[0]) * ax + (y - top[1]) * ay
            u = -(x - top[0]) * ay + (y - top[1]) * ax
            v = u - k * s * (L - s)
            row = s / L * (art.h - 1)
            if abs(v) > 6 or not 0 <= row < art.h:
                continue
            c = art.at(art.mid[int(row)] + 0.5 - v * sign, row)
            if c and ((x, y) not in body or (x, y) in points or (int(round(s)) in seen and not is_skin(body[(x, y)]))):
                out[(x, y)] = c
    # the string: straight, or pulled back to the hand
    def height(p):
        return (-(p[0] - top[0]) * ay + (p[1] - top[1]) * ax) * -sign
    pulled = max(points, key=height)
    path = line(top, bottom, STRING)
    if way == "south" and not tidy:  # these frames have a dark string of their own
        path = {}
    elif way != "north" and height(pulled) > 4:
        path = line(top, pulled, STRING) | line(pulled, bottom, STRING)
    for p, v in path.items():
        if p not in body or any((p[0] + dx, p[1] + dy) in points for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
            out.setdefault(p, v)
    return out


def line(a, b, colour):
    n = int(max(abs(a[0] - b[0]), abs(a[1] - b[1]), 1))
    return {(int(round(a[0] + (b[0] - a[0]) * i / n)), int(round(a[1] + (b[1] - a[1]) * i / n))): colour for i in range(n + 1)}


def round_shield(art, points, body, way):
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    if way == "north" and x1 - x0 > 7:
        x1 = max(x1, x0 + 21)  # its other side is behind the back
    if y1 - y0 < 22:
        y0 = y1 - 23
    out = {}
    for y in range(y0 - 1, y1 + 2):
        for x in range(x0 - 1, x1 + 2):
            v = art.at((x - x0 + 1.5) * art.w / (x1 - x0 + 3.0), (y - y0 + 1.5) * art.h / (y1 - y0 + 3.0))
            if v and ((x, y) in points or (x, y) not in body):
                out[(x, y)] = v
    return out


def hands(body, way):
    """The main hand and the other one, in a frame with empty hands."""
    found = [p for p in pieces([q for q in body if SKIN["top"] <= q[1] <= SKIN["low"] and is_skin(body[q])], SKIN["reach"]) if len(p) > 9]
    fists = []
    for part in found:
        low = max(p[1] for p in part)
        fists.append((mean([p for p in part if p[1] > low - 7]), len(part)))
    fists.sort()
    if way == "east":
        main = max(fists, key=lambda f: f[1])[0]
        return main, (12.0, 9.0)
    first, last = fists[0][0], fists[-1][0]
    if way in ("south", "south-east"):
        return first, last if len(fists) > 1 else None if way == "south-east" else (first[0] + 25, first[1])
    return last, first if len(fists) > 1 else (last[0] - 25, last[1])


# The bow at rest, low at his side: the way its front end points, how long it
# looks from there, which side the string is on, and whether the end behind the
# hand is hidden by his body.
BOW = {"south": (-62, 0.72, 1, True), "north": (242, 0.72, -1, True), "east": (-20, 0.86, 1, False),
       "south-east": (-34, 0.8, 1, False), "north-east": (-22, 0.78, 1, False)}


def low_bow(art, hand, way, body):
    deg, size, side, hide = BOW[way]
    t = math.radians(deg)
    ax, ay = math.cos(t), -math.sin(t)  # along the bow, towards its front end
    sx, sy = ay * side, -ax * side  # across it, towards the string
    n = (art.h / 2.0 - 2) * size
    depth = 9 * size
    front, back = {}, {}
    reach = int(n) + 12
    for y in range(-reach, reach + 1):
        for x in range(-reach, reach + 1):
            u, v = x * ax + y * ay, x * sx + y * sy
            if abs(u) > n:
                continue
            c = art.at(art.mid[int((u + n) / (2 * n) * (art.h - 1))] + 0.5 - (v - (u / n) ** 2 * depth), (u + n) / (2 * n) * (art.h - 1))
            if c and abs(v - (u / n) ** 2 * depth) < 6.5:
                (back if hide and u < -3 else front)[(int(round(hand[0])) + x, int(round(hand[1])) + y)] = c
    ends = [(hand[0] + ax * u + sx * depth, hand[1] + ay * u + sy * depth) for u in (-n + 1, n - 1)]
    cord = {p: v for p, v in line(ends[0], ends[1], STRING).items() if p not in front and not (p in body and is_skin(body[p]))}
    rear = way in BEHIND
    return [(cord, rear or hide), (back, True), (front, rear)]


def steady(base, col, table):
    """The side view with the far arm held still for the shield, and how much the body bobs."""
    body = base[(col, 2)]
    src, (x0, y0, x1, y1), move = table["arm"]
    top = lambda b: min(p[1] for p in b)
    bob = top(body) - top(base[(src, 2)])
    gone = {p for p in body for a in table["cut"].get(col, ()) if a[0] <= p[0] <= a[2] and a[1] <= p[1] <= a[3]}
    out = {p: v for p, v in body.items() if p not in gone}
    for x, y in gone:  # an outline where the arm was
        if any((x + i, y + j) in out for i, j in ((1, 0), (-1, 0))):
            out[(x, y)] = (18, 10, 8, 255)
    arm = {(x + move, y + bob): v for (x, y), v in base[(src, 2)].items() if x0 <= x <= x1 and y0 <= y <= y1}
    return out, arm, bob


def disc(other, c, rx, ry=13):
    pts = {}
    for y in range(-ry, ry + 1):
        for x in range(-rx - 1, rx + 2):
            v = other.at((x + rx + 1.5) * other.w / (2 * rx + 3.0), (y + ry + 0.5) * other.h / (2.0 * ry + 1))
            if v:
                pts[(int(round(c[0])) + x, int(round(c[1])) + y)] = v
    return pts


def carried(spec, art, other, body, way, grip=None):
    main, off = hands(body, way)
    kind = spec["kind"]
    behind = way in BEHIND
    layers = []  # (points, behind the body)
    if kind == "bow":
        hand = main if way in ("east", "north-east", "south-east") else off
        layers += low_bow(art, hand, way, body)
    elif kind == "staff":
        layers.append(({p: v for p, (v, _) in rigid(art, main, 90, 1.0, 30).items()}, behind))
    else:
        layers.append(({p: v for p, (v, _) in rigid(art, main, CARRY[way]).items()}, behind))
        hand = main
    if kind == "daggers" and off:
        layers.insert(0, ({p: v for p, (v, _) in rigid(art, off, CARRY_OTHER[way]).items()}, behind or way == "east"))
    if other and grip:  # (middle of the shield, half its width, behind the body)
        layers.insert(0, (disc(other, *grip[:2]), grip[2]))
    elif other:
        off = off or (12.0, 10.0)
        rx = {"east": 6, "south-east": 9}.get(way, 11)
        c = (off[0] + (1 if way == "east" else 0), off[1] - 6)
        pts = {}
        for y in range(-13, 14):
            for x in range(-rx - 1, rx + 2):
                v = other.at((x + rx + 1.5) * other.w / (2 * rx + 3.0), (y + 13.5) * other.h / 27.0)
                if v:
                    pts[(int(round(c[0])) + x, int(round(c[1])) + y)] = v
        layers.insert(0, (pts, behind or way == "east"))
    out = {}
    fists = [main, off] if kind == "daggers" else [off if kind == "bow" and way in ("south", "north") else main]
    for pts, back in layers:
        for p, v in pts.items():
            if back and p in body:
                continue
            if p in body and is_skin(body[p]) and any(math.dist(p, f) < 4.2 for f in fists if f):
                continue
            out[p] = v
    return out


def put(sheet, col, row, points):
    px = sheet.load()
    for (x, y), v in points.items():
        cx, cy = x + W // 2, y + FEET - GROUND
        if 0 <= cx < W and 0 <= cy < H:
            px[col * W + cx, row * H + cy] = v
        else:
            put.cut += 1


put.cut = 0


def main():
    z = zipfile.ZipFile(sys.argv[1])
    out = sys.argv[2]
    os.makedirs(out, exist_ok=True)
    who = HEROES[os.path.basename(os.path.normpath(out))]
    SKIN.update(who.get("skin", {}))
    clips = {n.split("/")[-3] for n in z.namelist() if "/animations/" in n}
    base = {}
    sheet = Image.new("RGBA", (W * 16, H * 5))
    for row, way in enumerate(WAYS):
        for start, clip in ((0, "idle"), (8, "walk")):
            if clip == "idle" and row > 2:
                continue
            use = "walk2" if clip == "walk" and way == "south-east" and "walk2" in clips else who["clips"].get("%s/%s" % (clip, way), clip)
            for i, f in enumerate(load(z, use, way)):
                body = split(f)[0]
                base[(start + i, row)] = body
                put(sheet, start + i, row, body)
    sheet.save(out + "/base.png")
    sheet = Image.new("RGBA", (W * 8, H * 3))  # the dodge roll, empty handed
    for row, way in enumerate(WAYS[:3]):
        for i, f in enumerate(load(z, "dodge_" + way, way)):
            cell = Image.new("RGBA", (W, H))
            put(cell, 0, 0, split(f)[0])
            low = cell.getbbox()[3]
            sheet.paste(cell, (i * W, row * H + max(0, FEET + 1 - low)))  # he rolls on the ground, not in the air
    sheet.save(out + "/dodge.png")
    todo = [(n, WEAPONS[n]["kind"]) for n in sys.argv[3:] or WEAPONS if WEAPONS[n]["kind"] != "shield"]
    todo += [(n, move) for move, n in SKILLS.items() if not sys.argv[3:] or n in sys.argv[3:]]
    for name, clip in todo:
        spec = WEAPONS[name]
        kind = spec["kind"]
        art = Art(name)
        other = Art(spec["other"]) if spec.get("other") else None
        if clip == kind:
            sheet = Image.new("RGBA", (W * 16, H * 5))
            held_base = Image.new("RGBA", sheet.size)
            for (col, row), body in base.items():
                grip, arm = None, {}
                if other and row == 2:
                    t = who["shield"]
                    body, arm, bob = steady(base, col, t)
                    grip = ((t["grip"][0], t["grip"][1] + bob), 6, True)
                elif other and row > 2:
                    grip = (who["shield"]["down" if row == 3 else "up"][col - 8], 10, row == 4)
                drawn = carried(spec, art, other, body, WAYS[row], grip)
                if arm:  # his arm lies across the inside of the shield, and the sword passes in front
                    sword = carried(spec, art, None, body, WAYS[row])
                    drawn.update({p: v for p, v in arm.items() if p not in body and p not in sword})
                put(sheet, col, row, drawn)
                put(held_base, col, row, body)
            if other:
                held_base.save("%s/base_%s.png" % (out, kind))
            sheet.save("%s/%s_base.png" % (out, name))
        bodies, held = swings(z, who, clip, kind, art, other)
        bodies.save("%s/%s_%s.png" % (out, "attack" if clip == kind else "skill", clip))
        held.save("%s/%s_%s.png" % (out, name, "attack" if clip == kind else clip))
    print("pixels outside their cell:", put.cut)


def swings(z, who, clip, kind, art, other):
    """The body and the weapon in every frame of an attack or a skill."""
    bodies, held = Image.new("RGBA", (W * 8, H * 3)), Image.new("RGBA", (W * 8, H * 3))
    for row, way in enumerate(WAYS[:3]):
        name = "%s_%s" % (clip, way)
        frames = [split(f) for f in load(z, who["clips"].get(name, name), way)]
        for i in range(8):
            tag = "%s/%s/%d" % (clip, way, i)
            body, m, c = frames[who["same"].get(tag, i)]
            under = None
            if tag in who["under"]:
                n = frames[i + 1]
                under = mend(n[0], n[1] | n[2])
            if tag in who["behind"]:
                body, gone, c = frames[i + 1]
                body = mend(body, gone | c)
            put(bodies, i, row, mend(body, m | c, under) if tag not in who["behind"] else body)
            drawn = {}
            for colour, points in (("c", c), ("m", m)):
                t = tag + "/" + colour
                points = {p for part in pieces(points) if len(part) > 5 for p in part}
                if not points:
                    continue
                if t in who["trails"] or t in who["blades"]:
                    if "skin" in who:  # stray specks beside the slash
                        most = max(map(len, pieces(points)))
                        points = {p for part in pieces(points) if len(part) > most * 0.08 for p in part}
                    pose = who["blades"].get(t) or who["trails"][t]
                    if t in who.get("slim", ()):
                        points = {(x, y) for x in range(-4, 11) for y in range(-44, 67) if abs(x - pose[0][0] - 1) <= 4.0 * (y + 44) / 110}
                    if t in who["trails"]:
                        drawn.update(trail(points, *(pose or ((60, 0), (60, 20)))))
                    if pose:
                        (hx, hy), (tx, ty) = pose
                        deg = math.degrees(math.atan2(hy - ty, tx - hx))
                        stretch = min(1.0, max(0.6, math.dist(*pose) / float(art.h - art.grip)))
                        for p, (v, _) in rigid(art, pose[0], deg, stretch).items():
                            if not (p in body and is_skin(body[p])):
                                drawn[p] = v
                elif kind == "sword" and colour == "c":
                    drawn.update(round_shield(other, points, body, way) if other else {})
                elif kind == "bow":
                    drawn.update(bend(art, points, body, way, "skin" in who))
                else:
                    drawn.update(straight(art, kind, points, body))
            put(held, i, row, drawn)
    return bodies, held


if __name__ == "__main__":
    main()
