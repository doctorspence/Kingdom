# Tithelands starting-area overhaul: where it stands (2026-12-01)

Brief: `BRIEF.md`. Audit and plan: `AUDIT.md`, `PLAN.md` (owner's answers at the end of section 8). QA: `QA_REPORT.md`. Builder notes: `HANDOFF_BUILDER.md`. Pictures: `shots/` (`before_*` = start, `fix_*` / `ground_*` / `ruts_*` / `qa_camp_*` = latest).

## Built
- **3D road ruts** (`levels/tithelands/overhaul/ground_ribbons.gd`): a visual road mesh over the existing road lines with a low crown, wandering wheel grooves and muddy shoulders tapering into the ground. In rain (global `wetness` from DayNight) water gathers in uneven pools in the grooves and puddles, then joins up; the mud darkens and shines. No collision (walking unchanged).
- **New shrine model** (`game/world/shrine.tscn`, mesh built by `tools/build_shrine.gd`): a weathered stone wayside shrine. Same respawn point, interaction, flame light and script at all 15 shrines and the Camp.
- **Grass and ground** (`game/world/grass_field.gd`, `levels/common/grass.gdshader`): patches of cropped turf, rank grass, straw-dry grass, worn earth along real wear lines; colour drift. No grass on the shrine paving or round shrines. Other zones unchanged (the Tithelands is the only one with `patchiness` set).
- **Dressing** (`overhaul_dressing.gd` + `dressing_spawn/village/camp.gd`, rules in `keep_out.gd`): shrine offerings, alehouse yard, smithy, laundry, garden, fallen fence, trough, woodpiles, carts, an empty pen, dead trees, ground decals; the Camp Hearth dressed as an occupied, recently attacked camp with a cold burned-out fire. No faction marks.
- **Lights and fog** (`overhaul_lights.gd`, `lights_data.gd`): lantern posts on the green and the road north, shrine candles, alehouse wall lantern and cooking fire, smithy coal glow, camp lean-to lantern and ember glow; none casts shadows, night lamps follow DayNight. A local fog clearing thins the haze over the green so the first view has depth.

## Checks (QA recheck, 2026-12-01)
PASS: `tithe_overhaul_check` (keep-out, walk sweeps, raid march identical to no-overhaul baseline), `zone_check`, `camp_check` (one timing fail under load, passed twice on rerun), `posts_check`, `death`, `realm_check`, `qa_tithe_audit`, 3-player net check.

## Known
- **Frame rate at the spawn:** about 83% of the no-overhaul figure (~97 FPS vs ~118 at 1920x1080 on the owner's PC), under the plan's 90% budget but well above the 60 FPS target. Accepted by the orchestrator under the owner's "keep going"; trimming is the next job (dressing near spawn, the 50x56 m fog clearing).
- Dry ruts are subtle from the gameplay camera; at night the ruts read as thin even lines. DT14 stone piles are pale.
- 8 of 16 raiders don't reach the Camp Hearth within 90 s; exactly the same without the overhaul (existing pathing, not caused by this work).
- Not hand-played: a real 2-player game in the Tithelands, the intro by eye, resting/respawning at the Crossroads Shrine.
- Not done from the plan: hedgerows and wall gaps; distant warm lights; camp smoke wisp.
- `HANDOFF.md`, `DESIGN_INBOX.md` and `AGENT_HANDOFFS.md` were not updated: another live session had uncommitted edits in them. Add a line there when they are free.

## Agents used
kingdom-technical-architect (Opus) as architect; kingdom-world-level (Sonnet) as environment builder, 3 runs (one cut off by the usage limit); kingdom-technical-artist (Sonnet) as lighting specialist; kingdom-qa-playtest (Opus) as QA reviewer. Each model set explicitly per launch.

## Round 2 (2026-12-03)
Owner asked for all six improvements plus fence corners and smaller, varied bushes. Plan and file owners: `ROUND2_PLAN.md`; QA: `QA_REPORT.md` "Round 2" (recheck: all checks pass incl. 3-player net check; perf at spawn_north within noise of no-overhaul).
- **Walls** (`r2_walls.gd`, `game/world/stone_walls.gd` `SLUMPS`): moss, ivy, dirt and weeds at the foot, spilled stones, hurdle and plank repairs (colliders match their tops), fallen runs opening fields C and D only.
- **Fields and hedges** (`r2_fields.gd`, `r2_plants/`): hedgerows H1-H7 with gate gaps; field A cropped, B pasture, C half worked, D gone to weed; four hay ricks.
- **Bushes** (`r2_bushes.gd`): 543 small varied shrubs in 25 clusters; the old big `Shrubs` thinned and shrunk at load inside the overhaul area only (instances compacted out).
- **Cottages** (`r2_cottages.gd`, `r2_arch/`): each of the six differs (pentices, ale-stake, smithy shelter, tool sheds, log stores, boarded/barred windows, foundation moss); Farm1 reads abandoned: cold chimney, dark windows (lamps kept, cull mask 0, so WindowLights isn't broken).
- **Life** (`r2_crows.gd`, `materials/distant_life.gd`, `r2_arch/cloth_wind.gdshader`): 5 local-only crow flocks that take off at 9 m and return; cloth swaying in wind; 3 distant smoke columns and 5 distant warm lights (subtle).
- **Light pools** (`materials/light_pools.gd`): night glows on ground and walls by windows and lanterns; still 0 shadowed overhaul lights.
- **Polish:** ruts read better from the gameplay camera; fences share one post per corner (`fence_run.gd`); dressing merged to fewer draw calls.
- **Not built:** carving uneven ground into the terrain: `tithelands_land.gd` still has the other session's uncommitted edits.
- **Merged with main (2026-12-09):** main had moved the towpath under the lantern near the bridge; that lantern and its light pool moved to (-10.5, 16.7). After the merge: `tithe_overhaul_check`, `zone_check`, `qa_tithe_r3` (cached load 12 s) and the 3-player net check pass. The first load after the merge rebuilds the caches (about 23 s once).
- **Nits left:** crows faint at night from a distance; distant smoke and lights are subtle in the fog; field C's gate is wider (4.75 m); RW2 extra piers. Not tested on two real PCs.
- **Agents launched (models set explicitly):** technical-director (opus, team lead), world-designer (opus, canon/placement review), environment-artist (sonnet, ruts/fences/perf; a second run for fields/hedges/bushes), architecture-artist (sonnet, cottages/walls/cloth), lighting-atmosphere-artist (sonnet, light pools, distant life, Farm1), creature-enemy-artist (sonnet, crows), qa-engineer (opus, review and recheck). The orchestrator made the final Farm1 lamp fix.

## Round 3 (2026-12-04 to 2026-12-09)
Owner: "keep improving detail and everything". Built in its own worktree (branch `claude/tithelands-r3`). Plan and file owners: `ROUND3_PLAN.md`; audit: `ROUND3_AUDIT.md`; QA: `QA_REPORT.md` "Round 3" and "Round 3 recheck" (approved).
- **Ground relief** (`r3_ground/relief.gd`, hooked through `tithelands_land.gd` `relief_apply`, `game/world/sculpted_terrain.gd`): gentle bumps (±0.3 m), 7 rain hollows, 2 stump mounds, baked into the height grid (0 draw calls). Exactly flat on roads, building pads, the spawn row, shrine, camp, enemy spawn markers and wall lines. `tithe_relief = false` turns it off.
- **Road** (`ground_ribbons.gd`, `r3_ground/r3_puddles.gd`): ruts broken up and brown, not black rails; earthen texture; damp shoulders; 7 rain pools in the hollows (global `wetness`). The road surface now sits on the highest ground within 0.5 m, which removed flat green patches of terrain poking through its edges.
- **Grass** (`game/world/grass_field.gd`, Tithelands only): clumps, cropped patches, no tall grass at the road edge or in the first view, a trampled camp.
- **Verges** (`r3_verges.gd`, `r3_plants/`): bracken, dock, nettle, foxglove, cow parsley and wildflowers along the road, wall feet and hedge gaps; tree roots and leaf litter. Cached after the first load.
- **Spawn view** (`dressing_r3_roadside.gd`, `dressing_spawn.gd`): two dark framing dead trees (no shadows), a tipped cart with a wheel off, sack and basket, fallen branches, wall-foot stone spills, a darker sunk cairn.
- **Smoke and lights** (`materials/distant_life.gd`, `overhaul_lights.gd`, `lights_data.gd`): thin leaning chimney smoke on 4 cottages, distant columns through the fog, a camp smoke wisp and stronger embers, one more lantern. Still 0 shadowed overhaul lights.
- **Cottages** (`r2_cottages.gd`, `r2_arch/arch_kit.gd`): ivy, moss on north roof slopes, patched and torn thatch on Farm1 and the hamlet cottage.
- **Crows** (`r2_crows.gd`): darker and a little larger at night.
- **Fixes:** round-2 shrub thinning works again (it missed shrubs loaded from the plant cache); round-1 dock and foxglove rows on the Tithe Road removed (the verges replace them).
- **Checks (QA recheck):** `tithe_overhaul_check`, `zone_check`, `qa_tithe_r2`, `qa_tithe_r3`, `qa_tithe_audit/props/walls`, camp/posts/death/realm/outpost/sleep checks and the 3-player net check all pass; 0 script errors. Raid march identical to the no-relief baseline.
- **Perf:** spawn_north 95.5 % and camp_hearth 99 % of no-overhaul FPS (budget 90 %). Load about 14 s; about 20 s once after the plant scripts change.
- **Merged with main (2026-12-09):** main had moved the towpath under the lantern near the bridge; that lantern and its light pool moved to (-10.5, 16.7). After the merge: `tithe_overhaul_check`, `zone_check`, `qa_tithe_r3` (cached load 12 s) and the 3-player net check pass. The first load after the merge rebuilds the caches (about 23 s once).
- **Nits left:** verges dock leaves a little dithered up close; the verges cache ignores the tree layout in `tithelands.tscn` (clear it by hand if the trees are re-scattered); pale road-edge strip and grass darkening in rain not built (needs the terrain shader); the great-oak stone piles live in `outpost_layout.gd`. Not tested on two real PCs.
- **Agents launched (models set explicitly):** technical-director (opus, team lead), world-designer (opus, audit), environment-artist ×3 (sonnet: env-A terrain/road, env-B grass/verges, env-C spawn dressing), lighting-atmosphere-artist (sonnet), architecture-artist (sonnet), creature-enemy-artist (sonnet, crows), qa-engineer (opus, review and recheck). The orchestrator found and fixed the road-edge patches.

## Round 4 (2026-12-10)
Plan: `ROUND4_PLAN.md`; canon audit: `ROUND4_AUDIT.md`; QA: `QA_REPORT.md` "Round 4" + "Recheck" (APPROVED).
- **Perched crows** (`overhaul/r4_crows.gd`, `r4_crows/crow_kit.gd`): 37 crows on fence posts, wall tops, dead trees, cart and wall feet; lift within 9 m, migrate or circle back; roost at night; off in the Gullet. Signals `took_off` / `landed` (group `ambient_crows`).
- **Small life** (`overhaul/r4_life.gd`): ground birds that flush at 6 m, brown hares that bolt at 10 m, moths at lanterns at night, flies at the camp yard and scorch, falling leaves.
- **Ambient sound** (`overhaul/r4_sounds.gd`, `assets/audio/ambience/r4/`, synthesised CC0): crickets and an owl at night, birdsong and a dawn chorus by day, leaf rustle, crow caws/wing flaps and bird/hare rustles on events. All on the Ambience bus, separate from Music (separate sliders, saved on change).
- **Ground/road** (env-D): feathered road rims, brown dry ruts (glossy only when wet), rain darkening of grass and earth, smaller spawn-view clumps.
- **Dressing** (env-C): path wear, mossy stone piles, camp linen, tinted carts, varied dead trees.
- **Lighting**: one warm window per cottage by day, alehouse lantern from dusk, a warm village fill, stronger camp embers, fog-tinted chimney smoke, faint dark far smoke.
- Perf: spawn_north 90.8 % mean, camp_hearth 92-96 % of no-overhaul. Net check 68/21 PASS.
- Known: the DT14 stone piles may be buried too deep to see; pale stone blocks by the oak bench at night (older dressing); sound quality needs an ear test; belt lantern brightness is an open owner question.
- Agents: technical-director (opus), world-designer (opus), creature-enemy-artist (sonnet), environment-artist x3 (sonnet), gameplay-programmer (sonnet), lighting-atmosphere-artist (sonnet), qa-engineer (opus).

## Round 5 (2026-12-12): the rest of zone 1
Plan `ROUND5_PLAN.md`, audit `ROUND5_AUDIT.md` (12 owner proposals, 3 doc contradictions), QA `QA_REPORT.md` "Round 5" (APPROVED). Shots `shots/round5_*`.
- **Mill and race**: wheel dips into the pit, tailrace to the river through a culvert, foam, raised sluice, millstones, mounting block, hoist sack.
- **Weir crossing**: ramps, stepping stones just under the water, guide posts with rope. Visual only (no collision, wading unchanged).
- **Props**: 19 new (farm, tools, table, nature groups of the props sheet), 42 placements at farmsteads A/B, burned hamlet, mill yard, ford camp, tithe barn, Mill Lane woodyard.
- **Vegetation**: fern/dock checkerboard fixed, plants by roads capped at 1.1 m, Watchtower Crag gate cleared, far trees end at 220 m (deep_woods GPU 9.7 -> 7.3 ms, 7-15 % fewer primitives everywhere).
- **Lighting and mist**: night lamps at the weir and broken bridge, mill doorway and ford ground glow (unshadowed), grey far smoke, five river mist banks; campfire smoke uses the wispy Gullet smoke; rubble fade off.
- Checks: import, tithe_overhaul_check (raid march identical), zone/realm/camp/posts, qa_tithe_r3/r4, new qa_tithe_r5 and qa_tithe_r5_race, 3-player net (21 PASS), Highcrown/Mire pixel compare: all pass. FPS same or better at all 17 spots.
- Known: blocky weir foam (water shader), pale river banks, no collision on stepping stones, race trench ~1 m from the lane (no kerb), mill sacks are solid, tall dark grass at the bridge bank at night, 4 outpost boulders overhang drops, Knight's Gap rampart, Witch Hunter plants not checked (plant_kit is shared).
- Agents: technical-director (opus, verified), world-designer, architecture-artist, environment-artist x2, lighting-atmosphere-artist, qa-engineer (models by their model: lines, not verified).

## Round 6 (2026-12-12/13): the owner's "yes do all of that"
Plan and file owners `ROUND6_PLAN.md`; QA `QA_REPORT.md` "Round 6" (**approved with nits**). Shots `shots/round6_*` (before: `round6_before_*`).
- **Weir crest is the crossing:** plank walk with collision and a hemp rope rail along the crest, plank ramps on both banks; stepping stones removed; no cloth on the guide posts. Raid marches unchanged.
- **Mill:** house 1.3x inside `mill()` (race, wheel and tailrace unscaled; node now (-104, 4.64)); footbridge over the tailrace and the miller's walkway to the sluice; collision kerb on the yard side; a `TailraceLadder` is the way out of the trench; foam shader hash fixed (no more white squares).
- **1.3x buildings:** tithe barn and watchtower in their bakes; cottages, burned cottages and the chapel per node in `tithelands.tscn` (pads x1.3; standing cottages lowered 0.04 m so the doorstep is 0.09 m). The Sallow Mire shares those models and is unchanged. `keep_out.gd` now respects node scale. TitheBarn spawn moved to (10.6,-46); about 25 props/lights moved out of the bigger footprints.
- **Raiders at work:** five task props (`props/task_*.tscn`, `enemy_post.gd` PROPS): marauders haul sacks and work the grindstone at the mill, and kneel in the burned hamlet's rubble; they still fight normally.
- **Hobb's lookout** rebuilt (ladder, rail, brush screen) and moved to the hollow's rim (-110, 18.5).
- **Ground:** a ramp into the Knights' yard at Knight's Gap; a glade and weathered slab stones at the barrow (meaning OPEN); darker river, crag, chapel and gap banks; four outpost boulders reseated; Mill Lane browner with cart ruts.
- **Season (late summer, dark):** spring plants thinned and dulled, harvest props grey-brown with rot, hay bales dulled; nothing brighter. Rain still works.
- **Lights and fog:** north bridge lamp (-6,-10) so two lamps frame the broken span; thinner-fog strips from the bridge toward the barn and the mill; three river mist rows thinned; mill door light and pools refitted. Softer belt lantern (`player.gd`: power 1.5, range 11).
- **Fixes:** non-solid mill sacks, Farm A wain/rick reseated, pale plaza blocks gone, bridge-bank tall grass capped.
- **Docs:** `WORLD_BIBLE.md` open questions (hamlet, bridge, Hobb's band, barrow), season in the zone docs, weir/Mill Shrine/1.3x lines corrected, `DESIGN_INBOX.md` entry and `CLAUDE_OUTBOX.md` answer.
- **Checks (QA, PC quiet):** import, tithe_overhaul (raids 0/4, 4/4, 1/4, 3/4), zone (one flaky fail, passed on rerun), posts, outpost, camp, realm, task_posts, qa_tithe_r5, qa_tithe_r5_race, new qa_tithe_r6 / r6_walk / r6_tasks, visual_mill walk, float_audit, other zones pixel-equal: pass. Perf: no spot slower beyond noise (barrow +12 %, spawn_north +6 %).
- **Known:** the mill wheel still can't be seen from the bridge (owner's call); the 3-player net surge check fails because of another session's uncommitted `enemy.gd` (passes on round 5's code): don't commit that `enemy.gd` with this round; a pale patch on the water at the crest's mill end (suspected); Witch Hunter plant close-ups not checked; Hobb's trophy pole by the lookout is an owner question.
- **Agents:** technical-director (opus), architecture-artist x3 (one stopped by the usage limit), ai-programmer, environment-artist x3 (terrain, veg, props), lighting-atmosphere-artist, gameplay-programmer, world-designer, qa-engineer (models per their `model:` lines, not verified).

## Round 7 (2026-12-25): the opening view
Owner: "wow and capture attention of player in first zone" and "see the castle in background better from starting area so that it can guide direction". Plan `ROUND7_PLAN.md`. Before/after: `shots/round7_after_start.jpg`.
- **The castle on the skyline** (`game/world/castle_skyline.gd`, `shaders/castle_skyline*`): a drawn-in-the-distance copy of the Highcrown stand-in that darkens whatever haze is behind it, so it fits day, dusk, night and rain by itself. 1.6x size from the start, shrinking to true size as you walk north and fading into the real castle at Knight's Gap. Lit windows, a faint glow behind. The five start points face 9 degrees further left so it is in the first view. A ridge still hides it around z -60 to -40.
- **Clearer near air by day** (`day_night.gd`, `CLEAR_*`): thinner fog and haze in the Tithelands only, day only, back to normal by Knight's Gap. The opening cinematic divides it out (`intro_look.gd`) and keeps its look. The skyline castle bows out 140 m earlier while the cinematic plays (`castle_skyline.gd` `stand_back`), or it would stand in the picture together with the real walls.
- **The shrine** (`tools/build_shrine.gd`, `shrine.tscn`, `shaders/shrine_flame.gdshader`): real stone blocks, slates and moss, and a living flame with coals and embers. All shrines and the Camp Hearth use it. Collision, light and respawn unchanged.
- **Far smoke** (`distant_life.gd`): pale, thin columns instead of dark smudges.
- **Road height** (`ground_ribbons.gd`): the road no longer floats on slopes and hides boots (average 12 cm above the ground, now 5 cm).
- **Dusk leaves** (`tree_species.gd`): tree leaves no longer turn silver under a low sun. The Witch Hunter zone shares these trees. `forest_scatter.gd` now rebuilds its saved woods when the tree scripts change (it kept the old materials before).
- **Known:** up close the character is nearly black at dusk (not changed: that is a lighting decision for the owner).
- **Checks:** `tithe_overhaul_check` (raids 0/4, 4/4, 1/4, 3/4, the same as with no overhaul), `zone_check`, `realm_check`, `camp_check`, `visual_intro real` and `skip`: pass. The 3-player net check ran with the expected results.
- **Perf** (`perf_zone`, 1920x1080, before and after, other copies of Godot running both times): GPU time within 0.1 ms of before at all 17 spots, or better (farms 4.9 -> 4.6 ms). FPS went up at 8 spots and down at 9, noise from the other copies (lane_late 81.5 -> 68.9 is the largest drop, GPU 5.1 ms both times; worth a look on a quiet PC).

## Round 7b (2026-12-25): the ground up close
Owner: "Yes improve ground up close next" and "Especially do filler grass, look how other games would do it". Before/after: `shots/round7_ground_before_after.jpg`.
- **Filler grass** (`game/world/turf_field.gd`, `shaders/turf.gdshader`): a carpet of short blades (up to 680 on a square metre; doubled from 340 on 26 Dec, see below) round the camera, out to 50 m, between the tall tufts of `grass_field.gd`. Done the way big open-world games do it: blades grow in clumps, take the colour of the ground under them and are dark at the root; further off there are fewer, wider blades that shrink away one by one, so nothing pops. It sways with the same wind as the tall grass and bends round the 8 nearest bodies.
- **It reads the terrain's own grid** (`shaders/turf_ground.gdshaderinc`), so it stands exactly where the ground is painted green: not on roads, cobbles, shrines, indoors, on ploughed land or in the river. Trodden yards get a few thin, dry patches. If the sums in `terrain_pbr.gdshader` for the ground mix change, change `ground_mix` there too.
- **Fallen leaves and small stones** use the same system (`fallen_leaves.gdshader`, `small_stones.gdshader`): leaves where the terrain has leaf litter and under the ancient oaks, stones on roads, tracks and bare soil. Looks only, you walk over them.
- **Taller tufts** have more and thinner blades (`fine_blades` on the Tithelands' `Grass` node only; the Witch Hunter zone keeps its own).
- **The Tithe Road** (`ground_ribbons.gd`): brown earth instead of even mauve, stones trodden into the surface, and two wheel tracks that never quite break off, so they lead the eye to the castle. They stay damp in dry weather and hold small puddles. Mill Lane gets fainter stones only. Two painted moss patches that lay across the ruts are gone (`dressing_spawn.gd`).
- **Testing:** nothing of it is built headless. Run one windowed game at a time for `visual_intro`: two at once fight over the network port and the second fails its first line.
- **Checks:** `zone_check`, `realm_check`, `camp_check`, `tithe_overhaul_check` (raids 0/4, 4/4, 1/4, 3/4, as before), `visual_intro real` and `skip`: pass. Looked at by day, dusk, night and in rain, and at the Highcrown border (nothing grows past this zone's edge).
- **Perf** (`perf_zone`, 1920x1080, 17 spots, two other copies of Godot running): the graphics card takes 1.1 ms longer a frame on average, 2.0 ms at worst (camp hearth). Switched on and off in the same run: 1.0 ms a frame in the deep woods (94 FPS), nothing measurable at the quarry (100 FPS).
- **Twice as thick (2026-12-26).** The owner chose it from pictures of no filler grass, 340 and 680 blades on a square metre: `shots/filler_grass_thickness.jpg` (brightened; the game is darker). It is one number, `blades` in `turf_field.gd`. Cost on a quiet PC: 0.8 to 1.2 ms a frame more at six views in the south of the zone. Re-measured with several other copies of the game running: about +1 ms in the deep woods and at the start; the camp hearth and the meadow were too noisy to give a number. Worth a full `perf_zone` run on a quiet PC.

## Castle without lights (2026-12-26)
Owner: "there is glowing lights above the castle, these need to be removed. i want to see the castle in the distance but no lights or un natural, you can put fire torches on outside of the castle walls". Before/after: `shots/castle_day_before_after.jpg`, `shots/castle_night_before_after.jpg`. This replaces "Lit windows, a faint glow behind" in Round 7.
- **Gone:** the glowing beacons on the towers and the spire, all lit windows, and most of the bright patch behind the keep (`GLOW_*` in `castle_skyline.gd`).
- **New:** ten small torches on the outer walls (`highcrown_art.gd` `wall_torches`, `shaders/castle_skyline_torch.gdshader`), low on the gate, the curtain and the mid towers, with a little firelight on the stone. They burn from dusk to dawn; by day the castle has no light at all.
- **Checks:** `zone_check`, `realm_check`: pass. Looked at in the open world by day, dusk and night from the start and from the Outpost road.
