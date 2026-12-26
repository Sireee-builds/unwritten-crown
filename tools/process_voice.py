"""Turns raw VARCO Sound downloads into game-ready clips: trims silence, evens
the level and stores 24 kHz mono.

    python3 tools/process_voice.py <raw_dir>

<raw_dir> holds voice/{m,f}/<line>.wav and sfx/sword_<n>.wav. The raw files are
not kept in the repository.

    python3 tools/process_voice.py --npc <dir>

prepares the lines of the villagers, soldiers and bosses, <dir>/<who>_<line>.wav,
all equally loud, as Ogg Vorbis (needs ffmpeg with rubberband). DEEPER lowers a
voice without slowing it down."""
import os, subprocess, sys, tempfile, wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RATE = 24000
DEEPER = {"goblin_lord": 0.74, "red_warlord": 0.84}


def read(path):
    with wave.open(path) as w:
        assert w.getsampwidth() == 2
        x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float64) / 32768.0
        x = x.reshape(-1, w.getnchannels()).mean(axis=1)
        step = w.getframerate() // RATE
    assert step >= 1
    return x[: len(x) // step * step].reshape(-1, step).mean(axis=1)


def trim(x, threshold, pad=0.01):
    loud = np.flatnonzero(np.abs(x) > threshold * np.abs(x).max())
    p = int(pad * RATE)
    return x[max(0, loud[0] - p): loud[-1] + p * 4]


def finish(x, peak, path):
    fade = min(len(x) // 4, int(0.02 * RATE))
    x[-fade:] *= np.linspace(1, 0, fade)
    x[:24] *= np.linspace(0, 1, 24)
    x = x / np.abs(x).max() * peak
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    return len(x) / RATE


def whoosh(x, length=0.45):
    """The loudest stretch of a long take: one clean swing."""
    n = int(length * RATE)
    energy = np.convolve(x * x, np.ones(int(0.05 * RATE)), "same")
    at = max(0, int(np.argmax(energy)) - n // 3)
    return x[at: at + n].copy()


def npc(raw):
    out = os.path.join(ROOT, "assets", "audio", "voice", "npc")
    with tempfile.TemporaryDirectory() as tmp:
        for f in sorted(os.listdir(raw)):
            src, name = os.path.join(raw, f), f[:-4]
            pitch = DEEPER.get(name.rsplit("_", 1)[0], 1.0)
            if pitch != 1.0:
                low = os.path.join(tmp, "low.wav")
                run(src, "-af", "rubberband=pitch=%s:formant=shifted,bass=g=4:f=160" % pitch, "-c:a", "pcm_s16le", low)
                src = low
            x = trim(read(src), 0.03)
            speech = np.abs(x) > 0.1 * np.abs(x).max()
            level = np.sqrt(np.mean(x[speech] ** 2))
            peak = min(0.89, 0.2 * np.abs(x).max() / level)
            even = os.path.join(tmp, "even.wav")
            s = finish(x, peak, even)
            run(even, "-c:a", "libvorbis", "-q:a", "4", os.path.join(out, name + ".ogg"))
            print("npc", name, round(s, 2), round(peak, 2))


def run(src, *args):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", src, *args], check=True)


def main(raw):
    for voice in "mf":
        src = os.path.join(raw, "voice", voice)
        for f in sorted(os.listdir(src)):
            s = finish(trim(read(os.path.join(src, f)), 0.03), 0.89,
                       os.path.join(ROOT, "assets", "audio", "voice", voice, f))
            print(voice, f, round(s, 2))
    for i in range(1, 5) if os.path.isdir(os.path.join(raw, "sfx")) else ():
        s = finish(whoosh(read(os.path.join(raw, "sfx", "sword_%d.wav" % i))), 0.6,
                   os.path.join(ROOT, "assets", "audio", "sfx", "swing_%d.wav" % i))
        print("swing", i, round(s, 2))


if __name__ == "__main__":
    if sys.argv[1] == "--npc":
        npc(sys.argv[2])
    else:
        main(sys.argv[1])
