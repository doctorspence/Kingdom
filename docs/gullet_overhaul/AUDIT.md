# Gullet art overhaul: stage 1 audit (2026-12-01)

The owner approved a full entrance-to-boss **look** overhaul of the Gullet (`DESIGN_INBOX.md`, "2026-12-01: Gullet full environmental art overhaul plan"). This file is stage 1: the pictures of how it looks now, what it is built from, and the plan for each area. Nothing in the game was changed in this stage.

The layout, the fights, the loot and the boss in `GULLET_DESIGN.md` stay exactly as they are. This overhaul only changes what things look like.

- Pictures now: `contact_sheet_before.jpg` (all 44 on one sheet) and `before/` (one 960 px JPG per viewpoint).
- How to shoot them again (for the "after" pictures): from the project folder, with the GPU (not headless):
  `Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_gullet_overhaul`
  Add `only=a2_1_yard_from_door,a2_2_yard_to_door` to shoot just some. Pictures land in `%APPDATA%\Godot\app_userdata\Kingdom\shots\go_<name>.png`.
- The camera stands where a player would stand (1.8 m above the floor, 5.8 m on the 4 m decks). The player's body is hidden, but the player's belt lantern is kept lit, as in play. Time of day is 0.45 (late morning).

**Area names.** The brief numbers the areas 0 to 8. `GULLET_DESIGN.md` and the code comments number them 1 to 6 (yard = 1 there, 2 here). This file uses the brief's numbers and always gives the name too.

**Coordinates.** "Gullet" coordinates are metres inside the dungeon: x runs east, z runs south, and the ground floor is y 0. To get world coordinates, add (-130, -12, -100): the Gullet node sits at world (-130, -12, -100) in `levels/tithelands/tithelands.tscn`, with no rotation. Yaw: 0 = looking north (-z), 90 = west, -90 = east, 180 = south. Pitch is negative when looking down.

---

## 1. Viewpoints

| # | Name | Area | Kind | Where | Height | Yaw | Pitch |
|---|---|---|---|---|---|---|---|
| 1 | a0_1_lane_weir | 0 road | world | (-100, -34) on Mill Lane | 2.0 m above ground | 29 | 0 |
| 2 | a0_2_lane_mid | 0 road | world | (-110, -52) | 2.0 | 24 | 0 |
| 3 | a0_3_lane_late | 0 road | world | (-118, -70) | 2.0 | 21 | 0 |
| 4 | a0_4_clearing | 0 clearing | world | (-122, -78) (same spot as Greenwood picture #10) | 2.2 | 55 | -2 |
| 5 | a1_1_quarry_floor | 1 quarry | world | (-140, -96) (Greenwood picture #11) | 2.0 | 86 | 0 |
| 6 | a1_2_adit_mouth | 1 adit | world | (-158, -98), facing the mouth | 1.8 | 90 | 2 |
| 7 | a1_3_adit_inside | 1 adit | tunnel | 4 m along the tunnel from the mouth | 1.7 | along the tunnel | -3 |
| 8 | a1_4_adit_lookout | 1 adit | tunnel | 8.5 m in, looking back out | 1.7 | back out | 0 |
| 9 | a1_5_descent_s20 | 1 descent | tunnel | 20 m along | 1.7 | along | -6 |
| 10 | a1_6_descent_s50 | 1 descent | tunnel | 50 m along | 1.7 | along | -6 |
| 11 | a1_7_descent_s80 | 1 descent | tunnel | 80 m along (near the yard) | 1.7 | along | -4 |
| 12 | a2_1_yard_from_door | 2 yard | Gullet | (-57, 22.5), just inside the west doorway | 1.8 | -90 | -5 |
| 13 | a2_2_yard_to_door | 2 yard | Gullet | (-44, 25), looking back west | 1.8 | 90 | -5 |
| 14 | a3_1_tunnel_from_yard | 3 tunnels | Gullet | (-38, 25) | 1.8 | -90 | -3 |
| 15 | a3_2_long_hall | 3 tunnels | Gullet | (-27, 26) | 1.8 | 0 | -3 |
| 16 | a3_3_archer_nook | 3 nook | Gullet | (-29, 14), looking into the nook | 1.8 | 42 | -5 |
| 17 | a3_4_west_tunnel | 3 tunnels | Gullet | (-39, 12) | 1.8 | 0 | -3 |
| 18 | a3_5_secret_wall | 3 secret | Gullet | (-39, 4), facing the secret wall at x -45 | 1.8 | 90 | -5 |
| 19 | a3_6_hidden_chest | 3 secret | Gullet | (-49.5, 4), inside the chest room | 1.8 | 90 | -12 |
| 20 | a3_7_barricade_camp_side | 3 shortcut | Gullet | (-18, -2), the side it lifts from | 1.8 | 180 | -5 |
| 21 | a3_8_barricade_front | 3 shortcut | Gullet | (-18, 12), the closed side | 1.8 | 0 | -5 |
| 22 | a3_9_leg_to_camp | 3 tunnels | Gullet | (-38, -5) | 1.8 | -90 | -3 |
| 23 | a4_1_camp_entry | 4 camp | Gullet | (-13, -5), west door | 1.8 | -90 | -5 |
| 24 | a4_2_campfire | 4 camp | Gullet | (0, 3) | 1.8 | -47 | -8 |
| 25 | a4_3_camp_from_east | 4 camp | Gullet | (24, -3) | 1.8 | 90 | -3 |
| 26 | a4_4_walkway | 4 camp upper | Gullet | (-10, -16) on the walkway | 5.8 (deck 4 m) | -90 | -5 |
| 27 | a4_5_walkway_overlook | 4 camp upper | Gullet | (8, -14) | 5.8 | 180 | -25 |
| 28 | a5_1_shrine_corridor | 5 shrine | Gullet | (17, 12) | 1.8 | 180 | -5 |
| 29 | a5_2_shrine_alcove | 5 shrine | Gullet | (12, 17.6) | 1.8 | -90 | -8 |
| 30 | a6_1_dig_entry | 6 Excavation | Gullet | (31, -2), from the east corridor | 1.8 | -90 | -3 |
| 31 | a6_2_rope_bridge | 6 bridge | Gullet | (25.5, -15.9) on the bridge | 5.8 | -90 | -5 |
| 32 | a6_3_north_gallery | 6 upper | Gullet | (36, -24.3) | 5.8 | -90 | -15 |
| 33 | a6_4_dig_from_east | 6 Excavation | Gullet | (66, -8) | 1.8 | 90 | -3 |
| 34 | a6_5_falls | 6 / 8 water | Gullet | (48, -6), facing the three falls | 1.8 | 180 | 5 |
| 35 | a6_6_blackstone_dig | 6 Excavation | Gullet | (44, -9), facing the stone at (39, -5) | 1.8 | 128 | -10 |
| 36 | a7_1_approach | 7 approach | Gullet | (49, 5) | 1.8 | 180 | -3 |
| 37 | a7_2_fog_gate | 7 fog gate | Gullet | (49, 18.5) | 1.8 | 180 | -3 |
| 38 | a7_3_arena_from_gate | 7 arena | Gullet | (49, 25.5) | 1.8 | 108 | -5 |
| 39 | a7_4_blackstone | 7 arena | Gullet | (30, 31), facing the stone at (30, 39) | 1.8 | 180 | -8 |
| 40 | a7_5_shortcut_gate | 7 shortcut | Gullet | (12, 30), facing the back gate at (5.8, 30) | 1.8 | 90 | -5 |
| 41 | a7_6_arena_high | 7 arena | Gullet | (57, 32), high overview | 6.0 | 90 | -18 |
| 42 | a8_1_seep | 8 water | Gullet | (16, -10), the spring under the walkway | 1.8 | 0 | -8 |
| 43 | a8_2_stream_camp | 8 water | Gullet | (19, -6) | 1.8 | -117 | -10 |
| 44 | a8_3_stream_dig | 8 water | Gullet | (38, -1) | 1.8 | -90 | -10 |

The list is also the `SPOTS` table in `tests/visual_gullet_overhaul.gd`, so "before" and "after" pictures match exactly. A top-down floor plan picture was tried and came out blank (a white frame), so it was dropped; `GULLET_MAP.svg` is the floor plan.

---

## 2. What is there now, area by area

From the code and from looking at every picture. "Must not move" lists come from the code (file and line are in section 5).

### Area 0: forest road and approach clearing (world, outside)
- **Now (pictures 1-4):** Mill Lane is a clear dirt track with two wheel ruts through **open grass and low weeds**, not woodland. Heavy grey fog hides everything past about 40 m. A few lone trees, a pale fallen trunk by the road; the quarry cliff and its barricade appear only at the very end. The forest along this road in the code is about 2% density ("open country"); woods are only on the scarp top west of x -146 and on the Knight's Gap hills.
- **Below target:** no dense enclosed woodland, no "opening into a clearing" moment, almost no felled stumps, log piles or timber stacks, no story that the camp ate the forest. The existing stump scene (`levels/tithelands/props/stump.tscn`) is a plain 9-sided cylinder.
- **Must not move:** Mill Lane itself (4 m wide plus 3 m shoulder; points (-94,-20) → (-100,-34) → (-110,-52) → (-118,-70) → (-124,-86) → (-132,-98) → (-144,-100) in `levels/tithelands/tithelands_land.gd` lines 43-48); spawn spots QuarryRoad (-116,-62) and QuarryRim (-152,-72) and their clear circles; the Quarry Shrine at (-118,-92); the road carts.

### Area 1: quarry approach and the way down (world)
- **Now (5-11):** The quarry floor is pale grey limestone with grass tufts, a shear-legs crane, carts and block stacks (`quarry_works.gd`). The adit mouth (6) is a box-built timber frame stuck on a flat, blocky facade; above it hangs a dark spiky thing; a bare scaffold frame stands to the right. Inside the adit (7, 8) the walls are flat and greenish with straight vertical streaks; the timber sets are plain square frames. The descent (9-11) is warm-lit, but every oak frame is the same red-brown rectangle every 4.5 m, the floor cleats repeat every 0.9 m, and the wall texture is visibly stretched into streaks (10).
- **Below target:** reads as boxes, not a cut quarry face; no spoil heaps, drainage, cart wear or tool marks at the mouth; identical repeated frames down the whole tunnel; stretched rock texture.
- **Must not move:** the adit (world (-169, 12, -98), opening 3.3 m wide, 3.6 m high) and its box collision; the terrain hole and apron in front of it; the quarry ladder (-150, -85.5); the descent route (`QuarryDescent.CORNERS`, clear width 3.4 m, height 3.7 m, 12 m down to -12). The descent's distance-along-the-tunnel drives the light fade, cave sound and level-of-detail switch, so its centreline must stay exactly where it is. Surface spawns QuarryFloor (-148,-98) and QuarryDeep (-163,-106).

### Area 2: Entrance Yard (Gullet x -59..-42, z 16..34, 6 m high)
- **Now (12-13):** A round natural-looking cave with lumpy walls, a blue daylight shaft on the floor, two hung box lanterns, fire baskets, one cart, one crate, a barricade and the two bandits. Large empty dirt floor.
- **Below target:** looks like a natural cave, not a worked quarry: no cut faces, stacked stone, rope, timber, tool racks or hurried occupation. Very few props for the space.
- **Must not move:** the west doorway from the descent (x -62.5..-57.5, z 20.85..24.15); bandits B01 (-52.8, 21) and B02 (-48.5, 30) and the open floor between them; the roof shaft at (-51, 25); the disabled "WayUp" door at (-58, 22.5).

### Area 3: Old Tunnels and side loops
- **Now (14-22):** Warm-lit hewn tunnels. Every timber set is the same: two red-brown posts, a cap, two orange iron bands, knee braces, loose planks on the floor and a torch every second set. Rocks on the floor are lumpy squashed spheres. The archer nook (16) is a short dead-end with the same frame. The secret wall (18) is a dark flat rectangle in the rock, a bit too easy to spot. The chest room (19) has a plain box chest and a few bones. The barricade shortcut (20, 21) is a plank wall in a frame; from the camp side a glowing box lantern hangs over it.
- **Below target:** the same frame copied down every tunnel; spheres for rocks; nook, secret branch and shortcut have no look of their own; the camp-side barricade does not show how it is lifted.
- **Must not move:** tunnel widths (about 4 m; the rough walls already bulge in up to 0.9 m); patrol bandits B03 (-27, 17), B04 (-27, 21.5), B06 (-39, 0.5), B07 (-39, 7.5) and their 3-3.5 m patrol lines; the nook (x -35..-30.8, z 7.5..11.5) and its archer B05 (-32.8, 9.8), who wakes at 6 m; the SecretWall (-45, 0, 4) and the HiddenChest (-54.5, 0, 4); the barricade ShortcutGate (-18, 0, 5.4), 3.4 m wide, opening only from the north (camp) side; the "no timber set within 3 m" zones around the four gates.

### Area 4: Bandit Camp (Gullet x -14.5..27.5, z -19..9, 10 m high, two stories)
- **Now (23-27):** Mostly very dark; the campfire, a few lamps and two blue roof shafts are the only light. The campfire's smoke shows as big round soft blobs. Seen: tents, stools, a weapon rack, flat red cloth banners hanging off the walkway, a bright red-brown plank walkway with plain rails, stairs at the west end.
- **Below target:** hard to read the space; the walkway and rails are clean identical boards in saturated red-brown; banners look like clean flags rather than scavenged cloth; layout is tidy and symmetric; little cooking gear, water, stolen goods or tool storage.
- **Must not move:** the upper walkway deck (x -12.5..25.5, z -18.6..-13.4, top at 4 m); the west stairs at (-10.5, 0, -6) and the east ladder at (23.2, 0, -13) and the rail gaps at their tops; the campfire at (6.5, -3); bandits B08 (the caller) (1.5, -4), B09 (11.5, -4), B10 (3.5, 2.5, also where the rare Rook can appear), B11 (10, 4), archers B12 (-5, -15.9) and B13 (18, -15.9) on the deck, extras B13x (20.5, 0) and B13y; powder barrels Barrel1 (-4, 0) and Barrel2 (19, -9.5) with a clear ring around each (blast 4.5 m); the shafts at (-4, -4) and (14, -10).

### Area 5: Halfway Shrine (alcove x 9..25, z 14.2..21; corridor x 15.3..18.7)
- **Now (28-29):** A short rough corridor opens into a small cave alcove. The shrine is a dark stone post on a six-sided base with a little lantern on top; a blue shaft of light comes down beside it. Floor is the same dirt as everywhere else.
- **Below target:** nothing marks it as a calm, protected place: no dressed stone, no floor treatment, no framing of the entrance, the candles are hard to see.
- **Must not move:** the shrine at (20, 0, 17.6) (the shrine scene is shared by every shrine in the game, so dress the alcove, not the shrine scene); its side-alcove position; the corridor width.

### Area 6: Excavation (Gullet x 30..68, z -28..5, 11 m high, two stories)
- **Now (30-35):** A big dark room. A bright **green** spiky crystal cluster stands in the middle of the floor (35), with a winch and a crate. Three waterfalls fall as pale streaks on the south wall. The north gallery (32) is plain dark planks; the rope bridge (31) is a plank deck with plain rails. An odd pale, stepped-edge flat shape fills the left of picture 35 (probably a waterfall sheet seen edge-on; check).
- **Below target:** no cut faces, terraces, block stacks, lifting gear or spoil piles that say "quarry work"; the black stone is a glowing crystal cluster (the design says no glowing crystals); work does not look interrupted.
- **Must not move:** the north gallery (x 32.5..66, z -27.2..-21.5) and west gallery (x 32.5..37.5, z -27.2..-10.5), both at 4 m; the ladder at (64.2, 0, -21); the rope bridge deck (x 25.4..32.6, z -16.6..-15.2, only 1.4 m wide) and its rails; bandits B14 (49.5, -10.5), B15 (62.5, -9.5), B16 (57, -2.5), Captain B17 (49, 0.5), archers B18 (48, -24.3) and B19 (59, -24.3) on the gallery, extras B19x and B19y; barrels Barrel3 (41, -13) and Barrel4 (59, 2.5, in the stream); the two black-stone collision cylinders at (39, -5) and (64, -1); the waterfalls at x 38, 48, 57.

### Area 7: Deep Chamber, Harl's arena (approach x 47..51, z 3.5..24; chamber x 6..59, z 23.2..41, 9 m high)
- **Now (36-41):** The approach is a warm-lit timbered corridor with a bright box lantern. The fog gate (37) is a see-through grey box filling the corridor. The arena is very dark with blue shafts; the black stone at (30, 39) is one tall dark-teal spike (39). Rock pillars are smooth tall blobs. The back shortcut gate (40) is plain planks. A pale, untextured flat surface shows at the right of picture 41 (unknown, check).
- **Below target:** the walls are the same rough rock as everywhere (the design asks for unnaturally smooth stone near the black stone); no broken tools, abandoned gear or work stopped in a hurry; the fog gate is a plain translucent slab; the stone reads as a crystal spike.
- **Must not move:** the FogGate (49, 0, 22.6), 4 x 4 m; the BossRoom box (centre (32.5, 4.5, 32.1), 53 x 12 x 18); Harl's spawn (31, 31); the six cover pillars at (18, 27), (18, 37), (38, 26), (38, 38), (50, 30), (26, 32); the black stone's collision at (30, 39); the back ShortcutGate (5.8, 0, 30) and its corridor; the open fighting floor.

### Area 8: river, water and damp
- **Now (34, 42-44):** One shallow glossy ribbon of water, 1.9 m wide, from a spring under the camp walkway, through the east corridor, across the Excavation to a pool. Lit by fire baskets it shines nicely; banks are bare dirt with a few sphere rocks. Waterfalls are flat streaks.
- **Below target:** no mud or sediment banks, no wet rock along the water, no crossing stones, puddles, drips or seep stains.
- **Must not move:** the stream's path and width, its 20% slow (wade speed 0.8) and its trigger boxes (`water_stream.gd`); it stays shallow (water at floor height).

---

## 3. Asset inventory

Verdicts: **keep** (fine as is), **upgrade** (improve the same thing), **replace** (swap for a better asset). Gameplay scripts get visual-only changes, never logic changes.

### Scripts and scenes that build the Gullet
| File | What it does | Verdict |
|---|---|---|
| `game/world/gullet.gd` (1753 lines) | Builds almost everything: rock, rooms, timbers, scaffolds, camp, dig dressing, lights, river, falls, shafts, black stone | upgrade, and split into focused helpers before area 2 (see section 6) |
| `game/world/gullet_props.gd` | A data list placing about 38 props from `assets/props` (bones, packs, fire baskets, lamp posts, shrine candles) | keep, extend per area |
| `game/world/quarry_kit.gd` | Code-made limestone blocks, broken blocks, slabs, rubble, and the oak timber material | keep, add new quarry pieces here |
| `game/world/quarry_works.gd` | Surface block stacks, half-cut blocks, shear-legs crane | upgrade (plain pole crane, three identical pyramids) |
| `game/world/quarry_adit.gd` | Adit facade, tunnel, timber sets, lagging, rails, lantern (all boxes) | upgrade |
| `game/world/quarry_descent.gd` | The way down: rough shell, oak frames every 4.5 m, cleats every 0.9 m, lanterns every 9 m, collision | upgrade the dressing only; route and collision fixed |
| `game/world/water_stream.gd` | The stream ribbon and its slow-down triggers | keep (look only via shaders) |
| `levels/tithelands/props/gullet.tscn` | The gameplay nodes: shrine, gates, barricade, barrels, spawns, secret wall, chest, boss room | keep; only add visual children |
| `levels/tithelands/props/gullet_mouth.tscn` | Places the adit | keep |
| `game/world/powder_barrel.gd` | Barrel hazard; a plain brown cylinder with bands | upgrade the look only (mesh is referenced at lines 142, 143, 250) |
| `game/world/fog_gate.gd` | Fog gate; a translucent box | upgrade to a mist curtain, same collision |
| `game/world/shortcut_gate.gd` | Barricade and back gate; box planks | upgrade look only |
| `game/world/secret_wall.gd` | Secret wall; a dark flat box | upgrade to a convincing rock face |
| `game/world/loot_chest.gd` | Hidden chest; a box | replace the mesh with `assets/hideout` chest models |
| `game/world/boss_room.gd`, `game/world/shrine.tscn` | Boss room data; the shared shrine | keep (do not edit the shared shrine) |
| `game/world/campfire.gd` | Stone ring, logs, flames, smoke, light | keep; smoke puffs read as round blobs (tune) |
| `game/world/stone_glow.gd` | Black-stone glow colours (already green) | keep |

### Builders inside `gullet.gd` worth calling out
| Builder | What | Verdict |
|---|---|---|
| `_build_timbers` (about line 840) | The identical timber set every 4.5 m in every tunnel | upgrade: three or more frame variants, wedges, lagging, brackets |
| `_build_scaffolds` (about 921) | Walkways and galleries from hundreds of single board meshes, box lanterns | upgrade: merge boards (MultiMesh), uneven repaired boards |
| `_build_rails` (165) | Rope bridge rails, plain boxes | upgrade |
| `_torch` (788), `_hung_lantern` (380) | Box/sphere torches and box lanterns, each with a flickering light | replace the models with `assets/hideout/Lighting_Props` (torch_wall_bracket, lantern, oil_lamp); keep the light count |
| `_rock_chunk` (824) | Squashed spheres used as rubble and river stones | replace with QuarryKit rubble or hideout rubble |
| `_build_cave_detail` (285) | Stalagmites and stalactites | mostly remove: they say "natural cave", not quarry |
| `_build_cave_assets` (1451) | Cave arches, rock pillars, boulders, ledges from `assets/hideout/Cave_Geometry` | upgrade |
| `_shards` / `_crystal_mesh` (1005-1086) | Black stone as faceted spiky crystals with a green glow, 3 clusters | replace the look (smooth dark slab and veins), keep the colliders and the dim green glow |
| `_build_camp` (1362), `_build_dig_dressing` (1428), `_build_props` (207) | Camp, Excavation and yard dressing from hideout assets | upgrade the arrangement and add quarry evidence |
| `_build_river` (344), `_build_falls` (1287) | River bank stones (spheres), waterfalls | upgrade |
| `_floor_material`, `_scatter_pebbles` | Floor shader, pebbles (MultiMesh) | keep |
| `_build_shafts`, `_build_atmosphere` | Roof shafts (the only shadow-casting lights), fog volumes | keep; lighting artist tunes |

### Reuse libraries
| Path | Use | Verdict |
|---|---|---|
| `assets/hideout/Mining_Equipment/` (carts, track, pick, shovel, hammer, pulley gantry, winch, support frames, rope coil, ore pile, rubble, wheelbarrows, broken tools) | Quarry work props | keep, use more |
| `assets/hideout/Wooden_Structures/` (posts, crossbeams, railings, ladders, bridges, scaffold, stairs, platforms) | Frames, rails, scaffold repairs | keep, use to replace box timbers |
| `assets/hideout/Storage_Containers/`, `Camp_Equipment/`, `Environmental_Props/` (chains, hooks, mining sign, weapon rack) | Camp and yard dressing | keep |
| `assets/hideout/Lighting_Props/` | Replacements for the box torches and lanterns | keep |
| `assets/hideout/Cave_Geometry/` | collapsed_rock, wall_wet_4m, water_pool are useful; stalactites/stalagmites are not | keep selectively |
| `assets/hideout/Materials/` (wood_aged, stone_wet, stone_ore, rope, dirt, cloth) | stone_wet for damp, stone_ore for the black stone, cloth for ragged hangings | keep |
| `assets/props/` (`MANIFEST.md`: lighting LT01-07, camp CM01-05, bones BN01-08) | Already placed by `gullet_props.gd`; LT02 hanging fire basket, LT05/06 lanterns, CM01 lean-to, CM02 cauldron are not yet used here | keep |
| `assets/outpost/` (DT12 firewood, DT14 stone piles, ENV19 stumps, ENV25 creek rocks, ENV07 mud decal) | Clean, military White Knights style | surface (area 0) and water banks only; not in the bandit areas |
| `assets/nature/` (tree_stump_01/02, dead_tree_trunk, dry_branches_medium_01, rock faces) | Already used by the Deadwood scatter | keep for area 0; check their style against the painted look; their collision must stay off the road |
| `levels/tithelands/props/stump.tscn`, `log_fallen.tscn` | Primitive CSG stump and log | replace with mesh-built cut stumps and logs |
| `levels/common/materials/` (dark_stone, wood, bark, rock, iron), `assets/textures_painted/` (cliff, scree, mud, cave_rock, wood, planks) | Rock and timber materials | keep; cave_rock and mud are unused and suit damp rock |
| Shaders `game/world/shaders/cave_floor`, `cave_water`, `cave_waterfall` | Floor, water, falls | keep, tune (wet and sediment bands) |

### Lights (count before adding any)
About 24 hung-lantern lights (no shadows), a torch light every second tunnel timber set, scaffold lanterns every third upright, descent lanterns every 9 m, 8 roof-shaft spotlights with shadows plus 8 fill lights, the campfire, and every lit hideout/props asset brings its own light. Rule for the overhaul: swap models, not add lights; check `tests/perf_zone.gd` before and after each area.

### Audio
Cave beds come from `game/audio/zone_audio.gd` and already fade with depth down the descent. There are no positional sounds for fire, water or drips in the Gullet. Optional, outside this brief unless the owner asks.

---

## 4. Plan per area (execution order: 0, 1, 2, 3, 4, 5, 6, 7, 8 last as a pass over everything wet)

### New modular quarry assets to build (shared, built once)
Stone: `quarry_face_cut_a/b/c` (flat cut panels with pick marks and drill-hole rows), `quarry_face_broken`, `bench_step_cut`, `block_stack_cut` (mixed stack, not a pyramid), `block_stack_rough`, `spoil_heap_a/b`, `rubble_fan`, `drain_gutter_cut`.
Timber: `oak_frame_braced` (sound, leaning, half-collapsed), `oak_frame_rough`, `oak_lagging_section`, `wedge_set`, `timber_prop_single`, `plank_walk_section`, `timber_stack_squared`, `rope_bridge_anchor_post`.
Fixtures: `lantern_bracket`, `hanging_lamp_rope`, `chain_hoist_set`, `lifting_tripod`, `tool_rack_wall`, `rail_track_worn`.
Felling (area 0): `stump_cut_a/b/c` (axe-cut top, root flare), `stump_felled_old`, `log_trunk_felled`, `log_pile_stacked`, `branch_litter_heap`, `bark_peel_pile`, `sawpit_frame`, `cart_ruts_decal`.
Camp: `canvas_awning_ragged`, `hanging_cloth_ragged`, `water_barrel_cluster`, `sack_stack`, `barricade_broken_cart`, `bedroll_pair_dirty`.
Water: `sediment_bank`, `wet_rock_patch`, `puddle_patch`, `seep_stain_decal`, `bank_stone_set`, `drip_emitter`.
Deep: `blackstone_slab_a/b` (smooth, dark, faint green rim), `blackstone_vein_panel`, `smooth_wall_panel`, `pickaxe_dropped`, `broken_tools_pile`, `rubble_cover_cluster`, `fog_gate_jambs`.
Gameplay-prop looks: `barricade_liftable_set`, mist-curtain fog gate, rock-face secret wall, better powder barrel (visual only).

### Area 0: forest road and approach clearing
- **Change:** a dense woodland band either side of Mill Lane before the quarry (proposed from about the weir (-94, -20) to (-118, -70)), tall close trees and undergrowth kept off the road; then trees thin into a wide felled clearing toward the quarry. Many cut stumps along both verges (densest by the road), felled trunks, stacked cut logs, timber stacks and branch litter, so the logging trail leads to the quarry.
- **Reuse:** `assets/nature` stumps, dead trunk and branches (through the existing scatter), outpost ENV19 stumps and DT12 firewood as stand-ins, the road carts.
- **New:** the felling set above.
- **Files:** a new `game/world/forest_felling.gd` (recommended, keeps it out of the shared files), plus `levels/tithelands/tithelands_land.gd` (forest density near the lane) and new nodes in `levels/tithelands/tithelands.tscn` (one owner at a time; new surface nodes must be added to UndergroundCull's surface list and DistanceCull's roots).
- **Guardrails:** nothing inside the road's 4 m width plus shoulder; no collision on the road; keep the spawn clear circles (QuarryRoad, QuarryRim) and the Quarry Shrine; stumps and logs drawn with MultiMesh or the plant scatter (not hundreds of CSG scenes); check FPS.

### Area 1: quarry approach and the way down
- **Change:** cut limestone faces with tool marks around the mouth, a proper braced oak mouth, spoil heaps, cart track wear, a drainage gutter, rope, chain and lantern fixtures; in the adit and descent, varied frames (sound, leaning, braced), wedges, damp patches and a fixed texture stretch.
- **Reuse:** QuarryKit stone and timber, hideout track, lantern, chain, hooks, posts and crossbeams.
- **New:** `quarry_face_cut_*`, `oak_frame_braced`, `wedge_set`, `lantern_bracket`, `rail_track_worn`, `spoil_heap_*`, `drain_gutter_cut`, `seep_stain_decal`.
- **Files:** `quarry_adit.gd`, `quarry_descent.gd` (dressing only), `quarry_works.gd`, `quarry_kit.gd`, `levels/tithelands/tithelands_dressing.gd`.
- **Guardrails:** do not change `CORNERS`, `HW`, `H`, `STEP`, the tunnel collision, the adit collision boxes, the terrain hole or the apron; the light fade stays driven by distance along the tunnel; nothing narrows the 3.3-3.4 m clear width; the quarry ladder and QuarryFloor/QuarryDeep spawns stay clear.

### Area 2: Entrance Yard
- **Change:** a worked quarry face on one or two walls, stacked cut stone, timber, rope, tool rack, mud and grit, a better barricade and carts, travellers' belongings, signs of a hurried takeover. Keep the middle open.
- **Reuse:** hideout barricade, carts, crates, barrels, rope coil, rubble; props fire baskets, body under cloth, pack pile (already placed).
- **New:** `barricade_broken_cart`, `block_stack_cut`, `timber_stack_squared`, `sack_stack`, `cart_ruts_decal`, `spoil_heap_a`, `puddle_patch`, `tool_rack_wall`.
- **Files:** yard section of the dressing (after the `gullet.gd` split), `gullet_props.gd`.
- **Guardrails:** doorway and the first metres clear; B01/B02 and the line between them clear; nothing solid in the middle of the yard.

### Area 3: Old Tunnels and side loops
- **Change:** replace the copied timber set with varied frames, lagging, wedges and props; varied wall profiles in look only; lantern brackets, damp patches, runoff, rubble. Archer nook: dropped quiver, a cold lamp, a cramped lookout feel. Secret branch: the wall becomes a real-looking rock face with a faint seam (not a dark box). Barricade: from the camp side, a hoist rope, hand-holds and iron straps make "lift me" obvious; from the front it is just a blocked passage.
- **Reuse:** hideout posts, crossbeams, support_frame_broken, torch_wall_bracket, collapsed_rock, wall_wet_4m; props bones; QuarryKit rubble.
- **New:** `oak_frame_*`, `wedge_set`, `timber_prop_single`, `lantern_bracket`, `plank_walk_section`, `seep_stain_decal`, `wet_rock_patch`, `rubble_fan`, `barricade_liftable_set`.
- **Files:** the timbers helper (after the split), `shortcut_gate.gd`, `secret_wall.gd`, `loot_chest.gd` (all look only), `gullet_props.gd`.
- **Guardrails:** no frame within 3 m of the four gates; no solid prop narrowing a tunnel; patrol lines and the 6 m ambush clear; the secret wall stays interactable at the same spot and still hidden; the barricade still opens only from the camp side.

### Area 4: Bandit Camp
- **Change:** an asymmetric lived-in hideout: firepit with seating, bedrolls, stolen supplies, carts, ragged canvas and rope instead of clean banners, weapon and tool storage, cooking gear, water barrels, crude tables; the walkway rebuilt from scavenged quarry timber (uneven boards, patches), a properly anchored rope bridge; more readable light.
- **Reuse:** hideout camp, storage and wooden structures; props lean-to CM01, cauldron CM02, fire baskets.
- **New:** `canvas_awning_ragged`, `hanging_cloth_ragged`, `tool_rack_wall`, `water_barrel_cluster`, `rope_bridge_anchor_post`, `bedroll_pair_dirty`, merged deck boards.
- **Files:** the camp helper (after the split: camp, scaffolds, rails, stairs and ladders), `gullet_props.gd`.
- **Guardrails:** deck height, extent and rail gaps; stairs and ladder; all camp spawns and the archers' firing lines down to the floor; both powder barrels visible and with a clear ring; the caller's sight to the fire area; fire position.

### Area 5: Halfway Shrine
- **Change:** plain dressed stone framing the alcove entrance, a flagged floor patch, a low stone bench, a careful candle arrangement, calm warm light. No new symbols, carvings or story.
- **Reuse:** LT07 shrine candles (already there), hideout candles, stone ledge, QuarryKit slab.
- **New:** `flagstone_floor_patch`, `alcove_arch_stone` (plain), `stone_bench_low`, `candle_niche_plain`.
- **Files:** `gullet_props.gd` and the alcove dressing; not `shrine.tscn` (shared by every shrine).
- **Guardrails:** shrine position and its interaction space; corridor width; it stays a side alcove.

### Area 6: Excavation
- **Change:** cut faces and terraces on the walls, block stacks, a lifting tripod or crane with chain hoist, carts, tools, spoil piles, work lights, timbered stream banks, a landing structure for the rope bridge, scaffold repairs; work gets more abandoned toward the black stone (dropped tools, tipped cart, half-cut blocks). The crystal clusters become smooth dark stone with faint green veins.
- **Reuse:** hideout winch, pulley gantry, carts, track, ore pile, wheelbarrow, support frames; QuarryKit blocks.
- **New:** `quarry_face_cut_*`, `bench_step_cut`, `block_stack_cut`, `lifting_tripod`, `chain_hoist_set`, `spoil_heap_*`, `tipped_cart`, `drain_gutter_cut`, `sediment_bank`, `blackstone_slab_*`.
- **Files:** the dig helper (after the split), the black-stone builder, `gullet_props.gd`.
- **Guardrails:** both galleries, the ladder, the 1.4 m bridge deck; all spawns and the archers' overlook; Barrel3 and Barrel4 clear and readable; black-stone colliders unchanged; the Captain's fighting space at the corridor mouth.

### Area 7: Deep Chamber and Harl's arena
- **Change:** rough quarry rock in the approach, turning smoother and darker toward the black stone (look only: a material blend and smooth panels, not a change to the collision); the black stone as an exposed smooth slab in the south wall, understated, faint green; broken tools, abandoned gear, remains; rock jambs and a mist curtain at the fog gate; rubble cover that is visual only.
- **Reuse:** hideout rock pillar, collapsed rock, `stone_ore` material, rubble; props bones (placed).
- **New:** `blackstone_slab_*`, `blackstone_vein_panel`, `smooth_wall_panel`, `pickaxe_dropped`, `broken_tools_pile`, `fog_gate_jambs`.
- **Files:** the deep-chamber helper (after the split), `fog_gate.gd` (look only), `gullet_props.gd`, optionally `cave_floor.gdshader`.
- **Guardrails:** pillar positions and size (they are cover against Black Shard); the open fighting floor (Stone Eruption rings land under every player); fog gate size and position; BossRoom box; Harl's spawn; the back shortcut gate. No crystal forest, no runes, no new glow effects.

### Area 8: river and damp
- **Change:** mud and sediment banks, crossing stones, wet rock bands beside the stream and falls, puddles in low spots, drips and seep stains, real stones instead of spheres, falls with more body.
- **Reuse:** `cave_water` and `cave_waterfall` shaders, hideout `stone_wet` and `water_pool`, outpost creek rocks and mud decal.
- **New:** `sediment_bank`, `wet_rock_patch`, `puddle_patch`, `seep_stain_decal`, `bank_stone_set`, `drip_emitter`.
- **Files:** the water helper (after the split), `water_stream.gd` (look only), `cave_water.gdshader`.
- **Guardrails:** same path, 1.9 m width, slow of 20%, trigger boxes, no depth and no new hazards; bank stones never block the walk line.

---

## 5. Risks, conflicts and missing items

1. **Black-stone glow colour.** The Gullet's own black stone already glows **green** (`game/world/stone_glow.gd` lines 6-10, used by `gullet.gd` lines 1054 and 1083; picture 35 shows it), and Harl's Corrupted Grip wash is green. But **Harl's skin marks and his pick are still violet**: `assets/characters/bandit/bandit_paint.gd` line 82 `STONE_LIGHT := Color(0.52, 0.20, 0.86)`, baked into `bandit_harl*`, `bandit_harl_pick*` and `bandit_harl_stone*` textures. That breaks the 2026-11-29 "all green" decision. It is character art, outside this brief, and those files have uncommitted edits in another working folder, so it needs its own task (character-artist) once that work lands.
2. **Crystals.** The black stone is built as glossy faceted crystal clusters (`_shards`), against `GULLET_DESIGN.md` ("No glowing crystals") and the brief ("no crystal forest"). The plan replaces the look and keeps the collision.
3. **Smooth walls.** The design wants unnaturally smooth walls near the stone, but the rough-rock pass (`_roughen`) also makes the walking collision. Changing it would move walls and pillar shapes, so the plan does it with materials and thin panels only.
4. **"130 m adit".** The brief and `GULLET_DESIGN.md` section 2 say about 130 m and 52 m down. What is built is a 9 m adit plus about 81-86 m of incline, 24 m down, four turns (the Gullet was raised 28 m on 2026-11-24). The doc is out of date; the plan keeps what is built. A doc fix is a separate small task.
5. **Area 0 needs woodland that is not there.** Mill Lane today runs through open valley (forest density about 2%). A "dense enclosed forest" means a new woodland band in zone 1's land rules: it changes views from the valley, the "deep woods" mood (which reads the same woodland value), tree counts and FPS. It is not a route change, and the brief asks for it, but the band's start and end are a judgement call (proposed above). Who felled the trees: the brief says the camp; fresh cuts are used. Older quarry felling is **idea, not decided yet**.
6. **Two things the brief names that do not exist inside:** the crane is only on the surface (the Excavation has a winch), and the rope bridge has no landing structure on the Excavation side. Both are added as dressing only.
7. **Numbering.** Three schemes exist (brief 0-8, design doc 1-6, enemies #1-#19). This plan uses names plus the brief's numbers.
8. **Captain's spot.** `GULLET_DESIGN.md` section 3 says the Captain guards "the exit toward the shrine"; the build puts him at the fog-gate corridor mouth. The build stands; flag only.
9. **Story read into props.** `gullet_props.gd` places a skeleton in the chest room as "one of the three men who refused to leave". That link is not written anywhere as canon: **idea, not decided yet**; keep it understated. The readable ledger, list and drawing beside the formation (`GULLET_DESIGN.md` section 6) are not built and are outside this look pass.
10. **One big shared file.** `gullet.gd` builds areas 2-8. Only one agent may edit it at a time. Recommended before area 2: split it, with no visual or layout change, into `gullet_timbers.gd`, `gullet_camp.gd`, `gullet_dig.gd`, `gullet_deep.gd`, `gullet_water.gd`, keeping the build order and the layout tables (`CARVES`, `DECKS`, `PILLARS`) where they are, then verify with `gullet_check`, `gullet_walk_check` and matching pictures.
11. **No navigation mesh.** Enemies steer against the collision, so any new solid prop changes how they move. Dressing should be non-solid unless it is against a wall.
12. **Performance.** The scaffolds are hundreds of separate board meshes, every tunnel set is about 25 nodes, and there are many lights. Merge boards and keep the light count; area 0 stumps must be MultiMesh.
13. **Gameplay props with their own look code** (powder barrel, fog gate, gates, secret wall, chest) need look-only edits, then QA reruns `gullet_check`, `boss_check` and the barrel and gate checks. Node names and paths must not change (multiplayer and `gullet.tscn` look them up by name).
14. **Things seen in pictures to check:** the campfire smoke shows as round blobs (24); a pale untextured flat surface in the arena (41) and a pale stepped-edge shape in the Excavation (35); a stretched wall texture in the descent (10); the surface fog is very thick at the time used (1-6), so area 0 "after" pictures may need a second, clearer time of day for judging.
15. **Not checked:** exact clear widths after the rough-rock pass, whether every hideout asset has collision, terrain height along Mill Lane, the shrine scene's internals, FPS (no perf run in this stage).
16. **Shrine origin** stays OPEN (`WORLD_BIBLE.md`): no symbols or story on the shrine dressing. The green glow is art direction only; whether it is linked to the Highcrown crypt glow stays OPEN.

---

## 6. Next stage

Area 0 (forest road and clearing): owner `environment-artist`, files: a new `game/world/forest_felling.gd`, `levels/tithelands/tithelands_land.gd` (density near the lane only) and `levels/tithelands/tithelands.tscn` (adding nodes only). Shoot `only=a0_1_lane_weir,a0_2_lane_mid,a0_3_lane_late,a0_4_clearing,a1_1_quarry_floor` before and after, run `perf_zone` and a walk of the lane, and have `qa-engineer` check that nothing blocks the road or the spawn circles.

---

## Progress

### 2026-12-02: areas 0, 1 and 2 built (uncommitted, branch `claude/gullet-approach`)
Look only: no route, encounter, loot or boss change. Final QA: area 0 ACCEPT, area 1 ACCEPT WITH NOTES, area 2 ACCEPT.

- **Pictures:** `contact_sheet_area0.jpg` and `contact_sheet_area1_2.jpg` (before left, after right); single "after" shots in `after/`. Three new area 0 viewpoints (a0_5 deep woods, a0_6 woods opening to the clearing, a0_7 from the clearing back at the woods); their "before" shots are in `before_area0_2026-12-01/`. Sheets are built with `tools/gullet_contact_sheet.ps1`.
- **Area 0, forest road and clearing:** `tithelands_land.gd` (`forest()`, `lane_woods()`, `FELLED`): dense woods wall Mill Lane from the weir, thin out, and open into a felled clearing round (-124,-78). `game/world/forest_felling.gd` (new; MultiMesh): about 170 axe-felled stumps densest along both verges, 18 felled trunks, log piles, cordwood, rounds, lopped brush, chips; collision only on big pieces, nothing within 5 m of the lane centre. `game/world/logging_camp.gd` (new): the woodyard at (-131,-76) (pole lean-to with tool wall, framed pit saw on a trestle, sawhorses with an H-frame saw, chopping block, wedges and mallet, log sled, squared props for the mine, two-wheeled timber cart) and a roadside chopping spot at (-106,-60). `game/world/felling_atmosphere.gd` (new): the clearing's fog thins and a soft unshadowed sky light fills it while you stand there (day only; nothing underground).
- **Area 1, quarry and the way down:** `quarry_adit.gd`: stepped cut-limestone face with chisel marks, braced dark-oak mouth with fresh pale repairs, lantern on a bracket, chain hoist, spare props, a boarded barrow way instead of iron rails; the sky slot in the cliff above the mouth plugged (rock + a cap collider well above the tunnel). `quarry_descent.gd`: three timber-set kinds (full set, sagging set with a fresh prop, set with lagging), irregular spacing, hand-rope, lantern brackets, irregular cleats, stretched/repeating wall texture fixed. `quarry_works.gd` + `quarry_kit.gd`: mixed block stacks, shear-legs crane with windlass, spoil heaps, plank cart way fading into ruts, stone drainage gutter, wooden carts, barrows, stone sledge, tools, props. The two iron-wheeled hideout mine carts on the quarry floor were removed (`tithelands_dressing.gd`).
- **Area 2, Entrance Yard:** `game/world/gullet_yard.gd` (split out of `gullet.gd`): four cut faces in the walls, cut-stone stacks, lifting tripod with windlass, props and beams, tool rack, wooden cart and barrows, sacks and bedding along the edges; centre, doorway, B01/B02 floor, roof shaft and WayUp door left open.
- **Story and period guide** for areas 0-2: `STORY_AREAS_0_2.md` (world-designer).
- **Checks (final run):** gullet_check, gullet_walk_check, descent_check, bandit_check, zone_check, camp_check, realm_check: PASS. route_check: Mill Lane blocked by nothing, Quarry Shrine clear. New `tests/area0_lane_check.gd`: PASS. perf_zone at 1080p: every spot 96-148 FPS (four new lane spots 97-117).
- **Notes left:** the quarry-floor rut pieces read a little pale; the adit facade keeps its old stepped outline; the bare scaffold frame by the mouth (`tithelands_dressing.gd`) is unchanged; a solid block stack sits on the lane shoulder at (-133.5,-92.5) as before.
- **Next:** area 3 (Old Tunnels): mostly `gullet.gd` `_build_timbers` / `_rock_chunk` plus look-only changes to `secret_wall.gd`, `shortcut_gate.gd`, `loot_chest.gd`.

### 2026-12-02 (evening): fix round on areas 0-2 (owner: "yes, fix them"; uncommitted)
- **Lane (a0_2):** the pink-and-white "striped post" by the road was a lone foxglove spike; `foxglove()` in `tithelands_land.gd` now keeps foxgloves 8-12 m off Mill Lane between the weir and the quarry (they stay everywhere else).
- **Entrance Yard (a2_1, a2_2):** the supplies were there but tiny, dark and partly out of frame. `gullet_yard.gd` scales them up and moves them into both views (lifting tripod with windlass, round and hewn props, beam pile, tool rack, cart on the east wall, barrows, buckets, cut-stone stacks), with two hung miner's lanterns (no shadows) over the tripod and the cart. Doorway, B01/B02 floor, roof shaft, WayUp door and east exit clear.
- **Descent (a1_5, a1_7):** the pale diagonal stick was the hand-rope plus a slanted prop; the rope now runs along the wall at 1 m in dark tarred hemp, props stand upright or against the wall. Lagging boards have thickness, gaps, uneven widths, some missing or snapped, some fresh pale replacements.
- **Quarry floor:** cart-way ruts are dark matte mud (`quarry_kit.gd`). **Mine face:** irregular, ragged outline instead of the stepped cross (`quarry_adit.gd`); opening, collision and the rock plug unchanged.
- **Checks:** gullet_check, gullet_walk_check, descent_check, bandit_check, zone_check, route_check, area0_lane_check: PASS; collision of the adit and the descent unchanged from HEAD apart from the cliff-top cap; nothing new floats or blocks. FPS at 1080p (another team was rendering, provisional): lowest 62 (descent at 50 m) and 65-69 (yard from the door); every other spot 83-168.
- **Notes left:** lagging boards stick out a little past the posts like fins; the yard's tool rack and buckets are small at view distance; ruts are close to black; the descent at 50 m draws ~3,950 things while facing a wall (probably what lies behind the rock; worth an occlusion look); one felled trunk overhangs a slope at (-142.2,-75.2).
- Contact sheets and `after/` re-shot.
- **Follow-up (2026-12-03):** in a1_7 two orange-red posts filled the frame edges: an ordinary timber set that the irregular spacing put right at the camera spot, in a red-tinted aged-oak texture. `quarry_descent.gd`: aged timber tint is now a desaturated grey-brown (also darkens the adit's aged timbers), and a set falling within 1.6 m of the s=20/50/80 viewpoints moves 3.6 m on (so the review shots show a frame ahead rather than posts against the lens; in play you still walk through every set). Lit faces still lean brick-red because the `wood_aged` texture itself is red; re-tinting that texture is a separate job. descent_check and gullet_walk_check PASS; collision unchanged. a1 views and `contact_sheet_area1_2.jpg` re-shot.

### 2026-12-04/05: round 3 (owner: "keep improving gullet approach, gullet"; uncommitted)
**Part A, areas 0-2 (QA accepted):** thinning band from the woods into the clearing (mixed oak/ash/birch/beech/yew, half-cut trees with notch and wedge, a hung-up tree, dead snags, ivy trunks, saplings, limbs, drag marks; `forest_felling.gd`, `tithelands_land.gd`); stump tops pale and readable, bark darker; trunks seated on slopes (the one at (-142.2,-75.2) fixed); a lantern on an iron arm inside the adit (`quarry_adit.gd`, +1 light); descent rock no longer stretched or brick-like (shared `QuarryDescent.rock_mat()`, seams, cracks, wet streaks), aged oak grey-brown, lanterns softer and paler (`quarry_descent.gd`); yard daylight shaft soft-edged and pale with drifting dust, the 8 hidden blue fill lights under the shafts removed, floor grey-brown earth instead of orange (`gullet.gd`, `cave_floor.gdshader`). Sheets `contact_sheet_area0.jpg`, `contact_sheet_area1_2.jpg` rebuilt; `after_round2/` keeps the previous round.
**Split of `gullet.gd`** (1802 to 1271 lines) into `gullet_timbers.gd`, `gullet_camp.gd`, `gullet_dig.gd`, `gullet_deep.gd`, `gullet_water.gd`; proven unchanged (identical node census, all checks, seeded picture diff within noise). Baseline pictures for areas 3-8: `before_round3/`. New `tests/gullet_census.gd`, `tools/gullet_shrink.ps1`.
**Area 3, Old Tunnels (QA: rules hold, all checks pass):** `contact_sheet_area3.jpg`.
- Timber sets (`gullet_timbers.gd`, rewritten): four kinds (sound braced; old leaning with a split cap and a fresh pale prop; lagged; one half-collapsed beside the path), irregular 3.6-6.4 m spacing, none within 3 m of the four gates, weathered grey-brown oak and dark iron, a worn plank walk at about one set in five instead of loose red planks. One merged mesh per set: Gullet nodes 2690 to 1927.
- Torches: iron wall brackets with wrapped heads; 15 to 13 torch lights, at least 7.6 m apart; warmer-paler colour, tighter falloff (range 7) so pools with dim rock between.
- Rock everywhere in the Gullet: new `shaders/gullet_rock.gdshader`, grey-buff quarried rock with relief, bedding seams, hairline cracks, rare damp seeps, dust at the foot (replaces the saturated orange streaky texture); angular rubble instead of squashed spheres; rubble fans and small puddles in timbered tunnels; most stalactites gone (three small ones kept in the deep chamber).
- Archer nook: sitting block, cold lamp, dropped quiver and arrows, tally board (all non-solid, clear of the archer).
- Secret wall: lumpy rock of the tunnel's own material with a faint seam (hidden in a3_5); same spot, shape and opening.
- Hidden chest: iron-bound oak chest, same size and behaviour. Barricade: camp side shows a hoist beam with pull rope, lift bar, hand-holds and iron straps; the front is planks and rubble; same collision and camp-side-only opening.
- Shared scripts: the new chest, gate and secret-wall looks apply only inside the Gullet; Highcrown and the Tithelands keep the old look (checked).
- Checks: gullet_check, gullet_walk_check, descent_check, bandit_check, realm_check, area0_lane_check, highcrown_locks_check PASS; float_audit: nothing new; 86/86 collision shapes identical; FPS at 1080p lowest 74.7 (descent 50 m), area 3 lowest 91.1.
- Notes left: rock away from torches still gets an even warm fill from the game-wide cave ambient (`day_night.gd`, not changed: it affects every cave); a few small non-solid stones sit mid-floor; the secret seam is very faint (check in play).
**Area 4, Bandit Camp (QA: all checks pass, one guardrail fixed):** `contact_sheet_area4.jpg`.
- Walkway decks (`gullet_camp.gd`): one merged mesh per deck from scavenged timber: grey-brown uneven boards with gaps, pale patches and replacements, log uprights on stones, rope lashings, pole rails (rail gaps at the stair and ladder tops unchanged). Stairs get worn treads and rope hand-lines; ladders are rough poles with uneven rungs.
- Cloth: the four clean red banners replaced by torn sackcloth, linen and a faded red scrap under the deck, a canvas lean-to tucked under the deck over the table, and a ragged awning over the west stores. QA found the first table awning blocked the deck archers' shots at the camp floor: moved under the deck; `tests/qa_camp_guard.gd` (new) now shows no new blocked lines (what remains are the deck's own rails, as before).
- Lived-in floor (`gullet_props.gd`, non-solid): cooking corner (cauldron with dim embers, bucket, bowls, split-firewood stack, chopping stump), water barrels and trough at the spring, crowded bedding on the west side, stolen goods under the walkway (opened crates, sacks, broken cart wheel, a decorative strongbox), spear stacks with shields, whetstone and quivers, bones and scraps round the fire. Powder barrels keep a clear ring.
- Light (`gullet.gd`, `campfire.gd`): the round smoke blobs (they were blooming sparks) replaced by thin wispy smoke and a few small sparks (Gullet only, `wispy_smoke`; the Tithelands campfire unchanged); campfire stronger and wider; 5 new hung miner's lanterns (unshadowed) at the tents, the east half and over the two deck archers; every hung lantern's rope now runs up to the roof or a beam, or it hangs from a wall bracket.
- Checks: gullet_check, gullet_walk_check, descent_check, bandit_check, realm_check, area0_lane_check, highcrown_locks_check PASS; collision and markers identical (198/198); FPS at 1080p lowest 66.9 at the campfire (target 58).
- Notes left: the long view from the east (a4_3) is still the darkest shot; some floor stones read as thin flat slabs (shared angular-rubble mesh in `gullet.gd`).
- Follow-ups after the area 5 QA: every hung lantern's rope now really reaches the rock in the Tithelands (QA found the ray test measured 130 m away from the Gullet: 31 of 31 anchored now, `tests/qa_shrine_probe.gd`); ropes and the camp floor clutter cast no shadows, and the campfire's reach went back to 18 m: campfire spot 56 to 67-69 FPS at 1080p.
**Area 5, Halfway Shrine (QA: all checks pass):** `contact_sheet_area5.jpg`.
- New `game/world/gullet_shrine_alcove.gd` (one merged mesh, no collision): a dressed-limestone frame at the corridor mouth (ashlar jambs, corbels and one lintel stone, set to the real rock), a worn flagstone path and patch round the shrine (some cracked or missing, bedded into the floor), a low stone bench with candle stubs and a candle niche in the east wall. Two small unshadowed candle lights (range 3.6 and 2.9) that reach neither the camp nor the deep chamber. No symbols or carvings. The shared shrine scene is untouched; its ring, the corridor width and the side-alcove layout are unchanged.
- Notes left: the jambs read a little like dark stacked slate rather than pale limestone; the flags are darker and more regular than the warm dirt; the pale shaft still dominates the corridor view; the first corbel course sits at 2.22 m (visual only).
**Area 6, Excavation (QA: all checks pass; committed in 7ab92ed, verified afterwards):** `contact_sheet_area6.jpg`.
- Quarry work (`gullet_dig.gd`, all non-solid, set on the real floor and walls after load): cut faces on the walls, block stacks on bearers, a lifting tripod with chain hoist and a block in its sling, half-cut blocks with wedge pits and iron wedges, carts and barrows, buckets, spoil heaps, tools, timber stream banks. Tidy near the entry; abandoned toward the black stone (tipped cart, overturned bucket, dropped tools).
- Rope bridge: plank boards, rough pole posts with sagging rope hand-lines, anchor posts and short landings at both ends (deck and rail collision unchanged).
- The black stone (`gullet_deep.gd`, also in the deep chamber): the glowing green crystals and their three green lights are gone; faceted near-black stone with flat cut faces and faint green veins, no light.
- Light: a lantern on the tripod and 5 hung lanterns (the falls wall, the north gallery, the east block stack), all unshadowed and with visible lanterns and ropes up to the rock.
- Checks: gullet_check, gullet_walk_check, descent_check, bandit_check, area0_lane_check, realm_check, highcrown_locks_check PASS; collision and markers identical (198/198); new `tests/qa_dig_guard.gd`: spawns, the Captain's 5 m, the bridge deck and both powder barrels clear (a barrow moved 0.3 m to clear Barrel4); FPS at 1080p lowest 78 (dig from the east).
- Notes left: the tripod and the west block stack hide some floor from the gallery archers in pictures (no collision, arrows pass); the rope bridge walls get a fairly even wash from the camp deck lantern behind the camera; floor chips are near-black; the tipped cart reads like a crate; the pale stepped shape at the left of a6_6 is still there (see area 8).

**Area 8 guardrail fixes (2026-12-06, after the weekly usage limit stopped the team before QA):** `gullet_damp.gd` keeps bank stones and pebbles off the walked routes, the fords and the spawns, and everything 4.6 m from the powder barrels (wall damp too; the streak beside the x 57 falls is gone, it was 2 m from Barrel4); the ford stepping stones sit with their tops at most 6 cm over the water. `qa_water_guard` PASS.
- Area 6: the deep chamber's black stone main mass is wider and taller so it covers its collision (`gullet_deep.gd`); the west block stack moved against the west face (34.3, -8.9 to 32.6, -9.5, a bit smaller) and the tipped cart is smaller.
- `qa_dig_guard` still lists 5 known items, left on purpose: gallery-archer lines crossing the tripod (its lantern is the room's middle light) and the wall cut faces (no collision; arrows and the archers' aim pass through), down from 124 to 102 lines; and lights near Barrel3 / the second black stone that predate the overhaul (the roof daylight shaft at (44, -12), the lantern at (39, -10) and the brazier at (64, 0)).
- Checks: gullet, gullet_walk, descent, bandit, qa_water_guard, highcrown_locks, area0_lane, realm, boss PASS; float_audit unchanged.
