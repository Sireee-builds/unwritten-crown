"""Packs the moving pictures of the kingdom's fire and water (drawn with PixelLab):
    python3 tools/pack_kingdom_flow.py hero_source/kingdom_flow
into assets/environments/kingdom/flow: lava.png (16 frames, 4 x 4, each repeats without a seam),
flames.png (16 in a row), foam.png (16 in a column) and fall.png (falling water that repeats downward)."""
import os
import sys

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "environments", "kingdom", "flow")


def join(a, b, o):
    """Lays b after a, overlapping by o columns, and cuts where the two look most alike."""
    cost = ((a[:, -o:].astype(float) - b[:, :o]) ** 2).sum(2)
    way = cost.copy()
    for y in range(1, len(way)):
        up = way[y - 1]
        way[y] += np.minimum(up, np.minimum(np.r_[1e18, up[:-1]], np.r_[up[1:], 1e18]))
    cut = int(way[-1].argmin())
    mid = a[:, -o:].copy()
    for y in range(len(way) - 1, -1, -1):
        mid[y, cut:] = b[y, cut:o]
        if y:
            lo = max(0, cut - 1)
            cut = lo + int(way[y - 1][lo:cut + 2].argmin())
    return np.concatenate([a[:, :-o], mid, b[:, o:]], 1)


def main(src):
    def frames(name, mode):
        return [np.array(Image.open(os.path.join(src, name, "%02d.png" % i)).convert(mode)) for i in range(16)]
    # lava: toward its border every frame turns into the first one, which repeats without a seam
    lava = frames("lava", "RGB")
    Y, X = np.mgrid[0:256, 0:256]
    rim = np.minimum.reduce([X, Y, 255 - X, 255 - Y])
    keep = np.clip((rim - 3) / 14, 0, 1)[..., None]
    sheet = np.zeros((1024, 1024, 3), np.uint8)
    for i, f in enumerate(lava):
        sheet[i // 4 * 256:i // 4 * 256 + 256, i % 4 * 256:i % 4 * 256 + 256] = f * keep + lava[0] * (1 - keep)
    Image.fromarray(sheet).save(os.path.join(OUT, "lava.png"), optimize=True)
    flames = frames("flames", "RGBA")
    Image.fromarray(np.concatenate(flames, 1)).save(os.path.join(OUT, "flames.png"), optimize=True)
    foam = []
    for f in frames("foam", "RGBA"):
        f = f[52:92, 34:226].copy()
        f[..., 3] = np.where(f[..., :3].min(2) > 150, 255, np.where(f[..., :3].min(2) > 105, 150, 0))
        foam.append(f)
    Image.fromarray(np.concatenate(foam, 0)).save(os.path.join(OUT, "foam.png"), optimize=True)
    a = np.array(Image.open(os.path.join(src, "waterfall.png")).convert("RGBA"))[30:142, 42:104]
    a = np.where(a[..., 3:] > 128, a[..., :3], (24, 52, 58)).astype(np.uint8)
    wide = join(a, a[:, ::-1], 12)
    turned = wide.transpose(1, 0, 2)
    long = join(join(turned, turned, 34), turned, 34)
    period = turned.shape[1] - 34
    fall = long[:, period:period * 2].transpose(1, 0, 2)
    Image.fromarray(fall).save(os.path.join(OUT, "fall.png"), optimize=True)
    print("lava 16 x 256 x 256, flames", flames[0].shape, "foam", foam[0].shape, "fall", fall.shape)


main(sys.argv[1])
