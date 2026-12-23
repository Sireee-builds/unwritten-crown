"""Gameplay sounds and the Greenfield field theme, synthesized in code.

Run from the repository root:  python3 tools/gen_sfx.py
Requires: numpy. Shares its synth helpers with tools/gen_audio.py.

Outputs (16-bit mono WAV, 22.05 kHz) in assets/audio/sfx/ and
assets/audio/music/greenfield.wav (a seamless loop in D dorian that
restates the main motif's D - A - F - E - D gently on the harp).
"""
import numpy as np

from gen_audio import SR, env_adsr, lowpass, note, pad, pluck, reverb, rng, t_of, write


def noise(sec):
    return rng.uniform(-1, 1, int(SR * sec))


def sweep(f0, f1, sec):
    t = t_of(sec)
    f = f0 * (f1 / f0) ** (t / sec)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def swing():
    n = noise(0.22)
    t = t_of(0.22)
    env = np.sin(np.pi * np.clip(t / 0.22, 0, 1)) ** 2
    band = lowpass(n, 0.35) - lowpass(n, 0.05)
    return band * env


def hit():
    t = t_of(0.18)
    thud = sweep(180, 60, 0.18) * np.exp(-t * 22)
    crack = lowpass(noise(0.18), 0.5) * np.exp(-t * 60)
    return thud + crack * 0.6


def slime_hurt():
    t = t_of(0.25)
    return sweep(420, 160, 0.25) * np.exp(-t * 10) * (1 + 0.4 * np.sin(2 * np.pi * 30 * t))


def beast_hurt():
    t = t_of(0.3)
    growl = sweep(240, 120, 0.3) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 37 * t)))
    return lowpass(growl, 0.3) * np.exp(-t * 7) + lowpass(noise(0.3), 0.2) * np.exp(-t * 14) * 0.5


def enemy_die():
    t = t_of(0.6)
    body = sweep(200, 50, 0.6) * np.exp(-t * 5)
    dust = lowpass(noise(0.6), 0.08) * np.exp(-t * 4)
    return body + dust * 0.8


def player_hurt():
    t = t_of(0.22)
    return lowpass(noise(0.22), 0.25) * np.exp(-t * 18) + sweep(300, 140, 0.22) * np.exp(-t * 12) * 0.6


def bow():
    t = t_of(0.3)
    twang = np.sin(2 * np.pi * 160 * t) * np.exp(-t * 18)
    whoosh = (lowpass(noise(0.3), 0.4) - lowpass(noise(0.3), 0.1)) * np.exp(-t * 9)
    return twang + whoosh * 0.6


def cast():
    t = t_of(0.45)
    s = sum(np.sin(2 * np.pi * f * t + np.sin(2 * np.pi * 6 * t) * 2) for f in (660, 990, 1320))
    return s * env_adsr(len(t), 0.03, 0.1, 0.5, 0.3) * 0.4 + lowpass(noise(0.45), 0.3) * np.exp(-t * 6) * 0.3


def fire():
    t = t_of(0.5)
    roar = lowpass(noise(0.5), 0.15) * env_adsr(len(t), 0.02, 0.1, 0.6, 0.3)
    return roar + sweep(200, 90, 0.5) * np.exp(-t * 6) * 0.5


def ice():
    t = t_of(0.5)
    s = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, a, d in ((2093, 1, 9), (3136, 0.6, 12), (4186, 0.4, 16)))
    return s + lowpass(noise(0.5), 0.6) * np.exp(-t * 20) * 0.6


def heal():
    out = np.zeros(int(SR * 1.0))
    for i, n in enumerate(("D5", "F#5", "A5", "D6")):
        p = pluck(note(n), 0.8, 0.8)
        s = int(SR * 0.07 * i)
        out[s:s + len(p)] += p[:len(out) - s]
    return reverb(out, 0.3)


def dodge():
    t = t_of(0.2)
    return (lowpass(noise(0.2), 0.5) - lowpass(noise(0.2), 0.15)) * np.sin(np.pi * t / 0.2) ** 2


def pickup():
    a = pluck(note("A5"), 0.3, 0.9)
    b = np.pad(pluck(note("E6"), 0.3, 0.9), (int(SR * 0.06), 0))[:len(a)]
    return a + b


def gather():
    t = t_of(0.35)
    rustle = (lowpass(noise(0.35), 0.5) - lowpass(noise(0.35), 0.2)) * np.abs(np.sin(2 * np.pi * 9 * t)) * np.exp(-t * 4)
    return rustle + pluck(note("E5"), 0.35, 0.6) * 0.4


def quest_accept():
    out = np.zeros(int(SR * 1.2))
    for i, n in enumerate(("D4", "A4", "D5")):
        p = pluck(note(n), 1.0, 0.7)
        s = int(SR * 0.12 * i)
        out[s:s + len(p)] += p[:len(out) - s]
    return reverb(out, 0.35)


def quest_complete():
    out = np.zeros(int(SR * 2.4))
    for i, n in enumerate(("D5", "A4", "F4", "E4", "D4")):  # the motif, quick and bright
        p = pluck(note(n) * 2, 1.2, 0.8)
        s = int(SR * 0.13 * i)
        out[s:s + len(p)] += p[:len(out) - s]
    swell = pad([note("D3"), note("A3"), note("F#3")], 2.4) * 0.8
    return reverb(out + swell[:len(out)], 0.4)


def level_up():
    out = np.zeros(int(SR * 2.0))
    for i, n in enumerate(("D4", "F#4", "A4", "D5", "F#5", "A5")):
        p = pluck(note(n), 1.2, 0.8)
        s = int(SR * 0.07 * i)
        out[s:s + len(p)] += p[:len(out) - s]
    t = t_of(2.0)
    shimmer = sum(np.sin(2 * np.pi * f * t) for f in (1760, 2217, 2637)) * np.exp(-t * 1.5) * 0.12
    return reverb(out + shimmer, 0.4)


def footstep():
    t = t_of(0.08)
    return lowpass(noise(0.08), 0.2) * np.exp(-t * 60)


def greenfield_theme():
    """D dorian, 84 bpm, 32 beats: harp, low pad and a soft flute line."""
    bpm = 84
    beat = 60 / bpm
    beats = 32
    loop_len = int(SR * beat * beats)
    tail = int(SR * 3)
    buf = np.zeros(loop_len + tail)

    def add(sig, at, gain):
        s = int(SR * beat * at)
        buf[s:s + len(sig)] += sig[:len(buf) - s] * gain

    chords = [["D3", "F3", "A3", "C4"], ["G2", "B2", "D3", "F3"], ["C3", "E3", "G3", "B3"], ["A2", "C3", "E3", "G3"]]
    for i, ch in enumerate(chords):
        add(pad([note(ch[0]) / 2, note(ch[0])], beat * 8 + 1), i * 8, 0.35)
        pattern = [0, 2, 1, 3, 2, 1, 3, 2]
        for k in range(8):
            add(pluck(note(ch[pattern[k]]) * 2, beat * 2, 0.45, 0.995), i * 8 + k, 0.2)
    melody = [(0, "A4", 1.5), (1.5, "G4", 0.5), (2, "F4", 1), (3, "E4", 1), (4, "D4", 3),
              (8, "D4", 1), (9, "E4", 1), (10, "F4", 1), (11, "G4", 1), (12, "A4", 3),
              (16, "C5", 1.5), (17.5, "B4", 0.5), (18, "A4", 1), (19, "G4", 1), (20, "E4", 3),
              (24, "D5", 2), (26, "A4", 1), (27, "F4", 1), (28, "E4", 2), (30, "D4", 2)]
    for at, n, ln in melody:  # breathy flute: sine with vibrato and a noise attack
        t = t_of(beat * ln + 0.3)
        f = note(n)
        vib = np.sin(2 * np.pi * 5 * t) * 0.004 * np.clip(t * 3, 0, 1)
        tone_ = np.sin(2 * np.pi * np.cumsum(f * (1 + vib)) / SR) + 0.2 * np.sin(4 * np.pi * np.cumsum(f * (1 + vib)) / SR)
        breath = lowpass(rng.uniform(-1, 1, len(t)), 0.3) * 0.08
        add((tone_ + breath) * env_adsr(len(t), 0.06, 0.1, 0.8, 0.25), at, 0.22)
    wet = reverb(buf, 0.3)
    loop = wet[:loop_len].copy()
    loop[:tail] += wet[loop_len:loop_len + tail]
    return loop


def metal(f, sec, decay):
    t = t_of(sec)
    return sum(np.sin(2 * np.pi * f * m * t) / (i + 1) for i, m in enumerate((1.0, 2.76, 5.4, 8.9))) * np.exp(-t * decay)


def delayed(sig, sec, total):
    out = np.zeros(int(SR * total))
    a = int(SR * sec)
    out[a:a + len(sig)] += sig[:len(out) - a]
    return out


def equip():
    rustle = (lowpass(noise(0.3), 0.5) - lowpass(noise(0.3), 0.08)) * np.exp(-t_of(0.3) * 12)
    return rustle + delayed(metal(900, 0.2, 28), 0.08, 0.3) * 0.5


def bag():
    t = t_of(0.28)
    return (lowpass(noise(0.28), 0.2) * np.sin(np.pi * t / 0.28) ** 2) + delayed(lowpass(noise(0.1), 0.4) * np.exp(-t_of(0.1) * 30), 0.14, 0.28) * 0.6


def coin():
    return delayed(metal(2100, 0.25, 22), 0.0, 0.4) + delayed(metal(2650, 0.3, 18), 0.08, 0.4) * 0.8


def anvil():
    one = metal(520, 0.6, 7) + lowpass(noise(0.6), 0.6) * np.exp(-t_of(0.6) * 70)
    return delayed(one, 0.0, 0.95) + delayed(one, 0.28, 0.95) * 0.7


def shop_bell():
    return delayed(metal(1320, 0.7, 6), 0.0, 0.85) + delayed(metal(1760, 0.6, 7), 0.14, 0.85) * 0.6


def chest():
    t = t_of(0.45)
    creak = lowpass(np.sign(np.sin(2 * np.pi * np.cumsum(60 + 90 * t) / SR)), 0.12) * np.sin(np.pi * t / 0.45) * 0.6
    chime = sum(delayed(np.sin(2 * np.pi * note(n) * t_of(0.5)) * np.exp(-t_of(0.5) * 7), 0.32 + i * 0.09, 1.1)
                for i, n in enumerate(("D5", "F#5", "A5", "D6")))
    return delayed(creak, 0.0, 1.1) + chime * 0.5


def mine():
    t = t_of(0.3)
    return metal(740, 0.3, 24) * 0.7 + lowpass(noise(0.3), 0.35) * np.exp(-t * 25) + sweep(150, 60, 0.3) * np.exp(-t * 18) * 0.6


def goblin_hurt():
    t = t_of(0.26)
    f = 520 - 260 * t / 0.26 + 60 * np.sin(2 * np.pi * 28 * t)
    return lowpass(np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)), 0.3) * env_adsr(len(t), 0.01, 0.05, 0.6, 0.12)


def roar():
    t = t_of(1.4)
    f = 110 - 35 * t / 1.4 + 9 * np.sin(2 * np.pi * 23 * t)
    body = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) + sweep(160, 70, 1.4)
    rasp = lowpass(noise(1.4), 0.12) * (0.6 + 0.4 * np.sin(2 * np.pi * 31 * t))
    return (lowpass(body, 0.09) + rasp * 1.4) * env_adsr(len(t), 0.12, 0.2, 0.8, 0.6)


def slam():
    t = t_of(0.6)
    return sweep(120, 30, 0.6) * np.exp(-t * 6) + lowpass(noise(0.6), 0.06) * np.exp(-t * 8) * 2.0


def shockwave():
    t = t_of(0.9)
    wind = (lowpass(noise(0.9), 0.3) - lowpass(noise(0.9), 0.03)) * np.sin(np.pi * np.clip(t / 0.9, 0, 1)) ** 1.5
    return wind * 1.5 + sweep(90, 40, 0.9) * np.exp(-t * 3)


def charge():
    hoof = sweep(130, 50, 0.12) * np.exp(-t_of(0.12) * 20) + lowpass(noise(0.12), 0.1) * np.exp(-t_of(0.12) * 25)
    return sum(delayed(hoof, k * 0.13, 0.7) for k in range(5))


SOUNDS = {
    "equip": (equip, 0.5), "bag": (bag, 0.45), "coin": (coin, 0.45), "anvil": (anvil, 0.55), "shop_bell": (shop_bell, 0.4),
    "chest": (chest, 0.6), "mine": (mine, 0.6), "goblin_hurt": (goblin_hurt, 0.45), "roar": (roar, 0.85),
    "slam": (slam, 0.8), "shockwave": (shockwave, 0.7), "charge": (charge, 0.7),
    "swing": (swing, 0.5), "hit": (hit, 0.7), "slime_hurt": (slime_hurt, 0.5), "beast_hurt": (beast_hurt, 0.6),
    "enemy_die": (enemy_die, 0.6), "player_hurt": (player_hurt, 0.6), "bow": (bow, 0.55), "cast": (cast, 0.5),
    "fire": (fire, 0.6), "ice": (ice, 0.5), "heal": (heal, 0.55), "dodge": (dodge, 0.45), "pickup": (pickup, 0.5),
    "gather": (gather, 0.5), "quest_accept": (quest_accept, 0.6), "quest_complete": (quest_complete, 0.7),
    "level_up": (level_up, 0.7), "footstep": (footstep, 0.25),
}


def main():
    for name, (fn, peak) in SOUNDS.items():
        write(fn(), "assets", "audio", "sfx", f"{name}.wav", peak=peak)
    write(greenfield_theme(), "assets", "audio", "music", "greenfield.wav", peak=0.7)


if __name__ == "__main__":
    main()
