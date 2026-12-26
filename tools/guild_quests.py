#!/usr/bin/env python3
"""The 84 quests of the Adventurers Guild: 12 for each rank, F (the easiest) to S.

    python3 tools/guild_quests.py [FOLDER_WITH_THE_ICONS]

All of them can be repeated: which ones hang on the board changes every day
(scripts/progression/contracts.gd). Writes data/quests/guild_quests.json, checks every
place against the map, lists them in docs/GUILD_QUESTS.md, and packs the icons
(hero_source/guild/quest_icons) into assets/ui/guild/quests.png, one square for each:
a row for a rank, a column for a kind.
"""
import json
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kingdom_quests import MAP, ROOT, GROUND, C, MOVED, exp_to_next, road, stand  # noqa: E402

RANKS = "FEDCBAS"
KINDS = ["hunt_1", "hunt_2", "great", "gather_1", "gather_2", "deliver_1", "deliver_2", "lost", "patrol", "rescue", "camp", "defend"]
NAMES = {"hunt": "Hunt", "great": "Great hunt", "gather": "Gather", "deliver": "Deliver", "lost": "Lost item", "patrol": "Patrol", "rescue": "Rescue", "camp": "Clear a camp", "defend": "Defend"}
NEEDS = {"F": 1, "E": 1, "D": 1, "C": 2, "B": 3, "A": 3, "S": 4}  # rank in the guild: iron, bronze, silver, gold
POINTS = {"F": 5, "E": 7, "D": 10, "C": 13, "B": 17, "A": 22, "S": 30}
GOLD = {"F": 12, "E": 14, "D": 17, "C": 20, "B": 24, "A": 30, "S": 40}  # for each level
MARKS = [("open", 0), ("taken", 1), ("done", 2), ("trial", 3)]
Q = {}


def quest(id, name, level, client, goals, offer, done, **more):
    Q[id] = dict(name=name, level=level, client=client, goals=goals, offer=offer, done=done, more=more)


def kill(who, n, label):
    return dict(type="kill", target=who, count=n, label=label)


def bring(item, n, label):
    return dict(type="gather", target=item, count=n, label=label)


def give(who, label, *text):
    return dict(type="talk", target=who, count=1, label=label, text=list(text))


def pick(x, y, what, label):
    return dict(type="pick", count=1, what=what, label=label, places=[[x, y]], verb="Pick up", tall=22)


def see(*areas):
    return [dict(type="visit", target=a, count=1, label="Look around: %s" % a.replace("The ", "the ")) for a in areas]


def walk(who, label, stops, start, wait, says, traps):
    return dict(type="escort", count=1, label=label, who=who, start=start, wait=wait, says=says, ambush=traps, road=stops)


def foes(rect, *kinds, **more):
    """[monster, level, how many] in one place, all counted together."""
    return [dict(enemy=k, level=[l, l + 1], rect=rect, count=n, **more) for k, l, n in kinds]


def great(enemy, name, level, rect, scale=1.5, **more):
    return [dict(enemy=enemy, name=name, level=[level, level], rect=rect, count=1, scale=scale, hp=3.0, attack=1.25, exp=3.0, unique=True, **more)]


def beat(n, label):
    return dict(type="kill", target="own", count=n, label=label)


# ============================================================= F, level 30 to 36
quest("f_hunt_1", "Dogs Without a Door", 30, "Oswin Barley", [kill("field_hound", 8, "Drive off Field Hounds")],
      "They ate the scarecrow. Not the straw. The trousers. Eight hounds fewer, please, before they learn about mine.",
      "Eight! Oswin sent a thank-you note. It has a bite in it.")
quest("f_hunt_2", "Boots on the King's Road", 32, "The Carters of Valedorn", [kill("bandit", 7, "Defeat Bandits")],
      "They stop the carts and take the boots. Always the boots. Eleven of us walk home barefoot. Please help.",
      "The road is quiet, and somebody found a hill of boots. Everyone is looking for their left one.")
quest("f_great", "Old Milk-Eye", 35, "Marian Barley", [beat(1, "Defeat Old Milk-Eye")],
      "One of the hounds is as big as a calf, and blind on one side. It waits by the south field. Come from its left, my husband says. He ran before he could try it.",
      "You beat Milk-Eye? I have to sit down. I drew it on the sheet, and even my drawing frightened me.",
      spawns=great("field_hound", "Old Milk-Eye", 35, [1300, 5120, 420, 300], 1.7))
quest("f_gather_1", "Teeth for the Teacher", 31, "Miss Adeline Prewitt", [bring("hound_fang", 5, "Bring Hound Fangs")],
      "My class does not believe that hounds have forty-two teeth. I need five to show them. Real ones, please. They can tell.",
      "Five fangs, and all clean. The class has decided to be afraid of dogs now. It's a success, I think.", consume=True)
quest("f_gather_2", "Whose Purse Is This?", 33, "Humphrey Gage", [bring("bandit_purse", 5, "Bring Bandit Purses")],
      "I know every purse that crosses my bridge. Bring me five back from the bandits, and I'll carry them home myself.",
      "He knew all five owners. By the knots! Isn't that lovely?", consume=True)
quest("f_deliver_1", "Mind the Corners", 30, "Hester Crumb", [give("fields_miller_wife", "Bring the parcel to Greta Grist",
      "Oh, from Hester! Put it down, gently, gently. It's her sourdough. It is older than I am.",
      "Tell nobody that I hugged a parcel.")],
      "This goes to Greta Grist, out at the mills. Don't shake it. Don't warm it. Don't let it hear loud words.",
      "Greta wrote already: it's alive, and it has doubled. I hope we are both talking about bread.")
quest("f_deliver_2", "For the Burnt Farm", 34, "Doctor Emeric Lowe", [give("burnt_farmer", "Bring the medicine to Cuthbert Ember",
      "For my hands? I never asked anybody for that. Somebody must have seen them.",
      "The green one at night. The red one when I'm angry. I'll need a lot of the red one.")],
      "Four bottles, for a man who will say that he doesn't need them. Leave them anyway. Look at his hands, and you'll know why.",
      "The doctor asked if he took them. I said that you don't look like someone who takes no for an answer.")
quest("f_lost", "Lady Buttons Is Missing", 31, "Joan Harper", [pick(2250, 4650, "Lady Buttons", "Find Lady Buttons beside the road")],
      "My youngest lost her doll on the king's road. One arm is in a bandage. She has not slept since, so neither have we. None of the seven of us.",
      "Lady Buttons is home! They are having a party for her. You are invited, but you must bring your own cup. A small one.")
quest("f_patrol", "Three Mills and a Fence", 32, "Rolf the Watchman", see("Three Mills", "Golden Acres"),
      "I can't be at both ends of the wheat at once. I have tried. Walk past the mills and the farm, and be seen. That is all. Be seen.",
      "Rolf says he saw somebody tall at both places. I told him that was you. He is much calmer now.")
quest("f_rescue", "The Park Keeper in the Thorns", 33, "Tamsin's Neighbour",
      [walk("city_gardener", "Bring Tamsin Reed to Golden Acres", [(1500, 3750), (1050, 3450), (560, 3120)], "Oh, thank the roots. I came for one seed. One!", "Please don't leave me with the thorns again!",
            ["I hid in the bush for a day. We are friends now, the bush and I.", "That one is a rare thistle. No. No, I will not stop. Walk on."],
            [dict(at=0.45, foes=[["field_hound", 32, 3]], say="They are back! The hounds are back!")])],
      "Our park keeper went out for a rare seed and didn't come home. Somebody heard a voice in a thorn bush, west of the road. It said please.",
      "Tamsin is back, with leaves in her hair and the seed in her fist. She named it after you. It's a thistle.")
quest("f_camp", "Soup and Stolen Flour", 34, "Aldous Grist", [beat(8, "Clear the bandits' camp")],
      "They have put up tents behind my field. They cook soup with my flour in it. I can smell that they do it wrong.",
      "The camp is gone, and Aldous has his flour back. He says that the soup was not even that bad.",
      spawns=foes([1200, 3080, 620, 380], ("bandit", 33, 5), ("bandit_archer", 34, 3)))
quest("f_defend", "Hold the South Fence", 36, "Oswin Barley", [beat(9, "Drive the pack away from the farm")],
      "They come out of the wheat all together, right up to the fence. I have a pitchfork, and one good knee. Could you be the other knee?",
      "The fence stands! Oswin carved a little line in it for each hound. He ran out of fence.",
      spawns=foes([300, 3260, 620, 300], ("field_hound", 33, 7), ("bandit_brute", 35, 2)))

# ============================================================= E, level 37 to 43
quest("e_hunt_1", "Arrows from the Hedge", 37, "The Bridge Guards", [kill("bandit_archer", 8, "Defeat Bandit Archers")],
      "Wat has an arrow in his hat. Giles has an arrow in his lunch. We would like to stop before it gets to the parts in between.",
      "Wat kept the hat as it is. He says that it's lighter now, and lets the air in.")
quest("e_hunt_2", "Big Men, Small Words", 39, "Barnabus Bell", [kill("bandit_brute", 6, "Defeat Bandit Brutes")],
      "They told me to stop shouting the news. Me! They used only one word, and a hammer. Six of them. I counted from under the cart.",
      "Barnabus is already shouting it in the square. He says that he helped. He held the cart.")
quest("e_great", "The Anvil", 42, "Dougal Pickering", [beat(1, "Defeat the Anvil")],
      "We thought that it was a rock. We had lunch on it for two weeks. Then it walked away with the bread. It sits below the pass now. We call it the Anvil.",
      "Did you see the bread? No? Well. The miners will be glad all the same. They want to have lunch sitting on something that stays.",
      spawns=great("rock_beetle", "The Anvil", 42, [8000, 3350, 400, 340], 1.7))
quest("e_gather_1", "Crooked Points", 37, "Marshal Bronwen Ashdown", [bring("bent_arrowheads", 5, "Bring Bent Arrowheads")],
      "Bring me five of their arrowheads. I collect them. When the forge marks change, I know that somebody new is paying the bandits.",
      "The Marshal looked at them for a long time and said \"hm\". That is a good hm. I know her hms.", consume=True)
quest("e_gather_2", "Soup Bowls that Don't Break", 40, "Maud Tolliver", [bring("beetle_shell", 4, "Bring Beetle Shells")],
      "My guests throw bowls. Beetle shells don't break when they are thrown. I tried it with one, against a guest. Four more, please.",
      "Maud says that the soup stays hot in them for an hour. And that the wall now has a dent.", consume=True)
quest("e_deliver_1", "Three Bottles, Not Two", 38, "The Gilded Goose", [give("millbrook_woman", "Bring the wine to Avice in Millbrook",
      "One, two, three. All three! Do you know how long it's been since somebody brought all three?",
      "The last one said that the third was broken. He was singing when he said it.")],
      "Three bottles for Avice in Millbrook. She will count. The last three messengers said that one was broken. All three smelled of it.",
      "Three bottles came, three were counted. I'm so proud. Isn't that a sad thing to be proud of?")
quest("e_deliver_2", "Letters He Never Sent", 41, "Grandmother Odile", [give("toll_keeper", "Bring the letters to Humphrey Gage",
      "That's my own writing. I threw these in the river. Forty years ago. How did she...",
      "She fished them out? All of them? And she waited until now to tell me. Could you mind the bridge? Only for an hour. I have to go and see somebody.")],
      "He threw them off his bridge, forty years ago. I was standing further down with a net. Give them back to him. It's time.",
      "The bridge was without a keeper for a whole hour. The first time in thirty years! I cried a little on the sheet, sorry.")
quest("e_lost", "Dapple Fell off the Cart", 37, "Old Fennimore", [pick(2700, 2750, "Dapple", "Find the wooden horse in the northern fields")],
      "A small horse with a red saddle. I made it for a boy, thirty years ago. He is a grandfather now, and he lost it on the way north, and he came to me crying.",
      "Old Fennimore gave Dapple a new coat of paint and didn't take a coin. He pretends that something got in his eye.")
quest("e_patrol", "From the Bridge to the Pass", 40, "Sergeant Dunstan", see("Toll Bridge", "The Burnt Farm", "Rocky Pass"),
      "Bridge, burnt farm, pass. My people used to walk it, and then one of them met a beetle. Now they all have a cough. Would you?",
      "All three? The coughing at the Watch stopped the moment I told them. A miracle!")
quest("e_rescue", "The Teacher's Lesson", 42, "The Children of Valedorn",
      [walk("city_teacher", "Bring Miss Prewitt back to the king's road", [(2750, 2650), (3000, 3300), (3150, 4100), (3300, 4744)], "I told them that I would show them real tracks. I did not mean to be at the end of them.", "Children who fall behind stay behind! That goes for you too!",
            ["Bandits cannot spell ransom. I corrected the letter for them.", "Stand up straight when you fight, dear."],
            [dict(at=0.35, foes=[["bandit", 35, 2], ["bandit_archer", 38, 2]], say="They want their pupil back. I mean me."), dict(at=0.7, foes=[["bandit_brute", 40, 2]], say="Those two never did their homework!")])],
      "Our teacher is gone. Bandits have her, in the north. We have put our money together. It is four coppers and a button. She is very strict, but we want her back.",
      "She is back, and there is homework again. The children asked if you could take her out there on Mondays.")
quest("e_camp", "The Fort with the Bad Door", 41, "Rafe Mortar", [beat(9, "Clear the brutes' fort")],
      "They have built a fort in the west. I looked at it from far off. The door is on the wrong way round. It hurts me. Please end it.",
      "Rafe walked out there to see it empty. He came back happy and carrying the door.",
      spawns=foes([2000, 6420, 560, 400], ("bandit_brute", 39, 5), ("bandit_archer", 38, 4)))
quest("e_defend", "Behind the Wagon", 43, "Ned Barrow", [beat(9, "Defend the wagon's road")],
      "My wagon broke a wheel in the hills. They sit around it like crows and wait until I go home. I'm not going home. Come quickly, I'm out of cheese.",
      "Ned drove in an hour ago, with two new arrows in the roof and a very loud song.",
      spawns=foes([2250, 3080, 520, 380], ("bandit", 35, 4), ("bandit_archer", 38, 3), ("bandit_brute", 40, 2)))

# ============================================================= D, level 44 to 50
quest("d_hunt_1", "They Sing at the Mine", 44, "Hilde of Oreham", [kill("mountain_wolf", 9, "Defeat Mountain Wolves")],
      "Every night they sit above the houses and sing. It is even beautiful. But then in the morning a goat is missing. Nine fewer, and I'll sing myself.",
      "It's quiet in Oreham. Hilde sings now. The note asks whether the wolves could come back.")
quest("d_hunt_2", "Green Neighbours", 46, "The Guards of the Rocky Pass", [kill("orc_fighter", 8, "Defeat Orc Fighters")],
      "They have moved closer again. Skarde told them to go away. They told Skarde what they'd do with him. He is a big man, and he is still pale.",
      "Skarde has some colour again. Ivar says that it's sunburn, but he's only jealous.")
quest("d_great", "Mossbeard", 49, "Eirik Frost", [beat(1, "Defeat Mossbeard")],
      "I have hunted in the snow for forty years. This troll hunts me. It has moss in its hair, and it has learned my whistle. Do not whistle up there.",
      "Eirik asked whether it whistled. I didn't want to know the answer, so I haven't asked you.",
      spawns=great("mountain_troll", "Mossbeard", 49, [10350, 2060, 440, 320], 1.4))
quest("d_gather_1", "A Coat for Pip", 44, "Annis the Weaver", [bring("thick_pelt", 5, "Bring Thick Pelts")],
      "Pip runs errands all winter in a shirt. Pip says that shirts are faster. Bring me five pelts, and I'll make something faster than cold.",
      "The coat is done. It's much too big. Pip turned round in it twice, and the coat stayed where it was.", consume=True)
quest("d_gather_2", "One Tooth for Each", 46, "Gareth Pike", [bring("orc_tooth", 6, "Bring Orc Teeth")],
      "There were six of us at the Rocky Pass. I am the last. We promised each other an orc's tooth, for luck. I'm late with it. Six, please.",
      "He put five on the graves this morning. He kept the last one in his hand all the way home.", consume=True)
quest("d_deliver_1", "Don't Look at the Blade", 45, "The Great Forge", [give("oreham_smith", "Bring the sword to Ingrid Cole",
      "You didn't look? Good. Halvard always writes that nobody may look. He's ashamed of it, that's all.",
      "It's his first sword. The one from when he was twelve. It is terrible. I'm to hang it over my forge, and I will. It's the best thing he ever sent me.")],
      "A sword for the smith of Oreham, wrapped up. Master Halvard says: do not open it, do not ask, and do not laugh.",
      "I asked Master Halvard what it was. He went red, down to the beard.")
quest("d_deliver_2", "A Pinch of Home", 47, "Yusra the Cloth Merchant", [give("oreham_woman", "Bring the spices to Hilde",
      "Is that saffron? In Oreham? We have salt. On holidays we have more salt.",
      "She remembered. I told her once, at the market, what my grandmother's kitchen smelled like. Only once.")],
      "Six spices, one box. The woman in Oreham told me about a dish that nobody up there can cook. Now somebody can. Keep the lid shut, or you'll sneeze as far as the pass.",
      "The whole street in Oreham smelled of it. They sent a bowl for you. I'm sorry, I tried it. I'm sorry, it's empty.")
quest("d_lost", "For Bravery, in the Snow", 45, "Grandfather Torvald", [pick(9550, 1180, "The Silver Star", "Find the medal in the snow below Frostpeak")],
      "I threw it away in the snow, when I was young and angry. I am neither now. It's a silver star on a blue ribbon. I should like to be buried with it. There's no hurry!",
      "Grandfather Torvald wears it to breakfast. He says that he's not dying any more, he's too busy showing it round.")
quest("d_patrol", "Count the Lanterns", 46, "Dougal Pickering", see("Abandoned Mine", "Frostpeak", "Ironridge Cavern"),
      "There should be one lantern at the mine, one below the peak, and none at the cavern. Go and count them. If there is one at the cavern, then don't knock.",
      "One, one and none? Dougal let out a breath that he must have held since Tuesday.")
quest("d_rescue", "Under the Falling Rocks", 48, "The Miners of Oreham",
      [walk("ore_miner", "Bring Davin Cutter back to Oreham", [(9700, 2700), (9300, 2500), (9000, 2300)], "I can walk. I can't feel which leg, but I can walk.", "Slower! One of my legs is only pretending!",
            ["I ate my candle. On the second day. Don't tell the foreman, they are counted.", "Hilde will be angry. I can hardly wait."],
            [dict(at=0.3, foes=[["mountain_wolf", 45, 3]], say="They have been waiting for me to come out!"), dict(at=0.7, foes=[["orc_fighter", 47, 2]], say="Orcs! Between us and the soup!")])],
      "The mountain came down on Davin Cutter. We hear him knocking. It is always the same knock: soup, soup, soup. Get him out, we'll have it warm.",
      "Three bowls, and then he slept, sitting up. The miners put a blanket on him and went back to work very quietly.")
quest("d_camp", "Red Banner on the Ridge", 47, "Captain Roderica Strand", [beat(10, "Clear the orcs' war camp")],
      "A new red banner, a drum, and ten orcs who think that it is their ridge. I am not allowed to send my guards. I am allowed to walk past your board.",
      "The Captain walked past the board again, and didn't stop, and smiled at the floor. That's a medal, coming from her.",
      spawns=foes([10650, 3100, 520, 380], ("orc_fighter", 46, 7), ("orc_shaman", 47, 3)))
quest("d_defend", "When the Bell Rings in Oreham", 50, "Ingrid Cole", [beat(10, "Drive them back from Oreham")],
      "We rang the bell, and nobody came, because nobody heard it. So I send a sheet. They come down on us from the ridge. I have forty horseshoes, and I throw well.",
      "Oreham stands. Ingrid needs new horseshoes. Thirty-one of them hit, she says.",
      spawns=foes([9100, 2560, 520, 340], ("mountain_wolf", 45, 5), ("orc_fighter", 47, 4), ("mountain_troll", 48, 1)))

# ============================================================= C, level 51 to 57
quest("c_hunt_1", "Things in the Water", 51, "Mungo the Fisherman", [kill("swamp_leech", 10, "Defeat Swamp Leeches")],
      "I pull up the net, and there are no fish. There are leeches, and they are full of fish. It's cheating. Ten fewer would be fair.",
      "Mungo caught two fish and a boot today. He's framed the boot.")
quest("c_hunt_2", "They Were Told to Rest", 54, "Mortimer Sedge", [kill("skeleton_warrior", 9, "Defeat Skeleton Warriors")],
      "I bury them properly. With a word, and with a flower. And at night they get up and walk about in it. I take that rather personally.",
      "He put them back, all nine. He gave each a second flower. He says that it was perhaps his fault, the first ones were yellow.")
quest("c_great", "The Thief of Silver", 55, "Rosalind Ferrow", [beat(1, "Defeat the Silver Thief")],
      "A crow took my necklace. Not a crow. THE crow. It is as big as a pony. It looked at me first, to see whether I was looking. South of the cemetery, they say.",
      "Rosalind has her chain back. She's a little hurt that the crow had nicer ones.",
      spawns=great("cursed_crow", "The Silver Thief", 55, [4900, 7780, 400, 260], 1.8))
quest("c_gather_1", "Doctor's Orders", 51, "Doctor Emeric Lowe", [bring("leech_extract", 5, "Bring Leech Extract")],
      "It thins the blood, it eases the heart, and it smells like a wet cellar. Five flasks. I'll tell the patients that it is mint.",
      "The doctor's first patient said, \"That's not mint.\" But he said it standing up. He hasn't stood up since spring!", consume=True)
quest("c_gather_2", "Ink for the Unsaid", 53, "Tobias Inkwell", [bring("dark_feather", 5, "Bring Dark Feathers")],
      "A pen from an ordinary goose writes ordinary things. I want five dark feathers. I'm working on a poem. No, you may not hear it. All right, one verse. No.",
      "I've read the poem. It's about a feather. It's really good, and I'm not to tell anyone that I cried.", consume=True)
quest("c_deliver_1", "Light for the Nameless", 52, "Father Anselm", [give("fen_gravekeeper", "Bring the candles to Mortimer Sedge",
      "Blessed ones? From the castle's own chapel? For mine?",
      "Nobody has ever sent anything for them. Not one candle, in thirty years. Would you stay for the first? You needn't say anything. One doesn't."), kill("skeleton_warrior", 3, "Defeat Skeleton Warriors on the way")],
      "Five candles for the cemetery in the marsh. The graves there have no names, but I've prayed for them every night by number. Now I should like them to have a light.",
      "Father Anselm asked whether they burned straight. I said yes. You'd have told me if they hadn't, wouldn't you?")
quest("c_deliver_2", "Still Swimming", 53, "Dorrit the Fish Seller", [give("fen_witch", "Bring the fish to Old Nan Tarn",
      "Fresh ones. Alive! That girl listens. Everyone else brings me fish that have given up.",
      "I don't eat them, child. I talk to them. Well. I eat some of them."), kill("swamp_leech", 3, "Defeat Swamp Leeches on the way")],
      "Two fish for the witch in the marsh, and they must arrive alive. Change the water! And don't give them names, that only makes it hard.",
      "Did you give them names? You did. Oh dear. Do you want to tell me?")
quest("c_lost", "It Slipped off Her Finger", 54, "Philippa Marsh", [pick(5480, 7180, "The Wedding Ring", "Find the ring between the lily pads")],
      "I was washing his grave when it slipped off my finger. Gold, with a small red stone. I'm not sad. I'd only like to have both of my hands again.",
      "She held it for a while, and then she put it on. \"There you are,\" she said. I think that she wasn't talking to the ring.")
quest("c_patrol", "Follow the Green Lights", 53, "The Fen Watch", see("Poisoned Marsh", "Forgotten Cemetery", "Ruined Temple"),
      "We hang a green lantern wherever the ground will hold you. Walk from one to the next and see that they burn. Where one is out, don't step there. Obviously.",
      "All lights are on, and your boots are wet up to the knee. So you did step where one was out.")
quest("c_rescue", "One Hand, One White Cloth", 55, "Nell Suds",
      [walk("city_apothecary", "Bring Silas Moor out of the marsh", [(5500, 7450), (5150, 6900), (5550, 6250), (5600, 5980)], "I had a boat. The marsh has one now.", "If you go ahead, I'll sink. I'm very good at it.",
            ["This herb heals fever. This one causes it. Or was it the other one?", "Don't touch the pretty ones. Never touch the pretty ones."],
            [dict(at=0.3, foes=[["swamp_leech", 53, 3]], say="Something has my boot. It isn't you, is it?"), dict(at=0.65, foes=[["cursed_crow", 55, 2], ["skeleton_warrior", 55, 1]], say="They have smelled the herbs. Or me.")])],
      "Silas went for herbs, by boat. The washing on my line is his, and it's been dry for three days. He never leaves it that long. Somebody saw a white cloth waving, far out.",
      "Silas is home. He brought you a herb. Please don't eat it, he isn't sure.")
quest("c_camp", "Candles on the Wrong Grave", 56, "Mortimer Sedge", [beat(10, "End the gathering at the graves")],
      "Somebody lights violet candles down there, and calls them up. By their names! I don't know their names. I would like to know how he does. But first, end it.",
      "It's dark down there again. Mortimer found a list, half burnt. He's cutting names into the stones now. Real ones.",
      spawns=foes([4560, 7880, 460, 290], ("skeleton_warrior", 55, 7), ("undead_knight", 56, 3)))
quest("c_defend", "Keep the Gate Shut", 57, "Ceridwen of the Fen Watch", [beat(11, "Hold the cemetery gate")],
      "The dead push from inside. I push from outside. It has been a long night, and there are more of them than of me. Come and push.",
      "Ceridwen slept for two days. The gate is shut. Someone has hung a sign on it: \"Please.\"",
      spawns=foes([4480, 7480, 460, 300], ("skeleton_warrior", 56, 8), ("undead_knight", 57, 3)))

# ============================================================= B, level 58 to 64
quest("b_hunt_1", "Blue Fire in the Helmet", 58, "Sir Eustace Pell", [kill("undead_knight", 8, "Defeat Undead Knights")],
      "I wished to buy a helmet. It was still in use. The gentleman inside was not alive, and he was not willing to sell. There are at least eight of them.",
      "Sir Eustace asked for a helmet all the same. An empty one, he said. He said it three times.")
quest("b_hunt_2", "Something Is Burning", 62, "Corwin Slag", [kill("fire_wolf", 9, "Defeat Fire Wolves")],
      "They sleep in my forge. It is warm there, I understand that. But when I come in the morning, they do not want to get up, and they are on fire.",
      "Corwin has his forge back. One of them left him a burnt slipper as a present. It was his slipper.")
quest("b_great", "The One That Swallowed the Armoury", 63, "Captain Brandt", [beat(1, "Defeat the Glutton")],
      "It came into the camp and ate our weapons. Eleven swords, two spears and the cook's good pan. One can see them in there. Get them out. The cook is unbearable.",
      "Eleven swords, two spears, no pan. Captain Brandt says that he won't tell the cook. You may, if you're so brave.",
      spawns=great("ember_slime", "The Glutton", 63, [4500, 2400, 440, 300], 2.0))
quest("b_gather_1", "Night in a Bottle", 59, "Professor Ignatia Voss", [bring("shadow_essence", 5, "Bring Shadow Essence")],
      "The city is too bright for my stars. If I had five flasks of real darkness, I could paint the walls of my tower with it. The lamplighter is not to know.",
      "She sees eleven new stars. The lamplighter found the tower by walking into it.", consume=True)
quest("b_gather_2", "Coals That Never Go Out", 61, "Goody Marrable", [bring("ember_core", 5, "Bring Ember Cores")],
      "Babies come at night, in winter, in houses without wood. One ember core under the bed keeps a room warm for a year. Five cores, five houses.",
      "Goody Marrable was here. The first room is warm. It's a girl! They've asked how your name is spelled.", consume=True)
quest("b_deliver_1", "It Stings, Tell Him That", 60, "Silas Moor", [give("ash_smith", "Bring the burn salve to Corwin Slag",
      "I'm a smith. I don't need salve. Ow. Fine. Put it there.",
      "Ow! Did he tell you that it stings? He did. And you didn't say anything. I like you."), kill("fire_wolf", 3, "Defeat Fire Wolves on the way")],
      "For the smith in the Ash Camp. He will say that he doesn't need it. It stings. Tell him before. Or after, that's funnier.",
      "Silas asked whether you told him before or after. He laughed for so long that he had to sit down.")
quest("b_deliver_2", "Worth More than Gold", 61, "Hamo Staves", [give("ash_captain", "Bring the water to Captain Brandt",
      "Is that from the king's spring? Cold? Everyone, line up. One cup each. The youngest first.",
      "No, I'll drink last. Did you see their faces? I would pay you in gold, but you've just made gold look silly."), kill("ember_slime", 3, "Defeat Ember Slimes on the way")],
      "My tightest barrel, with cold water in it. The camp in the ash drinks what drips from a cloth. Don't drink any on the way. You'll want to.",
      "Hamo is already building the next barrel. Bigger. He says you have strong shoulders.")
quest("b_lost", "Still Dancing", 60, "Lark Merriweather", [pick(6120, 2020, "The Music Box", "Find the music box in the ash")],
      "I wrote my first song to it. My mother left it behind when they fled from the fire. A small dancer, all gold. If it still plays, please don't tell me the tune. I want to know whether I still know it.",
      "Lark opened it, and sang along, and got every note. Nobody in the Goose ordered anything for a quarter of an hour.")
quest("b_patrol", "The Walls That Fell Last", 59, "Hervor of the Ash Camp", see("Ruined Fortress", "Demon Battlefield", "Fire Caverns"),
      "If the fires at the fortress, the battlefield and the caverns burn red, then all is well. If they burn white, then run. If they burn black, you needn't run.",
      "Red, red, red. I've never been so happy about a fire.")
quest("b_rescue", "He Followed a Falling Star", 63, "Professor Ignatia Voss",
      [walk("city_student", "Bring Felix Arden to the Ash Camp", [(7300, 2250), (6900, 2450), (6300, 2650)], "It landed right there! Did you see it? Why are you holding a sword?", "I walk with my head up, so you must look at the ground for both of us!",
            ["A star, and it was still warm. I burnt nine fingers. I have a tenth.", "By day the sky is only waiting."],
            [dict(at=0.3, foes=[["ashen_bandit", 63, 3]], say="Those gentlemen also want the star."), dict(at=0.7, foes=[["fire_wolf", 64, 3]], say="How fascinating. They burn from the inside.")])],
      "I told my student that a star had fallen into the Scorchlands. I meant that as a remark. He took it as homework. He left with my telescope, my cloak and a net, and said that he'd be back for supper. It was yesterday's supper.",
      "Felix is back, with a warm stone and half a cloak. The Professor has let him pass his exam. He doesn't know which one.")
quest("b_camp", "Masks in the Smoke", 64, "Dagna of the Ash Camp", [beat(11, "Clear the ashen bandits' camp")],
      "They wear masks of ash, and take from people who have only ash left. I used to know one of them. Leave the masks lying there. I'd rather not know which one.",
      "Dagna went out there alone, afterwards. She came back without her knife, and stood up straighter.",
      spawns=foes([7080, 2090, 460, 320], ("ashen_bandit", 63, 8), ("fire_wolf", 63, 3)))
quest("b_defend", "The Last Cool Place", 64, "Captain Brandt", [beat(12, "Hold the line before the camp")],
      "Behind this line there are nineteen people, a well that is nearly dry, and a dog. In front of it is everything else. Hold it for one hour. The dog's name is Captain too.",
      "Nineteen people, one well, one dog. He signed the sheet, and there's a paw print next to it!",
      spawns=foes([6000, 2100, 520, 300], ("ember_slime", 62, 5), ("fire_wolf", 63, 5), ("ashen_bandit", 64, 2)))

# ============================================================= A, level 65 to 72
quest("a_hunt_1", "The Hills Have Got Up", 66, "Halvard Stonehand", [kill("lava_golem", 7, "Defeat Lava Golems")],
      "I went to fetch good stone, and the good stone went to fetch me. Seven of them stand on the best quarry in the kingdom. I'm not asking for the stone. All right, I am.",
      "Master Halvard went out with a cart. He came back with a cart full, and singing, in a voice like the quarry.")
quest("a_hunt_2", "Knights of the Wrong King", 69, "Ser Hadrian of the Royal Guard", [kill("infernal_knight", 7, "Defeat Infernal Knights")],
      "They wear our old armour. It hung in our hall, under our names. Whoever took it down knew the way in. Beat seven of them. I will count the empty hooks.",
      "Hadrian counted the hooks. He didn't tell me the number. He asked that you be told: thank you, for seven.")
quest("a_great", "The Mountain That Walks", 70, "Hester Crumb", [beat(1, "Defeat the Walking Mountain")],
      "My oven has not needed wood for a week. The ground is warm! I was so happy. Then the Professor told me why. It's coming this way. Please, before it is at the bakery.",
      "The ground is cold again. Hester has to buy wood, and she complained about it here for an hour, and then she kissed the board.",
      spawns=great("lava_golem", "The Walking Mountain", 70, [5120, 1200, 440, 340], 1.6))
quest("a_gather_1", "Warm Stones for Cold Beds", 66, "Joan Harper", [bring("lava_stone", 6, "Bring Lava Stones")],
      "Five children, two beds and one winter. One stone in each bed, and one for the neighbour. She thinks that we don't hear her cough.",
      "The neighbour has stopped coughing. She sent a cake over. Joan's five say that there was no cake, and have crumbs everywhere.", consume=True)
quest("a_gather_2", "Pieces of Before", 70, "Dame Ysolde Marchmain", [bring("ancient_shard", 5, "Bring Ancient Shards")],
      "Each shard was a wall once, and each wall a word. I have eleven words. With five more I may have a sentence. I'm eighty-one. I should like to read one sentence.",
      "She has it. It says: \"Leave the door open, she may come back.\" She has read it to me four times.", consume=True)
quest("a_deliver_1", "Handle It Like an Answer", 71, "Ottomar Quill", [give("crown_scholar", "Bring the tablet to Dame Ysolde",
      "Where did he get this? No. Don't tell me. Hold the lamp. Higher. It's the other half!",
      "I've had the first half for thirty years. I use it as a doorstop. Oh, I could scream. I think that I will. Cover your ears."), kill("corrupted_knight", 3, "Defeat Corrupted Knights on the way")],
      "I took it for a shelf. It held nine books for twenty years. Then the ninth book fell down, and I saw the writing. It belongs to Dame Ysolde. Tell her that I'm sorry about the coffee.",
      "Dame Ysolde wrote back, a single word, six times underlined. Ottomar won't show it to anybody.")
quest("a_deliver_2", "Orders for the Last Sentry", 72, "King Edric", [give("crown_guard", "Bring the king's scroll to the Last Sentry",
      "The seal is right. Forty years I've waited for the relief. Read it to me, please. My eyes, you understand.",
      "\"You are relieved.\" Is that all? He signed it by himself. Then... no. Tell the king: thank you. I'll stay until morning. Somebody has to hand over the watch."), kill("ancient_guardian", 2, "Defeat Ancient Guardians on the way")],
      "It has the king's own seal. It's for a guard at a gate that no longer has a kingdom behind it. Nobody ever told him that he could go home.",
      "I had to look away when I read your report. Forty years! And he stays until morning.")
quest("a_lost", "The Chapel's Cup", 68, "Father Anselm", [pick(5420, 900, "The Chalice", "Find the chalice in the black ash")],
      "They took it during a prayer. I had my eyes closed. I heard everything, and I finished the prayer, because one does. Gold and blue, with one dent. The dent was me.",
      "It's back on the altar, dent and all. Father Anselm prays with one eye open now.")
quest("a_patrol", "Where Both Armies Lie", 70, "Captain Roderica Strand", see("Ancient Battlefield", "Demon Battlefield", "Corrupted Castle"),
      "Two battlefields and a castle. I want to know whether anything moves there which has no business moving. Write it down. If you can't write it down, come back and look at me.",
      "The Captain read your report twice, and then she doubled the guard on the walls. She said that it was well written.")
quest("a_rescue", "One Glove in the Fire", 69, "Maud Tolliver",
      [walk("home_soldier", "Bring Gareth Pike out of the fire", [(6100, 900), (6150, 1500), (6050, 2050), (6150, 2560)], "I came for my captain's medallion. I have it. I just can't get up with it.", "Not so fast! I've only the one good knee, and it's the other one!",
            ["He'd have done it for me. He'd have complained more.", "I was faster forty years ago. Everything was. The sun, too."],
            [dict(at=0.25, foes=[["infernal_knight", 69, 2]], say="Old armour, bad manners. Watch the left one!"), dict(at=0.65, foes=[["lava_golem", 68, 1], ["ashen_bandit", 67, 3]], say="More of them! Leave one for me. A small one.")])],
      "Old Gareth paid all of his debts at the Goose last night. Every copper. Then he walked north. I don't want the money. I want him at his table, complaining about the soup.",
      "Gareth is at his table. The soup is too salty, he says. Maud has never been so happy about anything.")
quest("a_camp", "Three Candles, One Skull", 71, "The Grey Wanderer", [beat(11, "Break up the summoning")],
      "They have drawn a circle, and lit three candles. When the third has burned down, something will answer. The second is low. I'd go myself, but it knows me.",
      "There was a feather lying on your sheet this morning. Grey. I didn't put it there. I think it means thank you.",
      spawns=foes([5230, 680, 460, 320], ("infernal_knight", 69, 7), ("lava_golem", 69, 4)))
quest("a_defend", "The Blue Flame", 72, "A Pale Voice", [beat(11, "Guard the old altar")],
      "This sheet was wet, and nobody brought it. It says: they come for the flame tonight. I have no hands any more to shield it. You have two.",
      "I don't know whom to send the bill to. But there's gold on my desk, very old, and it's cold as snow. So. Here is your pay.",
      spawns=foes([9760, 7400, 480, 320], ("corrupted_knight", 72, 8), ("ancient_guardian", 72, 3)))

# ============================================================= S, level 73 to 80
quest("s_hunt_1", "It Has Too Many Eyes", 74, "The Last Sentry", [kill("abyssal_beast", 8, "Defeat Abyssal Beasts")],
      "I've counted the eyes from up here. Eight beasts, sixty-one eyes. One of them winked. I don't like it when it winks.",
      "The Last Sentry counts again. No eyes. He says that the night has become almost boring, and that it's wonderful.")
quest("s_hunt_2", "The Hoods Without Faces", 79, "King Edric", [kill("royal_executioner", 8, "Defeat Royal Executioners")],
      "They still carry out the sentences of a king who has been dead for three hundred years. Some of the names on their list are living people. Mine is among them. So is yours.",
      "The king was here himself, without his crown, and burnt the list in my fireplace. He said nothing. He put another log on.")
quest("s_great", "The Beast Beneath the Crown", 80, "Marshal Bronwen Ashdown", [beat(1, "Defeat Nightmaw")],
      "In thirty years I've pinned up only three sheets with this name on it. The others came back empty. The sheets, I mean. Nightmaw. If you don't want to, then nobody will say a word. I least of all.",
      "The Marshal has taken the old three sheets out of her drawer, and laid yours on top. Then she closed the drawer, and went out for a walk.",
      spawns=great("abyssal_beast", "Nightmaw", 80, [9660, 8800, 440, 300], 1.8, tint=[0.75, 0.6, 1.0]))
quest("s_gather_1", "A Cloak for the Dark", 75, "Serafin Duvall", [bring("abyssal_hide", 5, "Bring Abyssal Hides")],
      "It drinks the light, and moves by itself. It has never been cut to a sleeve! Five hides. If one of them bites, bring that one first.",
      "Serafin has finished it. The cloak has left the shop twice on its own. He's thrilled.", consume=True)
quest("s_gather_2", "What Champions Leave Behind", 77, "Ser Isolde of the Royal Guard", [bring("champions_relic", 5, "Bring Champion's Relics")],
      "Each of them was the best that there was, and each went alone. Bring back something of five of them. We'll hang it in the hall. And under it, we'll write that nobody should go alone.",
      "They hang in the hall now. Isolde asked me what your place should look like. I said: empty, for a very long time.", consume=True)
quest("s_deliver_1", "Do Not Listen to It", 76, "The Royal Vault", [give("crown_ghost", "Bring the idol to the Pale Voice",
      "So it's back. I had it carried away, when I still had a voice that people obeyed.",
      "It has spoken to you, on the way. I see it. What it promised was a lie. The best one I've ever heard, but a lie. Put it down here. There. Now it's quiet."), kill("fallen_champion", 3, "Defeat Fallen Champions on the way")],
      "It must go back to where it was stolen. The chains stay on. It will talk to you. It'll know your name. Do not answer, not even politely.",
      "You're back. Did it talk? No, don't tell me. It talked to me too, through the box. Only one night. I've put the kettle on.")
quest("s_deliver_2", "Something Inside Is Knocking", 78, "The Great Forge", [give("ash_wanderer", "Bring the egg to the Grey Wanderer",
      "Ah. It's warm. And it knocks. You know what this is, and you carried it anyway, and carefully.",
      "The last one hatched among people who were afraid. This one will hatch among ashes, with an old fool singing to it. We shall see. We shall see."), kill("abyssal_beast", 2, "Defeat Abyssal Beasts, they can smell it")],
      "It lay under our big furnace. We thought that it was a coal. Then it knocked. Take it to the Grey Wanderer, he'll know. Keep it warm. And hurry, it's knocking faster.",
      "A letter from the Grey Wanderer. There's a very small burnt footprint on it. Look! Look how small!")
quest("s_lost", "The Sword of the First Hero", 77, "Sir Eustace Pell", [pick(10460, 7860, "The Winged Sword", "Draw the winged sword out of the stone")],
      "Everybody has pulled at it. Kings have. I have, and I had to lie down afterwards for a week. It isn't about strength, the old book says. It's about whether one gives it back.",
      "And you gave it back. You could have kept it. Sir Eustace says that he knew it all along. He has lost his bet, he bet against you.")
quest("s_patrol", "The Edge of the Map", 75, "Barnabus Bell", see("Abyssal Dungeon", "Corrupted Castle", "Throne of the Forgotten King"),
      "The people ask me what lies at the end of the world. I've always shouted: nothing! Now they ask me how I know. Would you go and look? I'll shout whatever you tell me.",
      "Barnabus shouted it this morning. \"There is something, and somebody is looking after it!\" Then he pointed at our door.")
quest("s_rescue", "The Collector Collected", 78, "The Vance Family",
      [walk("noble_collector", "Bring Sir Eustace Pell to the Old Gate", [(11250, 7750), (10900, 7450), (10950, 7330)], "They wanted me for their collection! I ask you. As a minor piece!", "I'm walking backwards, so as not to miss anything! Wait!",
            ["That column is priceless. So am I. Left or right?", "I didn't scream. That was an opening remark."],
            [dict(at=0.35, foes=[["corrupted_knight", 75, 3]], say="Those are the ones who put a label on me!"), dict(at=0.7, foes=[["fallen_champion", 78, 2]], say="Mind the armour, it's original!")])],
      "Sir Eustace went to buy a painting from the Corrupted Castle. The seller was a skeleton. The ransom letter calls him \"one nobleman, some damage\". Please bring him home.",
      "Sir Eustace kept the label. It says \"one nobleman, some damage\". He wears it on his good coat.")
quest("s_camp", "The Tear in the Air", 79, "Professor Ignatia Voss", [beat(12, "Drive them back into the rift")],
      "There's a tear in the sky, south of the dungeon. It's the size of a door, and somebody's using it. I can calculate how to close it. I can't calculate how to do it alive. That is your part.",
      "It's shut. The Professor looked for the seam all night. She says that you can only see it if you know that something was there.",
      spawns=foes([8680, 8380, 480, 300], ("abyssal_beast", 77, 8), ("fallen_champion", 78, 4)))
quest("s_defend", "The Gate of Light", 80, "Everybody in Valedorn", [beat(12, "Hold the gate of light")],
      "This sheet has no client. It has signatures. Hundreds. The baker, the guards, the children, the king. It says only: they are coming, and we would like to still be here tomorrow.",
      "It's tomorrow. The baker is baking. Somebody is singing in the street, and it's awful. Thank you. Thank you!",
      spawns=foes([10220, 7730, 440, 300], ("fallen_champion", 79, 6), ("royal_executioner", 79, 4), ("abyssal_beast", 78, 2)))


def gift(level, hard, n):
    """A potion or two on top, of the kind for this level."""
    kind = "royal" if level >= 68 else "grand" if level >= 50 else "supreme"
    return {kind + "_health_potion": 2, kind + "_mana_potion": 1} if hard else {kind + ("_health_potion" if n % 2 else "_mana_potion"): 1}


def icons(src):
    side = 96
    sheet = Image.new("RGBA", (side * len(KINDS), side * (len(RANKS) + 1)))
    for r, rank in enumerate(RANKS.lower()):
        for k, kind in enumerate(KINDS):
            sheet.paste(Image.open(os.path.join(src, "each", "%s_%s.png" % (rank, kind))).convert("RGBA").resize((side, side), Image.LANCZOS), (k * side, r * side))
    for name, k in MARKS:
        sheet.paste(Image.open(os.path.join(src, name + ".png")).convert("RGBA").resize((side, side), Image.LANCZOS), (k * side, len(RANKS) * side))
    out = os.path.join(ROOT, "assets", "ui", "guild")
    os.makedirs(out, exist_ok=True)
    sheet.save(os.path.join(out, "quests.png"), optimize=True)


def main():
    load = lambda *p: json.load(open(os.path.join(ROOT, "data", *p), encoding="utf-8"))
    items = load("items", "items.json")
    items = items.get("items", items)
    folk = load("npcs", "kingdom.json")["npcs"]
    foe = {e["id"]: e for e in load("enemies", "kingdom.json")["enemies"]}
    zones = load("maps", "kingdom_foes.json")["zones"]
    story = load("quests", "quests.json")["quests"]
    busy = {q.get("giver") for q in story.values()} | {q.get("ender") for q in story.values()} | {g["target"] for q in story.values() for g in q["objectives"] if g["type"] == "talk"} | {g.get("who") for q in story.values() for g in q["objectives"]}
    areas = {a["name"]: a["rect"] for a in MAP["areas"]}
    lands = lambda x, y: MAP["lands"][int(MAP["land"][int(y // 64)][int(x // 64)])].replace("Forgotten", "The Forgotten")
    assert list(Q) == ["%s_%s" % (r.lower(), k) for r in RANKS for k in KINDS], set("%s_%s" % (r.lower(), k) for r in RANKS for k in KINDS) ^ set(Q)
    assert len({q["name"] for q in Q.values()}) == len(Q) == len({q["offer"] for q in Q.values()})
    out, table = {}, []
    for key, q in Q.items():
        rank, kind = key[0].upper(), key[2:]
        sort = kind.split("_")[0]
        id = "guild_" + key
        low, high = [(30, 36), (37, 43), (44, 50), (51, 57), (58, 64), (65, 72), (73, 80)][RANKS.index(rank)]
        assert low <= q["level"] <= high, key
        goals, spots = [], []
        for g in q["goals"]:
            g = dict(g)
            if g["type"] == "kill" and g["target"] == "own":
                g["target"] = id
                assert g["count"] == sum(s["count"] for s in q["more"]["spawns"]), key
            elif g["type"] == "kill":
                there = [z for z in zones if z["enemy"] == g["target"]]
                assert there and foe[g["target"]]["level"][0] <= q["level"] + 1, key
                spots.append((there[0]["rect"][0] + there[0]["rect"][2] / 2, there[0]["rect"][1] + there[0]["rect"][3] / 2))
            elif g["type"] == "gather":
                there = [z for z in zones if any(l["item"] == g["target"] for l in foe[z["enemy"]].get("loot", []))]
                assert there and g["target"] in items, key
                spots.append((there[0]["rect"][0], there[0]["rect"][1]))
            elif g["type"] == "talk":
                assert g["target"] in folk, key
            elif g["type"] == "visit":
                r = areas[g["target"]]
                spots.append((r[0] + r[2] / 2, r[1] + r[3] / 2))
            elif g["type"] == "pick":
                g["target"] = id
                g["places"] = [stand(*p, 200, key) for p in g["places"]]
                g["icon"] = [KINDS.index(kind), RANKS.index(rank)]
                spots.append(g["places"][0])
            elif g["type"] == "escort":
                g["target"] = id
                assert g["who"] in folk and g["who"] not in busy and g["who"] not in ("trader", "city_scribe", "city_midwife", "home_noble"), (key, g["who"])
                g["path"] = road(g.pop("road"), key)
                spots.append(g["path"][0])
            goals.append(g)
        more = dict(q["more"])
        for s in more.get("spawns", []):
            s["tag"] = id
            x, y, w, h = s["rect"]
            open_there = GROUND[y // C:(y + h) // C, x // C:(x + w) // C].mean()
            assert open_there > 0.3, (key, "only %d%% of it is open ground" % (open_there * 100))
            assert foe[s["enemy"]]["level"][0] <= s["level"][0], (key, s["enemy"])
            spots.append((x + w / 2, y + h / 2))
        if spots:
            land = lands(*spots[0])
        else:
            land = {"royal fields": "Royal Fields", "ironridge": "Ironridge", "shadowfen": "Shadowfen", "ashenfall": "The Scorchlands", "crownlands": "The Forgotten Crownlands"}[folk[goals[0]["target"]]["where"]]
        if sort == "deliver":
            land = {"royal fields": "Royal Fields", "ironridge": "Ironridge", "shadowfen": "Shadowfen", "ashenfall": "The Scorchlands", "crownlands": "The Forgotten Crownlands"}[folk[goals[0]["target"]]["where"]]
        place = land.replace("The ", "the ")
        progress = {"hunt": "They live in %s. The place is marked on your map.", "great": "It was last seen in %s. The place is marked on your map. Take potions with you.", "gather": "Look for them in %s. The place is marked on your map.",
                    "deliver": "They live in %s. The way is marked on your map.", "lost": "It must lie somewhere in %s. The place is marked on your map.", "patrol": "The places are marked on your map. Walk there, look around, come back.",
                    "rescue": "Somebody is waiting for you in %s. Stay close to them on the way, they stop when you stay behind.", "camp": "The camp is in %s. The place is marked on your map.", "defend": "They come through %s. The place is marked on your map."}[sort]
        top = 1.4 if sort in ("great", "camp", "defend", "rescue") else 1.0
        level = q["level"]
        d = {"name": q["name"], "category": "Guild", "contract": True, "rank": rank, "needs": NEEDS[rank], "points": round(POINTS[rank] * top), "kind": sort, "icon": [KINDS.index(kind), RANKS.index(rank)],
             "level": level, "land": land, "giver": "guild_quests", "from": q["client"], "summary": q["offer"], "objectives": goals,
             "rewards": {"exp": int(round(exp_to_next(level) * (0.12 if top > 1 else 0.08), -1)), "gold": int(round(level * GOLD[rank] * top, -1)), "items": gift(level, top > 1, len(out))},
             "offer": [q["offer"]], "progress": progress % place if "%s" in progress else progress, "complete": [q["done"]], **more}
        if sort == "great":
            d["great"] = True
        out[id] = d
        table.append((rank, level, q["name"], NAMES[sort], q["client"], "<br>".join(g["label"] + (" (%d)" % g["count"] if g["count"] > 1 else "") for g in goals), land, d["rewards"]["gold"], d["points"]))
    with open(os.path.join(ROOT, "data", "quests", "guild_quests.json"), "w", encoding="utf-8") as f:
        json.dump({"_comment": "Written by tools/guild_quests.py.", "quests": out}, f, ensure_ascii=False, indent=1)
        f.write("\n")
    text = ["# The quests of the Adventurers Guild", "", "Written by `tools/guild_quests.py`. 84 quests, 12 for each rank, each with its own words and its own icon. **All of them can be repeated.** New sheets hang on the board every morning and at noon.", ""]
    for r in RANKS:
        text += ["## Rank %s" % r, "", "| Level | Quest | Kind | From | What to do | Where | Gold | Points |", "|---|---|---|---|---|---|---|---|"]
        text += ["| %d | **%s** | %s | %s | %s | %s | %d | %d |" % t[1:] for t in table if t[0] == r] + [""]
    open(os.path.join(ROOT, "docs", "GUILD_QUESTS.md"), "w", encoding="utf-8").write("\n".join(text))
    icons(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "hero_source", "guild", "quest_icons"))
    print(len(out), "quests; moved more than 60:", MOVED)


if __name__ == "__main__":
    main()
