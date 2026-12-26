"""Draws docs/samples/festival_calendar.png from data/festivals.json: Ashbrook's festivals and Valedorn's, each on a line of its own."""
import json
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets", "environments", "festivals")
PICTURE = {"flower": "maypole", "harvest": "straw_king", "ball": "arch", "crown": "bonfire", "apple": "tub", "lantern": "tree"}
SHOWN = 140


def font(size):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf", size)


def main():
    book = json.load(open(os.path.join(ROOT, "data", "festivals.json")))
    names = {f["id"]: f["name"] for f in book["festivals"]}
    im = Image.new("RGB", (1600, 860), (30, 27, 32))
    d = ImageDraw.Draw(im)

    def mid(x, y, text, size, colour):
        d.text((x, y), text, font=font(size), fill=colour, anchor="mm")

    def x_of(day):
        return 70 + day * 1460 / SHOWN
    mid(800, 40, "Two calendars: Ashbrook has its festivals, Valedorn has its own", 30, (240, 214, 150))
    mid(800, 80, "Every festival goes on for a week, %d days of the game" % book["lasts"], 20, (200, 192, 180))
    for n, (place, title, colour) in enumerate((("greenfield", "Ashbrook, only villagers", (128, 190, 110)), ("kingdom", "Valedorn, only citizens", (226, 172, 74)))):
        plan = book["calendar"][place]
        line = 330 + n * 370
        d.text((70, line - 206), title, font=font(22), fill=colour, anchor="lm")
        d.text((1530, line - 206), "one every %d days" % plan["every"], font=font(18), fill=(200, 192, 180), anchor="rm")
        d.line((70, line, 1530, line), fill=(120, 100, 66), width=4)
        for day in range(0, SHOWN + 1, 10):
            d.line((x_of(day), line - 7, x_of(day), line + 7), fill=(120, 100, 66), width=2)
        for i in range(9):
            day = plan["first"] + i * plan["every"]
            if day + book["lasts"] > SHOWN:
                break
            who = plan["order"][i % len(plan["order"])]
            again = i >= len(plan["order"])
            a, b = x_of(day), x_of(day + book["lasts"])
            c = tuple(v // 2 for v in colour) if again else colour
            d.rounded_rectangle((a, line - 12, b, line + 12), 7, fill=c)
            p = Image.open(os.path.join(ART, PICTURE[who] + ".png")).convert("RGBA")
            if who == "crown":
                p = p.crop((0, 0, p.width // 16, p.height))
            p.thumbnail((130, 160))
            if again:
                p.putalpha(p.getchannel("A").point(lambda v: v // 3))
            m = (a + b) / 2
            im.paste(p, (int(m - p.width / 2), line - 20 - p.height), p)
            mid(m, line + 34, "Day %d to %d" % (day, day + book["lasts"] - 1), 19, (244, 238, 226))
            mid(m, line + 62, names[who], 16, (244, 238, 226))
            if again:
                mid(m, line + 86, "again", 13, (200, 192, 180))
    im.save(os.path.join(ROOT, "docs", "samples", "festival_calendar.png"), optimize=True)


main()
