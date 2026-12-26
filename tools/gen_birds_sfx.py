"""The calls of the birds, and the sound of a portal, made in code.

    python3 tools/gen_birds_sfx.py

assets/audio/sfx/birds/<bird>_<1-3>.wav, wings_<1-3>.wav; assets/audio/sfx/portal.wav, portal_wake.wav
(stepping into each portal: gen_portal_sfx.py)
"""
import os
import wave

import numpy as np

SR = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio", "sfx")
rng = np.random.default_rng(12)


def t_of(sec):
    return np.arange(int(SR * sec)) / SR


def smooth(points, sec):
    """A line through (time 0-1, value) points."""
    t = t_of(sec) / sec
    xs, ys = zip(*points)
    line = np.interp(t, xs, ys)
    w = max(3, int(SR * 0.004))
    return np.convolve(np.pad(line, w, mode="edge"), np.ones(w) / w, "same")[w:-w]


def tone(freq, sec, partials=((1, 1.0),), wobble=0.0, speed=30.0):
    f = smooth(freq, sec) * (1 + wobble * np.sin(2 * np.pi * speed * t_of(sec)))
    ph = 2 * np.pi * np.cumsum(f) / SR
    return sum(a * np.sin(ph * n) for n, a in partials)


def bell(sec, rise=0.15, fall=0.35):
    t = t_of(sec) / sec
    return np.clip(t / rise, 0, 1) ** 0.8 * np.clip((1 - t) / fall, 0, 1) ** 1.2


def band(x, low, high):
    F = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    keep = 1 / (1 + (low / np.maximum(f, 1)) ** 6) / (1 + (f / high) ** 6)
    return np.fft.irfft(F * keep, len(x))


def put(track, sound, at, loud=1.0):
    i = int(at * SR)
    if i + len(sound) > len(track):
        track = np.pad(track, (0, i + len(sound) - len(track)))
    track[i:i + len(sound)] += sound * loud
    return track


def air(x, much=0.16, far=0.22):
    """Out of doors: a soft echo from the trees, and the top taken off."""
    x = np.pad(x, (0, int(SR * 0.45)))
    out = x.copy()
    for i in range(14):
        d = int(SR * (0.03 + far * rng.random()))
        out[d:] += x[:-d] * much * rng.uniform(0.2, 0.7) * np.exp(-3.0 * d / SR / far)
    return band(out, 120, 8200)


def swallow(n):  # quick bubbling twitter, ending in a dry rattle
    x, at = np.zeros(10), 0.0
    for i in range(7 + 2 * n):
        f, sec = rng.uniform(3600, 5600), rng.uniform(0.035, 0.075)
        x = put(x, tone([(0, f), (0.4, f * rng.uniform(1.1, 1.35)), (1, f * rng.uniform(0.75, 0.95))], sec) * bell(sec), at, rng.uniform(0.5, 1))
        at += sec + rng.uniform(0.012, 0.05)
    for i in range(9):
        x = put(x, tone([(0, 4200), (1, 2700)], 0.013) * bell(0.013), at + i * 0.021, 0.5 * (1 - i / 12))
    return x


def finch(n):  # a falling run of notes with a flourish
    x, at = np.zeros(10), 0.0
    for part, (f, count, sec) in enumerate(((4900, 3 + n % 2, 0.085), (4100, 4, 0.07), (3300, 3, 0.075))):
        for i in range(count):
            g = f * (1 - 0.025 * i)
            x = put(x, tone([(0, g * 1.22), (0.5, g), (1, g * 0.86)], sec, ((1, 1), (2, 0.12))) * bell(sec, 0.1, 0.5), at, 0.6 + 0.12 * part)
            at += sec + 0.028
    x = put(x, tone([(0, 2700), (0.35, 4600), (0.6, 3500), (1, 5000 - 500 * n)], 0.2) * bell(0.2), at + 0.02, 0.9)
    return x


def dove(n):  # coo - COO - coo
    x, at = np.zeros(10), 0.0
    for f, sec, loud in ((470, 0.24, 0.6), (560, 0.55, 1.0), (490, 0.3, 0.6), (485, 0.3, 0.5))[:3 + (n > 1)]:
        f *= 1 + 0.03 * n
        v = tone([(0, f * 0.92), (0.3, f), (1, f * 0.93)], sec, ((1, 1), (2, 0.16), (3, 0.04)), 0.012, 24)
        x = put(x, v * bell(sec, 0.25, 0.4), at, loud)
        x = put(x, band(rng.normal(size=int(SR * sec)), 380, 760) * bell(sec, 0.3, 0.4) * 0.05, at, loud)
        at += sec + 0.09
    return x


def croak(f, sec, rough, bright):
    """A harsh throat: a buzzing tone broken up by a growl, through a beak."""
    t = t_of(sec)
    fr = smooth([(0, f * 0.9), (0.2, f * 1.08), (1, f * 0.8)], sec) * (1 + 0.03 * np.interp(t, np.linspace(0, sec, 24), rng.normal(size=24)))
    ph = np.cumsum(fr) / SR
    buzz = 2 * (ph % 1) - 1
    growl = 0.62 + 0.38 * np.sign(np.sin(2 * np.pi * rough * t + 1.5 * np.sin(2 * np.pi * 7 * t)))
    raw = (buzz + 0.45 * rng.normal(size=len(t))) * np.convolve(growl, np.ones(40) / 40, "same")
    return (band(raw, bright * 0.62, bright * 1.35) + 0.55 * band(raw, bright * 1.8, bright * 2.7)) * bell(sec, 0.08, 0.4)


def raven(n):  # deep and hollow: krrok, krrok
    x = np.zeros(10)
    for i in range(1 + n):
        x = put(x, croak(205 - 12 * i, 0.32 + 0.05 * rng.random(), 46, 900), i * 0.47, 1 - 0.15 * i)
    return x


def ember(n):  # a sharper crow, with the crackle of a coal
    x = np.zeros(10)
    for i in range(2 + n % 2):
        x = put(x, croak(330 + 25 * n, 0.21, 74, 1450), i * 0.29, 1 - 0.12 * i)
    for i in range(26):
        x = put(x, band(rng.normal(size=int(SR * 0.012)), 2500, 7000) * np.exp(-t_of(0.012) * 420), rng.uniform(0, 1.0), rng.uniform(0.1, 0.5))
    return x


def hawk(n):  # one long falling scream
    sec = 0.95 + 0.18 * n
    top = 3050 - 150 * n
    v = tone([(0, top * 0.75), (0.09, top), (0.35, top * 0.94), (1, top * 0.62)], sec, ((1, 1), (2, 0.42), (3, 0.2)), 0.012, 63)
    v += 0.5 * band(rng.normal(size=int(SR * sec)), 2000, 4300) * 0.7
    return v * bell(sec, 0.06, 0.6)


def heron(n):  # a single hoarse bark: frahnk
    x = croak(250 + 14 * n, 0.44, 58, 1080)
    return put(x, croak(235, 0.26, 58, 1000), 0.62, 0.55) if n else x


def wings(n):  # feathers beating the air
    x = np.zeros(10)
    for i in range(6 + 2 * n):
        sec = 0.055 + 0.004 * i
        x = put(x, band(rng.normal(size=int(SR * sec)), 260, 1900) * bell(sec, 0.3, 0.6), i * (0.075 + 0.004 * i), (0.9 - 0.09 * i) if i < 9 else 0.1)
    return x


def portal():  # drawn in, a deep bell, let go
    sec = 1.9
    t = t_of(sec)
    whoosh = band(rng.normal(size=len(t)), 160, 1500) * smooth([(0, 0), (0.42, 1), (0.5, 0.6), (1, 0)], sec)
    x = whoosh * 0.9 + tone([(0, 70), (0.45, 150), (1, 92)], sec, ((1, 1), (2, 0.4))) * smooth([(0, 0), (0.4, 0.8), (1, 0)], sec) * 0.6
    for f, loud in ((523, 0.5), (784, 0.36), (1046, 0.24), (1318, 0.16)):
        x = put(x, np.sin(2 * np.pi * f * t_of(1.4)) * np.exp(-t_of(1.4) * 3.4), 0.72, loud)
    return x


def portal_wake():  # stones hum, and light climbs up in them
    x = tone([(0, 82), (1, 110)], 2.4, ((1, 1), (2, 0.5), (3, 0.2))) * smooth([(0, 0), (0.3, 0.7), (1, 0)], 2.4) * 0.6
    for i, f in enumerate((392, 523, 659, 784, 1046)):
        s = t_of(1.3)
        x = put(x, np.sin(2 * np.pi * f * s) * np.exp(-s * 3.0) * np.clip(s / 0.03, 0, 1), 0.25 + i * 0.22, 0.34)
    return x


def save(path, x, peak):
    x = x - x.mean()
    e = int(SR * 0.01)
    x[-e:] *= np.linspace(1, 0, e)
    x = x / np.abs(x).max() * peak
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    for make, peak in ((swallow, 0.5), (finch, 0.5), (dove, 0.6), (raven, 0.55), (ember, 0.5), (hawk, 0.5), (heron, 0.5), (wings, 0.6)):
        for n in range(3):
            save(os.path.join(OUT, "birds", "%s_%d.wav" % (make.__name__, n + 1)), air(make(n)), peak)
    save(os.path.join(OUT, "portal.wav"), air(portal(), 0.25, 0.4), 0.7)
    save(os.path.join(OUT, "portal_wake.wav"), air(portal_wake(), 0.25, 0.4), 0.6)
