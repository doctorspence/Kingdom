# Highcrown Keep: audit of the existing fortress

*Highcrown Architect, 2026-11-29 (Phase 1 of the legacy-dungeon redesign). Design document: no game files were changed.*

**What was audited, and when.** Read on 2026-11-29 between 05:05 and 05:40 (PC clock): `levels/highcrown/highcrown_layout.gd` (saved 04:28), `highcrown_land.gd` (04:49), `highcrown.tscn` (04:49), `game/world/castle_works.gd` (04:43), `tools/make_zone_scenes.gd` (04:18), `tests/fortress_walk_check.gd` (04:51), `tests/export_zone_map.gd`, `HIGHCROWN_FORTRESS_PLAN.md` (04:57), the shrine, shortcut gate, fog gate, secret wall, boss room and ladder scripts, `day_night.gd`, `enemy.gd`, `enemy_sleep.gd`, and the maps `maps/highcrown_map.png` and `maps/highcrown_underground_map.png` (05:01). All the Highcrown files are **untracked in git** (no history, so an overwrite can't be undone). Nothing changed while I read them. Ground heights were checked by running the land script headless (`highcrown_land.gd` `base()` sampled at about 50 points). The walk check was run again (result at the end of section 4).

**Units.** Metres, zone-local: x is east, z is south (north is -z), y is up. The zone is 460 x 460 m (`make_zone_scenes.gd:50`), and the invisible edge walls stand at +-222 (`make_zone_scenes.gd:370`).

---

## 1. Existing geometry and coordinates

Everything below comes from `highcrown_layout.gd` (it holds every position) and from how `castle_works.gd` turns those numbers into geometry. A hall's floor sits on the ground under its centre. The size is the outside size. "Top" means a walkable top.

### 1.1 Ground (terraces)
| Part | x | z | Ground y | Source |
|---|---|---|---|---|
| Siege Lines | -153 .. 151.2 | 97.2 .. 202.5 | 6 | `TERRACES[0]` |
| Dry ditch | -148.5 .. 144 | 87.3 .. 98.1 | 1 | `TERRACES[1]` |
| Outer Bailey | -136.8 .. 136.8 | -6.3 .. 86.4 | 12 | `TERRACES[2]` |
| Gate Yard (sunk) | -17.1 .. 17.1 | 54.9 .. 83.7 | 6 | `TERRACES[3]` |
| Inner Castle | -102.6 .. 102.6 | -104.4 .. -6.3 | 24 | `TERRACES[4]` |
| Yard ramp | -4 .. 4 | 42.3 .. 54.9 | 12 to 6 | `RAMPS[0]` |
| Rule Gate ramp | -4.5 .. 4.5 | -23.4 .. 9.0 | 24 to 12 | `RAMPS[1]` |
| Gorge (Crown Water) | river at x 163.8 | all | bed 1.5, river about 0.3 to 1.2 | `highcrown_land.gd` |
| Cliff edge (east) | x 137.7 (z > -7.2), x 106.2 (z < -7.2) | | falls to 1.5 within 7 m | `base()` |
| **West strip** (outside the inner castle's west wall) | -106 .. -135 | -8 .. -100 | **8** | measured |
| West hill | x < -140 | all | 8.8 at x -140, 24 at -165, 30 at -180 | measured |
| North shelf (behind the north wall) | all x | -104 .. -110 | **23.3** (all the way from the west hill to x 100) | measured |
| North slope | all x | < -112 | about 17.5 | measured |

### 1.2 Walls (walkable tops) and towers
| Wall | From | To | Top (walk) | Thick |
|---|---|---|---|---|
| South curtain | (-135, 84.6) | (135, 84.6) | 34 | 4.0 |
| East curtain | (135, 84.6) | (135, -5.4) | 34 | 4.0 |
| West curtain | (-135, 84.6) | (-135, -5.4) | 34 | 4.0 |
| Rule Wall | (-135, -5.4) | (135, -5.4) | 44 | 4.0 |
| Inner east | (100.8, -5.4) | (100.8, -102.6) | 46 | 3.6 |
| Inner west | (-100.8, -5.4) | (-100.8, -102.6) | 46 | 3.6 |
| Inner north | (-100.8, -102.6) | (100.8, -102.6) | 46 | 3.6 |
| Gate Yard walls | x -18 / 18 from z 83.7 to 54, and z 54 from x -18 to 18 | | 20 | 2.4 |

Towers (all **solid**: none has a room inside. The platform is level with the walk.)
| Tower | x, z | Radius | Platform | Turret top | Shape |
|---|---|---|---|---|---|
| SW / SE corner | -135 / 135, 84.6 | 8 | 34 | 62 | round |
| South curtain | -67.5 / 67.5, 84.6 | 5.5 | 34 | 46 | square |
| West curtain | -135, 66 | 5.5 | 34 | 48 | square |
| East curtain ("Gorge Tower" in the plan) | 135, 26 | 5.5 | 34 | 48 | square |
| Rule Wall ends | -135 / 135, -5.4 | 7 | 44 | 66 | round |
| Inner NW / NE | -100.8 / 100.8, -102.6 | 8 | 46 | 76 | round |
| Inner west / east mid | -100.8 / 100.8, -54 | 5.5 | 46 | 58 | square |
| Rule Wall / inner wall corners | -100.8 / 100.8, -5.4 | 5.5 | 44 | none | square |
| North wall | -36, -102.6 | 5.5 | 46 | 60 | square |
| Inner west (north) | -100.8, -79.2 | 5.5 | 46 | none | square |

Gates (`GATES`): Great Gate (0, 84.6) 7 m wide, twin towers to 38 m; Yard Gate (0, 54); Rule Gate (0, -5.4); SecretDoor, a small arch at (64.8, -5.4); North Postern (36, -102.6).
Breach: (135, 9), 6 m wide, at the top of the Cliff Path.

### 1.3 Buildings (`HALLS`), floor = ground under the centre
| Hall | x range | z range | Floor | Wall h | Doors | Extras |
|---|---|---|---|---|---|---|
| GreatHall | -13.5 .. 13.5 | -67.5 .. -26.1 | 24 | 20 (ceiling 44) | S (0, w 6), N (x 10, w 4) | pillars, tables, throne dais, carpet, 3 chandeliers, banners |
| Chapel | -66.6 .. -52.2 | -57.6 .. -28.8 | 24 | 13 | E (z -34.2) | altar, pews, candles; crypt stair goes down inside |
| NobleWing | 53.1 .. 69.3 | -60.3 .. -29.7 | 24 | 12 | W (z -39.6), S (x 64.8) | upper floor at **30** over the north half, banners |
| GuardQuarters | -67.5 .. -47.7 | -90.9 .. -78.3 | 24 | 7 | S (x -61.6), E | bunks |
| Commandery | 27 .. 39 | -26 .. -16 | 24 | 7 | W, S | tables, banners |
| Archive | -39 .. -27 | -76 .. -60 | 24 | 8 | E (z -65), S | stores |
| Barracks | -132.6 .. -120 | 22 .. 58 | 12 | 8 | E (z 52), S | bunks, **flat roof 20.4** |
| Granary | -132.6 .. -120 | 3 .. 16 | 12 | 8 | E | stores, **flat roof 20.4** |
| MessHall | -96 .. -80 | 46 .. 58 | 12 | 7 | S, N | tables |
| Armoury | 81.9 .. 94.5 | -1.8 .. 12.6 | 12 | 8 | W (z 5.4) | tables |
| Stables | 83.7 .. 96.3 | 26.1 .. 53.1 | 12 | 7 | open shed | stalls |
| Smithy | 50.4 .. 61.2 | 65.7 .. 74.7 | 12 | 6 | open shed | |
| Kennels | 99 .. 109 | 66 .. 74 | 12 | 4 | open shed | stalls |
| GuardpostW / E | -14..-8 / 8..14 | 34 .. 40 | 12 | 4 | open | |
| **Keep** (`_keep`) | -12.6 .. 12.6 | -97.1 .. -71.9 | 24 | **solid block**, top about 102, spire box to 116, cone to about 132 | none (a painted door only) | 4 corner turrets r 3.2 |

### 1.4 Underground rooms (`ROOMS`) and tunnels (`TUNNELS`)
| Name (code) | Kind | Extent / points | Floor y |
|---|---|---|---|
| CulvertChamber | room 12.6 x 10.8 x 5 | x 101.7..114.3, z 39.6..50.4; doors E (z 46.8), W (z 41.4) | -1 (shallow water at -0.4) |
| StablesShaft | room 4.5 x 4.5 x 13.4 | centre (93.6, 41.4), ladder up into the stables | -1 to 12 |
| CryptHall | room 14.4 x 27 x 6 | x -75.6..-61.2, z -40.5..-13.5; doors N, E | -6 |
| Vault | room 14.4 x 14.4 x 5 | x -25.2..-10.8, z -34.2..-19.8; doors W, E | -6 |
| ExperimentHall | room 21.6 x 27 x 7 | x 12.6..34.2, z -47.7..-20.7; doors W (z -27), N | -6 |
| Reliquary | room 28.8 x 27 x 10 | x -14.4..14.4, z -86.4..-59.4; doors S, N | -6 |
| CulvertsA | tunnel w 3.6 | (154.8, 0.6, 46.8) to (135, -1, 46.8) to (114.5, -1, 46.8) | 0.6 to -1 |
| CulvertsB | tunnel w 3.4 | (101.5, -1, 41.4) to (96.0, -1, 41.4) | -1 |
| CryptStair | tunnel w 3.2 | (-59.4, 24, -48.6) down to (-59.4, 9, -74), landing to (-68.4, 9, -74), down to (-68.4, -6, -48.6), on to (-68.4, -6, -40.7) | 24 to -6 |
| DepthsWest | tunnel w 3.4 | (-61.0, -6, -27) to (-25.4, -6, -27) | -6 |
| DepthsMid | tunnel w 3.4 | (-10.6, -6, -27) to (12.4, -6, -27) | -6 |
| DepthsSouth | tunnel w 3.4 | (23.4, -6, -47.9) to (23.4, -6, -54) to (0, -6, -54) to (0, -6, -59.6) | -6 |
| ReliquaryStair | tunnel w 3.2 | (0, -6, -86.6) to (0, -6, -89.1), up north to (0, 9, -114) **outside the north wall**, east to (18, 9, -114), up south to (18, 24, -89.1), to (18, 24, -85.5) in the keep yard | -6 to 24 |
| HiddenPassage | tunnel w 2.6 | (64.8, 24, -32.4) in the Noble Wing, to (64.8, 24, -30.6), down to (64.8, 12, -8.1), to (64.8, 12, -1.8) in the bailey | 24 to 12 |

### 1.5 Other pieces
- **Stairs** (`STAIRS`, 12 straight flights): bailey to the east walk (131.5, 73.5 to 39.5); two bailey to south-walk stairs (+-23.5 to +-57.5, z 81.1); bailey to the Rule Wall (-45 to -93, z -1.9, 12 to 44); Rule Wall down into the inner castle (-56 to -88, z -8.9, 24 to 44); the Gate Yard's west wall (z 58.5 to 77.5, 6 to 20); inner west walk (x -97.5, z -14.5 to -46.5, 24 to 46); the timber barracks stair (12 to 20.4) and scaffold (20.4 to 34); the wall-top stair (-135, z 21.5 to 1.6, 34 to 44); two short tower stairs (44 to 46) at x +-100.8.
- **Bridges**: barracks roof to granary roof (-126.3, z 22.4 to 15.6, y 20.4).
- **Ledges** (the Cliff Path): (145, 6, 99), (145.5, 6.9, 84.6), (142, 7.7, 72), (141.8, 9.1, 50), (142.5, 10.3, 32), (142.5, 11.1, 20), (141, 11.7, 12), (136.5, 12, 9) to the breach.
- **Drawbridge** from (0, 6.1, 99) to (0, 6.1, 86.9), 7 m wide.
- **Shrines** (5): Siege (97.2, 178.2), Gate Yard (10.8, 59.4), Stables (77.4, 50.4), Chapel (-45, -23.4), Vault (-18, -6, -21.6).
- **Bosses**: Gate Yard arena (0, 6, 69.3), 34.2 x 16 x 28.8, fog at (0, 6, 80.55), Sir Odo Vane. Great Hall arena (0, 24, -46.8), fog at (0, 24, -26.7), High Commander Aldous Grey. Reliquary arena (0, -6, -72.9), fog at (0, -6, -59.6), Lord Censor Aubrecht.
- **Shortcut gates** (6): YardGateDoor (0, 6, 54; opens when Odo dies), GreatHallBackDoor (10, 24, -67.7; Aldous), ReliquaryBackDoor (0, -6, -87.7; Aubrecht), NorthPosternDoor (36, 24, -102.6; Aubrecht), RuleGateDoor (0, 17.3, -5.4; by hand from the inner side), SecretDoorExit (64.8, 12, -5.4; by hand from the passage). **Secret wall** at (64.8, 24, -29.9).
- **Chests** (11), **packs** (59 packs, 94 spawn points), **cover**, **props**, **smoke**, **graves**: as listed in the layout file.
- **Arrivals and exits**: from the Tithelands at (108, 180), exit at (120.6, 192.6); from the Sallow Mire at (36, -120.6), exit at (36, -136.8), outside the north wall.

---

## 2. Existing rooms and structures (what a player can walk into)

| Level | Enterable spaces today |
|---|---|
| Exterior | Siege Lines camp (tents, palisades, trenches, ballistae on platforms, trebuchets), the ditch and drawbridge, the Cliff Path ledges, the gorge and the culvert mouth, the open west hill and the north shelf (not designed, see section 5) |
| L1 (12 m) | Gate Yard (6 m), the bailey yards and Drill Court, Barracks, Granary (roof only from outside; one door), Mess Hall, Armoury, the stables, smithy and kennel sheds, 2 guard posts, the south, east and west wall walks (34), the barracks and granary roofs (20.4), the Gate Yard's west wall top (20) |
| L2 (24 m) | inner ward, Great Hall (one 20 m high room), Chapel, Noble Wing (with an upper floor at 30), Guard Quarters, Commandery, Archive; the Rule Wall walk (44) and the inner walls (46) |
| L3 | nothing above 30 m inside a building; only the wall walks at 44 and 46 |
| L4 | nothing: the keep is a solid block |
| B1 | culverts and their chamber (-1), the stables shaft, the crypt stair, Crypt Hall, Vault, Experiment Hall, Reliquary (-6), the Reliquary stair, the hidden passage |

**Interior detail today.** Halls are plaster boxes with a slate roof, flagstone floor, painted windows and warm lights. Dressing is drawn in code: tables, bunks, pews, an altar, stalls, crates, tombs, black-stone shelves, cages, caskets. No doors swing: a doorway is just a gap.

---

## 3. Existing underground and its connections

| Brief's name | In the code? | Code name and what it connects |
|---|---|---|
| Crypt Hall | **yes** | `CryptHall` (-68.4, -6, -27). N: CryptStair (up to the chapel). E: DepthsWest |
| Depths West | **yes** (a corridor, not a room) | `DepthsWest`, CryptHall to Vault, 35.6 m |
| Depths Mid | **yes** (a corridor) | `DepthsMid`, Vault to ExperimentHall, 23 m |
| Depths South | **yes** (a corridor) | `DepthsSouth`, ExperimentHall N door to the Reliquary S door (the fog) |
| Vault | **yes** | `Vault` (-18, -6, -27), Vault Shrine |
| Reliquary Crypt | **yes, named `Reliquary`** | (0, -6, -72.9), Aubrecht's arena |
| Reliquary Stair | **yes** | `ReliquaryStair`, the back door to the keep yard (18, 24, -85.5); the gate opens when Aubrecht dies |
| Experiment Hall | **yes** | `ExperimentHall` (23.4, -6, -34.2) |
| Archive | **not underground** | `Archive` is a surface hall in the inner ward (L2) |
| Guard Quarters | **not underground** | `GuardQuarters` is a surface hall (L2) |
| Hidden Passage | **yes** | `HiddenPassage`, Noble Wing (24) down to the bailey (12) through the SecretDoor arch in the Rule Wall. It is a sloping corridor at surface depth. It does **not** come out at the stables, as the plan's parts table says |
| Culvert A | **yes** | `CulvertsA`, gorge mouth to CulvertChamber |
| Culvert B | **yes** | `CulvertsB`, CulvertChamber to StablesShaft |
| Culvert C | **no** | does not exist |
| (stables shaft) | yes | `StablesShaft` with a ladder (`castle_works.gd:1461`, hard-coded to this room) |

**The two underground networks do not meet.** The culverts (-1, under the east bailey) and the depths (-6, under the inner castle) are about 60 m apart. The depths are one line (chapel, crypt, vault, experiments, Reliquary) with one way back up (the Reliquary stair, after the boss). The underground is not an alternate route through Highcrown yet. It is a dead-end dungeon wing and a gate bypass.

---

## 4. Current playable routes (all walked by `fortress_walk_check`)

1. **Main**: King's Way, Bridgehead, drawbridge, Great Gate, Gate Yard (Odo), Yard Gate, ramp, bailey, Drill Court, Rule Wall stair (-45 to -93, 44), Rule Wall walk, inner stair down (-88 to -56, 24), inner ward, Great Hall (Aldous), back door. **The keep can't be entered.** The route ends in the keep yard, and the way on is the North Postern to the mire (after Aubrecht).
2. **Cliff Path** (east, optional): Siege Lines, the gorge track, the ledges, the breach (135, 9), the bailey near the armoury. This skips the Gate Yard.
3. **Culverts** (optional): the Sluice in the gorge, CulvertsA, the flooded chamber, CulvertsB, the shaft ladder up into the stables. This skips the Gate Yard.
4. **Rooftops** (west): barracks stair, barracks roof, plank bridge to the granary roof (chest), scaffold to the west walk (34), wall-top stair to the Rule Wall walk (44), down into the inner castle. This skips the Rule Wall stair guards.
5. **Depths**: chapel, crypt stair, crypt, vault, experiments, Reliquary (Aubrecht), Reliquary stair, keep yard.
6. **Shortcuts back**: Rule Gate (from inside), hidden passage (Noble Wing to bailey), Yard Gate and Great Hall back door (boss kills), Reliquary door and North Postern (Aubrecht).

**Walk check re-run today:** see the note at the very end of this file.

---

## 5. What is missing against the brief

| Brief asks | Today | Gap |
|---|---|---|
| L3 Upper Keep: command chambers, knight quarters, upper archives, tower interiors, secret rooms, restricted stairs | none | **all missing**. Nothing inside a building above 30 m. |
| L4 Spire / Throne, final boss at the throne | the keep is a solid box; a throne stands in the Great Hall at 24 m | **missing**. The throne room, spire, final approach and keep roof are all missing. |
| Several approaches to the important spaces | the inner castle can be reached 3 ways; the keep 0 ways | the keep needs 2 or 3 approaches |
| Great Hall balconies and upper walkways | a single tall room | **missing** |
| Rooftop route (the reference has it on the east) | west barracks roofs only | **east and inner-castle rooftops missing** |
| Cliff route (the reference has it on the west) | the Cliff Path is on the east (gorge) | **the west has no designed route**, and an undesigned way round (see the risk below) |
| Armoury shortcut, unlocked from inside | the armoury is a dead-end room | **missing** |
| Sewer route that is a real alternate route, B1 a second dungeon | culverts only reach the stables; the depths are linear | **link the culverts to the depths**; add rooms (prison, flooded cistern, ossuary) |
| Prison / holding | none | **missing** (owner decision: add one in B1) |
| Culvert C, statue processional, ossuary, ritual chamber, alchemy lab | none | **missing** |
| Tower interiors with staircases | every tower is solid | **missing** (the kit has no hollow tower and no spiral stair) |
| Hidden passages between buildings, secret rooms | one secret wall | the one secret wall does not work (see the bug below) |
| Map: standalone 2048 map plus L1 to L4 and B1 floor plans | `maps/highcrown_map.png` (a top-down render), `maps/highcrown_underground_map.png` | no floor plans; `ZONE2_HIGHCROWN_MAP_V2.svg` and `ZONES_DESIGN.md` section 4 describe the **old walled-town design** (Reedgap, Lower Town, Scarp) and are out of date |

### Problems found in the existing build
1. **Major risk: the whole fortress can probably be walked round outside on the west.** Measured ground: the Siege Lines' west end (-150, 120) is at 6, then the hill climbs to (-160, 100) at 20.8 and (-165, -100) at 24.3. From there a level shelf runs at 23.3 along z -104 to -106 behind the north wall. North of the NW tower it drops 5.6 m over 6 m to the north slope (17.5), then runs on to the Sallow Mire exit at (36, -136.8). No slope on this line is steeper than about 43 degrees, and the player can walk up 45 degrees. There are no trees within 4 m of the walls (`forest()` is 0 there). This is very likely a way to skip all of Highcrown. **It needs a body-walk test** (QA) **and a land fix.**
2. **Bug: the noble wing's secret wall doesn't block its doorway.** `SECRET_WALL` (`highcrown_layout.gd:335`) is placed unrotated (`make_zone_scenes.gd:90-97`). `secret_wall.gd` builds its slab 0.4 m thick along x and `width` (2.6) along z. The doorway it should close is in the noble wing's **south** wall: x 63.5 to 66.1 at z -29.7. So the slab stands lengthwise in the middle of the opening, and leaves two gaps about 1.1 m wide (x 63.5 to 64.6 and 65.0 to 66.1). The player's capsule is 0.7 m wide, so you can walk past without pushing the wall. The walk check removes every lock before it walks (`fortress_walk_check.gd:53-58`), so this was never tested.
3. **No gate, fog gate or secret wall can be turned.** `GATE_DOORS`, `FOG_GATES` and `SECRET_WALL` carry a position only. Every shortcut gate faces north-south and opens from its north (-Z) side. Doors in east-west passages, and doors that open from the south, need a yaw.
4. **Aldous Grey is optional.** The Great Hall is 27 m wide in a 200 m wide ward. The keep yard behind it can be reached by walking round the hall, so his kill opens nothing you need.
5. A **sloping bridge doesn't open the parapet of the roof it arrives on**: `castle_works.gd:898-902` checks only the bridge's first end (`ba`). This matters for any bridge between roofs of different heights.
6. **Bridges don't open tower parapets** (`_tower_ways`, `castle_works.gd:441-463`, counts walls and stairs only), and **bridges or roofs that meet a wall walk don't open its parapet** (`_find_openings`, line 169, counts stairs only).
7. `_ledge` (`castle_works.gd:1146-1153`) puts the rope rail and posts on the **east** side only, because it was built for the gorge. A ledge with the drop on its west side would get its rail on the wrong side.
8. `_ladders` and `_water` are hard-coded to one room each (`StablesShaft`, `CulvertChamber`).
9. The great Gatehouse's twin towers are solid. The GateBows stand on top with no way up (perched by design).
10. **Docs disagree with the code:** the plan's parts table says the hidden passage "drops back into the stables" (it comes out at the Rule Wall at x 64.8). The plan lists a "stables grate" shortcut that isn't built. `ZONES_DESIGN.md` section 4 and `ZONE2_HIGHCROWN_MAP_V2.svg` show the v2 walled-town design that the fortress replaced. The export map's labels are multiplied by 0.9 (`export_zone_map.gd`) because they were typed in v2 numbers.

---

## 6. Technical limits

- **How the castle is built.** `CastleWorks` (`castle_works.gd`) is one Node3D in `highcrown.tscn`. In `_ready()` it reads the layout script and builds every wall, tower, stair, hall, tunnel, ledge and prop **at run time, on every machine, in the same way**. The scene file stays small (52 KB) because the geometry isn't saved in it. A future editor can't move a wall in the Godot editor: positions change in `highcrown_layout.gd`, and then `tools/make_zone_scenes.gd` regenerates the scene (spawns, shrines, gates, chests).
- **Meshes.** All geometry is merged into **one mesh per material for the whole fortress** (`_box` to `_st` to `_commit`, `castle_works.gd:1518-1637`). That is cheap in draw calls, but nothing is ever culled: the camera draws every triangle of the fortress, the underground included. Adding the keep's floors, galleries and the new B1 rooms will raise the cost. The fix is to **merge per district** (one batch per material per area, plus a separate underground batch that is hidden while the camera is above ground, as `underground_cull.gd` does for the Gullet).
- **Collision.** It is one `StaticBody3D` holding thousands of box shapes (every `_box(..., true)`), plus cylinders. Floors are flush slabs. Stairs walk on a hidden slope along the step noses. Rails and end caps keep people from falling. The player walks up to 45 degrees; the stairs are about 34 degrees.
- **Interiors.** A hall is one room: four walls with door gaps (doors only at floor level, 4.2 m high), one optional timber upper floor at +6 m over the north half (`"upper"`), a pitched or walkable flat roof, and no partitions. The keep is a solid box. Underground rooms are boxes with walls, a floor, and a ceiling only where they're fully under the ground. Tunnels are straight pieces between corner cells, with stepped floors where they climb. **There is no hollow tower, no spiral stair, no multi-storey building, no door above the ground floor, and no lift.**
- **Navigation.** The game has **no NavigationRegion3D or navmesh at all**. Enemies steer in a straight line at their target. When one gets stuck on the way home, it is put back at its spawn (`enemy.gd:1637-1650`). Patrols walk straight lines between points. **So an enemy can't follow a player up or down a stair it isn't already on.** Every fight has to be designed to happen on one floor, using stairs as chokepoints, ranged enemies on galleries and walks, and leashes. Sight does respect floors and walls (`enemy.gd:1070`, a ray test), so a pack on K3 won't see you through the K2 ceiling.
- **Enemy sleep** (`enemy_sleep.gd`) is a 3D distance of 90 m, and enemies beyond 130 m fade out. Packs on stacked keep floors will all be awake while anyone is in the keep, which is fine.
- **Underground threshold.** `DayNight.CAVE_BELOW = 0.0` (`day_night.gd:16`): a **camera below y 0** gets the full underground look (no sun, no rain, a dark gloom). Above 0 it is indoors only inside the boxes that CastleWorks registers (halls 0.75, under-ground rooms and tunnels 1.0). The culverts' floor (-1) puts the camera above 0, so they rely on those boxes. **Every new interior (keep floors, towers, the cistern) must register its own indoor box.**
- **Multiplayer.** The game is host-authoritative. Shortcut gates, secret walls and boss kills are **world flags** (`WorldState`), saved in the host's world and replicated to friends. Fog gates seal while a boss fights. A boss's health scales with the players inside its arena box when the fight starts. A lift or any other moving floor would be **new networked code** (it doesn't exist).
- **Checkpoints.** Shrines heal, refill flasks, **respawn every enemy and boss**, set your respawn point, and give the bank and fast travel. After a death your pile goes to the boss door if you died in a boss room, or to your last safe ground after a fall. Falls: up to 5 m is safe, and damage rises to lethal at 15 m. Plunge attacks work from 2.5 m.
- **Performance today.** 85 to 108 FPS at 1280x720 in the plan's pictures. Hundreds of lights fade out between 38 and 50 m, with no shadows.
- **Size of the zone.** 460 m, with edges at +-222. The fortress spans about x -137 to 137 and z -104 to 99. There is room west (x -137 to -222) and north (z -104 to -222), and the gorge lies east.

---

## 7. The proposed redesign in one page

**Keep everything that is built, and grow up, down and sideways from it.**

- **The keep becomes the dungeon's crown (L2 to L4).** It keeps its footprint. Inside it get four floors: Keep Guardroom (24), Knights' Quarters (35), Command Chambers with a Keep Shrine (46), and the **Throne Hall (57, 18 m high)**. A turret spiral leads to the **Spire Walk** on the roof (78), the view that shows the whole fortress. The roof drops from about 102 to 78 m, and the spire still reaches about 108.
- **Three ways into the keep**, all ending inside it:
  - Main: the Great Hall's new **grand stair and galleries (35)**, a covered bridge, then the keep's second floor.
  - Rooftops (east, new): Commandery roof, a sloping bridge, the Noble Wing roof, the new **Noble Tower**, the **Sky Bridge (46)** to the east wall, the walls, then the **Keep North Bridge** into the Command Chambers.
  - Depths: the Reliquary stair comes up beside the keep. The keep's east postern opens from inside (a shortcut).
- **The inner wall ring is split in two by gates** that open from the keep side. So the walls become a reward for the rooftop route, not a free bypass.
- **The armoury shortcut**: the Rule Wall's south-east corner tower becomes the hollow **Armoury Tower**, with a spiral from the bailey (12) to the inner ward (24). Its gate opens from inside.
- **West cliff route (new)**: the Westfoot path along the outside of the west curtain, then the **Midden** (a walled pit below the inner castle, 8 m), the **Scarp Ledges** up the rock under the inner west wall, the hollow **Scarp Tower**, and the west wall walk (46). The land is cut so that this replaces the undesigned way round the north.
- **B1 becomes a second dungeon and a real route.** New **Culvert C**, a flooded **Cistern**, the **Undercroft Stair** under the Rule Wall, the **Gaol** (prison: cells, stocks, a gaoler's room; the prisoners are walked from here to the experiments), and a passage into the Experiment Hall. Sewer to depths becomes a loop. Also a **Midden Drain** into the crypt, behind a grate opened from the crypt side; a secret **Ossuary**; and a statue-lined **Processional** before the Reliquary. The black stone glows **toxic green** (owner decision).
- **One more L1 tower**: the hollow **Gorge Tower** joins the Cliff Path, the east wall walk and the bailey.
- **Bosses**: the three stay. Recommended: Aldous Grey moves from the Great Hall to the Throne Hall, and the Great Hall becomes a large elite fight (the "Muster"). This needs the owner's OK.
- **Kit additions** (in `castle_works.gd`): yaw for gates; hollow towers with spiral stairs; multi-storey halls with upper doors, galleries and partitions; a hollow keep; parapet openings for bridges and roofs; lists for ladders and water; ledges with the drop on either side; per-district meshes.
- **Order of work**: tech fixes, then land, then the keep and the Great Hall, then the walls and rooftops, the armoury, B1, the west and gorge routes, then encounters, dressing, maps and QA. Full detail in `MASTER_PLAN.md`.

---

**Walk check re-run 2026-11-29, about 05:30** (`Godot_console --headless --path . --script res://tests/run.gd -- fortress_walk_check`). Result: **PASS, 0 problems**. It probed 11,959 floor spots, walked 33 routes, and flooded 41,919 places. Before walking, it took out all 10 locks (3 fog gates, 6 shortcut gates, the secret wall). So it proves the building is sound, but it says nothing about the locks, and nothing about the ground outside the walls.
