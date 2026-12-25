"""The inside of the royal castle: docs/samples/castle_hall_plan.png (where Codex puts the hallway's
walls and openings) and docs/samples/castle_layout.png (how the rooms hang together). Needs the
painted rooms of the branch codex-assets-batch6: python3 tools/castle_plan.py <folder of batch6>
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H, EDGE, WALL = 1280, 2560, 24, 432
DOORS = [(1000, 1192), (1800, 1992)]  # the openings in both side walls
GAP = (561, 718)  # the way out, as wide as in the other rooms
UP, MAIN, DOWN = (110, 290), (490, 790), (990, 1170)
STONE, FLOOR, DARK, CARPET, GOLD = (96, 92, 104), (150, 146, 150), (14, 14, 18), (112, 28, 34), (198, 158, 84)


def hall():
    o = Image.new("RGB", (W, H), FLOOR)
    d = ImageDraw.Draw(o)
    d.rectangle((548, WALL, 731, H), fill=CARPET, outline=GOLD, width=8)
    for a, b in DOORS:
        for x in ((EDGE, 548), (731, W - EDGE)):
            d.rectangle((x[0], a + 40, x[1], b - 40), fill=CARPET, outline=GOLD, width=8)
    d.rectangle((0, 0, W, WALL), fill=STONE)
    for x in (0, W - EDGE):
        d.rectangle((x, 0, x + EDGE, H), fill=(70, 66, 78))
    d.rectangle((0, 0, W, EDGE), fill=(70, 66, 78))
    d.rectangle((0, H - EDGE, W, H), fill=(70, 66, 78))
    d.rectangle((GAP[0], H - 44, GAP[1], H), fill=DARK)
    for a, b in DOORS:
        for x in (0, W - EDGE):
            d.rectangle((x, a, x + EDGE, b), fill=DARK)
            for y in (a - 44, b):
                p = 0 if x == 0 else W - 64
                d.rectangle((p, y, p + 64, y + 44), fill=(190, 184, 176), outline=DARK, width=4)
    for (a, b), top in ((UP, 170), (MAIN, 60), (DOWN, 170)):
        r = (b - a) // 2
        d.pieslice((a - 18, top - 18, b + 18, top + 2 * r + 18), 180, 360, fill=GOLD)
        d.rectangle((a - 18, top + r, b + 18, WALL), fill=GOLD)
        d.pieslice((a, top, b, top + 2 * r), 180, 360, fill=DARK)
        d.rectangle((a, top + r, b, WALL), fill=DARK)
    for (a, b), light in ((UP, True), (DOWN, False)):
        for i in range(6):  # steps
            c = 60 + (i * 22 if light else (5 - i) * 16)
            y = WALL - 28 * (i + 1)
            d.rectangle((a + 4, y, b - 4, y + 22), fill=(c, c, c + 4))
    return o


def layout(rooms):
    f = lambda n, s: ImageFont.truetype(os.path.join(ROOT, "assets/fonts/%s.woff2" % n), s)
    title, name, small = f("Cinzel-Bold", 46), f("Cinzel-Bold", 27), f("Inter-SemiBold", 20)
    o = Image.new("RGB", (1900, 1980), (30, 31, 37))
    d = ImageDraw.Draw(o)
    d.text((950, 48), "Inside the royal castle", font=title, fill=GOLD, anchor="mm")
    guard = Image.open(os.path.join(ROOT, "assets/soldiers/guard.png")).convert("RGBA").crop((0, 0, 122, 116))
    guard = guard.crop(guard.getbbox())
    guard = guard.resize((round(guard.width * 62 / guard.height), 62), Image.LANCZOS)

    def men(*spots):
        for x, y in spots:
            o.paste(guard, (x - guard.width // 2, y - 62), guard)

    def room(x, y, w, what, note, file=None):
        h = w * 1152 // 1792
        if file:
            o.paste(Image.open(os.path.join(rooms, "interiors", file + ".png")).convert("RGB").resize((w, h), Image.LANCZOS), (x, y))
        else:
            d.rectangle((x, y, x + w, y + h), fill=(58, 58, 68), outline=GOLD, width=3)
            d.text((x + w // 2, y + h // 2), "Codex paints this now", font=small, fill=(210, 206, 196), anchor="mm")
        d.text((x + w // 2, y + h + 22), what, font=name, fill=GOLD, anchor="mm")
        d.text((x + w // 2, y + h + 50), note, font=small, fill=(225, 222, 212), anchor="mm")

    room(710, 90, 480, "Throne room", "Straight ahead: the main room", "room_throne")
    men((850, 330), (1050, 330))
    hallway = hall().resize((440, 880), Image.LANCZOS)
    o.paste(hallway, (730, 510))
    men((880, 672), (1020, 672), (785, 1010), (1115, 1010), (890, 1350), (1010, 1350))
    d.text((950, 1412), "Hallway", font=name, fill=GOLD, anchor="mm")
    d.text((950, 1440), "The castle's front door is at the bottom", font=small, fill=(225, 222, 212), anchor="mm")
    room(60, 650, 480, "War room", "Left 1", None)
    room(60, 1050, 480, "Guards' room", "Left 2", None)
    room(1360, 650, 480, "Royal chapel", "Right 1", None)
    room(1360, 1050, 480, "Treasury", "Right 2", None)
    men((1500, 1310),)
    for y, a in ((886, 804), (1161, 1204)):
        d.line((540, a, 635, a, 635, y, 730, y), fill=GOLD, width=5)
        d.line((1170, y, 1265, y, 1265, a, 1360, a), fill=GOLD, width=5)
    d.line((950, 478, 950, 510), fill=GOLD, width=5)
    d.text((950, 1512), "By the stairs, already painted", font=name, fill=GOLD, anchor="mm")
    for i, (file, what, note) in enumerate((("room_dining", "Dining hall", "Upstairs"), ("room_gallery", "Long gallery", "Upstairs"), ("room_royal_bed", "King's bedroom", "Upstairs"), ("room_cells", "Prison cells", "Downstairs"))):
        room(50 + i * 460, 1555, 420, what, note, file)
    men((510 + 50 + 330, 1800), (1430 + 90, 1800))
    d.text((950, 1940), "The small figures are the guards", font=small, fill=(225, 222, 212), anchor="mm")
    return o


hall().save(os.path.join(ROOT, "docs/samples/castle_hall_plan.png"), optimize=True)
layout(sys.argv[1]).save(os.path.join(ROOT, "docs/samples/castle_layout.png"), optimize=True)
