"""The kingdom's monsters: which pictures of each animation the game shows, how big and
quick they are, and what they do in a fight. Read by tools/pack_monsters.py; what the kinds
of moves mean stands in scripts/enemies/blows.gd.

clips   picture numbers. A minus: only the figure itself, without what flies beside it.
hit     the picture (its place in the list, from 0) in which the blow lands.
range   how near the hero has to be, from and to.
power   1.0 is the "one hit takes" of docs/KINGDOM_ART_LIST.md.
"""


def r(a, b, *without):
    return [i for i in range(a, b + 1) if i not in without]


DEFENCE = 25  # they block half of a blow, see KIND in kingdom_list.py
STAND, STEP8, STEP12 = r(1, 8), r(1, 8), r(1, 12)


def clips(walk, death, *attacks, roar=None, back=None):
    out = {"stand": STAND, "walk": walk}
    for i, a in enumerate(attacks):
        out["attack%d" % (i + 1)] = a
    if back:
        out["%s-back" % back[0]] = back[1]
    if roar:
        out["roar"] = roar
    out["death"] = death
    return out


def cut(clip, hit, reach, fx="slash", power=1.0, arc=130, **more):
    return dict(clip=clip, hit=hit, kind="cut", reach=reach, range=[0, reach - 6], fx=fx, power=power, arc=arc, **more)


def slam(clip, hit, far, radius, fx="blow", power=1.25, **more):
    """The ground is struck `far` in front of it (0: all around it)."""
    return dict(clip=clip, hit=hit, kind="slam", far=far, radius=radius, range=[0, far + radius * 0.7], fx=fx, power=power, **more)


def leap(clip, hit, upto, fx="dust", power=1.0, speed=330, **more):
    return dict(clip=clip, hit=hit, kind="leap", range=[40, upto], fx=fx, power=power, speed=speed, **more)


def shot(clip, hit, upto, fx, power=1.0, speed=230, **more):
    return dict(clip=clip, hit=hit, kind="shot", range=[more.pop("least", 60), upto], fx=fx, power=power, speed=speed, **more)


def wave(clip, hit, upto, fx, power=1.0, speed=190, **more):
    """Rolls over the ground and through everything."""
    return dict(clip=clip, hit=hit, kind="wave", range=[0, upto], fx=fx, power=power, speed=speed, **more)


def ring(clip, hit, radius, fx, power=1.1, **more):
    return dict(clip=clip, hit=hit, kind="slam", far=0, radius=radius, range=[0, radius * 0.9], fx=fx, power=power, **more)


def field(clip, hit, fx, radius, seconds, power=0.35, **more):
    return dict(clip=clip, hit=hit, kind="field", range=[0, more.pop("upto", 150)], fx=fx, radius=radius, seconds=seconds, power=power, **more)


def rain(clip, hit, fx, radius, count, power=1.0, **more):
    return dict(clip=clip, hit=hit, kind="rain", range=[0, 260], fx=fx, radius=radius, count=count, power=power, **more)


def call(clip, hit, who, count, fx, at="dust", **more):
    return dict(clip=clip, hit=hit, kind="call", range=[0, 260], who=who, count=count, fx=fx, at=at, power=0, rest=9.0, **more)


def rage(clip, hit, fire="trail"):
    return dict(clip=clip, hit=hit, kind="rage", range=[0, 999], fx=fire, power=0, windup=0.8)


MONSTERS = {
    # --- the Royal Fields -------------------------------------------------------
    "field_hound": dict(name="Field Hound", tall=38, radius=11, speed=(40, 96), detect=230, leash=460, voice=("wolf", 0.86), cooldown=0.9,
        clips=clips(STEP8, r(4, 12), r(1, 11), r(1, 9)),
        moves=[cut("attack1", 5, 40, "bite", windup=0.36), leap("attack2", 3, 105, windup=0.42)]),
    "bandit": dict(name="Bandit", tall=48, radius=11, speed=(32, 74), voice=("men", 1.0),
        clips=clips(STEP12, r(4, 9), r(1, 11, 4), r(1, 11, 5)),
        moves=[cut("attack1", 3, 46, windup=0.5), cut("attack2", 4, 52, "thrust", 0.9, 60, windup=0.42)]),
    "bandit_archer": dict(name="Bandit Archer", tall=54, radius=10, speed=(32, 66), detect=250, voice=("men", 1.08), keeps=95, cooldown=1.5,
        clips=clips(STEP8, r(4, 13, 7, 8), r(1, 11, 3)),
        moves=[shot("attack1", 2, 210, "arrow", speed=300, windup=0.6)]),
    "bandit_brute": dict(name="Bandit Brute", tall=60, radius=15, speed=(24, 52), voice=("men", 0.84), cooldown=1.6,
        clips=clips(STEP8, r(7, 14), r(1, 11, 5), r(1, 11, 6)),
        moves=[slam("attack1", 4, 34, 36, windup=0.8), cut("attack2", 5, 58, "sweep", 1.0, 200, windup=0.7)]),
    "cursed_scarecrow": dict(name="Cursed Scarecrow", tall=58, radius=11, speed=(30, 78), voice=("crow", 0.78),
        clips=clips(STEP12, r(2, 13, 4, 5, 6, 7), r(1, 11, 4)),
        moves=[cut("attack1", 3, 48, windup=0.48)], ends=dict(fx="straw", radius=44, power=0.6, wait=0.75)),
    "toll_master": dict(name="The Toll Master", tall=64, radius=17, speed=(26, 62), detect=200, leash=460, voice=("men", 0.88), cooldown=1.3,
        clips=clips(STEP8, r(2, 20, 3, 9, 19), r(1, 12, 7), r(1, 12, 6, 7, 8), [1, 3, 4, 5, 6, 6, 5, 4, 9, 10 - 1]),
        moves=[cut("attack1", 6, 64, "sweep", 1.0, 200, windup=0.75), slam("attack2", 5, 40, 46, windup=0.95), call("attack3", 2, "bandit", 2, "warcry")],
        fallen=["The Toll Master has fallen", "The bridge is free, and the king's seal is yours to return."]),
    "bandit_captain": dict(name="Bandit Captain", tall=66, radius=16, speed=(30, 78), detect=220, leash=520, voice=("men", 0.93), cooldown=1.1, stages=[0.5],
        clips=clips(STEP8, [2, 6, 10] + list(range(12, 33, 2)), r(1, 12, 3, 6, 7), [3, 4, 5, 9, 10, 11, 12], r(4, 12), r(1, 12, 7), r(1, 12), roar=r(1, 12, 3, 8)),
        moves=[cut("attack1", 4, 60, "slash", 0.9, 160, windup=0.5, again=0.16), leap("attack2", 3, 230, "rush", 1.0, 460, windup=0.6, least=70, seconds=0.42),
               shot("attack3", 3, 260, "knife", 0.7, 270, windup=0.65, count=5, spread=0.3), call("attack4", 3, "bandit", 2, "warcry", stage=1), rage("attack5", 6)],
        fallen=["The Bandit Captain has fallen", "The hold has no master. The king's harvest can roll again."]),
    # --- Ironridge ---------------------------------------------------------------
    "rock_beetle": dict(name="Rock Beetle", tall=42, radius=16, speed=(22, 52), voice=("crawler", 0.9), cooldown=1.5,
        clips=clips(STEP12, r(2, 12), r(1, 11, 6, 7), r(1, 11)),
        moves=[leap("attack1", 4, 130, "dust", 1.1, 250, windup=0.7, seconds=0.5), slam("attack2", 4, 28, 30, "blow", 1.0, windup=0.55)]),
    "mountain_wolf": dict(name="Mountain Wolf", tall=44, radius=12, speed=(42, 100), detect=240, leash=480, voice=("wolf", 0.92), cooldown=0.9,
        clips=clips(STEP12, r(2, 11), r(1, 11), r(1, 9)),
        moves=[cut("attack1", 4, 42, "bite", windup=0.36), leap("attack2", 2, 115, windup=0.4)]),
    "orc_fighter": dict(name="Orc Fighter", tall=60, radius=14, speed=(28, 66), voice=("orc", 1.0),
        clips=clips(STEP12, r(7, 13), r(1, 11, 5), r(1, 11, 5)),
        moves=[cut("attack1", 4, 54, windup=0.6), cut("attack2", 4, 48, "blow", 0.8, 90, windup=0.45, push=170)]),
    "orc_shaman": dict(name="Orc Shaman", tall=62, radius=11, speed=(26, 58), detect=250, voice=("orc", 1.14), keeps=100, cooldown=1.6,
        clips=clips(STEP12, r(3, 13), r(1, 10), r(1, 10)),
        moves=[shot("attack1", 4, 220, "shaman", windup=0.65), dict(clip="attack2", hit=2, kind="heal", range=[0, 260], fx="heal", radius=190, power=0.22, windup=0.8, rest=8.0)]),
    "mountain_troll": dict(name="Mountain Troll", tall=82, radius=20, speed=(20, 46), voice=("troll", 1.0), cooldown=1.8,
        clips=clips(STEP12, r(6, 14), r(1, 11, 5), r(1, 11)),
        moves=[slam("attack1", 4, 40, 42, windup=0.85), shot("attack2", 7, 230, "rock", 1.0, 210, windup=1.0, least=90, burst="blow")]),
    "ironridge_captain": dict(name="Ironridge Captain", tall=84, radius=20, speed=(26, 62), detect=210, leash=480, voice=("orc", 0.86), cooldown=1.2,
        clips=clips(STEP8, [3, 4, 8, 9, 10, 11, 12, 13, 14, 18, 19, 20], r(1, 12, 7, 8), r(1, 12), [1, 4, 5, 6, 7, 8], r(2, 11)),
        moves=[slam("attack1", 6, 46, 50, windup=0.95), ring("attack2", 3, 70, "sweep", 1.0, windup=0.7),
               leap("attack3", 1, 240, "dust", 1.1, 330, windup=0.6, least=90, seconds=0.7, loop=[1, 3]), call("attack4", 4, "orc_fighter", 2, "warcry")],
        fallen=["The Ironridge Captain has fallen", "The war drums in the orc camp stop."]),
    "troll_chief": dict(name="Ironhide Troll Chief", tall=100, radius=28, speed=(22, 54), detect=220, leash=520, voice=("troll", 0.84), roar="chief_roar", cooldown=1.3, stages=[0.5],
        clips=clips(STEP8, list(range(6, 33, 2)), r(1, 13, 7, 8), [1, 2, 3, 4, 5, 6, 7, 12, 13], [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, -12], r(1, 12), r(6, 12), roar=r(1, 12, 6, 7, 8)),
        moves=[slam("attack1", 6, 54, 58, windup=1.0), cut("attack2", 6, 84, "sweep", 0.9, 210, windup=0.8), shot("attack3", 10, 300, "rock", 1.0, 230, windup=1.1, least=90, size=1.5, burst="blow"),
               ring("attack4", 6, 130, "quake", 1.0, windup=1.0, stage=1), rage("attack5", 1)],
        fallen=["The Ironhide Troll Chief has fallen", "The mountain is quiet for the first time in years."]),
    # --- Shadowfen ----------------------------------------------------------------
    "swamp_leech": dict(name="Swamp Leech", tall=38, radius=13, speed=(24, 64), voice=("crawler", 1.15), cooldown=1.1,
        clips=clips(STEP12, r(1, 13), r(1, 11, 7), r(1, 11)),
        moves=[cut("attack1", 6, 44, "bite", windup=0.5, drinks=0.5), shot("attack2", 7, 150, "spit", 0.8, 190, windup=0.7, least=70, still=1, leaves=2.5)]),
    "cursed_crow": dict(name="Cursed Crow", tall=40, radius=10, speed=(48, 92), detect=240, leash=480, voice=("crow", 1.0), cooldown=1.3, flies=22,
        clips=clips(STEP12, r(2, 13), r(1, 11)),
        moves=[leap("attack1", 4, 125, "feather", 1.0, 340, windup=0.5, least=0)]),
    "skeleton_warrior": dict(name="Skeleton Warrior", tall=54, radius=11, speed=(28, 64), voice=("undead", 1.1),
        clips=clips(STEP12, r(8, 14), r(1, 11, 4), r(1, 11, 2, 3)),
        moves=[cut("attack1", 3, 48, windup=0.5), dict(clip="attack2", hit=1, kind="guard", range=[0, 130], fx="spark", power=0.2, windup=0.12, seconds=1.1, rest=5.0)]),
    "undead_knight": dict(name="Undead Knight", tall=64, radius=15, speed=(22, 52), voice=("undead", 0.92), cooldown=1.5,
        clips=clips(STEP12, r(5, 14), r(1, 11, 5), r(1, 11, 5)),
        moves=[cut("attack1", 4, 60, windup=0.75), cut("attack2", 4, 50, "blow", 0.8, 90, windup=0.5, push=190)]),
    "shadow_assassin": dict(name="Shadow Assassin", tall=54, radius=10, speed=(40, 84), detect=240, voice=("spirit", 1.15), cooldown=1.2,
        clips=clips(STEP12, r(2, 11), [12, 0, 1], r(1, 11, 5), back=("attack1", [8, 10, 11])),
        moves=[dict(clip="attack1", hit=2, kind="vanish", range=[50, 240], fx="smoke", power=0, windup=0.35, rest=5.0, then="attack2"),
               cut("attack2", 4, 48, "shadowcut", windup=0.4)]),
    "cursed_guardian": dict(name="Cursed Guardian", tall=88, radius=20, speed=(26, 62), detect=210, leash=480, voice=("stone", 1.06), cooldown=1.2,
        clips=clips(STEP8, list(range(4, 21, 2)), r(2, 12, 7), r(1, 14), r(1, 12, 5)),
        moves=[cut("attack1", 5, 72, "slash", 1.0, 170, windup=0.75, tint="b9d98a", again=0.18), rain("attack2", 6, "seal", 40, 3, windup=0.9), field("attack3", 4, "poison", 52, 3.2, 0.35, windup=0.7, far=62)],
        fallen=["The Cursed Guardian breaks", "Whatever it kept in the temple is no longer watched."]),
    "swamp_wraith": dict(name="The Swamp Wraith", tall=94, radius=20, speed=(30, 66), detect=230, leash=540, voice=("spirit", 1.0), roar="banshee_roar", cooldown=1.2, stages=[0.5],
        clips=clips(STEP8, list(range(2, 33, 2)), r(1, 12, 7, 8), [1, 2, 3, 4, 5, 10, 11, 12, 16], r(1, 14), r(1, 5), r(1, 13, 7, 8), [1, 4, 5, 5, 11, 12, 11, 12, 13, 14], roar=r(1, 14), back=("attack4", [12, 16])),
        moves=[cut("attack1", 6, 84, "wraith", 1.0, 170, windup=0.8), shot("attack2", 5, 280, "dark", 1.0, 230, windup=0.85, least=70, size=1.3, count=3, spread=0.35),
               call("attack3", 7, "skeleton_warrior", 2, "hands", "hands"), dict(clip="attack4", hit=4, kind="vanish", range=[90, 400], fx="smoke", power=0, windup=0.5, rest=6.0, then="attack1"),
               field("attack5", 6, "curse", 78, 4.5, 0.3, windup=0.9, stage=1, upto=260, there=1), rage("attack6", 4, "greenfire")],
        fallen=["The Swamp Wraith is unmade", "The green fog thins, and the graves of the fen lie still."]),
    # --- the Scorchlands ------------------------------------------------------------
    "ember_slime": dict(name="Ember Slime", tall=38, radius=12, speed=(28, 62), voice=("slime", 0.85), cooldown=1.2,
        clips=clips(STEP12, r(2, 13), r(1, 11, 7)),
        moves=[dict(leap("attack1", 3, 110, "blow", 1.0, 230, windup=0.5, least=0, seconds=0.42), lands=34)], ends=dict(fx="ember", radius=52, power=0.9, wait=0.35)),
    "fire_wolf": dict(name="Fire Wolf", tall=48, radius=12, speed=(44, 104), detect=240, leash=480, voice=("wolf", 0.8), cooldown=0.9, trail=dict(fx="trail", every=0.55, seconds=1.8, radius=15, power=0.3),
        clips=clips(STEP12, r(1, 12), r(1, 11, 6), r(1, 9)),
        moves=[cut("attack1", 5, 44, "bite", windup=0.38), leap("attack2", 3, 120, windup=0.42)]),
    "ashen_bandit": dict(name="Ashen Bandit", tall=54, radius=11, speed=(32, 76), voice=("men", 0.97),
        clips=clips(STEP12, r(4, 13), r(2, 11, 4), r(1, 11, 4)),
        moves=[cut("attack1", 2, 50, "fireslash", windup=0.48), cut("attack2", 3, 58, "thrust", 0.9, 60, windup=0.45, tint="ffb070")]),
    "lava_golem": dict(name="Lava Golem", tall=80, radius=21, speed=(18, 42), voice=("stone", 0.95), cooldown=1.8,
        clips=clips(STEP12, r(2, 14, 3, 7, 8), r(1, 11, 3, 4), r(1, 11, 5)),
        moves=[slam("attack1", 2, 44, 34, "lava", 1.0, windup=0.8), slam("attack2", 4, 36, 54, "blow", 1.2, windup=1.0)]),
    "infernal_knight": dict(name="Infernal Knight", tall=70, radius=15, speed=(26, 60), voice=("undead", 0.8), cooldown=1.5,
        clips=clips(STEP12, r(2, 14), r(1, 11, 4, 5), r(1, 11, 5)),
        moves=[cut("attack1", 3, 68, "fireslash", 1.0, 180, windup=0.75), wave("attack2", 4, 210, "trail", 0.9, 180, windup=0.85, count=3, spread=0.4, radius=20)]),
    "flame_demon": dict(name="Flame Demon", tall=96, radius=20, speed=(30, 70), detect=220, leash=480, voice=("demon", 1.0), cooldown=1.2,
        clips=clips(STEP8, list(range(2, 21, 2)), r(1, 11, 6, 7), r(1, 10), r(1, 11)),
        moves=[cut("attack1", 5, 80, "thrust", 1.0, 70, windup=0.7, tint="ffb070", size=1.5), wave("attack2", 5, 240, "wing", 1.0, 230, windup=0.85, radius=34), shot("attack3", 6, 260, "burst", 0.9, 220, windup=0.9, least=0, still=1, size=0.5, burst="burst")],
        fallen=["The Flame Demon burns out", "The battlefield cools. For a moment, only."]),
    "flame_tyrant": dict(name="The Flame Tyrant", tall=112, radius=26, speed=(28, 64), detect=240, leash=560, voice=("demon", 0.82), roar="tyrant_roar", cooldown=1.1, stages=[0.66, 0.33],
        clips=clips(STEP8, list(range(2, 33, 2)), [3, 4, 5, 9, 10, 11, 12], r(1, 12), r(1, 13, 6, 7), [2] + r(4, 12), r(3, 14), r(1, 12), roar=[1, 4, 5, 6, 8, 9, 10, 11, 12]),
        moves=[cut("attack1", 3, 96, "fireslash", 1.0, 180, windup=0.8, size=1.4), ring("attack2", 5, 105, "trail", 1.0, windup=1.0), wave("attack3", 5, 330, "wave", 1.0, 200, windup=0.95, radius=38, size=1.2),
               rain("attack4", 9, "meteor", 44, 5, 1.0, windup=1.1, stage=2), call("attack5", 5, "ember_slime", 3, "portal", "portal", stage=1), rage("attack6", 5)],
        fallen=["The Flame Tyrant is dead", "The lava keeps its colour. The throne does not."]),
    # --- the Forgotten Crownlands -----------------------------------------------------
    "ancient_guardian": dict(name="Ancient Guardian", tall=84, radius=20, speed=(20, 48), voice=("stone", 0.86), cooldown=1.7,
        clips=clips(STEP12, [2, 4, 6, 8, 9, 10, 11, 12, 13, 14], r(1, 11, 5), r(1, 11)),
        moves=[slam("attack1", 4, 48, 44, windup=0.95), wave("attack2", 4, 170, "shock", 0.9, 200, windup=0.8, radius=26, size=0.45)]),
    "corrupted_knight": dict(name="Corrupted Knight", tall=62, radius=12, speed=(30, 70), voice=("men", 0.86),
        clips=clips(STEP12, r(4, 13), r(1, 11), r(1, 11, 5)),
        moves=[cut("attack1", 3, 66, "thrust", 1.0, 55, windup=0.55, tint="d9b0ff"), cut("attack2", 4, 48, "blow", 0.8, 90, windup=0.45, push=180)]),
    "abyssal_beast": dict(name="Abyssal Beast", tall=84, radius=21, speed=(26, 62), voice=("troll", 1.12), cooldown=1.6,
        clips=clips(STEP12, r(6, 13), r(1, 11, 5), r(1, 11, 5)),
        moves=[cut("attack1", 4, 66, "claw", 1.0, 150, windup=0.7), dict(leap("attack2", 2, 190, "dust", 0.6, 320, windup=0.6, least=60, seconds=0.45), lands=56, after="shock")]),
    "fallen_champion": dict(name="Fallen Champion", tall=54, radius=11, speed=(36, 84), voice=("men", 0.95), cooldown=1.0,
        clips=clips(STEP12, r(3, 14), r(1, 11), [1] + r(4, 10), r(1, 7)),
        moves=[cut("attack1", 2, 54, "slash", 0.75, 160, windup=0.38, tint="d08aff", again=0.3), dict(clip="attack2", hit=1, kind="guard", range=[0, 130], fx="spark", power=0.2, windup=0.12, seconds=1.0, rest=5.0),
               dict(clip="attack3", hit=1, kind="dodge", range=[0, 60], fx="smoke", power=0, windup=0.08, rest=3.5, speed=300)]),
    "royal_executioner": dict(name="Royal Executioner", tall=72, radius=17, speed=(22, 52), voice=("men", 0.76), cooldown=1.7,
        clips=clips(STEP12, r(5, 14), r(1, 11, 6, 7), r(1, 11, 6, 7)),
        moves=[slam("attack1", 5, 44, 46, windup=0.95), wave("attack2", 5, 220, "axe", 1.0, 230, windup=0.85, radius=30, size=0.7)]),
    "forgotten_king": dict(name="The Forgotten King", tall=116, radius=24, speed=(30, 68), detect=250, leash=580, voice=("spirit", 0.78), roar="king_roar", cooldown=1.0, stages=[0.66, 0.33],
        clips=clips(STEP8, list(range(2, 33, 2)), r(1, 12), [1, 2, 3, 4, 5, 6, 7, 10, 11, 12], r(1, 13, 6, 7, 8), r(1, 13), r(1, 13), r(1, 13), roar=r(1, 14)),
        moves=[cut("attack1", 5, 92, "slash", 1.0, 180, windup=0.72, tint="e07aff", size=1.4), wave("attack2", 6, 280, "axe", 1.1, 260, windup=1.0, radius=36, tint="d090ff"),
               ring("attack3", 5, 125, "shock", 1.0, windup=1.0, stage=1), call("attack4", 7, "corrupted_knight", 2, "shadow", "shadow", stage=1),
               rain("attack5", 6, "judgment", 42, 6, 1.0, windup=1.1, stage=2), rage("attack6", 5, "violetfire")],
        fallen=["The Forgotten King is at rest", "The crown falls and stays where it fell. Nobody picks it up."]),
}
