# Handover to a new session

Written when the work moved to a fresh machine. Read this first, then `docs/GUILD_PLAN.md`, `docs/GUILD_WORDS.md`, `docs/GUILD_QUESTS.md`.

The game: "The Unwritten Crown", 2D dark fantasy action RPG, Godot 4.4.1, GDScript, level 1 to 80. Village Ashbrook (map `greenfield`) and kingdom Valedorn (map `kingdom`), 86 story quests, three endings.
Live: https://unwrittencrown.sirebuilds.com (main) and https://unwrittencrown-test.vercel.app (level 80 test). **Live is still commit 53fb44f.** Everything after it is only on GitHub: the 84 guild quests and the guild work below.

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
- **PixelLab:** 95 plus another 100 were approved; the balance must not go below 1,140. It was 1,199. The key is a network secret of the cloud environment `unwritten-crown`; `tools/session/pixellab.py` needs no key there. Never write the key down anywhere.
- Vercel: also a network secret of that environment; `tools/deploy_vercel.py` works without a token there.

## Done and pushed (not live)

- The eight adventurers: figures, 24 skills, 8 ultimates, own sounds (`scripts/world/adventurer.gd`, `guild_moves.gd`, `guild_life.gd`, `guild_art.gd`), all their battle words with voices and the four new ultimate sounds.
- They stand and walk in the hall, set out in parties, hunt, come home; hired ones follow the hero.
- Ravenna's recruiting page (`scripts/ui/guild_hiring.gd`), portraits with health bars bottom left (`scripts/ui/companion_cards.gd`), hooks in `scripts/ui/game_hud.gd`. Both looked right in screenshots on desktop. Not looked at on a phone.
- Attendants' 24 lines recorded (`val_elspeth_*`, `val_ravenna_*`) and entered in `data/npcs/kingdom_spoken.json`; Ravenna's play on the recruiting page. The fish seller's shout `val_fish.ogg` was raised in pitch, because she had Ravenna's voice (tell the owner).

## Open problems, look at these first

1. **`--guild` test, "every blow and skill once" (`_test_guild_people`): the result is not steady.** One run: all 77 checks passed. The next: almost every blow did 0 damage, for all eight. The cause has NOT been found. It is in all blows from the first one on, so look at the chosen foe and the test's set-up (its `state`, `life.stands_back`, whether `strike` is reached) before touching the skills.
2. "They keep up with the hero" failed: up to 276 behind on a 700 px walk (wanted: under 180).
3. **They seem too weak beside the hero:** at level 50 Garrick and Liora killed 1 of 3 bandits in 60 s, and Garrick fell. The hero only stood there. Balance `GuildMoves.POWER`, health and defence with real gear.
4. The new tests `_test_guild_hiring`, `_fight_beside`, `_test_guild_parties` in `tests/test_runner.gd` have never run to the end: the run was cut off after 57 s. Split `--guild` into parts that can run side by side (for example `--guild --part=skills|hiring|parties`) and add them to `check_bg.sh`.
5. The full suite has not run since commit 175f412. It must pass before any deploy.

## Still to build

- Elspeth's lines at events: 3 back with a finished quest, 5 sheet taken by another, 6 paid, 7, 8 trial, 9 rank up (4, 8 and 10 are hooked in; words in `data/npcs/guild_desk.json`).
- Movement "talk" of the two attendants (columns 28 to 39 of their sheets; `character_rig.gd` uses 28 for `fight` and 36 for `kneel`).
- `tools/kingdom_quests.py` strips tales with `k09_the_unwritten_crown` and adds back only those in `AFTERWARDS`: add the two attendants' last tales there.
- Sixth download part "guild": `tools/pack_vercel.py` (imports under `assets/guild/` and `assets/audio/guild/` into `guild.pck`; `split()`, `main()`, printed sizes) and `web/parts.js` (`window.kingdomGuild = lot(PLAN.guild, '/guild.pck');` after `kingdomFoes`). `scripts/ui/game_parts.gd` already asks for it. `assets/ui/guild` belongs to the kingdom part.
- Checks: hire, dismiss, lose, save and load; help at the gates; both maps; trials; contests; phone screenshots.
- Docs: `GUILD_WORDS.md` (written by `tools/guild_words.py`), `FUTURE_UPDATES.md` lines 17 to 20, `GUILD_PLAN.md`: voices and ultimate sounds are recorded.
- Then: full suite, web build, browser check, size numbers, commit, push, deploy both, check live, report.
- Seen once: a bright green strip at the lower edge of a wheat field near (2500, 4215) in the kingdom. Check whether it is old.

## Later, or waiting for the owner

- Codex's batch 10 (`docs/CODEX_ASSETS_PROMPT_10.md`, 70 pictures): bring it in when the owner says it is on GitHub; also the stat icons into character panel, bag and HUD. Its 16 quest things repeat many of the new quest icons: ask whether to drop them.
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
