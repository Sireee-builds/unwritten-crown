"""Turns a finished track into a quiet, seamless background loop: trims the
silence, lays the fading end over the beginning, and evens the loudness.

    python3 tools/process_music.py <in.mp3> <out.ogg>
"""
import re
import subprocess
import sys

import numpy as np

RATE = 44100
LOUDNESS = -24.0  # LUFS: well under the voices and the sound effects
OVERLAP = 3.0     # seconds of the ending that ring on under the start


def main(src, out):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", src, "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).reshape(-1, 2).copy()
    loud = np.flatnonzero(np.abs(x).max(axis=1) > 0.004)
    x = x[loud[0]: loud[-1] + 1]
    n = int(OVERLAP * RATE)
    tail = x[-n:] * np.linspace(1.0, 0.0, n)[:, None] ** 0.5
    x = x[:-n].copy()
    x[:n] += tail
    pcm = ["-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-"]
    log = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", *pcm, "-af", "ebur128", "-f", "null", "-"],
                         input=x.astype(np.float32).tobytes(), capture_output=True).stderr.decode()
    now = float(re.findall(r"I:\s+(-[\d.]+) LUFS", log)[-1])
    x *= 10 ** ((LOUDNESS - now) / 20)
    subprocess.run(["ffmpeg", "-v", "error", "-y", *pcm, "-c:a", "libvorbis", "-b:a", "96k", out],
                   input=x.astype(np.float32).tobytes(), check=True)
    print(out, "%.1f s, was %.1f LUFS, peak now %.2f" % (len(x) / RATE, now, np.abs(x).max()))


if __name__ == "__main__":
    main(*sys.argv[1:3])
