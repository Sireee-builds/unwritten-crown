#!/usr/bin/env python3
"""The 51 quests of the kingdom (level 30 to 80): what is said, what is to be done, what it pays.

    python3 tools/kingdom_quests.py

Writes them into data/quests/quests.json (name, giver's order, level, land and what has to be
done before stay as they are there), checks every place against the map, and lists them in
docs/KINGDOM_QUESTS.md.

THE STORY BEHIND THEM
King Edric is the hero's father. Queen Elowen died in the winter of the long snow. She did not
trust the royal advisor, Lord Cassian Vane, and on her last night she gave her child to her maid
Mira. Ser Aldwin Thorne and four more of the queen's guard brought the two of them out. Aldwin
held the gate, was caught, and has sat in the cells ever since. The four fell in the swamp, and
one of them, Captain Brenna in the red cloak, became the Swamp Wraith. Vane told the king that the
child was dead, had an empty coffin buried, and went on looking for it himself: the search in
Greenfield, the closed road, the tax collectors, the paid bandits and assassins, the Flame Tyrant.
The king turned the painting to the wall out of grief. The hero's name is the one the queen gave;
nobody ever wrote it down. When the king heard it again, he wrote the letter.
"""
import collections
import heapq
import json
import os
import sys
import zlib

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROPS = "res://assets/environments/kingdom/props/%s.png"
Q = {}


def quest(id, giver, goals, offer, progress, complete, items=None, attributes=None, **more):
    Q[id] = dict(giver=giver, objectives=goals, offer=offer, progress=progress, complete=complete, items=items or {}, attributes=attributes or {}, more=more)


def kill(target, count, label, **more):
    return dict(type="kill", target=target, count=count, label=label, **more)


def bring(item, count, label):
    return dict(type="gather", target=item, count=count, label=label)


def talk(who, label, *text):
    return dict(type="talk", target=who, count=1, label=label, text=list(text))


def find(target, x, y, label, title, *text, **more):
    return dict(type="find", target=target, count=1, label=label, x=x, y=y, title=title, text=list(text), **more)


def pick(target, what, places, label, verb, picture="", tall=0, **more):
    d = dict(type="pick", target=target, what=what, count=len(places), label=label, places=[list(p) for p in places], verb=verb, picture=picture, **more)
    if tall:
        d["tall"] = tall
    return d


def foe(enemy, tag, name, level, rect, count, **more):
    return dict(enemy=enemy, tag=tag, name=name, level=level, rect=rect, count=count, **more)


# ================================================================ THE ROYAL FIELDS, 30 to 40
quest("k01_the_gates_of_valedorn", "advisor", [
    dict(type="visit", target="Market Square", count=1, label="See the Market Square"),
    talk("tavern_keeper", "Ask for a bed at the Gilded Goose",
         "From Ashbrook? Then sit down, and don't pay for the first soup. My mother came from there.",
         "You have a letter from the king? Keep it in your shirt, dear, and not in your hand. Twenty years ago the soldiers went from door to door here, and asked for a woman with a baby. People still get quiet when somebody from the west walks in."),
    talk("guild_master", "Look in at the Adventurers Guild",
         "So you are the one who opened the east road. The guild has work for you, if you want it. We don't ask where people come from.",
         "Come back when you have seen the king's men. And count your fingers afterwards.")],
    ["Ah. The hero of Ashbrook, and with the king's own letter. Lord Cassian Vane, royal advisor. I read all of his letters before they are sent. This one he sent without me. How very unlike him.",
     "The king will receive you when he has time. He seldom has. Until then you are a guest of the city. See the market, take a bed at the Gilded Goose, and say good day to the guild. Everybody does.",
     "And do tell me, what was your name again? No, you need not spell it. I will remember it."],
    "The Market Square lies in the middle of the city, south of the castle. The Gilded Goose stands at the east side of it, and the guild at the west side.",
    ["You have found your way about. Good. Then you also know that the city is large, and that nobody in it has been waiting for you.",
     "Make yourself useful in the fields, if you like. The king is fond of useful people. So am I. One always knows where they are."],
    {"supreme_health_potion": 3, "supreme_mana_potion": 3, "royal_letter": 1}, {"hp": 40})

quest("f01_teeth_in_the_wheat", "fields_farmer", [
    kill("field_hound", 8, "Drive off Field Hounds"), bring("hound_fang", 4, "Bring Hound Fangs")],
    ["Don't step in there! There are hounds in the wheat. Big black ones. They have had two of my dogs, and a hat. It was a very good hat.",
     "The corn is ripe, and I can't send anybody in to cut it. Eight of them fewer, and we could start on this side.",
     "And bring me four of their teeth. I want to nail them over the barn door. The other hounds should see that we can bite too."],
    "The Field Hounds run in the wheat south of Golden Acres and beside the king's road. They hunt in a pack, so do not let them get around you.",
    ["Four teeth. Look at the size of that one. My wife will want to know what it bit. I'll tell her that it was the hat.",
     "We start cutting tomorrow. Here, take this. It isn't gold, but you can eat it, and that's more than you can say of gold."],
    {"harvest_pie": 3, "supreme_health_potion": 2}, consume=True)

quest("f02_flour_for_the_city", "fields_miller", [
    kill("bandit", 6, "Defeat Bandits"),
    pick("flour_sack", "Sack of Flour", [(1230, 3170), (1420, 3260), (1560, 3380), (1700, 3200), (1840, 3420), (1330, 3460)], "Bring back the sacks of flour", "Take", "res://assets/codex/furniture/sacks.png", 26)],
    ["Nine sacks! They took nine sacks off my cart, on the open road, and the driver's boots as well.",
     "Somebody told them when the cart would leave. I have two brothers who mill, and only one of them can't look at me since. Please don't ask which one.",
     "Three sacks were torn, the birds have those. The other six must still be in the old camp south of here. The city has bread for four more days."],
    "The bandits have their camp in the fields west of the road, half way between Three Mills and Golden Acres. The sacks lie about in it.",
    ["Six sacks, and hardly a hole in them. The bakers will kiss your feet. I would step back, if I were you, they are all covered in dough.",
     "I talked to my brother. The bandits have his boy, up at their hold. So now you know it. If you ever go there, then look for a boy with flour in his hair."],
    {"harvest_pie": 2, "bandit_purse": 3})

quest("k02_a_name_in_the_guild_book", "guild_master", [
    kill("field_hound", 6, "Defeat Field Hounds"), kill("bandit_archer", 5, "Defeat Bandit Archers"),
    bring("bent_arrowheads", 4, "Bring Bent Arrowheads")],
    ["You want to join? Then hold still. I write every name in the book myself. So. What is this? The ink runs off the page. Wait, I will write it again.",
     "Hm. Three times. Thirty years, and that has never happened to me. It looks as if the book thinks that it is somebody else's place to write it.",
     "Never mind the book. We know people by what they do. Your first contract: the hounds, and the archers who shoot at our farmers. Bring me four of their arrowheads. I want to see who makes them."],
    "The hounds hunt in the fields on both sides of the king's road. The archers lie in the hills north of it, and farther south near the Bandits' Hold.",
    ["Look at these. The points are bent, but the steel is good. That is army steel. Bandits don't have a forge. Somebody gives it to them.",
     "Here is your badge. It opens doors, and it buys you one beer a year. Your name is not in the book yet. But everybody in this hall knows it now, and that is worth more."],
    {"guild_badge": 1, "supreme_health_potion": 3, "supreme_mana_potion": 3}, {"magic_attack": 6}, consume=True)

quest("f03_the_toll_that_is_not_a_toll", "toll_keeper", [
    kill("bandit_brute", 4, "Defeat Bandit Brutes"), bring("bandit_purse", 5, "Bring Bandit Purses"),
    find("toll_board", 2980, 5230, "Read the board at the false toll", "A Painted Board",
         "By order. One coin for a foot, two for a wheel, and five for a face that we do not like.",
         "Somebody has painted a crown under it. The paint is still soft. It is the same red that the king's own offices use, and it costs more than the whole board.")],
    ["Thirty years I have kept this bridge. One copper for a cart, and nothing for children. And now they stand down there, and take silver, and say that it is for the king.",
     "Every morning I put on my hat and go to work. And every morning somebody larger tells me to go home. I go. And the next day I come again.",
     "Could you find out who they are? And bring back some of the purses, if you can. I know whose they are. I know everybody who has crossed this bridge."],
    "The false toll stands south of the bridge, on the way to the lower fields. The brutes sit farther west. There are purses on every bandit.",
    ["This is the baker's. And this one belongs to the widow with the geese. She will cry, and then she will count it. Thank you.",
     "Painted with the king's own red, you say. Then somebody at the castle gave it to them. I am only a bridge keeper. But I will write that down."],
    {"supreme_health_potion": 3, "lucky_coin": 1}, consume=True)

quest("f04_he_moved_again", "fields_watchman", [
    kill("cursed_scarecrow", 5, "Defeat Cursed Scarecrows after dark", night=True),
    kill("fifth_scarecrow", 1, "Defeat the Fifth Scarecrow", night=True)],
    ["Count them. Go on, count them. Five. I put up four of them, in spring, with my own hands. I don't know who the fifth one is.",
     "In the evening they look at the road. In the morning they all look at my house. My wife says that it is the wind. The wind has never looked at anybody.",
     "They only move after dark. Would you go there tonight? The fifth one wears a better coat than I do. I think that it tells the others what to do."],
    "The Cursed Scarecrows walk between Golden Acres and Three Mills, but only by night, from eight in the evening. The fifth one stands in the lower field.",
    ["It had a coin sewn in where the heart should be? A new one? Then somebody put it there. Somebody wanted us to be afraid in our own fields.",
     "I counted again this morning. Four. And they are all looking at the road. I could have hugged them."],
    {"elixir_of_power": 1, "supreme_mana_potion": 3},
    spawns=[foe("cursed_scarecrow", "fifth_scarecrow", "The Fifth Scarecrow", [36, 36], [350, 2820, 360, 260], 1, scale=1.3, unique=True, night=True)])

quest("k10_the_kings_harvest", "guard_captain", [
    kill("toll_master", 1, "Defeat the Toll Master"),
    dict(type="escort", target="harvest_wagon", count=1, label="Bring the harvest wagon to the west gate", who="wagon", road=[(1300, 4800), (4300, 4800)],
         start="Walk on, old girl. The city is hungry.", wait="We are not going on without you!", says=["Do you hear that? No? Good.", "My father drove this road. He never needed a guard.", "They say that the king used to ride along with the harvest. When the queen was alive."],
         ambush=[dict(at=0.3, foes=[["bandit", 35, 2], ["bandit_archer", 35, 1]], say="Bandits! They come from both sides!"), dict(at=0.68, foes=[["bandit", 36, 2], ["bandit_brute", 36, 1]], say="Here they are again! Keep them off the horse!")])],
    ["Captain Strand, city guard. I will be short. The harvest comes in by wagon, and the bandits always know the hour. So one of my own people talks.",
     "So I am asking somebody who doesn't wear my colours. First go south of the bridge. The man who calls himself the Toll Master sits there. As long as he does, no wagon gets through.",
     "Then meet the last wagon on the king's road, west of the bridge, and walk beside it to the gate. The driver knows your face. I described it to him. He said: like somebody who has slept badly. That will do."],
    "The Toll Master stands south of the Toll Bridge with a feather in his hat. When he is beaten, the wagon waits on the king's road, west of the bridge. Stay close to it.",
    ["All the sacks, and the horse, and even the driver. My report will say that the guard brought the wagon in. I am sorry for that. If I write your name, then the advisor reads it.",
     "You had better know it. He asks about you. Where you sleep, whom you talk to. I told him that you are dull. Please try to look a little dull."],
    {"supreme_health_potion": 4, "ironblood_elixir": 1}, {"defense": 6, "hp": 40}, ordered=True)

quest("f05_a_farm_without_a_farmer", "burnt_farmer", [
    find("plough", 3560, 2620, "Look for the plough", "A Plough", "The wood has burned away. The iron is black, but it is whole. It could be sharpened."),
    find("ring", 3860, 2400, "Look for the ring", "A Thin Gold Ring", "It lies where the bed must have stood. There is a name on the inside. It says: Annie, always."),
    find("letters", 3680, 2700, "Look for the tin box", "A Tin Box", "The lid is bent, and the box is full of letters. The edges are brown, but one can read all of them.",
         "The one on top is not a love letter. It has the seal of the palace on it. It offers to buy the farm, for very little, before the end of the month. It is a week older than the fire.")],
    ["You can walk in. The door is anywhere you like.",
     "It took one night. I stood over there with a bucket. The well is on that side, and the fire was on this one, and that was that.",
     "There were three things that fire can't eat. A plough, a ring and a tin box. I can't look for them. I start, and then I find a spoon, and I have to sit down. Would you? The letters first, please."],
    "The Burnt Farm lies north of the king's road, where the fields end and the ash begins. Search between the walls and the old field.",
    ["Her letters. All of them. Thank you. The ring too. She took it off to bake, you know. She always lost it.",
     "This one? I never opened it. I thought that it was about the tax. So they knew. They wanted the land, and I didn't answer, and then the fire came. It walked, you know. Fire doesn't walk by itself.",
     "Take the plough to nobody. I'll need it. I have just decided that."],
    {"supreme_health_potion": 3, "supreme_mana_potion": 2})

quest("f06_sister_marens_road", "fields_pilgrim", [
    dict(type="escort", target="sister_maren", count=1, label="Walk with Sister Maren to the shrine by the north road", who="fields_pilgrim", road=[(4040, 4740), (4330, 3750), (6640, 3600)],
         start="How lovely, company. I walk slowly, and I sing. You have been warned.", wait="I'll wait here, dear. I have a stone in my shoe anyway.",
         says=["Five stones in the ring, and none of them is on top. Isn't that nice?", "I forgive them beforehand. It saves time.", "The queen walked this road once a year, on foot. She had blisters like everybody else.", "You may sing too. Nobody? Well."],
         ambush=[dict(at=0.35, foes=[["bandit", 37, 2], ["bandit_archer", 37, 1]], say="Good morning, gentlemen! I forgive you!"), dict(at=0.75, foes=[["bandit_brute", 38, 2]], say="Oh, those two are large. I forgive them all the same.")])],
    ["Once a year I walk from this shrine to the one by the north road. It is not far. The queen used to do it too, in the old days.",
     "The others say that I should not go alone this year. The bandits have never done anything to me. They stand there, and I sing, and then they look at their shoes. But there are new ones now, and they get paid.",
     "I leave from the other side of the Toll Bridge. Come when you have time. I am in no hurry, and the shrine even less."],
    "Sister Maren waits on the far side of the Toll Bridge, before the city's west gate. Walk with her around the city to the shrine by the north road, and stay close to her.",
    ["We are there and back, and nobody is hurt who didn't ask for it. I lit a candle for you. I had to write a name on it, and do you know, the wax would not take it.",
     "The ring on these stones is older than the crown. My old teacher said that it was the crown, once. I never understood that. Perhaps you will."],
    {"phoenix_feather": 1, "supreme_health_potion": 3})

quest("f07_lantern_in_the_barn", "millbrook_woman", [
    find("barn_light", 2110, 3830, "Listen at the barn after dark", "Two Voices", "There is light between the boards. Two people are talking inside.",
         "\"Half now,\" says a rough voice. \"The other half when the wagon is ours.\" A second voice laughs, very softly. \"You will have it all. He is a patient man, and he pays in new coins.\"",
         "\"And the one from Ashbrook?\" asks the rough voice. \"He wants that one alive. For now.\" Then the light goes out.", night=True),
    kill("night_messenger", 3, "Defeat the men at the barn", night=True),
    find("dropped_purse", 2160, 3860, "See what they dropped", "A Purse of New Coins", "Forty silver coins, all of them bright. Not one has a scratch. They have never been in a shop, or in a pocket, or in a child's hand.",
         "They have come straight from the mint. And the mint stands in the cellar of the castle.", night=True)],
    ["Come here, where my father can't hear us. There is a light in the empty barn. It comes when everybody sleeps. I saw it from my window, three nights now.",
     "I heard two voices. One of them talked like a bandit. The other one talked like the court. You know, as if every word had been ironed.",
     "I would go myself, but I have to be up at five for the bread. And I'm afraid. Mostly it's the bread, though."],
    "The empty red barn stands north of Millbrook, near the watchman's field. The light only burns after dark. Listen first, and then be ready.",
    ["New coins? We had some of those here last week! A man paid with them, for a room, and he never slept in it.",
     "Let me show you something. My mother has had this button for twenty years. A lady paid with it, one night in the snow. She had a maid with her, and a baby, my mother always says. No. The lady stayed at the door. It was the maid who came in."],
    {"swift_elixir": 1, "supreme_mana_potion": 3}, ordered=True,
    spawns=[foe("bandit", "night_messenger", "Night Messenger", [38, 38], [1990, 3860, 300, 160], 3, night=True, tint=[0.6, 0.62, 0.78])])

quest("k11_the_captains_price", "guild_master", [
    kill("bandit_archer", 6, "Break through the archers"), kill("bandit_captain", 1, "Defeat the Bandit Captain"),
    find("captains_chest", 1450, 8640, "Search the Captain's chest", "The Captain's Chest",
         "New silver, three bags of it. A list of wagons, with the hours. And a letter without a name.",
         "\"The toll and the wagons are yours to keep. In return you will bring me every traveller of twenty years or so who comes from the west. I will know the right one. Burn this.\"",
         "He did not burn it. He must have thought that he might need it one day. Behind the chest sits a small boy with flour in his hair. He asks if his father is very angry.")],
    ["Shut the door. We have found it. The Bandits' Hold, down in the south-west, behind a wooden wall. I have waited three years to say that.",
     "Their captain was one of ours. A soldier of the king, and a good one. He was sent away for asking a question. I don't know which. Now he has an army in rags, and more money than I do.",
     "End it. And then look for whatever he keeps under lock. A man like that always keeps something. I want to know who pays him."],
    "The Bandits' Hold lies in the far south-west of the Royal Fields. The gate is open, and the Captain stands in the middle of his camp. His chest is behind him, near the fire.",
    ["\"Every traveller of twenty years or so who comes from the west.\" Do you see what that means? The tolls, the wagons, all of that was only his wages. The work was to look for somebody.",
     "Twenty years or so, and from the west. I won't ask. But I will keep this letter in the guild's own box, and I have the only key. You will need it one day.",
     "And the miller's boy is home. His father has carried him on his shoulders through the whole village. He is eleven. He hated it, and he laughed all the way."],
    {"crownless_hood": 1, "supreme_health_potion": 4}, {"magic_attack": 8, "attack": 8}, ordered=True)

# ================================================================ IRONRIDGE, 40 to 50
quest("k03_the_kings_table", "king", [
    find("dinner", 224, 262, "Take your seat in the Dining Hall", "Dinner with the King",
         "Forty candles, and silver plates, and nobody says what they mean. The king asks about the road. Then he asks about your village. Then he asks how old you are.",
         "\"And your mother,\" he says. \"Is she well? Does she sing?\" Lord Vane puts down his glass. It makes no sound at all.",
         "\"It was a hard winter, that year,\" says the king. \"The winter of the long snow. I lost everything that I had in it.\" He looks at you a moment too long. Then he laughs, much too loudly, and calls for the pudding.", room="dining", verb="Sit down"),
    talk("castle_maid", "Speak with the maid who dropped the plates",
         "Oh! I am sorry. I stared, I know that I did. Eleven plates. They will take it out of my wages until I'm fifty.",
         "It is only that you turned your head, and the candle was behind you. I have dusted that face every week for six years. No. I can't say it here. The walls in this house have a very good memory.",
         "Come and find me when you have been in the mountains, and the advisor has stopped counting your steps. There is a painting that you should see.")],
    ["So you are the one. Come closer. No, leave the bowing, my knees hurt when I watch it.",
     "You opened a road, and you broke the hold, and my captain tells me that you are dull. She has never lied to me before. It was very interesting to watch.",
     "Eat with me tonight. The dining hall is upstairs. I will be a poor host, I am out of practice. But the pudding is good."],
    "The Dining Hall is on the upper floor of the castle: up the stairs at the end of the great hallway, and then the first door on the left. The maid Elsbeth works in the castle too.",
    ["Thank you for coming. I had forgotten what it is like when somebody at that table answers a question.",
     "The people of Ironridge have written to me nine times. My advisor says that it is nothing. Would you go and look? I would like to hear it from somebody who has no reason to be polite to me.",
     "And if you write home, then tell your mother. No. Tell her nothing. Tell her that the pudding was good."],
    {"hands_of_the_magister": 1, "supreme_mana_potion": 3}, {"mp": 40, "magic_defense": 6}, ordered=True)

quest("i01_shells_for_the_smith", "oreham_smith", [
    kill("rock_beetle", 6, "Defeat Rock Beetles"), bring("beetle_shell", 5, "Bring Beetle Shells")],
    ["Mind the hammer. The pieces, I mean. That was my fourth one. Do you see that shell? I have been hitting it since Tuesday, and it hasn't noticed.",
     "Think what a shield that would make! Oreham has nine people who can still hold one. We need nine shields, before the orcs find out how few we are.",
     "I have four shells. Get me five more. The beetles will not want to give them up. You will have to talk them into it."],
    "Rock Beetles crawl about in the hills west and south of Oreham. Their backs are hard, so wait until they have struck, and then hit them from the side.",
    ["Beautiful. Look at it, not a scratch. How did you even. No, don't tell me. I want to find out by myself.",
     "Nine shields. I will put the first one on old Torvald's door. He will say that he doesn't need it, and he will polish it every night."],
    {"mythril_ore": 2, "stoneskin_elixir": 1}, consume=True)

quest("i02_the_closed_mine", "mine_foreman", [
    kill("gallery_beetle", 6, "Clear the beetles from the mine yard"),
    find("lamps", 9200, 2090, "Look into the first gallery", "A Row of Lamps", "Eleven lamps hang inside the entrance, each with a name on a small plate. Nine of them are cold. Two are burning.",
         "They have been filled not long ago. On the ground below them stand two bowls, licked clean, and one very old boot. Somebody down there is still keeping the place in order.")],
    ["Stop there. The mine is closed. I closed it. It was the hardest thing that I ever did, and I once had a tooth pulled by my brother.",
     "It was one night. The beetles came up out of the deep gallery, all at once, as if somebody had pushed them. We ran. The tools are still in there, and the lamps are still on the wall.",
     "Clear the yard for us, so that the men can fetch their tools. And look in at the door. I looked yesterday, and I could swear that two of the lamps were burning."],
    "The Abandoned Mine lies in the mountains north of Oreham. The beetles sit right in front of the entrance.",
    ["Burning. And filled. So I'm not mad, or at least not about that. Who fills a lamp down there?",
     "Two of the names were old Per's and his brother's. They went back in to hold the door. If there is anyone alive in there, then. No. I'll say nothing to the wives until I'm sure."],
    {"mythril_ore": 2, "supreme_health_potion": 4},
    spawns=[foe("rock_beetle", "gallery_beetle", "Gallery Beetle", [42, 43], [8980, 2130, 460, 260], 6, clear=True)])

quest("i03_three_who_did_not_come_home", "oreham_woman", [
    find("first_miner", 9040, 2210, "Follow the tracks from the mine", "A Miner's Pick", "It leans on the rock, as if somebody had only put it down for a moment. The name on the handle is Per. The tracks lead away to the south, and there are three pairs of them."),
    find("second_miner", 9560, 2700, "Look for the second mark", "A Red Scarf", "It is tied to a branch, high up, where a wolf can't reach it. It points to the east. Whoever tied it was in no hurry. There is even a bow in it."),
    find("third_miner", 10480, 2660, "Look for the third mark", "A Fire, Still Warm", "Three men sit around it. They are thin, and very dirty, and one of them holds a shovel like a sword.",
         "\"We held the door,\" he says. \"And then the way back was full of orcs. We have lived on mushrooms and Per's jokes. Is that Hilde's bread I smell? No? A man can hope.\""),
    kill("orc_fighter", 4, "Clear the way home of Orc Fighters")],
    ["Sit down, there is soup. Not on that chair. That one is his.",
     "They closed the mine in one night. Three of them stayed behind to hold the door, so that the others could run. Mine was one. He can't even hold a door open for the cat.",
     "I lay his plate every evening. I know how it looks. But nobody has shown me a grave. So would you look for them? Whatever you find, tell me. All of it."],
    "Start at the Abandoned Mine, north of Oreham. The three men left marks. Their trail goes south-east, towards the land of the orcs.",
    ["I heard him before I saw him. He was complaining about his feet, all the way up the street. I have never heard anything so lovely.",
     "He sat down on his chair, and he looked at the plate, and he said: you kept it warm. I said: no, you fool, I kept it. And then I had to go outside for a while.",
     "They told me something. The orcs didn't come to rob us. They were running. They had their children with them."],
    {"grand_health_potion": 2, "hunters_stew": 3}, {"vitality": 2}, ordered=True)

quest("i04_white_fur", "peak_hunter", [
    kill("mountain_wolf", 9, "Drive back Mountain Wolves"), bring("thick_pelt", 4, "Bring Thick Pelts")],
    ["Quiet. Do you hear that? No. That's what I mean. The birds have stopped.",
     "The wolves of Frostpeak never come down to the houses. They don't like us, we smell of cabbage. Now they are at the doors every night. Wolves only come down when something worse has moved in above them.",
     "Send them back up a little. Nine of them, not more, I need the rest. And bring me four pelts. The winter comes early this year, and Oreham has children."],
    "The Mountain Wolves have come down to the slopes south of Frostpeak and east of Oreham. They circle before they bite, so watch your back.",
    ["Good pelts. Clean work. I'll give two of them to Hilde, and she'll say that she doesn't need them.",
     "I went up to see what had driven them down. There are trolls on the peak, and above them there is something bigger. And from up there I saw smoke in the north, in a straight line. Somebody is burning a road through the hills."],
    {"thick_pelt": 2, "supreme_health_potion": 4}, consume=True)

quest("k04_the_long_gallery", "castle_maid", [
    find("the_painting", 310, 128, "Turn the painting around, after dark", "The Painting",
         "It is heavier than it looks. When it turns, the dust comes down like snow.",
         "A young woman, in a plain blue dress. She does not smile, but one can see that she has just stopped. A crown lies on the table beside her, as if she had forgotten to put it on. She has your eyes.",
         "In her arms she holds a child in a blue blanket. There is a gold thread in the hem of it. You know that blanket. You know every stitch of it.",
         "Below it stands: Queen Elowen, and. The rest has been scratched away.", room="gallery", verb="Turn it", night=True),
    talk("castle_priest", "Ask Father Anselm about the queen's child",
         "Who sent you to ask that? No. Don't tell me. I have waited for that question for twenty years, and I had hoped that I would be dead first.",
         "The queen died in the night of the long snow. In the morning Lord Vane told the king that the child had gone with her. There was a small coffin. I buried it. I said all of the words.",
         "It was too light. God forgive me, I carried it myself, and it weighed nothing at all. I looked at the king's face, and I did not dare to say it. I have not slept well since.")],
    ["Thank heavens. Quickly, in here. I have the key to the long gallery, but only for tonight, while the guards change.",
     "You have to see the painting that hangs with its face to the wall. The king did that himself. He turned it around with his own hands, on the day after the funeral, and he has never been in there since.",
     "I won't tell you what is on it. If I am wrong, then I'm only a silly maid. And if I am right, then you should be alone with it for a moment."],
    "The Long Gallery is on the upper floor of the castle, the first door on the right. Go after dark, turn the painting that hangs with its back to the room, and then ask Father Anselm in the chapel.",
    ["So I was right. You are as white as the wall. Sit down. There, on the step. Nobody will come.",
     "I don't know what it means. A child who is dead, and you, with that face. I only know that my aunt told me about a maid called Mira, who went out for firewood on that night and never came back.",
     "Your mother's name is. No! Don't say it here. Ask her. Go home and ask her, as soon as you can. And until then, please, don't drink anything that you haven't poured yourself."],
    {"heart_of_the_grove": 1, "supreme_mana_potion": 4}, {"magic_attack": 8, "mp": 40}, ordered=True)

quest("i05_drums_at_night", "pass_guard_a", [
    pick("orc_fire", "Fire counted", [(10650, 4380), (11480, 4750), (10560, 4640), (10900, 4600), (11180, 4560), (11280, 4900)], "Count the fires in the Orc Camp, after dark", "Count", night=True),
    kill("orc_fighter", 5, "Defeat Orc Fighters")],
    ["Shh. Listen. Boom, boom. Every night, when the moon is up. I used to like drums.",
     "One fire for ten orcs, that is the rule. I counted from up here, and I stopped at thirty. I would very much like to be wrong. I have never wanted to be wrong so badly.",
     "Creep up to the camp in the dark, and count them from close by. If somebody sees you, then make it five orcs fewer. And come back. That is an order. Well. A request."],
    "The Orc Camp lies in the east of Ironridge, behind a wall of wooden spikes. Go in after dark, and count the six great fires. The orcs are awake.",
    ["Only six great ones? But then. Six fires for so many? They sit close together. Why would they. Oh. They are cold. They don't have enough wood.",
     "There were children at them? So it isn't an army. It is a whole people. Something has chased them out of their mountain. I'll write that down for the captain, and I'll sleep better. A little."],
    {"swift_elixir": 1, "grand_mana_potion": 2})

quest("i06_banner_for_banner", "pass_guard_b", [
    kill("ironridge_captain", 1, "Defeat the Ironridge Captain"),
    find("orc_banner", 10960, 4310, "Take the great banner", "The Orcs' Banner", "Red cloth on a spear, as tall as two men. There is an iron ring sewn on it, with five knots. The cloth has been mended many times, by somebody with small hands.",
         "A dark patch in the corner is older than all the rest of it. It has been cut from a blue cloak. The king's guard wore such cloaks, twenty years ago.")],
    ["They took our banner. I was asleep. There, I have said it. It was my watch, and I had been up for two nights, and I was asleep.",
     "I don't want the old one back. They have cleaned their boots with it, I saw it through the glass. I want theirs. The big one, from the captain's hut.",
     "Their captain is as wide as a door. He's no coward, he always goes first. So look him in the face when you do it. He would do the same."],
    "The Ironridge Captain stands before the great hut in the middle of the Orc Camp. His banner is planted beside him.",
    ["That's it! Look at it! It smells terrible. I'm going to hang it over my bed.",
     "Five knots in a ring? That's odd. My grandmother had that on her door, and she was no orc. She said that it was from the time when they used to come down to trade.",
     "You know what, I think I'll wash it first. And then perhaps I'll give it back. One day. If they ask."],
    {"captains_emblem": 1, "grand_health_potion": 3}, {"attack": 4, "magic_attack": 4}, ordered=True)

quest("i07_knocking_in_the_rock", "oreham_old", [
    find("knock_one", 9160, 2090, "Listen at the mine, after dark", "Knock, Knock, Knock", "Three times. Then it waits. It does not sound angry. It sounds like somebody who has forgotten the key.", night=True),
    find("knock_two", 9480, 2210, "Follow the sound along the rock", "Knock, Knock, Knock", "It is louder here. And it comes from the left now. It has moved. It is following you, on the other side of the stone.", night=True),
    find("knock_three", 8880, 2290, "Knock back", "A Voice in the Stone",
         "You knock three times. For a long while there is nothing. Then somebody says, very deep and very slowly: \"Is. It. Still. Snowing?\"",
         "\"The big one is awake,\" says the voice. \"Somebody woke him, with fire. He has thrown us all out. We are small. We knocked for help. Nobody ever knocks back. Only once, a boy.\"",
         "Something is pushed through a crack in the rock. It is a piece of cheese, as hard as a stone, and very, very old.", night=True, verb="Knock")],
    ["Sit here, on the warm side. Now I'll tell you something, and you won't laugh, or I'll hit you with my stick.",
     "Every night something knocks under the mine. Three times, and then it waits. The young ones think that it's the rock. The rock has no manners. This has manners.",
     "I was seven years old when I knocked back. It said thank you. I ran home, and I never told anybody. I am eighty-one now, and I would like to know if I was rude."],
    "Go to the Abandoned Mine after dark, and listen at the rock. The knocking moves along the wall, first to the right and then far to the left.",
    ["A boy. It remembers me. It has kept the cheese. Seventy-four years.",
     "So it was the troll's own folk, the small ones. And something has woken the old one and driven them out, and the orcs, and the wolves. It all rolls downhill, and we live at the bottom.",
     "Give me my coat. I'm going to go and knock."],
    {"elixir_of_wrath": 1, "mythril_ore": 2}, ordered=True)

quest("k12_the_chief_under_the_ridge", "guild_master", [
    kill("mountain_troll", 3, "Defeat Mountain Trolls"), kill("troll_chief", 1, "Defeat the Ironhide Troll Chief"),
    find("burnt_ring", 11180, 340, "See what woke him", "A Ring of Ash",
         "Behind the chief's sleeping place somebody has drawn a circle on the ground, and burned something in it. The stone has melted.",
         "The chief had slept here since before the mine. This was put under him, like a hot coal under a sleeping dog.",
         "In the ash lies a drop of red sealing wax. There is half a crown on it. It is the seal of the king's own offices.")],
    ["Wolves, beetles, orcs, all of them running downhill. I put pins in the map for each one. They all point at Ironridge Cavern.",
     "We have a page about what lives there. The Ironhide Troll Chief. Every hunter who wrote on it has a different hand, and each of them wrote on it only once.",
     "I'm not proud to ask it. But the mountain will not be quiet until he is. And have a look around afterwards. Things that old don't wake up for nothing."],
    "Ironridge Cavern lies in the far north-east, high above the Orc Camp. Trolls stand on the way up. The chief is slow, but the ground breaks where he strikes, so keep moving.",
    ["You stood on his head? I'll have to add a page.",
     "The seal of the king's offices. In a troll's bed. That goes into the box, with the letter. Somebody made the whole mountain run. And do you know who has bought half of it since then, for next to nothing? The crown. That is, the man who signs for the crown.",
     "Go back to the castle, and let yourself be thanked. Smile, and eat, and say nothing. And be careful. I think that he knows how much you know."],
    {"frostpeak_boots": 1, "grand_health_potion": 3}, {"defense": 8, "hp": 60}, ordered=True)

# ================================================================ SHADOWFEN, 50 to 60
quest("k05_the_cell_below", "advisor", [
    talk("prisoner_knight", "Talk to the old man in the cell",
         "Come into the light. Oh. Oh, forgive me. An old man should not weep in front of strangers. But you are not a stranger. You have her eyes.",
         "Ser Aldwin Thorne, of the queen's guard. There were five of us. We brought somebody out of this castle once, in the snow, no bigger than a loaf of bread. I held the gate. They have kept me here ever since, and asked me one single question. I never answered it.",
         "I will not say it now either, not in this house. Ask the one who carried you. Go home and ask her. But first you must get out, before the sun is up. He will not come to talk. Ask the girl in the other cell. She can open anything."),
    talk("prisoner_thief", "Ask the thief about the lock",
         "Finally! I've been listening to you two through the wall, and I've cried on my last clean sleeve. Wren. I steal things. Hold my candle.",
         "This is a Harrow lock. Four pins, and one of them lies. Click. There. I could have gone a week ago, but the old man tells stories at night, and he hadn't finished yours.",
         "Your things are in the guards' room, up the stairs and across the hall. They are playing cards in there, or sleeping. I'll take the old man out by the drain. We'll meet at the Goose. And hey. I looked into the treasury, before they got me. There is no first crown in there. They're guarding a cushion."),
    find("your_things", 224, 250, "Fetch your things from the guards' room", "Your Things", "Your bag lies on the table, between the cards. They have searched it, and put it all back badly. The guild badge is there, and the letter, and the potions.",
         "Beside it lies a note, in a very neat hand. \"The guest from Ashbrook left the city at midnight, and was not seen again. Enter it in the book for tomorrow.\" The captain of the guard has written one word under it. The word is: No.", room="barracks")],
    ["There you are, the pride of the kingdom! The trolls, the bandits, the harvest. One hardly knows how to thank you. So I thought, let us do it simply. A glass of wine. Between friends.",
     "It is from the queen's own cellar. Nobody has opened a bottle of it for twenty years. I thought that you, of all people, ought to taste it.",
     "To Ashbrook. And to mothers. Do drink up. It would be such a pity to waste it."],
    "Ser Aldwin and Wren sit in the cells on both sides of you. When the lock is open, go up into the great hallway. The guards' room is the second door on the left. Then leave the castle, and go to the Gilded Goose.",
    ["Get in, and shut the door! They came through my cellar, an old man and a girl, dripping all over the hams. He won't let go of my hand. He says that it's the first warm one in twenty years.",
     "The captain was here too. She drank a beer, and she looked at the ceiling, and she said very loudly that she had seen nobody. I like her better every day.",
     "They can stay as long as they like. You had better go home for a while, dear. The old man says that there's a question you have to ask."],
    {"trollhide_gloves": 1, "prison_key": 1, "grand_mana_potion": 3}, {"hp": 60, "vitality": 3}, ordered=True, ender="tavern_keeper",
    begin=[dict(title="The Queen's Wine", text="It tastes of cherries, and of dust, and of something else. Lord Vane has not touched his own glass. He watches you as one watches a clock. Then the candles go out, one after the other. Or perhaps it is only your eyes."),
           dict(title="Below", text="Stone. Straw. Water dripping somewhere. You lie on the floor under the castle, and it is night. On both sides of you there are bars, and behind the bars somebody is breathing.")],
    start_in=dict(room="cells", at=[224, 200], until=1))

quest("s01_black_water", "fen_witch", [
    pick("swamp_flower", "Swamp Flower", [(5990, 6900), (6090, 7060), (5880, 7110), (6460, 7120), (6180, 7180)], "Pick Swamp Flowers in the Poisoned Marsh", "Pick", PROPS % "swamp_flower", 24),
    bring("leech_extract", 4, "Bring Leech Extract")],
    ["Don't drink that! There. That is how it starts. People drink the black water, and in the morning they don't know where they left their children.",
     "It isn't poison. It's homesick. It forgets, and so it makes others forget. But I can make a tea that helps. Swamp flowers, five of them, with the roots. And what the leeches carry in their teeth.",
     "And a joke that I haven't heard before. That's not for the tea. I just live here all alone."],
    "Swamp Flowers grow in the Poisoned Marsh, around the witch's hut. The leeches lie in the water beside the path, and they jump.",
    ["Good, good, in the pot with it. And the joke? \"How do you know that a troll has been in your kitchen? The kitchen is gone.\" Hm! Hm, hm. I'm not laughing. It's the steam.",
     "Take a cup yourself. Then you'll remember something nice from long ago. What is it? A song? Yes. Somebody carried you, and sang. I thought so."],
    {"fen_soup": 3, "antidote": 3}, {"magic_defense": 4}, consume=True)

quest("s02_mungos_last_net", "fen_fisher", [
    kill("cursed_crow", 9, "Drive off Cursed Crows"),
    find("the_boat", 5090, 7930, "Find Mungo's boat", "A Small Green Boat", "It lies half in the reeds, with a hole in its side. The crows have made nests in it.",
         "The net is under the seat, folded as carefully as a wedding dress. A line of blue thread runs through it, all the way around. In one corner somebody has knotted two letters: M and T.")],
    ["Sixty years on this water, and then the crows took my boat. They sat down on it, a hundred of them, and they looked at me. So I got out and walked. I can't swim, you know. Nobody asks.",
     "The boat is old, let it lie. It's what is in it that I want. A net. My Tilda made it.",
     "I have never caught much with it. That was never what it was for."],
    "The boat lies in the reeds between the Forgotten Cemetery and Mungo's hut. The Cursed Crows sit all around it.",
    ["There. There it is. She sang when she made it, and she counted the knots out loud, and she always lost count at two hundred.",
     "You asked if I saw anything, in the winter of the long snow. I did. I rowed a woman over, with a child in her arms. Four soldiers stood in the water behind her, up to their belts, and they didn't come along. They turned around, so that she would have time. I never told that to anybody. Nobody asks."],
    {"grand_health_potion": 3, "fen_soup": 2}, ordered=False)

quest("s03_the_graves_are_open", "fen_gravekeeper", [
    kill("skeleton_warrior", 10, "Lay Skeleton Warriors to rest"), bring("bone_fragment", 5, "Bring Bone Fragments")],
    ["Good evening. You always have to say it first. If you say it first, then most of them lie down again by themselves.",
     "But not since last month. They have got up, the whole lower field. I know every one of them by name, and they walk right past me. That hurts, you know. After forty years.",
     "Would you put them back to rest? Politely, please. And bring me the bones that come off. I'll find out whose they are. I'm good at that."],
    "The Forgotten Cemetery lies in the west of Shadowfen. The Skeleton Warriors walk between the graves and in front of the cemetery gate.",
    ["This is the old baker. And that is Joss's thumb, he always had it on the wrong side of things. Thank you. I'll put them back where they belong.",
     "They weren't angry, were they? I thought so. They were looking for somebody. The dead don't get up because they are wicked. They get up because somebody owes them something."],
    {"grand_mana_potion": 3, "bone_fragment": 2}, consume=True)

quest("s04_names_on_the_stones", "fen_gravekeeper", [
    find("stone_one", 4440, 7560, "Read the first stone, after dark", "Ser Berrick Holt", "Queen's Guard. He sang badly, and he knew it. Fell in the winter of the long snow.", night=True),
    find("stone_two", 4500, 7670, "Read the second stone", "Joss Arden", "Queen's Guard. Nineteen years old. He told his mother that he would be back for the soup. Fell in the winter of the long snow.", night=True),
    find("stone_three", 4390, 7700, "Read the third stone", "Dame Merrin Rook", "Queen's Guard. She held the ford alone, until it was dark. Fell in the winter of the long snow.", night=True),
    find("stone_four", 4870, 7500, "Read the fourth stone", "Captain Brenna Marsh", "Queen's Guard. She wore the red cloak that the queen gave her. Fell in the winter of the long snow.",
         "The earth in front of this stone has never been touched. Somebody has put a lamp on it, and it burns. There is nobody in this grave.", night=True)],
    ["You are here late. Good. There are four stones that one can only read by lantern light. By day they look empty. I think that the mason was afraid.",
     "Somebody paid him to write nothing at all. He took the money, he had children. And then he wrote it anyway, so finely that one can only see it from the side, at night.",
     "Read them for me, and remember the names. My eyes are too old, and somebody ought to know them who is still going to live for a while."],
    "The four stones stand in the Forgotten Cemetery, three of them in the west and one in the east. You can only read them after dark.",
    ["Berrick, Joss, Merrin, Brenna. Say them once more. Yes. So.",
     "The fourth grave is empty, you say. Then she is still out there. I have seen a red cloak in the fog, over by the sanctuary. I thought that it was the evening. One tells oneself such things.",
     "The old knight in the city should hear this. He was the fifth."],
    {"scholars_elixir": 1, "grand_mana_potion": 2}, {"magic_attack": 4})

quest("k06_the_unwritten_name", "mother", [
    find("queens_letter", 1436, 2272, "Lift the stone before your mother's door", "The Queen's Letter",
         "It is wrapped in oiled cloth, and as small as a hand. The ink has run a little, as if it had been written very fast.",
         "\"My dear one. If you read this, then Mira has kept her word, as she always does. I am ill, and it did not come by itself. I do not know whom to trust in this house, except for your father, and he trusts everybody.",
         "Do not hate him. He will have been told a lie, and he will have believed it, because it hurt. Be kind, and be stubborn. Wear the crown lightly, if you must. And laugh too loudly. He does. I have always loved it.\"", map="greenfield", verb="Lift it"),
    talk("villager_1", "Show Wenna the hem of your cloak",
         "Turn it up. Let me see. Yes. That is royal thread. There was one single spool of it in the whole kingdom, and it was made for one single blanket.",
         "I knew it the day that your mother came in to have the blanket hidden. A maid's hands, and a queen's hem. I am a weaver, love. I see the back of things. I never said a word, and I nearly burst."),
    talk("elder", "Ask Elder Osric about the village book",
         "I have been waiting for you with the book open. Look here. That winter, on that day. \"A woman came in from the snow, with a child.\" And then there is an empty line.",
         "Your mother asked me not to write your name. She said that somebody was looking for it. So I left the place free. Twenty years, and I have looked at that empty line every spring.",
         "Here is the pen. No, not I. It is your name. You write it.")],
    ["You turned the painting around. I can see it. You came in through the door, and you looked at my hands.",
     "I was the queen's maid. Her name was Elowen, and she was twenty-six, and she was my friend. She got ill in that winter, and she knew who had made her ill, and nobody would have believed her. On the last night she put you into my arms. You did not cry. You looked at me as if I owed you an answer.",
     "So now I'll tell you the rest. King Edric is your father. Everything that I ever told you about him is true. I only changed his name. But go and lift the stone before the door first. She wrote to you. I have walked over that letter every day for twenty years."],
    "Your mother's house is in the west of Ashbrook. The stone lies right in front of her door. Then talk to Wenna and to Elder Osric. They are all in the village.",
    ["Come here. Sit down. Yes, I know that you are too big for it. Sit.",
     "The name that you have is the one that she gave you. I never changed it. I only never let anybody write it down. And then the king's letter came, and there it stood, in his own hand. I sat on the floor of the kitchen. There was one other person in the whole world who knew that name.",
     "So he has guessed it. He heard your name, and he hoped, and he was too afraid to ask. That is so like him. But Lord Vane has read the letter too.",
     "You are the queen's child, and the king's. And you are mine. I carried you for eleven days through the snow. I don't care what they put on your head."],
    {"fenlight_ring": 1, "queens_portrait": 1, "phoenix_feather": 1}, {"magic_attack": 10, "attack": 10, "mp": 60}, ordered=True,
    scene=dict(title="The Unwritten Name", pages=[dict(title="The Night of the Long Snow", text="The queen is dying, and she is quite calm. She wraps the child in a blue blanket. \"Not to the king,\" she says. \"Vane stands at his door.\" Five of her guard are waiting in the kitchen, with snow on their boots already."),
           dict(title="Eleven Days", text="One of them holds the gate. Four of them stand in black water, and turn around. And a maid called Mira, who has never been farther than the market, walks west through the snow, and sings, so that the child will not hear the dogs."),
           dict(title="The Empty Line", text="In a village that nobody has ever heard of, an old man opens a door. He writes one line into a book, and leaves a place free. Tonight there is a name in it.")]))

quest("s05_a_book_under_water", "fen_scholar", [
    pick("temple_page", "Page from the old book", [(6820, 7240), (6700, 7330), (7090, 7300), (7180, 7400), (6880, 7420)], "Gather the pages in the Ruined Temple", "Pick up", "res://assets/ui/icons/item/the_last_page.png", 20),
    kill("cursed_guardian", 1, "Defeat the Cursed Guardian")],
    ["Careful! You are standing on a chapter. Leopold Finch, scholar. I had a tent, and a table, and an assistant. The swamp has them now. Not the assistant. He just left.",
     "This temple kept the oldest books in the kingdom. One page in one of them tells how the first crown was given, and by whom. It has been cut out of every other copy. Every single one. I have checked four hundred.",
     "The pages are floating about in there. I would get them myself, but there's a statue inside that has rather strong feelings about readers."],
    "The Ruined Temple stands in the east of Shadowfen. The pages lie on the steps and in the forecourt. The Cursed Guardian stands to the south of it.",
    ["Give, give, give. Yes. Yes! Listen. \"And in the fifth year they gave the ring to the woman who had carried the most water. And she said, it is too heavy for me alone.\"",
     "Do you see it? It says \"gave\". The crown wasn't won, and it wasn't inherited. It was given. And it went from one to the next. Somebody has gone to very great trouble so that nobody should read that word."],
    {"scholars_elixir": 2, "ancient_seal": 1}, {"magic_attack": 4})

quest("s06_knives_without_hands", "fen_guard_a", [
    kill("shadow_assassin", 6, "Defeat Shadow Assassins"),
    find("hideout_table", 4190, 8640, "Search the Shadow Hideout", "A Table in the Dark", "Seven knives lie on it in a row, all of them clean. Beside them stands a bag of new silver coins.",
         "There is a drawing too, made by a good hand. It shows a face. It is yours. Under it stands: \"Not in the city. It must look like the swamp.\"")],
    ["Stay behind the white posts. No, further. Good. Rhosyn, Fen Watch. We watch the fen. It mostly watches back.",
     "We have lost two people, and it wasn't the dead who did it. The dead are loud. These wear black, and they leave no tracks, and they are paid. I found a purse. The coins were as bright as mirrors.",
     "They have a hideout somewhere in the south-west, among the trees. Find it before they find you. I'm fairly sure that they are looking."],
    "The Shadow Hideout lies in the far south-west of Shadowfen. The assassins vanish, and then they stand behind you, so do not stand still.",
    ["Your own face, on their table. That would spoil my appetite. And you walked in there and took it off them. Remind me not to play cards with you.",
     "The coins are the same as the ones that the Bandit Captain had? Then somebody has a very long arm, and a very full purse. Take this along to your guild master. I don't want it in my hut."],
    {"quicksilver_elixir": 1, "grand_health_potion": 3}, {"agility": 2})

quest("s07_the_light_that_walks", "fen_guard_b", [
    find("light_one", 5660, 6620, "Follow the light through the fog, after dark", "The Light", "It hangs over the path, as high as a hand would hold it. When you come closer, it goes on. It waits for you at the next bend.", night=True),
    find("light_two", 6120, 6780, "Follow it past the marsh", "The Light", "It stops where the ground is firm, and it goes around where it is not. It isn't leading people astray. It is showing the way. They only never dared to follow it to the end.", night=True),
    find("light_three", 6720, 7000, "Follow it to the temple", "The Light", "Before the temple it stands still. Somebody large is there, made of stone, with folded hands. The light goes up to it and settles in its palms, like a bird.",
         "Then it looks at you. It isn't a lamp. It is the last one who prayed here, and she has been showing people the way home for four hundred years. She says one word, and it sounds like \"finally\".", night=True)],
    ["Do you see it? There, behind the third post. Now it is gone. Ceridwen, Fen Watch. I hate this place, and I can't leave it. I have written that home as well.",
     "A light walks through the fog at night. People follow it, and they don't come back. That's what they say. I have the names here. But I have looked into it, and nobody has ever found one of them dead.",
     "I want to know where it goes. I tried it twice, and I turned around twice. Would you go on to the end?"],
    "The light begins on the path south of the watch post, after dark. It goes past the Poisoned Marsh and on to the Ruined Temple.",
    ["It shows people the way out? But then. Then they didn't come back because they went home! They just went home! Eleven people, and nobody thought of writing to us!",
     "I'm laughing. I haven't done that here before. It echoes rather badly."],
    {"scholars_elixir": 1, "grand_mana_potion": 3}, ordered=True)

quest("k13_what_the_swamp_kept", "prisoner_knight", [
    kill("undead_knight", 5, "Defeat Undead Knights"), kill("swamp_wraith", 1, "Free the Swamp Wraith"),
    find("red_cloak", 6500, 8650, "Pick up what is left in the ring of stones", "A Red Cloak", "It lies in the middle of the ring, dry and warm, as if somebody had just taken it off. The edge is gold.",
         "For a moment a woman stands there, in the armour of the queen's guard. She looks at your face for a long time. Then she lifts her hand to her forehead, as soldiers do.",
         "\"The child is through,\" says Captain Brenna. \"I can go off duty.\" And then there is only fog, and it is getting lighter.")],
    ["The keeper of this house has the best beer that I ever drank. It may be the first one, too, I have forgotten. Sit with me. I have to ask you something, and I am ashamed of it.",
     "There were five of us. Berrick, Joss, Merrin, Brenna and I. They went on into the swamp with Mira, and I stayed at the gate. Three of them have a grave. Brenna has none.",
     "Something walks at Wraith Sanctuary, in a red cloak with a gold edge. The queen gave her that cloak. I went there when you got me out. I saw it from far away, and I could not go any nearer. She was my captain. Please. Do what I could not."],
    "Wraith Sanctuary is a ring of stones in the far south of Shadowfen. Undead Knights stand around it. The Wraith floats out of reach and comes back, so wait for her.",
    ["That is it. That is hers. She would have shouted at me for crying on it.",
     "\"The child is through.\" She stood in that water for twenty years, because nobody had told her. And you told her. You only had to stand there.",
     "I am an old man, and I have no lord any more. But I have one oath left, and it was made to you, when you were as long as my arm. If you go on, I'll come along. Slowly. With a stick."],
    {"wraith_essence": 2, "phoenix_feather": 1, "grand_mana_potion": 4}, {"magic_attack": 10, "magic_defense": 8}, ordered=True)

# ================================================================ THE SCORCHLANDS, 60 to 70
quest("a01_water_for_the_ash_camp", "ash_guard_a", [
    pick("water_jar", "Jar of Water", [(4968, 3500), (5162, 5990), (6118, 5960), (6930, 5130)], "Fill a jar at each of the four wells around Valedorn", "Draw water"),
    kill("ember_slime", 8, "Defeat the Ember Slimes that drink the wells dry")],
    ["Water? No, I'm fine. Give it to him. No, really, I drink last. I always do. I'm not thirsty.",
     "Our wells are empty. The slimes sit in them, glowing, and they drink until there's only steam. Forty people, and two barrels left.",
     "There are four wells around the city, one on each side. If you could fill a jar at each of them. I'd go myself, but then nobody would be standing here."],
    "The four wells stand outside the walls of Valedorn: one north of it, one east of it and two in the south. The Ember Slimes sit in the valleys on both sides of the camp.",
    ["Four full jars. Line up! Cups! No pushing! The little one first. Then the cook. Then.",
     "What is that? For me? But I. Fine. Fine, I'm drinking. Is everybody looking? Oh. Oh, that is good. I had forgotten that it tastes of something."],
    {"ember_skewer": 3, "grand_health_potion": 3}, {"vitality": 2})

quest("a02_steel_from_the_fire", "ash_smith", [
    pick("hot_iron", "Piece of hot iron", [(4250, 2230), (4420, 2310), (4600, 2220), (4140, 2360), (4510, 2400)], "Break hot iron out of the Fire Caverns", "Break off", PROPS % "ore_mythril", 24),
    bring("ember_core", 4, "Bring Ember Cores")],
    ["WHAT? Oh. HELLO! You have to speak up, it's the hammer. Corwin! Slag! Smith!",
     "Ordinary steel is only TIRED IRON! It has cooled down and it has given up! In the Fire Caverns there's iron that has never been cold. I want some. Five pieces. While they're still awake!",
     "And four of those hearts from the slimes. They keep it warm on the way. Don't put them in your pocket. The last one put them in his pocket. HE'S FINE! He walks a bit oddly."],
    "The Fire Caverns are in the west of the Scorchlands. The iron glows in the rock there. The slimes carry Ember Cores.",
    ["LOOK at that! It's still humming! Do you hear it? No? I don't either! I feel it in my teeth!",
     "I'll make spear points. Forty of them. My colleague in the city would say that it can't be done. Halvard! Hah! Greet him from me. Tell him that I'm RIGHT!"],
    {"lava_stone": 2, "elixir_of_wrath": 1}, consume=True)

quest("a03_burning_paws", "ash_guard_b", [
    kill("fire_wolf", 9, "Defeat Fire Wolves"), kill("old_cinder", 1, "Defeat Old Cinder, who leads them")],
    ["That one is Sparky. The one with the torn ear is Duchess. And that is Old Cinder, right at the back. She's the one who thinks.",
     "They run a ring around us every evening, and every evening it's a bit smaller. I've measured it. On Thursday they will be in the kitchen.",
     "I gave them names. It makes it harder, but it seems only fair. If you break the ring, then start with the others. Cinder won't run until she has seen all of it."],
    "The Fire Wolves run north of the camp and west of it, by the Fire Caverns. Old Cinder leads them. She is larger than the others, and she waits on the old road to the north-west.",
    ["All of them? Duchess too? Hm. Well. It had to be.",
     "I went out this morning to look, and there was a small one sitting by the fence. It isn't even hot yet, only warm. I've called it Biscuit. Don't tell the captain."],
    {"flame_pelt": 2, "ember_skewer": 2},
    spawns=[foe("fire_wolf", "old_cinder", "Old Cinder", [63, 63], [5950, 1880, 460, 260], 1, scale=1.35, unique=True)])

quest("a04_the_men_who_stayed", "ash_captain", [
    kill("ashen_bandit", 7, "Defeat Ashen Bandits"), bring("ashen_mask", 4, "Bring Ashen Masks"),
    find("half_coin", 7300, 2270, "Search the Ruined Fortress", "Half a Coin", "It hangs on a nail, over a camp bed that has been made very neatly. Under it lies an order, with the seal of the king's offices.",
         "\"The garrison will hold the fortress until it is relieved.\" It is ten years old. Nobody ever came to relieve them. Somebody has written on the back: \"The mountain at least answers when one prays to it.\"")],
    ["Close the flap, the ash gets in. Brandt, I command this camp. Somebody has to.",
     "The men up there with the masks were my regiment. We shared tents. Their captain and I broke a coin in two once, for luck. Then I was called back, and he was told to stay. I have the other half here.",
     "I have to fight them, and I don't know why. Go to the Ruined Fortress. Find out who told them to stay."],
    "The Ruined Fortress lies in the east of the Scorchlands. The Ashen Bandits hold it, and they have more camps to the north.",
    ["\"Until it is relieved.\" I asked, you know. I asked every spring. I was told that they had all gone home.",
     "This isn't the king's hand. He writes like a hen. This is lovely writing. Somebody left two hundred men on a burning hill, so that nobody would be there to ask who had lit it.",
     "The two halves fit. Look. After ten years. Put them in the guild's box, with the rest of it."],
    {"ashen_mask": 1, "grand_health_potion": 4}, {"defense": 4}, consume=True)

quest("a05_a_fire_that_is_not_red", "ash_wanderer", [
    find("blue_fire", 4620, 1560, "Warm your hands on the blue fire, after dark", "A Blue Fire",
         "It makes no sound, and it burns on bare stone. It isn't hot. It is as warm as a kitchen.",
         "In the flames a young man in the king's armour stands before a village. He holds a torch, and an order. He looks at the houses for a very long time. There is a crown on the seal, and it is hundreds of years old.",
         "Then the fire remembers you. A child in a blue blanket, on somebody's arm. Somebody is singing. The young man looks up, as if he could hear it too, and he lets the torch sink. Only for a moment.", night=True, verb="Warm your hands"),
    talk("ash_wanderer", "Tell the Wanderer what you saw",
         "So it has shown you. It doesn't show that to many. Most people see their dinner.",
         "I was there. I was the one who brought the order. A young rider, very proud of his horse. I gave it to the captain, and he read it, and he looked at me. I said: it's the king's will. That's all I ever said to him.",
         "I have walked around this mountain ever since. I don't know how long. It is a warm place. One could call it a punishment, if there were anybody here to give it.")],
    ["You have cold hands. In a place like this. That's a gift.",
     "Somewhere up there a blue fire burns, but only at night. I have seen it four times. It is not from below. It is from before.",
     "It remembers people. Sit down by it for a while. And then come back, and tell me if I am in it."],
    "The blue fire burns in the hills in the west of the Scorchlands, north of the Fire Caverns. You can only see it after dark.",
    ["He let the torch sink? Even if it was only for a moment? You're sure?",
     "Then he's still in there. Under all that iron. You will have to go up to him, I think. When you do, don't call him tyrant. He was called Corbin. He had a little sister."],
    {"flame_crystal": 1, "ironblood_elixir": 1, "grand_mana_potion": 3}, ordered=True)

quest("k07_five_banners", "prisoner_knight", [
    talk("fields_farmer", "Ask Oswin Barley, of the Royal Fields",
         "You want what? A piece of cloth? With our sign on it? For somebody who might be king or queen?",
         "I'll tell you what I know. A crown never came to say thank you. You did. And you ate three pieces of cake. Here, take my good scarf. It has wheat on it, my wife sewed that."),
    talk("oreham_old", "Ask Grandfather Torvald, of Ironridge",
         "I don't trust crowns. A crown told us that cheese was a waste of money. Look where that got us.",
         "But you went and listened at the rock, at night, because an old man asked you to. No king has ever done that. So take this. It's from the first shift. There's a lamp on it."),
    talk("fen_witch", "Ask Old Nan Tarn, of Shadowfen",
         "A crown was never good for the swamp. The last one drowned a temple, because it didn't like the seats.",
         "But somebody told Brenna that she could go home. The water is clearer since then, did you see that? You can see your feet. Here, a ribbon. It was white once. It means: safe path."),
    talk("ash_captain", "Ask Captain Brandt, of the Scorchlands",
         "My men stand in line when you come. I never ordered that. They even wash.",
         "They would follow you up that mountain. I want you to know that before you ask them. Take the flag of the old regiment. It is burnt at one corner. So are we."),
    talk("crown_scholar", "Ask Dame Ysolde, of the Crownlands",
         "Five banners. Do you know that this is how it was done, in the beginning? Somebody walked from land to land, and asked. Nobody has asked since.",
         "Nobody lives here any more but me, and one sentry, and a voice. So I'll have to speak for all of them. Here. It was the cloth on the round table. Bring it back clean.")],
    ["I have been thinking, and at my age that takes a while. You know your name now. But a name alone is worth nothing. Vane has a name too, and a very old one.",
     "If you walk into that throne room and say that you are the heir, then it is your word against his. But if five lands stand behind you, then it is a different room.",
     "Go to them, and ask. Don't promise them anything. Each has its own trouble, and each has a good reason not to trust a crown. Bring me five pieces of cloth, and my old hands will sew them together. Nobody in the guard could sew like I did."],
    "Oswin is at Golden Acres, Torvald in Oreham, Old Nan at her hut in Shadowfen, Captain Brandt in the Ash Camp, and Dame Ysolde in the ruins in the south-east. A Scroll of Return does not help here, it leads home.",
    ["Wheat, a lamp, a white ribbon, a burnt flag, and a tablecloth. That is the best banner that I ever saw. It looks terrible.",
     "They didn't give you this because of your mother. Either of them. You carried their water, and you found their husbands, and you ate their cake. Remember that, when somebody tells you that it is in your blood.",
     "There is one thing left in the north. Captain Brandt will know. The mountain is waking up, and it is coming this way."],
    {"emberheart_amulet": 1, "royal_health_potion": 2}, {"hp": 80, "magic_defense": 8, "defense": 8})

quest("a06_the_heart_of_a_golem", "master_smith", [
    kill("lava_golem", 4, "Defeat Lava Golems"), bring("lava_stone", 3, "Bring Lava Stones")],
    ["Feel that. Go on, put your hand on it. That is the Great Forge, and it's cold. My grandfather lit it. It has never been cold. I don't know where to look.",
     "Wood won't do it, and coal won't do it. It wants a heart that was alive. The golems up in the Scorchlands have one, black as glass and hot as sin.",
     "Three stones, and quickly, before they cool down. I have the tongs ready. They're as long as a bed. And if you meet a deaf fool called Corwin up there, then don't tell him that it went out."],
    "The Lava Golems stand in the north and the east of the Scorchlands. They are slow, and they leave fire behind them. Do not follow them into it.",
    ["Stand back. Further. In with it, and. HA! Look at that! It's singing! That's an A! Grandfather always said that it was an A!",
     "He knew it already? Corwin? He sent you to tell me that he's right? He was my best pupil, you know. I shouted at him for eleven years. That's why he can't hear. Here, take this, and tell him. Tell him that he was right."],
    {"mythril_ore": 3, "royal_health_potion": 1, "stoneskin_elixir": 1}, {"attack": 4, "magic_attack": 4}, consume=True)

quest("a07_the_battlefield_wakes", "ash_captain", [
    kill("battle_ghost", 10, "Hold the hill against the Fallen Soldiers, after dark", night=True), kill("flame_demon", 1, "Defeat the Flame Demon")],
    ["Tonight is the night. The men have already moved their beds. Once a year the old battle is fought again, over there on the hill, by the ones who lost it.",
     "Two armies stood there. Then somebody opened a door that should have stayed shut, and the Flame Demon came through it, and burned them both in one hour. It has never understood why they stopped.",
     "If nobody holds the hill, then they march down here. They don't mean any harm. They are only looking for their camp, and this is it. Hold it until they're tired. And shut that door, if you can."],
    "The Demon Battlefield lies north of the camp, below the great gate of fire. The Fallen Soldiers rise after dark. The Flame Demon stands before the gate.",
    ["It's quiet. I have been here for eleven years, and I have never heard that. You can hear the camp fire. It crackles. I didn't know that ours did that.",
     "They saluted, did they? Both sides? Then somebody should have told them long ago. Good. Good. I'm going to bed. In my own tent. I may even take my boots off."],
    {"demon_core": 1, "royal_mana_potion": 2, "elixir_of_wrath": 1},
    spawns=[foe("undead_knight", "battle_ghost", "Fallen Soldier", [66, 67], [6020, 1280, 640, 260], 10, night=True, tint=[1.15, 0.85, 0.7])])

quest("k14_the_tyrants_throne", "ash_captain", [
    kill("infernal_knight", 4, "Defeat Infernal Knights"), kill("flame_tyrant", 1, "End the Flame Tyrant"),
    find("summoning_table", 5500, 470, "Look at what lies before the throne", "Before the Throne",
         "The armour is empty now. For a moment a young man sat in it. He looked at his hands, and he said: \"Is it out?\" And then he was gone.",
         "At the foot of the throne stands a small folding table, such as gentlemen take along on journeys. On it there are a pen, an inkwell, and a circle drawn on fine paper.",
         "\"Come down when I call,\" it says. \"Begin with the north gate. Spare the east wing, I have my rooms there.\" A ring with a seal lies on it, so that the wind won't take the page. The name on the ring is Vane.")],
    ["Every evening we put in a stake where the fire stands. Every morning it's black. Here are the numbers. In nineteen days it will be at the north gate.",
     "It isn't a wild fire. It has a king of its own, up on that mountain. The Flame Tyrant. He was asleep for four hundred years. Somebody went up there and called him, by name.",
     "I can hold the camp for as long as you need. I can't take my men up there. I would, and they would, and not one of them would come back. But you. I've seen you eat with trolls' blood in your hair."],
    "The Flame Tyrant's Throne stands at the top of the Scorchlands, behind the Infernal Knights. He calls fire down on the place where you stand, so do not stand anywhere for long.",
    ["The stake was still white this morning. I took it to show the men. We've planted it in front of the kitchen.",
     "A folding table. He sat up there, with a pen, and he ordered a fire like other people order curtains. And spared his own rooms! I've met many bad men. Most of them at least got their hands dirty.",
     "That ring is the proof. The letter, the wax, the order, and now a name. But he won't fall over a ring. He'll say that it was stolen. You need the one thing that he can't talk away. The old knight says that it lies in the south, behind a purple gate."],
    {"hands_of_the_maker": 1, "royal_health_potion": 2, "royal_mana_potion": 2}, {"magic_attack": 12, "attack": 12, "hp": 80}, ordered=True)

# ================================================================ THE FORGOTTEN CROWNLANDS, 70 to 80
quest("c01_the_last_sentrys_watch", "crown_guard", [
    kill("night_marcher", 8, "Keep the watch at the old gate, after dark", night=True),
    talk("crown_guard", "Report to the Last Sentry",
         "Eight of them? And you didn't leave your post? Not even once? Not even when it rained?",
         "I slept. I had forgotten how that goes. One closes one's eyes, and then one has been somewhere. I dreamed of what I am guarding. It was a table, and it was round, and there was a place free at it.")],
    ["Halt. Who goes there? No, don't answer. I only like to say it.",
     "I guard this gate. I have done it since before the city was built. I have forgotten what is behind it. I only know that somebody asked me: will you? And I said yes.",
     "I am tired. I have never said that before. Would you stand here for one night? You need not do anything. Only what comes along the road at night must not go through."],
    "The Last Sentry stands at the old gate in the north of the Crownlands. Corrupted Knights march along the road after dark. Beat them, and then report to him.",
    ["Your watch is over. Thank you. That is what one says. Nobody ever said it to me, so I wasn't sure.",
     "I think that I know now what I am waiting for. I'm not guarding a gate. I'm keeping it open."],
    {"ancient_shard": 2, "royal_health_potion": 2}, {"defense": 4, "vitality": 2}, ordered=True,
    spawns=[foe("corrupted_knight", "night_marcher", "Night Marcher", [70, 71], [9560, 6780, 560, 240], 8, night=True, tint=[0.7, 0.72, 0.95])])

quest("c02_what_the_statues_guard", "crown_scholar", [
    kill("ancient_guardian", 4, "Wake and defeat Ancient Guardians"),
    pick("rubbing", "Rubbing", [(8968, 6390), (9301, 6380), (9726, 6910), (10016, 7110), (9926, 7950)], "Rub the signs off the five old arches", "Rub", "", 0)],
    ["Twenty years I have walked past those guardians. I have bowed, I have shouted, I have read poems to them. Not a blink. I try not to take it to heart.",
     "And then you come over the hill, and one of them turns its head. I saw it! It creaked! They only wake for somebody they think worthy. Or for somebody they don't. I should like to know which.",
     "Fight them, if they wish it. And on five of the old arches there are signs. Here is paper, and coal. Put the one on the other, and rub. You have done that as a child, surely."],
    "The Ancient Guardians stand in the north-west and the east of the Crownlands. The five arches lie along the old road between them.",
    ["Let me put them side by side. A wheat ear, a hammer, a reed, a flame. And this one. An open hand. That is us. That was us, the people here.",
     "Then they weren't guarding the king at all. They were guarding the ring. They test whoever comes, and then they let them through. And you beat them, and they bowed? They never bowed to me. I'm not hurt. I'm making a note of it."],
    {"ancient_shard": 2, "scholars_elixir": 2}, {"magic_attack": 6})

quest("k15_the_purple_gate", "prisoner_knight", [
    find("purple_gate", 11070, 7290, "Stand before the Purple Gate", "The Purple Gate",
         "The light stands in the doorway like water. It hums. Ser Aldwin has gone back three steps, and he holds his lantern high, and he says nothing.",
         "You put out your hand. It is cold, and then it isn't. The light looks for something in you, and finds it, and draws back like a curtain.",
         "But it doesn't close again behind you. Aldwin sees it too. \"It should shut,\" he says. \"It opens for one family, and it shuts behind them.\" It stays open. As if it had only waited for somebody who would not mind.", verb="Reach out"),
    kill("corrupted_knight", 8, "Free the castle from Corrupted Knights"),
    talk("crown_ghost", "Speak to the voice in the ruins",
         "Somebody has opened a window. I can feel it. Who are you? No. Wait. Don't tell me, or he'll take it away.",
         "He is below. The first one who kept it. He took the ring off the table, and he made it into a crown, and he took all of our names, so that only his was left. Then he went down there with it, so that nobody could ask for it back.",
         "He's still wearing it. It must be so heavy by now.")],
    ["I have walked here with my stick, and it took me nine days, and I have enjoyed every step. Good evening. This is the old land. The first castle stands down there.",
     "The kings of Valedorn say that they have the first crown in their treasury. It's a cushion, the girl says. I believe her. The real one was hidden here, by the first king, behind a purple light.",
     "The light opens for one family only. No king has tried it for a hundred years. I think that they were afraid it would stay shut. I'll hold the lantern. You go."],
    "The Corrupted Castle lies in the far east of the Crownlands. The Purple Gate is its door. Corrupted Knights march in front of it. The Pale Voice drifts about the ruins near by.",
    ["It stayed open. I saw it with my own eyes. In four hundred years it has not done that for anybody.",
     "So the king who hid it is still down there, and still has it on his head. That's the proof that we need. Whoever brings the first crown back to Valedorn needs no ring and no letter.",
     "But let Dame Ysolde read you the old stones first. One should know what a thing is before one picks it up."],
    {"ring_of_the_last_queen": 1, "royal_mana_potion": 3}, {"magic_attack": 12, "mp": 80}, ordered=True)

quest("c03_a_song_for_the_fallen", "city_bard", [
    pick("verse", "Line of the song", [(8600, 7230), (8760, 7230), (8950, 7140), (9180, 7120), (9340, 7070)], "Find the lines of the last verse on the Ancient Battlefield", "Read"),
    kill("corrupted_knight", 6, "Defeat Corrupted Knights")],
    ["There you are! My favourite verse! You look awful. That is wonderful, stay like that.",
     "I need help. There is a song about the Ancient Battlefield, and everybody knows it, and nobody knows how it ends. I've written eleven endings. They're all quite good. In one of them there's a swan.",
     "But none of them is true. They say that the last verse was scratched into the shields and stones there, one line on each, by somebody who knew that they wouldn't get to sing it. Could you?"],
    "The Ancient Battlefield is in the west of the Crownlands. The lines are scratched into the heaps of weapons there. Corrupted Knights still march across it.",
    ["Read it to me. Slowly. \"We were not brave. We only stood. The door was open, and the night was cold. Somebody had to close it. So we said: go on, we'll come. Go on, go home. We'll come.\"",
     "Oh. No. There's no swan in that at all.",
     "I'll sing it tonight, at the Goose. I'll sing it just like that. And if somebody claps, I'll throw a shoe at them."],
    {"royal_mana_potion": 2, "lucky_coin": 1}, {"magic_attack": 4})

quest("c04_the_pale_voice", "crown_ghost", [
    find("name_stone_one", 10553, 6260, "Find the first half of her name, after dark", "A Broken Stone", "Somebody has cut a name out of it, with great care. But the frost has worked in the stone, and it has pushed the letters out again from behind. One can feel them with a finger: MARI.", night=True),
    find("name_stone_two", 10302, 7710, "Find the second half", "The Other Half", "It has been built into a wall, with its face to the inside. The other half of the name: GOLD. And under it, very small: \"She carried the most water.\"", night=True)],
    ["Do you hear me? Most people only hear the wind. I used to be somebody. I can remember the weight of a bucket. I can't remember what they called me.",
     "I want my name back. It must lie here somewhere. He had it broken in two.",
     "I don't know what I'll do when I have it. I may go. I may stay. I may be very, very angry. You should know that, before you help me."],
    "The two halves of the stone lie in the Crownlands: one north-west of the Corrupted Castle, and one south-west of it. Look for them after dark.",
    ["You have found something. I can feel it. It's like a word on the tip of the tongue.",
     "I was the last one that they gave the ring to, before him. It was my turn, and he took it out of my hand. I have had four hundred years to think about what I would do to him, if I were somebody again."],
    {"royal_mana_potion": 2, "dark_crystal": 1}, {"magic_attack": 6}, ask="She waits. Do you tell her the name?",
    choices=[dict(id="tell", label="Tell her", say=["Marigold. Marigold! It was Marigold. My father grew them. Oh, what a silly name. What a lovely, silly name.", "I thought that I would be angry. I had it all ready. And now I only think of the garden. Go down to him, my dear. And when you have it in your hand, think of me. I'm not going yet. I want to see this."]),
             dict(id="keep", label="Keep it for now", say=["You aren't telling me. You have it, and you aren't telling me.", "No. You're right. You looked at me, and you saw what I would do with it. He never looked. Keep it for me, then. And when it is all over, come and say it to me. I would like to hear it from a friend."])])

quest("k16_the_first_crown", "crown_scholar", [
    find("tablet_one", 9120, 6200, "Read the first stone", "The First Stone", "\"There were five lands, and they were always at war about who should be first. Then a woman took a stone out of each of the five rivers, and laid them in a ring. A ring has no first one, she said.\""),
    find("tablet_two", 10407, 6400, "Read the second stone", "The Second Stone", "\"Every year they gave the ring to whoever had helped the most. That one wore it for a year, and did the hardest work, and sat on the lowest chair. And then they gave it on.\""),
    find("tablet_three", 10700, 7560, "Read the third stone", "The Third Stone", "\"In the hundredth year they gave it to Aldric, who had been a good man. And when the year was over, he said: only one more. There is a war coming. It is safer with me.\"",
         "The rest has been struck out with a hammer. But somebody has scratched a line under it with a nail: \"There was no war. He started it the next spring, so that he should be right.\""),
    kill("abyssal_beast", 3, "Defeat Abyssal Beasts")],
    ["You have seen the arches, and you have heard the voice. Now you ought to read it in full. I've found where the three stones lie. I haven't been to all of them, there are beasts. I'm a scholar, not a snack.",
     "They tell how the first crown was given, and who stole it. I have lived for this for twenty years. And now I'm afraid of it. What if it's only a list of taxes?",
     "Read them in the right order. History makes very little sense backwards. It makes little enough forwards."],
    "The three stones lie in the north, in the middle and in the south-east of the Crownlands. Abyssal Beasts prowl in the south, near the dungeon.",
    ["So it was never a crown. It was five river stones, and it was a job. And the whole kingdom, with its castle and its kings, comes from one man who didn't want to give it back.",
     "Aldric is your ancestor, I'm afraid. Edric's, too. That's why the gate knows you. And it stayed open. Don't you see? It has been waiting for somebody of his blood who would bring it back.",
     "He sits below the old castle. Go when you're ready. And what you do with it afterwards, that isn't written anywhere. I've looked."],
    {"dawnkeeper": 1, "royal_health_potion": 3}, {"magic_attack": 12, "attack": 12, "magic_defense": 10}, ordered=True)

quest("c05_champions", "crown_guard", [
    kill("fallen_champion", 6, "Give Fallen Champions their last fair fight"), bring("champions_relic", 3, "Bring Champion's Relics")],
    ["They are standing out there on the plain. My old friends. Champions, each of them. They were the best that the five lands had.",
     "The first king told them to fight each other, until one was left. He wanted to know who was the best. They did it, because they had sworn to. And the last one was so ashamed that he lay down as well.",
     "They want one more fight, and a fair one this time. Bow first. They have very strong feelings about it. And bring me what they leave behind. I'll keep it. I'm good at that."],
    "The Fallen Champions wait in the south of the Crownlands, on the plain before the throne and near the Abyssal Dungeon. They fight well, and they wait for your mistakes.",
    ["This was Osbert's. He cheated at dice. And this is Ingram's. She could throw a horse.",
     "They thanked you, didn't they? They always were polite. I'll put them here, beside the gate, where the sun comes in the morning. Then we can stand watch together."],
    {"champions_relic": 1, "royal_health_potion": 3, "elixir_of_wrath": 1}, {"attack": 6, "magic_attack": 6}, consume=True)

quest("c06_the_abyssal_dungeon", "city_astronomer", [
    pick("star", "Star counted", [(8760, 8420), (8950, 8440), (9130, 8430), (8700, 8620), (8960, 8640), (9200, 8660), (9330, 8520)], "Count the seven stars before the lowest door, after dark", "Count", night=True),
    kill("abyssal_beast", 4, "Defeat Abyssal Beasts")],
    ["Up there! No, not at me. Up! There is a ring of stars, do you see it? Five. It has no brightest one. The palace has asked me to choose one. I told them that I had a cold.",
     "But that isn't the trouble. On a night without a moon the lowest door in the kingdom stands open, down in the Crownlands. And if one looks into it, there are stars. In the ground! I counted seven through my glass. One of them moved.",
     "I'm seventy-three, and I have a bad hip. Go down there for me, and count again. If it's seven, then I'm not mad. If it's eight, then please hurry back."],
    "The Abyssal Dungeon is in the south-west of the Crownlands. After dark, seven small lights glow in the ground before its door. The beasts live there, and they do not like to be counted.",
    ["Seven. And they are cold, and very small, and they hum. Then they're not stars. They're pieces of the light from the Purple Gate. He took it from the sky, to lock his door with.",
     "That is why the Ring has no brightest star! He tore it out, so that people should look at him instead. Oh, I'm going to write such a letter to the palace. I'm going to use a very thick pen."],
    {"dark_crystal": 2, "royal_mana_potion": 3, "star_shard": 1}, {"magic_attack": 6})

quest("c07_the_executioners_book", "castle_priest", [
    kill("royal_executioner", 2, "Defeat Royal Executioners"),
    find("the_book", 10370, 8490, "Find the book of names", "The Executioner's Book", "It is as thick as a loaf, and bound in black. Every page is full of names, in a tidy hand, and behind each name there is a small cross.",
         "On the last page the hand is no longer tidy. \"Today he gave me my own name to write down,\" it says. \"I asked what I had done. He said: you know all the others.\"")],
    ["My child. I have something on my mind, and for once it isn't the coffin.",
     "The first king had an executioner. He wrote down everybody whom he was told to. He was a careful man. That book is the only place in the world where those names still stand.",
     "Somebody ought to read them aloud, once. I've asked for one evening, and one candle for each. The chandler asked how many. I said: how many do you have? Would you bring me the book?"],
    "The Royal Executioners stand on both sides of the way to the Throne of the Forgotten King, in the south-east of the Crownlands. The book lies near the western one.",
    ["Four hundred and twelve. I'll read them tonight, all of them, slowly. The chapel will be as bright as noon. They have carried candles here from the whole city. The jeweller brought gold ones. I sent him back for wax.",
     "And at the end I'll read one more. The one from the small coffin. I'll say: this one is alive. And then I will sleep, I think."],
    {"royal_health_potion": 3, "phoenix_feather": 1}, {"vitality": 3, "magic_defense": 4})

quest("k08_the_forgotten_king", "crown_ghost", [
    kill("forgotten_king", 1, "Defeat the Forgotten King"),
    find("first_crown", 11100, 8470, "Take up the first crown", "The First Crown",
         "There is no gold on it. There never was. Five river stones, worn smooth, on a ring of bent willow. It weighs hardly anything.",
         "Where he sat there is only dust now, and the mark of a hand on the arm of the chair, worn deep into the stone. He had held on very tightly.",
         "The walls down here have no writing on them. All around you stand the guardians, and not one of them lifts its weapon. They are waiting. They want to see what you do with it.", verb="Take it")],
    ["You have come. I heard your steps, and they weren't a soldier's. The guardians are walking behind you. Did you know that? They have never done that.",
     "He sits down there. He says his own name, over and over, so that he won't forget it. It has worn off, like a coin. I don't think that he knows any more what it means.",
     "Go to him. Don't hate him too much. He was only afraid that the year would be over. End it, and take the ring off his head, and bring it up into the light."],
    "The Throne of the Forgotten King lies in the far south-east of the Crownlands, below the Corrupted Castle. Take every potion that you have, and sleep first. He calls the dead to help him.",
    ["Let me see it. Oh. There's the chip that I made. I dropped it, you know, on the very first evening. Nobody had noticed.",
     "It's quiet down there. For the first time. And do you hear? All of the names are coming back. They're falling out of the walls like birds.",
     "Now take it home. Not to the king. To the people. But the king will be standing in the door, I think. He'll have to be brave for once. So will you."],
    {"king_fragment": 1, "royal_health_potion": 4, "royal_mana_potion": 4}, {"magic_attack": 15, "attack": 15, "hp": 100}, ordered=True)

quest("k09_the_unwritten_crown", "king", [
    talk("guard_captain", "Lay the proof before Captain Strand",
         "Let me see. A letter to a bandit. Wax from a troll's bed. The order to the fortress. And his ring, from the table of the Flame Tyrant. Marshal Ashdown has sent over the whole box, with a bow on it.",
         "Twenty years I have wondered why the watch was called away from Ashbrook, and why the road was shut. It was all one hand.",
         "I swore my oath to the crown. And there it is. You are carrying it in a bread bag. Give the order, and I'll do the rest."),
    talk("advisor", "Face Lord Cassian Vane",
         "Ah. With the captain. And with that in your bag. So the cushion has been found out.",
         "Do you want to hear that I am sorry? I found a kingdom in ruins, and a king who laughed. I kept it standing. The queen wanted to give things back. Land! Names! Can you imagine? She would have given it all away. I gave her something to help her sleep.",
         "And the child. I looked for you for twenty years. I would have been quick. And then you walk in through the front door, with mud on your boots, and he writes to you behind my back, with your name spelled right. I knew it then. One never gets rid of a name.",
         "No, captain, you need not push. I know where the cells are. I had them built.")],
    ["Leave us, all of you. No. Not you, Cassian. You go with the captain. I think that she has something to show you. Stay here a moment, child of Ashbrook.",
     "I heard your name from a rider, two winters ago. Somebody had cleared a road. I had not heard that name since I chose it, with her, in this room. I thought: it is only a name. And then I wrote you a letter, and I burned it, and I wrote it again. Eleven times.",
     "Settle it with him first. It's your right, and it is my shame. And then come back to me, and bring what you've got in that bag. I have to show you something upstairs. I should have turned it around long ago."],
    "Captain Strand and Lord Vane are both in the castle. By day they stand in the Throne Room, or in the court before the castle. Then go back to the king.",
    ["Come up with me. Mind the step, it's loose. I haven't been in here for twenty years. There. Help me, it's heavier than it was.",
     "That is Elowen. And that is you. You had just bitten the painter. I turned her to the wall because I couldn't bear it that she looked at me. They told me that you were both gone, and I believed it. I never asked to see. I was afraid to see. That was my whole crime, and it was enough for all of them.",
     "I knew it when you stood in the door. You stood just as she did, as if the house owed you an answer. I should have said it at once. I asked you about the pudding instead. Forgive me. I'm your father. I'm out of practice.",
     "They're all downstairs. The farmers, the miners, the fen people, the whole ash camp. Your mother has come too, she's standing next to Aldwin, and neither of them will let go. Five lands, in my hall. And you have the ring in your hands. I won't tell you what to do with it. Nobody will."],
    {"the_unwritten_crown": 1, "royal_health_potion": 5, "royal_mana_potion": 5}, {"magic_attack": 20, "attack": 20, "defense": 20, "magic_defense": 20, "hp": 150, "mp": 150}, ordered=True,
    ask="The doors are open. The whole hall is looking at the ring of river stones in your hands. How does the story end?",
    choices=[
        dict(id="wear", label="Wear it", title="The Crown Is Worn", say=["You put it on. It's too light for a crown, and too heavy for a ring of willow. Then so be it. Kneel? No, stand up! It's we who do that.", "Wear it lightly, she always said. If it ever gets too tight, then take it off for an evening, and come and eat pudding with me."],
             scene=[dict(title="The Heir of Valedorn", text="A baker starts it. Then the whole hall goes down on its knees, with a sound like rain. King Edric is the first of them, and he laughs, much too loudly, and his face is wet."),
                    dict(title="What They Tell", text="They say that the new ruler never sat still. That the throne was carried into the kitchen, because it was warm there. That every spring somebody rode out alone, with a bucket on the saddle, and asked in every village who needed water."),
                    dict(title="The Written Crown", text="In the long gallery there hangs one more painting. The painter complained that the hero would not stop talking to the guards. On the plate below it there is a name. It has been written very large, so that nobody can ever scratch it out.")]),
        dict(id="share", label="Share it", title="The Crown Is Shared", say=["You're taking it apart? Those are the five. Oh. Oh, I see. She wanted that. She drew it once, on a napkin. A round table, and nobody at the top.", "Then I'm the last king of Valedorn. Do you know, I've slept badly for twenty years. I think that I'll sleep tonight."],
             scene=[dict(title="Five Stones", text="One goes to Oswin, who wipes his hands first. One goes to Torvald, who bites on it. One goes to Old Nan, one to Captain Brandt, and one to Dame Ysolde, who has to sit down. The hall is so quiet that one can hear the candles."),
                    dict(title="What They Tell", text="They say that a round table was made for the throne room, out of the old throne. That they quarrelled there for eleven days about the price of cheese, and that it was the best thing that had ever happened to the kingdom."),
                    dict(title="The Shared Crown", text="Once a year they lay the five stones together again, and give the ring to whoever has helped the most. That one does the hardest work, and sits on the lowest chair. In the first year they all looked at you. You had already gone out to fetch the wood.")]),
        dict(id="break", label="Break it", title="The Crown Is Broken", say=["No! Wait. No. No, do it. If I had been brave enough to do that, she'd be sitting there now, and laughing at me.", "What a small sound. Four hundred years, and it makes such a small sound. Well! There's no king in here any more. Is there still any of that pudding?"],
             scene=[dict(title="A Small Sound", text="The willow breaks like a dry twig. Five stones roll over the marble. A child picks one up and asks if it may keep it. Nobody in the whole hall can think of a reason why not."),
                    dict(title="What They Tell", text="They say that the gates of Valedorn were taken off, and made into tables. That there was a great deal of confusion at first, and then rather less than before. That a man called Edric sold pies in the market, and laughed too loudly, and gave the wrong change."),
                    dict(title="The Unwritten Crown", text="In Ashbrook there is a book. For that year it has only one line: \"Came home in the evening. There was soup.\" The place for the title has been left empty. It is the finest page in the whole book.")])])

# ================================================================ what people say once the story is over: [who, ending or "", words]
AFTERWARDS = [
    ("king", "", "I turned your mother to the light, and now she looks at me at breakfast. She was always strict before noon. It is wonderful."),
    ("king", "wear", "How is the crown? Too tight? Mine was. I padded it with a sock for eleven years, and nobody ever noticed."),
    ("king", "share", "Yesterday they outvoted me about the cheese. Four to one. I haven't been so happy since I was thirty."),
    ("king", "break", "I am learning to bake. The first pie was a brick. Bertram has nailed it up over the door, as a warning."),
    ("advisor", "", "You have come to look at me? Go on. The straw is dry, and nobody lies to me down here. It is very restful. I would do it all again, you know. That is why you had better keep the key."),
    ("guard_captain", "", "I have opened every cell that he filled. There were nineteen. I read each of them the reason why they had been locked up. For most of them there wasn't one."),
    ("castle_maid", "", "I'm allowed to dust her now. I do it every morning, and I tell her what you've been up to. Not everything. Most of it."),
    ("prisoner_knight", "", "Mira and I sit here on Thursdays. We talk about the snow, and then we talk about something else. It's getting to be more of the something else."),
    ("prisoner_thief", "", "I've been offered honest work, in the treasury. They want to know how I got in. I said that I'd tell them after the first wages."),
    ("guild_master", "", "I wrote your name in the book again this morning. The ink held. I looked at it until it was dry, and then I looked a while longer."),
    ("guild_quests", "", "I kept your very first sheet. It has a coffee ring on it, and mud, and your name. The ink has never faded. I look at it when it gets quiet."),
    ("guild_hiring", "", "I wrote a price next to your name once. For fun. Then I crossed it out. Some people one doesn't hire. One is lucky if they come."),
    ("castle_priest", "", "I dug up the little coffin. There were two bricks and a towel in it. I have planted a pear tree there."),
    ("city_bard", "", "It's finished! It has forty-one verses. I've been asked to sing the short version. There is no short version. That is the whole point."),
    ("crown_guard", "", "Somebody came through the gate yesterday, with a basket. They wanted to have a picnic. I said: pass. I have waited so long to say that."),
    ("crown_ghost", "", "There are children in the ruins now. They play at being kings, and after a minute they all want to be the horse. We should have thought of that."),
    ("mother", "", "I went back to the castle kitchen, just to look. My apron still hung on the hook. I put it on, and I cried, and then I made soup, because somebody had to."),
    ("elder", "", "I have closed the old book and begun a new one. Your name stands on the first page. I have beautiful handwriting, but it is still a little crooked. That was my eyes.")]


# what a level is worth (scripts/progression/progression.gd) and how much of it a quest pays


def exp_to_next(level):
    return round(100 * level * (1 + 0.08 * (level - 1)))


# ================================================================ the map
MAP = json.load(open(os.path.join(ROOT, "data", "maps", "kingdom.json")))
C = 16
W, H = MAP["size"][0] // C, MAP["size"][1] // C
FREE = np.frombuffer(zlib.decompress(open(os.path.join(ROOT, "assets/environments/kingdom/walk.dat"), "rb").read()), np.uint8).reshape(H, W) == 0


def reachable():
    x, y = MAP["player_start"][0] // C, MAP["player_start"][1] // C
    seen = np.zeros_like(FREE)
    seen[y, x] = True
    todo = collections.deque([(y, x)])
    while todo:
        a, b = todo.popleft()
        for c, d in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
            if 0 <= c < H and 0 <= d < W and FREE[c, d] and not seen[c, d]:
                seen[c, d] = True
                todo.append((c, d))
    return seen


GROUND = reachable()
MOVED = []


def stand(x, y, far=150, what=""):
    """The nearest spot the hero can walk to, with a little room around it."""
    best = None
    for room in (1, 0):
        for j in range(max(1, int((y - far) // C)), min(H - 1, int((y + far) // C) + 1)):
            for i in range(max(1, int((x - far) // C)), min(W - 1, int((x + far) // C) + 1)):
                if GROUND[j - room:j + room + 1, i - room:i + room + 1].all():
                    d = ((i * C + 8 - x) ** 2 + (j * C + 8 - y) ** 2) ** 0.5
                    if d <= far and (best is None or d < best[0]):
                        best = (d, i * C + 8, j * C + 8)
        if best:
            break
    if not best:
        raise SystemExit("nobody can stand near %s, %s (%s)" % (x, y, what))
    if best[0] > 60:
        MOVED.append((what, (x, y), best[1:]))
    return [best[1], best[2]]


def road(stops, what):
    """A way for somebody with a wagon: over open ground, and straight where it can be."""
    wide = GROUND.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            wide &= np.roll(np.roll(GROUND, dy, 0), dx, 1)
    out = []
    for a, b in zip(stops, stops[1:]):
        a, b = [tuple(v // C for v in stand(*p, 150, what)[::-1]) for p in (a, b)]
        cost, before, heap = {a: 0}, {}, [(0, a)]
        while heap:
            _f, at = heapq.heappop(heap)
            if at == b:
                break
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
                to = (at[0] + dy, at[1] + dx)
                if not GROUND[to]:
                    continue
                c = cost[at] + (1.41 if dx and dy else 1) * (1 if wide[to] else 4)  # through a narrow place if need be
                if c < cost.get(to, 1e9):
                    cost[to], before[to] = c, at
                    heapq.heappush(heap, (c + ((to[0] - b[0]) ** 2 + (to[1] - b[1]) ** 2) ** 0.5, to))
        if b not in before:
            raise SystemExit("no road: %s" % what)
        way = [b]
        while way[-1] != a:
            way.append(before[way[-1]])
        way.reverse()
        k = 0
        out.append(way[0])
        while k < len(way) - 1:  # as far ahead as one can go in a straight line
            far = k + 1
            for n in range(min(len(way) - 1, k + 90), k, -1):
                p, q = way[k], way[n]
                steps = max(abs(q[0] - p[0]), abs(q[1] - p[1])) * 2
                if all(wide[round(p[0] + (q[0] - p[0]) * s / steps), round(p[1] + (q[1] - p[1]) * s / steps)] for s in range(1, steps)):
                    far = n
                    break
            k = far
            out.append(way[k])
    clean = [p for n, p in enumerate(out) if n == 0 or p != out[n - 1]]
    return [[p[1] * C + 8, p[0] * C + 8] for p in clean]


def main():
    path = os.path.join(ROOT, "data", "quests", "quests.json")
    book = json.load(open(path, encoding="utf-8"))
    all_items = json.load(open(os.path.join(ROOT, "data", "items", "items.json")))
    all_items = all_items.get("items", all_items)
    people = json.load(open(os.path.join(ROOT, "data", "npcs", "kingdom.json")))["npcs"]
    people.update(json.load(open(os.path.join(ROOT, "data", "npcs", "npcs.json")))["npcs"])
    enemies = json.load(open(os.path.join(ROOT, "data", "enemies", "kingdom.json")))
    enemies = {e["id"]: e for e in enemies["enemies"]}
    zones = json.load(open(os.path.join(ROOT, "data", "maps", "kingdom_foes.json")))["zones"]
    areas = [a["name"] for a in MAP["areas"]]
    ours = [i for i, d in book["quests"].items() if d.get("land")]
    assert sorted(ours) == sorted(Q), set(ours) ^ set(Q)
    for id in ours:
        old, new = book["quests"][id], Q[id]
        level = old["level"]
        main_line = id.startswith("k")
        goals = []
        for g in new["objectives"]:
            g = dict(g)
            if g["type"] == "find" and "room" not in g and "map" not in g:
                g["x"], g["y"] = stand(g["x"], g["y"], what=id)
            elif g["type"] == "find" and "room" in g:
                g["at"] = [g["x"], g["y"]]
            elif g["type"] == "pick":
                g["places"] = [stand(*p, what=id) for p in g["places"]]
                assert len(set(map(tuple, g["places"]))) == len(g["places"]), id
            elif g["type"] == "escort":
                g["path"] = road(g.pop("road"), id)
            elif g["type"] == "kill":
                tags = [s["tag"] for s in new["more"].get("spawns", [])]
                assert g["target"] in tags or any(z["enemy"] == g["target"] for z in zones), (id, g["target"])
            elif g["type"] == "gather":
                assert any(l["item"] == g["target"] for z in zones for l in enemies[z["enemy"]].get("loot", [])), (id, g["target"])
            elif g["type"] == "talk":
                assert g["target"] in people, (id, g["target"])
            elif g["type"] == "visit":
                assert g["target"] in areas, (id, g["target"])
            goals.append(g)
        for item in new["items"]:
            assert item in all_items, (id, item)
        assert new["giver"] in people and new["more"].get("ender", new["giver"]) in people, id
        keep = {k: old[k] for k in ("name", "category", "level", "land", "requires", "secret_until", "hint", "summary", "more") if k in old}
        pay = {"exp": int(round(exp_to_next(level) * (0.9 if main_line else 0.65), -1)), "gold": int(round(level * (40 if main_line else 22), -1)), "items": new["items"]}
        if new["attributes"]:
            pay["attributes"] = new["attributes"]
        book["quests"][id] = dict(keep, giver=new["giver"], objectives=goals, rewards=pay, offer=new["offer"], progress=new["progress"], complete=new["complete"], **new["more"])
    with open(path, "w", encoding="utf-8") as f:
        json.dump(book, f, ensure_ascii=False, indent=1)
        f.write("\n")
    for name in ("kingdom", "npcs"):
        at = os.path.join(ROOT, "data", "npcs", name + ".json")
        text = open(at, encoding="utf-8").read()
        folk = json.loads(text)
        for who, v in folk["npcs"].items():
            told = [t for t in v.get("tales", []) if len(t) < 3 or t[2] != "k09_the_unwritten_crown"]
            told += [[80, words, "k09_the_unwritten_crown"] + ([end] if end else []) for w, end, words in AFTERWARDS if w == who]
            if told != v.get("tales", []):
                text = replace_tales(text, who, told)
        assert json.loads(text)
        open(at, "w", encoding="utf-8").write(text)
    write_list(book["quests"], ours, people)
    print(len(ours), "quests;", sum(len(book["quests"][i]["objectives"]) for i in ours), "goals; moved more than 60:", *MOVED, sep="\n  ")
    for i in ours:
        for g in book["quests"][i]["objectives"]:
            if g["type"] == "escort":
                print(i, len(g["path"]), "corners", g["path"])


def replace_tales(text, who, told):
    """New tales for one person, with the rest of the file left as it was written."""
    a = text.index('"tales":', text.index('"%s": {' % who))
    b = text.index("[", a)
    _old, end = json.JSONDecoder().raw_decode(text, b)
    return text[:b] + json.dumps(told, ensure_ascii=False) + text[end:]


def write_list(quests, ours, people):
    out = ["# The quests of the kingdom", "", "Written by `tools/kingdom_quests.py`, which holds all of their words. 51 quests, level 30 to 80. **All of them can be played.**", "",
           "## The story behind them", ""] + ["> " + l if l else ">" for l in __doc__.split("THE STORY BEHIND THEM\n")[1].strip().split("\n")] + ["",
           "The first quest needs the last one of Ashbrook (*A Letter with a Crown*). The last one, *The Unwritten Crown*, is given by King Edric at level 80 and has three endings: wear the crown, share it or break it.", ""]
    land = ""
    for i in ours:
        q = quests[i]
        if q["land"] != land:
            land = q["land"]
            out += ["", "## " + land, "", "| Level | Quest | Kind | Given by | What to do | After | Pays |", "|---|---|---|---|---|---|---|"]
        def goal(g):
            n = g["count"]
            return g["label"] + (" (%d)" % n if n > 1 else "")
        end = people[q["ender"]]["name"] if "ender" in q else ""
        out.append("| %d | **%s** | %s | %s%s | %s | %s | %s |" % (q["level"], q["name"], q["category"], people[q["giver"]]["name"], " (ends with %s)" % end if end else "",
            "<br>".join(goal(g) for g in q["objectives"]), ", ".join(quests[r]["name"] for r in q.get("requires", [])),
            "%d EXP, %d gold" % (q["rewards"]["exp"], q["rewards"]["gold"])))
    with open(os.path.join(ROOT, "docs", "KINGDOM_QUESTS.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(out) + "\n")


if __name__ == "__main__":
    sys.exit(main())
