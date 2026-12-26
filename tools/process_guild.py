"""Cuts the voices and sounds of the guild's adventurers out of the VARCO Sound takes.

    python3 tools/process_guild.py <dir with NAME_1.wav, NAME_2.wav, NAME_cries.wav, dagger_1.wav ...>
    python3 tools/process_guild.py --words <dir with the words in battle, the two attendants and the ultimates>

NAME_walk_1 to 6 are the lines "walk" of data/npcs/guild.json in their order, NAME_cry_1, NAME_cry_2 what they
shout with a blow, NAME_hurt when they are struck. Everything goes to hero_source/guild/sounds until the
eight walk about in the game. Several lines stand in one take; the longest silences part them."""
import itertools, json, os, re, sys, tempfile
import numpy as np

from process_voice import RATE, ROOT, finish, read, run, trim
from process_valedorn import loudness

OUT = os.path.join(ROOT, "hero_source", "guild", "sounds")
SECOND = {"garrick": 5, "liora": 5, "torren": 4, "corvin": 5}  # the line that has a take of its own, from 0
CRIES = {"garrick": [(.21, .55), (1.15, 1.5), (2.07, 2.65)], "nyra": [(.13, .41), (1.09, 1.54), (2.3, 2.62)], "liora": [(.2, .35), (1.01, 1.28), (2.12, 2.77)],
         "kestrel": [(.09, .36), (.73, 1.04), (1.87, 2.75)], "torren": [(.17, .94), (1.33, 2.03), (2.88, 3.41)], "halla": [(.4, .89), (1.97, 2.54), (3.25, 3.47)],
         "corvin": [(.2, .47), (1.09, 1.81), (2.25, 2.92)], "edda": [(.27, .58), (2.4, 2.71), (3.52, 4.08)]}
SOUNDS = {"dagger": (.26, [(1, .06, .5), (3, 2.11, 2.5), (2, 4.16, 4.6), (5, 3.96, 4.35)]),
          "shield_blow": (.36, [(4, .03, 1.3), (1, 2.3, 3.1), (3, .09, .9), (2, 2.61, 3.05)]),
          "bottle": (.34, [(1, .02, 1.9), (4, .02, 1.7), (3, .06, 1.05), (5, .03, 1.2)])}
TAKE = {"dagger": "dagger", "shield_blow": "mace", "bottle": "bottle"}


def loud_parts(x):
    n = RATE // 100
    e = np.sqrt((x[:len(x) // n * n].reshape(-1, n) ** 2).mean(1))
    on = np.flatnonzero(e > max(.012, e.max() * .03))
    gaps = np.flatnonzero(np.diff(on) > 12)
    return [(on[a] / 100, on[b] / 100 + .01) for a, b in zip(np.r_[0, gaps + 1], np.r_[gaps, len(on) - 1])]


def split(x, many):
    p = [q for q in loud_parts(x) if q[1] - q[0] > .04]
    gaps = sorted(sorted(range(len(p) - 1), key=lambda i: p[i][1] - p[i + 1][0])[:many - 1])
    begin = [0] + [g + 1 for g in gaps]
    end = gaps + [len(p) - 1]
    return [(p[a][0], p[b][1]) for a, b in zip(begin, end)], ([round(p[g + 1][0] - p[g][1], 2) for g in gaps], round(max([p[i + 1][0] - p[i][1] for i in range(len(p) - 1) if i not in gaps] or [0]), 2))


def part(x, lines):
    """Several lines in one take, of which some have pauses of their own as long as those between the lines:
    the parting under which every line is as long as its words ask for."""
    p = [q for q in loud_parts(x) if q[1] - q[0] > .04]
    letters = np.array([len(re.sub(r"[^A-Za-z]", "", w)) for w in lines])
    stops = np.array([len(re.findall(r"[.!?]+ ", w)) for w in lines])
    best = None
    for cut in itertools.combinations([i for i in range(len(p) - 1) if p[i + 1][0] - p[i][1] > .3], len(lines) - 1):
        begin, end = [0] + [i + 1 for i in cut], list(cut) + [len(p) - 1]
        long = np.array([p[b][1] - p[a][0] for a, b in zip(begin, end)])
        pause = np.array([sum(p[i + 1][0] - p[i][1] for i in range(a, b) if p[i + 1][0] - p[i][1] > .25) for a, b in zip(begin, end)])
        holes = np.array([sum(p[i + 1][0] - p[i][1] > .25 for i in range(a, b)) for a, b in zip(begin, end)])
        pace = np.log((long - pause) / letters)
        off = ((pace - np.median(pace)) ** 2).sum() + .3 * np.abs(holes - stops).sum() - 1.6 * sum(p[i + 1][0] - p[i][1] for i in cut)
        if best is None or off < best[0]:
            best = (off, [(p[a][0], p[b][1]) for a, b in zip(begin, end)], (long - pause) / letters, holes - stops)
    return best


def say(x, name, level=0.2):
    speech = np.abs(x) > 0.1 * np.abs(x).max()
    peak = min(0.89, level * np.abs(x).max() / np.sqrt(np.mean(x[speech] ** 2)))
    with tempfile.TemporaryDirectory() as tmp:
        even = os.path.join(tmp, "even.wav")
        s = finish(x, peak, even)
        run(even, "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, name + ".ogg"))
    return s


def cut(x, a, b, before=.05, after=.12):
    return x[max(0, int((a - before) * RATE)): int((b + after) * RATE)].copy()


def main(raw):
    os.makedirs(OUT, exist_ok=True)
    people = json.load(open(os.path.join(ROOT, "data", "npcs", "guild.json")))["people"]
    for k, d in people.items():
        lines = list(enumerate(d["walk"]))
        if k in SECOND:
            i, _ = lines.pop(SECOND[k])
            x = read(os.path.join(raw, k + "_2.wav"))
            p = loud_parts(x)
            say(cut(x, min(q[0] for q in p if q[1] - q[0] > .04), p[-1][1]), "%s_walk_%d" % (k, i + 1))
        x = read(os.path.join(raw, k + "_1.wav"))
        parts, gaps = split(x, len(lines))
        pace = []
        for (i, words), (a, b) in zip(lines, parts):
            say(cut(x, a, b), "%s_walk_%d" % (k, i + 1))
            pace.append(round(len(words) / (b - a), 1))
        x = read(os.path.join(raw, k + "_cries.wav"))
        c = CRIES[k] or split(x, 3)[0]
        for (a, b), n in zip(c, ("cry_1", "cry_2", "hurt")):
            say(cut(x, a, b, .03, .08), "%s_%s" % (k, n), .24)
        print("%-8s letters a second %s  parted at %s, longest silence inside a line %s" % (k, pace, *gaps))
    for name, (loud, cuts) in SOUNDS.items():
        for n, (take, a, b) in enumerate(cuts, 1):
            x = trim(read(os.path.join(raw, "%s_%d.wav" % (TAKE[name], take)))[int(a * RATE): int(b * RATE)].copy(), .02)
            f = len(x) // 3
            x[-f:] *= np.linspace(1, 0, f) ** 1.5
            print("%-12s %d %.2f s" % (name, n, finish(x, min(.88, loud / loudness(x) * np.abs(x).max()), os.path.join(OUT, "%s_%d.wav" % (name, n)))))


def desk_and_battle(raw):
    """What was spoken later: NAME_1 and NAME_2, the words of data/npcs/guild.json for a fight and after it, and
    elspeth_1 to 4 and ravenna_1 to 4, three lines of data/npcs/guild_desk.json each; and the sounds of four ultimates."""
    people = json.load(open(os.path.join(ROOT, "data", "npcs", "guild.json")))["people"]
    for k, d in people.items():
        first = [("start_1", d["start"][0]), ("start_2", d["start"][1])] + list(d["skills"].items()) + [("shout", d["shout"])]
        after = [("ouch", d["hurt"]), ("kneel", d["kneel"]), ("won_1", d["won"][0]), ("won_2", d["won"][1])]
        for n, lines in ((1, first), (2, after)):
            x = read(os.path.join(raw, "%s_%d.wav" % (k, n)))
            for (name, _), (a, b) in zip(lines, part(x, [w for _, w in lines])[1]):
                say(cut(x, a, b), "%s_%s" % (k, name))
    desk = json.load(open(os.path.join(ROOT, "data", "npcs", "guild_desk.json")))
    for k in ("elspeth", "ravenna"):
        for n in range(4):
            x = read(os.path.join(raw, "%s_%d.wav" % (k, n + 1)))
            for i, (a, b) in enumerate(part(x, desk[k][n * 3: n * 3 + 3])[1], n * 3 + 1):
                say(cut(x, a, b), os.path.join("..", "..", "..", "assets", "kingdom_folk", "voice", "val_%s_%d" % (k, i)))
    ultimates(raw)


def ultimates(raw):
    def piece(name, a, b, fade, loud):
        x = read(os.path.join(raw, name + ".wav"))[int(a * RATE): int(b * RATE)].copy()
        f = int(fade * RATE)
        x[-f:] *= np.linspace(1, 0, f) ** 1.5
        x[:240] *= np.linspace(0, 1, 240)
        return x * loud / np.abs(x).max()

    def together(name, *parts):
        x = np.zeros(max(int(at * RATE) + len(p) for at, p in parts))
        for at, p in parts:
            x[int(at * RATE): int(at * RATE) + len(p)] += p
        finish(x, .88, os.path.join(OUT, name + ".wav"))
        print("%-14s %.2f s" % (name, len(x) / RATE))
    together("dawnlight", (0, piece("choir_warmth_4", .1, 5.0, 2.4, .8)))
    together("falcon_cry", (0, piece("falcon_attack_3", .1, 1.5, .3, .9)))
    together("falcon_dive", (0, piece("falcon_attack_3", 3.1, 5.0, .7, .9)))
    together("lion_dome", (0, piece("lion_roar_2", .3, 3.25, .9, .9)))
    bang = read(os.path.join(raw, "fuse_explosion_1.wav"))
    at = int(np.argmax(np.abs(bang) > .5 * np.abs(bang).max())) / RATE  # where it goes off
    print("the barrel goes off at %.2f s of its take" % at)
    together("barrel_fuse", (0, piece("fuse_explosion_3", .0, 1.15, .1, .5)))
    together("barrel_bang", (0, piece("fuse_explosion_1", max(0, at - .02), at + 1.6, .9, .9)), (.5, piece("fuse_explosion_5", 2.7, 4.18, .5, .5)))


if __name__ == "__main__":
    desk_and_battle(sys.argv[2]) if sys.argv[1] == "--words" else main(sys.argv[1])
