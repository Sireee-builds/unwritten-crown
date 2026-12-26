"""The travel portal, from the painting docs/samples/portal/portal_C.png.

    python3 tools/make_portal.py

assets/environments/greenfield/props/travel_portal.png        the stones and roots, with its opening dark
assets/environments/greenfield/props/travel_portal_light.png  white where the light turns (scripts/world/portal.gdshader)
"""
import os

import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, binary_erosion, gaussian_filter, label

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "environments", "greenfield", "props")
HIGH = 336  # texture pixels, four to a game pixel


def main():
    a = np.asarray(Image.open(os.path.join(ROOT, "docs", "samples", "portal", "portal_C.png")).convert("RGB"), np.float32)
    ground = np.median(np.concatenate([a[:6].reshape(-1, 3), a[:, :4].reshape(-1, 3)]), 0)
    out = np.abs(a - ground).sum(-1) < 70
    for _ in range(2):  # the reddish rim that is left
        rim = binary_dilation(out) & ~out
        out |= rim & (a[..., 0] > a[..., 1] * 1.35) & (a[..., 0] > 70)
    red = (a[..., 0] > a[..., 1] * 1.55) & (a[..., 0] > 60)  # and what shows through between the roots
    out |= red
    whole, _n = label(~out)
    sizes = np.bincount(whole.ravel())
    sizes[0] = 0
    out = whole != sizes.argmax()
    dark = (a.max(-1) < 30) & ~out
    core, _n = label(binary_erosion(dark, iterations=5))
    sizes = np.bincount(core.ravel())
    sizes[0] = 0
    hole = binary_dilation(core == sizes.argmax(), iterations=6) & dark
    Y, X = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    ys, _xs = np.nonzero(hole)
    depth = np.clip((Y - ys.min()) / np.ptp(ys), 0, 1)[..., None]
    a = np.where(hole[..., None], np.array([16, 18, 24]) + depth * np.array([12, 14, 14]), a)
    grey = a.mean(-1, keepdims=True)
    a = grey + (a - grey) * 0.85
    a = np.where(hole[..., None], a, a * 0.9)
    full = Image.fromarray(np.dstack([a, np.where(out, 0, 255)]).clip(0, 255).astype(np.uint8), "RGBA")
    box = full.getbbox()
    box = (box[0] - 6, box[1] - 6, box[2] + 6, box[3] + 2)
    k = HIGH / (box[3] - box[1])
    size = (round((box[2] - box[0]) * k / 4) * 4, HIGH)
    # shrunk with the colours weighted by what is there, so that no dark or red edge appears
    full.crop(box).convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA").save(os.path.join(OUT, "travel_portal.png"))
    soft = gaussian_filter(hole.astype(np.float32), 1.0)
    mask = Image.fromarray((soft * 255).astype(np.uint8)).crop(box).resize(size, Image.LANCZOS)
    light = Image.new("RGBA", size, (255, 255, 255, 0))
    light.putalpha(mask)
    light.save(os.path.join(OUT, "travel_portal_light.png"))
    print(size, mask.getbbox())


if __name__ == "__main__":
    main()
