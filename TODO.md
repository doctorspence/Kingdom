# TODO: Build Plan

Each phase must be playable before the next one starts. After each phase I tell you how to run it and what to test, then wait for your feedback.

Legend: `[x]` done · `[ ]` to do · 🧪 = something for **you** to test

**First milestone: 3 friends can clear one zone and one dungeon.**

> **Where we are (2026-11-22):** Phases 1-15 are built and all automated checks pass. Waiting on **your playtest** (every 🧪 line below) and the 3-friends milestone. The order of work is in [`PRIORITIES.md`](PRIORITIES.md); how to resume is in [`HANDOFF.md`](HANDOFF.md). The class overhaul in [`CLASS_PLAN.md`](CLASS_PLAN.md) is paused after the first three subclasses.

---

## Phase 1: Setup ✅
- [x] Install Git 2.56.1 and Godot 4.7.2 (winget); desktop shortcuts
- [x] Project structure and `project.godot` (Forward+ renderer, Jolt physics)
- [x] `DESIGN.md`, `TODO.md`, `ART_NEEDS.md`, `README.md`, `assets/CREDITS.md`
- [x] Dark look test map: overcast sky, volumetric fog, filmic tone mapping, desaturation, ambient occlusion, a warm shrine light
- [x] Git repository and first commit
- [x] 🧪 Open the project, press F5, and check the mood of the test map

## Phase 2: Player controller ✅
- [x] Stand-in player model on the standard humanoid skeleton (Quaternius mannequin, CC0), with idle/walk/run/sprint/jump/roll/death animations, instead of a capsule
- [x] Input map (mouse & keyboard + gamepad), defined in `game/core/input_setup.gd`
- [x] Graybox test level (`levels/sandbox/movement_test.tscn`): slopes, stairs, crates, doorway, low tunnel, a fall-test ramp with 4/6/10/16 m ledges
- [x] Over-the-shoulder camera (mouse and stick) that doesn't clip through walls
- [x] Weighty movement: walk, run, sprint, acceleration and turning (wide turns while sprinting)
- [x] Jump with short i-frames; fall damage; hard landings stumble
- [x] Dodge roll with i-frames; roll speed from equip load (F3 cycles light / medium / heavy / overloaded)
- [x] Stamina: costs, regen delay, sprint lockout after running dry
- [x] Lock-on toggle, target switching (mouse wheel / stick flick), breaks at 25 m or 2 s out of sight; soft-target finder ready for attacks
- [x] Training dummies (static, walking, far away, behind a wall)
- [x] Minimal HUD: health and stamina bars, lock-on marker, F1 controls, F2 debug info
- [x] Placeholder death: falls can kill you, respawn after 3 s
- [x] Automated check `tests/movement_check.gd` (speeds, roll distances, jump height, fall damage, lock-on): all pass
- [x] 🧪 Run around, roll, jump, sprint until out of stamina, lock onto dummies, jump off the ledges
- [ ] 🧪 Try a gamepad if you have one (not tested yet; I have no controller here)

## Phase 3: Combat core ✅
- [x] Data files: `data/weapons/weapon_rusty_sword.tres`, `data/shields/shield_round_wood.tres`, `data/enemies/enemy_marauder.tres` (every attack's timing, damage and reach is editable)
- [x] Sword moveset: 3-hit light combo, chargeable heavy, running attack, rolling attack
- [x] Hit detection (reach + swing arc), damage, crits, hit-stop, camera shake
- [x] Shield block (stamina drain, guard break), parry (timed block, no mashing), riposte (3× crit, invincible)
- [x] Poise and stagger (players and enemies)
- [x] Blood spurts and fading splatter decals (gore setting ready)
- [x] Floating damage numbers (H/N toggles); enemy health bars when hurt or targeted
- [x] Flasks (4, heal 40%, can be hit mid-drink), refilled at the test shrine
- [x] Enemy: Dark Ages Marauder (stand-in mannequin, rust-red) with sweep (parryable), delayed overhead (parryable), crushing blow (unblockable, red glow); circles you between attacks; gives up and walks home past 30 m
- [x] Resting at the shrine: heal, refill flasks, set respawn point, revive enemies
- [x] Death → respawn at the last shrine
- [x] Automated check `tests/combat_check.gd`: all 18 pass (combo, charge, block, parry→riposte, roll through, unblockable, guard break, stagger, flask, shrine)
- [x] 🧪 Fight the Marauder: dodge, block, parry, riposte, drink flasks, die and respawn
- [x] Limit enemies to 2 attackers per player (Phase 8)
- [ ] Later: hit-stop is per character already; check it feels right with lag in Phase 4

## Phase 4: Multiplayer ✅
- [x] Main menu: name, Host (or play alone) / Join by address / Quit; shows your LAN address; remembers name and last address
- [x] Host-and-play server (ENet, UDP port 31415, up to 10 players)
- [x] Players spawn at spawn points and sync (position, facing, animations, health, state); name tags over friends
- [x] Enemies run on the host and sync to everyone (position, animation, health, red glow, white glint)
- [x] Combat sync: your hits on enemies show instantly and the host applies them; enemy blows go to the victim's own game, which decides (rolled through, blocked, parried) and reports back
- [x] Downed state (20 → 12 → 6 s bleed-out, crawl) and revive (hold Interact 3 s, costs the reviver a flask, back up at 30%); solo = instant death
- [x] Party frames (name, health, DOWN timer) and text chat (Enter)
- [x] Enemy health ×(1 + 0.6 per extra player), poise ×(1 + 0.25 per extra player)
- [x] Resting: blocked while an enemy is fighting you nearby; brings back enemies that aren't mid-fight
- [x] Esc menu: Resume / Leave game
- [x] Automated 3-player check (`tests/run_net_check.ps1`): 3 copies connect, hit, block, go down, revive and chat. All correct
- [x] Export a Windows build for friends: `build/Kingdom-windows.zip` (39 MB: Kingdom.exe + HOW TO PLAY.txt). Not in git; re-export any time
- [ ] 🧪 3 game windows on one PC, then a real test with friends over the internet
- [ ] Later: show ping in the debug info; a "kick player" option for the host

## Phase 5: Classes ✅
- [x] Character creator in the main menu: name, class (with role, story, passive, abilities), body (broad/slender), face (face kit, 2026-12-25 🧪); remembered
- [x] Character select screen, step 1 (`CHARACTER_SELECT_PLAN.md`): one screen in the Character tab's look; saved characters left, the hero in 3D in a torch-lit hall, details or creator + World right, Enter World. 🧪 Click through your characters, make one, host and join
- [ ] Character select steps 2-5: right-frame stats, delete/rename, saved-world picker, portraits and class crests, polish
- [x] Bulwark (Resolve), Lamplighter (Oil), Headsman (Tally notches): 6 abilities each with cooldowns, costs and unlock levels (1/3/6/10/15/20); hotbar 1-6 or hold LT + face buttons
- [x] New weapons: Executioner's Greatsword, Lantern-Staff (2-handed, own movesets, stat scaling)
- [x] Aimed heals: Kindle lobs an ember to the center dot (can miss), Vigil Lantern / Snuff / Beacon land where you aim, Pyre around you
- [x] Threat table (Bulwark 2.5×), taunts (Challenge, Rallying Bellow), heals make a little threat, Flare/Feint drop threat; enemies switch at +10%
- [x] XP from kills shared in full within 50 m; levels 1–30; stats grow per class (health, stamina, damage, armor)
- [x] Talent trees: 12 per class in 3 rows (row 2 at 3 points, row 3 at 6), 1 point per 3 levels, T to open, free reset at shrines
- [x] Status effects: bleed, poison, frost buildup meters on players and enemies; slows; buffs/debuffs (Unbroken, Red Mist, Rallied, Sanctuary...)
- [x] Damage math from DESIGN.md 5.12: stat bonus, crit from Agility, armor reduction
- [x] Everything works in co-op: heals, buffs, taunts and statuses reach friends and the host's enemies
- [x] Automated `tests/class_check.gd`: all 28 pass (every ability of every class, XP, levels, talents, threat)
- [x] 🧪 Play each class against a group of enemies, with and without a friend
- [ ] Later: bosses switch targets only at telegraphs (Phase 9, with the boss); characters and levels are saved in Phase 6
- [ ] Later: real ability icons (your AI art), real casting animations

## Phase 6: Loot ✅
- [x] 32 base items in `data/items/` (7 weapons, 3 shields, 15 armor pieces, jewelry, consumables, the legendary Hobb's Noose); rarity colors; item level; Rare+ random bonus rolls (`data/balance/loot.tres`)
- [x] Loot tables (`data/loot/`): drop chance, item count, item level, rarity weights, coins, souls; named-unique and guaranteed-rarity support for Phase 8–9
- [x] Grid backpack (10×6, items take shapes, consumables stack) and equipment: 10 armor/jewelry slots + two weapon sets (X / D-pad right swaps)
- [x] Gear changes stats, armor, poise, speed, stamina regen, status resistance and equip load (roll speed); weapon bonuses add bleed/poison/frost on hit
- [x] Tier 2 weapons, three for each Martial path (2026-12-28, `spec_weapons_check`, `CLASS_PLAN.md`) 🧪
- [ ] Tier-two enemies who carry the tier 2 weapons and drop them (owner, 2026-12-28); until then the weapons only come from F12
- [x] New weapons: Woodcutter's Axe (bleeds), Flanged Mace (ignores 30% armor), Boar Spear (long thrusts), Hunting Bow (arrows; hold to draw); Kite Shield, Iron Buckler
- [x] Drops glow on the ground (beam by rarity); pick up with E; drop items for friends from the inventory
- [x] Need / Greed / Pass rolls for Uncommon+ with 2+ players nearby (30 s); winner's drop is reserved; coins, souls and XP shared in full
- [x] Old Wenna (coins: buy consumables and gear, sell, buy back); the Soul Broker (souls vendor) was removed 2026-12-26
- [x] Shrine menu: Rest / Bank. Bank 12×4, more rows for coins, safe and saved with your character
- [x] Characters saved on your PC (`%APPDATA%Godotpp_userdataKingdomaracters`): class, level, XP, talents, gear, backpack, bank, coins, souls. Autosave every 5 min, on rest, level-up and leaving. Continue a saved character from the main menu
- [x] Automated `tests/loot_check.gd`: all 23 pass; 3-player check now also covers loot rolls and pickup
- [x] Old-school drop tables: one roll out of 128 per kill, a line for each worn piece (2026-12-30, `DROP_TABLES.md`)
- [ ] 🧪 Farm bandits and White Knights: does gear drop often enough, or too often?
- [x] Enemies drop only what they carry (2026-11-29, `LOOT_PLAN.md`): a loot file per enemy in `data/loot/enemies/`, creature materials, chances in `data/balance/enemy_loot_rules.tres`, `tests/enemy_loot_check.gd`
- [ ] 🧪 Kill bandits, Knights and wolves for a while: does gear feel rare but reachable? Do the materials feel worth picking up?
- [ ] Owner to answer `LOOT_PLAN.md` open questions (player crossbow, uses for materials, the Gullet's Black Pick on the Captain and Rook)
- [x] 🧪 Farm the arena, roll for loot with a friend, quit and reload your character
- [ ] Later: move items around inside the backpack by hand; drops don't show for players who join after they fell; real item icons

## Phase 7: Death system ✅ (waiting for your test)
- [x] Keep your 3 most valuable items (by sell value; equipped ones stay equipped); everything else, all coins and all souls drop as a glowing pile where you died (no map marker)
- [x] Only you and your party can recover it; whoever picks it up, it all goes back to you (backpack, then bank, then at your feet)
- [x] Piles last 60 minutes (`Loot.pile_minutes`, a server setting); dying again before you recover it destroys the old pile for good
- [x] Boss-room deaths put the pile at the boss door (`game/world/boss_room.gd`, used in Phase 9); fall deaths at the last safe ground
- [x] Respawn at the last rested shrine; the bank and flasks are never lost; your character saves right after dying (no quitting to dodge it)
- [x] Automated `tests/death_check.gd`: all 11 pass; 3-player check: a friend recovers your pile and it comes back to you
- [x] 🧪 Die with good gear, run back, recover it; die twice to lose it; have a friend recover your pile

## Phase 8: First zone (the Tithelands) ✅ gray-block pass (waiting for your test)
- [x] Gray-block layout (`levels/tithelands/`): Crossroads start, the old road north with the White Knight checkpoint and tithe barn, farms and the burned hamlet, the river with a broken bridge and a ford, the Mill and Hobb's camp, east woods with the raider camp and watchtower, the quarry down to the Gullet's mouth, Highcrown in the northern fog. Art pass comes later (needs download permission)
- [x] 3 enemy types: Dark Ages Marauder (bleed sweep), White Knight Zealot (sword and shield, blocks, blows a horn, martyr's fury when an ally dies), Gaunt Hound (fast packs, bleeding bites, howls)
- [x] Senses: a sight cone and range (halved at night), hearing (doubled when you sprint, roll or attack); patrols on routes; callers bring the rest of their kind; at most 2 enemies attack you at once
- [x] Spawn points with spawn tables (`data/spawns/`): rerolled when anyone rests, except fights in progress and spots within 30 m of a player; extra spawns for 3+ and 6+ players
- [x] Named rare: Hobb the Unhanged (5% at his camp), name over his health bar, guaranteed Hobb's Noose and better loot
- [x] 3 shrines (Crossroads, Mill, Quarry): rest, **travel**, bank. Walking near a shrine finds it; travel to any shrine you've found (not with enemies on you)
- [x] Fog-of-war map (M): clears as you explore, shows found shrines, your party and you; saved per character, per world; you come back at the last shrine you rested at
- [x] Day/night: 48 minutes (32 day, 16 night), cold moonlit nights where enemies see half as far; your belt lantern lights up at night. Rain showers come and go
- [x] Ladders (watchtower, quarry), a one-way gate that loops back from the watchtower, slow wading through the river
- [x] World save/load (host): pick a world name in the main menu. Saved: time, weather, opened shortcuts, death piles and their timers. Every 5 minutes and when you leave. Friends joining see existing piles
- [x] Automated checks: `tests/zone_check.gd` (34 pass), `tests/enemy_check.gd` (13 pass), all earlier checks and the 3-player check still pass
- [x] Feel pass: faster run/sprint/lock-on, quicker rolls, attacks 20% faster (`attack_speed` in `data/balance` tuning); zone compressed to 364 m, roadside clutter, more trees and rocks, 9 extra encounters
- [ ] Zone music and ambience (needs your OK to download CC0 sounds)
- [ ] 🧪 Explore the whole zone with friends; find the shortcut; hunt Hobb; play through a night (F5 skips 3 hours, F6 toggles rain)

## Phase 9: The Gullet (cave dungeon and boss) ✅ gray-block pass (waiting for your test)
- [x] Entrance moved to flat ground beside the Quarry Shrine with an amber light beam and an always-visible map dot (the first spot was buried on a steep pit wall); the quarry pit is now shallower and gentler so you can walk out
- [x] The Gullet (`levels/tithelands/props/gullet.tscn`, carved by `game/world/gullet.gd`): built underground beneath the quarry. Enter by the **Descend into the Gullet** door at the cave mouth (E); climb back out at the entrance hall. Entrance hall, bone gallery, cistern, shrine alcove, then the fog gate and Brother Tallow's chapel. Dark and candle-lit; your belt lantern lights underground
- [x] Fourth shrine, the **Gullet Shrine** (rest, travel, bank), 38 m from the boss so he comes back when you rest
- [x] Fog gate: walk through the mist (E) to enter; it turns solid while he fights and opens when he dies or the fight ends. He only wakes once you step inside his arena
- [x] Boss: **Brother Tallow, the Candle-Saint** (`data/enemies/enemy_tallow.tres`). Phase 1: flail sweep (parryable), red overhead slam (unblockable), wax spit (blockable, slows). Phase 2 under 50% health: he sets himself alight, moves 25% faster, calls Candle Acolytes, and adds a fire slam and burning ground (`game/enemies/fire_patch.gd`)
- [x] Boss rules: huge poise (breaking it = stance break, he kneels 3 s, open to a riposte); each parry chips 90 poise; switches target only as an attack begins (taunts take effect at his next attack); boss bar at the bottom of the screen with a phase marker
- [x] Candle Acolytes (`data/enemies/enemy_acolyte.tres`): weak fanatics in packs; extra packs spawn for 3+ and 6+ players; boss health x(1 + 0.8 per extra player in the arena), counted when the fight starts, and more acolytes join in phase 2
- [x] Boss loot (`data/loot/loot_tallow.tres`): 2-3 items (one Rare or better, small chance of Legendary) plus the unique Tallow Crown, 300-450 coins, 600-800 souls
- [x] First kill sets the `gullet_boss_killed` world flag (saved with the world) and opens a long shortcut corridor from the chapel back to the entrance hall; he still respawns on rest. Dying in the arena puts your pile at the boss door
- [x] Automated `tests/boss_check.gd`: all 29 pass; zone, enemy, combat, death and the 3-player checks still pass
- [ ] Tune for 3 players (needs real playtesting: boss health, damage, acolyte counts)
- [ ] Later: real cave art, a more winding layout, a boss track, candle-wax visuals on the boss
- [ ] 🧪 **Milestone: 3 friends clear the zone and the dungeon** (use the Descend door at the quarry cave mouth)

## After Phase 9: feel and combat corrections ✅ (you said it feels good)
- [x] Enemies are solid and spread evenly around the player; an enemy with a friend in the way waits instead of swinging
- [x] Nioh 2-style movement: run 6.8, sprint 9.6, lock-on strafe 5.0, much snappier acceleration and stopping; legs cycle faster with longer strides
- [x] Elden Ring-style extra attacks for every weapon: jump light/heavy, plunging attack, guard counter, running heavy, rolling heavy, backstep attack (plus the existing light, heavy, running and rolling)
- [x] A quick sideways mouse flick lets go of the lock-on
- [x] `tests/moves_check.gd` (extra attacks, lock-on flick, enemy spacing) added; every check passes, including the 3-player run
- [x] 🧪 Try the new attacks and enemy spacing against a group of enemies, with a friend

## Combat rhythm pass (Sekiro / Nioh 2-style timing) ✅ built 2026-11-22 (waiting for your test; rules in DESIGN.md 5.4-5.5.1)
- [x] Deflect = a timed guard, one press per blow; mashing shrinks the window, a clean deflect resets it and gives 8 stamina back
- [x] Enemy **balance** bar (amber, under the health bar and the boss bar); hits and deflects drain it, it refills slowly after a pause (slower when hurt); empty = off balance, open to a riposte (gold diamond)
- [x] Deflecting the last blow of an enemy attack makes it recoil (your opening); every blow of a string glints white
- [x] Enemies raise their guard after 2 hits in a row and strike back out of it; flanking gets past the guard; a hit delays the enemy's next swing a moment
- [x] Enemy strings (a second attack straight after the first) and delayed swings (a held wind-up), per enemy
- [x] **Steady**: tap guard at the small blue glint as your swing recovers, get 60% of its stamina back
- [x] Perfect dodge ("Evaded"): stamina back, the next blow hits harder and shakes balance more; attack or guard out of the end of a roll; a blocked blow shoves you back
- [x] **Step-in**: perfect-dodge a red attack by rolling toward the attacker and it loses 45% of its balance and recoils; **counter hits** (striking during a wind-up) do ×1.5 balance damage
- [x] The stamina bar outlines itself when Steady is ready, and flashes when Steady or a perfect dodge lands
- [x] `tests/combat_check.gd` covers all of it; `tests/visual_tempo.gd` takes screenshots
- [x] **Pass 3:** warning sounds on white glints and red attacks; deflects in a row clang higher; **Flawless** (deflect every blow of a string, the last one hits balance twice); breaking balance cracks and jolts the screen; a clean hit during your light attack's wind-up **interrupts** it (heavies power through)
- [x] **Pass 4:** attack reach (a swing at someone a step out of reach closes up to 1.2 m and lands); enemies read a turtle (block two blows in a row and the red or heaviest attack comes next)
- [x] Heavy attacks wind up slower (about 0.5 s raise); jumping light and heavy attacks swing **downward** (overhead chop / overhead slam into a crouch), plunges use the slam too (owner's request 2026-11-24)
- [x] Danger effects: heartbeat, muffled sound, colour drain, hard breathing (`game/player/danger_sense.gd`, `tests/danger_check.gd`)
- [ ] 🧪 Get hurt by a bandit with sound on (headphones if you can): does the heartbeat start at the right moment, and is it too loud, too quiet or annoying? Empty your stamina and listen to the breathing. Can you still see and hear the attack warnings? (Off by default since 2026-12-27: turn it on in Settings > Gameplay.)
- [x] Enemies live with each other: (silent: speaking removed at the owner's request) gestures, visits, shared moves, cover, nerve, fetching help, searching; blows shove bodies (`ENEMY_LIFE_PLAN.md`, `tests/mind_check.gd`)
- [ ] 🧪 Watch a bandit camp from cover for a minute, then fight it. Do they seem to work together, without a word? Does a bandit running for help feel fair? Do hits feel heavier, or too sticky?
- [ ] 🧪 Fight the Marauder and a group of bandits (with sound on): deflect a two-hit string in rhythm and listen for the rising clang, break a bandit's balance and riposte, try Steady during a combo, perfect-dodge a Captain swing. Tell me if the windows feel too tight or too loose, and whether enemies guard too often (numbers: `data/balance/player_tuning.tres` "Timing and rhythm", each enemy file "Balance and tempo")

---

## Phase 10: Audio ✅ (built; waiting for your listening test)
- [x] 1. Sounds downloaded (you approved 2026-11-21): 321 CC0 files in `assets/audio/` (sfx, ambience, music), all logged in `assets/CREDITS.md`. Got from OpenGameArt because Kenney's site blocks scripted downloads. Later also: a CC0 horn and a wind loop.
- [x] 2. Audio setup: buses Master, Music, Effects, Ambience, Interface (`game/audio/audio_manager.gd`, autoload `Audio`); volume sliders under a **Volume** button in the main menu and the Esc menu, saved in `settings.cfg`; `tests/audio_check.gd` passes. 🧪 Open the menu and check the sliders feel right (nothing plays yet, so you can't hear a difference until step 3)
- [x] 3. Combat sounds, first pass: swings (light, heavy, dash), flesh hits and crits, block and parry clangs, rolls, jumps, landings, footsteps, hurt and death voices (human, beast, boss), flask drinking, shield bash, and the nine class abilities (Lunge and Whirlwind swishes, Battle Fury roar, Shield Throw whoosh and clack, Iron Resolve, Arcane Bolt, Mend, Hex). They play from the animations, so **friends hear each other** with no extra network traffic. All cues live in one table, `game/audio/sfx_library.gd`; `tests/sound_check.gd` passes. I could not listen to them: picked by file name, so expect to tune by ear (which cue sounds wrong, too loud, too repetitive)
- [x] 4. Loot and interface sounds: a distinct drop sound per rarity (Legendary is six sounds layered), pickups, coins and souls, equipping, shop, shrine rest and discovery, level-up, death sting, death-pile appear and recover, loot-roll pop-up, and a click on every menu button; menus rustle open and shut
- [x] 5. Tithelands music and ambience (`game/audio/zone_audio.gd`, created by DayNight): a forest bed that gets quieter at night and in rain, a rain bed that follows the showers, crows by day, and slow music with 25-70 s of silence between tracks (dark forest theme by day, the lament at night); everything fades out underground and the cave beds fade in. Still missing: a wind loop and a shrine hum. Checked by `audio_check`
- [x] 6. The Gullet: two cave beds fade in as you go underground (rain, forest and music fade out). Brother Tallow: when he engages, the ambience ducks and a boss track loops for everyone in range; in phase 2 it gets louder and 7% faster, with a roar. The track is a stand-in (stored compressed, 4 MB in the build)
- [x] 7. Enemy sounds: knights blow a horn that carries 90 m (CC0 horn added), hounds howl and bark, raiders and knights grunt in a rougher voice than yours, the boss roars; a wind loop was added to the zone bed. Friends hear each other (tested through the copied-animation path); 3-player check passes. **Build re-exported**: `build/Kingdom-windows.zip` (66 MB) starts cleanly
- [x] 🧪 Walk the zone and fight with sound on (especially Brother Tallow); tell me what is too loud, repetitive or wrong. Cues are one line each in `game/audio/sfx_library.gd`; beds and music levels are in `game/audio/zone_audio.gd`
- [ ] Later: a shrine hum, monk chanting for the Gullet, real boss and cave music, footsteps per surface (stone vs dirt), per-weapon hit sounds

## Phase 11: Subclasses and factions (paused by you: the first part is built)
- [x] Foundations: `SubclassData` and `FactionData` types, nine subclasses and three factions as data files (`data/subclasses/`, `data/factions/`, full lore text), a subclass on the character that adds abilities (hotbar slots 4-6) and a passive, saved with the character and synced to friends
- [x] The level 10 choice: a banner at level 10, a **Choose your path** button in the shrine menu, a preview screen with all three paths (identity, weapons, direction, abilities, faction tie, initiation story) and a confirmation; `clear_subclass()` is the hook for a future re-pick
- [x] First three paths playable: Warrior (Cleave, Feint, Red Mist), Guardian (Rallying Bellow, Hold the Line, Unbroken), Cleric (Snuff, Beacon, Pyre). The other six show "Coming later" and cannot be chosen. `tests/subclass_check.gd` passes
- [x] The Martial's four paths (2026-12-27, owner): Knight, Warrior, Ranger, Assassin, each with a skill tree (`CLASS_PLAN.md`, "The Martial paths"; checks `paths_check`, `subclass_check`)
- [x] Skill Tree tab in the menu, hover box, stone-arch look, branching trees with rank bonuses and six new skills (2026-12-28, owner)
- [x] All four trees rebuilt after Champions of Norrath / Return to Arms, with their skill names, 15 new abilities, 10 ability keys (2026-12-28, owner) 🧪
- [ ] 🧪 Playtest the four trees by hand: do the new abilities feel good, are the numbers fair
- [ ] 🧪 Play each path: choose it at a shrine at level 10, spend points (T), try its three abilities. PageUp levels you up in the editor
- [ ] Paused: Paladin (auras), Mage, Warlock, Warden (summons); trees for Guardian and Cleric; initiation trials (need quests); path visuals

## Phase 12: Settings menu and key rebinding ✅ (built; waiting for your test)
- [x] `Prefs` autoload (`game/core/prefs.gd`): gameplay options, camera, display and your key bindings, all saved in `settings.cfg`
- [x] A **Settings** screen from the main menu and the Esc menu (replaces the Volume button) with four tabs: **Audio** (the five sliders), **Gameplay** (damage numbers, enemy health bars, gore Off/Low/High, camera sensitivity, invert Y), **Display** (fullscreen, vsync), **Controls**
- [x] **Rebinding** for 26 keyboard and mouse actions: click an action, press a key or mouse button (Esc cancels); if another action already used it the two swap, so nothing is left unbound; gamepad buttons stay as designed; Reset button; changed bindings show in blue. The hotbar and the interact prompt show your real keys
- [x] `tests/prefs_check.gd` passes (22 checks); all other checks and the 3-player check still pass
- [x] 🧪 Open Settings, rebind a few keys, quit and restart to see that they stuck; try fullscreen and sensitivity
- [ ] Later: gamepad rebinding, brightness, resolution scale, accessibility (text size, colorblind-safe rarity), the F1 help text following your bindings

## Phase 13: The camp and night raids ✅ (built; waiting for your test; design in DESIGN.md 11.5)
- [x] 1. The camp: a cold fire pit east of the Crossroads (36, 122) that anyone can claim for 100 coins (`game/world/camp.gd`, a Shrine with a different script, so it also rests, banks, travels and respawns). It goes cold when overrun and is relit for 50 coins. State is world flags, so it is shared and saved with the world
- [x] 2. Upgrades at 150 / 400 / 900 coins per level (Palisade, Watchfires, Stores) from a **Camp upgrades** button in the hearth menu (`game/ui/camp_panel.gd`); the camp visibly grows: solid stake posts, torch poles with lights, crates
- [x] 3. Raids (`game/world/camp_raids.gd`, host only): at dusk (the first night always, then 60%) if a player is within 120 m, 3+ raiders (marauders, zealots, hounds; more with more players and better upgrades) appear 70-90 m out and march to the camp. Raiders near the hearth drain its strength; 0 = overrun (hearth cold); all dead = won; dawn = they leave
- [x] 4. A raid chest of spoils at the hearth (better with Stores; shared coins, souls, XP, need/greed), a strength bar and raider count at the top of the screen, a horn at the start, win and loss sounds, raiders on the map at Watchfires II, the direction named at Watchfires I, shorter raider sight at Watchfires III. **F7** starts a raid now (host)
- [x] 5. `tests/camp_check.gd` (46 checks) passes; the 3-player check now also covers claiming and a raid seen by everyone
- [x] 🧪 Claim the camp (you need 100 coins; Hobb and the roads give it), upgrade it, press F5 to skip to night or F7 to raid now, and defend it, alone and with a friend; tell me if raids are too easy, too hard or too long
- [x] Raiders reach the camp from every side (2026-12-28): they find their way round walls, houses and trees, don't kill each other on the way, and start at the camp even with another zone loaded. Check: `raid_march_check` (72 of 72; 26 before)
- [ ] 🧪 A night raid again, now that all of them arrive (press F7 near your claimed camp): too hard, too easy?
- [ ] Later: raiders that attack the palisade itself, repairable damage, camp NPCs and a camp vendor, camp level shown on the map, more raid types (a captain, a siege), raids on other zones' camps

## Phase 15: Environment pass: the Tithelands look (built in stages; waiting for your look)
- [x] **Real textures** (CC0, ambientCG, logged in `assets/CREDITS.md`): 15 PBR sets in `assets/textures/`. The ground is a custom shader (`levels/common/terrain_pbr.gdshader`) that blends grass, mud, road and rock, breaks up edges and repetition with noise, adds moss and dark-soil patches, and projects rock from three sides so cliffs do not stretch
- [x] **Kingdom Come style ground with Dark Souls light**: muted grass, pebbled dirt roads, mud and riverbanks; lower warm sun against cold shadows, thicker fog and softer sky (`levels/common/tithelands_env.tres`, the Sun in `tithelands.tscn`)
- [x] **Layout that connects**: narrow camp trails (west road to the bandit camp, ford camp, a raider trail from the east road through the woods camps to the north-east camp) and trampled-dirt clearings around every village, farm, camp, the camp site, tithe barn and watchtower (`tracks` and `clearings` on the terrain)
- [x] **Bandit camps**: Hobb's camp is now a real camp (fire, log seats, crates, barrels, hay, trophy pole with skulls and banner, lookout platform, cart); the ford camp and the raiders' camp got fires, seats, crates and poles; the woods outposts got small fires. New props: campfire (flames, smoke, sparks, flickering light), crate, barrel, hay bale, trophy pole, log seat, lookout, small stone, fallen log, stump
- [x] **Natural assets made in code**: noise-shaped boulders with collision (`game/world/boulder.gd`), ragged drooping firs and gnarled dead trees with real bark and shared shapes (`game/world/generated_tree.gd`), ground clutter scattered over the zone
- [x] **Buildings**: shared materials are now textured (plaster, thatch, wood, planks, stone, bark); cottages and the tithe barn are half-timbered on stone footings
- [x] **Water**: a dark river shader with drifting ripples and a cold sheen (`levels/common/water.gdshader`)
- [x] **The Gullet** gets cave rock texture through the shared `dark_stone` material (and the cave is no longer buried in fog)
- [x] 🧪 Walk the zone and tell me what feels wrong: too dark, too foggy, a camp in a silly place, trees too spiky
- [x] **Buildings pass**: stake palisades (pointed logs and rails), a timber-framed mill with a spoked water wheel and loft hoist, a crenellated watchtower with arrow slits, a barred shortcut gate, muted textured thatch, cobbled paving at the crossroads and checkpoint
- [x] Highcrown as a walled stronghold town backdrop, visible from the start altar (`game/world/highcrown_art.gd`); checkpoint banners, market stalls, notice board and braziers, ferns, puddles and a daytime cloud layer (`game/world/tithe_extras.gd`)
- [x] Chapel and barrow built; mill race, sluice gate and tailrace cut; terrain bake cached on disk
- [x] Round 7, the opening view (2026-12-25): the castle clear on the skyline from the start, clearer daytime air, stone shrines with a living flame, pale far smoke, boots no longer sunk in the road, no silver leaves at dusk (`docs/tithelands_overhaul/STATUS.md`)
- [x] Round 7b, the ground up close (2026-12-25): filler grass, fallen leaves, small stones, a browner stony road with two wheel tracks (`docs/tithelands_overhaul/STATUS.md`)
- [x] Filler grass twice as thick (2026-12-26, owner picked it from pictures: `docs/tithelands_overhaul/shots/filler_grass_thickness.jpg`)
- [x] Filler grass in Blackthorn Vale too (2026-12-27, owner said yes: `docs/witch_hunter/filler_grass.jpg`)
- [ ] 🧪 Run through Blackthorn Vale at night and at sunrise: does the new grass look right in motion, and does the game stay smooth?
- [ ] 🧪 Run through the first zone by day and at night: does the thicker grass look right in motion, and does the game stay smooth?
- [ ] 🧪 Start a new game and look north: can you see the castle, does it pull you toward it, and is it too big, too small or too dark? Look at it again at night and in rain
- [ ] Later: a walkable Highcrown (needs the zone extended north), LODs for distant trees

## Inventory and character screen ✅ built 2026-11-23 (waiting for your test; DESIGN.md 9.2-9.3)
- [x] One screen: backpack grid, your character on a pedestal with the slots around it, your stats; tabs Character, Inventory, Map, Talents, Quests, System (Q / E, LB / RB)
- [x] Drag and drop, turning long items (right-click, wheel or R; Y on a gamepad), stacks, sort (Z), mark junk (J) and "Sell all junk" at merchants, filters ([ ] / LT RT); I or Tab opens it, item cards with Compare (C)
- [x] One ring slot, the cloak in the Utility slot, no belt slot; icons for all 71 items
- [ ] 🧪 Press I and try it with the mouse: drag a sword onto the main-hand slot, turn the bow, sort, mark junk and sell it at Old Wenna, switch tabs with Q and E. Then with a gamepad if you have one (hold A to pick up). Tell me what feels clumsy or looks wrong
- [ ] Later: helms, gloves, boots, shoulders and cloaks only show on the character once they get worn 3D models (today only head, chest and legs pieces with a model do); a real quest list for the Quests tab; the new menu keys are not in the rebinding list yet

## Movement redesign (hybrid) and camera zoom ✅ built 2026-11-23 (waiting for your test; DESIGN.md 5.2)
- [x] Slower, weightier speed-up, stopping and turning; walk 1.5, run 5.8, sprint 8.0
- [x] Combat stance (locked on or guard up): face the foe, slower backpedal and sidestep, legs run in reverse when backing off
- [x] Mouse wheel zooms the camera in and out when you're not locked on
- [ ] 🧪 Run around the Tithelands, then lock on to a bandit and circle and back away from it. Tell me if it feels too slow or floaty, and try the wheel zoom. Numbers: "Speeds" and "Weight and turning" in `data/balance/player_tuning.tres`
- [x] Sidesteps: hips and legs turn toward the step, chest stays on the foe (no more sliding sideways); feet matched to the ground at walk, jog and sprint
- [x] Locked-on strafing is a slow side-step (1.3 m/s): fighting stance kept, feet step out and close in, planted feet stay put (also when moving with guard up)
- [ ] 🧪 Lock on to a dummy or bandit and hold A or D: tell me if the side-step is too slow, too quick-footed, or too wide
- [ ] Later: real backward and sideways walk/jog animations would still look better than the leg turn

## Enemy life (plan in ENEMY_LIFE_PLAN.md)
- [x] Stages 1-4: calm huddles, weapons on the hip, patrols, watch posts, sitting at camp fires and camp jobs (built 2026-11-25; `enemy_check`, `posts_check`)
- [x] Stage 6: fighting looks: Knights behind their shields, bandits taunt while waiting their turn, hurt enemies hunch and step back (built 2026-11-25; `fight_idle_check`)
- [ ] 🧪 Walk into the Hobb camp and fight it: do they look alive before they see you, and do the ones waiting their turn taunt? Do the hurt ones hunch over?
- [x] Stage 7: enemies draw their sword from the hip; camps sleep round the fire at night with one on watch (built 2026-11-25; `draw_rest_check`)
- [ ] 🧪 Sneak up on the Hobb camp at night: are most asleep round the fire, one awake, the lookout holding a torch? Do the sleepers take a moment to get up? By day, watch a bandit draw his sword as he charges

## White Knights Outpost (started 2026-11-25; plan in OUTPOST_PLAN.md, asset list in assets/outpost/MANIFEST.md)
- [x] Stage 1: hand-painted texture painter, outpost kit, exporter and preview pictures; the White Knights set WK01-WK12 (`assets/outpost/white_knights/`, 8,691 triangles in all)
- [ ] 🧪 Look at `docs/outpost/wk_overview.jpg`, `wk_wall.jpg`, `wk_stand.jpg`, `wk_pennant.jpg` (or double-click any `.scn` in `assets/outpost/white_knights/` in the editor): is the emblem right, too clean, too bright?
- [x] Stage 2: checkpoint and castle approach (CP01-CP20, `assets/outpost/castle_approach/`; 29 assets, 19,987 triangles in all)
- [ ] 🧪 Look at `docs/outpost/cp_overview.jpg`, `cp_left.jpg`, `cp_right.jpg`, `cp_table.jpg`, `cp_dusk.jpg`: does it say "the Knights control this road"? Anything missing at a checkpoint?
- [x] Stage 3 started: B07 small cottage, enterable with a lit hearth, at the chosen 1.3x building size (compared against real-world size: `docs/outpost/scale_compare_*.jpg`); the guard shelter CP08 rebuilt at 1.3x; test map `levels/sandbox/outpost_test.tscn`; new check `outpost_check` (all assets load, a player walks into the cottage and the shelter, walls block)
- [x] 🧪 Compare the cottage at both sizes *(the owner left the pick to Claude Code: 1.3x)*
- [ ] 🧪 Open `levels/sandbox/outpost_test.tscn`, press F6, walk into the cottage and the guard shelter: does the size feel right with the camera?
- [x] Stage 3: B08 medium cottage, B09 storage shed, B04 large market shelter, B05 small market stall (B10 = the guard shelter CP08); all walk-in, checked by `outpost_check`
- [ ] 🧪 Walk the new buildings in `levels/sandbox/outpost_test.tscn` (pictures `docs/outpost/vil_*.jpg`)
- [x] Stage 3: B01 inn, B02 blacksmith (and the anvil), B03 stable, B06 carpenter; all walk-in, checked by `outpost_check`
- [ ] 🧪 Walk the inn, smithy, stable and carpenter in `levels/sandbox/outpost_test.tscn` (pictures `docs/outpost/town_*.jpg`)
- [x] Stage 4, part 1: market goods (MK02-MK23) and forge tools (BS05-BS21), 37 props (`assets/outpost/market/`, `blacksmith/`)
- [ ] 🧪 Look at `docs/outpost/mk_market.jpg`, `mk_close.jpg`, `bs_forge.jpg`, `bs_close.jpg`
- [x] Stage 4, part 2: stable gear, inn furniture, carpenter's yard and cottage life, 57 props (`assets/outpost/stable/`, `inn/`, `carpenter/`, `cottages/`)
- [ ] 🧪 Look at `docs/outpost/yd_*.jpg`
- [x] Stages 5-7: ground pieces (decals, stumps, stone path, creek rocks, footbridge), light and effects (torch, wall lantern, candles, campfire, rain splash, ripples), story props (DT01-DT20). The library is complete (`assets/outpost/MANIFEST.md`: 207 built, 21 the zone's own)
- [ ] 🧪 Look at `docs/outpost/ls_day.jpg`, `ls_dusk.jpg`, `ls_story.jpg`
- [x] Stage 8: the outpost placed in the Tithelands (Highcrown moved closer behind a moat and drawbridge, old checkpoint removed, zealots moved; `levels/tithelands/outpost_layout.gd`, `game/world/outpost.gd`); `zone_check` passes
- [ ] 🧪 Play: walk the road north from Knight's Gap to the drawbridge, into the inn, the market, the forge and the stable; check the cottages south of the gap. Too crowded, too empty, anything floating or buried?
- [x] The outpost's north gate and Highcrown's siege camp rebuilt (2026-12-27, branch `claude/siege-approach`; `HIGHCROWN_FORTRESS_PLAN.md`, last section)
- [ ] 🧪 Walk out of the outpost's north gate and through the siege camp, by day and by night
- [x] The outpost held hard (owner 2026-11-26): ~29 Knights, the White Knight Crossbowman, 6 crossbowmen perched on Highcrown's gatehouse and wall; `zone_check` checks them
- [ ] 🧪 Play: try to get from Knight's Gap to the drawbridge, alone and with friends. Too hard, too easy? Are the tower bolts fair (visible, blockable)?
- [ ] Stage 9: all checks, the 3-player check, FPS at the fixed spots, route and placement audits
- [ ] Stages 4-7: trade and village props, ground and plants, light and effects, story props
- [ ] Stage 8: placement in the Tithelands (needs the owner's OK on the layout and on who lives there)
- [ ] Stage 9: checks, FPS, pictures

## Stealth (plan in STEALTH_PLAN.md)
- [x] Stage 1: crouch (Ctrl or C / left stick click, toggle; built 2026-11-25; `movement_check`)
- [ ] 🧪 Crouch around in the Tithelands: slow, low, the crouch animations, stands up when you roll, jump, sprint, block or get hit
- [x] Stage 2: awareness meter, "?" and "!" over enemy heads, suspicious enemies investigate then give up (built 2026-11-25; `enemy_check`)
- [x] Stage 3: sneak attack (x2 / dagger x3 / 2h x1.5, always a crit, double balance, "Sneak attack"), from-behind x1.5, arrows and bolts too (`combat_check`)
- [x] Stage 4: HUD eye while crouched (closed / half open grey / open red)
- [ ] 🧪 Creep up behind a bandit crouched and hit him: "Sneak attack", about double damage. Try a dagger (x3) and a two-hander (x1.5)
- [ ] 🧪 Walk straight at a bandit's face crouched: he should turn ("?") and then charge ("!") before you reach him; standing, he should notice you almost as fast as before
- [ ] 🧪 Back off after a "?" and wait: he should shrug and go back to his post or patrol
- [ ] 🧪 The eye above the health bar: closed while unseen, half open when someone is suspicious, red when fought; also on a friend's machine (a guess from enemy states)
- [x] Co-op stealth (`tests/net_stealth_check.gd`, part of `run_net_check.ps1`): a friend sprinting 1-2x hearing range is heard by the host's enemy, a crouched one at 4 m is not, the friend sees SUSPICIOUS and the eye "suspicious" / "fighting", a friend's sneak attack does the sneak multiplier on the host (2026-11-25)
- [ ] 🧪 Hits from behind (not crouched, mid-fight) feel a bit stronger (x1.5); say if it is too much or too little
- [ ] 🧪 Hit a suspicious enemy with an arrow from the bushes; check the "?" / "!" words are visible and a lookout or hound notices quicker
- [ ] Stage 5: tune the numbers after the owner's playtest (Gullet entrance yard, a road patrol)

## Opening cinematic ✅ built 2026-12-01 (waiting for your look; docs/INTRO_CINEMATIC.md)
- [x] Camera flight from the crypt to the player's shoulder through the live world (about 70 s, once per character, Space skips it)
- [ ] 🧪 Start a new character (or run with `-- --intro`) and watch it: slow and smooth enough? Any wall up close, or an enemy standing in the camera's way? Is anything too dark?
- [ ] Write the voice-over; put `intro_voiceover.ogg` and `intro_music.ogg` in `assets/audio/cinematic/` and fill `SUBTITLES` in `game/cinematic/intro_route.gd` (the picture slows to fit the voice)
- [ ] When the skeletal Templar crypt boss exists, make the first shot look at him instead of Aubrecht

## Later (after the milestone)
- Higher-poly characters in the OSRS / WoW / Warhammer Online mix (`DESIGN.md` 12.1), starting with the bandits when the owner asks
- Camp that enemies raid at night; upgrades
- Quests and public quests
- More zones, zone unlocks, more open world
- More races (dwarves, elves), more magic
- World bosses, New Game+
- Server browser (maybe Steam), PvP
- [x] Dismemberment on killing blows, where the blade lands (2026-12-17, `game/combat/gore/`)
- Key rebinding menu, full settings, accessibility options

---

## Primary classes ✅ (2026-11-21)
- [x] Martial / Vanguard / Mystic (names provisional; IDs unchanged), three abilities each, unlocked at levels 2, 4, 6 and kept after level 10
- [x] Martial: Lunge (lock-on aware), Whirlwind (360° strike), Battle Fury (damage and attack speed buff)
- [x] Vanguard: Shield Bash, Shield Throw (pierces a line, returns, no blocking while away), Iron Resolve (damage and poise reduction)
- [x] Mystic: Arcane Bolt (homing on lock-on), Mend (friend in front or self), Hex (enemy curse, synced via the host)
- [x] Talents rewritten for the new abilities; "New ability" text on level-up; `class_check` rewritten (all pass)
- [x] 🧪 Play each class: Lunge at a locked-on enemy, Whirlwind when surrounded, Shield Throw through a line, Mend a friend, Hex a boss; try them in co-op
- [ ] Later: real casting animations and icons; a Martial resource sink (Tally has nothing to spend on yet); hide your shield while it is thrown

## Planned: subclasses and factions
Full notes and priority order are in [`CLASS_PLAN.md`](CLASS_PLAN.md). Not built yet (the primary classes above are done). Decisions: subclass is re-pickable in future; interim gate and talents still open.
- [ ] P1 Foundations: subclass and faction data types, subclass on the character, save and network, old class ID aliases
- [ ] P2 Level 1 primary classes: Martial / Vanguard / Mystic (reshape of Headsman / Bulwark / Lamplighter), 3 starting abilities each
- [ ] P3 Level 10 subclass choice: shrine button, preview screen, permanent confirmation, hotbar slots 4-6
- [ ] P4 Lore: faction data (White Knights, Dark Ages, Outcasts), initiation stories per subclass, DESIGN.md update
- [ ] P5 Unique subclass abilities, one subclass at a time (Guardian, Warrior, Cleric first; Warden last)
- [ ] P6 Initiation events once quests exist
- [ ] P7 Per-subclass talents, visuals, balance

## Phase 14: The new Gullet (bandit quarry) ✅ built, gray-block (waiting for your test)
Design: [`GULLET_DESIGN.md`](GULLET_DESIGN.md) and `GULLET_MAP.svg`. Replaces the candle-monk Gullet (Brother Tallow stays as unused data). Levels 3-6.
- [x] 1. Docs updated and design committed
- [x] 2. Gold renamed to coins everywhere (saves convert old data)
- [x] 3. Items and loot: food, potions, bronze/iron/steel gear, iron dagger, steel pickaxe, Blackstone amulet, Harl's unique weapon, loot tables with 1-in-N odds
- [x] 4. Enemies: Bandit (sword, pick), Bandit Captain, Bandit Archer
- [x] 5. Powder barrels
- [x] 6. Level layout (six areas, two two-story rooms, a small river through both, rope bridge, barricade, secret wall, fog gate, shortcut)
- [x] 7. Populate: 19 enemies, patrols, caller, 3+ player extras, spawn tables, named rare, ambush, hidden chest, halfway shrine
- [x] 8. Boss: Harl the Delver
- [x] 9. Retire the old Gullet (Tallow kept, saves migrate)
- [x] 10. Atmosphere: torch and fire light, campfire, deep gloom (the existing cave sound bed and boss track play; quarry-specific audio later)
- [x] 11a. Tests and 3-player check pass (2026-11-22)
- [x] 11b. Friends build re-exported (2026-11-22)
- [x] Bandit characters: swordsman, mace man, hooded lookout, crossbowman (2026-11-25)
- [x] New looks for every other bandit: Marauders (quarry, camps, raids), Bandit Captain, Rook, Hobb (2026-11-25)
- [ ] 🧪 Walk the quarry and the Hobb camp: do the Marauders, the Captain, Rook and Hobb look right beside the Gullet bandits?
- [x] Harl the Delver's own look and pick, with the marks spreading and the stone glowing in phase 2 (2026-11-25)
- [x] The Harl's Black Pick you can loot uses his new pick model and has a matching inventory icon (2026-11-25)
- [ ] 🧪 Fight Harl: can you read the attacks with the new coat and pick, and is the second-phase glow clear enough in the dark chamber?
- [ ] 🧪 Walk the Gullet and look at the four bandits calm and fighting: can you tell them apart in the dark, and does the lookout's dagger feel like it reaches too far?

## Highcrown yards (plan approved 2026-12-25: `docs/highcrown/yards/YARDS_PLAN.md`)
- [x] Stage 1: streets, each area's own ground, walls beside the Great Hall ramp
- [ ] 🧪 Walk both yards: does each area's ground read at a glance, is the ramp comfortable in a fight?
- [x] Stage 2: lower yard, west half
- [x] Stage 3: lower yard, east half
- [x] Stage 4: upper yard
- [x] Stage 5: smoke, steam, flies, sounds, full test
- [ ] 🧪 Walk every area by day: is each one's job clear at a glance? Do the hammer, saw and axe stop as you come near? Is any sound too loud?
- [ ] 🧪 Fight in the drill court, the stable lane and the orchard: enough room? Do guards get caught on anything?
- [ ] Horses, pigs, hens and doves (a separate job: the game has no models for them)

## Deadlier enemies and group AI (2026-12-25)

- [x] Enemy damage raised in every area; group AI added
- [ ] 🧪 Fight a bandit group at level 1-5 and a Mire group at level 12+: dangerous but fair?
- [ ] 🧪 Can you still pull one enemy away from a camp?
- [x] Vanguard stays as tough as before (owner 2026-12-26)

- [ ] Watcher (merged 2026-12-30): playtest his difficulty and tune it.
