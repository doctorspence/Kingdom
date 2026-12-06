# Highcrown Keep: look overhaul, stage 1 audit (the "before")

*QA, 2026-12-02. Pictures and numbers taken from the code as it is on branch `claude/highcrown-keep-look` before any look work. The plan for the look is `TREATMENT.md` (world designer). Nothing in the game was changed for this audit.*

- Pictures: `before/<name>.jpg` (960 px wide), all of them on one page: `contact_sheet_before.jpg`.
- Coordinates are Highcrown metres. The keep is centred at (0, -84.5); its outside faces are at x ±12.6 and z -71.9 (south) / -97.1 (north). North is -z. Floors: K1 24, K2 35, K3 46, K4 57, roof 78.

## 1. How to reshoot (for the "after" pictures)

The test is `tests/visual_keep.gd`. It loads the open world as the game does, makes sure Highcrown is loaded, hides the enemies and the HUD, sets the clock to 0.3 (about 12:20, midday), parks the hidden player under the camera (so streaming, culling and the belt lantern behave as in play) and saves `user://shots/keep_<name>.png` (that is `%APPDATA%\Godot\app_userdata\Kingdom\shots`). It needs the graphics card, so no `--headless`. About 1 minute once Highcrown's build cache exists.

From the project folder, in PowerShell:

```powershell
$g = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
& $g --path . --resolution 1280x720 --script res://tests/run.gd -- visual_keep
#   options: only=name1,name2   time=0.45   enemies   standalone   (see the top of tests/visual_keep.gd)

powershell -ExecutionPolicy Bypass -File tools\contact_sheet.ps1 -Source "$env:APPDATA\Godot\app_userdata\Kingdom\shots" `
  -Pattern "keep_*.png" -StripPrefix "keep_" -OutDir docs\highcrown\keep_overhaul\after `
  -Sheet docs\highcrown\keep_overhaul\contact_sheet_after.jpg -Title "The Keep - after" `
  -Order "out_inner_se,out_ward_se,out_ward_sw,out_ward_ne,out_east_postern,out_forecourt_gate,out_forecourt_up,out_forebuilding_bridge,out_north_walk,out_north_walk_far,out_high_34,k1_from_gate,k1_winch_racks,k1_from_postern,k2_from_bridge_door,k2_from_stair_top,k2_bunks,k3_from_north_door,k3_stair_top,k3_shrine,k4_stair_arrival,k4_from_south,k4_look_up,k4_windows_east,stair_k1_k2_mid,spire_door,spire_stair_inside,roof_to_spire,roof_over_parapet,t_road_north,t_far_south"
```

Use `-OutDir ...\before -Sheet ...\contact_sheet_before.jpg` to redo the "before" set. Delete old `keep_*.png` first if a viewpoint is renamed, or the sheet will pick up the stale picture.

## 2. The viewpoints (31)

"Camera" is where the eye is; "looks at" is the point in the middle of the picture. Outside views marked *ground* stand 1.75 m above the land at that x, z. In the order of the contact sheet:

| # | Name | Camera (x, y, z) | Looks at | What it is for |
|---|---|---|---|---|
| 1 | out_inner_se | (34, ground, -46) | (0, 52, -84.5) | The keep from the inner ward, south-east, past the Great Hall's east wall: the main approach look |
| 2 | out_ward_se | (24, ground, -64) | (0, 46, -84.5) | Close under the SE corner turret: walls, turret, windows, plinth |
| 3 | out_ward_sw | (-24, ground, -64) | (0, 46, -84.5) | The same from the SW (the Spire Stair turret) |
| 4 | out_ward_ne | (26, ground, -98) | (0, 46, -84.5) | The north-east corner and the north face (the weather side) |
| 5 | out_east_postern | (24, ground, -78) | (12.6, 30, -84.5) | The East Postern door and the east face's foot (plinth, buttress site) |
| 6 | out_forecourt_gate | (-11, ground, -68.2) | (0, 28, -71.9) | Along the forecourt (between the Great Hall and the keep) to the Keep Gate |
| 7 | out_forecourt_up | (9, ground, -68.6) | (0, 36, -71) | Up from the forecourt at the Forebuilding Bridge and the south face |
| 8 | out_forebuilding_bridge | (0, 36.75, -68.6) | (0, 41, -80) | On the bridge, the K2 door ahead (the player's first entry) |
| 9 | out_north_walk | (9, 47.75, -102.6) | (0, 53, -92) | The north wall walk beside the K3 north door |
| 10 | out_north_walk_far | (36, 47.75, -102.6) | (0, 58, -85) | The north face along the north wall walk, from the east |
| 11 | out_high_34 | (55, 100, -20) | (0, 55, -84.5) | High three-quarter view (silhouette, roof, turret caps, spire) |
| 12 | k1_from_gate | (0, 25.75, -74) | (0, 25, -95) | K1 Guardroom from the Keep Gate, looking north |
| 13 | k1_winch_racks | (-6, 25.75, -88) | (10, 25, -77) | K1 toward the SE: winch, racks, postern |
| 14 | k1_from_postern | (10, 25.75, -84.5) | (-11, 25, -84.5) | K1 from the East Postern, looking west at the stair |
| 15 | k2_from_bridge_door | (0, 36.75, -74) | (0, 36, -95) | K2 Knights' Quarters as you come in from the bridge |
| 16 | k2_from_stair_top | (-8.6, 36.75, -94) | (6, 36, -76) | K2 from the top of the K1 stair, looking SE |
| 17 | k2_bunks | (6, 36.75, -90) | (-10, 36, -80) | K2 toward the west wall bunks |
| 18 | k3_from_north_door | (0, 47.75, -94.5) | (0, 47, -73) | K3 Command Chambers from the North door, looking south |
| 19 | k3_stair_top | (8.6, 47.75, -75.5) | (-4, 46.5, -88) | K3 from the top of the K2 stair: war table, shrine, north door |
| 20 | k3_shrine | (-3, 47.75, -80) | (3, 47, -86) | The Keep Shrine's corner |
| 21 | k4_stair_arrival | (-8.6, 58.75, -91) | (0, 58.5, -94.5) | Arriving in the Throne Hall: dais and throne close by |
| 22 | k4_from_south | (0, 58.75, -74.5) | (0, 60, -95) | The Throne Hall's long view to the throne |
| 23 | k4_look_up | (0, 58.75, -78) | (0, 72, -95) | The 18 m height: vault, ribs, chandeliers, upper walls |
| 24 | k4_windows_east | (-6, 58.75, -84.5) | (11, 67, -84.5) | The east wall's stained windows and columns |
| 25 | stair_k1_k2_mid | (-8.6, 29.3, -82) | (-8.6, 34, -92.5) | Halfway up the K1 to K2 flight |
| 26 | spire_door | (-5, 58.75, -79) | (-10.3, 58.5, -74.2) | The Spire Stair door in the Throne Hall's SW corner |
| 27 | spire_stair_inside | (-14.1, 71.35, -71.9) | (-13.6, 71.2, -73.6) | Inside the spiral, about two thirds up |
| 28 | roof_to_spire | (9, 79.75, -75) | (0, 92, -84.5) | The Spire Walk: the spire and two turret caps |
| 29 | roof_over_parapet | (0, 82.5, -73.5) | (0, 40, -10) | From the roof over the south parapet: the view down on the castle |
| 30 | t_road_north | Tithelands (0, ground+1.8, -100) | (0, 70, -496.5) | Highcrown from the Knights' road (the castle is loaded: real keep) |
| 31 | t_far_south | Tithelands (0, ground+1.8, 120) | (0, 70, -496.5) | Highcrown from far south (castle not loaded: the painted skyline stand-in, `highcrown_art.gd`) |

**Spots changed in this run** (the first set was useless there): `out_drill_court` (z 45: the Rule Wall hid the keep and the fog ate the rest) replaced by `out_inner_se`; `out_hall_gallery` (stood in the Great Hall's gallery staring at the shut Upper Door) replaced by `out_east_postern`; `out_forecourt_gate` (the gate door filled the frame from 3 m) moved to the forecourt's west end; `out_forecourt_up` (looked 80 degrees up into the Great Hall's wall) lowered; `out_high_34` moved closer (it was only fog); `stair_k1_k2_mid` put on the stair (it floated 3 m above the treads against the ceiling beam); `spire_stair_inside` moved off the outer wall into the stair (it was inside the turret wall); `roof_over_parapet` raised over the merlons (it only showed one crenel).

## 3. Baselines (real runs, 2026-12-02, this worktree)

All on port 31499, one at a time. Headless unless marked GPU. The owner's editor and a running game were open on the same PC during the runs (they share the graphics card and processor), so frame rates may be a little low.

| Check | Result | Key numbers (real output) |
|---|---|---|
| fortress_walk_check | **PASS** | `floors: 14073 spots probed`, `routes: 45 walked`, `flood: 60419 places stood on (102.2 s)`, `PASS: 0 problem(s)` |
| highcrown_locks_check | **PASS** | 27 locks shut / open / reload; KeepGateDoor and KeepEastPosternDoor "still open, body walks through" after reload; `PASS: 27 locks, 0 problem(s)` |
| highcrown_routes | **PASS** | `36 built legs walked, 0 planned legs skipped`, `PASS: 0 problem(s)`. Keep legs all ok: R1e (bridge to K2), R1f (K2 to K3), R1g (K3 to K4), R1h (Spire Stair, walked at radius 2.1), R1i (forecourt, Keep Gate, K1, stair to K2), R4f (K3 to the Keep North Bridge), R6b (Reliquary Stair to the East Postern, into K1) |
| highcrown_outside_loop_check | **PASS** | 4 controls ok; `PASS: the fortress cannot be walked round` |
| highcrown_lever_check | **PASS** | `PASS: lever opens the Cell-Block Gate` |
| highcrown_spawn_probe | **PASS** | `495 points checked, 0 problems` |
| castle_sight_check | **FAIL (pre-existing)** | `drawn meshes: 1015`, `places stood on: 60419`; unseen floor 0; unseen wall 67 areas / 1293 touches (Keep 303 touches); ghost 185 areas / 6778 touches (Keep 453); `FAIL: 67 unseen floor or wall area(s)`. Keep list in section 4 |
| float_audit (Highcrown, GPU) | no keep findings | Run as `--path . --resolution 640x360 --script res://tests/run.gd -- float_audit res://levels/highcrown/highcrown.tscn`. `AUDIT pieces checked: 12631`; 19 overhangs (Rocks 13, Shrubs 2, Boulders 3, Rubble 1), **none in the keep area** (all at x beyond ±39 or far south). Note: this audit only tests scattered pieces (rocks, plants, rubble) against the land; it does not test furniture on the keep's floors |
| perf_highcrown (GPU, run 1) | info | throne_hall **110.4 FPS** best (9.1 ms, avg 10.0), 758 draws, 1029k prims, 25 enemies within 60 m; great_hall **51.1 FPS** (19.6 ms, avg 19.7), 909 draws, 60 enemies |
| perf_highcrown (GPU, run 2) | info | throne_hall **105.6 FPS** (9.5 ms, avg 10.2), 755 draws; great_hall **52.0 FPS** (19.2 ms, avg 20.5), 913 draws, 59 enemies |

All 12 perf views (best FPS, run 1 / run 2): siege_lines 162.0 / 165.3, gate_approach 106.1 / 111.6, gate_yard 93.7 / 90.7, drill_court 67.4 / 68.5, rule_walk 84.2 / 81.7, inner_castle 59.5 / 59.1, scarp_ledges 105.8 / 107.3, cistern 78.7 / 82.1, gaol 61.1 / 63.8, reliquary 78.8 / 76.1, throne_hall 110.4 / 105.6, great_hall 51.1 / 52.0. The graphics card time is 2.5 to 3.8 ms in every view, so the frame time is the processor (enemies, scripts), not drawing. The two runs agree within about 5%.

For the overhaul: the Throne Hall has about 50 FPS of headroom over the 60 FPS target. The Great Hall (51-52) and inner_castle (59) are already under 60 before any keep work: pre-existing, not caused by the keep. The look work adds drawing, so watch the draw calls (758 in the Throne Hall now) and the GPU ms more than the FPS.

## 4. castle_sight_check: everything on or in the keep

Window: x -16.6..16.6, z -100..-68, any height. The check prints only its top 45 per kind, so the full keep list came from the same check run through a wrapper that prints every finding (the check itself unchanged). "Touches" = how many standing places bumped into it. Face/side is worked out from the position.

**Unseen floor: none.**

**Unseen wall (solid, but nothing drawn where you touch it): 11 areas, 293 touches**

| Touches | Where (x, y, z) | Face / side | What is solid |
|---|---|---|---|
| 51 | (-12.0, 79.0, -78.0) | roof (78), west parapet | Castle collision box 0.6 x 1.0 x 20.8 |
| 48 | (-12.0, 79.0, -84.0) | roof, west parapet | the same box |
| 41 | (-12.0, 79.0, -90.0) | roof, west parapet | the same box |
| 36 | (3.0, 57.5, -94.5) | K4, by the north wall (dais) | dressing cylinder (a candelabrum or brazier's collider bigger than its picture) |
| 33 | (-2.3, 46.5, -94.5) | K3, by the north wall (north door braziers) | dressing cylinder |
| 22 | (-4.0, 57.5, -94.5) | K4, by the north wall (dais) | dressing cylinder |
| 18 | (2.7, 46.5, -94.2) | K3, by the north wall | dressing cylinder |
| 16 | (-5.5, 24.5, -94.6) | K1, north wall (bunks) | dressing box 2.0 x 0.7 x 1.0 |
| 12 | (-9.7, 35.5, -79.5) | K2, west wall (bunks) | dressing box 1.0 x 0.7 x 2.0 |
| 12 | (-9.7, 35.5, -84.5) | K2, west wall (bunks) | dressing box 1.0 x 0.7 x 2.0 |
| 4 | (1.6, 24.5, -94.6) | K1, north wall (bunks) | dressing box 2.0 x 0.7 x 1.0 |

Just outside the window (counted under "Keep" by the check): 10 touches at (-1.5, 35.5, -67.0), a Castle box 12.5 x 21 x 1.0: the Great Hall's north wall beside the Forebuilding Bridge.

The roof one matters most for the overhaul: a 20.8 m long solid strip on the west side of the Spire Walk, 1 m high, that the check cannot find a drawn face for (probably a solid box filling the crenel gaps, or the parapet drawn a little off its collider). TREATMENT section 1 item 6 says "keep today's parapet exactly": whoever rebuilds the parapet's look should make the picture match this collider. Bunk and brazier colliders are a little bigger than the pictures (you stop short of them).

**Ghost (drawn, within reach, but you walk through it): 20 areas, 498 touches.** Ghosts are allowed by the check (small dressing is often not solid on purpose); listed for the builders.

| Touches | Where (x, y, z) | Face / side | Drawn mesh |
|---|---|---|---|
| 231 | (-2.8, 47.0, -86.5) | K3, middle (war table area) | BakedDressing @MeshInstance3D@1396 |
| 100 | (-1.8, 47.0, -89.0) | K3, middle (war table area) | BakedDressing Dressing_-1_-2 |
| 38 | (13.7, -5.0, -73.8) | under the keep (Reliquary, y -5) | BakedDressing @MeshInstance3D@1490 |
| 35 | (13.7, -5.0, -79.8) | under the keep (Reliquary) | BakedDressing @MeshInstance3D@1490 |
| 20 | (8.1, 44.9, -80.4) | K2, on the K2-K3 flight (x 8.6) | BakedDressing @MeshInstance3D@1372 |
| 18 | (-11.0, 65.8, -71.7) | SW turret (Spire Stair), south side | BakedCastle @MeshInstance3D@6631 |
| 11 | (-9.1, 55.6, -88.6) | K3, on the K3-K4 flight (x -8.6) | BakedDressing @MeshInstance3D@1372 |
| 11 | (-9.1, 33.6, -88.6) | K1, on the K1-K2 flight (x -8.6) | BakedDressing @MeshInstance3D@1372 |
| 6 | (4.0, 36.0, -82.8) | K2, middle (long table) | BakedDressing @MeshInstance3D@1374 |
| 3 | (-11.6, 77.2, -71.4) | SW turret top, south side | BakedCastle @MeshInstance3D@6631 |
| 3 | (-8.0, 57.0, -92.9) | K4, stairwell rail by the north wall | BakedDressing Dressing_0_-2 |
| 3 | (-7.4, 47.0, -78.9) | K3, the K3-K4 stair foot | BakedCastle District_-1_-2 |
| 3 | (8.0, 46.0, -76.5) | K3, the K2-K3 stair top | BakedDressing @MeshInstance3D@1382 |
| 3 | (7.4, 36.0, -90.6) | K2, stairwell edge | BakedCastle District_0_-2 |
| 3 | (4.3, 25.0, -91.0) | K1, mess table | BakedDressing @MeshInstance3D@1374 |
| 3 | (-7.4, 25.0, -78.9) | K1, the K1-K2 stair foot | BakedCastle District_-1_-2 |
| 3 | (-9.0, 35.0, -92.9) | K2, the K1-K2 stair top | BakedDressing @MeshInstance3D@1381 |
| 2 | (13.2, -5.0, -84.8) | under the keep (Reliquary Stair) | BakedDressing @MeshInstance3D@1499 |
| 1 | (4.7, 58.0, -95.2) | K4, dais | BakedDressing @MeshInstance3D@1373 |
| 1 | (-14.0, 58.0, -70.5) | SW turret foot, outside, south | BakedCastle District_-1_-2 |

For the after-check: the overhaul must not add unseen walls or floors here (the count above is the baseline: 11 areas, 293 touches), and any new solid dressing (plinth, buttresses, hoarding, fireplace, well head) must be drawn where it is solid.

## 5. What each picture shows, honestly (what reads fake, flat or empty)

General, for every outside view: at midday Highcrown sits in thick grey-green fog, so beyond about 40 m the keep is a dark slab; the look work outside will only read close up unless the fog is tuned. Every outside window is the same flat, unlit orange rectangle (no frame, no reveal, no glass), and every face is the same single brick texture from foot to parapet, with no plinth, no buttress, no string course and no quoins.

1. **out_inner_se**: The keep is a featureless grey tower behind the Great Hall's plain rendered wall; the scattered orange window slots look like stickers. Fog flattens it to one tone.
2. **out_ward_se**: Turret and keep are cylinders and boxes with a uniform brick grid; the windows are random-looking orange slots in rows that match no floor. No base: the wall meets the ground in a hard line.
3. **out_ward_sw**: Same as 2. The Spire Stair turret shows no sign of a stair (no slit loops climbing it).
4. **out_ward_ne**: The north face is no darker or more weathered than the others. The NE door is a flat dark-red slab set flush in the wall.
5. **out_east_postern**: The best outside close-up for the plinth work: the wall foot goes straight into the grass with no batter, and the postern is a plain flat board without an arch or ashlar surround.
6. **out_forecourt_gate**: The forecourt is a 4 m slot between the Great Hall and the keep; the Keep Gate is a plain brown slab. Two braziers are the only life.
7. **out_forecourt_up**: The Forebuilding Bridge reads as a dark box floating between two walls, with no supports or corbels. The keep face above is unbroken brick with orange slots.
8. **out_forebuilding_bridge**: The K2 doorway has a decent stone surround, but two flat cream cards stand either side of it (they read as paper, not as banners or stone). Inside, K2's red runner and the cross banner look good.
9. **out_north_walk**: Tall orange slabs at the north door look like lit glass with no frame; the door opening is clean but the wall around it is a single plane of brick.
10. **out_north_walk_far**: The clearest view of the keep's whole north face: dark bands at heights that match no floor, windows in identical rows, flat turret shafts. Wall-walk merlons look fine.
11. **out_high_34**: From above, the silhouette is right (four turret cones, spire), but no roof detail, no hoarding, no banners, and fog hides most of it.
12. **k1_from_gate**: A very large, empty, evenly lit room. Floor and walls are the same pale brick and slab texture; a few low bunks, two racks and a table along the far wall. The stair is a clean zigzag with no stringer.
13. **k1_winch_racks**: Doors and racks are flat dark boxes; cross pennants on the wall are tiny. No clutter, nothing on the floor, nothing hanging from the beams.
14. **k1_from_postern**: Same emptiness; the stair is a thin floating flight against the wall. No loops or window light: the light is the same everywhere.
15. **k2_from_bridge_door**: The best of the lower floors (red herringbone floor, runner, cross banner), but the room is still large and bare, and the walls are untouched brick to the ceiling.
16. **k2_from_stair_top**: The stairwell wall is a plain stone box; the far wall's doorway and racks are small in a big empty space.
17. **k2_bunks**: Beds are low dark slabs at floor level; the long table and benches are blocky; the far half of the room is empty.
18. **k3_from_north_door**: Checkerboard floor and a blue rug (outside the Order's palette, TREATMENT 10.5). The war table and chairs are blocky; the shrine pedestal is lonely in the middle.
19. **k3_stair_top**: The bookcases are black slabs against the wall; the room reads as a tiled hall with furniture pushed to the edges.
20. **k3_shrine**: The shrine is a thin brown post with a glowing egg on top: the eye does not find it as special. Two banners and a few candles; otherwise bare walls.
21. **k4_stair_arrival**: Rich colour (red curtains, stained glass, cream walls), but the curtains are flat red slabs and the throne is a plain dark box chair.
22. **k4_from_south**: The strongest picture: symmetrical, warm, the runner leads to the throne. Still flat: the floor is a shiny marble tile with no inlay, the lower walls are plain brick, and the windows are glowing flat panels.
23. **k4_look_up**: Chandeliers and the vault read well; the stained glass is simple vertical stripes of red, blue and ivory (blue is off-palette). No arcade or ribs carving.
24. **k4_windows_east**: Windows sit high in plain recesses; the lower wall between the columns is blank brick with candle stands. The upper wall is evenly lit right into the vault.
25. **stair_k1_k2_mid**: A tidy, brightly lit corridor of brick; treads are sharp and new, no wear, no rail, no torch.
26. **spire_door**: A good little picture of the spiral beyond its arch, but the arch is a plain cut in the brick, and the round brazier and stand are generic.
27. **spire_stair_inside**: Over-bright and flat: cream brick all round, slab steps with no edge wear, no slit of daylight, no torch glow. It reads like a clean pipe.
28. **roof_to_spire**: The spire is a plain brick box with a flat pyramid lid and one banner; the turret caps are smooth cones. Against the fog it is a silhouette and nothing more.
29. **roof_over_parapet**: The roof walk is pale slabs and brick merlons; the view down is dark fog with only the Great Hall's roof visible.
30. **t_road_north**: From the Tithelands road the castle is a dark mass with a few lit windows; the keep is not readable as a tower at this time of day.
31. **t_far_south**: The skyline stand-in shows as a small cluster of lights in fog; there is no keep shape at all.

## 6. Not tested here (for the owner's playtest)

- How the keep *feels* to walk through (scale, pacing, light); pictures only show fixed spots.
- Whether the fog in Highcrown at midday is intended to be this thick (it decides whether outside work will be seen).
- Night views (`time=0.8`): not shot in this stage.
