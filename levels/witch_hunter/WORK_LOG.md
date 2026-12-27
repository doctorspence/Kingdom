# Witch-Hunter Zone work log

Owner, 2026-12-09: "keep testing and improving, dont have to ask me for anything but log what u do".
Newest entries at the bottom. Nothing here is committed unless an entry says so.

## 2026-12-09
- Buildings: 46 code-built buildings in all 10 areas (BUILDINGS_PLAN.md; buildings_*.gd,
  witch_hunter_buildings.gd, witch_hunter_bld.gd), made by the role agents (world-designer,
  4 architecture-artists, lighting-atmosphere-artist, qa-engineer).
- Sky: overcast Van Helsing sky with moving cloud layers (witch_hunter_sky.gdshader).
- Weather: witch_hunter_weather.gd, rain on/off by itself (F9 by hand), night/dusk/day (F10).
  Fix: it now uses the environment actually in use (the scene holds a second, unused one).
  Fix: ground haze used square quads; now soft round. Rain drops close to the lens fade out.
- QA B1: six settlement buildings were switched off in buildings_settlement.gd; switched on.
- QA B2: tools/build_witch_hunter.gd saved Nature's generated trees/props into witch_hunter.tscn,
  so everything loaded twice (two braziers at the abbey gate). Tool fixed, scene rebuilt
  (24 MB -> 14 KB). Load 10.9 s -> 7.7 s. Backup of the old scene in the session scratchpad.
- Far mountains: were a fixed bright blue; now tinted from the sky colour per time of day.
- Tests: walk check 15 roads, 2 known stuck points at the south map edge (unchanged).
  tests/weather_witch_hunter.gd added (6 spots x 5 looks = 30 shots).
- Discord: sender name is now "Kingdom Game Dev"; message ids logged to
  KINGDOM-AI-BRIDGE\data\discord-sent.log. All old "Claude" posts reposted under the new name.
- QA look fixes (building agent): longhouse door glow through thatch, stable roof (moss lump
  removed, shingles), abbey nave rafters now rest on wall tops, tree off the lychgate roof,
  refectory doorway open, grass skips all building footprints (witch_hunter_zone.gd no_grass list),
  south gate stone buttresses and parapet, lit chapel porch, stable lantern, leaded diamond-pane
  windows, ridge stair turret raised above the hoarding, turf bothy roof, T7 stair rebuilt,
  abbey gate lantern and fence moved, 5 tree/prop overlaps with walls fixed.
- Checked: walk test 15 roads, 2 known stuck points; weather shots re-rendered; load 7.7-8.0 s,
  157-348 fps. Posted 17 fix shots and 30 weather shots to Discord.
- Round 2 (building agent), shots in out\shots\round2\ (before\, fix_*.png):
  - Campfire orbs: the round orbs were sparks blown up by the camera's depth-of-field blur,
    plus big round smoke discs. Sparks and old smoke removed; flames are now short narrow
    tongues; new thin lit smoke wisps drift with the wind (witch_hunter_dressing.gd _wisps).
  - Drowned Mire boardwalk: open timber stair with rails from the east end of the boardwalk up
    the 6 m bank (buildings_frontier.gd _mire_steps); last plank and a post removed, torch moved
    to 55.2, 204.6. Walked onto and off the boardwalk with no stops.
  - Hollow cave 2 (243.6, 117): turned from yaw 138 to 20, so it opens SSW onto dry ground and
    the torch instead of NW onto the pool.
  - Blackwood: 4 moonlit clearings by the path (284,222 / 293,246 / 307,262 / 258,215): no trees,
    a cold spot light through a thin mist column (witch_hunter_nature.gd MOON_GAPS). Random tree
    sequence kept, so nothing else moved.
  - Cemetery Hill: no dark bracken/bramble there (tussock and thistle, paler tint); the
    Cemetery plant cluster now nettle/fern/tussock.
  - New test tests/offroad_witch_hunter.gd: 16 off-road lines through every area plus the
    boardwalk. No falls through the ground. 19 stops, all at visible things (trees, barrels,
    a campfire, a house wall) or real steep slopes (48-60 deg); no invisible walls found.
  - Walk test: 15 roads, 2 known stuck points. Load 7.4-7.7 s; 131-244 fps (Blackwood lowest).
- Round 2 checked by me: walk test 15 roads, 2 known stuck points. Posted 12 round-2 shots to Discord. Blackwood is still very dark away from the new clearings; the mire stair is partly hidden by a willow.

## 2026-12-10
- Owner: "check everywhere for bugs including visual bugs and also improve everything".
  Round 3 sweep (whole-map grid, code, gameplay, performance) running in the building agent.
- Bug: the rain key F9 is also the game's debug "travel to next zone" key (game_session.gd), so
  it could warp you out of the test map. Rain is now F8; F10 still steps night/dusk/day.
- Rain now stops (and sounds muffled) when the camera is inside a building footprint;
  checked inside the inn (rain off, -12 dB) and on the road outside (rain back).
- Rain and wind sounds added to the weather (assets/audio/ambience Dark_Rainy_Night, wind_loop).
- Heavy rain now brings a far lightning flash every 18-45 s (light only, no thunder sound).
- New tests/sweep_witch_hunter.gd: 81 grid spots (40 m, eye height, 4 headings) and every building (3 sides + doorway) as 2x2 sheets in round3\grid and round3\bld.
- Buildings now record sites, walk-through doorways and overlapping wall holes (witch_hunter_buildings.gd sites/doorways/hole_overlaps).
- offroad test: walks in and out of every recorded doorway (OFFROAD_ONLY=doors).
- Sweep before fixes: load 9.3-13.1 s; worst views 47-55 fps looking N over Blackwood/abbey (300_180, 300_260, 260_260, 300_220, 260_220, 180_340 S, 180_260 N) and 340_020 E 50 fps.
- Runtime: no SCRIPT ERROR or warnings from our files in the sweep runs (only the usual 1 ObjectDB leak at exit).
- Landscape-owned (not edited, for the landscape worker): backdrop mountain ring floats with a gap under it and is unfogged/flat black; untextured grey plane past the W edge near (0,260); dark skirt surface near (20,245); stretched rock/cliff textures on steep faces; south exit cliff skirt with stretched road; cobble road drapes into the river at the bridge (150,62) and over a rock edge (258,75); lake specular sparkles.
- Lighting: Blackwood floor at night (nature.gd _add_wood_floor): 49 pale ground-mist FogVolume boxes (one shared FogMaterial, 22 m grid fitted to the ground), 21 weak no-shadow moon-dapple spots along the path and in the wood (fade out past 45 m), 140 clusters of small cold fungus caps (MultiMesh), 6 cold wisps. Cost measured A/B in the same run: 2-8% fps.
- Lighting: moon shafts, gap mist, mist, fungus and wood wisps now follow the weather (nature.gd _follow_weather): dusk half, day shafts 12% / mist 45% / no glow; rain dims shafts 60%. Shots round3\fix_blackwood_*, fix_weather_*.
- Perf finding (planting code, not lighting): Nature has 2481 MultiMeshInstance3D nodes for 7155 instances (2063 hold <=3 instances, 281 distinct meshes, 901 cast shadows); hiding them takes 300_180N from ~100 to ~285 fps and 884 -> 217 draws.
- Env art: mire willow moved off the boardwalk stair (57,201 -> 47.5,198.5). Shot round3\mood_fix_mire_stair.
- Env art: lime grass was the PlantKit tussock (yellow-green texture + yellow backlight). All styled foliage copies now get a faint cold backlight (nature.gd _styled); ground and dressing plants use a blue-heavy tint (0.36,0.48,1.0); scanned ferns/shrubs/nettles SCAN (0.46,0.55,1.5); foxglove and mushroom tints toned down. Shots fix_grass_palette, fix_rock_moss, fix_fern_ridge.
- Env art: willow strands re-coloured blue-teal (kit _strands), outer limbs now droop and taper to twigs so no straight dark beam pokes out (kit willow). Shots fix_willow_mire, fix_hollow_willow, fix_marshwatch_landing.
- Env art: bracken (ground and dressing) squashed to 60% height so the fronds no longer float at chest height (300_300 W, 020_180). Shot fix_bracken.
- Env art: kit moss was near-black (0.075,0.13,0.085): the black rock faces (060_340, 180_140) and black patches on the graveyard path were moss caps/patches. Moss now (0.15,0.22,0.22). Shots fix_rock_moss, fix_graveyard_path.
- Env art: Cemetery yard: dressing bramble inside the yard is grown as tussock (same random draws). Settlement: hay moved into the paddock clear of the oak trunk, hay and trough tinted down (no yellow blocks / near-white trough); the 5 bare banner poles (scene has no banner) are now lantern posts (random draw kept). Shots fix_settlement_hay, fix_lamp_post.
- Env art: Marshwatch spike palisade moved 1.8 m west, clear of the storehouse sill. Candles added at the abbey knight (204.5,253.7) and Old Keep knight (297.8,317.6). Near-camera foliage dither band shortened to 0.45-1.1 m. Shots fix_palisade, fix_abbey_knight, fix_fir_stipple.
- Env art, not mine (reported): the town-square "boulder" at (100,182) is the terrain; the "hay bale" at the Marshwatch Storehouse door is its mossy stone steps (buildings_frontier.gd); pale disc at (24,220) is a puddle of the water plane; the remaining far fir stipple is ALPHA_HASH in game/world/generated_tree.gd.
- Arch: Watchtower door void box replaced by an open plank leaf + dim lantern inside (frontier). Shots round3\mood_fix_wt_door, fix_wt_inside, fix_wt_wide.
- Arch: Longhouse lifted onto a ~3 m stone plinth over its uphill side, front footing + daub door now a walkable hole, long steps down (frontier). Shots fix_longhouse, fix_longhouse_up.
- Arch: Marshwatch Watch Hut door walkable (pane void -> open), landing moved in front of the door with posts, stair lands on it (frontier). Shot fix_watch_hut.
- Arch: Marshwatch Storehouse front steps now thin dark treads (the 2 fat mossy blocks read as a hay bale) (frontier).
- Arch: East End south transept + Cloister east range walls split into lifts so lower door/upper lancet holes no longer overlap; Gatehouse arrow slits at 1.5/11.5 removed; west-front upper lancets narrowed (abbey). Shots fix_east_door, fix_cloister_range.
- Arch: Nave fallen rafters no longer form a black X (stub on the wall top + piece lying on the floor), weathered grey "door" timber; rubble smaller and sunk (abbey). Shot fix_nave2.
- Arch: Chapter House floor at the highest ground (no seam/sunk slab), steps out of the entrance, floating moss slabs removed; Monastery Cloister south wall stopped short of the chapter-house arch (its last piece blocked it) (gothic). Shot fix_chapter.
- Arch: Cemetery Chapel tower split into 3 lifts (slit/slit/belfry holes no longer overlap) (gothic). Shot fix_chapel_tower.
- Arch: Hunters Hall holes split per storey, real porch floor + longer steps, back door stoop, second porch lantern (settlement). Shots fix_hall_front, fix_hall_back.
- Arch: H9 people's door head raised to 2.25 m with the leaf hung open; byre door closed with plank leaf + collision, void box removed (settlement). Shots fix_h9, fix_h9_side.
- Arch: H6 landing full width with rail, upper door leaf moved out of the wall, undercroft door moved to the east wall (settlement). Shot fix_h6_side.
- Arch: closed doors (H1, H3, H5, H7, H8, Granary) have the leaf flush in the hole + collision instead of a black void behind; H3 chimney now rises from the floor (was hanging in the attic) (settlement). Shots fix_h7_door, fix_granary2.
- Arch: lantern/window glow toned to warm amber (glow, glow_dim, glass_amber; leaded albedo x0.35); new "door" material (cool-tinted plank) used by b.door so leaves read under moonlight; building "moss" now textured thatch tinted green, not a flat teal slab (witch_hunter_buildings.gd, witch_hunter_bld.gd).
- Bug: building step ramps steeper than 45 deg stopped the player (no step-up); b.steps ramp collider now capped at 38 deg (starts further out).
- Bug: 0.1-0.6 m lips at doors (abbey floor "0.2 m step", sills, cloister walks) stopped the player; buildings now add invisible 22 deg ramps over every lip within 3 m of each walk-through doorway once physics is live (_door_ramps). Doorway test 37 doors: 16 -> 11 stops (abbey nave, east end, cloister, chapel fixed).
- New tests/landmarks_witch_hunter.gd: Page Up through all 12 landmarks (0 bad), Page Down back, M map opens (round3\map.png).
- Door ramps only on real lips (not on sloped roads: they had made a new stuck point on the abbey gate road).
- Tree kept off the Hunters Hall back door (110, 200).
- Retest after all round 3 fixes: walk 15 roads, 2 known stuck (180,1)/(180,3); off-road 16 lines 19 stops 0 falls; doorways 37, 5 stops (watchtower and watch hut raised doors start on the ground = test artefact, south exit map edge x2, Chapter House middle arch still catches; its side arches walk in).
- Landmarks 12/12 ok, M map ok. Grid sweep after: load 8.3 s, slowest view 103 fps (was 47).
- Checked round 3 myself: walk test 15 roads, 2 known stuck points.
- Horizon (my files): the far mountains floated over an empty grey void past the map edge.
  Added dark moorland under the whole map (FarMoor plane at -1.5 m, hidden under the terrain
  inside the map), dropped the mountain bases to -160 m and let fog reach them, and darkened
  the sky below the horizon. Edge views west/south-west now read as hazy ranges on moorland.
- Posted 18 round-3 shots to Discord.
- Left for later: road drapes into the river at the bridge (150,62) and over a rock at (258,75)
  and the south-exit cliff skirt stretches the road (tools/build_witch_hunter.gd road painting);
  stretched rock textures on steep faces; town-square terrain hump (100,182); puddle disc (24,220);
  lake sparkle and white waterfall cards (shared shaders outside the zone); Chapter House middle arch.

## 2026-12-11 — way in
- Main menu (character select): new button 'Test: Enter Witch-Hunter World' under the World panel (debug runs only) opens witch_hunter_walk.tscn. The landscape-only button is now labelled 'Test: Bare Landscape'.
- New launcher Play-WitchHunter.cmd in the project root opens the game straight into the world. Checked: menu screenshot, launcher starts the world.

## 2026-12-17 — round 3 leftovers (owner: "fix the round 3 leftovers")
Branch `claude/witch-hunter-r4`. Before/after shots were taken from the same spots (mood test one-off views).
- Roads (tools/build_witch_hunter.gd `_paint`): road paint now fades out on banks steeper than 26-34 deg
  and below the water line. The cobble no longer runs down the gorge walls under the Hollow bridge
  (150,55) or down the bank by the monastery road (258,75); those faces now show rock.
- South exit skirt: Terrain3D's four regions reach 4 vertices past the map's low edges and 3 past the high
  edges, and that strip sat at height 0, so every edge was a cliff with the road stretched down it. The
  import is now the map plus that border filled with the edge heights (sinking 0.25 m a step) and painted
  like the edge, roads carried straight out. Still 4 regions. The gate doorway test no longer falls off the map.
- Stretched rock: the terrain material's `projection_enabled` is on (Terrain3D's own option): faces
  steeper than 45 deg take their texture from the side. Waterfall cliffs and the gorge read as rock now.
  Faces of 33-45 deg still stretch a little (the plugin's fixed threshold).
- Town-square hump (100,182): the bank between the square (10.5 m) and the Hunters Hall terrace (13.5 m)
  is now one even grass slope, y 176-186, x 84-128 feathered (new tools/witch_hunter_ground_fixes.gd,
  1152 heights in source/witch_hunter_height_m.f32). Rerunning make_heightmap.py on F: would undo it:
  run the fixes tool again, then `build_witch_hunter.gd -- ground`.
- New `-- ground` mode for tools/build_witch_hunter.gd: rebuilds only levels/witch_hunter/terrain3d and
  the material, keeps the scene and textures.
- Water (zone copies, the shared water.tres / water.gdshader / cave_waterfall.gdshader are untouched):
  witch_hunter_water.tres + .gdshader (rougher 0.24, specular 0.32, darker cool sheen): no moon sparkle
  field, the mire pools (24,220) read as dark water instead of pale discs. witch_hunter_falls.gdshader:
  streaks fade to grey-blue foam (0.5,0.57,0.7) instead of white, 85% alpha.
- Chapter House middle arch: the Monastery Cloister's south wall runs along the arch's centre line and
  its end stood 1.5 m in front of it. Wall now ends at local x 4.5 (map 305.25), 4 m short of the door.
- Checks: doorways 37, 4 stops (was 5; the rest are the raised-door test artefacts and the south map
  edge); off-road 16 lines, 19 stops, 0 falls (same as before); walk 15 roads, the 2 known stuck points
  at the south map edge (180,1)/(180,3) = walking into the map's edge wall, unchanged; landmarks 12/12 ok,
  map opens. Load ~10 s, all shot views 170-240 fps.
- Not done: puddle disc is still a disc shape (only its colour changed); some far grazing-angle water
  still pale; 33-45 deg slopes still slightly streaky.

## 2026-12-20 — Blackthorn Vale round 1: joined to the game (owner: "travel east out of that zone to enter west side")
Owner's decisions are in `ENEMIES_AND_LORE_PLAN.md` section 8 and `WORLD_BIBLE.md` (Blackthorn Vale).
- **A real zone:** `vale.tscn` / `.gd` (extends the test walk's script) is `Net.ZONES["witch_hunter"]`,
  its own map with a loading screen (Terrain3D ground, so it is not in the open world). Saved like any zone,
  friends can join (player and enemy spawners), map name "Blackthorn Vale". Enemies fight at the Mire's
  hardest skill (`enemy.gd _skill`). F9 test key cycles to it after the Mire. The debug button's test walk
  (`witch_hunter_walk.tscn`) is unchanged: nothing saved, whole map shown, Page Up/Down jumps.
- **The way in:** the Mire's new east track (`sallow_mire_land.gd` ROADS) leaves the cutters' track at (112, 14),
  passes south of the raiders' war camp and climbs out through a cut in the east rim (the rim is 40% as high
  within 5 m of the track, back to full by 14 m; steepest metre 8 deg) to the exit box `Exits/ToBlackthornVale`
  at (188, 2). Back: `Arrivals/from_witch_hunter` at (175-180, 2), facing west. Both also in
  `tools/make_zone_scenes.gd`.
- **In the Vale:** a new west track (layout.json road 15, a path) from the west edge (0, 133) to the Marshwatch
  path at (53, 108), clear of the willow, wrecked boat and the stilt hut; ground repainted with
  `build_witch_hunter.gd -- ground` (only the south-west region changed). Arrival at map (6-11, 130-135)
  facing east; the way back is `Exits/ToSallowMire` at (2.2, 133).
- **Four shrines** (ids are saved, never change; listed in `source/layout.json` "shrines", so the tree planting
  keeps 5 m clear of them): West Track `wh_west_track` (23.1, 132.8, 14 m in from the arrival), Town Road
  `wh_town_road` (81.1, 118, on the road below the town), Blackwood Edge `wh_blackwood_edge` (264.7, 219, where
  the path enters the wood), Abbey Road `wh_abbey_road` (204.1, 222.8, at the foot of the Abbey hill: the last
  stretch to the gatehouse is a steep zig-zag with no flat ground beside it). Each stands 4.5 m off its road on
  ground under 8 deg. First tries stood in the Blackwood path and on the Abbey bank; moved after the pictures.
- Side effect: the new track and the shrine gaps change which random tree lands where north of y 108 (the
  planting is seeded, same density, different spots).
- Zone levels 15-20 come with the enemies (round 2): today's enemies have no per-zone level, only the skill.
- Checks: new `tests/vale_travel_check.gd` (Mire east track walked by a body: steepest metre 8 deg, 0 stuck;
  exit, arrival, shrines on the ground, map, way back into the open world, fast travel from the Mire to a Vale
  shrine) passes; new two-copy `tests/net_vale_check.gd` (a friend joins the host in the Vale, the party goes back
  to the Mire together) passes; `zone_travel_check` and the two-copy `net_travel_check` pass; walk 16 roads,
  4 stuck = the 2 known south-edge points plus the same artefact at the new track's west end (1-3, 133: the
  test walks into the map's edge wall). `tests/f9_travel_check.gd` is out of date (it still expects the Mire as
  its own map) and times out, before and after this change. Pictures: `tests/visual_vale_way_in.gd`.

## 2026-12-23: enemies round 2, the hunters (owner: "Start round 2")
- **Witch-Hunter** (`enemy_wh_hunter`, level 16, 380 health, sword and shield, the Zealot's moves, hardest blow 55) and **Hunter
  Crossbowman** (`enemy_wh_crossbowman`, level 16, 270 health, bolt 35). White Knights faction. Made by
  `tools/make_zone_enemies.gd -- vale` (writes only the Vale's files). Loot: the Knights' gear at item level 13-18.
- **Look:** `witch_hunter_model.gd` puts a long torn cloak and a tall wide hat (`witch_hunter_gear.gd`, baked by
  `tools/build_witch_hunter_gear.gd`, 1,800 triangles) over the White Knight, and darkens his kit and shield. The hat and cloak
  don't drop: there are no such items yet.
- **Posts** (`POSTS` in `vale.gd`, 12 of them): gate 2 hunters and 1 crossbowman on the wall; Marshwatch 3 and 2 on
  the hut's gallery; town 6-8 (road guards, pyre, Hall, a walking pair) and 2 crossbowmen (one on a house stair). 16-18 in all.
  From his post nobody can see the arrival or a shrine. Resting brings them back. Far-off ones sleep (EnemySleep).
- **Checks:** new `vale_hunters_check` (posts, height, line of sight, shooting, a fight, rest, patrol) PASS; `net_vale_check` now also
  checks that a friend sees all the hunters, PASS; `vale_travel_check`, `zone_travel_check`, `enemy_check`, `posts_check`,
  `enemy_loot_check` PASS. `combat_check` failed 3 combo-timing lines with three tests running at once and passed alone.
  3-player `run_net_check.ps1`: 21 pass lines, none failed.
- **Pictures:** `visual_vale_hunters` (posts in the valley, 96-144 FPS, 117 average in a town fight) and `visual_witch_hunter_look`.
- `KINGDOM_TEST_PORT` gives a check its own port, so several can run side by side (never 31415).
- Not done: a playtest by hand at level 15+ (the numbers are a first guess); pictures for the game wiki.

## 2026-12-25: the witch hunters redone
Owner: "we need to redo these characters", "they are wearing a helm and hat, pick one"; chose the leather-coat hunter and sent two
reference pictures (used for mood only; the designs are our own).
- **Two outfits from code** in `assets/characters/witch_hunter/`: `WH_hat.scn` (Witch-Hunter, 23,000 triangles) and `WH_helm.scn`
  (Hunter Crossbowman, 21,400), plus `WH_buckler.scn` and `WH_crossbow.scn`. `hunter_outfits.gd` has the shapes, `hunter_mesh.gd` the
  mesh builder (colour per part, arms-hanging parts, dirt and shadow), `hunter_paint.gd` the leather, cloth and steel textures,
  `hunter_model.gd` the character.
- Rebuild: `tools/build_hunters.gd` (`-- paint`, then `--import`, then `-- materials`, then `-- hat`, `-- helm`, `-- buckler`, `-- crossbow`).
  Enemy scenes: `tools/make_zone_enemies.gd -- vale`. Pictures: `visual_witch_hunter_look`.
- The round 2 hat and cloak over the White Knight (`witch_hunter_gear.gd`, `witch_hunter_model.gd`, `WH_hunter_gear.scn`, its tool) are removed.
- **Loot** follows the clothes: leather body and boots; the hunter leather gloves, steel sword, iron buckler; the crossbowman steel
  gauntlets and bolts. No hat, helm, capelet or cloak items exist yet.
- **Checks:** `vale_hunters_check`, `net_vale_check` (a friend sees hats on hunters, helms on crossbowmen), `enemy_check`, `enemy_loot_check`,
  `posts_check`, `vale_travel_check`, `zone_travel_check`, `combat_check` and the 3-player `run_net_check.ps1` PASS. 112-144 FPS at the
  posts, 129 average in a town fight (round 2: 117). Not playtested by hand.

## 2026-12-25: enemies round 3, the coven and the chapter's other men
- **New enemies** (`tools/make_zone_enemies.gd -- vale`, levels 16-18): Pyre-keeper, Bell-ringer, Hound Handler, Chapter Hound; Mire
  Witch, Drowned, Mire Hound, Bog Brute. The coven's four call each other (`call_family` "coven"), never the hunters.
- **Look:** two new outfits, `WH_keeper.scn` (12,900 triangles) and `WH_handler.scn` (15,700, the Bell-ringer wears it too): hooded, no
  hat. The coven keeps the Sallow Mire's models.
- **Posts** (15 more in `POSTS`, about 43 enemies in all): Drowned lie in the Mire's pools and rise when you are within 7 m; 2-3 witches at a new
  fire on the far bank; the Bog Brute is there 12% of the time (`"chance"` in a post makes a rare). Blackwood: witches in the
  stone circle and one moonlit clearing, two hound packs. The Hollow: 3 hounds. The deepest clearing (307, 262) is kept for the Coven Mother.
- **Checks:** `vale_hunters_check` (also: the Drowned lie still, a witch casts), `net_vale_check` (a friend sees the coven),
  `enemy_check`, `enemy_loot_check`, `posts_check`, `vale_travel_check`, `zone_travel_check`, `combat_check`, 3-player `run_net_check.ps1` PASS.
- **Frame rate:** 78-144 FPS at the posts. Town fight 57-92 average with the new men, 89-110 without, while another project copy was
  running its own tests; to be measured again on a quiet computer. Not playtested by hand.

## 2026-12-25: enemies round 4, the rares and the empty areas
- **New enemies:** Coven Mother (level 19, 2,200 health, boss bar, witchfire slam, two Mire Hounds at half health; no kill flag, she comes back
  when you rest), The Inquisitor (18, 1,500), Templar Champion (18, 1,800), Chapter Acolyte (17), Dark Ages Raider (16).
- **Look:** `WH_mother.scn` (20,000 triangles), `WH_inquisitor.scn` (15,900), `WH_scholar.scn` (14,200, the acolytes). The plan kept the
  Inquisitor's old model; it looked out of place beside the new hunters, so he got a robe in their style.
- **Posts** (15 more, about 68 enemies in all): Coven Mother (307, 262) by her own fire; Inquisitor and Templar 12% each; Old Keep 3 acolytes
  and 2 hunters; Cemetery Hill 2 diggers and a Pyre-keeper; ridge camp 4 hunters and a crossbowman on the platform; watchtower
  crossbowman, handler, 2 hounds; monastery 2-3 raiders; Abbey gate 2 and yard 2 hunters.
- **Not built:** the Executioner (the owner has eight concept looks to pick from).
- **Checks:** `vale_hunters_check` (now also the Coven Mother's fight), `net_vale_check`, `enemy_check`, `enemy_loot_check`, `posts_check`,
  `vale_travel_check`, `zone_travel_check`, `combat_check`, 3-player `run_net_check.ps1` PASS. One earlier run on a very busy computer had the
  hunter fight fail once; the same order then passed three times in a row. Not playtested by hand.

## 2026-12-25: enemies round 5, the Witchfinder
- **The boss** (`enemy_wh_witchfinder`, level 20, 5,600 health, +80% per extra player): `WH_finder.scn` (19,500 triangles). Moves: three-hit
  combo, bash, overhead, torch sweep (burning ground), a lunge from 4-7.5 m, blackthorn stakes from 6-24 m; at half health two
  Witch-Hunters come and he adds a pyre slam. `EnemyData.far_attacks` (new, off for everyone else) lets him use the long moves on the way in.
- **The arena:** the whole Abbey church (`ARENA`, `ARENA_GATES` in `vale.gd`): a BossRoom and four FogGates, in the west,
  cloister, aisle and transept doors. A flood fill of the walkable floor found no fifth way in. A death pile waits outside the west door.
- **The sealed undercroft** (`sealed_undercroft.gd`, map 229.4, 273): chained oak leaves; opens for good on `vale_witchfinder_killed`.
  The stair ends in the dark: the dungeon isn't built, and what lies below stays OPEN. He returns when you rest, like the other bosses.
- **Checks:** `vale_hunters_check` (now the whole boss fight), `net_vale_check`, `enemy_check`, `enemy_loot_check`, `posts_check`,
  `vale_travel_check`, `zone_travel_check`, `combat_check`, 3-player `run_net_check.ps1` PASS. Damage and health are a first guess: not
  playtested by hand, and the boss fight itself was not tested with a friend.

## 2026-12-25: round 6, lore to find, and the night
- **Six things to find** (`vale_lore.gd`): the town board (100.8, 171), two cages by the Hall (102.8, 188), four unmarked graves (176, 231), the
  hermit's note (194, 108), the ledger in the round keep (320.4, 325.8), the filled steps in the cloister (302.9, 105.3). Interact opens
  a panel, again or walking off closes it, each player sees only their own. The villagers can't be freed. Texts are PROPOSED lore.
- **The Last Brother** (`enemy_vale_brother`, level 18, 2,000 health, slow and heavy): `WH_brother.scn` and `WH_clapper.scn`. Only at night
  (`SpawnPoint.night_only`). The bell (`bell_toll.res`, made by `tools/make_bell_toll.gd`) tolls every 26-48 s while he walks.
- **Night:** `vale.gd` passes the valley's time to `DayNight.night`. Enemies' sight is NOT halved here as in the other zones.
  `EnemyData.night_damage_mult` is 1.15 for Mire Witches and Drowned. The valley had no clock yet (see the next entry).
- **Not built:** the signature rares (section 6 of the plan) wait for the loot "pouch" decision.
- **Checks:** `vale_hunters_check` (now the lore and the night too), `net_vale_check`, `enemy_check`, `enemy_loot_check`, `posts_check`,
  `vale_travel_check`, `zone_travel_check`, `combat_check`, 3-player `run_net_check.ps1` PASS (`combat_check` failed once on a busy computer, a player combo, then passed 4 of 4). Not playtested by hand.

## 2026-12-25: mostly night (owner's decision)
- Owner: "mostly night", the day "just sunrise and sunset", "mostly dark and cloudy so it never really light out or showing sunlight".
- `witch_hunter_weather.gd` now runs a 48-minute clock: about 8 minutes of sunrise, 8 of sunset, 32 of night. The old bright "day" and "dusk"
  looks are gone. No sun or moon smear shows by day. The host runs the clock; friends get it every 10 s.
- `DayNight.night` goes down to 0.25, never 0. At sunrise and sunset the Last Brother and his bell are gone, torches are down, camps get up.
- `game_session.gd` saves this clock like the other zones' (same 0..1 number), and keeps their rain. Fixed: saving in the valley used to
  write no time at all, which reset the other zones to morning.
- **Checks:** `vale_hunters_check` (now the clock and the save), `net_vale_check` (a friend sees the same sunset), `save_check`, `realm_check`, `zone_check`,
  `enemy_check`, `combat_check`, both travel checks and the 3-player net check PASS. Pictures: `docs/witch_hunter/night_sunrise_sunset.jpg`.

## 2026-12-26: the Witchfinder's Hat; no hidden rare finds (owner's decision)
- Owner, on rare drops that enemies don't visibly carry: "No, only what they carry." The "pouch" idea is dropped.
- The hat he wears is now an item (`item_witchfinders_hat`, Legendary, level 18), worn by both player bodies, with its own icon. Certain on
  the first kill in a world (saves from before this count as not yet found), then 1 in 50. In a party the usual Need/Greed roll decides who gets it.
- Model `WH_finder_hat.scn` (`tools/build_hunters.gd -- finder_hat`), picture `tests/visual_finder_hat.gd`.
- Checks: `enemy_loot_check`, `vale_hunters_check finder`, `save_check`, `zone_check` PASS.

- Loot picture `docs/witch_hunter/new_loot.jpg` (made from the game's own numbers by `tests/visual_loot_card.gd`). The wiki now lists special drops with their stats, plus shoulders, cloaks and accessories. Portrait of the Executioner: `WIKI_TURN=3.4`.

## 2026-12-26: part of the open world (owner: "no lame loading screen")

- The valley is no longer a map of its own: it streams in beside the Sallow Mire. `vale.gd` (was `witch_hunter_play.gd`) builds the zone;
  ground and scenery come from files made by `tools/build_vale.gd`. **Run it after changing anything in the valley.** The test walk still builds
  everything afresh, so it is the place to try changes.
- Positions in the zone's scripts are its own metres; the zone stands at `Net.ZONE_ORIGINS["witch_hunter"]`.
- The western far hills are left out (the Mire is there now). See `CASTLE_SWAMP_PLAN.md`.

## 2026-12-27: filler grass (owner: "yes", after the Tithelands got theirs)
- The Tithelands' carpet of short blades (`game/world/turf_field.gd`, 680 on a square metre) now covers the valley's green ground too, in the
  valley's own dark blue-green (`_add_grass` in `vale.gd`). The tall tufts have finer blades (`fine_blades`), as there. Grass only: no fallen
  leaves or small stones. Thin under the Blackwood's trees; none on roads, rock, water, floors or at the shrines. Picture (brightened):
  `docs/witch_hunter/filler_grass.jpg`.
- It reads `vale_turf.res`: what is painted where on the ground, and in which colour. `tools/build_vale.gd` makes it last, or alone with
  `-- turf` (a few seconds, no window needed). `vale_turf_check` fails when roads, buildings, shrines or water moved and it wasn't made again.
- Any zone can have the grass now: a SculptedTerrain as it is, another ground by handing over its grid (`turf_ground()` in `witch_hunter_zone.gd`).
- The grass is built on a worker thread, in both zones. Before, the Tithelands' stopped the game for 0.3-0.8 s when that zone came in as you walked.
- **Cost:** about 2 to 3 ms a frame at 1600x900 (four views, busy PC); 7 to 9.5 ms in all there. A full speed test needs a quiet PC.
- **Checks:** `vale_turf_check`, `vale_hunters_check`, `vale_travel_check`, `zone_travel_check`, `realm_check`, `zone_check` and `net_vale_check` (two players)
  PASS. A recorded run showed no popping. Not on the test walk (`witch_hunter_walk.tscn`). Not played by hand yet.
