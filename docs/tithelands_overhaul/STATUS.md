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
- **Nits left:** crows faint at night from a distance; distant smoke and lights are subtle in the fog; field C's gate is wider (4.75 m); RW2 extra piers. Not tested on two real PCs.
- **Agents launched (models set explicitly):** technical-director (opus, team lead), world-designer (opus, canon/placement review), environment-artist (sonnet, ruts/fences/perf; a second run for fields/hedges/bushes), architecture-artist (sonnet, cottages/walls/cloth), lighting-atmosphere-artist (sonnet, light pools, distant life, Farm1), creature-enemy-artist (sonnet, crows), qa-engineer (opus, review and recheck). The orchestrator made the final Farm1 lamp fix.
