# KINGDOM: improvement review

*17 December 2026 · for the owner, the team and ChatGPT*

> **The goal (owner, 17 Dec):** a dark, difficult, old-school fantasy RPG with a nostalgic dark-fantasy feel. Dangerous like Dark Souls: any enemy could kill you. Loot as rare as in Old School RuneScape, so every enemy stays worth hunting for a long time. And the armor you equip needs a major overhaul (the base outfits and the robes are fine).

**How this was made:** four specialist reviews (danger, loot, armor, look and sound) and a survey of the code, tests, content and project. They read the game's data files, code, docs and screenshots. Nobody played the game by hand for this review and the automated checks were not re-run, so the numbers are worked out from the data files.

## The short version

1. [High] **Blocking costs no health.** The round and kite shields stop 100% of a blow's damage. The only cost is stamina, which comes back fast once the shield is down, so a careful player can hide behind it.
2. [High] **Healing is generous.** 4 flasks of 40% that also refill when you die, a 25% heal on every level-up, food from about one kill in six, and revives in co-op.
3. [High] **You can out-level the danger.** Nothing lowers XP, loot or threat when enemies are far below you. A level-30 tank needs about 28 bandit hits to die.
4. [High] **Loot is rare, but there's nothing to chase.** No ordinary enemy can drop anything Rare or better. Shops and chests hand out the best items, even Harl's Black Pick, more easily than hunting does.
5. [High] **The armor you equip needs remaking.** Plate is a lumpy blob, chain looks like a knitted jumper, and neither has helmets, shoulders, gloves or boots. Rebuild them with the kit that made the base outfits and the robes.
6. [High] **Fixes made today aren't in the game.** A "lost character" save fix, an autosave leak and a zone-unloading fix sit on a branch that isn't merged.
7. [High] **The 3-friends milestone has never been played.** It's the spec's first goal, and the only real test of the difficulty in co-op.
8. [Medium] **Dark has turned murky, and the zones don't match.** By day the player is a black shape on a brown road. Inside, the Keep is clean cream stone with red carpets. There are only 3 music tracks, and some creature sounds are sci-fi.
9. [Medium] **The old-school RPG parts are missing.** There are no quests and no conversations. Enemies reach level 15, but armor requirements stop at 10.
10. [Medium] **Housekeeping is slowing everyone down.** GitHub's main is 22 commits behind, so ChatGPT sees the game as of 13 Dec. There are also 15 unmerged branches, 25 extra copies of the project and a 13,000-word handoff note.

<!-- page -->

## 1. Danger: can any enemy kill you?

**Short answer:** a mistake hurts, but a careful player is rarely in real danger, mostly because a shield takes all the damage and healing is plentiful.

| Enemy (level 4 unless noted) | Damage per hit | Hits to kill you at level 1 (tank / damage) | Your hits to kill it (tank / damage) |
|---|---|---|---|
| Bandit swordsman | 14-20 | 9-13 / 7-9 | 8 / 6 |
| Bandit with a pick | 22-30 | 6-9 / 5-6 | 8 / 6 |
| Marauder | 24-42 | 5-8 / 3-6 | 11 / 8 |
| Forest hound (level 3) | 8-15 | 13-17 / 9-12 | 4 / 3 |
| White Knight zealot | 15-26 | 7-12 / 5-9 | 10 / 7 |
| Knight crossbowman | 22 | 9 / 6 | 7 / 5 |
| Harl, the Gullet boss (level 6) | 34-55 | 4-6 / 3-4 | 64 / 46 |

*Unblocked hits. Tank = Vanguard with the Rusty Sword; damage = Martial with the Executioner's Greatsword. Arithmetic from the data files, not measured in play.*

**Already dangerous:** enemies swing fast, two can attack at once, red attacks can't be blocked, hounds and crossbowmen press from range, some call for help, death drops everything but your 3 best items, and enemies return when you rest.

**What makes it too safe**
- [High] **Shields take all the damage.** The round and kite shields stop 100% of a blow's damage (the buckler 80%). Each blocked blow costs about an eighth of your stamina, and holding the guard drains it slowly, but it refills at 35 a second once the shield is down.
- [High] **Healing.** 4 flasks × 40%, refilled at shrines *and when you die*. Every level-up heals 25%. Food or a potion comes from roughly one kill in six. The Mystic's Mend heals about 46 every 8 s. In co-op you're revived at 30%, and you only die when the whole party is down.
- [High] **Out-levelling.** No rule makes weaker enemies less rewarding or more dangerous. At level 30 the Vanguard has 306 health and takes about 28 bandit hits.
- [Medium] **The Vanguard is far tougher** than the others: 139 health at level 1 against 100, plus more armor.

**Changes to try** (numbers in data files, easy to undo)
- Shields let 15% through (round and kite 1.0 → 0.85). (S)
- 3 flasks of 30% each; you decide whether dying refills them. (S)
- Ordinary enemies hit 15-20% harder (bandits, zealots, hounds). (S)
- Food and potions heal less; Mend every 12 s instead of 8. (S)
- A level-difference rule: enemies 5 or more levels below you give little XP and no gear. (M)
- Hound packs of 4-5, and packs may attack 3 at once. (M)
- Then judge it with 3 players: co-op changes the danger (revives, split attention).

<!-- page -->

## 2. Loot that lasts

**Short answer:** gear drops are already rare, but ordinary enemies have nothing rare to chase. Shops and chests give out the best items more easily than hunting does.

**What's built:** an enemy drops only the gear it visibly carries: a 3% Common or 1% Uncommon piece per kill. Creatures drop only body parts. Only named enemies and bosses can drop Rare or better, and there are just 3 unique items: Hobb's Noose, Harl's Black Pick (about 1 per 72 Gullet runs) and Odo's Gatebar. A beam and a sound in the item's rarity colour already mark a drop.

- [High] **Nothing to chase on ordinary enemies.** 22 of the 41 enemy types can never drop anything Rare. A bandit's best drop is his own steel sword, at 1 in 113 kills. A wolf's rarest part comes about 1 in 3.
- [High] **Shops and chests beat hunting.** Shops and chests leave out only Legendary-only items. The Soul Broker (4 random Rare-or-better pieces per rest, at 3x price) stocks Harl's Black Pick about once every 27 rests. That's about 25 Gullet runs of souls, against 72 runs to farm it. Highcrown's chests refill on every rest: one sweep gives about 7 Rare-or-better items.
- [High] **The best armor drops in zone 1, and level requirements aren't enforced.** Several White Knight looks at the outpost carry level-10 plate. The game shows "Requires level 10" in red, but a level-1 character can still wear it.
- [Medium] **Rares barely matter.** A Rare's one bonus adds about 1-2.5% damage at low level. Weapon damage in a fight ignores item level, though the tooltip shows it scaled. Only Hobb's Noose has a special effect.
- [Medium] **Nothing remembers the hunt.** There are no kill counts and no record of finds, and no message for a rare find when you play solo.
- [Medium] **Thin item list.** There are 63 equipment bases, none above level 11: no metal helms, 1 shoulder piece and 2 rings. The Mystic's cloth gear never drops from a kill. Coins run out of uses after about 7,600, souls have one use (the Soul Broker), and materials only sell.

<!-- page -->

### Loot that lasts: a proposal (yours to approve; nothing is built)

- **Five tiers on every enemy:** always, common (1 in 2-10), uncommon (1 in 11-49), rare (1 in 50-499) and very rare (1 in 500-5,000). At about 130 Gullet kills an hour, 1 in 1,000 is about 8 hours of hunting.
- **A pouch on every humanoid** for small hidden things: charms, rings, keys, purses, trophies. It's the one exception to "drops only what it carries", and needs your OK. Weapons and armor still come only from visible gear, and a very rare drop is an Epic copy of what it holds. Creatures stay strict: body parts only, with rare parts that are worth having.
- **Stray finds:** a small shared pool every humanoid can roll into (about 1 in 150). It holds a heavy purse, a key to one locked strongbox in the zone, a Rare ring or amulet, and one very rare item per zone.
- **A tally:** kill counts per character, and every Rare-or-better find with the kill it came on. Unfound entries show "?", and losing an item on death never erases its entry.
- **Rares that matter:** rarity raises base stats (+10/20/35/50%), item level counts in a fight, and every Legendary gets an effect. Shops and chests never stock uniques or stray finds.

| Tier | Bandit swordsman | Forest hound | White Knight zealot |
|---|---|---|---|
| Common | scrap leather, coins, rope, bread | meat, pelt, fangs, claws | tabard scraps, coins, Order Seal |
| Uncommon | his own gear (1 in 33) | Thick Matted Pelt (1 in 25) | his own gear (1 in 33) |
| Rare | *Pawned Signet*, a pouch ring (1 in 300) | *Split Hound Fang*, a neck charm (1 in 200) | *Penitent's Cord*, a pouch charm (1 in 250) |
| Very rare | *Loaded Knucklebones*, a trophy (1 in 1,000); an Epic steel sword (1 in 2,500) | *Ash-Grey Wolfskin*, an Epic cloak (1 in 1,500); *Old Pack-Leader's Skull* (1 in 5,000) | an Epic weapon (1 in 2,000); *Red-Cross Pennon*, a trophy (1 in 4,000) |

**Steps:**
1. Close the shortcuts: no uniques in shops or chests. Give Highcrown's chests fixed tables, and enforce level requirements. (S)
2. Make rarity matter, so item level counts in a fight. (M)
3. Add the pouch lines, the stray finds and the three example tables, then playtest. (M)
4. Build the tally and the quiet chat line. (M)
5. Write tables for the other 38 enemies, zone by zone. (L)
6. Add things to spend on: a bounty board for materials, a trophy shelf at the camp, special consumables. (M)

<!-- page -->

## 3. The armor you equip

**Your call today:** the base outfits look okay and the robes are fine; almost everything else you equip needs redoing. The armor review agrees and found why.

![Equippable armor today (15 Dec renders). Top row: chain, then plate. Bottom row: leather, made with the character kit, then the old wizard tunic.](armor_now_2026-12-15.jpg)

**What's there:** 24 armor items: leather 6, chain 4, plate 2, wizard 6, Mystic robes 6. Chain and plate have no helmet, shoulders, gloves or boots with a model (the mail gauntlets and chausses exist only as data). Only chain (level 5) and plate (level 10) have a level requirement, and it isn't enforced. A level-15 character has nothing newer than level 10. Tier 2 (levels 8-15, decided 29 Nov) isn't built, and its reference sheet was never saved to disk.

**Why the robes work and the rest doesn't:** the base outfits, the robes and the leather set are built with the same character kit as the bandits and White Knights: laced necklines, belts and buckles, seams, painted wear, one shared hand-painted texture. Chain, plate and the old wizard set come from an older tool that wraps tubes around the body and paints them with noisy textures.

- [High] **Plate is a lumpy, pale-blue blob:** no readable breastplate, shoulders or greaves, and the legs look like a sack.
- [High] **Chain is a flat grey tube** that reads like a knitted jumper, with no collar or coif.
- [High] **Nothing to aspire to.** No gear gets bigger, darker or more battered with level, though the spec asks for spikes, skulls, chains and torn banners.
- [Medium] **The old wizard tunic and robe** are saturated royal blue with a gilded-looking trim, which fights the dark palette.
- [Medium] **Fit.** Hips and knees stretch in crouches, mail leggings drag in rolls, and skin shows between boots and breeches on the slender body.

**Plan**
1. Lock the list: one item per slot per tier (tier 1 for levels 1-7, tier 2 for 8-15) and save the tier-2 sheet. (S)
2. Rebuild chain and plate with the character kit: hauberk and coif, breastplate, greaves, pauldrons, helm, gauntlets and sabatons. Done when they stand beside the Vanguard's base look with no drop in quality, and stay clean in run, roll, attack and death. (L, 3-4 sessions)
3. The ladder: tier 2 and up get thicker pauldrons and taller helms, then spikes, chains, skulls and torn cloth as add-on pieces. Done when levels 1, 8 and 15 look clearly different side by side. (L)
4. A fit pass on both bodies, with the 432-outfit armor check. (M)

**Ways to build it:**
- A: keep building in code, but with the character kit. Recommended: it's safest for the skeleton and animations, though curved plate and spikes take extra rounds.
- B: model in Blender with baked hand-painted textures. Best detail, but it needs a modelling and skinning pass.
- C: AI image-to-3D plus cleanup. Fast drafts, but costly cleanup and style drift.
- D: the kit for the body, with Blender-made helms, pauldrons and spikes.

An untracked plate experiment from 15 Dec (`assets/armor/`) hasn't been looked at in the game yet; judge it before choosing.

<!-- page -->

## 4. Dark, old-school look and sound

**Works:** the Tithelands' fog and cold grey-green palette. Nights with a low moon, mist and a few lanterns. The darker Gullet after its overhaul. A minimal HUD. Ambience beds for wind, rain, forest and cave.

![Daylight at the crossroads (13 Dec): the player is a black shape on a brown road.](crossroads_day_2026-12-13.jpg)

![Inside the Keep (3 Dec): clean cream stone, bright red carpets, checkered floors.](keep_inside_2026-12-03.jpg)

- [High] **Dark has turned murky.** By day the road, the ground and the player crush into brown-black. Dark Souls reads as dark through contrast and rim light, not flat darkness. Fix: lift characters and enemies a little, add a faint cool rim light, make roads one step lighter. (S-M)
- [High] **The zones don't match.** Highcrown is clean, bright cream stone with saturated red carpets and checkered floors, and the Gullet is all amber. Fix: one palette everywhere. Dirty and darken the castle stone, use rust-red carpets and worn flagstones, and add cold fill light in the Gullet. (M)
- [Medium] **Music and sound.** There are 3 tracks for three zones and a dungeon: every zone plays the same forest theme by day and the same lament at night, music stops underground, and the boss track is a bright stand-in. Highcrown, the Gullet and the Mire have nothing of their own. Missing sounds: footsteps per surface, grunts, a death sting, fire, a bell, a hound howl. Some creature sounds are sci-fi "alien" effects. (M)
- [Medium] **The UI looks modern.** Its fonts come from Windows (Palatino or Georgia), so it changes from PC to PC. The bars are flat, and the shrine text is big flat yellow. Fix: bundle one free old-style font and add worn iron or parchment frames. (M)
- [Low] **"Nostalgic" isn't visible yet.** It reads modern-dark. A subtle PS2-era filter (grain, softness) is an option: your call. (S)
- [Low] **No screenshots of the menus, inventory or death screen** are on file. Take a set so the UI can be reviewed. (S)

<!-- page -->

## 5. Content, stability and code

**Old-school RPG content**
- [High] **No quests and no conversations.** There is no quest system and no way to talk to anyone. The spec wants "a few cryptic NPCs", and both the outpost truce and the subclass trials need quests. (L)
- [Medium] **Gear stops at level 10, enemies reach 15.** The Tithelands, Highcrown and the Sallow Mire hold 41 enemy types from level 4 to 15, but the last armor requirement is plate at level 10. The cap is 30.
- [Medium] **3 of 9 subclasses** are built. Souls and materials have little to spend on.

**Stability and multiplayer**
- [High] **Fixes stuck on a branch.** The bug-fix branch from today (`known-bugfixes`) holds four fixes that aren't in the game: a character whose plain save file is gone is found in its hashed file again (a "lost character" bug); autosave no longer piles up timers; a check no longer writes into real saves; leaving a zone frees what it half-loaded (1,429 leftovers → 0). Merge it. (S)
- [High] **The milestone hasn't been played** (3 friends clear the Tithelands and the Gullet over the internet), and the 3-player tuning was skipped.
- [Medium] **Gamepad never tested.** Network trust is still open: the host accepts item data from players. That's fine with friends, but not with strangers.
- [Medium] **The friends build is 602 MB** (191 MB in November). The export takes everything except tests. That includes about 590 pictures from docs/ and reports/ imported as game textures, the Terrain3D add-on (94 MB) used only by an experiment, the old photo textures kept beside the painted ones (63 MB) and a 21 MB WAV. Leave them out. (S)

**Code**
- [Medium] **The big files keep growing.** `player.gd` was 2,273 lines when the split was planned; it's 3,032 now. `enemy.gd` has doubled to 2,468, and `castle_dressing.gd` is 4,383. Big files make every change slower and riskier, and make parallel sessions collide. Split them, with the checks as the safety net. (M)
- **Good:** 65 automated checks and 92 picture scripts. The class and fight checks stopped failing at random on 16 Dec. The frame rate is much better since 13 Dec (camp hearth 37 → 80 FPS, crossroads 58 → 80).

<!-- page -->

## 6. How the work is organised

- [High] **GitHub's main is 22 commits behind.** The Vanguard look, the new White Knight looks, the Poacher, the check fixes and your playtest result aren't on main. So ChatGPT sees the game as it was on 13 Dec, and the last game report is from 13 Dec. Bring finished work to main and push after every session. (S)
- [Medium] **15 unmerged branches and 25 extra copies of the project** sit on disk, most from finished work. Merge or retire each branch, then delete the finished copies. That needs your OK, because a few hold unfinished work. (S-M)
- [Medium] **The handoff note isn't a handoff any more.** HANDOFF.md says "one screen on purpose" but runs to 13,200 words (about 30 pages). It still says "Updated 2026-11-25", lists one entry twice, and its Gullet line says "next: area 3" though areas 3-8 have pictures. Every session reads it first. Move the history to a separate file and keep one page of "where we are". All the docs together come to about 255,000 words in 72 files. (S)
- [Medium] **The design inbox has no "Filed" section.** All 21 entries sit under "Waiting", though 13 are done. That makes the decided-but-unfinished ones easy to miss: the armor redesign, armor tier 2 and 12 of the 16 prop groups. (S)
- [Low] **Experiments live in the main project** (Witch-Hunter, Hunter Atlas, Terrain3D). The 16 Dec audit says to park them; move them to their own branch. (S)
- [Low] **An unrelated folder** (`awesome-free-llm-apis`, a list of free AI services with its own AI instruction file) sits inside the game folder. Move it out. (S)
- [Low] **Speed versus focus.** There were 465 commits in a month, most of them art passes. The spec's milestone and the 22 Nov plan to "stop adding, stabilize, and play" are still open.

<!-- page -->

## 7. Suggested order

1. **Catch up and clean up** (1 session). Merge the bug-fix branch, bring finished work to main and push, and make a fresh game report. Shorten HANDOFF, tidy the inbox, and retire finished branches and copies with your OK.
2. **Danger pass, then the milestone run** (1 session, then an evening with friends). Change the shields, flasks, out-levelling and damage numbers. Then 3 friends play through the Tithelands and the Gullet.
3. **Loot that lasts** (2-3 sessions). Quick fixes come first: no uniques in shops or chests, and enforced level requirements. Then you approve the table design, and we build the rare tiers, the pouch, the stray finds and the tally.
4. **Armor overhaul** (5-7 sessions). The list first, then chain and plate on the kit, then the tier-2 ladder, then the fit pass.
5. **Look and sound** (2-3 sessions). Readability, one palette across zones, music for each zone, the missing sounds and a bundled font.
6. **The old-school RPG layer** (later). Quests and short, cryptic conversations, plus content and gear for levels 10 to 30.

## Decisions only you can make

- **Danger:**
  - Should shields let some damage through?
  - 3 flasks or 4, and should dying refill them?
  - Keep 3 items on death, or fewer?
  - Should zone 1 stay dangerous at a high level?
  - Is the Vanguard meant to be this tough?
- **Loot:**
  - Allow the pouch exception to "drops only what it carries"? **Answered 2026-12-26: no.**
  - Creatures: body parts only, or a very rare find in the belly?
  - The Soul Broker: keep his random stock without uniques, or sell consumables only?
  - In a party, does a very rare drop roll once for the group or once per player?
  - A quiet chat line for a rare find, or silence?
  - Do you want the tally, a trophy shelf and a bounty board?
- **Armor:**
  - Which way to build it? (A is recommended.)
  - Do "the robes" mean the Mystic robes only, or the old blue wizard set too?
  - May players wear the White Knights' red cross on tier-2 armor?
  - Simple and grounded, or spikes and skulls at higher tiers?
- **Look and sound:**
  - How dark: Dark Souls dark, or moody?
  - Highcrown warm and safe-feeling, or cold and hostile like the rest?
  - A retro filter, yes or no?
  - Music: orchestral dirge, folk, or drones?
  - A parchment-and-iron UI, or keep it plain?
- **Housekeeping:** OK to merge the bug-fix branch and retire the finished branches and copies?
