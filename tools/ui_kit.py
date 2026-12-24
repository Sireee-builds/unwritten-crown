#!/usr/bin/env python3
"""Cuts the interface pieces drawn in PixelLab (hero_source/ui) into the kit
the game stretches to size: dark stone, antique gold and rubies.

  python3 -I tools/ui_kit.py
"""
import os

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "hero_source", "ui")
KIT = os.path.join(ROOT, "assets", "ui", "kit")
TOUCH = os.path.join(ROOT, "assets", "ui", "touch")
MENU = os.path.join(ROOT, "assets", "codex", "menu_ui")


def load(name):
    return Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")


def trim(im):
    return im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())


def join(*parts):
    out = Image.new("RGBA", (sum(p.width for p in parts), max(p.height for p in parts)))
    x = 0
    for p in parts:
        out.paste(p, (x, 0))
        x += p.width
    return out


def lit(im, bright, colour=1.0):
    a = im.getchannel("A")
    im = ImageEnhance.Color(ImageEnhance.Brightness(im.convert("RGB")).enhance(bright)).enhance(colour).convert("RGBA")
    im.putalpha(a)
    return im


HALO = 14  # how far a button's light reaches


def halo(im, name, colour):
    """Light in the exact shape of the button, to lie behind it."""
    a = Image.new("L", (im.width + HALO * 2, im.height + HALO * 2))
    a.paste(im.getchannel("A").point(lambda v: 255 if v > 90 else 0), (HALO, HALO))
    near = a.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(2.2)).point(lambda v: int(v * 0.72))
    far = a.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(5)).point(lambda v: int(v * 0.55))
    out = Image.new("RGBA", a.size, colour + (0,))
    out.putalpha(ImageChops.lighter(near, far))
    out.save(os.path.join(KIT, "glow_%s.png" % name))


def oak():
    """The village's own set: oak boards held with iron."""
    box = load("oak_box_1")  # corners of 60 x 52, plain board between them
    w, h = box.size
    frame = join(box.crop((0, 0, 126, h)), box.crop((w - 60, 0, w, h)))
    px = frame.load()
    for y in range(32, h - 32):  # the game paints the inside
        for x in range(36, frame.width - 36):
            px[x, y] = (0, 0, 0, 0)
    frame.save(os.path.join(KIT, "oak_frame.png"))

    b = trim(load("oak_btn_2"))
    end, wood = b.crop((0, 0, 30, b.height)), b.crop((30, 0, 58, b.height))
    long = join(end, wood, wood.transpose(Image.FLIP_LEFT_RIGHT), b.crop((b.width - 30, 0, b.width, b.height)))
    plain, px = long.copy(), long.load()
    q = plain.load()
    for y in range(long.height):
        for x in range(long.width):
            r, g, bl, a = px[x, y]
            if a and r > 120 and r - bl > 60:  # gold only on the main choice: iron on the others
                v = int((r + g + bl) / 3 * 0.62)
                q[x, y] = (v, int(v * 1.02), int(v * 1.08), a)
            elif a and r - bl > 14:
                q[x, y] = (int(r * 0.74), int(g * 0.74), int(bl * 0.76), a)
                px[x, y] = (min(255, int(r * 1.18)), int(g * 1.02), int(bl * 0.86), a)
    long.save(os.path.join(KIT, "button_oak.png"))
    plain.save(os.path.join(KIT, "button_iron.png"))
    halo(long, "oak", (255, 190, 96))
    halo(plain, "iron", (214, 196, 160))
    print("oak button", long.size)

    slot = trim(load("oak_menu_2").crop((0, 0, 188, 80)))  # the drawing holds two
    slot.save(os.path.join(KIT, "oak_slot.png"))
    halo(slot, "slot", (255, 190, 96))
    print("oak slot", slot.size)

    # the sliders: an iron trough, and the gold that fills it
    trough = Image.new("RGBA", (64, 18))
    d = ImageDraw.Draw(trough)
    d.rectangle((3, 3, 60, 14), fill=(12, 12, 15, 255))
    d.rectangle((4, 4, 59, 13), fill=(86, 88, 94, 255))
    d.line((4, 4, 59, 4), fill=(132, 134, 140, 255))
    d.line((4, 13, 59, 13), fill=(48, 50, 56, 255))
    d.rectangle((6, 6, 57, 11), fill=(14, 13, 15, 255))
    d.line((6, 6, 57, 6), fill=(4, 4, 6, 255))
    for x in (0, 53):  # an iron strap with a stud at each end
        d.rectangle((x, 0, x + 10, 17), fill=(12, 12, 15, 255))
        d.rectangle((x + 1, 1, x + 9, 16), fill=(70, 73, 80, 255))
        d.line((x + 1, 1, x + 9, 1), fill=(126, 128, 134, 255))
        d.line((x + 1, 16, x + 9, 16), fill=(42, 44, 50, 255))
        d.rectangle((x + 3, 7, x + 7, 11), fill=(28, 29, 33, 255))
        d.rectangle((x + 4, 7, x + 6, 9), fill=(150, 152, 158, 255))
    trough.save(os.path.join(KIT, "slider_trough.png"))
    fill = Image.new("RGBA", (64, 18))
    d = ImageDraw.Draw(fill)
    for y, c in ((6, (236, 196, 112)), (7, (214, 164, 78)), (8, (190, 136, 56)), (9, (164, 110, 42)), (10, (132, 84, 32)), (11, (96, 58, 24))):
        d.line((11, y, 63, y), fill=c + (255,))
    fill.save(os.path.join(KIT, "slider_fill.png"))


def talk():
    """What the conversations wear, and nothing else does: a slim strip of oak
    with a small iron corner, and rounded planks for the answers."""
    frame = lit(load("r3_frame_3").crop((6, 5, 434, 143)), 0.86, 0.9)
    frame.save(os.path.join(KIT, "slim_frame.png"))

    b = load("r3_yes_3").crop((85, 7, 170, 37))
    flip = Image.FLIP_TOP_BOTTOM
    rows = [b.crop((0, 0, b.width, 13)), b.crop((0, 8, b.width, 13)).transpose(flip), b.crop((0, 13, b.width, 18)),
            b.crop((0, 18, b.width, 23)).transpose(flip), b.crop((0, 18, b.width, b.height))]
    tall = Image.new("RGBA", (b.width, sum(r.height for r in rows)))
    y = 0
    for r in rows:
        tall.paste(r, (0, y))
        y += r.height
    middle = tall.crop((20, 0, tall.width - 20, tall.height))
    plank = join(tall.crop((0, 0, 20, tall.height)), middle, middle.transpose(Image.FLIP_LEFT_RIGHT), tall.crop((tall.width - 20, 0, tall.width, tall.height)))
    dark = plank.copy()
    for im, by in ((plank, (0.80, 0.70, 0.62)), (dark, (0.40, 0.35, 0.36))):
        px = im.load()
        for y in range(im.height):
            for x in range(im.width):
                r, g, bl, a = px[x, y]
                if a and r - bl > 24:  # the wood, not the iron
                    px[x, y] = (int(r * by[0]), int(g * by[1]), int(bl * by[2]), a)
    plank.save(os.path.join(KIT, "button_plank.png"))
    dark.save(os.path.join(KIT, "button_walnut.png"))
    halo(plank, "plank", (255, 200, 120))
    print("plank", plank.size, "slim frame", frame.size)


def main():
    talk()
    os.makedirs(KIT, exist_ok=True)
    oak()
    # the conversation frame: caps of 95, a plain stretch of 60 between them, and the crown by itself
    box = trim(load("royal_box_1"))
    w, h = box.size
    frame = join(box.crop((0, 0, 155, h)), box.crop((w - 95, 0, w, h)))
    px = frame.load()  # the game paints the inside
    for y in range(26, h - 26):
        for x in range(26, frame.width - 26):
            if max(px[x, y][:3]) < 62 or (34 <= x < frame.width - 34 and 34 <= y < h - 34):
                px[x, y] = (0, 0, 0, 0)
    frame.save(os.path.join(KIT, "talk_frame.png"))
    box.crop((157, 0, 289, 31)).save(os.path.join(KIT, "talk_crown.png"))
    print("talk", frame.size)

    for name, src in (("gold", "r2_gold_2"), ("steel", "r2_steel_2"), ("pay", "r2_pay_2"), ("fight", "r2_fight_2")):
        b = trim(load(src))
        out = Image.new("RGBA", (b.width, 48))
        y = (48 - b.height) // 2
        out.paste(b, (0, max(0, y))) if y >= 0 else out.paste(b.crop((0, -y, b.width, -y + 48)), (0, 0))
        out.save(os.path.join(KIT, "button_%s.png" % name))
        halo(out, name, {"gold": (255, 196, 104), "pay": (255, 196, 104), "steel": (176, 204, 222), "fight": (255, 104, 84)}[name])
        print(name, b.size)
    close = load("r2_close_1").resize((192, 192), Image.NEAREST)
    for state, bright in (("close", 1.0), ("close_hover", 1.3), ("close_pressed", 0.75)):
        lit(close, bright).save(os.path.join(ROOT, "assets", "codex", "kit", "buttons", state + ".png"))

    # the home screen plate, 268x52: both ends, stone between, the crown on top
    sheet = load("r2_plate_2")
    plain = trim(sheet.crop((0, 0, 152, 72)))
    end = plain.crop((0, 0, 58, plain.height))
    middle = plain.crop((58, 0, plain.width - 58, plain.height))
    parts, room = [end], 268 - 2 * end.width
    flip = False
    while room > 0:
        piece = middle.transpose(Image.FLIP_LEFT_RIGHT) if flip else middle
        parts.append(piece.crop((0, 0, min(room, piece.width), piece.height)))
        room -= parts[-1].width
        flip = not flip
    parts.append(plain.crop((plain.width - 58, 0, plain.width, plain.height)))
    plate = join(*parts)
    cut = plate.height - 48  # shorter by some rows of its plain middle, not by squeezing it
    low = Image.new("RGBA", (plate.width, 48))
    low.paste(plate.crop((0, 0, plate.width, 24)), (0, 0))
    low.paste(plate.crop((0, 24 + cut, plate.width, plate.height)), (0, 24))
    plate = low
    px = plate.load()
    for y in range(12, plate.height - 12):  # a darker middle, so the name reads well
        for x in range(13, plate.width - 13):
            r, g, b, a = px[x, y]
            if max(r, g, b) - min(r, g, b) < 40:
                px[x, y] = (int(r * 0.42), int(g * 0.42), int(b * 0.47), a)
    crown = load("r2_plate_1").crop((225, 0, 265, 22))
    px = crown.load()
    for y in range(crown.height):  # only the gold of it, not the stone behind
        for x in range(crown.width):
            r, g, b, a = px[x, y]
            if a and max(r, g, b) - min(r, g, b) < 40:
                px[x, y] = (0, 0, 0, 0)
    crown = trim(crown)
    out = Image.new("RGBA", (268, 52))
    out.alpha_composite(plate, (0, 52 - plate.height))
    out.alpha_composite(crown, (134 - crown.width // 2, 0))
    print("plate", plate.size, crown.size)
    for state, bright, colour in (("", 0.92, 1.0), ("_hover", 1.25, 1.15), ("_pressed", 0.7, 1.0), ("_disabled", 0.5, 0.15)):
        lit(out, bright, colour).save(os.path.join(MENU, "menu_button%s.png" % state))


def touch():
    """The on-screen controls of the phone version, each cut to its disc."""
    os.makedirs(TOUCH, exist_ok=True)
    for name, out, r in (("touch_base", "stick_base", 0), ("touch_knob", "stick_knob", 43), ("touch_button", "button", 0)):
        im = load(name)
        if r:  # only the gold dome: the base has a rim of its own
            c, big = im.width / 2 - 0.5, 8
            mask = Image.new("L", (im.width * big, im.height * big))
            ImageDraw.Draw(mask).ellipse([(c - r) * big, (c - r) * big, (c + r + 1) * big, (c + r + 1) * big], fill=255)
            im.putalpha(mask.resize(im.size, Image.LANCZOS))
            im = im.crop((20, 20, 108, 108))
        im.save(os.path.join(TOUCH, out + ".png"))


main()
touch()
