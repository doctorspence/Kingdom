# Tithelands starting area: build plan for Stages 2-5 (and the Stage 6 QA list)

*kingdom-technical-architect (Opus), 2026-12-01. Follows `BRIEF.md`; the facts and coordinates behind it are in `AUDIT.md`. The builder agents should follow this literally. If something here turns out wrong in Godot, stop and report it in your handoff rather than improvising a layout change.*

Coordinates are zone metres (x east, z south, north is -z). For the Tithelands they are also open-world metres.

---

## 0. Agents and strict file ownership

| Role (brief) | Studio agent | Model | Owns |
|---|---|---|---|
| kingdom-architect | `kingdom-technical-architect` | Opus | `docs/tithelands_overhaul/AUDIT.md`, `PLAN.md`; integration review. No game files. |
| environment-builder | `kingdom-world-level` | Sonnet | everything in the "builder" column below |
| lighting-specialist | `kingdom-technical-artist` | Sonnet | everything in the "lighting" column below |
| qa-reviewer | `kingdom-qa-playtest` | Opus | no files; runs checks and reviews (may write its report to the board/handoffs) |

| Builder (`kingdom-world-level`) | Lighting (`kingdom-technical-artist`) |
|---|---|
| NEW `levels/tithelands/overhaul/overhaul_dressing.gd` (the dressing node) | NEW `levels/tithelands/overhaul/overhaul_lights.gd` (the lights/atmosphere node) |
| NEW `levels/tithelands/overhaul/dressing_spawn.gd` (Stage 2 data) | NEW `levels/tithelands/overhaul/lights_data.gd` (all light/fog/particle positions) |
| NEW `levels/tithelands/overhaul/dressing_village.gd` (Stage 3 data) | NEW `levels/tithelands/overhaul/materials/` (every new material, decal texture, particle material) incl. `decal_presets.gd` |
| NEW `levels/tithelands/overhaul/dressing_camp.gd` (Stage 4 data) | |
| NEW `levels/tithelands/overhaul/keep_out.gd` (rules both nodes and the check read) | |
| NEW `tests/tithe_overhaul_check.gd`, `tests/visual_tithe_overhaul.gd` | |
| NEW `docs/tithelands_overhaul/shots/` (chosen screenshots) | |
| EDIT `levels/tithelands/tithelands.tscn` (hook only, see 1.3; nobody else touches it) | |
| EDIT `game/world/grass_field.gd`, `levels/common/grass.gdshader` (grass variation, Tithelands only) | |
| EDIT `game/world/plant_kit.gd` (additive: new plant kinds) | |

Rules:
- **No file is owned by both.** The builder creates a 6-line stub of `overhaul_lights.gd` and `lights_data.gd` in Stage 2.0 so the scene loads, then **hands both to lighting** and never edits them again.
- Each reads the other's files, never edits them. Cross-requests (e.g. "I need a lantern on the alehouse wall at x, z") go in the handoff.
- **Forbidden to both** (other session or out of scope): every file in `AUDIT.md` section 0, plus `game/world/shrine.gd`, `game/world/shrine.tscn`, `game/world/camp.gd`, `game/world/camp_raids.gd`, `game/enemies/*`, `data/spawns/*`, `levels/tithelands/tithelands_land.gd`, `levels/common/terrain_pbr.gdshader`, `levels/common/tithelands_env.tres`, `assets/buildings/**`, `game/world/window_lights.gd`, `levels/tithelands/tithelands_dressing.gd`, `game/world/set_dressing.gd`, `game/world/plant_scatter.gd`, every library scene in `assets/props|outpost|hideout` (instance them, never edit them).
- **No commits by the agents.** The orchestrator commits a stage only after QA passes it, with explicit paths (`git add <our files>`), never `git add -A`; the other session's files must never be staged.

---

## 1. Architecture (Stage 2.0, builder, before any dressing)

### 1.1 Why a new node and not `SetDressing`
`SetDressing` only does `[scene, x, z, yaw, scale, lift]` with world coordinates. We need clusters with a centre and a turn (the pattern `outpost.gd` uses, but that file belongs to the other session), non-solid instances, tilts (fallen fences, tipped pots), and MultiMesh batches for repeated small things. One new node covers it; no new `class_name` (use `preload`, so no import-registration trap).

### 1.2 `overhaul_dressing.gd` (builder)
`extends Node3D`, `@export var terrain: ZoneTerrain`. In `_ready()` (not deferred later than one frame; `DistanceCull` applies at 1.5 s):
- Preloads the three data scripts and reads their consts (missing/empty consts are fine).
- **GROUPS** (same shape as `outpost_layout.gd`): `[centre_x, centre_z, turn_deg, [ITEM, ...]]`, `ITEM = [asset, x, z, turn_deg, lift, opts]`. `asset` prefixes: `"outpost:folder/ID_name"` -> `res://assets/outpost/%s.scn`; `"props:folder/ID_name"` -> `res://assets/props/%s.scn`; `"hideout:folder/name"` -> `res://assets/hideout/%s.scn`; `"nature:id"` -> `res://assets/nature/id/id.gltf`; or a full `res://` path. `opts` (optional Dictionary): `solid` (bool, **default false**: free every `StaticBody3D`/`CollisionShape3D` under the instance), `tilt` (Vector3 degrees, applied after the turn), `scale` (float), `shadow` (bool; default on only if the instance's AABB is taller than 1 m).
  Position: rotate (x, z) by the turn like `outpost.gd`, then `position = Vector3(p.x, terrain.height_at(p.x, p.y) + lift, p.y)` (the node sits at the zone origin; assert `position == Vector3.ZERO`). Name every instance deterministically: `"%s_%d" % [file basename, running index]`.
- **DEBRIS** (MultiMesh, visual only, skipped in headless like `PlantScatter`): entries
  `["disc", source, cx, cz, radius, count, seed, scale_min, scale_max, sink]` and
  `["line", source, which, offset_min, offset_max, count_per_100m, seed, scale_min, scale_max, sink, z_min, z_max]` where `which` is `"tithe_road"`, `"mill_lane"`, `"east_lane"` (use `terrain.roads` processed lines, same order as the land script) or `"walls"` (both sides of every `terrain.land.walls` polyline) or `"fields"` (outside edge of every `terrain.land.fields` polygon). `source` is `"plant:<kind>"` (`PlantKit.mesh(kind, variant 0-2)`), `"kit:<kind>"` (`QuarryKit.mesh`, variants 0-3) or a scene path (its first MeshInstance3D's mesh). Lines get gaps from a fixed-seed `FastNoiseLite` (frequency ~0.06; skip where noise < 0.0) so verges are clumped with bare stretches, never even. Group into one MultiMeshInstance3D **per source and 24 m patch**, `cast_shadow` off, `visibility_range_end` 45-70 m with `FADE_SELF`. Reject points inside a building's AABB, in water, and anything the keep-out says (1.4).
- **PUDDLES**: `[x, z, radius]` list, drawn exactly like `TitheExtras._puddles` (reuse `TitheExtras.PUDDLE_SHADER`, one MultiMesh).
- **DECALS**: `[preset, x, z, yaw_deg, size_x, size_z]`; `preset` is a key of `levels/tithelands/overhaul/materials/decal_presets.gd` (lighting's file: texture, modulate, albedo_mix, normal fade). Until lighting delivers presets, use `outpost/environment/ENV07_mud_splash_decal`. Decal `cull_mask` default, `distance_fade_enabled` on (begin 35, length 10), skipped in headless.
- In debug builds, after placing, run `keep_out.gd` on every instance and `push_warning("OVERHAUL keep-out: ...")` for each violation.

### 1.3 The hook in `levels/tithelands/tithelands.tscn` (builder, one edit in 2.0, one more in 2.x for grass)
Add near the other `ext_resource` lines:
```
[ext_resource type="Script" path="res://levels/tithelands/overhaul/overhaul_dressing.gd" id="ov_dress"]
[ext_resource type="Script" path="res://levels/tithelands/overhaul/overhaul_lights.gd" id="ov_lights"]
```
Add after the `StoryProps` node:
```
[node name="OverhaulDressing" type="Node3D" parent="." node_paths=PackedStringArray("terrain")]
script = ExtResource("ov_dress")
terrain = NodePath("../Terrain")

[node name="OverhaulLights" type="Node3D" parent="." node_paths=PackedStringArray("terrain")]
script = ExtResource("ov_lights")
terrain = NodePath("../Terrain")
```
Append `NodePath("../OverhaulDressing"), NodePath("../OverhaulLights")` to **both** `UndergroundCull.surface` and `DistanceCull.roots`. On the `Grass` node add `patchiness = 1.0` (1.6). Nothing else in the scene changes; no existing node is moved, removed or re-parented. The open world picks the nodes up automatically (`realm.gd` instances the whole scene; our names are not in `SHARED`/`JOINED_OUT`).

Stubs so the scene loads (builder writes, then hands to lighting): `overhaul_lights.gd` = `extends Node3D` + `@export var terrain: ZoneTerrain`; `lights_data.gd` = `extends RefCounted` + `const LIGHTS := []`.

### 1.4 `keep_out.gd` (builder; the single source of the rules below)
`extends RefCounted`, static data + `static func check(zone: Node3D, terrain: ZoneTerrain, pos: Vector3, box: AABB, solid: bool, file: String) -> PackedStringArray`. It reads enemy spawn markers (`EnemySpawns/*`), interactables (`Places/CrossroadsShrine`, `Places/Camp`, `Places/MillShrine`, vendors `Places/OldWenna`, `Places/SoulBroker`, signposts) and building AABBs (`Places` children with `metadata/pad`, plus burned cottages, chapel, mill, barn) **from the scene at run time**, so it can never drift from the real layout.

| Rule | What | Applies to |
|---|---|---|
| **K1 Spawn** | nothing at all within 3 m of `SpawnPoints/Spawn0..4` (x -2.8..2.8, z 120.4) | everything |
| **K2 Cinematic and first-view corridor** | rect x -5..+5, z 96..126: nothing taller than 0.6 m, nothing solid. Rect x +5..+8, z 100..124: nothing taller than 1.4 m. Road fly-through (z -45..96): nothing taller than 1.5 m within 4.5 m of the Tithe Road centreline | everything (decals, puddles and flat stones under 0.15 m are fine) |
| **K3 Roads and tracks** | solid: ≥ 3.5 m from the Tithe Road centre, ≥ 2.75 m from lanes, ≥ 1.5 m from tracks; non-solid taller than 0.3 m: ≥ 3.0 / 2.4 / 1.2 m | everything |
| **K4 Interactables** | 3 m clear around shrines, the Camp, vendors; 1.2 m around signposts; 2 m in front of any door | everything |
| **K5 Enemies** | nothing solid within 6 m of an `EnemySpawns` marker; **never** instance `levels/tithelands/props/log_seat.tscn`, `crate.tscn`, `barrel.tscn`, `cart.tscn`, `campfire.tscn` or anything with `campfire.gd` (enemy posts use those by file name) | everything |
| **K6 Camp Hearth rings** (hearth (40, 128)) | nothing within r 2.5; nothing in r 3.8-5.2 (store crates), r 9.0-11.0 (palisade), r 13.2-14.8 (watchfires); 1.5 m round the banner (43, 126); nothing in the west gate arc (bearing 157.5°-202.5° from the hearth, math angle in x/z) out to r 25; a 4 m wide clear lane from the hearth to the East Lane at (30, 118); at most 3 solid items within r 16, none within r 5.5 | camp dressing and lights |
| **K7 Shrine light** | no new light within 6 m of a shrine with energy x range larger than the shrine flame's; new lamps stay redder/dimmer than the amber shrine (DESIGN.md 12.1) | lights |
| **K8 Field gates and wall gaps** | 2.5 m clear on both sides of every field gate gap and every gap in a land wall | everything solid |
| **K9 Buildings** | no instance origin inside a building AABB; nothing whose AABB intersects a building AABB by more than 0.3 m (leaning against walls is fine) | everything |
| **K10 Ground** | instance bottom no more than 0.12 m above `terrain.ground_y` and no more than 0.35 m buried (except where `lift` is deliberately negative, flagged in opts) | everything |

### 1.5 The two test scripts (builder; run through `tests/run.gd`, no change to `run.gd`)
**`tests/tithe_overhaul_check.gd`** (headless, pass/fail, ends with `PASS: 0 problem(s)` or `FAIL: n problem(s)` like the other checks). Loads `res://levels/tithelands/tithelands.tscn` like `zone_check`. Argument `nodress` frees `OverhaulDressing` and `OverhaulLights` before adding the scene (A/B baseline). It checks:
1. Both nodes exist; prints `ITEMS dressing=N solid=S lights=L shadow_wanted=W` and a checksum of all instance positions (`CHECKSUM ...`); the same build must print the same checksum twice (determinism).
2. `keep_out.gd` over every instance and light: 0 violations.
3. Walk sweeps: a player-sized capsule (r 0.35, h 1.8) shape-cast in 0.5 m steps along: Spawn0 -> shrine (-9, 116) (stop at 1.5 m); Spawn0 -> (0, 96) -> (5, 40) (road); green (-2, 112) -> Mill Lane -> (-44, 100) -> Farm A yard (-41, 90); (2, 114) -> East Lane -> (40, 118) -> hearth west gap (31, 128) -> hearth (37.5, 128); camp ring walk at r 7 (24 points). A hit counts only if the collider's ancestor is `OverhaulDressing` or `OverhaulLights`. 0 hits.
4. **Raid march at the real Camp Hearth**: set `camp_claimed = true`, `camp_cold = false`; move the player 150 m away (e.g. to (-120, -60)); for 4 seeds that give raid bearings in each quadrant (set `camp.raids._rng.seed`, read `raids.bearing` after `start_raid(4)`), run up to 90 s of physics and record, per raider, whether it got within `CampRaids.DRAIN_RADIUS`; then `end_raid(&"fled")` and clear. Pass when every raider arrives, **and** the time to arrive is within 15% of the same run with `nodress`. Print `RAID bearing=... arrived=a/n seconds=t`.
5. No instance uses a K5 forbidden scene.

**`tests/visual_tithe_overhaul.gd`** (windowed, not pass/fail): `-- visual_tithe_overhaul <label> [time:day,dusk,night] [only:spot,spot] [audit]`. Pattern of `tests/visual_env.gd`: instantiate the zone, wait 60 frames, place the player, set `camera_rig.yaw = atan2(-(tx-x), -(tz-z))`, `pitch` 6°, hide `Hud` and `Vignette`, force no rain, set the clock with `scene.get_node("DayNight").set_time(t)` (day 0.30, dusk 0.64, night 0.85), wait 45 frames, save `user://shots/tto_<label>_<spot>_<time>.png` and print `FPS <spot> <time>: fps (draw calls, k primitives)`. `audit` also prints every instance that fails K9/K10 (floating/buried/inside a building), which `float_audit` does not cover for hand-placed scenes.

Spots (player position -> look target):

| Spot | Player at | Looks at | Why |
|---|---|---|---|
| `spawn_first` | Spawn0 (-2.8, 120.4), yaw 0 | (north) | the real first frame after the cinematic |
| `spawn_back` | (0, 108) | (0, 132) | behind the spawn: walls, gallows, VillageS |
| `shrine` | (-2, 121) | (-9, 116) | the shrine precinct |
| `green_oak` | (6, 112) | (-12, 100) | oak, bench, alehouse |
| `alehouse` | (-12, 104) | (-24, 96) | |
| `smithy` | (6, 104) | (18, 98) | |
| `villageS` | (-8, 130) | (-20, 124) | garden, laundry |
| `road_north` | (6, 92) | (5, 50) | road history, verges |
| `road_mid` | (8, 58) | (0, 30) | RoadCart1, the fled cart |
| `mill_lane` | (-20, 108) | (-46, 96) | paths, Farmstead A/B |
| `farm_a` | (-30, 94) | (-50, 80) | pen, coop |
| `hamlet` | (-58, 82) | (-72, 58) | burned hamlet |
| `camp_approach` | (24, 120) | (40, 128) | Camp Hearth from the lane |
| `camp_close` | (52, 122) | (40, 128) | |
| `camp_raid` | (40, 146) | (40, 128) | the camp as raiders see it |
| `raider_farm` | (106, -70) | (122, -84) | optional Stage 4b |

### 1.6 Grass variation (builder, Stage 2, `grass_field.gd` + `grass.gdshader`; Tithelands is the only user)
- `@export var patchiness := 0.0` (0 = exactly today's grass, so the change can be A/B'd with `set:Grass.patchiness=0.0`).
- Two fixed-seed `FastNoiseLite` fields (frequency ~0.03 and ~0.11). Per tuft: keep-chance x `lerp(0.35, 1.15, n1)`, scale x `lerp(0.7, 1.5, n2)`; within 2.8-4.5 m of a road centre or 0.4-1.5 m of a land wall, scale x 1.3 (rank verge grass).
- `mm.use_custom_data = true`; `INSTANCE_CUSTOM.r` = dryness 0..1 from n1's inverse plus a little noise; the shader mixes toward its existing `dry_color` by up to 0.55 x dryness (passed as a varying). No change when `patchiness` is 0.
- Same tuft count budget (`tufts_per_chunk` unchanged); the total drawn must not go up more than 10%.

---

## 2. Stage 2: spawn-area visual blockout

**Goal:** the first view (`spawn_first`) and the 35 m around the spawn look lived-in, framed and readable, and the shrine reads as the important old thing at the crossroads.

**Stage 2.0 (builder, first):** run `realm_check` and `sleep_check` once **before** touching anything (baseline for later comparison); create the files in 1.2-1.5 with empty data, the stubs for lighting, the hook (1.3); run the import, `tithe_overhaul_check`, `zone_check`; then capture the **before** set: `visual_tithe_overhaul before time:day,dusk,night` and a fresh `perf_zone` (all spots, twice). Hand `overhaul_lights.gd` and `lights_data.gd` to lighting.

### 2.1 Builder clusters (`dressing_spawn.gd`)
Positions are cluster anchors; items go within the radius and must pass `keep_out.gd`. Non-solid unless marked **solid**.

| ID | Anchor (r) | Reason (no new canon) | Items (reuse) |
|---|---|---|---|
| S1 Shrine precinct | (-9, 116), ring r 2.8-5.0 on the W, S and N sides (skip the side facing the road, x > -6) | the oldest thing at the crossroads; travellers leave small offerings, as at the wayside shrines already in `story_props.gd` | 6-8 `outpost:environment/ENV23_stone_path_pieces` laid over the cobble disc's rim (lift -0.03) so the perfect circle breaks up; 3-4 half-buried kerb stones (`kit:block_broken`, lift -0.15); `outpost:props/DT14_stone_piles` (small) as an offering cairn on the W side; `outpost:props/DT05_clay_plate`, `outpost:market/MK14_clay_pots` at the base on the S side at r ≥ 2.8; DEBRIS disc `plant:ivy` r 4.5 x 10 and `plant:fungi` x 4 on the W half; moss decals on the disc's W half |
| S2 Great oak | (-10, 103), r 6 | the oak's shade is where people sit on the green | `outpost:inn/IN03_outdoor_bench` **solid** at about (-6.5, 101.5) facing the road; DEBRIS disc `kit:rubble` x 6 among the roots; 3 leaf-litter decals under the crown |
| S3 Alehouse (VillageW) | front yard (-18.5, 100) r 2.5; N gable (-27.5, 91.5) r 2 (check the real gable from the model AABB) | the alehouse still serves (table, stools and torch exist) | front: `outpost:inn/IN09_wooden_mugs` on the existing trestle table (lift = table top), `outpost:market/MK15_ceramic_jugs`, one `outpost:inn/IN06_wooden_stools` tipped (tilt 90°); gable: `outpost:blacksmith/BS13_firewood_stack` **solid** against the wall, `outpost:inn/IN13_firewood_basket`, `outpost:carpenter/CR08_cut_logs`, `outpost:environment/ENV19_tree_stumps` as a chopping block with `outpost:carpenter/CR05_wooden_mallet`, `outpost:props/DT12_scattered_firewood` |
| S4 Smithy (VillageE) | E side (22, 96) r 2.5 (Old Wenna at (16, 104) stays 3 m clear) | Old Wenna trades at the smithy (existing rack, water barrel, bucket) | `outpost:blacksmith/BS03_anvil_on_stump` **solid**, `BS14_quenching_barrel` **solid**, `BS12_coal_pile`, `BS21_ash_pile`, `BS18_iron_tools`, `outpost:props/DT07_old_iron_chain` |
| S5 VillageS laundry and garden | laundry (-26.5, 122.5) r 2; garden (-14, 127.5) r 2 (field 1's gate is on its north edge near (-24, 129): keep K8) | the household of the harvest cottage | `outpost:cottages/CO08_clothesline` + `CO09_hanging_linen`, `CO10_laundry_basket`; `outpost:cottages/CO06_vegetable_garden` with 3 `CO07_garden_fence` sections (one leaning, tilt 20°), DEBRIS `plant:sorrel` x 8 in it (going to weed) |
| S6 Wall feet behind the spawn | W wall (-6.2, 131) r 2; E wall (7.5, 133) r 2; walls z 124-140 | the walls along the road are old; a hurdle was propped against one | `outpost:cottages/CO07_garden_fence` leaning on the W wall (tilt 15°), `outpost:props/DT01_abandoned_wooden_bucket`; DEBRIS line `walls` z 124-140, offset 0.4-1.0, `plant:bramble` and `plant:foxglove` (sparse, 8/100 m); moss decals along both wall bases (3-4 each) |
| S7 Crossroads trough | (11.5, 119.5) r 1.5 | animals are watered at the crossroads before the road north | `outpost:stable/ST08_water_trough` **solid**, `outpost:stable/ST12_hitching_post` **solid**, `outpost:blacksmith/BS15_water_bucket`, `outpost:props/DT15_animal_tracks_and_hoofprints`, 2 mud decals |
| S8 East verge fence | line x 6.5-6.8 from z 117.5 to 123.5 | an old rail fence along the green's edge, half fallen; frames the right of the first view | 3 `outpost:stable/ST13_horse_fence_section`, one fallen (tilt 80°, lift -0.1); **top under 1.4 m** (K2); DEBRIS disc `plant:bramble` r 2 x 6 at its foot |
| S9 West foreground | (-14.5, 120.5) r 2.5 | the edge of the green going wild toward VillageS | `outpost:environment/ENV19_tree_stumps`, DEBRIS disc `kit:rubble` x 5, `plant:bracken` x 4 (keep it under 1 m and outside K2), `plant:foxglove` x 3 |
| S10 Crossroads mud | puddles in the ruts z 106-118, x -3..5 (6-8, r 0.5-1.0); mud decals at the Mill Lane mouth (-6, 110) and the East Lane mouth (6, 113) | the junction is trodden to mud | PUDDLES + 3 mud decals |

**Make:** nothing new. (Leaf-litter, moss and mud decal textures come from lighting.)

### 2.2 Lighting (Stage 2, `lights_data.gd`, `overhaul_lights.gd`, `materials/`)
- `overhaul_lights.gd`: instance lit library props from `lights_data.gd` (`[asset, x, z, turn, lift, opts]`, same prefixes as the builder) and plain lights (`["omni", x, y_above_ground, z, color, energy, range, opts]`), FogVolumes, particles. **Immediately after instancing** set every light's `shadow_enabled = false` (unless `opts.shadow`), `distance_fade_enabled = true` (begin 35, length 15), `light_volumetric_fog_energy ≤ 0.5`. Lamps marked `night` fade with `smoothstep(0.2, 0.9, DayNight.night) * (1.0 - DayNight.cave)` (the `WindowLights` rule); fires burn day and night. Lit props keep their collision only where the builder's keep-out allows (posts: solid is fine at ≥ 3.5 m from the road centre).
- Decal textures and presets in `materials/`: `moss`, `mud`, `leaf_litter`, `damp`, `scorch`, `path_wear` (hand-painted look, soft alpha edge; a `NoiseTexture2D` with a colour ramp, or a small painted PNG made by a tool script; no photo textures). Deliver these first; the builder is waiting on them.
- Lights: **L1** `props:lighting/LT04_lantern_post` at (-8, 106.5) (Mill Lane mouth, under the oak's edge), **L2** `LT04` at (9, 110.5) (East Lane mouth), both `night`, energy ≤ 1.2, range ≤ 7; **L3** `outpost:vfx/FX05_candle_cluster` on the shrine's W rim (-11.5, 117), energy ≤ 0.6 (shrine stays brighter, K7). The alehouse wall lantern (`outpost:vfx/FX04_wall_mounted_lantern`) waits for the builder's wall point (Stage 3).

### 2.3 Stage 2 budgets
| Measure (spot `spawn_first` and perf `spawn_north`/`spawn_south`, vs. the 2.0 baseline) | Limit |
|---|---|
| New scene instances (builder + lighting) | ≤ 90 |
| New MultiMesh instances (debris) | ≤ 1,500, ≤ 20 MultiMeshInstance3D nodes in view |
| Draw calls | ≤ +180 |
| Primitives | ≤ +250k |
| New OmniLights | ≤ 4; shadow-casting: 0 |
| FPS | ≥ 92% of baseline at each spawn spot, and never below 100 at 1920x1080 if the baseline is above 110 |
| Zone load (warm cache) | ≤ baseline + 0.4 s |

### 2.4 Stage 2 acceptance
- `tithe_overhaul_check` PASS (keep-out 0, sweeps 0, raids arrive, checksum stable); `zone_check`, `posts_check`, `sleep_check` PASS.
- Screenshots `s2` at `spawn_first`, `spawn_back`, `shrine`, `green_oak`, `alehouse`, `smithy`, `villageS` (day, dusk, night) side by side with `before`: no floating or buried items (`audit` mode clean), nothing inside a wall, the road ahead still clearly readable, the shrine is the brightest warm point near it at night.
- `set:Grass.patchiness=0.0` vs `1.0` pictures at `spawn_first` and `road_north` show patchy grass with no bald squares at chunk edges.
- The intro corridor: K2 is clean in the check; QA also runs the other session's `tests/visual_intro.gd` read-only if it runs, and looks at the last frames.

---

## 3. Stage 3: road and village detail

### 3.1 Builder clusters (`dressing_village.gd`; also add the new `PlantKit` kinds)
New `PlantKit` kinds in `game/world/plant_kit.gd` (additive, both `match` blocks, hard-edged cut-outs in the existing painted style, 3 variants each): `tussock` (rank grass clump, 0.5-0.8 m), `thistle` (0.6-1.0 m, purple heads, sparse), `dock` (broad low leaves), `cow_parsley` (white umbels, 0.8-1.2 m), `rush` (damp ground). Editing `plant_kit.gd` makes the bake cache rebuild plant textures once (one slow load) - expected.

| ID | Anchor (r) | Reason | Items |
|---|---|---|---|
| R1 Tithe Road verges and ditch | DEBRIS lines on `tithe_road`, z 30-96 and 126-176 | a working road: rank growth on the verges, stones in the ditch line | `line` `plant:tussock` offset 3.0-5.5, 30/100 m; `plant:thistle` 3.2-5.0, 8/100 m; `plant:dock` 3.0-4.5, 10/100 m; `kit:rubble` (scale 0.3-0.6) offset 2.9-3.4, 25/100 m; 20 PUDDLES in the ruts (offset 0.5-1.1 m from the centre, level spots) |
| R1b Lane verges | `mill_lane` to x -70, `east_lane` to x 60 | the same, thinner | `plant:tussock` 2.4-4.5, 18/100 m; `plant:dock` 6/100 m; `kit:rubble` 2.2-2.6, 10/100 m |
| R2 The fled cart | (-11.6, 32.6) r 3 (RoadPatrol (5, 32) is 17 m away) | the existing "someone fled and left their goods" cart | `outpost:props/DT03_empty_sack`, `outpost:market/MK07_vegetable_basket` tipped (tilt 100°), `outpost:props/DT12_scattered_firewood`, `outpost:props/DT10_broken_wagon_wheel` at about (-13, 30.5) |
| R3 RoadCart1's lost wheel | (15.5, 64) r 6, fence on the E verge x 16-17, z 58-72 | a cart left at the roadside after losing a wheel | `DT10_broken_wagon_wheel` at (14.5, 69); 4 `outpost:stable/ST13_horse_fence_section` **solid** with two 2 m+ gaps and one fallen (non-solid) |
| R4 Paths to the doors | each of VillageW, VillageE, VillageS, Farm1, Farm2: from the door (read it from the model; log it in the handoff) to the nearest lane or the green | people walk these daily | 3-5 `outpost:environment/ENV23_stone_path_pieces` at the threshold and in the wettest spot; 2-4 `path_wear` decals along the line; 1 mud decal at the door |
| R5 Farmstead A | coop (-53, 89) r 2 (HamletRoad spawn 7 m: non-solid within 6 m); pen (-50, 76) r 3 | the animals are gone: empty pen, gate open, coop door hanging | `outpost:cottages/CO13_chicken_coop` **solid**, `outpost:cottages/CO12_animal_pen` **solid** (keep its gate side open toward the house; K8), `outpost:stable/ST14_stable_gate` tilted open (non-solid), `outpost:stable/ST07_wooden_feeding_trough` (empty) inside, `DT01_abandoned_wooden_bucket` tipped, `outpost:props/DT08_rusted_tools` against Farm1 |
| R6 Farmstead B | yard (-36, 114) r 3 (`RoadCart4` (-29, 116) kept 1.5 m clear) | the farm still works its wood | `BS13_firewood_stack` **solid** against Farm2, `ENV19_tree_stumps` + `CR08_cut_logs` + `DT12_scattered_firewood` (chopping block), `outpost:cottages/CO15_household_tools`, `outpost:stable/ST23_wheelbarrow` |
| R7 Burned hamlet | (-62, 68) r 3; (-80, 66) r 3; (-84, 48) r 2.5 (all ≥ 10 m from the hamlet spawns) | established: looted, smashed and burned; signs it was fought over | (-80, 66): `outpost:props/DT19_old_shields`, `DT20_abandoned_spear`; (-62, 68): `DT10_broken_wagon_wheel`, `outpost:props/DT13_fallen_signboard`; (-84, 48): `hideout:Mining_Equipment/rubble_small`, 3 `scorch` decals |
| R8 Wall feet and field edges | DEBRIS lines `walls` (all) and `fields` (outside edges) | uncut growth where the scythe doesn't reach | `walls`: `plant:tussock` + `plant:ivy` 0.4-1.2 m, 20/100 m; `fields`: `plant:bramble` + `plant:cow_parsley` 0.5-2.5 m, 15/100 m, gaps from noise (no solid hedges: A11) |

### 3.2 Lighting (Stage 3)
- **L4** `FX04_wall_mounted_lantern` on the alehouse front at the builder's wall point, `night`, energy ≤ 1.0.
- **L5** `outpost:vfx/FX09_campfire` (fire + smoke) in the alehouse side yard near (-30, 99) (builder confirms the spot and adds `outpost:inn/IN11_cooking_pot` beside it), energy ≤ 1.5, range ≤ 6. A cooking fire.
- **L6** coal glow at the smithy: one omni over the builder's `BS12_coal_pile`, colour (1.0, 0.4, 0.15), energy ≤ 0.6, range ≤ 3.
- **L7** breadcrumb lantern posts `LT04`, `night`: (10.5, 86) by the milestone; (-6.5, 13) at the bridge's south head (move to z 14-16 if the bank is steep; QA checks it stands on level ground). Together with L1/L2 and the existing tithe-yard torches and Knights' road lights they draw a line north at night.
- Budget Stage 3: ≤ +4 omnis, 0 shadow-casting.

### 3.3 Stage 3 budgets (cumulative vs. the 2.0 baseline)
Draw calls ≤ +300 at `spawn_north`, ≤ +200 at `farms` and `road_checkpoint`; primitives ≤ +500k at any spot; total new scene instances ≤ 220; DEBRIS ≤ 6,000 instances zone-wide (print the count); FPS ≥ 90% of baseline at every `perf_zone` spot.

### 3.4 Stage 3 acceptance
`tithe_overhaul_check`, `zone_check`, `sleep_check`, `posts_check` PASS; `visual_tithe_overhaul s3` at `road_north`, `road_mid`, `mill_lane`, `farm_a`, `hamlet`, `alehouse`, `smithy` (day, night): verges clumped with bare stretches (not a band), no plant on the road surface, no prop blocks a gate or lane; `float_audit` (windowed) shows no new FLOAT/OVERHANG lines under `OverhaulDressing`.

---

## 4. Stage 4: the camp-raid environment (Camp Hearth, (40, 128))

**Story (no new canon):** travellers camped here by the lane; the camp was attacked and left; the hearth stays cold until someone claims it (the existing game rule). All dressing is static and the same whether claimed or not; it must not contradict the camp's own palisade, watchfires and store crates when they appear.

**Hard rules:** K6 (rings, west gate arc, lane corridor, ≤ 3 solid items within r 16, none within r 5.5). Raiders pace ±3 m round the hearth on every bearing, so r ≤ 4 has nothing solid in any direction.

### 4.1 Builder clusters (`dressing_camp.gd`), non-solid unless marked
| ID | Anchor (r from hearth) | Reason | Items |
|---|---|---|---|
| C1 Hearth ring | r 2.6-3.6, bearings outside 157.5°-202.5° | a meal abandoned mid-way | `hideout:Camp_Equipment/bedding_open`, `bedding_rolled`, `outpost:inn/IN11_cooking_pot` tipped (tilt 95°), `outpost:market/MK16_wooden_bowls`, `outpost:props/DT04_wooden_spoon`, `DT05_clay_plate`, `outpost:market/MK09_bread_basket` tipped |
| C2 NE shelter | (45.5, 122.5), r 7.8 | where someone slept | `props:camp/CM01_leanto_tent` **solid (1 of 3)**, `props:camp/CM03_travel_pack`, `CM05_water_skin`, `hideout:Camp_Equipment/bedding_straw` |
| C3 SE collapsed tent | (46, 133.5), r 8.1 | pulled down in the attack | `hideout:Camp_Equipment/tent_small` tilted ~25° and sunk (lift -0.3), `outpost:props/DT18_tattered_cloth`, 2 `DT03_empty_sack`, `DT02_broken_crate` |
| C4 S woodpile | (39, 135.8), r 7.9 | gathered for the fire | `BS13_firewood_stack` **solid (2 of 3)**, `DT12_scattered_firewood` |
| C5 E fallen weapons | (47.8, 128.6), r 7.8 | the defenders' rack knocked over | `hideout:Environmental_Props/weapon_rack` fallen (tilt 80°, lift -0.53 like the existing racks), `DT19_old_shields`, `DT20_abandoned_spear` |
| C6 N hanging gear | (37, 122.5), r 6.3 | gear hung to dry | `CO08_clothesline` + `DT18_tattered_cloth` |
| C7 Barricade remnants | (51.5, 131) r 11.9; (35, 140) r 13.0 | a hasty barricade, overturned | `outpost:castle_approach/CP07_movable_timber_barricade` fallen (tilt ~70°) at each; `DT14_stone_piles` |
| C8 Scorch and the trail | scorch (54, 136) r 16.1; trail (57, 126) r 17.1 to (63, 122) r 23.8 toward the East Woods | something burned; goods were dragged off toward the woods | `hideout:Camp_Equipment/campfire_ring` (cold, unlit), 4 `scorch` decals r 3; along the trail `DT03_empty_sack`, `outpost:market/MK06_fruit_basket` spilled, `DT20_abandoned_spear`, `props:bones/BN07_body_under_cloth` at about (61, 123.5), DEBRIS disc `plant:bramble` x 6 at the woods edge |
| C9 Trampled ground | r 5.5-8.5 and the lane corridor | many feet | 6 `mud` and 4 `damp` decals; PUDDLES x 4 |

### 4.2 Optional Stage 4b: raiders' farmstead (122, -84)
Only if the owner wants it (AUDIT 8). Anchors (126, -74), (134, -80) (outside the burned cottage's pad), (108, -80) (clear of the ford track); everything within 6 m of RaiderCamp/RaiderCampBack/RaiderCampExtra non-solid; no `crate/barrel/cart/log_seat.tscn` (K5). Reason: established "stolen tithe" camp. Items: `outpost:market/MK08_grain_sacks`, `hideout:Storage_Containers/barrel_grain`, `crate_large` (tithe goods), `hideout:Camp_Equipment/meat_rack` with `outpost:market/MK11_hanging_meat`, 3 `bedding_rolled`, a `CP07` barricade between the tent and the burned house, `DT19_old_shields`. No White Knights crates (that would imply a new story). Lights: none new.

### 4.3 Lighting (Stage 4)
- **L8** embers in the scorch at (54, 136): omni, deep red (1.0, 0.3, 0.1), energy ≤ 0.4, range ≤ 2.5, flicker, plus a thin smoke wisp (GPUParticles3D, amount ≤ 12, visibility range 60 m).
- **L9** `outpost:castle_approach/CP17_iron_lantern` hung on the C2 lean-to, `night`, energy ≤ 0.8, range ≤ 5 (dimmer than the hearth once lit).
- At most 1 shadow-wanted light here (L9 if it looks flat without), ≤ 3 omnis in total.

### 4.4 Stage 4 budgets
`camp_hearth` perf spot and `camp_*` shots: draw calls ≤ +150, primitives ≤ +200k, FPS ≥ 90% of baseline; Stage 4b `raider_camp`: ≤ +100 draw calls.

### 4.5 Stage 4 acceptance
`tithe_overhaul_check` PASS with all 4 raid bearings arriving within 15% of the `nodress` time; `camp_check` PASS (sandbox; proves the camp code is untouched); `posts_check` PASS; manual F7 raid in a debug run by QA (claim the camp with coins from the debug menu or set the flags, F5 to dusk, F7): raiders reach the hearth, the strength bar drains, killing them gives the chest. Shots `s4` at `camp_approach`, `camp_close`, `camp_raid` (day, dusk, night) and, claimed with all upgrades at level 3 (set the flags in the test), one `camp_close`: no dressing inside a palisade post, store crate or watchfire.

---

## 5. Stage 5: atmosphere and optimisation

### 5.1 Lighting
- **Fog depth:** ≤ 4 new FogVolumes in `overhaul_lights.gd` (not in the land script): F1 low mist over field 1 behind the spawn (-28, 142) r 10, height 1.6, density ≤ 0.05; F2 over the SE pasture (24, 146) r 10; F3 at the East Woods edge by the camp (62, 124) r 9; F4 only if it helps the `road_north` shot. They fade at night like `mist.gd`'s volumes; check the cost with `hide:OverhaulLights`.
- **Life:** optional crows: one GPUParticles3D of 6-8 black cut-out birds circling 12-16 m over the gallows (-9, 142) and one over the burned hamlet (-72, 58); visibility range 90 m; drop them if they cost more than 0.3 ms.
- **Night pass:** at `time:night` tune every new light so (a) the shrine is the brightest warm point within 20 m of it, (b) the L1/L2/L7 line reads from the spawn to the bridge, (c) the camp reads as a dark shape with a red glow, (d) the average brightness of the `spawn_first` night shot stays within ±10% of `before` (no global brightening).
- **Warm against cold:** new lamps warm (2,700-3,000 K look); no new cool lights (moonlight and fog already give the cold).

### 5.2 Builder (optimisation)
- Turn any scene repeated more than 8 times within 30 m into a DEBRIS MultiMesh (scene-source entries).
- Confirm `DistanceCull: N meshes given a draw distance` rises by the number of new meshes; small items gone by 70-90 m.
- `cast_shadow` off for items under 1 m; MultiMesh shadows off.
- A/B with `perf_zone hide:OverhaulDressing,OverhaulLights` vs. normal in the same session; list the cost per stage in the handoff.

### 5.3 Final budgets (whole overhaul vs. the 2.0 baseline)
Every `perf_zone` spot ≥ 90% of its baseline FPS and ≥ 100 FPS at 1920x1080 where the baseline was ≥ 110; zone load (warm cache) ≤ baseline + 0.8 s; new omnis ≤ 16 zone-wide; new shadow-casting lights ≤ 1; new FogVolumes ≤ 4; new particle emitters ≤ 4.

---

## 6. Stage 6: QA checklist (`kingdom-qa-playtest`, after each stage and at the end)
1. Headless, one at a time: `tithe_overhaul_check`, `zone_check`, `camp_check`, `posts_check`, `sleep_check`, `enemy_check`, `realm_check` (read-only; the file is the other session's work in progress, so compare any failure with the TL-2.0 run taken before our hook existed before blaming the overhaul), `outpost_check`.
2. Determinism and multiplayer: `tithe_overhaul_check` twice (same `CHECKSUM`); `tests/run_net_check.ps1` (3 players); a manual 2-instance host/join on port 31499 walking the S1-S10 area and the camp, both seeing the same props and colliding the same.
3. Windowed: `visual_tithe_overhaul <stage> time:day,dusk,night` + `audit`; `float_audit`; `perf_zone` twice.
4. Manual: spawn as a new character (intro on), the cinematic's last seconds and the first frame unobstructed; rest at the Crossroads Shrine, die and respawn there; walk every lane and gate; the F7 raid at the Camp Hearth; fight at FarmEdge/Farms/HamletRoad/RoadMid spawns (no enemy stuck on dressing).
5. Visual consistency: hand-painted look, no photo textures, palette (earth tones, red/rust only on Dark Ages things), nothing modern or from other cultures, no new symbols or graves.

---

## 7. Commands (Git Bash; one at a time; if a check fails on a port clash with the other session, wait and rerun)
```
cd /c/Users/reals/Documents/Kingdom
G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"

# after adding or renaming any script
"$G" --headless --path . --import

# headless checks (each prints PASS/FAIL)
"$G" --headless --path . --script res://tests/run.gd -- tithe_overhaul_check
"$G" --headless --path . --script res://tests/run.gd -- tithe_overhaul_check nodress
"$G" --headless --path . --script res://tests/run.gd -- zone_check
"$G" --headless --path . --script res://tests/run.gd -- camp_check
"$G" --headless --path . --script res://tests/run.gd -- posts_check
"$G" --headless --path . --script res://tests/run.gd -- sleep_check
"$G" --headless --path . --script res://tests/run.gd -- realm_check

# screenshots (windowed; PNGs in %APPDATA%\Godot\app_userdata\Kingdom\shots\tto_*.png)
"$G" --path . --resolution 1600x900 --script res://tests/run.gd -- visual_tithe_overhaul before time:day,dusk,night
"$G" --path . --resolution 1600x900 --script res://tests/run.gd -- visual_tithe_overhaul s2 time:day,dusk,night only:spawn_first,spawn_back,shrine,green_oak,alehouse,smithy,villageS audit
"$G" --path . --resolution 1600x900 --script res://tests/run.gd -- visual_tithe_overhaul s2 time:day only:spawn_first,road_north set:Grass.patchiness=0.0

# performance (windowed, 1920x1080, game and editor closed if possible)
"$G" --path . --resolution 1920x1080 --script res://tests/run.gd -- perf_zone
"$G" --path . --resolution 1920x1080 --script res://tests/run.gd -- perf_zone hide:OverhaulDressing,OverhaulLights
"$G" --path . --resolution 1920x1080 --script res://tests/run.gd -- perf_zone only:spawn_north

# floating pieces (windowed)
"$G" --path . --resolution 640x360 --script res://tests/run.gd -- float_audit
```
(`set:` needs `visual_tithe_overhaul` to support it the way `visual_env` does: builder adds it.)

**Before/after pictures:** the builder copies the chosen PNGs into `docs/tithelands_overhaul/shots/` as `before_<spot>_<time>.png` and `s<N>_<spot>_<time>.png` (1600x900; about 6 day + 3 night per stage), and lists them in its handoff.

---

## 8. NEEDS OWNER APPROVAL (not in the build plan)
None of the stages above changes roads, buildings, walls, spawns, triggers, routes or the shrine's function. These would, or touch shared/owned systems, so they wait for the owner:

| # | Change | Why it needs approval |
|---|---|---|
| A1 | A new shrine model (replace the grey cylinder) | `shrine.tscn` is shared by every shrine and the Camp; the shrines' look ties to open lore (WORLD_BIBLE 4) |
| A2 | Terrain relief: earth banks, deeper ruts, ditches on the lanes, uneven green, softer pad edges | changes walkable ground; `tithelands_land.gd` is the other session's file |
| A3 | Collapsed gaps in the dry-stone walls, wall heights | new routes through walls |
| A4 | New structures: sheds or lean-to buildings on cottages, a well, extra cottages, any outpost building | new buildings in the layout (and the outpost set is 1.3x scale) |
| A5 | Moving, removing or replacing existing `Places` nodes (carts, fences, barricades, signposts, the cobble disc) | carts and crates drive enemy posts; layout |
| A6 | Global fog/exposure/ambient, window-light strength, the glow material | shared by the whole open world; `day_night.gd` is the other session's |
| A7 | Terrain shader changes (varied ruts, softer verge blend) | shared by all three zones |
| A8 | Thinning the mist bank on the green | owner asked for that fog (2026-11-25); land script |
| A9 | Livestock, villagers or other NPCs | new characters/systems |
| A10 | Graves or memorials outside the churchyard; White Knights notices or symbols in the village | lore / faction presence |
| A11 | Solid hedgerows along field edges | change movement and routes |
| A12 | Repainting the Camp's own upgrade visuals (grey palisade, crates, banner in `camp.gd`) | gameplay code |

**Owner's answers, 2026-12-01 (in chat):**
- **A1 approved:** a new shrine model (weathered stone wayside shrine). Look only: shrine function, respawn, interaction and collision footprint unchanged; every shrine and the Camp share it, so check them all. No new lore on it (no inscriptions, saints or symbols that imply canon).
- **Update, same day:** owner in chat: "keep going, you dont need any approvals". **All of A1-A12 are now allowed**, with judgement: nothing may block an existing route, raider march, enemy post, the shrine or the intro camera; prefer additive changes. One limit is **coordination, not approval**: files with uncommitted edits by the other live session (`git status`: e.g. `tithelands_land.gd`, `day_night.gd`, `plant_scatter.gd`, `outpost_layout.gd`) stay untouched; get the same effect in our own nodes (rut/ditch meshes and decals laid on the terrain, a local subtractive fog volume over the green, our own hedge and wall-gap pieces) or wait until they're committed.
- **Pace:** keep going with Stages 3-5 after QA on Stage 2; Stage 3 should favour bigger, readable pieces over many small ones, because fog hides small props.
- **Owner, later the same day:** "improve the ground and the road more too, make it more realistic. the ruts in the ground should be 3d and hold water in the rain and be muddy". So: real 3D rut geometry along the existing road lines (built up as our own mesh while `tithelands_land.gd` is the other session's), muddy groove bottoms, and water that fills the grooves and puddles with the global `wetness` shader parameter from `DayNight`.
- Raid camp = the Camp Hearth (40, 128). 4b (raiders' farmstead) not requested.

---

## 9. Order and parallel work
| Board row (for the orchestrator) | Who | Depends on | Parallel with |
|---|---|---|---|
| TL-1 Audit and plan | architect | - | done |
| TL-2.0 Hook, stubs, keep-out, tests, before shots, perf baseline | builder | TL-1 | lighting: decal textures (in `materials/`, no hook needed) |
| TL-2 Spawn blockout + grass variation | builder | TL-2.0 | lighting L1-L3 |
| TL-3 Road and village | builder | TL-2 QA pass | lighting L4-L7 (needs builder's door/wall/coal points from TL-2/TL-3 handoffs) |
| TL-4 Camp Hearth (4b optional) | builder | TL-3 QA pass (or in parallel with TL-3: separate data file) | lighting L8-L9 |
| TL-5 Atmosphere and optimisation | lighting, then builder | TL-4 | - |
| TL-6 QA and final report | QA | each stage | - |

The builder works stages in sequence (one agent, one file per stage's data). Lighting can work during every builder stage because their files never overlap. Only the builder edits `tithelands.tscn`.

---

## 10. Handoff
```
### H-TL1: TL-1 Tithelands starting-area overhaul, audit and plan
- **From:** kingdom-technical-architect  **To:** orchestrator, then kingdom-world-level (TL-2.0) and kingdom-technical-artist (decal textures)
- **Task:** Stage 1 audit and plan of the owner's brief (docs/tithelands_overhaul/BRIEF.md).
- **Work completed:** read the brief and area docs; inspected tithelands.tscn, the land script, scatter/dressing/lighting systems, the camp-raid code, the intro route, enemy posts; probed ground heights headless; ran zone_check, camp_check, posts_check (all PASS today).
- **Files changed:** docs/tithelands_overhaul/AUDIT.md, docs/tithelands_overhaul/PLAN.md (new). No game files.
- **Important findings:** spawn Spawn0 (-2.8, 120.4) facing north; first shrine Crossroads (-9, 116); raid camp = Camp Hearth (40, 128); the green's keep-clear r 18 is why the spawn is bare; enemy posts use log_seat/crate/barrel/cart/campfire scenes by file name (never use them); camp_check runs in the sandbox, so a real-camp raid march check is added; tithelands.tscn is clean and the only hook needed.
- **Remaining work:** Stages 2-5 per PLAN.md; owner to confirm which camp (Camp Hearth vs raiders' farmstead) and the section 8 approvals.
- **Required next action:** builder does TL-2.0 exactly as PLAN.md 1.3-1.5 and 2.0; lighting starts the decal textures.
- **Status claims:** checked myself: file contents, git status, positions, heights, the three checks. Assumed: perf numbers from 2026-11-23 (stale; TL-2.0 re-measures); library assets' collision and light counts were sampled, not all opened.
```
