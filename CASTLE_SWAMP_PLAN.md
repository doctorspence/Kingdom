# CASTLE AND SWAMP: plan and progress

*Started 2026-11-28. The owner asked in chat: "make the game bigger and with more different enemies, next area should be the castle then leading into swamp area". Then the owner pasted an enemy sheet ("KINGDOM: enemy factions, progression tiers") and asked for tiers 1 and 2 of both factions, tier 2 rare, like mini-bosses. This file is the plan and the progress record. Names and numbers are first suggestions; change anything.*

## What the owner decided (2026-11-28)
- **Zone 2 is the castle**: Highcrown, the White Knights' walled city behind the Tithelands (`ZONES_DESIGN.md` section 4).
- **Zone 3 is a swamp**, reached through the castle. This replaces the Barrow Fells as zone 3. The Barrow Fells move to zone 4 or later (not decided).
- **More kinds of enemies**, and the two factions' tiers from the owner's sheet: tier 1 and tier 2 now, tier 3 later. Tier 2 is rare, like mini-bosses.

## What I decided (tell me what to change)
| Topic | Choice | Why |
|---|---|---|
| How zones join | Each zone is its own map. Walk into a zone exit; a sign says "Waiting for the party (1/3)". When every living player is in it for 3 s, everyone moves to the next zone together. | The Tithelands alone takes several seconds to load; three zones in one map would be slow on friends' PCs. Under the hood friends drop the connection and join again in the new zone (the normal join, already tested). |
| Way into the castle | **The Sluice**: a drain mouth with a torn grate at the north-east of the Tithelands, east of the Outpost, by the moat (about x 80, z -175). You come out inside the walls by the gorge. | It's in the zone plan; the front gate stays held by the Outpost's Knights. |
| Castle, first version | 300 x 320 m inside the walls: the burned Lower Town (south), the inner Rule Wall and gate, the Upper Ward with barracks, drill yard, a hall and the chapter church, the keep on its crag (north), the Knights' graves on the Hill of Tabards (west), the Crown Water's gorge (east). Terraces 6 m apart that become ramps under the streets. 4 shrines. The Reliquary dungeon is not built. | A playable first version of the big plan. |
| Way into the swamp | **The North Postern**, a small gate in the castle's back wall. | "The castle leading into the swamp". |
| Swamp | **The Sallow Mire**: a drowned forest in a basin: shallow pools everywhere (always wadeable), a raised causeway, the slow river Sallow, a drowned hamlet, a witch's hut, peat cuttings, a sunken chapel and an old barrow, a Dark Ages war camp. Greener, murkier air. 3 shrines. | |
| Levels | Castle 7 to 12. Swamp 12 to 15. | Roughly `ZONES_DESIGN.md`. |

## The faction tiers (owner's sheet)
| | Tier 1 (common) | Tier 2 (rare, named mini-boss) |
|---|---|---|
| **White Knights** | Recruit (new), Swordsman (= the White Knight Zealot), Crossbowman (exists), Acolyte (new, caster) | Knight Sergeant (tank), The Executioner (greatsword), The Inquisitor (red-robed caster with a burning-ground slam), Templar Champion (greatsword, long combos) |
| **Dark Ages** | Bandit (exists), Raider (new, shield), Archer (exists), Shaman (new, caster, frost) | The Blackguard (tank), The Berserker (fast, bleeds), The Blood Cultist (caster, bleed bolts, burning-ground slam), The Plague Brute (huge, poison) |

Tier 2: 800 to 1,400 health, named (the name shows over the health bar), 1,600 to 2,000 XP, the best loot table. Each one has a **12% chance** at a few spots to appear in place of that spot's group: White Knights in Highcrown (Rule Gate, keep forecourt, drill yard, chapter church, Tanners' Row, the Postern), Dark Ages in the Sallow Mire (war camp, peat cuttings, mid-mire, west).
Not used yet: tier 3. Bandits and Archers stay in the Tithelands at their old levels; the Dark Ages war band in the mire is new (level 12+).
**Changed from my first version:** my sword-and-shield "Knight Inquisitor" became your **Knight Sergeant**; "The Inquisitor" is now the war priest from your sheet.

## Other new enemies (mine, not on the sheet)
Highcrown: **Cleanser** (torch, sets the ground on fire), **Bell-ringer** (rings a bell, calls every Knight near), **Bleacher** (lye worker, poisons), **Highcrown War Dog**, **Sir Gaspard, Twice-Buried** (named rare, 10%, the graves).
Sallow Mire: **Drowned** (hidden until you come within 7 m, bleeds), **Mire Witch** (caster, poison), **Bog Brute** (huge), **Mire Hound** (bleeds), **The Bog Lantern** (named, always at the sunken chapel).

## Stages
| # | Stage | Status |
|---|---|---|
| 1 | Zone travel | done |
| 2 | New enemies and the faction tiers 1-2 | done |
| 3 | Highcrown, first version | done |
| 4 | The Sallow Mire, first version | done |
| 5 | Checks, pictures, docs | done (not playtested by hand) |

## How it's built (for Claude Code)
- **Travel:** `Net.ZONES` (zone id -> map), `Net.travel()`, `Net.tell_zone()` (a friend who loaded another zone is sent on); `game/world/zone_exit.gd` (ZoneExit, `style = "culvert"` draws a drain mouth); each map has `Arrivals/<from_zone>` markers; `GameSession` saves `"zone"` in the world save and keeps death piles per zone; the host's game starts in the saved zone. Terrain caches are now one per zone (`terrain_cache_<zone>_Terrain.bin`).
- **Maps are generated:** `tools/make_zone_scenes.gd` writes `levels/highcrown/highcrown.tscn`, `levels/sallow_mire/sallow_mire.tscn` and their spawn tables (`data/spawns/spawn_hc_*`, `spawn_sm_*`). Change the layout (`levels/highcrown/highcrown_layout.gd`, `levels/sallow_mire/sallow_mire_land.gd`) or the lists in the tool, then run it again; don't edit the .tscn by hand.
- **Walls and buildings:** `game/world/castle_works.gd` (CastleWorks) builds the walls, towers, gates, keep, church, barracks, hall, vats, graves and props in code at load, with collision.
- **Enemies are generated:** `tools/make_zone_enemies.gd` copies tested enemies (data, attacks, scene) and changes numbers, looks and moves; looks are new entries in `assets/characters/bandit/bandit_outfits.gd`, built with `tools/build_bandit.gd -- <names>` (needs `--import` between the first two runs).
- **Checks:** `zone_travel_check` (solo: Highcrown -> Tithelands -> Highcrown -> Sallow Mire -> Highcrown, ground, enemy kinds), `net_travel_check` (two copies: host + friend; see the file header). Pictures: `visual_new_zone <zone> [nofog]`, `visual_new_enemies`.

## Known gaps
- Not playtested by hand. Every number is a first guess.
- Casters (Acolyte, Shaman, Inquisitor, Blood Cultist, Mire Witch) throw the archers' bolt (it looks like an arrow).
- Inquisitor / Sergeant / Templar / Gaspard share the White Knight model (bigger, other weapons); no horned helm or own armour yet.
- No wading slowdown in the mire pools (only the river counts as water).
- The castle walls can't be climbed; no crossbowmen on them yet. No Reliquary, no gorge waterfalls or bridges.
- A friend who joins while the host is in another zone loads the Tithelands first, then is sent on; their copy logs harmless "node not found" errors in between.
- The castle is dark and plain from the street at night; the town could use lights in windows and more props.

## Progress notes
- 2026-11-28: stages 1-5 done in one session. All checks pass: zone_travel_check, net_travel_check, zone, enemy, combat, bandit, save, loot, death, and the 3-player net check (with stealth and surge). FPS in the pictures 63 to 100 at 1280x720.

## Back slope (2026-12-06)
The owner found the walk from the North Postern to the Mire too long and the back ramp too steep. The Postern Stair (a 91 m ramp, 14 degrees) is gone: Highcrown's north ground now falls evenly from the inner castle (y 24) to y 10.3 at its north edge (6 to 8 degrees), and the Mire sits at y 13 in the world (Net.ZONE_ORIGINS) with its causeway starting at its south edge. Arrival is at Mire z 176, the first enemies at z 150 and 118. Constants: NORTH_EDGE_Y in highcrown_layout.gd. realm_check walks it.

**Closer still (2026-12-26, owner: "they need to be touching, no transition"):** the bare land between the zones is trimmed off with `ZoneTerrain.trim_north/south/east/west` (metres left off a side; the rest of the zone keeps its own coordinates). Highcrown loses 36 m in the south and 96 m in the north, the Mire 40 m in the south and 36 m in the east. Origins are now Highcrown (0, 15, -376) and the Mire (36, 23, -670); `NORTH_EDGE_Y` is 17. Change an origin and a trim together (also `REALM_TRIM` in `map_panel.gd` and `TRIMS` in `tools/make_zone_scenes.gd`). Mire arrival z 140, first enemies z 119. The exit to Blackthorn Vale is at Mire (158, 3.5), marked by `levels/sallow_mire/vale_waymarks.gd`: two lantern posts along the east track, then a warning post and two boundary stones. The Vale is still its own map with a loading screen (about 10 s).

**Blackthorn Vale joins in, no loading (2026-12-26, owner: "no lame loading screen thing either"):** origins now: Mire (36, 23, -650) with 60 m off its south and 56 m off its east; the Vale (360, 21, -690), 360 m square, west edge on the Mire's east edge (x 180), south edge at z -510 like the Mire's.
- The border is open round the track (Mire z -92 to 26) and walled elsewhere (`KEEP_CLOSED` in `realm.gd`; it handles east and west edges now). The Mire's ground bends to meet the Vale's (`SEAM_TO_LATER`).
- The Vale's ground is Terrain3D, which can't be moved: `tools/build_vale.gd` writes a copy at the zone's place (`terrain3d_realm/`; the origin must be a multiple of 5 m), made once when the game loads. Its buildings, trees and props are one ready-made file, `vale_scenery.scn`, added a few pieces a frame as you come near; its enemies one post a frame.
- Death piles are saved by their place in the zone (`game_session.gd`, `_placed_pile`); old saves are converted.
- Checks: `realm_check` (walks the whole way), `zone_travel_check`, `vale_travel_check`, `vale_hunters_check`, `net_vale_check` (two copies).

**No dead space (2026-12-27, owner: "there should be no dead space or transition zone, it should just continue"):** origins now: Mire (38, 30, -650), the Vale (350, 28, -690); the Mire loses 68 m in the east (its east edge is x 132).
- Highcrown to the Mire: the swamp stands 7 m higher, level with the foot of Highcrown's back slope, so its pools start at the border instead of after another bank. The castle's own ground is unchanged.
- The Mire to the Vale: 12 m less, about 20 m from the cutters' track to the border. The second lantern post is gone; the warning post and the two stones moved with the border.
- Tithelands to Highcrown: unchanged (the outpost stands at the border and the siege lines begin at once).
- The Vale's `FarMoor` sheet and its painted mountains no longer reach over Highcrown and the Tithelands (`tools/build_vale.gd`, `OTHERS_X`).
- A picture of the whole realm from above: `tests/visual_realm_photo.gd` (windowed); before and after in `docs/realm/`.

**The swamp starts behind the castle (2026-12-28, owner: "close the grass gap too"):** the 30 m slope behind Highcrown is gone. Origins now: Mire (38, 37, -634), the Vale (350, 35, -675); Highcrown loses 112 m in the north, so its edge is z -118, about 14 m behind the back wall (`NORTH_EDGE_Y` 24).
- The Mire lies level with the ground under the back wall: out of the North Postern you walk straight in, with no slope. The Stairfoot Shrine and every place in the Mire keep their own spots.
- The river gorge and the North Ravine end in banks too steep to climb (z -110 to -118, `highcrown_land.gd` `base`), and the border stays walled there (`KEEP_CLOSED`: x 95 and east, x -88 and west). `highcrown_outside_loop_check` shows nobody can walk round the castle.
- The river now comes out from under the swamp at the head of the gorge.

## East track to Blackthorn Vale (2026-12-20)
Owner: zone 4, the witch hunters' valley, lies east of the Mire. A new east track leaves the cutters' track at (112, 14), passes south of the raiders' war camp and climbs out through a cut in the east rim to the exit `Exits/ToBlackthornVale` at (188, 2) (own map, loading screen); the way back arrives at `Arrivals/from_witch_hunter`. See `levels/witch_hunter/ENEMIES_AND_LORE_PLAN.md` and its `WORK_LOG.md`.

## Blackthorn Vale turned (2026-12-28, owner: "rotate blackthorn vale 90 degrees clockwise so when u enter from the swallow mire, you enter blackthorn vale from the current south side")
- The valley stands a quarter turn clockwise: `Net.ZONE_YAW` (radians) beside `ZONE_ORIGINS`; `Net.zone_place(id)` goes from a zone's own metres to the world. Its place is unchanged. Everything inside keeps its own coordinates and directions; only the zone's node is turned.
- What has to know: `realm.gd` (`_own`, `_own_edge`: which of a turned zone's sides meets a neighbour), `map_panel.gd` (`_north_up`), the filler grass's pictures (`witch_hunter_zone.gd`, `turf_ground`), `ground_fog.gd`, death piles (`game_session.gd`), and `tools/build_vale.gd`, which writes the Terrain3D ground turned. Quarter turns only.
- The Mire's east track (`EAST_TRACK` in `sallow_mire_land.gd`) now bends north and climbs a bank to the valley's gatehouse, at Mire (132, -41). The border is open there only (Mire z -60 to -22, inside the gatehouse's walls). The river runs into the Vale's stream at Mire z -90.
- The valley's old way in (its west track, with the West Track Shrine) is now a quiet end on its north side.
