"""Music and sound effects for The Unwritten Crown, synthesized in code.

Run from the repository root:  python3 tools/gen_audio.py
Requires: numpy

Outputs (16-bit mono WAV, 22.05 kHz)
  assets/audio/sfx/ui_hover.wav
  assets/audio/sfx/ui_confirm.wav
  assets/audio/sfx/ui_back.wav
  assets/audio/sfx/ui_start.wav
  assets/audio/music/main_theme.wav     seamless loop

The main theme introduces the game's recurring motif, D - A - F - E - D,
which later themes can restate with more power as the story advances.
"""
import os
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SR = 22050
rng = np.random.default_rng(1)


def write(samples, *parts, peak=0.85):
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    s = samples / max(1e-9, np.max(np.abs(samples))) * peak
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((s * 32767).astype("<i2").tobytes())
    print("wrote", os.path.relpath(path, ROOT), f"{len(s) / SR:.2f}s")


def t_of(sec):
    return np.arange(int(SR * sec)) / SR


def note(name):
    names = {"C": -9, "C#": -8, "D": -7, "Eb": -6, "E": -5, "F": -4, "F#": -3,
             "G": -2, "Ab": -1, "A": 0, "Bb": 1, "B": 2}
    octave = int(name[-1])
    return 440.0 * 2 ** ((names[name[:-1]] + (octave - 4) * 12) / 12)


def env_adsr(n, a=0.01, d=0.1, s=0.6, r=0.2):
    a, d, r = int(SR * a), int(SR * d), int(SR * r)
    sus = max(0, n - a - d - r)
    e = np.concatenate([np.linspace(0, 1, a, endpoint=False), np.linspace(1, s, d, endpoint=False),
                        np.full(sus, s), np.linspace(s, 0, r)])
    return e[:n] if len(e) >= n else np.pad(e, (0, n - len(e)))


def lowpass(x, alpha):
    """Cheap one-pole lowpass (alpha 0..1, lower is darker), vectorised by blocks."""
    y = np.empty_like(x)
    prev = 0.0
    for i in range(len(x)):
        prev += alpha * (x[i] - prev)
        y[i] = prev
    return y


def pluck(freq, sec, bright=0.5, decay=0.996):
    """Karplus-Strong string: a harp-like pluck."""
    n = int(SR * sec)
    period = max(2, int(SR / freq))
    buf = rng.uniform(-1, 1, period)
    buf = lowpass(buf, 0.3 + bright * 0.6)
    out = np.empty(n)
    for i in range(n):
        j = i % period
        out[i] = buf[j]
        buf[j] = decay * 0.5 * (buf[j] + buf[(j + 1) % period])
    return out * env_adsr(n, 0.002, 0.05, 1.0, 0.3)


def pad(freqs, sec):
    """Soft string pad: detuned saws, darkened, slow swell."""
    t = t_of(sec)
    s = np.zeros_like(t)
    for f in freqs:
        for det in (-0.25, 0.0, 0.3):
            ph = (f * (1 + det / 100) * t + rng.random()) % 1
            s += 2 * ph - 1
    s = lowpass(s / (len(freqs) * 3), 0.06)
    return s * env_adsr(len(t), 1.2, 0.5, 0.85, 1.4)


def reverb(x, mix=0.3):
    """Schroeder-style: four combs then two allpasses."""
    out = np.zeros(len(x))
    for d_ms, g in ((29.7, 0.80), (37.1, 0.78), (41.1, 0.76), (43.7, 0.74)):
        d = int(SR * d_ms / 1000)
        y = np.copy(x)
        for i in range(d, len(y)):
            y[i] += g * y[i - d]
        out += y
    out /= 4
    for d_ms, g in ((5.0, 0.7), (1.7, 0.7)):
        d = int(SR * d_ms / 1000)
        y = np.zeros(len(out))
        for i in range(len(out)):
            xd = out[i - d] if i >= d else 0.0
            yd = y[i - d] if i >= d else 0.0
            y[i] = -g * out[i] + xd + g * yd
        out = y
    return x * (1 - mix) + out * mix


# ---------------------------------------------------------------------------
# UI sounds
# ---------------------------------------------------------------------------
def ui_hover():
    t = t_of(0.07)
    s = np.sin(2 * np.pi * 1760 * t) * 0.5 + np.sin(2 * np.pi * 2637 * t) * 0.2
    return s * np.exp(-t * 60)


def ui_confirm():
    """Small metallic chime: inharmonic partials like struck silver."""
    t = t_of(0.55)
    s = np.zeros_like(t)
    for ratio, amp, dec in ((1.0, 1.0, 7), (2.76, 0.5, 11), (5.40, 0.25, 16), (8.93, 0.12, 22)):
        s += amp * np.sin(2 * np.pi * 880 * ratio * t) * np.exp(-t * dec)
    s += pluck(note("A5"), 0.55, 0.8) * 0.4
    return s


def ui_back():
    t = t_of(0.16)
    f = 520 * (300 / 520) ** (t / 0.16)
    ph = np.cumsum(f / SR)
    return np.sin(2 * np.pi * ph) * np.exp(-t * 22)


def ui_start():
    """New game: the motif's first two notes on harp over a low swell."""
    a = pluck(note("D4"), 1.6, 0.7)
    b = np.pad(pluck(note("A4"), 1.4, 0.7), (int(SR * 0.18), 0))[:len(a)]
    swell = pad([note("D2"), note("A2")], 1.6) * 0.9
    n = min(len(a), len(b), len(swell))
    return reverb(a[:n] + b[:n] * 0.9 + swell[:n], 0.35)


# ---------------------------------------------------------------------------
# Main theme - D minor, 66 bpm, i - VI - III - VII, two bars each
# ---------------------------------------------------------------------------
BPM = 66
BEAT = 60 / BPM
CHORDS = [
    ["D3", "F3", "A3"],    # Dm
    ["Bb2", "D3", "F3"],   # Bb
    ["F2", "A2", "C3"],    # F
    ["C3", "E3", "G3"],    # C
]
BASS = ["D2", "Bb1", "F2", "C2"]
# (beat offset within the 32-beat loop, note, length in beats)
MOTIF = [
    (0, "D5", 2), (2, "A4", 1), (3, "F4", 1), (4, "E4", 2), (6, "D4", 2),
    (8, "F4", 1.5), (9.5, "G4", 0.5), (10, "A4", 2), (12, "Bb4", 1), (13, "A4", 1), (14, "F4", 2),
    (16, "C5", 2), (18, "A4", 1), (19, "F4", 1), (20, "G4", 2), (22, "E4", 2),
    (24, "D4", 1), (25, "E4", 1), (26, "F4", 1), (27, "G4", 1), (28, "E4", 2), (30, "D4", 2),
]


def main_theme():
    beats = 32
    loop_len = int(SR * BEAT * beats)
    tail = int(SR * 4)
    mixbuf = np.zeros(loop_len + tail)

    def add(sig, at_beat, gain):
        start = int(SR * BEAT * at_beat)
        mixbuf[start:start + len(sig)] += sig[:len(mixbuf) - start] * gain

    for i, chord in enumerate(CHORDS):
        add(pad([note(n) for n in chord], BEAT * 8 + 1.0), i * 8, 0.55)
        add(pad([note(BASS[i])], BEAT * 8 + 1.0), i * 8, 0.45)
        # slow harp arpeggio under the melody
        for k, n in enumerate(chord + [chord[1]]):
            for bar in range(2):
                add(pluck(note(n) * 2, BEAT * 2.5, 0.35, 0.995), i * 8 + bar * 4 + k, 0.16)
    for beat, n, length in MOTIF:
        add(pluck(note(n), BEAT * length + 1.2, 0.6, 0.997), beat, 0.5)
    # a low tolling bell on each chord change
    for i in range(4):
        t = t_of(3.5)
        f = note(BASS[i]) * 2
        bell = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d)
                   for r, a, d in ((1, 1, 1.2), (2.0, 0.4, 2), (2.76, 0.3, 3), (5.4, 0.1, 5)))
        add(bell, i * 8, 0.12)

    wet = reverb(mixbuf, 0.32)
    # wrap the tail into the start so the loop is seamless
    loop = wet[:loop_len].copy()
    loop[:tail] += wet[loop_len:loop_len + tail]
    return loop


def main():
    write(ui_hover(), "assets", "audio", "sfx", "ui_hover.wav", peak=0.5)
    write(ui_confirm(), "assets", "audio", "sfx", "ui_confirm.wav", peak=0.6)
    write(ui_back(), "assets", "audio", "sfx", "ui_back.wav", peak=0.5)
    write(ui_start(), "assets", "audio", "sfx", "ui_start.wav", peak=0.8)
    write(main_theme(), "assets", "audio", "music", "main_theme.wav", peak=0.8)


if __name__ == "__main__":
    main()
