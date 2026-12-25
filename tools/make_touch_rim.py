"""The plain metal rim of the on-screen buttons: assets/ui/touch/rim.png.

It lies on top of the picture, so a picture always fills its button and never
sticks out. The hole is HOLE of the rim's half width (see touch_controls.gd).

    python3 tools/make_touch_rim.py
"""
import numpy as np
from PIL import Image

SIDE, BIG = 192, 4
HOLE = 0.84


def main():
    n = SIDE * BIG
    y, x = (np.mgrid[0:n, 0:n] + 0.5) / n * 2 - 1
    r = np.hypot(x, y) * 1.02
    light = np.clip(0.5 - (x * 0.45 + y * 0.9) / np.maximum(r, 1e-6) * 0.5, 0, 1)  # from above, a little left
    out = np.zeros((n, n, 4))

    def ring(a, b, dark, bright):
        on = (r >= a) & (r < b)
        c = np.array(dark) + (np.array(bright) - np.array(dark)) * light[..., None]
        out[on] = np.dstack([c, np.full((n, n), 255.0)])[on]

    ring(HOLE - 0.03, HOLE, (10, 9, 13), (18, 15, 22))
    ring(HOLE, 0.875, (112, 76, 40), (150, 108, 62))      # turned away from the light
    ring(0.875, 0.945, (142, 102, 56), (232, 196, 128))
    ring(0.945, 0.965, (96, 64, 34), (168, 126, 74))
    ring(0.965, 1.0, (10, 9, 13), (22, 18, 24))
    inner = (r >= HOLE - 0.15) & (r < HOLE - 0.03)         # its shadow on the picture
    out[inner] = np.dstack([np.zeros((n, n, 3)), 150 * np.clip((r - HOLE + 0.15) / 0.12, 0, 1) ** 2])[inner]
    alpha = out[..., 3:] / 255
    small = np.concatenate([out[..., :3] * alpha, alpha * 255], -1).reshape(SIDE, BIG, SIDE, BIG, 4).mean((1, 3))
    small[..., :3] /= np.maximum(small[..., 3:] / 255, 1e-6)
    Image.fromarray(np.clip(small, 0, 255).astype("uint8"), "RGBA").save("assets/ui/touch/rim.png")


main()


def turn():
    """Two arrows chasing each other: the button that shows the other skills."""
    from PIL import ImageDraw
    n = 128 * BIG
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c, r = n / 2, n * 0.29
    for grow, tint in ((n * 0.022, (30, 20, 14, 255)), (0, (236, 200, 132, 255))):
        for start in (200, 20):
            w = n * 0.075 + grow * 2
            d.arc([c - r - w / 2, c - r - w / 2, c + r + w / 2, c + r + w / 2], start - grow / n * 90, start + 118, fill=tint, width=int(w))
            a = np.radians(start + 118)
            at = np.array([c + r * np.cos(a), c + r * np.sin(a)])
            out, on = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
            s = n * 0.125 + grow * 1.6
            d.polygon([tuple(at + out * s - on * grow), tuple(at - out * s - on * grow), tuple(at + on * s * 1.35)], fill=tint)
    im.resize((128, 128), Image.LANCZOS).save("assets/ui/touch/turn.png")


turn()
