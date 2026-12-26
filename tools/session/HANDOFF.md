# Handover to a new session

Written when the work moved to a fresh machine. Read this first, then `docs/GUILD_PLAN.md`, `docs/GUILD_WORDS.md`, `docs/GUILD_QUESTS.md`.

The game: "The Unwritten Crown", 2D dark fantasy action RPG, Godot 4.4.1, GDScript, level 1 to 80. Village Ashbrook (map `greenfield`) and kingdom Valedorn (map `kingdom`), 86 story quests, three endings.
Live: https://unwrittencrown.sirebuilds.com (main) and https://unwrittencrown-test.vercel.app (level 80 test). The guild update (quests, ranks, the eight adventurers, recruiting) is part of the upload that belongs to the commit of these notes; compare the md5 of the live `/` with the build to be sure.

## What the owner has asked for

- Commits only as the GitHub account Sireee-builds, without any co-author or tool lines. Push to `main` only.
- Work in steps the owner can check; the owner does the final play testing. Plain words in reports. Files the owner should see are sent as files.
- Finished pieces go live: commit, push, deploy both links, check both live. Group several changes into one upload (Vercel storage is limited to 10 GB on the free plan; the deploy tool keeps the newest 3 uploads of `unwrittencrown` and `unwrittencrown-test`, and that clean-up is approved only for those two).
- Art: high resolution, in the style of the game, grounded, nothing cut off or overlapping. Samples of new art first.
- Credits are precious: an estimate must be approved before anything is generated, and never exceeded.
- When the download size changes, update the numbers on the loading screen and the landing page.

### The guild, in the owner's words

- "I want to see them walking around on the guild"; two attendants: one "for getting quests and then upgrading your ranks" (Elspeth), one "for recruiting" (Ravenna).
- "you can recruit um, up to only two of them", "they can join you to the battle unless if they die, they will be not with you anymore". "you can see the two icons of them on the bottom left of your screen, and then like wherever you go, they will go with you", "they will help you kill those monsters".
- "you cannot recruit them if you don't have enough gold"; an interface with "their ranks", "their stats, and then the cost to recruit them". "You can recruit them if you are already on the kingdom" (no quest or rank needed).
- "they are in trees or twos, and then they go hunt enemies. And then if they are already low health, they go back to the guild"; "sometimes they go to the guild to get quests"; a quest one of them has taken cannot be taken by the player.
- Prices go up in steps: the level 30 price until 50, the level 50 price from 50, the top price from **70**.
- Skills are used sensibly, one at a time, like real adventurers.
- The eight keep the voices they have (Victor, Clara, Emma, Ryan, David, Zoe, Eric, Lily); the attendants have new ones that differ from each other (Elspeth: Mia, Ravenna: Ruby).

## Credits

- **VARCO Sound:** 595 approved for the guild's voices, 580 used. 15 are left for retakes, nothing else is approved. All raw takes: `hero_source/guild/takes/`. The main quest voices (about 1,160) are NOT approved.
- **PixelLab:** 95 plus another 100 were approved; the balance must not go below 1,140. It was 1,193. The key is a network secret of the cloud environment `unwritten-crown`; `tools/session/pixellab.py` needs no key there. Never write the key down anywhere.
- Vercel: also a network secret of that environment; `tools/deploy_vercel.py` works without a token there.

## Done

- The guild is finished up to step 4 of `docs/GUILD_PLAN.md`: 84 quests, ranks, the eight adventurers (`scripts/world/adventurer.gd`, `guild_moves.gd`, `guild_life.gd`, `guild_art.gd`), parties that hunt, help at the gates, Ravenna's recruiting page, portraits, Elspeth's lines at events, the attendants' talking movement (`character_rig.gd`, `talk()`), and a sixth download part `guild.pck`.
- The unsteady skill test: its foe was sometimes a boss that heals when the hero is far, or was gone because the hero had died. The test now brings its own foe. The skills were always right.
- Strength of the hired: `GuildMoves.POWER`, and in `adventurer.gd` `TOUGH` (harm that reaches them) and `MENDS` (slow recovery after a fight). Following: `CALLED`, `LOST`.
- The fish seller's higher shout (`val_fish.ogg`) is approved by the owner as it is.
- The guild tests run in parts: `--guild --part=quests,skills,hiring,fights,parties,elspeth,places,bag`, all in `check_bg.sh`.
- The bright green strip near (2500, 4215) in the kingdom is a clipped hedge along the wheat field, nothing broken.

- Codex's batch 10 is in the game (`tools/import_codex10.py`): 54 of 70 pictures. The 16 quest things of its section 7 are left out on purpose: the owner wants all quest icons in the one PixelLab style. The big quest board stands behind Elspeth.
- The bag has 32 slots, 16 are open. The others are bought: from 10 to 5,000 gold, 17,790 for all, by the list of prices the owner chose (`InventoryManager`, "the slots of the bag"). What does not fit waits behind the locks and is never lost.

## Still open


- `fights`: Nyra with Halla, and Kestrel with Edda, win but come out badly hurt (Garrick with Liora and Torren with Corvin do not). Ask the owner how it feels in play before changing it.
- Step 5 of the plan: friendship and their own small quests.

## Later, or waiting for the owner

- Main quest voices, 28 more people, a festival stall; look at the "Festival prizes" page of the collection book.
- Remind the owner to renew the PixelLab key when the art is finished, because it was once pasted in a chat.

## Working on this machine

```
export S=/tmp/uc; bash tools/session/setup.sh     # Godot and the web template, about 50 s
cd /home/user/unwritten-crown                     # the scripts expect the repo here
G=$S/godot/Godot_v4.4.1-stable_linux.x86_64
timeout 600 $G --headless --path . --import       # first import of everything: slow, run it in the background
```

- `chk.sh FILES` parse check. `tg.sh guild 20` one test group (result in `$S/tg_guild.txt`, `T=` seconds).
- `check_bg.sh` full suite, about 4 min, run it in the background with output to a file; every group must say "0 failed", last line "2 SOAK DONE". Do not edit scripts, data or tests meanwhile.
- `sh.sh SETUP…` screenshots to `$S/q_SETUP.png` (setups are `world_SETUP` in `tests/shot_setups.gd`: `k_hiring`, `k_hired`, `k_party`, `k_guild`, `k_board`…); `shw.sh` waits longer (`qw_`); phone: `X="--touch" bash shT.sh SETUP` (`t_`).
- `web80.sh` web build to `build/vercel` and `build/vercel_test`, about 75 s, ends "done 0". `browser.js`: play it in a phone browser, `CONT=326 OUT=$PWD node browser.js http://localhost:PORT/ TAG kingdom`.
- `python3 tools/deploy_vercel.py build/vercel unwrittencrown` and `… build/vercel_test unwrittencrown-test`, last line READY; then compare the md5 of the live `/` with each build's `index.html`.
- `echo "message" > $S/msg.txt; bash commit.sh` commits as the owner's account and pushes to `main`; refuses if it finds a key.
- After new art: `python3 tools/set_import.py`, then import again.
- **New menus, waiting for the owner's yes:** title, credits, Create Your Character, settings, pause menu, story window and the tree buttons (PixelLab, 6 used, balance 1,193). The changed files are in `tools/session/menu_sample.tar.gz`; unpack it over the project, import, `python3 tools/set_import.py`, import again, full suite, then upload. The plans are `docs/VOICE_PLAN.md` and `docs/PIXELLAB_PLAN.md`; nothing on them is approved.
