"""Cuts the creature calls and cries out of the VARCO Sound takes.

    python3 tools/process_creatures.py <dir with bear_roar_1.wav and so on>

Each entry is (take, start, end) in seconds; every group becomes
assets/audio/sfx/creatures/<group>_<n>.wav."""
import os
import sys

from process_voice import RATE, ROOT, finish, read, trim

CUTS = {
    "beast_call": (0.8, [("bear_roar_2", 0.1, 2.5), ("bear_roar_3", 0.1, 1.7), ("bear_roar_4", 0.1, 2.2), ("bear_roar_5", 0.1, 2.1), ("bear_roar_1", 3.35, 4.35)]),
    "beast_hurt": (0.55, [("bear_roar_4", 2.35, 3.0), ("bear_roar_1", 0.2, 0.9), ("bear_roar_3", 0.3, 1.0)]),
    "wolf_call": (0.55, [("wolf_snarl_1", 0.2, 1.15), ("wolf_snarl_2", 0.1, 1.2), ("wolf_snarl_2", 3.3, 4.4), ("wolf_snarl_2", 5.85, 6.7), ("wolf_snarl_3", 0.0, 0.95)]),
    "wolf_hurt": (0.45, [("wolf_snarl_4", 0.0, 0.45), ("wolf_snarl_4", 1.45, 2.0), ("wolf_snarl_3", 2.15, 2.75), ("wolf_snarl_5", 1.45, 1.9)]),
    "slime_call": (0.5, [("slime_splat_3", 0.0, 0.7), ("slime_splat_1", 0.65, 1.3), ("slime_splat_5", 0.1, 0.6)]),
    "slime_hurt": (0.5, [("slime_splat_1", 0.0, 0.45), ("slime_splat_1", 1.35, 1.8), ("slime_splat_2", 2.25, 2.95), ("slime_splat_5", 2.4, 3.0)]),
    "goblin_call": (0.5, [("goblin_shriek_1", 0.1, 1.0), ("goblin_shriek_2", 0.1, 1.0), ("goblin_shriek_4", 0.35, 1.3), ("goblin_shriek_3", 0.2, 1.1)]),
    "goblin_hurt": (0.45, [("goblin_shriek_5", 1.25, 1.8), ("goblin_shriek_5", 0.1, 0.7), ("goblin_shriek_1", 1.5, 2.1), ("goblin_shriek_2", 2.8, 3.4)]),
}


def main(raw):
    for group, (peak, cuts) in CUTS.items():
        for n, (take, start, end) in enumerate(cuts, 1):
            x = read(os.path.join(raw, take + ".wav"))[int(start * RATE): int(end * RATE)].copy()
            s = finish(trim(x, 0.04), peak, os.path.join(ROOT, "assets", "audio", "sfx", "creatures", "%s_%d.wav" % (group, n)))
            print(group, n, round(s, 2))


if __name__ == "__main__":
    main(sys.argv[1])
