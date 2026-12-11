# Tithelands overhaul, round 3: visual audit (world-designer, 2026-12-04)

Fresh look from the gameplay camera after round 2 (commit 2683e68). Nothing changed in the game. Coordinates are zone metres (x east, z south, north = -z). Every reason below is age, weather, neglect or people fleeing; no new canon, no marks, names, inscriptions or graves. Every placement still goes through `KeepOut.check` (`levels/tithelands/overhaul/keep_out.gd`); where I give a point, KeepOut has the last word.

## The before pair (match these for the after shots)
```
Godot --path <worktree> --resolution 1600x900 --script res://tests/run.gd -- visual_tithe_overhaul <label> time:day,night only:spawn_first
```
`spawn_first` = third-person camera at (-2.8, 120.4) looking at (-2.8, 100.0), pitch 6 (default), day = 0.30, night = 0.85, no rain. Files: `shots/r3_before_spawn_north_day.png`, `shots/r3_before_spawn_north_night.png`. Equivalent explicit form: `at:spawn_first,-2.8,120.4,-2.8,100.0`.

Other shots in `shots/r3_audit_*.png`: spawn rain and dusk, road mid, road from 6 m up, road verge, great-oak base, alehouse wall, VillageS smoke, camp close, road north rain at night.

## Ranked gaps (biggest visible impact first)

1. **Ground off the road is flat** (`r3_audit_road_high_day`, `r3_audit_verge_day`, before pair). The road has its crown and 0.22 m ditch, but the green, the verges and the field edges are one flat sheet; no hollows, no bumps. Fix (terrain, `levels/tithelands/tithelands_land.gd`): low noise relief (±0.15-0.35 m, 6-12 m wavelength) inside the overhaul area, masked to 0 on roads + shoulders, building pads, the spawn row, the shrine paving (-9,116) r 6, enemy spawn markers r 5, the camp rings. Named hollows that will hold rain: green (8,110) r 4 and (-15,112) r 3; Tithe Road verge (7,88), (-7,74), (8,64); Mill Lane (-40,104); by the trough and the alehouse yard edge (-30,103). Bumps: old tree-stump mounds on the green (10,116), (-16,106). In this worktree `tithelands_land.gd` shows no local changes; the technical-director must still check the main checkout before anyone edits it (round 2 was blocked on it).
2. **Ruts now read as two black rails** (`r3_audit_road_high_day`, `r3_audit_verge_day`, before pair). Round 2 overshot: they are continuous, parallel, equal width and near-black all the way from the green to the fog, like a track bed. Fix (`overhaul/ground_ribbons.gd`): depth and width that change along the road, breaks every 8-20 m where grass or gravel fills the groove, ruts that drift apart and merge, a fainter third track, colour a wet dark brown rather than black; keep them strongest on the green and the first 30 m north, fainter beyond z 90.
3. **Road surface pattern looks like paving and repeats** (`r3_audit_verge_day`, `r3_audit_road_mid_day`, `tto_r3c_green_low_day.png` in the user shots folder). The pale/dark blotches and crack lines read as flagstones or camouflage and tile visibly at 10-30 m. Fix (road material in `ground_ribbons.gd`, terrain road layer): lower blotch contrast, larger scale, a gravel/small-stone speckle in the crown, grass tongues creeping onto the edges.
4. **Grass is one plant, evenly spaced** (`r3_audit_road_mid_day`, `r3_audit_camp_close_day`, `r3_audit_alewall_day`). The same spiky tuft at the same spacing everywhere; waist-high walls of it along the road and at the camp. Fix (`game/world/grass_field.gd`, `levels/common/grass.gdshader` patchiness): stronger clump/empty mask (bare patches 2-5 m), shorter cropped turf on the green and yards, and swap some tufts for the round-1 plants (bracken, dock, nettle, foxglove) in clusters along the Tithe Road verges z 56-98, both sides, 6.5-11 m off the centre line.
5. **Spawn view has no mid-ground on its axis by day** (`r3_before_spawn_north_day`). Left the oak and shrine (the shrine half cut by the frame edge), right a cottage; the centre is empty fog with floating lights. At night it works (moon and the outpost silhouette over the road, `r3_before_spawn_north_night`). Fix by placement, outside the intro corridor (x -3..+3): a pair of tall, dark, readable trees framing the road at ~35-45 m, west (-8,82) and east (9,78); an abandoned cart with a broken wheel tipped on the east verge at (7.5,90) (people fleeing south to the village); one more lantern post on the road at about z 88 so the eye runs up the road. Files: `overhaul/dressing_spawn.gd` or `dressing_village.gd`, `lights_data.gd`.
6. **Chimney smoke is round balls** (`r3_audit_villageS_smoke_day`; also alehouse). 3-4 separate grey spheres above each chimney. Fix (`BuildingKit.smoke` style, owner the lighting-atmosphere-artist; it's a shared kit, so Tithelands-only override or ask first): more, smaller, stretched particles that fade and lean with the wind.
7. **Roadside debris missing** (`r3_audit_road_high_day`, `r3_audit_road_mid_day`). No fallen branches, no stones spilled off walls, no cart on the Tithe Road z 56-98. Fix (dressing, non-solid): fallen branches under roadside trees at (8,74) and (-7.5,93); stones from the road wall foot at (-6,138), (6,146); the cart in item 5; a dropped sack and basket near it.
8. **Pale cube stones at the great oak** (`r3_audit_oakbase_day`). The DT14 stone piles read as white ice blocks. Fix (`dressing_spawn.gd`): darker, warmer, mossy material, sunk 30%, fewer and more irregular.
9. **Tree bases: no roots, no visible leaf litter** (`r3_audit_oakbase_day`). The great oak (-10,103) ends in a smooth cone; the leaf_litter decals there don't show. Fix: a root-flare mesh (4-6 roots) at the great oak and the roadside oaks; leaf-litter decals browner, larger, higher contrast.
10. **Cottages are clean** (`r3_audit_alewall_day`, `r3_audit_villageS_smoke_day`). No ivy on any wall, no foundation moss (switched off after the round-2 bug, QA issue 9), every thatch crisp and new. Fix (`overhaul/r2_cottages.gd`): fix and re-enable the foundation moss; ivy on the alehouse W gable, Farm2 W wall, HamletCottage NW; roof moss patches on the north slopes; a sagging ridge and a darker patched section on Farm1 (-46,84) and HamletCottage (-69.1,49.1) (neglect), fresher thatch only on the alehouse.
11. **Rain wets only the ruts** (`r3_audit_spawn_north_rain`, `r3_audit_road_north_rain_night`). The ruts fill and the shrine paving shines, but the grass edges and low ground don't darken and there are no puddles off the road. Fix: puddle decals tied to `wetness` in the item-1 hollows; darker damp band 1-2 m along the road shoulders.
12. **The camp is hard to read on approach** (`r3_audit_camp_close_day`, dusk `tto_r3dusk_camp_approach_dusk`). Tall grass and canopy hide the shelters; the ember glow is faint. Fix: trampled short grass and worn paths inside r 16 of (40,128) (outside every camp ring KeepOut protects), one thin smoke wisp from the cold fire (see decisions).

## Checked from the candidate list
- **Ground still flat:** yes (item 1). The road crown and ditch exist; nothing else.
- **Dry ruts subtle:** no longer; now too strong (item 2).
- **Distant smoke:** not visible in any shot (fog eats it). **Distant lights:** visible, and also **by day** as bright points in the fog (`r3_before_spawn_north_day`, road_north day). If they are the outpost's own windows, fine; if they are the round-2 distant lights, they should fade by day.
- **Crows:** visible by day (top right of `r3_audit_road_high_day`); none seen at night.
- **Brief items still thin:** debris (7), ferns/foxglove/nettles off the spawn (4), ivy (10), roots and litter (9), damp ground (11), broken-wheel cart (5, 7), camp smoke wisp (12), roof weathering (10).
- **Texture repetition:** the road (3) and grass (4) yes; the dry-stone walls in field D also repeat one slab course (`tto_r3b_fieldD_day`), lower priority.

## New things noticed
- Test spots in `tests/visual_tithe_overhaul.gd` that no longer work: `alehouse` (-12,104) puts the camera inside the great oak's trunk; `hamlet` (-58,82) looks into a fence close up. Suggested replacements: alehouse `-15,92,-24,96`; hamlet `-52,62,-72,58` (`tto_r3b_hamletE_day` reads well).
- The `Old Wenna` name label shows at the right edge of the spawn view (HUD hidden but the world label isn't); harmless, but it will be in the after shots too.
- FPS during these shots was 22-90 (other sessions running on the PC); not a measurement.

## Decisions for the owner / technical-director
1. **Terrain relief (item 1)** needs `tithelands_land.gd`. Confirm nobody else is editing it before it starts.
2. **Camp smoke wisp:** round 1 made the camp fire cold and burned out. A thin wisp says "put out hours ago"; no wisp says "days ago". Both fit "recently attacked"; pick one.
3. **Smoke shape (item 6)** lives in the shared building kit; a change affects every zone unless done as a Tithelands-only override.

Every idea above is `idea, not decided yet` until the technical-director assigns it.
