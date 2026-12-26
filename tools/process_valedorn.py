"""Cuts the sounds of Valedorn out of the VARCO Sound takes (docs/SOUND_PLAN.md).

    python3 tools/process_valedorn.py <dir with NAME_1.wav to NAME_5.wav>
    python3 tools/process_valedorn.py --lines <dir with FILE_ID.wav and index.json>

The first makes, 24 kHz mono, the voices and attacks of the monsters
(assets/foes/sounds) and the hero's skills (assets/audio/sfx/skills). An entry is
(take, start, end) in seconds. How loud: the loudest twentieth of a second, so that
a click and a roar sit well beside each other. What ends in the middle fades out.
The second makes the spoken lines (assets/kingdom_folk/voice) that
data/npcs/kingdom_spoken.json asks for, all equally loud, as Ogg Vorbis."""
import json, os, sys, tempfile, wave
import numpy as np

from process_voice import RATE, ROOT, finish, read, run, trim

FOES = "assets/foes/sounds"
SKILLS = "assets/audio/sfx/skills"
CUTS = {
    FOES: {
        # voices: what they shout when they strike, and when they are struck
        "men_call": (0.24, "warrior_shouts", [(1, 0.05, 0.9), (2, 1.6, 2.75), (3, 0, 1.2), (5, 0, 1.2), (5, 4.45, 5.4), (2, 0, 0.75)]),
        "men_hurt": (0.17, "fighter_pains", [(1, 0.04, 0.58), (1, 5.54, 6.06), (3, 2.84, 3.36), (4, 0.56, 1.06), (4, 3.06, 3.54), (5, 4.9, 5.2)]),
        "orc_call": (0.28, "orc_war_cry", [(1, 0, 1.0), (3, 0, 1.3), (5, 0, 1.8), (2, 0, 2.2)]),
        "orc_hurt": (0.18, "orc_pain", [(1, 0.06, 0.82), (1, 2.84, 3.42), (2, 0.58, 0.95), (2, 2.66, 3.24), (2, 5.86, 6.4)]),
        "troll_call": (0.42, "troll_roar", [(1, 0, 2.6), (2, 0, 2.6), (3, 0, 3.4), (5, 0, 2.5)]),
        "troll_hurt": (0.28, "troll_groans", [(3, 0.08, 0.8), (3, 1.4, 1.85), (5, 0.04, 1.1), (1, 0.08, 1.1)]),
        "undead_call": (0.24, "skeleton_growl", [(1, 2.4, 3.8), (2, 0, 1.5), (4, 0, 1.5), (5, 0, 1.3), (5, 2.2, 3.3)]),
        "undead_hurt": (0.17, "skeleton_hit", [(2, 0.74, 1.12), (2, 2.62, 2.95), (2, 3.52, 4), (4, 0.02, 0.65), (3, 7.76, 8.26)]),
        "demon_call": (0.4, "fire_demon", [(1, 0, 1.65), (2, 0.8, 2.8), (3, 0, 2.1), (5, 0.25, 2.0)]),
        "demon_hurt": (0.27, "demon_growl", [(1, 0.06, 0.9), (1, 1.18, 1.9), (1, 2.98, 3.7), (4, 1.16, 1.72), (3, 0.02, 1.2)]),
        "spirit_call": (0.27, "ghost_wail", [(1, 0, 1.3), (1, 2.3, 3.95), (3, 0, 1.4), (4, 0, 2.2)]),
        "spirit_hurt": (0.18, "ghost_wail", [(5, 0.1, 1.0), (5, 1.0, 2.2), (5, 4.45, 5.6)]),
        "crow_call": (0.2, "crow_caw", [(3, 0, 1.35), (5, 3.15, 4.0), (5, 5.0, 5.9), (4, 0, 1.0)]),
        "crow_hurt": (0.15, "crow_caw", [(3, 0, 0.45), (3, 0.9, 1.3), (3, 1.5, 2.05)]),
        "crawler_call": (0.12, "beetle_click", [(1, 1.0, 2.65), (2, 0.1, 1.6), (5, 2.0, 2.85), (1, 4.4, 5.7)]),
        "crawler_hurt": (0.1, "beetle_click", [(5, 3.65, 4.4), (1, 6.0, 6.75), (2, 2.1, 2.9)]),
        "stone_call": (0.33, "golem_grind", [(3, 0, 2.2), (1, 0.55, 2.4), (5, 0, 1.9), (4, 0, 1.8)]),
        "stone_hurt": (0.22, "golem_grind", [(3, 1.2, 2.3), (4, 3.0, 4.0), (1, 3.2, 4.5)]),
        # the four great ones
        "banshee_roar": (0.42, "banshee_scream", [(4, 0, 4.3), (3, 0, 2.3), (1, 0, 4.4)]),
        "king_roar": (0.44, "undead_roar", [(3, 0, 4.2), (4, 0, 3.0), (5, 0, 4.3)]),
        "chief_roar": (0.44, "chief_roar", [(2, 0.05, 3.95), (5, 0.05, 3.5), (1, 0, 2.6)]),
        "tyrant_roar": (0.45, "tyrant_roar", [(1, 0.5, 4.8), (5, 0.1, 4.6), (3, 0.05, 2.6)]),
        # attacks
        "fire_breath": (0.32, "dragon_breath", [(3, 0, 2.5), (1, 0, 1.8), (2, 0, 2.2), (5, 0.2, 1.9)]),
        "stone_slam": (0.4, "stone_fist", [(1, 0, 2.3), (3, 0, 2.6), (4, 0.15, 2.0)]),
        "acid_spit": (0.26, "acid_spit", [(1, 0, 1.6), (2, 0, 1.4), (5, 0, 1.4)]),
        "heavy_axe": (0.3, "axe_clang", [(2, 5.3, 6.0), (3, 0, 0.75), (5, 0, 0.75), (5, 4.45, 5.25)]),
        "dark_spell": (0.33, "dark_spell", [(1, 0.55, 2.7), (4, 0.15, 1.15), (5, 0.7, 2.8), (2, 0.75, 2.0)]),
        "lava_blast": (0.36, "lava_blast", [(2, 0, 2.2), (3, 0, 2.0), (5, 0, 1.5), (4, 0, 1.7)]),
    },
    SKILLS: {
        "lightning": (0.3, "lightning_zap", [(2, 0, 2.4), (4, 0, 2.4), (5, 0, 2.4)]),
        "ice_shatter": (0.27, "ice_shatter", [(4, 0, 2.6), (5, 2.2, 4.2), (1, 0, 2.6), (2, 0.35, 1.9)]),
        "crystal": (0.2, "crystal_strike", [(1, 0, 1.6), (3, 0, 1.8), (5, 0, 1.8), (2, 0.2, 2.6)]),
        "star_blast": (0.44, "magic_explosion", [(3, 0, 4.0), (2, 0, 3.2), (4, 0, 3.8)]),
        "beam": (0.22, "arcane_beam", [(4, 0.1, 3.1), (2, 0, 3.0)]),
        "soul_drain": (0.27, "soul_suck", [(1, 0.1, 2.6), (2, 0.1, 2.9), (3, 1.3, 3.3)]),
        "bone_snap": (0.24, "bone_snap", [(3, 0, 0.6), (3, 1.45, 2.0), (3, 3.05, 3.7), (4, 2.35, 2.9), (5, 0.4, 0.95)]),
        "ghost_whisper": (0.22, "ghost_whisper", [(2, 0.1, 3.4), (4, 0.2, 3.6), (5, 0.3, 3.6)]),
        "star_fall": (0.2, "falling_star", [(3, 0, 1.9), (4, 0.2, 2.2), (2, 0.1, 2.4), (1, 0.1, 2.4)]),
        "frost_ring": (0.24, "ice_freeze", [(1, 0.8, 2.4), (4, 0, 1.8), (2, 0.8, 2.4)]),
        "dragon_wall": (0.36, "dragon_fire", [(1, 0.9, 4.0), (4, 0, 3.4), (5, 0.7, 3.8)]),
        "power_up": (0.28, "arcane_surge", [(3, 0.4, 2.8), (2, 0.9, 3.2), (5, 0.8, 3.0)]),
        "curse_growl": (0.3, "dark_growl", [(1, 0.2, 2.6), (3, 0, 2.2), (5, 0, 2.8)]),
        "soul_burst": (0.42, "soul_blast", [(3, 0, 1.5), (2, 0, 1.8), (4, 0, 1.3), (1, 0, 1.4)]),
        "gate_rise": (0.36, "gate_rise", [(1, 0, 3.1), (3, 0, 2.2), (2, 0, 2.2)]),
    },
}


def loudness(x):
    n = RATE // 20
    return np.sqrt(np.convolve(x * x, np.ones(n) / n, "valid").max())


def sounds(raw):
    for folder, groups in CUTS.items():
        for group, (loud, name, cuts) in groups.items():
            if not os.path.exists(os.path.join(raw, name + "_1.wav")):
                continue  # not among these takes: stays as it is
            for n, (take, start, end) in enumerate(cuts, 1):
                whole = read(os.path.join(raw, "%s_%d.wav" % (name, take)))
                x = trim(whole[int(start * RATE): int(end * RATE)].copy(), 0.025)
                rest = loudness(x[-RATE // 8:]) / loudness(x)  # how much still sounds at the cut
                fade = min(len(x) // 3, int((0.05 + min(0.45, 2.0 * rest)) * RATE))
                x[-fade:] *= np.linspace(1, 0, fade) ** 1.5
                peak = min(0.88, loud / loudness(x) * np.abs(x).max())
                s = finish(x, peak, os.path.join(ROOT, folder, "%s_%d.wav" % (group, n)))
                print("%-16s %d  %.2f s  peak %.2f" % (group, n, s, peak))


def lines(raw):  # val_fish has since been raised (rubberband pitch 1.15), so that her voice is not Ravenna Pryce's
    made = {}
    for file_id, what in json.load(open(os.path.join(raw, "index.json"))).items():
        made[(what["text"], what["voice"])] = file_id
    out = os.path.join(ROOT, "assets", "kingdom_folk", "voice")
    os.makedirs(out, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for clip, d in json.load(open(os.path.join(ROOT, "data", "npcs", "kingdom_spoken.json")))["lines"].items():
            x = trim(read(os.path.join(raw, made[(d["words"], d["voice"])] + ".wav")), 0.03)
            speech = np.abs(x) > 0.1 * np.abs(x).max()
            peak = min(0.89, 0.2 * np.abs(x).max() / np.sqrt(np.mean(x[speech] ** 2)))
            even = os.path.join(tmp, "even.wav")
            s = finish(x, peak, even)
            run(even, "-c:a", "libvorbis", "-q:a", "4", os.path.join(out, clip + ".ogg"))
            print("%-22s %.2f s  peak %.2f" % (clip, s, peak))


if __name__ == "__main__":
    lines(sys.argv[2]) if sys.argv[1] == "--lines" else sounds(sys.argv[1])
