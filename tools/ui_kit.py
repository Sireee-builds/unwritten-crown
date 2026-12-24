#!/usr/bin/env python3
"""Cuts the interface pieces drawn in PixelLab (hero_source/ui) into the kit
the game stretches to size: dark stone, antique gold and rubies.

  python3 -I tools/ui_kit.py
"""
import os

from PIL import Image, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "hero_source", "ui")
KIT = os.path.join(ROOT, "assets", "ui", "kit")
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


def main():
    os.makedirs(KIT, exist_ok=True)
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
    trim(load("r2_face_3")).save(os.path.join(KIT, "face_frame.png"))
    print("talk", frame.size, "face", trim(load("r2_face_3")).size)

    for name, src in (("gold", "r2_gold_2"), ("steel", "r2_steel_2"), ("pay", "r2_pay_2"), ("fight", "r2_fight_2")):
        b = trim(load(src))
        out = Image.new("RGBA", (b.width, 48))
        y = (48 - b.height) // 2
        out.paste(b, (0, max(0, y))) if y >= 0 else out.paste(b.crop((0, -y, b.width, -y + 48)), (0, 0))
        out.save(os.path.join(KIT, "button_%s.png" % name))
        print(name, b.size)
    close = load("r2_close_1").resize((192, 192), Image.NEAREST)
    for state, bright in (("close", 1.0), ("close_hover", 1.3), ("close_pressed", 0.75)):
        lit(close, bright).save(os.path.join(ROOT, "assets", "codex", "kit", "buttons", state + ".png"))

    # the home screen plate, 320x60: both ends, stone between, the crown on top
    sheet = load("r2_plate_2")
    plain = trim(sheet.crop((0, 0, 152, 72)))
    end = plain.crop((0, 0, 58, plain.height))
    middle = plain.crop((58, 0, plain.width - 58, plain.height))
    parts, room = [end], 320 - 2 * end.width
    flip = False
    while room > 0:
        piece = middle.transpose(Image.FLIP_LEFT_RIGHT) if flip else middle
        parts.append(piece.crop((0, 0, min(room, piece.width), piece.height)))
        room -= parts[-1].width
        flip = not flip
    parts.append(plain.crop((plain.width - 58, 0, plain.width, plain.height)))
    plate = join(*parts)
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
    out = Image.new("RGBA", (320, 60))
    out.alpha_composite(plate, (0, 60 - plate.height))
    out.alpha_composite(crown, (160 - crown.width // 2, 0))
    print("plate", plate.size, crown.size)
    for state, bright, colour in (("", 0.92, 1.0), ("_hover", 1.25, 1.15), ("_pressed", 0.7, 1.0), ("_disabled", 0.5, 0.15)):
        lit(out, bright, colour).save(os.path.join(MENU, "menu_button%s.png" % state))


main()
