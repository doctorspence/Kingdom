# Highcrown Keep: stage review and the next build briefs

> **Updated for D-005 (owner: Aldous Grey stays in the Great Hall).** Changed: D6 and D7 in 1.3, 3.1 item 3, 3.5 (9a is now the Great Hall lock; the Throne Hall options T1 to T3), and section 4 (the open questions at the top).

*Highcrown Architect, 2026-11-29. A review of what is built against `MASTER_PLAN.md` section 10, a build brief for stage 6, and shorter briefs for stages 7 to 9. Nothing here is built; numbers marked CORRECTED replace the plan's.*

**What was audited and when.** `main` at `b39bf2f`. The Highcrown files are **committed and clean on `main`**: `levels/highcrown/*`, `game/world/castle_works.gd`, `game/world/castle_dressing.gd`, `tools/make_zone_scenes.gd`, `tools/make_zone_enemies.gd`, the tests. (The plan's warning that "Highcrown files are untracked" is out of date.) The latest file times are `castle_works.gd` and `highcrown_land.gd` at 23:03, and `highcrown_layout.gd` at 21:57. The worktree `.claude/worktrees/underground-entrances` (branch `fix/underground-entrances`, at the same commit) has **uncommitted** edits to `highcrown_land.gd` (the Gorge Path, +27 lines) and `highcrown_layout.gd` (one `TRACKS` line). See section 2.0.

**How it was checked.** Code and layout only: targeted reads and searches, and the coordinates worked out by hand against the real build functions (`_room`, `_tunnel`, `_wall_with_gaps`, `_hall`, `_tower`, `_ledge`, the land's `_find_holes` and `_open_pieces`, `ShortcutGate`). **Godot was not run** (a QA agent was running the checks), so no test result is confirmed here.

---

## 1. Status of every stage

### 1.1 Table

| Stage | Status | Evidence (file:line) |
|---|---|---|
| **0 Foundations** | **built** | K1 yaw on fog gates, gate doors and secret walls: `highcrown_layout.gd:451-501`, read at `make_zone_scenes.gd:94,98,101`. K2 `SECRET_WALLS`: `layout:496`; C46 turned to span x (yaw 90): `layout:497`. K7 `WALK_OPENINGS` and `_find_openings`: `layout:514`, `castle_works.gd:222`. K8 `LADDERS` / `WATERS`: `layout:504-511`, `castle_works.gd:1813-1836`. K9 ledge drop side: `layout:341`, `castle_works.gd:1567-1572`. K10 district batches and the hidden underground: `castle_works.gd:41-55,134-155`. The dressing is split out: `castle_dressing.gd` (with `_room_dressing` at :216 and `_blackstone` at :1037), and the `Dressing` node is added at `make_zone_scenes.gd:60-66`. `tests/highcrown_locks_check.gd` exists |
| **1 Land (west)** | **built** | X6 and X5 `BANKS`: `layout:68-71`; X8 `RAVINE`: `layout:76`; `QUIET`: `layout:58-60`; the land: `highcrown_land.gd:84-94`. `tests/highcrown_outside_loop_check.gd` exists |
| **2 Hollow towers, spiral** | **built** | `HOLLOW_TOWERS[0]` GorgeTower: `layout:271-274`; `_hollow_tower` and `_spiral`: `castle_works.gd:565,651`; C20 `GorgeTowerDoor`: `layout:473`; the ledge rail gap at C19: `layout:342` |
| **3 Keep and Great Hall** | **built** (Throne fog left for stage 9) | `KEEP_SIZE.y` 54: `layout:237`; `KEEP_FLOORS`: `:245`; `KEEP_TURRET` (C33): `:256`; the keep stairs C30-C32: `:168-170`; Great Hall galleries, upper door and grand stair: `:199-210`; the Forebuilding and Keep North Bridges: `:182,184`; C29 and C35: `:471-472`; the Reliquary Stair top at (18, 24, -84.5): `:319-320`. `THRONE_FOG` is defined (`:462`) but nothing reads it yet |
| **4 Walls and east rooftops** | **built** | Commandery: `layout:220-222`; its stair C38: `:174`; Noble Wing flat roof and C45 door: `:214-216`; Noble Tower: `:143,279-283`; C41 and C44: `:188,190`; C16, C17, C40: `:485-488`; C45 `HeraldSecretWall`: `:500` |
| **5 Armoury shortcut** | **built** | `ArmouryTower`: `layout:290-295`; `PITS`: `:301`; C23: `:491` |
| **6 B1 expansion** | **not built** (only C59) | `ROOMS` (`layout:326-333`) and `TUNNELS` (`:307-323`) hold only the old rooms. No Cistern, Gaol, Ossuary, Ritual Chamber, Midden Drain, lever or tunnel side door. C59 `StablesGrate` is built (`:482`) |
| **7 West route** | **not built** | `TOWERS[15]` (-100.8, -79.2) is still solid (`layout:140`); there is no X7 ledge in `LEDGES` (`:336-339`) |
| **8 Archive and secrets** | **not built** | `Archive` is h 8 with no upper floor or partition (`layout:223`) |
| **9 Encounters, shrines, chests, bosses** | **not built** | 5 shrines (`layout:437-443`; the plan has 7); 11 chests, none of the plan's 9 new ones (`:516-528`); no new pack; Aldous is still in the Great Hall (`:447,453,591`); his kill flag is still `hc_aldous_killed` (`make_zone_enemies.gd:250`) |
| **10 Maps and final QA** | **not built** | (QA owns it) |
| **E1 Dressing L2-L4** | **partly / likely built, not checked by eye** | lane data `highcrown_dressing.gd:55-94`; keep floors `castle_dressing.gd:394-519` |
| **E2 Dressing B1** | **not built** | (it waits for stage 6's rooms) |
| **E3 Green recolour** | **built in code, not checked on screen** | `StoneGlow.EMISSION` (0.35, 0.95, 0.45) at `game/world/stone_glow.gd:6`, used by `highcrown_dressing.gd:10,17`, `enemy.gd`, `bandit_paint.gd`, `gullet.gd`. The bandit `.scn` files and textures show as **modified and uncommitted** in `main`'s working tree, from another session's rebuild. Not checked |
| **E4 Skyline** | **not built** | `game/world/highcrown_art.gd` was last changed 2026-11-25 and still draws the old walled town (`:109`, `:135-186`: "keep centre z -25", houses, market) |

### 1.2 Deviations from the plan in stages 0 to 5 (all deliberate, and recorded in the layout's comments)
| Item | Plan | Built | Verdict |
|---|---|---|---|
| X8 North Ravine | x -222..-96, z -128..-104 | x **-250**..-96, z -128..**-104.6** (`layout:76`) | good: it runs off the map's edge, so there is no way round its end |
| C38 Commandery stair | (40.8, 24, -15) to (40.8, 31.43, -26) | **4.6 m south**: (40.8, 24, -10.4) to (40.8, 31.43, -22.4) (`:174`) | good: the plan's top landing had 0.5 m of headroom under C41 |
| C41 bridge end | (54.0, 36.4, -31.0) | (**52.8**, 36.4, **-31.5**) (`:188`) | good: at x 54 the plank was 0.4 m under the roof's top |
| C23 ward door | z -9.1 | z **-8.6** (`:491`) | good: at -9.1 its north half met the shell's corner |
| C32 Throne fog | z -93.6 | z **-92.3**, base y 56.3 (`:462`) | good: at -93.6 you could walk round it, and its teleport landed inside the north wall |
| C59 Stables Grate | (99.0, -1, 41.4), across CulvertsB | (**95.85**, -1, 41.4), in the shaft's doorway (`:482`) | acceptable: it sits in the doorway and opens from the west, as the plan says. Tell QA (the routes file uses the plan's number) |
| C28 Great Hall back door | changes in stage 9 | **already changed**: flag `""`, opens by hand from the forecourt (`:467`) | **D-005: revert** to `&"hc_aldous_killed"` (stage 9a). Today, anyone who comes down through the keep from the rooftops can open it behind Aldous, and it is then a way out of his arena |

### 1.3 Likely defects (built code, or plan numbers that later stages would build)
| # | Where | Problem | Fix |
|---|---|---|---|
| D1 | `castle_dressing.gd:212` | Each underground room gets 4 sconces at the **midpoints** of its walls. A door centred on a wall (offset 0) puts a torch, and its light, in the middle of the doorway: CryptHall east (-61.6, -27), Vault west and east, ExperimentHall north (23.4, -47.3), Reliquary north and south. Stage 6 would add 7 more (Cistern e/n, Gaol e/w/n, Gaoler's Room s, Ossuary s). Not checked by eye | E2: move a sconce along its wall when it is within 2.5 m of a door point (`works._door_points` is already passed in at :210), or put it on the corner pillar |
| D2 | `castle_works.gd:1604` | The ledge `rail_gaps` code drops only the rail on the **west** (`pc.x < gc.x + 1.0`), which assumes the door is west of the ledge. At the Scarp Tower (stage 7) the door is **east** of the ledge: the west rail on the drop side would be removed and the east rail would block the door | stage 7: give each gap a side (`[Vector2, half width, "e"/"w"]`) and keep the drop-side rail |
| D3 | `castle_works.gd:1130` | The `"upper"` extra puts its stair foot at `c.y + 10` whatever the hall's depth. For the Archive (d 16) the foot is at z -58, **2 m outside its south wall**, and the climb is 6 m over 9.6 m | stage 8: an `"upper_stair": false` option, with the stair given in the hall's own `"stairs"` (numbers in section 3.4) |
| D4 | `game/world/sculpted_terrain.gd:267-280` | The terrain bake cache key covers the land script's text, not the layout's. A change only to `TUNNELS` / `ROOMS` / `PITS` / `BANKS` in `highcrown_layout.gd` keeps the old ground, so the stage 6 Midden Drain mouth would stay buried on any machine with a cache, QA's included | each stage that changes ground-cutting data: also touch `highcrown_land.gd` (a dated comment line, e.g. `## layout rev: stage 6`), or delete `user://terrain_cache_highcrown_Terrain.bin`. The lasting fix (the layout's source in the key) is in a file shared by every zone, so it is for the main session |
| D5 | plan section 6 | Three planned spawns fall **inside geometry**. SkyBridgeBow (100.8, 46, -54) is inside the mid tower's turret (r 2.5, `castle_works.gd:502`). ArmouryTower (100.8, 12, -3) is on the spiral (post r 2.0, steps out to r 3.8). ScarpTower (-100.8, 24, -79.2) is on the spiral's post | CORRECTED in section 3.5 |
| D6 | `layout:447,453,591` with `:199-210` | **Interim exploit:** Aldous is still the Great Hall boss, but the Great Hall now has the grand stair, the galleries and the C26 door out to the Forebuilding Bridge and the keep. The fog seals only the south door, so players can climb out of the arena mid-fight, or run past him into the keep | **D-005:** Aldous stays, so this must be closed. There are four leaks: the grand stair and galleries are an 11 m high spot he cannot reach (there is no navmesh); C26 is a way out to the keep; C28, once opened from the forecourt, is a way out; and a player who sprints past before he engages skips him. Fix it in stage 9a, the Great Hall lock (section 3.5, option B), straight after stage 6 |
| D7 | plan section 6, ThroneBoss | The door marker was on the C32 stair | obsolete (D-005). If T3 is chosen: (-4.0, 46.0, -76.0) |
| D8 | plan section 6, EastWalkPatrol | A straight patrol from (100.8, 46, -20) to (100.8, 46, -95) runs into the mid tower's turret at z -54 and ends on the NE tower. There is no navmesh, so it would stick | CORRECTED: (100.8, 46, -18) to (100.8, 46, -46) and back |
| D9 | plan section 1.6 / E2, the Processional | "Hooded statues every 4 m **both sides**" cannot fit in DepthsSouth: it is a 3.4 m tunnel | E2: wall statues on plinths no deeper than 0.35 m, leaving 2.7 m clear. Widening the tunnel is listed in section 4 |

### 1.4 The merged wall fix (`f3016ff`, `a87ec01`) and what it means from now on
- `_tri` winding was reversed in `castle_works.gd` and `castle_dressing.gd`, so code-built blocks, towers and roofs now draw their outer faces. **Every new piece must be built with `_box`, `_quad`, `_tri`, `_cylinder` or `_wedge`.** A hand-rolled `SurfaceTool` will be inside out.
- Tunnels open to the sky (`castle_works.gd:1491-1535`) now get side walls that stand 1 m above the ground and above the bank (`_bank`, `BANK_LIP`), a thick end wall where the opening ends, and a stone sill at ends that come out at ground level. The land (`highcrown_land.gd:290-361`) cuts the ground over every open piece and leaves trees (7 m) and boulders (3 m) out of every mouth. Ledge posts skip wells (`castle_works.gd:1614`). **Stage 6's new mouth (the Midden Drain) gets all of this for free.** It must start exactly at ground level (floor = ground within 0.3 m) to get the sill.
- `tests/castle_sight_check.gd` (new) compares what a body collides with against what is drawn. Its baseline is 0 unseen floors and 97 unseen-wall areas, and it **prints FAIL on purpose** (the invisible guard rails). From now on, every stage's acceptance is: unseen floors stay 0, and unseen walls do not rise except for listed rails.

---

## 2. Build brief: stage 6, B1 expansion (for `godot-level-builder`)

### 2.0 Before you start: the other session's Gorge Path
- Branch `fix/underground-entrances` (worktree `.claude/worktrees/underground-entrances`) has **uncommitted** edits to `highcrown_land.gd` (`_gorge_path`, a graded walk at x 149.5..154.5, z 90..114, from y 1.35 to 6.15, with rocks and trees kept off it) and to `highcrown_layout.gd:87` (the second `TRACKS` entry). **Don't edit either file until that branch is merged into `main`.**
- **No geometric conflict with stage 6.** The path ends at z 89 on the gorge floor, and the nearest stage 6 work is CulvertsC at x 104, which is underground. The Sluice mouth at (154.8, 0.6, 46.8) is not changed. In the text the only overlap is `highcrown_layout.gd`, and stage 6 edits other hunks (`ROOMS`, `TUNNELS`, `GATE_DOORS`, `SECRET_WALLS`, `WATERS`, new `LEVERS`), so the merge should go through cleanly. The merge also changes the land's text, which rebuilds the terrain cache once.
- **For R5:** with the Gorge Path, the sewer route can be walked from the Siege Lines: (150, 6, 116), down the path to (152, 1.35, 89), along the gorge floor to the mouth. QA should add that as leg R5-0, once the branch is merged.
- **Do the work in this order:** steps 1 to 3 (code only, no layout data) can start now. Steps 4 onwards wait for the merge.

### 2.1 Files you own in this stage
`game/world/castle_works.gd` (structure only), `levels/highcrown/highcrown_layout.gd` (after the merge), `levels/highcrown/highcrown_land.gd` (only the one-line cache comment in step 9, after the merge), `tools/make_zone_scenes.gd` (`_highcrown` and a new `_lever`), **new** `game/world/lever.gd`, and the regenerated `levels/highcrown/highcrown.tscn`. **Don't touch** `castle_dressing.gd`, `highcrown_dressing.gd` (environment), or any `tests/*` (QA).

### 2.2 Code steps
1. **Room options** (`_room`, `castle_works.gd:1432`). An optional 9th element in `ROOMS`, a Dictionary: `"pillars": [[x, z, r], ...]` (stone cylinders, floor to ceiling, with collision). Rooms of 20 x 20 or more keep their automatic pillars. Check that `castle_dressing.gd:203-210` only reads `r[0]..r[7]` (it does today), so a 9th element is safe.
2. **Tunnel side doors** (`_tunnel`, `castle_works.gd:1464`). An optional 5th element in `TUNNELS`, a Dictionary: `"gaps": [[Vector2(x, z), width, height], ...]`. The point is on the inner face of one side wall. In the flat (unstepped) pieces, cut each side-wall box (`:1512-1520`) whose wall line passes within 0.2 m of the point. Keep the wall on either side of `[t - width/2, t + width/2]`, and add a lintel box from `floor + height` up to the wall's top, 1.2 thick. Raise an error (`push_error`) if a gap falls on a stepped piece or a corner cell. All B1 tunnels run along x or z, so a projection onto the piece's direction is enough.
3. **Lever** (K11). New `game/world/lever.gd`, a `StaticBody3D` in group `interactables`, modelled on `secret_wall.gd` and `shortcut_gate.gd` (same `interact(player)` path, same `WorldState.set_flag`, same `flag_changed` listener, so it is host-authoritative like every gate). Exports: `flag` (StringName) and `prompt` ("Pull the lever"). Its look: an iron handle on a timber back-plate, 1.2 m high, with collision only on a 0.5 x 1.2 x 0.3 box. Interacting sets `flag` to true and plays a 0.6 s throw. Once the flag is on, it shows thrown and is no longer interactable. **It opens the gate by setting the gate's own flag**, `opened_hc_cell_gate` (`ShortcutGate._flag()` = `"opened_" + gate_id`, `shortcut_gate.gd:71-74`). So the gate still opens by hand from its west side, and no gate code changes. In `make_zone_scenes.gd`, after the secret-wall loop (`:100-101`), add `for lv in L.get(&"LEVERS", []): _lever(...)`. Keep the layout's missing-list safe the way `_list` does.

### 2.3 Layout data (after the merge). All coordinates were checked; the overlaps are noted
**Convention used:** a tunnel ends **0.18 m into the room's wall** from its inner face, as `CulvertsA` (114.48) and `DepthsSouth` (-47.88) do today. Room walls are 1.2 m thick, **outside** w and d (`castle_works.gd:1439-1443`). Room door gaps are 4.2 m high.

**ROOMS: modify two, add five**
```
# modify (add a door):
["CulvertChamber", 108.0, 45.0, -1.0, 12.6, 10.8, 5.0, [["e", 1.8, 3.6], ["w", -3.6, 3.6], ["n", -4.0, 3.4]]],   # C61, door at x 104
["CryptHall", -68.4, -27.0, DEPTHS_Y, 14.4, 27.0, 6.0, [["n", 0.0, 3.2], ["e", 0.0, 3.4], ["w", -9.0, 3.2]]],     # C57, door at z -36 (CORRECTED from -27)
["ExperimentHall", 23.4, -34.2, DEPTHS_Y, 21.6, 27.0, 7.0, [["w", 7.2, 3.4], ["n", 0.0, 3.4], ["s", 6.6, 3.4]]],  # B1-11 south door at x 30
# new:
["Cistern", 80.0, 22.0, -1.0, 16.0, 14.0, 6.0, [["e", 0.0, 3.4], ["n", 0.0, 3.4]],
	{"pillars": [[76.0, 18.5, 0.7], [84.0, 18.5, 0.7], [76.0, 25.5, 0.7], [84.0, 25.5, 0.7]]}],                    # B1-6, x 72..88, z 15..29
["Gaol", 52.0, -12.0, DEPTHS_Y, 18.0, 12.0, 5.0, [["e", 0.0, 3.4], ["w", 0.0, 3.4], ["n", 0.0, 2.6]]],             # B1-8, x 43..61, z -18..-6
["GaolerRoom", 52.0, -22.8, DEPTHS_Y, 8.0, 7.2, 4.0, [["s", 0.0, 2.6]]],                                          # B1-9 CORRECTED z -26.4..-19.2
["Ossuary", -43.0, -34.9, DEPTHS_Y, 10.0, 10.0, 4.5, [["s", 0.0, 2.6]]],                                          # B1-15 CORRECTED z -39.9..-29.9
["RitualChamber", 21.8, -60.9, DEPTHS_Y, 10.0, 8.0, 5.0, [["s", -3.3, 3.0]]],                                     # B1-20 CORRECTED x 16.8..26.8, z -64.9..-56.9
```
- **Cistern pillars** leave the two door lines clear: the east door on the z 22 line, and the north door on the x 80 line. Its roof is at 5..6, under ground at 12. The Stables shed above it is at 12 and the shaft (x 91.35..95.85) is clear.
- **The Gaoler's Room is CORRECTED** to sit against the Gaol. Its south wall (z -19.2..-18.0, built outside its d) is exactly the same box as the Gaol's north wall (z -19.2..-18.0). The two door gaps line up at x 50.7..53.3, so **C64 needs no tunnel** and the doorway is a clean 1.2 m deep. The plan's z -26..-20 put the two walls 0.8 m out of line, so the doorway's sides came out ragged.
- **The Ossuary is CORRECTED** to share its south wall with Depths West's north wall (both z -29.9..-28.7), so **C67's stub is gone**. The secret wall stands in the shared gap.
- **The Ritual Chamber is CORRECTED. As written it cannot be built:** the plan's x 6..16, z -64..-56 lies **inside the Reliquary** (Aubrecht's arena, x -14.4..14.4, z -86.4..-59.4) over x 6..14.4, z -64..-59.4. Its south wall would also have stuck 0.9 m into the Processional. The new room sits east of the Reliquary: its west wall's outer face (15.6) touches the Reliquary's east wall. Its south wall (z -56.9..-55.7) is the Processional's north wall. Its archway is at x 17.0..20.0, clear of the Processional's corner cell at (23.4, -54), whose north wall starts at x 20.2.
- All five new rooms are under ground by 6 m or more, so `_room` gives each one a ceiling and an indoor box of 1.0 (`castle_works.gd:1451-1453`). "Every new room is dark" follows.

**TUNNELS: add four, modify two**
```
["CulvertsC", [Vector3(104.0, -1.0, 39.42), Vector3(104.0, -1.0, 22.0), Vector3(88.18, -1.0, 22.0)], 3.4, 3.6],   # B1-5 / C61
["Undercroft", [Vector3(80.0, -1.0, 14.82), Vector3(80.0, -1.0, 10.0), Vector3(80.0, DEPTHS_Y, -4.0),
	Vector3(80.0, DEPTHS_Y, -12.0), Vector3(61.18, DEPTHS_Y, -12.0)], 3.4, 3.8],                                      # B1-7 / C62, C63
["GaolPassage", [Vector3(42.82, DEPTHS_Y, -12.0), Vector3(30.0, DEPTHS_Y, -12.0), Vector3(30.0, DEPTHS_Y, -20.52)], 3.4, 3.8],  # B1-10 / C65
["MiddenDrain", [Vector3(-106.0, 8.0, -36.0), Vector3(-103.0, 8.0, -36.0), Vector3(-78.2, DEPTHS_Y, -36.0),
	Vector3(-75.78, DEPTHS_Y, -36.0)], 3.2, 3.8],                                                                     # B1-17 / C56, C57 CORRECTED
# modify (add the side doors, step 2):
["DepthsWest", [...unchanged...], 3.4, 3.8, {"gaps": [[Vector2(-43.0, -28.7), 2.6, 3.4]]}],    # C67
["DepthsSouth", [...unchanged...], 3.4, 3.8, {"gaps": [[Vector2(18.5, -55.7), 3.0, 3.4]]}],    # C68 CORRECTED (plan: x 11)
```
- **Slopes.** The Undercroft drops 5 m between corner cells 10.6 m apart (25 degrees). The Midden Drain drops 14 m over a 21.6 m flight (33 degrees; the existing crypt stairs are 32 to 34 degrees). The CulvertsC run is flat.
- **Clearances.** The Undercroft passes under the Rule Wall (z -7.4..-3.4; its footing is at about 9.5) with its roof at 2.8 or lower, and under the Armoury (x 81.9..94.5 at 12) about 13 m down. It crosses under the Hidden Passage (x 64.8, floor about 14 at z -12) 16 m down. The Gaol Passage and the Gaoler's Room lie under the Commandery (24), 30 m down. The Ritual Chamber is 30 m under the inner ward, and the Reliquary Stair (z under -89) is far away.
- **The Midden Drain is CORRECTED** from z -27 / x -118 to z -36 / x -106, for two reasons:
  - The plan's mouth at x -118 was 12 m out on the flat Midden floor, where a floor at ground level makes a walled ditch, not a culvert. The Midden's east face is in fact at x -104.6..-102.6 (the `BANKS` X6 edge at -106 with a 3.5 m bank, and the inner terrace's 2 m blend). The new mouth starts on the floor at the foot of that face (floor 8 = ground, so it gets the sill and the cleared mouth). The tunnel is open to x ≈ -103.5 and roofed from there on.
  - The stage 7 Scarp Ledges climb this face from (-110, 8, -12) to (-108, 15, -44). At z -27 the ledge is only about 2.7 m over the mouth; at z -36 it is about 13, which is 5 m over the drain floor.

  The drain passes under the inner west wall (x -102.6..-99.0; its footing is at about 21) with its roof at about 11, and enters the Crypt Hall's west door at z -36. The crypt's tombs within 3.5 m of that door are already skipped by `castle_dressing.gd:224`.

**GATE_DOORS: add two.** Both are 3.8 high, because each stands where a 3.8 m tunnel ceiling begins.
```
["CellBlockGate", Vector3(42.4, DEPTHS_Y, -12.0), 3.4, 3.8, &"hc_cell_gate", &"", 90.0],      # C65: opens from the west (yaw 90); the lever sets opened_hc_cell_gate
["MiddenGrate", Vector3(-76.2, DEPTHS_Y, -36.0), 3.2, 3.8, &"hc_midden_grate", &"", -90.0],   # C57: opens from the east (crypt side)
```
**SECRET_WALLS: add one**
```
["OssuaryWall", &"hc_ossuary_secret", Vector3(-43.0, DEPTHS_Y, -29.3), 2.6, 3.4, 90.0],        # C67, spans x, in the shared wall
```
**WATERS: add one**: `["CisternWater", Vector3(80.0, -0.6, 22.0), Vector2(16.0, 14.0)]`. Use -0.6, not the plan's -0.4: then it matches the Culvert Chamber's 0.6 m depth.

**LEVERS (new list)**: `[name, position, yaw degrees (0 = faces +z, into the room), flag]`
```
static var LEVERS := [
	["GaolerLever", Vector3(54.8, DEPTHS_Y, -25.8), 0.0, &"opened_hc_cell_gate"],   # on the Gaoler's Room north wall (inner face z -26.4)
]
```
**No packs, chests or shrines in this stage** (they belong to stage 9).

### 2.4 Remaining steps
4. Merge-gate check: `git log main` shows `fix/underground-entrances` merged.
5. Add the data above, one room and its tunnel at a time: CulvertsC with the Cistern, then the Undercroft with the Gaol and Gaoler's Room, then the Gaol Passage with the Experiment Hall door, then the Ossuary, then the Ritual Chamber, then the Midden Drain.
6. Regenerate: `make_zone_scenes -- highcrown`.
7. Check `highcrown.tscn` has `CellBlockGate`, `MiddenGrate`, `OssuaryWall` and `GaolerLever`.
8. Run the stage checks in section 2.5, one at a time.
9. Add a dated comment line to `highcrown_land.gd` (defect D4), so every machine rebakes the ground and the Midden Drain mouth is cut.

### 2.5 Acceptance (QA runs these; the builder runs the first three before handing over)
- `fortress_walk_check` PASS 0 (and `r035`), `zone_check`, `zone_travel_check`, `enemy_check`, run one at a time.
- `castle_sight_check`: unseen floors stay 0, and unseen walls go no higher than 97 plus the new tunnel rails.
- `highcrown_routes` (QA's file) is updated to the CORRECTED numbers. **R5b** goes to (88.18, -1, 22) and on to (80, -1, 22). **R5c** is as the plan. **R5d** runs as the plan to (30, -6, -24). **NEW R5e** goes from the Gaol by the C64 gaps (52, -6, -18.6) to the lever (54.8, -6, -25.0). **NEW R6c** runs from the Midden (-110, 8, -36) down the drain to the Crypt Hall (-70, -6, -36) **with C57 open**. **R6** adds the Ritual Chamber (18.5, -6, -55.7) to (21.8, -6, -61), and the Ossuary (-43, -6, -27) to (-43, -6, -35) with C67 open.
- `highcrown_locks_check`:
  - C65 blocks a 0.35 m capsule from both sides while shut and opens only from the west, or when `opened_hc_cell_gate` is set by the lever.
  - C57 opens only from the east.
  - C67 opens by pushing.
  - C59 is unchanged.
  - Each stays open after a world reload.
- Floors probe: every new room and tunnel cell has a floor within 0.5 m below and at least 2.6 m of headroom (the Cistern's pillars are excluded). The probe finds no open edge.
- Indoor: a camera at each new room centre reads indoor 1.0. The underground batch shows when the camera is in the Midden within 90 m of the drain mouth (`_wells`).
- The surface over the new rooms is unbroken: no hole except the Midden Drain mouth (x -106..-103.5).
- Screenshots: the Midden Drain mouth from (-120, 10, -36), the Cistern from its east door, the Gaol aisle.

---

## 3. Order of the remaining work, parallel work, and the short briefs

### 3.1 Order
1. **Merge `fix/underground-entrances`** (main session). This unblocks every builder data edit, because they all live in `highcrown_layout.gd`.
2. **Stage 6** (builder). Code steps 1 to 3 can start before the merge.
3. **Stage 9a: the Great Hall lock and the two shrines** (builder; D-005, section 3.5). It closes D6 and makes the Keep Shrine real. It is small (layout data only) and needs no owner answer unless the owner prefers option A.
4. **Stage 7** (builder): the west route.
5. **Stage 8** (builder): the Archive and the cabinet.
6. **Stage 9b: packs and chests** (builder), after 7 and 8, because its spawns stand in their rooms.
7. **Stage 10** (QA, with an architect review).

### 3.2 What the environment agent can do meanwhile (no shared files)
The environment owns `castle_dressing.gd`, `highcrown_dressing.gd`, `assets/castle/**`, `tools/paint_castle_textures.gd` and `game/world/highcrown_art.gd`. None of these is edited by the builder in stages 6 to 9.
- **Now:**
  - E4, the skyline (`highcrown_art.gd`). Lowered keep: the terrace at 78 and a spire to about 108; the keep at (0, -84.5) in zone space, 25.2 m square; the inner towers at 46, with turrets to 58-76.
  - D1, the sconces in doorways (`castle_dressing.gd:212`).
  - Prepare the E2 B1 kit pieces in `assets/castle/**`, using the room names and sizes in section 2.3 (they are fixed): the Gaol's cells along the north wall (z -18..-15) and the south wall (z -9..-6), keeping the aisle z -15..-9 and all three doors clear; the Cistern's grates; the Ossuary's bone walls; the Ritual circle (at most 4 m across, centred on (21.8, -61)); the statues for the Processional (D9: plinths at most 0.35 m deep).
- **After stage 6 lands:** E2 dresses the rooms by name in `_room_dressing`. Things to take care of:
  - The lever is the builder's node: dress around (54.8, -25.8), not on it.
  - The fallen stone head and altar stay out of Aubrecht's clear floor.
  - Torches in tunnels must not fall in the two new side doors (DepthsWest x -44.3..-41.7, DepthsSouth x 17..20).
- **E3** is built in code. Its only left-over is to check Harl and the Gullet on screen. Note that the bandit textures and scenes are modified and uncommitted in the working tree, from someone else's rebuild.

### 3.3 Stage 7 brief: the West route (X7, L3-14, C53 to C55)
**Files:** the builder's set (`castle_works.gd`, `highcrown_layout.gd`, the scene tool).
- **The Scarp Tower** becomes `HOLLOW_TOWERS` entry `{"name": "ScarpTower", "tower": 15, "wall": 1.0, "floor": 24.0, ...}`.
  - Doors: `[["w", 0.0, 2.6, 24.0], ["e", 0.0, 2.6, 24.0]]`.
  - Spiral: Gorge Tower's spec (`layout:273-274`), from 24.0 to 46.0, 2.03 turns, phi0 205, the opening in the platform the **west** quarter. The inner west walk crosses the platform N-S at x -102.6..-99.0 and must stay whole.
  - The tower's west half stands over the Midden bank (ground 8 to 24). Check that `_hollow_tower`'s floor slab covers the whole room, and that the shell's footing goes down to the low side (`_tower` uses `gr.x - 3.0`, the lowest ground: correct).
- **C55** is `["ScarpTowerDoor", Vector3(-95.8, INNER_Y, -79.2), 2.6, 4.2, &"hc_scarp_tower", &"", -90.0]` (opens from the east, the ward side; x is the shell's wall centre, like C23's 95.8).
- **The X7 ledges** go in `LEDGES` with `LEDGE_OPTS {"drop": "west", "rail_gaps": [...]}`. **Fix D2 first** (a side for each gap). CORRECTED points, which keep the plank's inner edge on the bank rather than 2 to 4 m out over the floor:

  (-110.0, 8.0, -12.0), (-107.0, 11.0, -28.0), (-107.0, 13.2, -36.0), (-107.0, 15.0, -44.0), (-107.0, 19.0, -62.0), (-107.0, 22.5, -72.0), (-107.4, 24.0, -79.2).

  The added point at z -36 is over the Midden Drain mouth: the plank's underside (12.9) clears the mouth's side walls (about 9 to 11). The post at x -107.9 stands west of the mouth, and `_in_well` keeps it out of the mouth anyway. The ledge ends against the tower's west face (-106.3), and the rail gap there is at Vector2(-106.3, -79.2), side "e".
- **The flood check:** no ledge piece may leave a 0.35 m capsule a way off its open side, except the drop. Falling to the Midden floor (8) is allowed and is not a softlock: the Midden leads back to Westfoot.
- **Acceptance:** R3 walks from the Siege Lines to the inner west walk and into the ward. C55 opens only from the east. `castle_sight_check` has no new unseen floors. The `ScarpBows` perch positions (stage 9) are reachable only from the walk.

### 3.4 Stage 8 brief: the Archive and the Censor's Cabinet (L2-7, L3-7, C47, C48)
**Files:** the builder's set.
- **The Archive** (`layout:223`) becomes h **12**, with extras `["stores", "upper"]` and options `{"upper_y": 30.0, "upper_stair": false, "stairs": [...], "partitions": [...]}`. `"upper_stair": false` is the new option from fix D3. The walls are centred on the outline, so the inner faces are x -38.5 / -27.5 and z -75.5 / -60.5.
- **The upper floor** (built by `"upper"`, over the north half: z -75.5..-68.5) needs a **notch** at x -38.5..-36.1, z -70.7..-68.5 cut out over the stair. Add a `"upper_holes": [Rect2(...)]`, the same way as `"hatch"`.
- **The stair (C47):** `[Vector3(-37.3, INNER_Y, -61.3), Vector3(-37.3, 30.0, -70.7), 2.0, {"landing": 0.0, "rails": [1.0]}]`. That is 6 m up over 9.4 m (32.6 degrees), along the west wall, with the open (east) side railed.
- **The partition (C48)**, CORRECTED from z -72 to **z -73.0**, so that 1.6 m of floor is left past the stair top: `{"from": Vector2(-38.5, -73.0), "to": Vector2(-27.5, -73.0), "y": 30.0, "h": 3.2, "gaps": [[4.3, 6.7]], "thick": 0.2}`. The gap is x -34.2..-31.8.
- **SECRET_WALLS:** add `["CensorWall", &"hc_censor_secret", Vector3(-33.0, 30.0, -73.0), 2.4, 3.2, 90.0]`. The cabinet is then z -75.5..-73.0 (2.5 m deep, 11 m wide).
- **The existing doors** e (z -65) and s (x -33) are unchanged. The existing `ChestArchive` (-33, 24.05, -74) is on the ground floor under the cabinet: keep it.
- **Acceptance:** the cabinet can be reached only through the secret wall (the locks check C48; also C45 again). The stair is walkable with 2.0 m of headroom under the notch. The flood over the upper floor finds no open edge but the stair.

### 3.5 Stage 9 brief: encounters, shrines, chests, bosses
**Files:** the builder's set only (`highcrown_layout.gd`, then regenerate the scene). **D-005: no `make_zone_enemies.gd` change**: Aldous's data and his flag `hc_aldous_killed` stay as they are.

**9a: the Great Hall lock (D-005; replaces "the boss move").** Aldous stays. His arena currently leaks four ways (D6).

| | **Option A: mist on every way out** | **Option B: shut until he dies (RECOMMENDED)** |
|---|---|---|
| What is built | Two more `FOG_GATES` on `&"enemy_hc_aldous_grey"`: `["GreatHallUpperFog", ..., Vector3(0, 35.0, -67.5), 3.0, 4.2, 180.0]` and `["GreatHallBackFog", ..., Vector3(10.0, INNER_Y, -67.7), 4.0, 4.2, 180.0]` (yaw 180: the arena is south). C28 stays opened by hand from the forecourt | Three `ShortcutGate`s that open by themselves on `&"hc_aldous_killed"` (`shortcut_gate.gd:10,33-35`; nobody can open them by hand): `["GreatHallStairGate", Vector3(-11.5, INNER_Y, -28.6), 3.0, 4.2, &"hc_hall_stair", &"hc_aldous_killed", 0.0]` across the grand stair's foot (x -13..-10); `["GreatHallUpperDoor", Vector3(0.0, 35.0, -67.5), 3.0, 4.2, &"hc_hall_upper", &"hc_aldous_killed", 0.0]` in C26; and **C28 reverted**: `GreatHallBackDoor` flag `&""` back to `&"hc_aldous_killed"` (`layout:467`) |
| Code used | existing fog code: solid only while he is engaged (`fog_gate.gd:45-55`) | existing gate code. Old saves that already killed him open all three at once |
| Gallery safe spot (no navmesh: he cannot climb to the galleries at 35) | **stays**: you can shoot him from 11 m up | **gone**: the stair and galleries are shut until he dies |
| Skip by sprinting past before he engages | **possible**: the fogs are open while he is idle | **impossible** on R1 |
| R1 main route | goes through the hall, but he can be skipped | **he must die before the keep** |
| R4 rooftops | reach K3 and the throne without him (as planned). From K2 you can walk into his galleries through C26 | reach K3 and the throne without him (as planned). C26 and C28 are shut from the keep side, so the forecourt is a dead end until he dies |
| Respawn runs (Chapel Shrine (-45, -23.4) to C24, about 46 m) | **Solo:** after a death he resets, the fogs open, and the stair to C26 can be sprinted. **Co-op:** anyone outside when he engages is shut out at all three fogs (the same rule as today's C24 fog) | **Solo:** the same 46 m run, and no skip. **Co-op:** latecomers can enter only by C24 and only between fights (the existing fog rule). After the kill, S17 (C28, then the Keep Gate C29) is the one-minute loop from the keep back to the Chapel Shrine |

Also, in both options:
- **Correct the arena box** to `["GreatHallArena", Vector3(0, 31.5, -46.8), Vector3(25.2, 17, 39.6), Vector3(0, INNER_Y, -21.6)]` (y 23..40, galleries included). Today it is y 16.5..31.5 (`boss_room.gd:16-19`), so a death on the galleries leaves the pile up there.
- **Drop** the planned GreatHallMuster and GalleryBows packs. The `Aldous` pack (`layout:591`) and `GreatHallFog` (`:453`) stay.
- **No Throne fog** (remove `THRONE_FOG`, `layout:462`) unless the owner picks T3.
- **No SpireDoor:** the Crown Chest gate proposal is withdrawn.
- **SHRINES:** add `["KeepShrine", "Keep Shrine", &"hc_keep", 3.0, -86.0, 180.0, 46.0]` and `["MiddenShrine", "Midden Shrine", &"hc_midden", -124.0, -16.0, 90.0, NAN]`. **The Keep Shrine still makes sense**: it is the rest point at the top, where R1 (after Aldous) and R4 meet, and the respawn for the Throne Hall.

**Option G (an addition to B, for the owner only):** also make Aldous required on R4 by gating C34, the Keep North Bridge, on `hc_aldous_killed`. The cost is that the rooftop route stops being a way round the Great Hall.

**9a acceptance:**
- `highcrown_locks_check`: while the flag is off, a 0.35 m capsule cannot get onto the grand stair (not from its foot, and not over its side above the gate; if it can, add a rail on the open side for the stair's first 3 m), and cannot pass C26 or C28 from either side. With the flag on, all three are open and stay open after a reload.
- `boss_check`: Aldous in the Great Hall.
- A death on a gallery after the kill puts the pile at the C24 door (only if the fight is somehow on).

**Throne Hall without a boss (D-005).** The owner chooses (section 4). Whatever is chosen, the hall's floor stays clear (plan section 11 item 2).
- **T1 Throne Guard (recommended; existing kinds, no new identity):** `["ThroneGuard", 0.0, -86.0, {"y": 57.0, "post": "watch", "yaw": 180.0}, [["wk_templar", 1, 0, 0], ["wk_inquisitor", 1, -4.0, -2.0], ["wk_executioner", 1, 4.0, -2.0], ["zealot", 2, 0, 4.0]]]`. No fog, no boss bar. The Keep Shrine is one floor below. Probe the spawns clear of the C32 stairwell (x -9.8..-7.4, z -92.5..-77).
- **T2 the empty throne:** no fight. Lore, the Crown Chest above it and the view are the reward. It is the cheapest.
- **T3 a new boss:** a new identity, with a fog, an arena and a flag. **Needs the owner's approval.** The architect does not propose one.
- **The Crown Chest** stays at (0, 78.05, -76), ungated. Under T1 the guard below is what you pay for it.

**9b: packs and chests** (plan section 6 and 7). Use the plan's numbers except these CORRECTED ones:
- **SkyBridgeBow** at (97.0, 46, -50.0), perched, yaw 90 (west). It is outside the turret (r 2.5) and on the platform.
- **EastWalkPatrol** walks (100.8, 46, -18) to (100.8, 46, -46).
- **ArmouryTower** acolyte at (102.2, 12, -2.9). The spiral's first turn is above 14.6 there; probe it, and if it fails use (100.8, 12, 3.0) outside the south door.
- **ScarpTower** zealot at (-97.4, 24, -79.2), inside the east door, where the first turn is 8 m up.
- **ProcessionGuard**'s acolyte at (21.8, -6, -61) (the new Ritual Chamber).
- **Censor's Papers** chest at (-33, 30.05, -74.3).
- **Ossuary Reliquary** at (-43, -5.95, -37) (unchanged; it is inside the corrected room).
- **Gaolers:** the Gaoler at (52, -6, -23.5), clear of the lever; the block at (52, -6, -12). The two drowned "prisoners" go in cells that E2 places; give them `"post": "watch"` until a wake trigger exists. Waking "when the fight starts" needs code that does not exist yet (section 4).

Probe every spawn, chest and shrine: floor within 0.5 m below, 2 m of headroom, not inside collision. Probe especially the Crown Chest (0, 78.05, -76) next to the spire, the Gorge Tower Chest (135, 34.05, 23) next to the platform opening, and the Commandery Strongbox (33, 24.05, -24) next to the tables.

**Acceptance:** `enemy_check`, `boss_check` (Aldous in the Great Hall, D-005), the spawn probe, and the 3-player `net_travel_check`, plus a 3-player fight with Aldous in the Great Hall with the galleries shut. Under T1, also a 3-player fight in the Throne Hall (QA reports how the 20 x 20 m floor feels).

---

## 4. For the owner's approval

**Open questions (one line each; the details follow):**
- Q1. Great Hall lock: option B, shut the stair, the upper door and the back door until Aldous dies (recommended), or option A, mist on them during the fight?
- Q2. Option G: should the rooftop route also need Aldous dead (gate the Keep North Bridge)? The architect says no.
- Q3. Throne Hall climax: T1 Throne Guard (recommended), T2 the empty throne, or T3 a new boss (that needs your approval)?
- Q4. Chests refill on every rest: keep that, or make named chests one-time?
- Q5. Readable texts (the Censor's Papers, the Gaoler's note, the Ossuary plate): build a reader (new UI code), or drop them to dressing?
- Q6. The drowned prisoners waking when the fight starts needs a new wake trigger: build it, or have them stand watch?
- Q7. Widen the Processional to 5 m for real statues both sides?
- Q8. The names (Brother Crake, the Censor's Cabinet, the Cell-Block Gate): keep them as they are?

**D-005 (owner, 2026-11-29): Aldous Grey stays in the Great Hall.** What follows from it, in `MASTER_PLAN.md`, marked "D-005":
1. **Unchanged:** his fight, his fog (C24), his flag `hc_aldous_killed`, and `make_zone_enemies.gd`. GreatHallMuster and GalleryBows are dropped, and there is no `hc_aldous_throne_killed`.
2. **C28, the back door, is reverted** to opening when he dies. In code it is currently opened by hand from the forecourt (`layout:467`), which lets rooftop players open his arena from behind.
3. **The leaks out of his arena** (the gallery safe spot, C26, C28, sprinting past him) are closed in stage 9a (Q1).
4. **Throne Hall:** no boss and no Throne fog unless Q3 is T3. The Crown Chest and the Keep Shrine stay, and the Crown Chest's gate proposal is withdrawn.
5. **Two new shrines** are unchanged: the Keep Shrine and the Midden Shrine (7 in all).
6. **Chests** (Q4): every chest refills when anyone rests at a shrine (`loot_chest.gd:15`), so the Crown Chest, the Ossuary Reliquary and the Censor's Papers chest can be farmed. Making named chests one-time is a gameplay change (a world flag per chest).

**Details of the other items**
7. **Readable objects** (the Censor's Papers, the Gaoler's note, the Ossuary's plate: plan section 11 item 7). **Nothing in the game can show readable text today**: there is no readable or note interactable. It needs new UI code (a UI or gameplay agent), or the text drops to dressing and a system message on interact. Who builds it, and in which stage?
8. **The drowned prisoners "wake when the fight starts"** needs a wake trigger that the enemy code does not have. Until then they stand watch in their cells.
9. **Proposed, not decided:** widen the Processional (the Depths South east-west run) from 3.4 m to 5 m, so the statue-lined hall can have real statues both sides (D9). That moves the Ritual Chamber 0.8 m north. Without it, the statues stand flat against the walls.
10. **Names** stay suggestions: Brother Crake, the Censor's Cabinet, the Cell-Block Gate.

---

## 5. What this review could not check
- Any test result. Godot was not run, so `fortress_walk_check`, `highcrown_locks_check`, `highcrown_outside_loop_check`, `castle_sight_check`, the FPS views and every acceptance listed for stages 0 to 5 are **taken from the code, not from runs**.
- How the built things look: E1, E3 and the doorway sconces (D1) were not checked on screen.
- The exact ground height at the Midden's east face (x -104..-103 at z -36). It was worked out from `base()` (`highcrown_land.gd:53-95`) without noise (the Midden is in `QUIET`). The mouth has about 1 m of margin either side.
- Whether `_hollow_tower` handles a tower that stands on two ground levels (the Scarp Tower, stage 7). The Gorge Tower only stands on one.
- The other session's Gorge Path on the gorge floor from z 89 to the mouth at z 47 (theirs to verify).
