# Tithelands overhaul, round 4: visual audit (world-designer, 2026-12-10)

*world-designer (Opus 5.5). Item D2 of `ROUND4_PLAN.md`. A fresh look from the gameplay camera (third-person, player height, pitch 6) after round 3, with the round-4 builders working in parallel. Nothing in the game was changed. Coordinates are zone metres (x east, z south, north = -z). Every fix below is `idea, not decided yet` until the technical-director assigns it; KeepOut (`overhaul/keep_out.gd`) has the last word on any placement.*

## How the shots were taken
```
Godot --resolution 1600x900 --path <worktree> --script res://tests/run.gd -- visual_tithe_overhaul r4aud time:day,dusk,night only:spawn_first,road_north,road_mid,green_oak,alehouse,villageS,smithy,camp_approach,camp_close
Godot ... visual_tithe_overhaul r4audrain rain time:day,night only:spawn_first,road_north,green_oak,camp_approach
```
Copied to `shots/r4_audit_*.png`: `spawn_first_{day,dusk,night,rain}`, `road_north_{day,night,rain_night}`, `road_mid_day`, `green_oak_day`, `alehouse_{day,night}`, `villageS_{day,night}`, `camp_approach_{day,night}`, `camp_close_{day,dusk}`.

**Limits of these shots (read before judging):**
- The test's `rain` flag sets `wet_ground = 1` and `rain_amount = 0`: wet ground, no falling rain, and at night a clear sky with moon and stars (`r4_audit_road_north_rain_night`). The test tool cannot show real rain. That is a tool limit, not a game bug (see note N2).
- At `alehouse` and `camp_close` the camera ended up facing the player's front (the player model turns toward the camera). The scene behind is still readable.
- FPS 17-45 during the shots: several other Godot sessions were running. Not a measurement.
- The second run (rain) printed `Parse Error: Identifier "CrowKit" not declared` and `Failed to load script res://levels/tithelands/overhaul/r2_crows.gd`. The crows owner was in the middle of the shared-helper refactor; the round-2 crows were missing from the rain shots. QA should confirm it parses once the crows item lands (and that a fresh `--import` was run after the new `class_name`).
- A third run with extra spots (road centre, camp from the west, green looking west) hung and produced no files; see note N3.

## Ranked weaknesses (biggest hurt from the gameplay camera first)

### 1. Night is brighter and warmer near the player than the day is (the belt lantern washes everything)
- **What:** within about 15 m of the player at night, the grass turns bright yellow-green, plaster walls flat cream, the dirt salmon-orange, and the player model is lit like a stage (`r4_audit_alehouse_night`, `r4_audit_villageS_night`, `r4_audit_camp_approach_night`, `r4_audit_spawn_first_night` foreground, `r4_audit_road_north_night` lower left). The warm windows, lantern posts and light pools that rounds 1-3 built as focal points can't compete: the whole foreground is the brightest thing in the frame. Compare the same spots by day (`r4_audit_alehouse_day`, `r4_audit_villageS_day`): near-black silhouettes. The day/night brightness is inverted in the village.
- **Cause:** the player's belt lantern (`game/player/player.gd`, `_make_lantern`: range 15 m, energy up to 2.2 x 1.6, colour (1, 0.68, 0.38)) on top of `NIGHT_EXPOSURE` 1.6 in `game/world/day_night.gd`.
- **Fix:** shorten and soften the lantern in the open Tithelands: range 15 -> about 8-9 m, energy x0.6, colour a little less orange (1.0, 0.78, 0.55), so it lights the player's feet and the next few metres, and the lit windows, lanterns and moonlight carry the rest. Keep the full lantern underground (the `cave` term). Do not lower the night exposure without the owner (the moonlit night look is owner-approved).
- **Where:** everywhere the player stands at night; check at spawn_first, villageS, alehouse.
- **Owner/file:** `game/player/player.gd` (lantern lines only). Not in the round-4 owner table: the TD would have to route it to `lighting-atmosphere-artist`. It affects every zone, so either gate it by zone or test Highcrown, the Mire and the Gullet too.
- **Effort:** small (two numbers), but needs before/after shots in all zones.
- **Restrictions:** readability first: the player must still see the ground and enemies within a few metres at night. Not gameplay. **Owner decision** (night look approved 2026-11-28; the lantern is visible to other players).

### 2. The village by day reads as black silhouettes
- **What:** at day 0.30 the cottages, the alehouse and the player are near-black shapes against grey fog (`r4_audit_alehouse_day`, `r4_audit_villageS_day`, `r4_audit_camp_close_day`). Timber framing, ivy, roof moss and the round-2/3 cottage detail are invisible by day and only show at night under the belt lantern.
- **Fix (no global brightness, per the BRIEF):** give the occupied cottages a faint warm window glow by day too (20-30 % of the night value: a hearth inside on a dark overcast morning), light the alehouse door lantern from dusk rather than night, and add a weak, shadowless warm fill only over the green and the alehouse yard (one big low-energy light, or the round-1 fog clearing's ambient lift tuned up). Farm1 stays dark (abandoned).
- **Where:** alehouse yard (-24, 96), VillageS (-20, 124), the green (0, 110).
- **Owner/file:** `overhaul/overhaul_lights.gd` + `overhaul/lights_data.gd` (round-1/3 lighting, read-only this round; route to `lighting-atmosphere-artist`). `WindowLights` loops its lamps every frame: change their energy curve, never free them.
- **Effort:** small-medium.
- **Restrictions:** none (lights only, no shadows added). Do together with item 1 so the two meet in the middle.

### 3. Distant smoke columns glow as white blobs through the fog; near chimney smoke is too bright
- **What:** by day the far smoke columns show as bright, soft white puffs sitting on the treeline, brighter than anything around them (`r4_audit_road_mid_day` two puffs centre-left, `r4_audit_road_north_day` centre-left, `r4_audit_green_oak_day` right edge). They read as ghost lights or explosions, not smoke. Near chimney smoke is clean white wisps against a dark sky (`r4_audit_villageS_day`, `r4_audit_alehouse_day`).
- **Cause:** `materials/distant_life.gd` `smoke_column()`: unshaded, `disable_fog = true`, albedo (0.42, 0.43, 0.46), alpha ramp to 0.9. With fog off they are lighter than the fogged background they sit in.
- **Fix:** let fog act on the far columns (`disable_fog = false`) and raise their alpha a bit so they still show as darker grey bands; or keep fog off but tint them toward the current fog colour with distance and cap alpha at 0.5. Near chimney smoke: grey 0.30 instead of light grey, alpha x0.7, so it reads as thin peat/wood smoke, not steam.
- **Where:** the column emitters in `distant_life.gd` (positions there), chimney smoke on the four cottages.
- **Owner/file:** `overhaul/materials/distant_life.gd` (lighting, read-only this round; route to `lighting-atmosphere-artist`).
- **Effort:** small.
- **Restrictions:** none.

### 4. The spawn's lower third is an empty, even sheet of bare earth
- **What:** the first view (`r4_audit_spawn_first_day`, `_dusk`, `_rain`) has the shrine, oak and cottage framing well, but the bottom third of the screen is one flat pinkish-grey dirt texture with identical grass tufts at even spacing. No worn paths, no stones, no change in tone. Same on the green (`r4_audit_green_oak_day`).
- **Fix:** ground-only, nothing that blocks: darker trodden paths from the spawn row to the shrine paving (-9, 116), to the road, and to the cottage door east; cropped-turf patches creeping in from the edges (2-5 m, irregular) so earth and grass alternate; a few half-sunk stones and a dry puddle hollow off the axis; tuft spacing broken into clumps and gaps.
- **Where:** a ring of r 4-14 m around (-2.8, 120.4), but only flat decals and short grass inside the intro corridor (x -3..+1, z 103..121) and on the spawn row.
- **Owner/file:** grass clumping: `game/world/grass_field.gd` (env-D, gated); path and stone decals: `overhaul/dressing_spawn.gd` (read-only this round, route); ground tone: `overhaul/ground_ribbons.gd` if the plaza is ribbon (env-D).
- **Effort:** medium.
- **Restrictions:** spawn row and intro corridor: flat decals only; no collision.

### 5. Dry ruts and puddles show as near-black oil stains
- **What:** two dark, sharp-edged blotches on the dry road just north of the spawn (`r4_audit_spawn_first_day`, centre right, about (0..3, 106..112)), and similar dark smears up the Tithe Road. On dry ground they read like spilled tar.
- **Cause:** `ground_ribbons.gd` mixes rut colour toward (0.04, 0.045, 0.05) regardless of wetness (shader line ~70), plus the round-3 pool hollows.
- **Fix:** dry state: a damp dark-brown (about 0.12, 0.09, 0.07) with soft edges; go dark and glossy only as `wetness` rises.
- **Where:** the Tithe Road from the green (0, 110) to z 50.
- **Owner/file:** `overhaul/ground_ribbons.gd` (env-D this round, fits with D1); `r3_ground/r3_puddles.gd` if the blotches are the pools (read-only, route).
- **Effort:** small.
- **Restrictions:** none (visual mesh, no collision).

### 6. Road edge: a raised smooth slab with a hard rim and a speckled fringe
- **What:** where the verge drops away, the road surface stands above it as a smooth, featureless slab with a sharp edge (`r4_audit_road_north_day` and `_night` lower left, camera at (6, 92)); at the camp turn-off the road's edge has a dithered speckle fringe like scattered sand (`r4_audit_camp_approach_day`, `_night`, at about (24, 120)).
- **Likely cause:** round 3 put the road surface on the highest ground within 0.5 m, which lifts it above a lower shoulder; the edge alpha uses dither.
- **Fix:** feather the ribbon edge into the terrain over about 1 m (blend, not dither), and on shoulders lower than the crown let the ribbon follow the terrain down rather than bridge over it. Fold into D1's pale-edge fix.
- **Where:** Tithe Road shoulders z 50-100; camp turn-off (24, 120).
- **Owner/file:** `overhaul/ground_ribbons.gd` (env-D).
- **Effort:** small-medium.
- **Restrictions:** walking is unchanged (no collision on the ribbon). Don't let the old green-patch problem (terrain poking through) come back: check `tithe_overhaul_check`.

### 7. The Camp Hearth still doesn't read as a camp from the approach
- **What:** from the road (`r4_audit_camp_approach_day`, `_night`) you see the camp shrine and two bare posts; nothing says "people lived here". Close up (`r4_audit_camp_close_day`, `_dusk`) it is one flat brown lean-to, a smooth blobby boulder, and crates that read pure white. The ember glow is faint by day.
- **Fix:** something with a silhouette between the road and the shelter: a drying line with two hanging cloths between the existing bare posts (about (34, 124)), a second small collapsed shelter frame; a trampled path of short grass from the road (24, 120) to (36, 126); embers a little stronger at dusk; tone the white crates and the boulder darker and dirtier (material tint only). The flies and crows from items A/B will help here.
- **Where:** the band between the road and the camp rings, outside every ring KeepOut protects (store crates r 4.5, palisade r 10, watchfires r 14 around (40, 128)).
- **Owner/file:** `overhaul/dressing_camp.gd` (read-only this round, route), embers `overhaul/lights_data.gd` (lighting). **Never** replace or swap the `props/crate|barrel|campfire|log_seat` scenes (enemies seek them by file name): a material tint only, or leave the crates.
- **Effort:** medium.
- **Restrictions:** no change to raid spawns, triggers, rings; no faction marks on cloth.

### 8. Rain wets only the ruts and the shrine paving
- **What:** with `wet_ground = 1` the shrine paving shines, but the bare plaza, the verges and the grass stay dry-looking (`r4_audit_spawn_first_rain` vs `r4_audit_spawn_first_day`).
- **Fix:** this is D1's "grass/ground darken in rain"; re-shoot these two spots once D1 lands. Also darken the bare earth (item 4) with wetness, not just the grass.
- **Owner/file:** env-D (`terrain_pbr.gdshader` gated, `grass.gdshader` gated).
- **Effort:** already assigned.
- **Restrictions:** gate rule (shared materials).

### 9. Pale, unlit-looking props by the tipped cart and at the camp
- **What:** a white bucket/barrel shape and pale crates read as bright white plastic by the dead tree and the tipped cart east of the road (`r4_audit_road_north_day`, `_night`, right side, about (10..14, 83..87)); the camp crates likewise (item 7).
- **Fix:** darker, dirtier albedo (weathered wood/grey-brown), or swap for a darker variant from the outpost kit.
- **Owner/file:** `overhaul/dressing_r3_roadside.gd` (read-only this round, route to `environment-artist`).
- **Effort:** small.
- **Restrictions:** none.

### 10. Repeated tree shapes on the green
- **What:** three bare dead trees east of the green have nearly the same shape and lean (`r4_audit_green_oak_day`, right, about (8..16, 96..104)); in the same shot the great oak's canopy shows the same stamped leaf-card rosette over and over.
- **Fix:** vary the dead trees (model a/b/c, yaw, scale 0.8-1.2, one snapped at half height); the canopy is shared tree art outside the overhaul: flag only. Perched crows from item A on these trees will break them up further.
- **Owner/file:** dead trees: `overhaul/dressing_spawn.gd` / round-2 dead-tree placement (read-only this round, route); canopy: out of scope.
- **Effort:** small (dead trees); large (canopy, not this round).
- **Restrictions:** don't move them into the intro corridor or block the first view.

## Making it feel alive (for the builders of A, B, C)
- Item A's crows are most valuable on the three dead trees of item 10, the tipped cart and the field walls seen from spawn_first; one small group visible in the first view (west of the corridor) would do more than ten out of sight.
- At night the life almost disappears; moths at the lanterns of the green (lights_data positions) and crickets are the right answer. Keep moths off the shrine candles (see canon check).
- The flies (B) over the camp's cold hearth help item 7.

## Canon check of items A-C
Status labels from `WORLD_BIBLE.md`. The Tithelands is **ESTABLISHED** as "a grounded, bleak medieval landscape of roads, settlements, woodland, mud, rain and faction pressure" (section 3). No animal species is named anywhere in the bible, so ordinary countryside animals add texture, not lore.

| Item | Verdict | Notes |
|---|---|---|
| Carrion crows | **Fine** | Already in the game since round 2. Don't put them on the shrine paving or the shrine itself: who built the shrines and why is **OPEN** (bible section 4), and birds gathering at or avoiding a shrine would suggest an answer. The plan already says "none on shrine paving". Don't cluster them over one spot in a way that suggests a body (that would imply a new event). |
| Small songbirds (sparrow, finch, wren) | **Fine** | Ordinary hedge birds. |
| Moths | **Fine** | Round lanterns and lit windows only, **not** the shrine candles or the shrine flame: pale things circling a shrine read as soul imagery, and the death/shrine mythology is **OPEN**. |
| Flies | **Fine** | Over the cold hearth, food scraps, the midden or trough. Avoid a dense swarm over one spot on open ground (implies a corpse, i.e. a new event). |
| Rabbits | **Fine, one nit** | Historically, in 12th-13th century England rabbits ("coneys") were newly brought in and mostly kept in managed warrens; the wild animal of the open fields was the brown hare. KINGDOM is an original world in an English style, not England, so rabbits are acceptable. `idea, not decided yet`: one of the field animals could be a hare (bigger, longer legs, lone, bolts in a zigzag) for a more grounded feel. |
| Crickets | **Fine** | Field and bush crickets of summer. The season isn't stated anywhere; the plants built in round 3 (foxglove, cow parsley, full leaf) say early-to-mid summer, which crickets and a dawn chorus fit. |
| Birdsong, dawn chorus | **Fine** | Fits the same summer. |
| Falling leaves (B) | **Fine if sparse** | Full green canopies say summer. Keep falling leaves few, brown-green and wind-driven (a summer gust), not an autumn fall. |
| Wind in trees, crow caws, wing flaps, small-bird flutter | **Fine** | |

**Dog barks: confirm the skip.** No dogs are established in the Tithelands village. A stronger reason: the Tithelands has **hound** enemies (`spawn_hound_pack` in `tithelands.tscn`, `game/enemies/hound.tscn`; war dogs in `LOOT_PLAN.md`). A random ambient bark would sound like an enemy cue, which breaks the BRIEF's "readability first" for sound. The thinning, "increasingly abandoned" village also argues against it.

**Church bell: confirm the skip.** The south-ridge chapel is a ruin (`WORLD_BIBLE.md` section 10, the as-built description; `tithelands_land.gd` "ruined chapel"); nobody would ring it. A bell from Highcrown instead would be worse: bells are a Highcrown motif in the design docs (the Lower Town "bells", the **Bell-ringer** enemy that rings the ward bell, Bellfoot Shrine in `ZONES_DESIGN.md`), and Highcrown's history is **OPEN** in the bible ("detailed history open"). A bell in zone 1 would hint at that story or at an alarm mechanic before the owner decides it.

**Other canon risks seen:** none in the built scene. No faction marks, inscriptions or graves in any shot. The camp's cloth (item 7) must stay plain (no Dark Ages or White Knights colours/marks). `idea, not decided yet`: an owl call at night would suit an English countryside night and has no lore weight; owner's call.

## Notes for the TD
- **N1.** Items 1-3, 7, 9 and 10 are in files that are read-only this round; they need routing (mostly `lighting-atmosphere-artist` and `environment-artist`). Items 5, 6 and 8 fit env-D's D1 files. Item 4 is split.
- **N2.** `tests/visual_tithe_overhaul.gd` (TD-owned) can't show real rain: `rain` sets `rain_amount = 0` and the night sky stays clear. A `rainfall` option setting `rain_amount = 1` and `DayNight.raining = true` would let QA judge rain.
- **N3. Terrain rebuild loop (blocking, found mid-round).** Two later shot runs hung and wrote no shots. The log of the second shows `SculptedTerrain: loaded 365x365` more than 1,500 times in a row, then `Failed to create underlying Jolt Physics body ... Maximum number of bodies is currently set to 10240` from `game/world/water_stream.gd:39` <- `sculpted_terrain.gd:727 _rebuild`. The terrain is rebuilding itself endlessly and each rebuild adds water-stream areas. The only new change on that path is env-D's work in progress in `levels/tithelands/tithelands_land.gd` (`setup()` now calls `_tithe_ground_material()`, which sets the terrain's `material`; setting it most likely triggers `_rebuild()`, which calls `setup()` again). Not confirmed by me (not my file); env-D and QA should check before anything is merged. My first two runs, earlier, loaded normally.
- **N4.** The `Old Wenna` world label still shows at the right edge of every spawn shot (HUD hidden in the test, the label isn't).

## Decisions for the owner
1. **Belt lantern at night (item 1):** shorten and soften it so the village lights lead at night? It changes the approved night look a little and every zone.
2. **Hare or rabbit** in the fields (canon check): `idea, not decided yet`.
3. **Owl at night:** `idea, not decided yet`.
