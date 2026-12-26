"""What one hears when stepping into each of the seven portals: the pull of air, by
VARCO Sound, and in it, made in code, the sound of the land they stand in.

    python3 tools/gen_portal_sfx.py <dir with portal_whoosh_1.wav to _5.wav>

assets/audio/sfx/portals/<portal>.wav
"""
import os
import sys

import numpy as np

import gen_birds_sfx as g
from gen_birds_sfx import SR, air, band, put, save, smooth, t_of, tone
from process_voice import RATE, read

rng = np.random.default_rng(30)
SEC = 2.2


def pull(low, high, loud=0.7):
    """A breath of air of the land's own, under the whoosh."""
    n = len(t_of(SEC))
    return band(rng.normal(size=n), low, high) * smooth([(0, 0), (0.36, 1), (0.44, 0.5), (0.8, 0.08), (1, 0)], SEC) * loud * 0.3


# (take, where in it the pull is strongest, how much slower and deeper, how loud)
WHOOSH = {"ashbrook": (5, 0.62, 1.0, 0.8), "valedorn": (1, 1.15, 1.0, 0.8), "fields": (5, 0.62, 0.86, 0.8), "ironridge": (2, 0.8, 1.0, 1.0),
          "shadowfen": (3, 1.45, 1.15, 1.0), "scorchlands": (4, 0.78, 1.0, 1.1), "crownlands": (1, 1.15, 1.3, 0.9)}


def whoosh(raw, take, peak, slow, loud):
    """Laid so that the pull is strongest 0.8 s in, as the light takes the hero."""
    x = read(os.path.join(raw, "portal_whoosh_%d.wav" % take))
    x = np.interp(np.arange(0, len(x) - 1, RATE / SR / slow), np.arange(len(x)), x)
    lead = int((0.8 - peak * slow) * SR)
    x = np.pad(x, (lead, 0)) if lead > 0 else x[-lead:].copy()
    x[:200] *= np.linspace(0, 1, 200)
    x = x[:int(3.0 * SR)]
    x[-SR // 3:] *= np.linspace(1, 0, SR // 3)
    return x / np.abs(x).max() * loud


def struck(f, sec, parts, fall):
    t = t_of(sec)
    return sum(a * np.sin(2 * np.pi * f * n * t) * np.exp(-t * fall * (0.6 + 0.4 * n)) for n, a in parts) * np.clip(t / 0.003, 0, 1)


def hum(f, loud, parts=((1, 1), (2, 0.4))):
    return tone([(0, f * 0.7), (0.4, f * 1.25), (1, f)], SEC, parts) * smooth([(0, 0), (0.38, 1), (1, 0)], SEC) * loud


def ashbrook():  # a wooden flute and leaves
    x = pull(700, 4200, 0.4) + hum(98, 0.25)
    for at, f, sec in ((0.45, 587, 0.34), (0.70, 740, 0.34), (0.95, 880, 1.1)):
        s = t_of(sec) / sec
        note = tone([(0, f * 0.985), (0.1, f), (1, f)], sec, ((1, 1), (2, 0.18), (3, 0.10)), 0.006, 5.2) + band(rng.normal(size=len(s)), f * 0.8, f * 2.4) * 0.12
        x = put(x, note * np.clip(s / 0.12, 0, 1) * (1 - s) ** 0.7, at, 0.55)
    return x


def valedorn():  # the bells of the city
    x = pull(200, 1400, 0.4)
    church = ((0.5, 0.5), (1, 1), (1.19, 0.55), (1.5, 0.4), (2, 0.5), (2.74, 0.25), (3.76, 0.12))
    for at, f, loud in ((0.42, 330, 0.9), (0.78, 415, 0.6), (1.02, 494, 0.45)):
        x = put(x, struck(f, 1.9, church, 1.9), at, loud * 0.5)
    return x


def fields():  # a harp, and wind in the corn
    x = pull(1200, 5200, 0.5)
    for i, f in enumerate((294, 370, 440, 587, 740, 880, 1175)):
        x = put(x, struck(f, 1.2, ((1, 1), (2, 0.45), (3, 0.22), (4, 0.1)), 3.4), 0.34 + i * 0.085, 0.42)
    return x


def ironridge():  # ice above, stone below
    x = pull(70, 260, 1.0) + hum(55, 0.6, ((1, 1), (2, 0.5), (3, 0.3)))
    for i, f in enumerate((2093, 2637, 1760, 3136, 2349, 3520)):
        x = put(x, struck(f, 1.1, ((1, 1), (2.76, 0.3), (5.4, 0.1)), 4.2), 0.42 + i * 0.12 + rng.uniform(0, 0.04), 0.26)
    return x


def shadowfen():  # bubbles out of deep water
    x = pull(90, 520, 0.7) + hum(73, 0.55, ((1, 1), (1.19, 0.5), (2, 0.3)))
    for i in range(15):
        sec, f = rng.uniform(0.06, 0.15), rng.uniform(210, 640)
        s = t_of(sec) / sec
        x = put(x, tone([(0, f), (1, f * 2.1)], sec) * np.sin(np.pi * s) ** 1.2, 0.15 + 1.6 * (i / 15) + rng.uniform(0, 0.08), rng.uniform(0.25, 0.6))
    return x


def scorchlands():  # fire leaps up
    n = len(t_of(SEC))
    flutter = 1 + 0.5 * np.interp(np.arange(n), np.arange(0, n + 900, 900), rng.uniform(-1, 1, n // 900 + 2)[:len(np.arange(0, n + 900, 900))])
    x = band(rng.normal(size=n), 90, 900) * flutter * smooth([(0, 0), (0.3, 1), (0.42, 0.9), (1, 0)], SEC) + hum(49, 0.7)
    x = put(x, tone([(0, 120), (1, 38)], 0.7) * np.exp(-t_of(0.7) * 5), 0.68, 1.1)
    for i in range(34):
        s = t_of(0.02)
        x = put(x, band(rng.normal(size=len(s)), 1500, 7000) * np.exp(-s * 260), rng.uniform(0.3, 2.0), rng.uniform(0.3, 1.0))
    return x


def crownlands():  # voices that are not there
    x = pull(300, 900, 0.3)
    s = t_of(SEC) / SEC
    for f, loud in ((220, 0.5), (261.6, 0.45), (329.6, 0.4), (415.3, 0.25)):
        for off in (0.994, 1.006):
            x = x + tone([(0, f * off * 0.97), (0.5, f * off), (1, f * off * 0.94)], SEC, ((1, 1), (2, 0.5), (3, 0.42), (4, 0.12)), 0.008, 4.6 + off) * np.sin(np.pi * s) ** 1.4 * loud * 0.32
    return x


if __name__ == "__main__":
    for make in (ashbrook, valedorn, fields, ironridge, shadowfen, scorchlands, crownlands):
        land, pulled = make(), whoosh(sys.argv[1], *WHOOSH[make.__name__])
        x = put(land / np.abs(land).max() * 0.75, pulled, 0)
        save(os.path.join(g.OUT, "portals", make.__name__ + ".wav"), air(x, 0.2, 0.4), 0.75)
