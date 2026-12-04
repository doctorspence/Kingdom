# Keep look overhaul: final QA after round 2

QA engineer, 2026-12-03, 18:17-19:00. Worktree `claude/highcrown-keep-look`. The code tested is checkpoint commit 6d53a60 (the working tree has no changes to game files on top of it). Nothing in the game was changed by QA. Temporary test scripts were deleted afterwards.

## Verdict: PASS with issues

Every route, lock, spawn and map check passes, and the keep has fewer collision problems than before the overhaul. Round 2 fixed the main complaint: floors 1-3 are no longer black, every lamp in the keep has a flame you can see next to it, and the stained glass goes dark at night. What is still open:
- **Great Hall frame rate is not proven at 58 or more.** On a busy PC (another session's Godot check ran the whole time) the full test gave 46.6-48.7; three Great-Hall-only runs gave 62.3, 62.6 and 54.5. Needs one run on a quiet PC.
- **Two torches burn in front of cloth hangings** (verified in pictures, see B1 and B2).
- The two stairs and the spire stair still look evenly bright in the pictures. That is the player's belt lantern, not the keep's lights (proved with `nolantern`); without the lantern the spire stair is very dark.
- From the ward the keep's walls are still hard to make out at midday, because of the zone's fog (not the keep). Doors now have fire on them.

## 1. Checks (real output, this worktree, port 31499, one at a time)
| Check | Baseline (AUDIT.md, before any keep work) | Now |
|---|---|---|
| `--headless --import` | - | exit 0, no script errors |
| highcrown_locks_check | PASS, 27 locks | **PASS** `PASS: 27 locks, 0 problem(s)`; KeepGateDoor and KeepEastPosternDoor "still open, body walks through" after reload |
| highcrown_routes | PASS, 36 legs | **PASS** `36 built legs walked, 0 planned legs skipped`, `PASS: 0 problem(s)`; keep legs R1e, R1f, R1g, R1h, R1i, R4f, R6b all `ok` |
| highcrown_outside_loop_check | PASS | **PASS** 4 controls ok, `PASS: the fortress cannot be walked round` |
| highcrown_lever_check | PASS | **PASS** `PASS: lever opens the Cell-Block Gate` (shutdown warning about leaked objects; not keep-related) |
| highcrown_spawn_probe | PASS, 495 | **PASS** `495 points checked, 0 problems` |
| highcrown_map_check | - | **PASS** `136 labels checked, 0 problems` |
| fortress_walk_check | PASS, flood 60419 | **PASS** `routes: 45 walked`, `flood: 60196 places stood on`, `PASS: 0 problem(s)` (223 fewer standing places because of the new furniture) |
| castle_sight_check | FAIL (pre-existing) 67 areas, 1293 touches; keep: 0 unseen floor, 11 unseen-wall areas (293 touches) | **FAIL (pre-existing, better)** `unseen wall: 57 area(s), 1008 touches`, `FAIL: 57 unseen floor or wall area(s)`. Keep: 0 unseen floor, **1** unseen-wall area, 6 touches: `(-7.3, 46.5, -73.8) Dressing/BakedDressing/Collision box (2.2, 2.4, 0.4)` (the new K3 pigeonhole rack, S3). All 11 old keep areas are gone, including the 20 m roof-parapet strip. Ghosts in the keep: 57 areas, 1641 touches, of which 1127 are the Throne Hall's light patches on the floor (drawn 12 cm above the floor, walk-through on purpose) |
| float_audit (GPU) | 19 land overhangs, none in the keep | Same 19 land overhangs. New: `BakedDressing FLOAT floating: 78`, all at flame height inside the keep: these are the glow sprites on the flames (`KeepGlow`, the only new MultiMesh), meant to hang in the air. One more at (103.2, 20.4, -7.8), outside the keep: see S2 |

## 2. Frame rate (GPU GTX 1080 Ti, 1280x720, enemies on, warm bake)
Load: another session's headless Godot check ran in another worktree for all runs (`tithe_overhaul_check`, then `qa_tithe_walls raid`). The frame rate is limited by the processor (GPU time 3-6 ms everywhere), so that check costs frames and the same view swings a lot between runs (gaol 56 to 147).

`perf_highcrown` full set, 3 runs:
| View | Run 1 | Run 2 | Run 3 | Best | Median | Baseline | Owner target |
|---|---|---|---|---|---|---|---|
| great_hall | 48.7 | 46.6 | 46.9 | 48.7 | 46.9 | 51.1 / 52.0 | >= 58: **not met here** |
| throne_hall | 90.3 | 146.7 | 75.5 | 146.7 | 90.3 | 110.4 / 105.6 | |
| inner_castle | 61.3 | 104.5 | 59.4 | 104.5 | 61.3 | 59.5 / 59.1 | |

`perf_highcrown only:great_hall`, 3 runs (18:55): **62.3, 62.6, 54.5** (best 62.6, median 62.3), 1001-1006 draws.

Great Hall draw calls 970-1006 (baseline 909-913). Throne Hall 1930-1941 draws and 2.8 M primitives (baseline 758 and 1.0 M): the keep now draws much more, but the graphics card still has room (4.4 ms).

Keep floors (temporary copy of perf_highcrown with the views added, 3 runs):
| View | Runs | Best | Median | Draws |
|---|---|---|---|---|
| K1 from the gate (0, 24, -74, yaw 0) | 62.2 / 59.6 / 50.2 | 62.2 | 59.6 | 2272-2509 |
| K1 from the postern (10, 24, -84.5, yaw 90) | 59.1 / 60.0 / 53.9 | 60.0 | 59.1 | 2938-2957 |
| K2 from the bridge door (0, 35, -74, yaw 0) | 66.5 / 68.2 / 60.6 | 68.2 | 66.5 | 2051-2076 |
| K3 from the north door (0, 46, -94.5, yaw 180) | 82.4 / 64.3 / 64.8 | 82.4 | 64.8 | 1860-3658 |
K1 is the heaviest floor (up to 2957 draws, 4.1 M primitives) and sits around 60.

## 3. Pictures
- Round 2, all 37 views: `round2/<name>.jpg` (day, time 0.3) and `round2/night_<name>.jpg` (time 0.75); `round2/nolantern_<name>.jpg` for k1_from_gate, stair_k1_k2_mid, spire_door, spire_stair_inside.
- Sheets: `contact_sheet_round2_day.jpg`, `contact_sheet_round2_night.jpg`, `contact_sheet_pools.jpg` (pools, day top, night bottom), `before_r1_r2_inside.jpg` + `before_r1_r2_inside_2.jpg` (16 inside views, before | round 1 | round 2), `before_r1_r2_outside.jpg`.
- `tools/contact_sheet.ps1` now takes several comma-separated `-PairSource` folders (one picture per folder in each cell).

Darkness measured on the pictures (share of near-black pixels, round 1 -> round 2, midday): k1_from_gate 54% -> 15%, k1_from_postern 56% -> 23%, k2_bunks 81% -> 55%, k2_from_bridge_door 81% -> 50%, k2_from_stair_top 64% -> 38%, k3_stair_top 51% -> 29%. The dark parts left are ceilings and floor corners.

## 4. The owner's three lighting checks
Every light in or on the keep was listed from the loaded game with the nearest flame-mesh and window-glass vertex (temporary script, deleted). 101 lights in the keep area.

Per floor (keep dressing only): K1 12, K2 13, K3 14 (+1 Keep Shrine flame), K4 21 (16 hall + 5 in the Spire Stair turret), roof 7 (6 + the turret top), outside fires 10, window beams 16. Matches the builder's numbers.

**(1) Every light has a visible source: PASS.**
- Torches on walls: flame 0.32-0.34 m from the light, every one (K1 6, K2 6, K3 6, K4 3, the three mid-stair torches).
- Torch stands, braziers, lantern, hearths: 0.05-0.47 m (K1 watch lantern 0.05, K2 hearth 0.47, K3 hearth 0.47, K4 hearth 0.47, throne braziers 0.09, war-table candelabra 0.03).
- Candles: K1 mess table 0.66 m, K2 long table 0.69 m, K3 shrine corner 0.44 m, K2 bunk candles 1.59 m (one light between two candle stubs).
- K4 chandeliers: 1.84 m from the light to the nearest candle on the ring (the light hangs in the middle of the ring).
- Spire turret torches: 0.31 m. Roof torches and brazier: 0.09-0.33 m. Outside door fires: 0.55-0.61 m.
- All 16 cool window beams start 0.82-1.79 m from a window pane (K1 slits, K2 barred windows, K3 leaded two-lights, K4 tall windows).
- Not keep work: a light at (16.55, 24.3, -93.25) outside the keep's east face has no flame within 5.6 m (another dressing's light); see S4.
- Shadow casters: the 5 shadowed lights (three hearths, two throne braziers) are handed out by ShadowBudget (nearest 3 within 40 m). Not visible in a still dump; not tested in play.

**(2) No room is evenly lit wall to wall: PASS for the keep's own light, with the lantern caveat.**
Pictures show pools round each fire and dark ceilings and corners on K1-K4. Unevenness (spread of brightness across the picture) is 0.39-0.91 on every K view. The two flights and the spire stair look even in the normal shots (spire_stair_inside unevenness 0.20, same as round 1) because the player's belt lantern (player.gd, range 15) lights the stone around the camera: with `nolantern` stair_k1_k2_mid has clear falloff from its torch (unevenness 0.71) and spire_door has a pool round each torch. The lantern belongs to the player and was not to be changed; if the owner wants the stairs to feel darker in play, that is a lantern decision.

**(3) No route is pitch black: PASS in play, one caveat.**
Every door, stair foot, stair head and mid-flight has a lit torch (list above), and no K view has more than 55% near-black pixels, the black being ceilings. Caveat: without the lantern the Spire Stair is mostly dark (`nolantern_spire_stair_inside`, 63% near-black); its 5 turret torches are weak (energy 0.9, reach 5 m). In play the lantern is always lit, so the stair is readable.

## 5. Round 2 items
| # | Item | Result | Pictures |
|---|---|---|---|
| 1 | Floors 1-3 too dark | **Done.** Walls, furniture, stairs and doors readable; darkest corners are dark stone; no fill light found | before_r1_r2_inside.jpg (k1_*, k2_*, k3_stair_top) |
| 2 | Even light on spire_stair_inside, stair_k1_k2_mid, spire_door | **Partly.** The keep light has falloff (nolantern shots), but the normal shots are unchanged because of the player lantern; spire_door is still bright | round2/nolantern_*.jpg, before_r1_r2_inside_2.jpg |
| 3 | Windows: depth, frames, bars or lead; day light on sill and floor; dark blue at night; K4 glass dimmed at night | **Done.** K2 barred windows with frames and sills, K3 leaded two-lights, dark blue at night; K4 stained glass nearly black at night | k2_from_bridge_door, k3_stair_top, night_k3_stair_top, night_k4_windows_east |
| 4 | Fire looks like fire | **Done.** Hearths have logs and tall flames, torches a flame shape, chandelier candles small flames. Note S1: the flame meshes themselves do not pulse | pool_k2_hearth, pool_k4_hearth, k4_look_up |
| 5 | Stone scale, worn edges, soot | **Partly.** Stair parapet blocks are cleaner with clear joints and soot shows above torches, but the parapet blocks next to the camera still read big and smooth | k3_stair_top, k2_from_stair_top, stair_k1_k2_mid |
| 6 | Furnishing against walls and piers | **Partly.** Walls now have racks, barrels, shelves, hangings, torch stands, bookcases; the middle of each floor is still open (kept for fights) | k1_from_gate, k2_bunks, k3_from_north_door |
| 7 | Outside: walls readable from the ward; out_north_walk and out_east_postern not darker | **Partly.** out_east_postern (brightness 49 vs 45 before, 39 round 1) and out_north_walk (30 vs 29 before, 19 round 1) are no longer darker; torches and braziers at every door. From the ward (out_inner_se, out_ward_*) the walls are still washed out by the fog | before_r1_r2_outside.jpg |

Other looks: no green glow anywhere in the keep pictures; nothing drawn across the East Postern (braziers stand either side, door clear in out_east_postern); Throne Hall floor clear (routes and fortress walk pass; only the floor light patches are walk-through); no z-fighting seen at 960 px.

## 6. Bugs
**Verified**
- **B1** Torch burning in front of a tapestry, K2 east wall. `castle_dressing.gd` `_keep_quarters`: `_k_torch(Vector3(x1 - 0.05, fy + 3.2, -86.0), ...)` sits on `_k_furnish_k2`'s `_k_hanging(Vector2(x1, -85.5), ..., 3.2 wide, fy + 2.0 to fy + 5.0)`. Seen in `round2/k2_from_bridge_door.jpg` (right wall). Owner: architecture-artist / lighting-atmosphere-artist (move the hanging or the torch).
- **B2** The same on the K1 to K2 stair: the mid-flight torch at (-11.15, 32.1, -84.75) (`_k_inner_stairs`) burns on the red K1 west-wall hanging (`_k_furnish_k1`, `_k_hanging(Vector2(x0, -85.6), ..., fy + 4.6 to fy + 8.4)`). Seen in `round2/stair_k1_k2_mid.jpg` and `nolantern_stair_k1_k2_mid.jpg` (top left). Same owners.
- **B3** (test tool, fixed by QA) `tools/contact_sheet.ps1` after my multi-folder change: a single `-PairSource` folder was read as a string; fixed before the final sheets were built.

**Suspected (seen in code or numbers, not proven in play)**
- **S1** Flame meshes do not flicker. The keep flame materials are unshaded, and after the bake their emission is off, so `keep_flicker.gd` changing `emission_energy_multiplier` has no visible effect on the flame sheets. The lights and glow sprites still flicker. (`castle_dressing.gd` `_k_flicker_begin`, `keep_flicker.gd` `_process`.)
- **S2** Keep-style flames and glow sprites leak into the hollow towers: `_spire_stair_and_towers()` runs before `_k_light_pass()` clears `_k_flames`, so `_wall_torch` in the Gorge Tower and other hollow towers gets keep flame materials and glow sprites (float_audit finds one at (103.2, 20.4, -7.8)). Look-only, outside the keep.
- **S3** K3 pigeonhole rack (`_k_pigeonholes(Vector2(-8.4, z1 - 0.3))`) against the south wall behind the K3 to K4 stair foot: the only unseen-wall in the keep (6 touches). Its collider face is not drawn where bodies touch it; harmless but check the picture against the collider.
- **S4** Not keep work: a light at (16.55, 24.3, -93.25) outside the keep (BakedDressing) has no flame within 5.6 m.
- **S5** Great Hall frame rate below 58 in the full test (46.6-48.7) while 54.5-62.6 alone; it was 51-52 before any keep work, so part of the gap is old. Needs a run on a quiet PC.
- Minor look notes: the big plain cream hanging with a red border on the K2 hearth wall is blank (`pool_k2_hearth.jpg`); the outside window glass glows orange through the midday fog and looks like floating tiles from the ward (it did before the overhaul too).

## 7. For the owner to playtest
1. Great Hall frame rate with nothing else running (target 58 or more).
2. Walk K1 to the roof at night and by day: do the stairs feel too bright because of your lantern? Is the Spire Stair readable?
3. Do the torches, hearths and candles feel alive (light flicker) even though the flame shapes themselves are steady (S1)?
4. The torch-on-tapestry spots (B1, B2).
5. From the inner ward: can you make out the keep's walls through the fog?
6. Fights on K1-K3: does the new furniture get in the way of moving or the camera?

## After QA: technical-director fixes (2026-12-03)
- **B1 fixed:** the K2 east-wall torch moved from z -86 to z -89, clear of the hanging (`_keep_quarters`). Checked in a reshot `k2_from_bridge_door`.
- **B2 fixed:** the K1 west hanging was lowered to 3.0-6.0 m above the floor, clear of the stair torch at y 32.1 (`_k_furnish_k1`). Checked in a reshot `stair_k1_k2_mid`.
- **S2 fixed:** keep mode is switched off for the other hollow towers and for everything dressed after `_k_light_pass()`, so the Gorge, Noble and Armoury towers keep their own flames and get no keep glow sprites.
- **S1 fixed:** `keep_flicker.gd` now pulses the flames' albedo as well as their emission. Unshaded flames show their albedo, so the flame shapes now flicker too.
- **Rerun after the fixes:**
  - fortress_walk_check PASS, highcrown_spawn_probe PASS, no script errors.
  - Great Hall `perf_highcrown only:great_hall`: 57.6, 55.4 and 59.1 FPS. Three other Godot programs (about 775 MB each) were running; GPU 2.8 ms, 1011 draws.
