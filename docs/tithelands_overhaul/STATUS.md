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
