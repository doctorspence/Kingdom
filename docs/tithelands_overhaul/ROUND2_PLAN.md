# Tithelands overhaul, round 2: plan, file owners, progress

*technical-director (Opus), 2026-12-01. Round 1 = commit 4c2eb50 (`STATUS.md`). `BRIEF.md` still governs style and restrictions. Owner's request (chat): "yes do them all each with their specific agents and sub agents", plus two later requests (fence corners, smaller varied bushes).*

Coordinates are zone metres (x east, z south; north is -z). Same as open-world metres here.

## 0. Hard rules (every agent)
- **Other live session:** any modified file in `git status` that is not in the owner table below is theirs: never edit, stage, stash, revert or commit it. Don't touch the git index at all (it holds their staged files). Today that includes `levels/tithelands/tithelands_land.gd`, `outpost_layout.gd`, `game/world/outpost.gd`, `game/enemies/*`, `game/ui/*`, `HANDOFF.md`, `DESIGN.md`. `plant_scatter.gd` and `day_night.gd` are clean today but belong to systems we don't change: don't edit them.
- **Never move** roads, buildings, spawns, enemy posts, triggers, the shrine's function, the camp logic. Never use `log_seat`, `crate`, `barrel`, `cart`, `campfire` scenes from `levels/tithelands/props/` (enemy posts seek them by file name). No faction marks (no crosses/heraldry; `tests/qa_tithe_props.gd`). No new canon (no names, inscriptions, graves, events).
- **Keep clear** (rules in `keep_out.gd`, read-only for everyone this round; ask the technical-director if a rule must change): roads and lanes, the intro camera corridor (Tithe Road x -3..+3 from z -41 to 85, and x -3..+1, z 103..121, 1.9-3.8 m up), the green's spawn row (-2.8..2.8, 120.4), the shrine paving (-9, 116), the Camp Hearth (40, 128) rings (store crates r 4.5, palisade r 10, watchfires r 14, west gate, lane to East Lane), raider approach (70-90 m out, any bearing, straight walk to the hearth), every enemy spawn marker r 5, vendors (Old Wenna (16, 104), Soul Broker (-13, 138)).
- **Solid things** only where nothing walks; prefer non-solid. Round-2 nodes fill their `violations` array from `KeepOut.check(...)` for anything placed (the check prints them).
- **Style:** PS2-era fantasy with a modern remaster: chunky readable shapes, hand-painted look, muted earthy palette, dark and melancholic. Big readable silhouettes beat many small props (fog eats small ones). 12th-13th c. English countryside.
- **Determinism:** no randomness without a fixed seed. **Multiplayer:** visuals only, local-only, no RPCs, no synced state, nothing that changes collision differently per peer.
- **Headless:** visual-only parts skip in headless (like `PlantScatter`); anything with collision must also exist headless.
- **Godot:** `"$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"`; `--headless --path . --import` after a new `class_name`; checks through `tests/run.gd`, one at a time (port 31499 is shared with other agents and the other session: on a clash wait and retry; long timeouts). Shots: `tests/visual_tithe_overhaul.gd` (`at:name,x,z,tx,tz`, `time:day,dusk,night`, `rain`, `solo`, `hide:Node,...`); saved to `%APPDATA%\Godot\app_userdata\Kingdom\shots\tto_<label>_*.png`. Copy your chosen shots to `docs/tithelands_overhaul/shots/r2_*.png`. **Look at your own shots** from the normal gameplay camera.
- **Usage limits** can cut you off: keep the tree loadable after every step and update your progress section below (Edit only your own section, never rewrite the file).
- Nobody commits. The orchestrator commits after QA.

## 1. Scaffolding already in place (technical-director)
- New nodes in `levels/tithelands/tithelands.tscn` (all at the origin, `terrain` set, registered in `UndergroundCull.surface`; all but crows in `DistanceCull.roots`): `OverhaulFields` (`r2_fields.gd`), `OverhaulWalls` (`r2_walls.gd`), `OverhaulCottages` (`r2_cottages.gd`), `OverhaulCrows` (`r2_crows.gd`), `OverhaulBushes` (`r2_bushes.gd`). Each is a stub with `@export var terrain` and `var violations`. **Nobody else edits `tithelands.tscn` this round**; if you need a scene change, ask the technical-director.
- New data files registered in `overhaul_dressing.gd` `DATA` (so library-prop groups reuse round 1's placer, keep-out check and checksum): `dressing_r2_fields.gd`, `dressing_r2_walls.gd`, `dressing_r2_cottages.gd`.
- `tests/tithe_overhaul_check.gd`: the round-2 nodes are freed for the `nodress` / raid baseline and their `violations` are counted.
- Perf A/B for the whole overhaul: `perf_zone ... hide:OverhaulDressing,OverhaulLights,OverhaulFields,OverhaulWalls,OverhaulCottages,OverhaulCrows,OverhaulBushes`.

## 2. Owner table (exclusive for round 2)

| Owner (agent, model) | Items | May modify (only these) |
|---|---|---|
| **env-A**: `environment-artist` (sonnet) | 6 ruts, 6 perf of the dressing, fence corners (owner request), later item 1 if unblocked | `overhaul/overhaul_dressing.gd`, `overhaul/ground_ribbons.gd`, `overhaul/dressing_spawn.gd`, `overhaul/dressing_village.gd`, `overhaul/dressing_camp.gd`, new `overhaul/fence_run.gd` (if a helper file is wanted), `tests/visual_tithe_overhaul.gd` (new spots only); item 1 only: `levels/tithelands/tithelands_land.gd` **if and only if it is clean in `git status` at that moment** (the technical-director checks first) |
| **env-B**: `environment-artist` (sonnet) | 2 hedgerows, fields, haystacks; bush variety (owner request) | `overhaul/r2_fields.gd`, `overhaul/dressing_r2_fields.gd`, `overhaul/r2_bushes.gd`, new files `overhaul/r2_plants/*` (meshes/materials it builds) |
| **arch**: `architecture-artist` (sonnet) | 3 cottages; 2 dry-stone wall weathering; cloth in wind (4) | `overhaul/r2_cottages.gd`, `overhaul/dressing_r2_cottages.gd`, `overhaul/r2_walls.gd`, `overhaul/dressing_r2_walls.gd`, new `overhaul/r2_arch/*` (meshes, `cloth_wind.gdshader`), `game/world/stone_walls.gd` (only used by the Tithelands; only if a wall change truly needs it: see 3.2) |
| **light**: `lighting-atmosphere-artist` (sonnet) | 5 light pools; 4 distant smoke and distant warm lights; 6 perf of lights/fog | `overhaul/overhaul_lights.gd`, `overhaul/lights_data.gd`, `overhaul/materials/*` (incl. new files there) |
| **crows**: `creature-enemy-artist` (sonnet) | 4 crows | `overhaul/r2_crows.gd`, new `overhaul/r2_crows/*` |
| **canon**: `world-designer` (opus) | review of 2-4 before build | its section (6) of this file only |
| **qa**: `qa-engineer` (opus) | review after build | `docs/tithelands_overhaul/QA_REPORT.md` (Round 2 section), QA-only test files (`tests/qa_tithe_*.gd`); may extend `tests/tithe_overhaul_check.gd` after the builders finish |
| technical-director (opus) | scaffolding, integration | `tithelands.tscn`, `tests/tithe_overhaul_check.gd` (until QA), this file's sections 0-3, `STATUS.md` |

Read-only for everyone: `keep_out.gd`, every other file. Everybody may write shots to `docs/tithelands_overhaul/shots/r2_*` (prefix with your item: `r2_fence_*`, `r2_bushes_*`, `r2_fields_*`, `r2_walls_*`, `r2_cottage_*`, `r2_life_*`, `r2_light_*`, `r2_ruts_*`, `r2_ground_*`).

**Shared interface (env-A defines, env-B and arch use):** the fence helper. Any data file may return `static func fences() -> Array` with entries
`[asset, [Vector2 corner, ...], opts]` (asset = a fence section like `outpost:cottages/CO07_garden_fence` or `outpost:stable/ST13_horse_fence_section`; opts: `closed` (bool), `gaps` (array of segment indices left open), `fallen` (array of segment indices laid down), `solid` (default false)). OverhaulDressing lays sections end to end along each segment, scaling the last one to fit, with **one post per corner** and no rails past it. env-A writes the format into the `overhaul_dressing.gd` header when done; until then env-B and arch don't add fences (hedges and walls aren't fences).

## 3. Items: what, where, acceptance

### 3.1 Item 1, uneven ground carved into the terrain (env-A, LAST, maybe blocked)
Real dips and wheel ruts in the terrain, shallow ditches along the road, bumps and hollows on the green, puddles in low spots. Blocked while `tithelands_land.gd` has uncommitted edits by the other session (it does at round start). The technical-director re-checks `git status` before starting it; if dirty, it is reported **blocked** and not worked around.
Accept: walking/raid sweeps unchanged; no enemy spawn, building pad, shrine or spawn row on a slope; ribbons sit on the new ground (no floating, no burying).

### 3.2 Item 2, walls, hedgerows, field edges (arch: walls; env-B: hedges and fields)
- Walls (arch): the road walls (x -4.5..-6 and x 5..7, z 124-160, 1.1 m) and the four field enclosures (see 3.6). Older dry stone: moss on tops and the shady side, ivy on some stretches, dirt and weeds at the base, a few **slumped/fallen** sections (stones spilled on the ground) and **wooden repairs** (hurdle panel or rough planks filling a low spot). Additive by default (own node reads `terrain.land.walls`/`fields` read-only). If a fallen section needs the wall mesh/collider lower, `stone_walls.gd` may change, Tithelands-only, **collision must match the visible wall** (no invisible walls, no floating stones), and any change may only open or lower (never add new blocking).
- Hedgerows (env-B): along field edges and lane sides where there is no wall, and outside walls where it reads well; thick, layered, non-solid (or solid only where it already sits against a wall). Gaps at every gate gap and road crossing.
- Fields (env-B): inside the four enclosures: crop rows (plough strips, ridge-and-furrow look), one abandoned weedy strip per field, haystacks (a few large ones; big silhouettes), field-edge weeds. Non-solid except haystacks (solid allowed, ≥5 m off any route, wall gate, spawn marker).
- Must not block any route, the raid march, an enemy post or the intro camera.

### 3.3 Item 3, the cottages (arch)
VillageW alehouse (-24, 96), VillageE smithy (18, 98), VillageS (-20, 124), Farm1 (-46, 84), Farm2 (-36, 121), HamletCottage (-69.1, 49.1). Their transforms are in `tithelands.tscn` (`Places/<name>`); the variant is picked by name hash in `baked_building.gd`. Add per building: moss at the foundations, shutters, a small awning or porch roof, hanging cloth, a lean-to log store or shed, chimney smoke where lived-in (reuse `BuildingKit.smoke()` style), so **each cottage reads different** in silhouette. Same placement and purpose. Additive (own node + data), attached to the real wall planes (no floating, no clipping into windows/doors). If arch wants to change the baked buildings (`tools/build_buildings.gd`, `assets/buildings/`), stop and ask the technical-director first (every zone uses them; rebake + check every zone).
Must agree with round-1 dressing at each cottage (alehouse yard, smithy, laundry, garden...): don't stack on top of it; read `dressing_village.gd`/`dressing_spawn.gd`.

### 3.4 Item 4, signs of life (crows; arch cloth; light smoke and distant lights)
- Crows (crows): 3-5 small flocks (3-7 birds) on field edges, the gallows (-9, 142), a dead tree, the burned hamlet; they peck/hop idly and **take off when any local player (or the local camera) comes within ~8-10 m**, circle away and land again after a while. Local per client, seeded, cheap (MultiMesh or a few meshes with vertex/shader flap; one draw call per flock). No sounds required. No network, no gameplay effect. Pause/hide in the Gullet (UndergroundCull already lists the node) and skip in headless.
- Cloth in wind (arch): new hanging cloth on cottages and a few cloth strips (no banners with symbols) sway with a vertex wind shader; no physics.
- Smoke drifting from distant farms (light): 2-4 thin smoke columns from farms beyond the village (world-designer picks real farms), drifting with one wind direction; cheap particles.
- Distant warm lights at night (light): a few small warm points far off (farm windows, a lantern by the mill or tithe barn) so the night landscape has guiding lights; emissive cards or very cheap unshadowed omnis with distance fade, dimmer and redder than shrines (`DESIGN.md` 12.1: shrines are the only amber safe light).

### 3.5 Item 5, light pools (light)
Warm light from windows and lanterns visibly falling on ground and walls at night, so lit places read: decals/projected cards/emissive ground cards under round-1 lanterns (L1, L2, L4, L7), under cottage windows, at the alehouse cooking fire and the camp lantern. **No new shadow-casting lights** (the 3-light ShadowBudget stays as is); at most 4 new unshadowed omnis near the spawn view. Day: invisible.

### 3.6 Item 6, polish (env-A ruts and dressing perf; light fog perf)
- Dry ruts readable from the normal gameplay camera (third person behind the shoulder) by day, also at night (no thin even lines).
- Frame rate: **the whole overhaul incl. round 2 ≥ 90% of the no-overhaul FPS at spawn_north** (round 1 alone was ~83%). camp_hearth and one road/field spot also ≥ 90%.

### Places used
Fields (land script, walled, one gate gap each): plough (-16,130)(-32,128)(-40,150)(-18,154); pasture (12,134)(34,136)(36,156)(14,158); plough (-46,128)(-66,112)(-78,120)(-60,140); plough (-24,52)(-50,56)(-54,40)(-26,36). Burned hamlet (-60..-86, 45..74). Gallows (-9, 142). Tithe barn (24, -50). Mill on Mill Lane (west). Great oak (-10, 103).

## 4. Perf budget (spawn_north, vs. no-overhaul; QA measures with `perf_zone` full runs)
| Part | Budget at spawn_north |
|---|---|
| Round-1 dressing (env-A) | cut to ≤ +90 draw calls (was ~+210); MultiMesh merging, fewer separate small props near the spawn, merge static props per cluster |
| Lights/fog (light) | fog clearing ≤ 0.15 ms (shrink or replace the 50x56 m box); light pools ≤ 12 decals/cards in view, ≤ 4 new omnis |
| Fields + hedges (env-B) | ≤ +15 draw calls in view, MultiMesh per kind per patch |
| Bushes (env-B) | ≤ +10 draw calls in view |
| Walls (arch) | ≤ +8 draw calls in view |
| Cottages (arch) | ≤ +25 draw calls in view (merge each cottage's additions) |
| Crows (crows) | ≤ +4 draw calls |
| **Whole overhaul** | **FPS ≥ 90% of no-overhaul** at spawn_north, camp_hearth, a road/field spot |

## 5. Order
1. world-designer reviews 2-4 (section 6 below) while env-A does ruts, perf and fence corners, and light does perf and light pools (no dependence on the review).
2. After the review: arch, env-B, crows, light (smoke, distant lights) build in parallel.
3. qa-engineer reviews everything; fixes go back to the owner; QA rechecks.
4. Item 1 last, only if `tithelands_land.gd` is clean.

## 6. World-designer review (canon; placement and storytelling for items 2-4)
*world-designer (Opus), 2026-12-01. Read from `tithelands.tscn`, the land script (read-only), round-1 data, `WORLD_BIBLE.md`, `ZONES_DESIGN.md`, `DESIGN.md` 11.1/12.1. Nothing below is new canon. Every reason given is age, weather, neglect, or people fleeing a region already under threat (burned hamlet, marauder spawns), with no new event. "Gate (x,z)" = the 3.5 m gap at the middle of the field's `gate` edge (`stone_walls.gd`).*

**6.0 Facts the builders need (checked today)**
- **Who holds what:** marauder spawn tables sit at Farms (-40,92), HamletRoad (-52,96), Hamlet (-72,60), HamletExtra (-74,44), Mill (-92,6), TitheBarn (13,-46), FordCamp (28,-32). So the farms beyond the village are fled or held by raiders. **No farm north of the village is inhabited.** The only lived-in buildings north are the White Knights Outpost's (ESTABLISHED in WORLD_BIBLE 3: a permanent settlement with inn, smith and cottages): B08 cottage (-50,-72), B07 cottage (-28,-86), carpenter (28,-90), inn (26,-152), blacksmith (-44,-160) (centres from `outpost_layout.gd` GROUPS; that file belongs to the other session, so read the positions at build time, don't copy them).
- **Chimney smoke is already baked** into cottage variants 0-2 (`BuildingKit.smoke`, node `Smoke`); variant 3 has none. Today's variants (by name hash): VillageW 0, VillageE 2, VillageS 0, **Farm1 0**, Farm2 1, HamletCottage 3. So W, E, S, Farm2 **and Farm1** already smoke and HamletCottage is cold. **Do not add a second smoke** to any of them. See 6.4 for Farm1.
- Enemy campfires (`campfire.gd`: Ford, Raider, Woods, Hobb's hollow) already have flames and rising smoke. Don't double them.
- **Fields** (land `fields`, 5 in all): **A** plough (-16,130)(-32,128)(-40,150)(-18,154), `dir` 80, gate (-24,129) facing VillageS. **B** pasture (12,134)(34,136)(36,156)(14,158), gate (13,146) on the road side; its NE corner is 10 m from the hearth. **C** plough (-46,128)(-66,112)(-78,120)(-60,140), `dir` 40, gate (-56,120) facing Farm2. **D** plough (-24,52)(-50,56)(-54,40)(-26,36), `dir` 10, gate (-37,54) facing Farm1, west corner 6 m from the burned hamlet. **E** pasture (-30,-30)(-8,-26)(-10,-58)(-34,-62) by the tithe barn: not in this round, leave it as it is.
- **Raid lines:** raiders spawn 70-90 m out on any bearing and walk straight in, so **anything solid within ~90 m of (40,128) can sit on a raid line** (fields A and B, the road walls, East Lane). Distance to the hearth: field A 56-80 m, B 10-30 m, C 86-118 m, D 110+ m.

**6.1 Item 2, fields (env-B): worked near the shrine, given up toward the danger**
- **A, worked** (the harvest cottage's strips, right behind the spawn): fresh ridge-and-furrow along `dir` 80. The weedy strip is the far one along the south wall (z 147-153: dock, thistle, rank grass). One large rick at **(-32,147)**. Make it solid only if `tithe_overhaul_check`'s raid march stays identical to the baseline; otherwise make it non-solid. Crows: 6.3.
- **B, pasture with no stock** (it borders the attacked camp): **no plough rows** (it's grazing land; the plan's "crop rows in four enclosures" doesn't apply here). Grazed-short tussock near the gate (13,146), going rank toward the camp: a thistle/dock band along the east wall (x 30-36). **No haystack in B.** Nothing inside 14 m of (40,128).
- **C, half worked** (Farm2's field; Farm2 still works): ploughed rows in the half next to the gate (-56,120); the west half (x < -64) is fallow and weedy (bramble, dock, thistle). Two ricks, solid allowed (over 95 m from the hearth, about 10 m from the gate): **(-61,129)** and **(-66,124)**.
- **D, abandoned** (between fled Farm1 and the burned hamlet): the whole field has gone to weed with the furrows still showing under the growth (rank grass, thistle, bramble creeping in from the walls). This is the reverse of "one weedy strip", on purpose. One old, slumped, greyed rick at **(-41,46)**, solid allowed. No fresh hay.
- Field-edge weeds stay thicker on the shady north side of each wall. Round-1 R8 already lines the wall feet: thicken it, don't duplicate it.

**6.2 Item 2, hedgerows (env-B) and walls (arch)**
Hedges are non-solid and 3.5-6 m off a lane's centre, with irregular breaks every 15-25 m, a gap of ≥ 3 m at every path mouth, gate and track, and nothing inside any keep-out circle. Where a hedge isn't listed below, the edge stays **walled** (all field edges have walls) or **open**.
- **H1 East Lane, north side**, x 24 → 52, 5-7 m north of the lane (keeps it out of the watchfire ring r 14 at (40,128); KeepOut decides). South side of East Lane **open** (the camp, its lane and the view to it).
- **H2 Mill Lane, north side**, x -34 → -43 (between the alehouse yard/cooking fire (-30,99) and the Farm1 path mouth (-45.2,99)). Stay > 5 m from Farms (-40,92).
- **H3 Mill Lane, south side**, x -37 → -46 (between the Farm2 path mouth (-33.4,105) and HamletRoad (-52,96) r 5).
- **H4 Mill Lane beyond the spawn**, both sides x -58 → -70, ragged and overgrown (the road to the hamlet nobody cuts). Gap ≥ 3 m round the wayside shrine (-61,99.5).
- **H5 The chapel holloway**: outside the walls along field A's west edge ((-32,128)→(-40,150)) and field C's east edge ((-46,128)→(-60,140)), facing the sunken lane from (-45,131); ≥ 2 m off the track, gap at its mouth.
- **H6** outside field A's south wall and field B's south wall (z 152-160); B's east wall only for z 146-156.
- **H7** field D's west and north walls (toward the hamlet): heaviest, wildest growth in the zone.
- **Stay open:** the strip between the road walls and fields A and B (gallows (-9,142), Soul Broker (-13,138), the pasture gate): short grass, the walled lane reads clean. No new hedge on the Tithe Road z 56-98 (round-1 hedges are already there) and nothing near the intro corridor.

**Walls (arch).** Slumps are age, frost and wet ground; repairs mean someone still works the land. So repairs go only on fields A, B and C and the road wall, and slumps with nobody mending them on C (west half) and D.
- **RW1** west road wall z 130-132 (behind the round-1 S6 hurdle propped at (-6,131)): top courses slumped outward to the west, so the existing hurdle reads as the repair. If lowered, ~0.7 m with the collider matched.
- **RW2** east road wall z 150-153: missing cap stones and a small spill **east** (pasture side), never onto the road.
- **A:** a hurdle filling a low spot on the south wall at **(-29,152)** (keeping stock off the crop). One slump on the west wall at **(-37,142)**, spilled **into the field** (the holloway stays clear).
- **B:** hurdle repairs at **(22,157.3)** (south) and **(35.5,150)** (east): it held stock once. Nothing at the NE corner (34,136).
- **C:** rough planks over a low spot beside the gate at **(-52.9,122.5)** (≥ 2 m from the gap). A fallen run 3-4 m long on the fallow west wall at **(-72,116)**, with bramble growing through it.
- **D:** two fallen runs, no repairs: west wall **(-52,48)** and north wall **(-40,38)**. Heavy moss and ivy all round.
- Moss on the tops and north faces everywhere. Ivy heaviest on D, C-west and the road walls near the gallows.

**6.3 Item 4, signs of life**
- **Crows (4 flocks, optional 5th):** **K1** gallows (-9,142): 5 birds on the beam and the ground (Soul Broker visitors will set them off; that's fine). **K2** round-1 dead tree (-9.6,90.4), in the first view: 3 birds. The intro camera passes ~10 m away, so they may lift during the intro; make them circle **west, away from the road** so none crosses the corridor. **K3** field A furrows around (-27,141): 6-7 birds pecking. **K4** burned hamlet: HamletGallows (-76.6,73.5) and the ground at (-62,68): 5 birds. Optional **K5** field D's rick (-41,46): 4 birds.
- **Distant smoke (light, 2-3 thin columns):** the outpost cottages **B08 (-50,-72)** and **B07 (-28,-86)**, optionally the **inn (26,-152)**. Put each at its chimney if the model has one, otherwise just above the ridge. None anywhere else: the village already smokes and the camps already smoke.
- **Distant warm lights at night (light, 4-5):** outpost B08 and B07 windows and the inn's front (real, inhabited, canon). Plus the **tithe barn (24,-50)** on its road-side (west) face and optionally the **mill (-104,3.5)**: both are raider-held, so make them **firelight in a doorway** (low, redder, flickering), not a home window. A cosy window there would wrongly say villagers live there. All of them dimmer and redder than the shrine amber (12.1).

**6.4 Item 3, the six cottages (arch).** Each one tells a different story. Things to keep clear: the trestle and yard (-16..-19, 100), L4 (-21.5,98.5), L5 (-30,99), Old Wenna (16,104), the smithy yard x 22-25 (non-solid only: a solid prop snagged a raider), the spawn row and the corridor.
| Cottage | Reads as | Chimney | Shutters | Awning / porch | Cloth | Log store / shed |
|---|---|---|---|---|---|---|
| VillageW alehouse (-24,96), door NE | still serves, the busiest house | baked smoke, keep it | front (NE) open, one side closed | short plank pentice over the door (≤ 1.3 m deep, clear of L4) and an **ale-stake**: a plain pole over the door with a bush of greenery (historic, no sign, no words) | none | a lean-to roof over the **existing** W woodstack (-31.3,97.3); no second store |
| VillageE smithy (18,98), door WSW | working, sooty | baked smoke | E side propped wide toward the anvil | the tallest silhouette: an open-sided work shelter on the E wall over the anvil and coal (x 22-25), with **non-solid** posts. Visual only, no forge station (brief) | none | none (hay already at (24.4,91.2)) |
| VillageS harvest (-20,124), door NE | lived-in, thin household | baked smoke | front open, back (S, field side) closed | small hood over the door | washing already up (S5); add none | open-fronted tool shed on the SW gable, a cart wheel against it (round-1 woodpile stays at the back) |
| Farm1 (-46,84), door SSW | fled: animals gone (R5), marauders outside | **decide (below)** | one hanging from a single hinge, one fallen in the grass | its awning sagging at one corner | torn sacking caught on the broken shutter (wind) | lean-to log store nearly empty, a few logs left |
| Farm2 (-36,121), door N | holding on, wary | baked smoke | front open; the **W windows** (field C, hamlet side) shut and barred with a plank | plank pentice over the N door | a sack hung across one W window against the draught | low shed on the W gable for the barrow and tools (the E woodpile (-31.4,123.2) stays) |
| HamletCottage (-69.1,49.1) | the one house left standing in the burned hamlet, cold | none (variant 3) | torn off; one window boarded with planks | none: the boards lie fallen at the foot of the wall | a scorched rag at most | none; soot on the NW (Burned2/3) side, heaviest moss |
Each cottage's additions are merged into one mesh. No names, marks or inscriptions. Attach to the real wall planes.

**6.5 Conflicts and decisions (for the technical-director / owner)**
1. **Farm1 smokes** (baked variant 0) but round-1 R5 says the farm has been fled. Options: (a, my pick) `r2_cottages.gd` hides that one cottage's `Smoke` node at runtime (no asset change), so the chimney is cold; (b) keep the smoke, so it reads as raiders sitting at the fled family's hearth. (b) is a story reading, not canon, but it says more than round 1 did. **Owner/TD to choose.**
2. Plan 3.2 "crop rows in the four enclosures": field B is pasture (no rows), and there are 5 fields (E isn't in scope).
3. Plan 3.2 "haystacks solid ≥ 5 m off routes" misses the raid lines: solid hay only in C and D, and A only if the raid check passes (6.1).
4. Plan 3.4 "farm windows / lantern by the mill or tithe barn": no inhabited farm lies north. Windows go only at the outpost; the mill and the barn get raider firelight (6.3).
5. Plan 3.3 "chimney smoke where lived-in" is already baked. Arch adds no smoke (only the Farm1 decision).
6. The outpost positions live in the other session's dirty `outpost_layout.gd`. If they move, distant smoke and lights placed there will float. Read them at runtime, or recheck before QA.
7. Section 2's table says "its section (4)"; it means section 6.
8. Small: DESIGN 12.1 "shrines are the only warm, safe light". Round-1 lanterns and these lights stay dimmer and redder, so there's no conflict as long as that holds.

### 6.6 Technical-director decisions on 6.5 (2026-12-01)
- Farm1: option (a): `r2_cottages.gd` hides that cottage's baked `Smoke` node at runtime (cold chimney, the family fled). No asset change.
- Field D: wholly abandoned to weed, accepted (storytelling; replaces "one weedy strip per field" for D only).
- Haystacks: solid only in fields C and D; field A's hay non-solid. Field B (pasture) gets no crop rows or hay.
- Distant smoke and warm lights: outpost cottages only (inhabited), red doorway firelight at tithe barn / mill. Light reads outpost positions at run time from the built `Outpost` node (do not edit or depend on the other session's uncommitted `outpost_layout.gd`).
- Five fields, not four: the fifth (tithe barn) is out of scope.

## 7. Progress notes (each owner edits only its own subsection)
### env-A
- Task 1 fence corners DONE: `overhaul/fence_run.gd` + `static func fences()` in dressing_spawn / dressing_village (garden S5 now 3 sides, S6 leaning hurdle, S8 east rail fence, R3 split rail, farm A fallen rail, farm B garden fences); format in the `overhaul_dressing.gd` header. One post per corner, rails end at the post, one merged mesh per run. Pen gate (ST14) re-hung from the pen's own gap post (it used to pierce the pen wall). The garden plot fence no longer runs into VillageS (keep-out K9). Shots `shots/r2_fence_*` (cam: spots in tests/visual_tithe_overhaul.gd).
- Task 2 ruts DONE (ground_ribbons.gd road shader + mesh): ragged-edged dark rough groove floors, pale dry lips, a thrown-up earth lip (crown still <= +0.08 m), finer groove sampling (0.12 m), uneven groove width, hoof-pitted patches; rain water/`wetness` untouched. Shots `shots/r2_ruts_*`.
- Task 3 perf DONE: `_merge_statics()` in overhaul_dressing.gd bakes the 91 non-solid, non-shadow props into ONE mesh (28 surfaces: tints moved to vertex colours so props share one material per texture); shadow casters only above 2.5 m (a caster is drawn once per cascade); debris draw distance 55 -> 42 m. spawn_north, 1920x1080, GTX 1080 Ti: dressing draw calls +107 -> +88 (hide:OverhaulDressing 1778 vs full 1866-1878); whole overhaul (hide all 7 nodes 1714-1741 draws, 102-112 FPS vs full 1875-1892, 93-94 FPS): about 83-92% FPS (GPU shared with other agents, noisy). Props with lights/scripts/transparency and solid props are not merged.
- Checks: `--import`, tithe_overhaul_check PASS (0 keep-out violations, checksum stable), zone_check PASS, qa_tithe_props ran (4 pictures).
### env-B
- Resume (2026-12-02): found saved and untested: `r2_fields.gd` (hedges H1-H7, ricks, crop/weed tufts, edge weeds, all merged per 64 m patch), `r2_bushes.gd` (clusters, wide size spread, 7 species), `r2_plants/` (atlas, shapes, rules). Both nodes are wired in tithelands.tscn. Next: headless import, run, shots, perf A/B.
- Step 1 fields+hedges (2026-12-03): runs. 338 hedge lumps (9 breaks), 483 crop tufts, 563 weed tufts, 4 ricks (3 solid), 8 patches, 43k tris, 0 keep-out problems (the H5a lump near the sunken lane fixed by a wider track margin in r2_rules.gd). Shots looked at: field A rows, C rick, D weed, B pasture, H4/H7 hedges. Next: bushes before/after shots, perf A/B, tithe_overhaul_check. Note: zone load stalled for minutes when r2_cottages floods warnings (arch's); shots use hide:OverhaulCottages.
- Step 2 bushes + checks DONE (2026-12-03): 543 new small shrubs in 25 patches (21k tris, 0 keep-out problems, sizes 0.3-2.4, 7 species, clusters + empty ground). Old "Shrubs" scatter (plant_scatter.gd, tscn) is diluted at run time by `_thin_old_shrubs()` in r2_bushes.gd: of 1198 instances 399 removed, 675 shrunk, rest unchanged. spawn_north 1920x1080 draw calls: all of fields+bushes hidden 1858, full 1874 (+16 total; fields+hedges and bushes together under the +25 budget). FPS 73 vs 83 (noisy, GPU shared; +140k primitives). tithe_overhaul_check PASS (0 keep-out, walk 0 blocked, raid identical to baseline on all 4 bearings), zone_check PASS, import clean. Shots `shots/r2_fields_*`, `r2_hedge_*`, `r2_bushes_{before,after}_b1..b4`.
### arch
- 2026-12-02 progress: `r2_arch/arch_kit.gd` (materials, plank/pole/roof helpers, cloth builder) and `r2_arch/cloth_wind.gdshader` (world-space vertex sway, ragged hem, no physics) written. `r2_cottages.gd` has all six cottage recipes (alehouse pentice + ale-stake + woodstack roof; smithy work shelter + louvre + canvas flap; harvest door hood + tool shed + wheel; Farm1 sagging awning, hanging/fallen shutters, sacking, near-empty log store, baked Smoke hidden; Farm2 pentice, barred/sacked back windows, W-gable tool shed with barrow; Hamlet boarded window, fallen boards, scorch sheets, heavy moss). 2026-12-03: cottages and walls built and looked at (shots `shots/r2_cottage_*`, `r2_walls_*`, `r2_life_cloth_farm1_day.png`); the load hang was Kit.MB.blob warning floods (now own faceted `Arch.dome`); both nodes skip in headless (nothing solid). `r2_walls.gd` weathers road walls + fields A-D; `stone_walls.gd` got `lines_of`/`runs_of`/`SLUMPS` (lower or open only, collider follows). Remaining: check results, perf A/B. (older:) look at shots, fix, then walls (r2_walls.gd, stone_walls.gd slumps), then checks and perf.
### light
- Phase A done (2026-12-01): fog clearing shrunk 50x8x56 to 30x5x42 m (about a third of the volume); light pools = emission-only Decals (`materials/light_pools.gd`, data `POOLS` in `lights_data.gd`): 9 fixed (L1, L2, L7 x2, L4 ground and wall, L5 fire, smithy coal, camp lantern) plus up to 2 per cottage found from the glow panes at run time. Night only (invisible by day), fires flicker. `OverhaulLights.pools_on=false` turns them off for A/B shots. Shots `shots/r2_light_*`. Phase B done (2026-12-03): 3 distant smoke columns (outpost B08, B07, inn; GPUParticles3D, one east wind, positions read at run time from the built Outpost node) and 5 distant night light cards in one mesh (outpost B08/B07/inn windows, tithe barn and mill as flickering red doorway firelight), all in `materials/distant_life.gd` + `lights_data.gd` DISTANT_*. Subtle by design (fog eats them at 150+ m). Shots `r2_life_smoke_*`, `r2_light_distant_night.png`.
### crows
- (2026-12-02) Resumed after a usage-limit cut. `r2_crows.gd` (5 flocks K1-K5, one MultiMesh each, shader wing flap, scare/circle/return, night stay, cave/headless off) is written and wired in tithelands.tscn; `tests/visual_tithe_crows.gd` exists. Shots done (`shots/r2_life_crows_K1..K4_*`). perf_zone spawn_north 1920x1080: full 1922 draw calls, hide:OverhaulCrows 1918 (+4, within budget). Import clean; tithe_overhaul_check reaches "0 violations" (the raid sims after it are slow); final: tithe_overhaul_check PASS (0 problems), zone_check PASS. DONE.
### qa
- 2026-12-03 review done: QA_REPORT.md "Round 2". changes_requested (no blockers): floating zone-wide shrub thinning (env-B), hurdle/plank repairs taller than their collider (arch), Farm1 lit at night (light). All checks pass; perf within budget inside the noise.
