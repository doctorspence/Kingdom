# Tithelands overhaul: QA report (qa-reviewer, 2026-12-01)

Independent review of the overhaul files listed in the task (builder H-TL3 + lighting). I ran every check myself between 13:10 and 13:44 (EST). **Heads-up:** the builder started a parallel round on grass and ground (no grass on the shrine cobbles, more varied grass) during this review, so findings about grass and ground are marked *may be superseded*. All shots were taken 13:34-13:38. They are in `%APPDATA%\Godot\app_userdata\Kingdom\shots\` (`tto_qa*_*.png`, `qa_tithe_props.png`).

QA-only test files added: `tests/qa_tithe_audit.gd` (shrines, lights and solid bodies of any zone, headless) and `tests/qa_tithe_props.gd` (a close-up render of the camp and hamlet library props, windowed).

## Checks

| # | Check | Command / method | Result |
|---|---|---|---|
| 1 | Import | `--headless --import` | Clean: no parse or script errors from any file |
| 2 | `tithe_overhaul_check` | headless | **PASS** (0 problems). `ITEMS dressing=136 solid=7 lights=9`. `CHECKSUM 3989755483` twice. 0 keep-out violations, 0 sweep hits. The raid march is identical with and without the dressing (same seconds for every raider) |
| 3 | `zone_check`, `camp_check`, `posts_check`, `death_check`, `outpost_check`, `realm_check` | headless | **PASS** each (0 problems) |
| 4 | `sleep_check` | headless | **PASS** (0 failures) |
| 5 | 3-player net check | `tests/run_net_check.ps1` | **PASS**: every RESULT has its expected value (camp claim, raid, revive, loot, stealth, surge). It runs in the sandbox (`combat_test`, which uses the new `shrine.tscn` for its camp), not in the Tithelands |
| 6 | Shrine, every zone | `qa_tithe_audit` on tithelands (incl. Gullet), highcrown, sallow_mire, combat_test | 15 shrines. All have `SpawnPoint` (0, 0.05, 1.6) rot 180 as at HEAD and the Shrine script, so the interaction is unchanged. The new collider (r 0.8, h 2.4) overlaps nothing; the old one (r 0.4) overlapped nothing either. A player capsule fits at every SpawnPoint. A 12-spot walk ring at 1.25 m is clear everywhere except 1/12 at GateYardShrine, which is blocked by something else (the ring ignores the shrine's own size) |
| 7 | Broken references | grep of every `res://` path plus a runtime load (no "missing" warnings in the logs) | 0 missing. Every referenced file exists and is either committed or one of ours |
| 8 | Dependence on the other session | `git diff` of our five edited files; references checked against `git status` | `tithelands.tscn` diff = hook + `patchiness` + cull lists only. `shrine.tscn`, `grass_field.gd`, `grass.gdshader` and `plant_kit.gd` diffs contain only overhaul changes. No file of ours references an uncommitted file of the other session (`tithelands_land.gd` HEAD already has `walls`, `fields` and `woodland`) |
| 9 | Forbidden enemy-post scenes | data grep plus the check's K5 | None used. `enemy_post.gd` matches on file name (`crate.tscn` etc.) and `is Campfire`. Our `.scn` library pieces are neither |
| 10 | Collision / navigation | check sweeps plus the audit's solid list | 11 solid bodies (bench, 3 woodstacks, trough, hitching rail, lean-to poles, 4 lantern posts), all 4.5 m or more off the road and lane lines. Nothing traps a player |
| 11 | Intro cinematic | `visual_intro walls` | 3 trouble spots at world z -477/-390/-353 (Highcrown and crypt segments, not ours). The final "country"/"player" keys run along x ≈ 0 / the player line; our nearest solids (lantern posts) are 8+ m off it |
| 12 | Performance | `perf_zone` x2 normal and x2 `hide:OverhaulDressing,OverhaulLights` at 1920x1080, plus in-run `ab:` | See issue 6. spawn_north is **below budget** (≈88% of baseline) |
| 13 | Lights | audit | 11 overhaul lights; **1 casts shadows** (the camp's `campfire_ring`, untamed, see issue 5). The lantern posts are off by day and on at night, as designed. The zone has 41 non-directional shadowed lights; ShadowBudget keeps 3 at a time |
| 14 | Brief compliance | diff review | Roads, buildings, spawns and triggers were not moved (the hook only adds nodes). No inscriptions or symbols on the shrine. **But faction crosses appear via library props (issue 1)** |

## Issues

1. **Blocker: White Knights red crosses in the camp and the burned hamlet.** `DT19_old_shields` is a white shield with a red cross and `DT18_tattered_cloth` is a white flag on a pole with a red cross (`qa_tithe_props.png`). This confirms the orchestrator's (d) (`shots/s4_camp_wide_day.png`). The builder removed the alehouse crates for exactly this reason, and A10 and "no new canon" apply. Used at `levels/tithelands/overhaul/dressing_camp.gd:41, :50, :54` and `dressing_village.gd:98`. Owner: builder.
2. **Should-fix (may be superseded): rut water reads as rails.** Confirmed (a): `shots/ruts_rain_day.png` shows two continuous, even, hard-edged dark strips. Causes in `ground_ribbons.gd`:
   - The groove centre barely wanders (`:396` `0.78 ± 0.14`).
   - The groove profile is the same Gaussian everywhere (`:404`).
   - `df` is clamped high on most of the road.
   - The water term `smoothstep(level, level + 0.07, …)` (`:152-153`) fills the whole groove length at once with a 7% edge.

   From the gameplay camera the rain ruts barely read (`tto_qa_rain_road_north_day.png`). Owner: builder.
3. **Should-fix (may be superseded): the road is a raised slab.** Confirmed (b). The mesh is built up over the walkable ground: the crown is +0.205 m and the shoulders +0.185 m (`ground_ribbons.gd:407-408`), and the rim is visible above the grass (`tto_qa_road_north_day.png` left edge, `tto_qa_camp_approach_day.png`). Because the ribbon has no collision, players, enemies and existing roadside props stand on the terrain, up to ~20 cm below the visible road surface. This follows from the code; my screenshots could not show the feet clearly, so it needs an in-game look. The ribbon is also wider than the baked road (span 5.2 m vs half-width 2.75), so it climbs onto the green (`tto_qa5_feet_road_day.png` vs `tto_qa6_…`). Owner: builder.
4. **Should-fix: pale discs left of the shrine.** Confirmed (c). They are `ENV23_stone_path_pieces`, near-white cream flags (`qa_tithe_props.png` far right; `tto_qa_shrine_day.png`). Placed by `dressing_spawn.gd:17` (8 around the disc) and `dressing_village.gd:68-69` (door thresholds). They read as white blotches, not worn stone. Darken/tint them or use another piece. Owner: builder.
5. **Should-fix: a lit campfire in the "burned" spot at the camp.** `dressing_camp.gd:60` places `hideout:Camp_Equipment/campfire_ring`. It is a burning fire with smoke and its own omni light (energy 2.96, range 9, **shadow on**), and it is not tamed by `overhaul_lights.gd`. This contradicts the comment ("something burned"), doubles lighting's L8 embers, and is the overhaul's only shadow-casting light. Owner: builder (swap for a cold piece or strip the light), lighting to confirm.
6. **Should-fix: performance at spawn_north is under budget.** Two full runs each: with the overhaul 88.9 / 84.3 FPS, without it 96.1 / 100.6 (≈88%; the plan's budget is ≥90%). Draw calls rise by about 210 (1967 vs 1745). The other spots are within noise: camp_hearth ≈90%, still ≥100 FPS; road_checkpoint and farms show no loss.
   - **Debris batching:** 280 debris instances in **186 MultiMeshes** (`intro.log`: "280 debris in 186 multimeshes"), only ~1.5 instances per draw. The group key (`overhaul_dressing.gd:270`, source × 24 m patch × variant) is too fine.
   - **Fog clearing:** in-run A/B gives OverhaulLights ≈0.5 ms at spawn_north, probably the 50x56 m clearing FogVolume (`lights_data.gd:39`).

   Owners: builder (batching), lighting (fog clearing).
7. **Nit (may be superseded): the night road looks pale salmon** under the player's lantern. It reads like a smooth plastic mound against the blue-lit grass (`tto_qa_spawn_first_night.png`). Owners: builder / lighting.
8. **Info, not ours: raiders often fail to reach the Camp Hearth.** Only 8 of 16 arrive within 90 s, **identically with and without the overhaul** (`toc1` RAID lines). This is a pre-existing raid/pathing matter for the gameplay owner.
9. **Info: the shrine collider is bigger.** It went from r 0.4 / h 1.9 to r 0.8 / h 2.4 (4x the footprint). The new model is ~2.1 m wide, so it matches the look, and check 6 found no overlaps or blocked spawns. It is not literally "unchanged", though; the orchestrator should accept it knowingly.
10. **Nit: no `.gdignore` in `docs/tithelands_overhaul/shots/`.** Godot imports every PNG there (`.import` files appear in `git status`). Other docs shot folders have a `.gdignore`. Owner: builder.
11. **Nit: the `hamlet` spot in `tests/visual_tithe_overhaul.gd` puts the camera inside a ruin wall** (`tto_qa_hamlet_day.png`). Owner: builder.
12. **Nit:** the shrine flame (a `SphereMesh`, `shrine.tscn`) reads as a pale egg inside the new roofed niche. `BN07_body_under_cloth` (`dressing_camp.gd`, C8) reads as a large beige lump from the camp path. Owners: lighting / builder.
13. **May be superseded: grass.** Grass grows through the shrine's cobble disc (`tto_qa2_shrine_left_day.png`), and very tall dark blades fill the foreground at the camp and the lanes (`tto_qa_camp_close_day.png`). The builder is already on this.

## Not tested automatically (owner 🧪 suggestions)
- A real 2-player host/join **in the Tithelands**: both peers should see the same props and collide the same. The dressing is deterministic (same checksum on rebuild), but the net check runs in the sandbox.
- The intro with `--intro` to the first frame, by eye.
- Resting, dying and respawning at the Crossroads Shrine in the game.
- Whether feet look sunk into the road (issue 3).

## Verdict
**changes_requested**: issue 1 (faction crosses) must go; issues 2-6 should be fixed or knowingly accepted. Functionally, everything I tested passes: collision, navigation, raid march, shrine function, multiplayer (sandbox) and regression.

---

## Recheck after the builder's fix round (qa-reviewer, 2026-12-01, 14:09-14:35)
Builder summary: `docs/tithelands_overhaul/HANDOFF_BUILDER.md` (Round 2). Shots taken 14:31-14:35: `tto_qac*`, `tto_qar*`, `tto_qan*`, `qa_tithe_props_0..3.png` (all in `%APPDATA%\Godot\app_userdata\Kingdom\shots\`). Camp shots copied to `shots/qa_camp_day.png` and `shots/qa_camp_night.png` (player at (39, 117) looking at (45, 128): lean-to with the CP17 lantern, hearth shrine, clothesline, cooking pot).

### Checks (one at a time)
| Check | Result |
|---|---|
| import | clean |
| `tithe_overhaul_check` | **PASS**. `ITEMS dressing=114 solid=7`. `CHECKSUM 1422383838` twice. Raid times identical to the baseline |
| `zone_check`, `posts_check`, `death_check`, `realm_check` | **PASS** each |
| `camp_check` | the first run **FAILED** one timing line ("dawn sends surviving raiders away") while the machine was loaded; the 2 reruns both **PASS**. It runs in the sandbox, and the only overhaul file it touches (`shrine.tscn`) is unchanged since round 1 → load flake, not ours |
| `qa_tithe_audit` | 5 Tithelands shrines unchanged (SpawnPoint, collider, no overlaps). **0 shadowed overhaul lights** (10 total). Same 11 solids |
| 3-player net check | **PASS** (68 RESULT lines, all expected values) |

### Issues
| # | Status | Evidence |
|---|---|---|
| 1 Red crosses | **Fixed** | No DT18/DT19/DT13 in any data file. `qa_tithe_props_0..3.png` renders **every** library prop the dressing and lights use (69): no cross or faction mark on any of them |
| 2 Rut rails in rain | **Fixed** (by day). Pools are uneven (`ground_ribbons.gd:160-162`, 0.2 edge). `tto_qar_road_north_day.png` / `fix_spawn_rain_day.png` show no rails. At night the two ruts still read as thin even lines (`tto_qan_spawn_first_night.png`): nit |
| 3 Raised slab | **Fixed**. Crown at most +0.08 m (`:417-418`, shoulders 0.05), so feet sink at most ~8 cm. No visible slab rim in `tto_qar_road_north_day.png` |
| 4 Pale ENV23 discs | **Fixed** (ENV23 removed). Nit left: `DT14_stone_piles` is also pale cream (shrine cairn, camp) |
| 5 Lit campfire_ring | **Fixed** (removed; only L8 embers at 0.4 energy remain; 0 shadowed lights) |
| 6 Performance | **Not fixed at spawn_north.** Debris batching is fixed (128 m groups). Interleaved full runs: spawn_north **98.7/96.7 FPS with vs 118.8/117.2 without (≈83%)**, below both budgets (≥90%, and ≥100 FPS where the baseline is ≥110). camp_hearth 124.0/128.4 vs 132.4/135.6 (≈94%) passes. In-run `ab:` at spawn_north says only ~0.4-0.6 ms (dressing 0-0.36, lights ~0.2), but that method drifts with warm-up; the full runs are the plan's method. The grass changes are not included in `hide:`, so their cost isn't in either number |
| 7 Night road pink | **Improved**: greyer under the lantern (`tto_qan_spawn_first_night.png`). Accept |
| 8 Raiders not arriving | unchanged, not ours (identical baseline) |
| 9 Shrine collider | unchanged, accepted |
| 10 `.gdignore` | **Fixed**, but 34 stale `*.png.import` files from before remain in `shots/`. Delete them before committing |
| 11 `hamlet` spot | not rechecked (test-only nit) |
| 12 Flame egg / BN07 lump | unchanged nits |
| 13 Grass | cobble disc now clear (`tto_qar_shrine_day.png`). Camp grass still tall and dark (`qa_camp_day.png`): nit |

### Files safe to commit (ours only; each modified diff re-read, contains only overhaul changes)
Modified: `game/world/grass_field.gd`, `game/world/plant_kit.gd`, `game/world/shrine.tscn`, `levels/common/grass.gdshader`, `levels/tithelands/tithelands.tscn`.
New: `game/world/shrine_wayside.res`, `levels/tithelands/overhaul/` (all), `docs/tithelands_overhaul/` (after deleting the stale `shots/*.png.import`), `tests/tithe_overhaul_check.gd`, `tests/visual_tithe_overhaul.gd`, `tests/visual_tithe_lights.gd`, `tests/qa_tithe_audit.gd`, `tests/qa_tithe_props.gd`, `tools/build_shrine.gd`, `tools/build_dead_trees.gd` (each with its `.uid`).
Not ours, do not stage: `assets/textures_painted/grass/*.import` (modified before this work), every other modified file in `git status`. `AGENT_HANDOFFS.md` has no changes now (clean vs HEAD). No overhaul file references an uncommitted file of the other session.

### Final verdict
**changes_requested, performance only.** Issues 1-5 are fixed and every functional check passes. spawn_north measures ≈83% of its no-overhaul FPS, under the plan's 5.3 budget. Either the builder and lighting cut its cost (the dressing near the spawn, the 50x56 m fog clearing), or the owner/orchestrator accepts it knowingly. If it is accepted, the commit list above is clean.

---

## Round 2 (qa-engineer, 2026-12-03, 18:04-19:30 EST)
Scope: `ROUND2_PLAN.md` items 2-6 plus fence corners and smaller bushes (item 1 was blocked, not built). Every check below was run by me, one at a time where they share the port. **Measuring caveat:** other agents' Godot checks (`fortress_walk_check`, `castle_sight_check`) ran on the PC during part of this, so frame-rate numbers carry about ±8% noise. QA-only test files added: `tests/qa_tithe_walls.gd` (headless: old vs new wall runs, slumps, stone vs colliders, `raid` = raid march with the new walls vs HEAD's walls) and `tests/qa_tithe_r2.gd` (windowed: load time, every overhaul node's KeepOut violations and solid bodies, the Shrubs thinning audit; fails on floating shrubs; `free:Node` = baseline). My shots: `shots/qa2_*.png`.

### Checks
| # | Check | Result | Evidence |
|---|---|---|---|
| 1 | `--headless --import` | **PASS** | exit 0, no error or warning lines |
| 2 | Zone load, windowed 1920x1080, everything on (`qa_tithe_r2`) | **PASS** | All round-2 nodes built **15.8-16.6 s** after the start (3 runs); without the bushes node 14.3 s. **0** "cannot be normalized" lines, no other warnings. The `_stack_roof` flood is gone (cottages build in 2-53 ms each) |
| 3 | `tithe_overhaul_check` | **PASS** (0 problems) | `ITEMS dressing=115 solid=7 lights=9`; `CHECKSUM 2103671395` twice; 0 keep-out, 0 sweep hits; all four raids identical to the no-overhaul baseline (8/16 arrive both ways, same seconds). See issue 8 for what it cannot see |
| 4 | KeepOut of every round-2 node, windowed (`qa_tithe_r2`) | **PASS** | violations 0 for all 7 nodes (the headless check can't see walls, cottages, bushes, crows) |
| 5 | `qa_tithe_audit` | **PASS** | 5 Tithelands shrines unchanged; **0 shadowed** overhaul lights (10 total) |
| 6 | `qa_tithe_props` | **PASS** | 4 pictures, every library prop: no cross, heraldry or mark. The new procedural cloth (ale-stake strip, sacking, flap, rag) is plain brown/grey by code (`r2_cottages.gd:398, 482, 564, 589, 628, 673`); the ale-stake has no sign or words |
| 7 | `zone_check`, `camp_check`, `posts_check`, `death_check`, `realm_check`, `outpost_check` | **PASS** each | `PASS: 0 problem(s)` |
| 8 | `sleep_check` | **PASS** | `SLEEP CHECK PASSED (0 failures)` |
| 9 | 3-player net check | **PASS** | 68 RESULT lines (same as round 1), every `=PASS`, raid/claim/revive/loot as before, no ERROR lines. It runs in the sandbox |
| 10 | Crows: local only | **PASS (code)** | `r2_crows.gd`: no RPC, no synchronizer, no `multiplayer` call except reading `is_multiplayer_authority()` (:204) to pick local players; seeded per-flock RNG; off in headless. Not testable on a real 2-PC game here |
| 11 | Stone walls: colliders vs stones (`qa_tithe_walls`) | **PASS** | 230 boxes, **0** collider tops > 0.4 m above the stones (no invisible walls). Every slump's collider follows its lowered height (A west 0.66 m, A south 0.75, B 0.74/0.74, C planks 0.80, RW2 1.10 above ground) and the three fallen runs are open |
| 12 | Wall changes outside the slumps | **mostly PASS** | Only 1.5 m changed outside the slump circles, nothing raised; see issue 4 |
| 13 | Other zones using `stone_walls.gd` | **PASS** | Only `tithelands.tscn` uses it (`tools/relayout_tithelands.gd`, `tools/route_check.gd` only name it) |
| 14 | New wall openings | **PASS** | Fallen runs only in fields C (west) and D (west, north), 110+ m from the hearth, beyond the 70-90 m raid spawn ring, inside the zone; nothing gated sits in those fields. Lowered walls (0.66-0.8 m colliders) can now be jumped (jump 1.1 m, `player_tuning.gd:69`) but only into open fields |
| 15 | Raid march with the new walls vs HEAD's walls (`qa_tithe_walls raid`) | **PASS by the plan's rule, not identical** | Same raiders arrive with both walls (8/16); bearings 253/324/22 identical to the frame; on bearing 119 two raiders arrive **1.6 s sooner** with the new walls (32.3/35.6 s vs 33.9/37.2 s with HEAD walls), most likely the re-cut collider boxes on the pasture B wall. Nobody is lost or slower. My strict test (0.5 s) reports this as FAIL, which also shows it can fail |
| 16 | Bushes vs Shrubs/BakeCache | **PASS / see issue 1** | `plant_scatter.gd` builds a new MultiMesh from the cached buffer each load (the cache stores the unthinned placement first), Shrubs sits before OverhaulBushes in the tree so its deferred build runs first, the nodes are never re-readied. Measured: 399 of 1198 zeroed (33%, one thinning; two would be ~56%). Shrubs never collide; seeded; same on every peer |
| 17 | Solid things | **PASS** | Only new solids: RickC1 (-61,129), RickC2 (-66,124), RickD (-41,46) (cylinders, also headless). Cottages, walls, hedges, bushes, crows: no colliders |
| 18 | Intro camera path | **PASS (data)** | Every round-2 node runs KeepOut (incl. the corridor) with 0 violations; no solid within 20 m of the corridor. Not watched by eye |
| 19 | Perf (below) | **PASS within noise**, one weak spot | |

### Performance (perf_zone, 1920x1080, best-of-4 windows; warm-up run discarded)
"Hidden" = `hide:` of all 7 overhaul nodes (bushes' Shrubs thinning stays). "Not built" = their `terrain` set to null before load, lights and crows hidden.
| Spot | With (A1 / A2) | Hidden (B1 / B2) | Not built | Ratio (means) |
|---|---|---|---|---|
| spawn_north | 88.9 / 86.7 | 81.5 / 95.9 | 91.2 | **99%** (worst pair 90%) |
| spawn_south (over fields A/B) | 132.5 / 127.5 | 136.2 / 148.3 | 147.1 | **91%** (worst pair 86%) |
| camp_hearth | 124.8 / 105.0 | 103.1 / 124.5 | 116.1 | **101%** |
| road_checkpoint | 98.0 / 95.3 | 91.0 / 96.6 | 98.0 | **102%** |
| farms (field D / Farm1 side) | 107.2 / 119.8 | 130.6 / 133.6 | 131.0 | **86%**, but its own in-run A/B says the whole overhaul costs -0.04 ms (121.7 FPS): noise |

Draw calls at spawn_north: 1892/1906 with vs 1744/1743 hidden (**+150**); primitives +60-90k. By node (`drawcalls`): OverhaulDressing 81, OverhaulLights 64, **OverhaulCottages 26** (budget 25); fields, walls, bushes and crows each fall under the breakdown's threshold. Triangles: Dressing 82k, Walls 44k, Fields 43k, Bushes 21k, Cottages 5k. Per-node in-run A/B (4 spots) is within ±0.6 ms noise for every node; the one cost that repeats everywhere is **crows' processing, 0.17-0.24 ms/frame** (CPU, `proc=OverhaulCrows`). The specialists' "83→70 / 83→73" did not reproduce. Biggest offenders by size: round-1 dressing + lights draws (145 at the spawn), then walls/fields triangles; the old Shrubs (8.2 M triangles zone-wide) cost the same as before because thinned shrubs are zero-scaled, not removed (issue 1).

### Issues
1. **Should-fix: thinned old shrubs float, everywhere in the zone** (owner env-B, environment-artist). `qa_tithe_r2`: **225 of the 799 kept Shrubs have their base 0.1-0.37 m above the ground; 0 without OverhaulBushes** (`free:OverhaulBushes`). Cause: `r2_bushes.gd:121-124` scales each instance's basis about its origin, which is not the plant's base, so shrinking lifts it. Also: `_thin_old_shrubs` (`:89-126`) thins **all 1198** zone shrubs (examples at (-162,-163), (88,-147)), far outside the overhaul `AREA` (`:23`) - wider than the brief allows; and removed shrubs are zero-scaled, still drawn (shrub_02 parts are 5-9k triangles each), so the thinning saves nothing. Fix: scale about the base, limit to `AREA`, drop removed instances (`visible_instance_count` after compacting the buffer).
2. **Should-fix: hurdle/plank repairs taller than their collider** (owner arch, architecture-artist). The repaired slumps lower the collider (tops 0.74-0.80 m) but the hurdle is built to full height (`r2_walls.gd:444-445`, top ~0.98 m) and the planks to ~1.0 m (`:475-480`). With a 1.1 m jump, a player can pass through the top 20-25 cm of a visible repair. Fix: keep the collider at full height where a repair stands (SLUMPS share 1.0 for those four, keep the visual dip) or add a box to the repair.
3. **Should-fix: Farm1 is "fled" but lit at night** (owner light, lighting-atmosphere-artist). `lights_data.gd:60` gives Farm1 (-46,84) window pools; `qa2_farm1_night.png` shows it glowing warm while its chimney is cold (6.4/6.6). Remove it from `WINDOW_HOUSES`. Its baked panes also glow (not ours): technical-director to decide.
4. **Nit: side effects of splitting wall runs** (owner arch). (a) `stone_walls.gd:202-206` restarts piers at each run, so RW2 gained two piers hard against the slump (`qa2_close_rw2_day.png`). (b) SLUMP RW1 (-4.72,131) sits in a gap that already existed at HEAD (no wall within 3.5 m): that entry changes nothing. (c) The field C planks slump drops a 1.25 m stub beside the gate (-53.9..-54.4, 121.3..121.8): that gate is now ~4.75 m wide, not 3.5. Harmless, but not as planned. (d) `SLUMPS` is Tithelands data inside a shared `game/world` script; fine while only this zone uses it.
5. **Nit: the ale-stake reads as a toy** (owner arch): a pale pole with a bright mint low-poly ball (`r2_cottage_alehouse_day.png`, `qa2_alehouse_night.png`). Darker wood, a rougher, duller bush.
6. **Nit: RickA** (owner env-B): non-solid by the technical-director's decision, but at 3+ m it is easy to walk into, and its dome reads as a smooth brown mound (`qa2_rain_hurdle2_day.png`).
7. **Nit: crows at night** read pale grey against the sky when circling (`qa2_fieldA_night.png`) (owner crows, creature-enemy-artist). By day they read as black birds on the gallows beam (`qa2_fieldA_day.png`).
8. **Info, test gap** (owner technical-director, `tests/tithe_overhaul_check.gd`): its round-2 KeepOut count is empty headless for walls, cottages, bushes and crows (they skip in headless), and its sweeps only report hits from Dressing/Lights (`:131`), so the ricks are never swept. My windowed `qa_tithe_r2` covers KeepOut (0), and the ricks are 30+ m from every sweep line.
9. **Info:** cottage foundation moss (plan 3.3) is switched off (`r2_cottages.gd:291-293`) after it built non-finite geometry and hung the load; that acceptance item is not delivered.

### Not tested (owner 🧪)
A real 2-PC game in the Tithelands (crows lifting differently per player is by design); cloth sway and crow flight in motion (only stills); the intro by eye; how the fields and hedges feel to walk through.

### Verdict
**changes_requested**: no blockers, every functional check passes and the frame rate is inside the budget within the noise. Fix issues 1-3 (floating shrubs zone-wide, repairs taller than their collider, the lit fled farm); 4-7 are nits.

### Files safe to commit (round 2; each modified diff re-read: round-2 changes only)
Modified: `game/world/stone_walls.gd`, `levels/tithelands/tithelands.tscn` (5 nodes + cull lists only), `levels/tithelands/overhaul/{overhaul_dressing,overhaul_lights,lights_data,ground_ribbons,dressing_spawn,dressing_village}.gd`, `tests/tithe_overhaul_check.gd`, `tests/visual_tithe_overhaul.gd`, `docs/tithelands_overhaul/QA_REPORT.md`.
New (each `.gd`/`.gdshader` with its `.uid`): `levels/tithelands/overhaul/{r2_fields,r2_walls,r2_cottages,r2_crows,r2_bushes,fence_run,dressing_r2_fields,dressing_r2_walls,dressing_r2_cottages}.gd`, `levels/tithelands/overhaul/materials/{light_pools,distant_life}.gd`, `levels/tithelands/overhaul/r2_arch/` (all), `levels/tithelands/overhaul/r2_plants/` (all), `tests/visual_tithe_crows.gd`, `tests/qa_tithe_walls.gd`, `tests/qa_tithe_r2.gd`, `docs/tithelands_overhaul/ROUND2_PLAN.md`, `docs/tithelands_overhaul/shots/r2_*.png`, `docs/tithelands_overhaul/shots/qa2_*.png`.
Not ours, do not stage: `tithelands_land.gd`, `outpost_layout.gd`, `game/world/outpost.gd`, `plant_scatter.gd` (unchanged), every other entry in `git status`, and the other session's staged deletions in the index.

### Recheck (2026-12-03, after the owners' fixes)
| # | Item | Result | Evidence |
|---|---|---|---|
| R1 | Bushes: 0 floating/sunk, thinning only in AREA, removed instances dropped, deterministic, safe with BakeCache | PASS | `qa_tithe_r2`: Shrubs 1111 instances, 0 zero-scaled, 0 floating, 0 sunk; inside AREA kept/removed/shrunk 190/87/161; same counts on reload (cache path). Scales about the base (`r2_bushes.gd`), seed fixed |
| R2 | Walls: repair colliders match visible tops | PASS | `qa_tithe_walls` PASS; hurdle/plank collider tops 0.99-1.00 m (SLUMPS share 0.8) |
| R3 | RW2 piers | nit, unchanged | `qa2_recheck_rw2_day.png`: still two piers beside the slump |
| R4 | Foundation moss back, load time, warnings | PASS | windowed load 14.7 s, 0 "cannot be normalized"; moss visible |
| R5 | Ale-stake look | PASS | `qa2_recheck_alestake_day.png`: dark pole, duller bush |
| R6 | Farm1 dark at night | looks PASS, **code FAIL** | `qa2_recheck_farm1_night.png` dark; but see blocker R-B1 |
| R7 | Crows | PASS by day; night inconclusive | `qa2_recheck_crows_day_sky.png`: black silhouettes against the sky; at night perched birds are faint specks (`qa2_recheck_fieldA_night.png`) |
| R8 | tithe_overhaul_check | PASS | 0 problems; checksum stable; keep-out 0; sweeps 0 blocked; raids identical to baseline at all 4 bearings (2/4, 4/4, 1/4, 1/4) |
| R9 | qa_tithe_audit, qa_tithe_props | PASS | audit exit 0 (0 of 10 shadowed); props 4 pictures |
| R10 | zone_check, camp_check, realm_check, sleep_check | PASS | each "PASS: 0 problem(s)" / sleep PASSED |
| R11 | 3-player net check | PASS | 68 RESULT lines, 21 =PASS, no ERROR, =FAIL or timeout |
| R12 | Perf A/B spawn_north (in-run `ab:`) | PASS within noise | 77.5 FPS best (busy PC), every overhaul node ±0.35 ms, crows' processing 0.18 ms; but the run logged 2824 script errors (R-B1) |

**R-B1 Blocker: Farm1 lamps are freed while WindowLights still holds them** (owner light, lighting-atmosphere-artist). `overhaul_lights.gd:359-363` calls `queue_free()` on OmniLight3Ds owned by `DayNight/WindowLights`, whose `_process` (`game/world/window_lights.gd:22-24`) still loops over them in `_lights` with no validity check. Result: `SCRIPT ERROR: Invalid assignment of property or key 'visible' ... previously freed` at `window_lights.gd:23` **every frame**: 89 in a `qa_tithe_r2` run, 745 in a shot run, 2824 in the perf run (0 in the round-2 perf run before this fix). The error aborts the loop, so every lamp after the freed one in the list also stops following day/night, and printing an error each frame costs frame time. ShadowBudget is safe (it checks `is_instance_valid`); DistanceCull doesn't list DayNight. Safe fix, either: (a) before freeing, remove the lamp from WindowLights' list (`wl._lights.erase(l)`), or better, give WindowLights a small `remove_near(pos, r)` method; or (b) don't create them: have WindowLights skip panes near Farm1, e.g. with a skip list the overhaul sets before WindowLights' 0.5 s scan. Setting `visible=false` or energy 0 alone does not work, because WindowLights overwrites both every frame. The `window_lights.gd` change needs its owner's agreement (shared system).

Remaining nits: RW2 piers (4a), field C gate width (4c), RickA (6), crows at night (7).

**Final verdict: changes_requested.** One blocker (R-B1); everything else passes. After R-B1 is fixed, rerun `qa_tithe_r2` and grep its log for `SCRIPT ERROR`; that count should be 0.

Files safe to commit: unchanged from the list above, plus `docs/tithelands_overhaul/shots/qa2_recheck_*.png`. `overhaul_lights.gd` only after R-B1 is fixed.

---

## Round 3 (qa-engineer, 2026-12-04/05)
Scope: `ROUND3_PLAN.md` T1-T8. Every check below was run by me in the r3 worktree, one at a time. **Measuring caveat:** the PC ran several other Godot sessions throughout; frame rates were about half of round 2's (spawn_north ~45 FPS vs ~90) and load times swung 13-25 s with the same build, so the perf and load numbers carry large noise. QA-only test files added: `tests/qa_tithe_r3.gd` (windowed: load time incl. OverhaulVerges, every overhaul node's KeepOut/solids/lights/particles, the relief recomputed from the terrain's own masks and checked at every protected area, slopes with/without the relief, intro camera clearance, dressing items on uneven relief, the old Shrubs structure), `tests/qa_tithe_r3_raid.gd` + `tests/qa_tithe_norelief_land.gd` (raid march on the bare zone with/without the relief, no game file edited). Shots: `shots/r3_qa_*.png`, after pair `shots/r3_after_spawn_north_{day,night}.png`.

### Checks
| # | Check | Result | Evidence |
|---|---|---|---|
| 1 | `--headless --import` | PASS | exit 0, no error lines |
| 2 | `tithe_overhaul_check` | **PASS** | `ITEMS dressing=123 solid=7 lights=11`; `CHECKSUM 2258033669` twice; keep-out 0; sweeps 0 blocked; raids 2/4, 4/4, 1/4, 1/4 = baseline (largest difference 0.05 s) |
| 3 | Raid march vs the relief (concern a) | **PASS** | `qa_tithe_r3_raid norelief`: same raiders arrive (2/4, 4/4, 1/4, 1/4), the same raiders stop at the same spots (e.g. (29.4,136.3), (103.0,95.7)), times within 0.42 s (bearing 22: 26.75 s without the relief, 27.17 s with). The "raider N did not arrive" lines are old: they appear identically without the relief and without any overhaul node (round 1 and 2 had them too) |
| 4 | `qa_tithe_audit` | PASS | 5 Tithelands shrines unchanged; 12 overhaul lights (+2: camp embers, L9 lantern), **0 shadowed** |
| 5 | `qa_tithe_props` | PASS | 4 pictures saved, exit 0 |
| 6 | `qa_tithe_walls` | PASS | `PASS: 0 problem(s)` |
| 7 | `qa_tithe_r2` | PASS (see issue 1) | 0 violations on all 7 round-2 nodes; but `SHRUBS 0 instances` (the audit can no longer see the old shrubs) |
| 8 | `qa_tithe_r3` | PASS on quiet runs | 0 violations on all 8 nodes incl. OverhaulVerges (158 plants, 36 roots, 50 litter, 12 patches, 3.7k tris, non-solid, no shadows); 0 shadowed lights; 11 particle systems under OverhaulLights. Runs under heavy PC load fail its 20 s load limit (below) |
| 9 | `zone_check`, `camp_check`, `posts_check`, `death_check`, `realm_check`, `outpost_check` | PASS each | `PASS: 0 problem(s)` |
| 10 | `sleep_check` | PASS | `SLEEP CHECK PASSED (0 failures)` |
| 11 | 3-player net check | PASS | 68 RESULT lines, 21 `=PASS`, no ERROR/FAIL/timeout (same as round 2) |
| 12 | SCRIPT ERROR in every log (25 runs) | PASS | 0 |
| 13 | Relief protected areas (concern b) | PASS | Relief alone: 17,745 cells, \|dh\| median 0.055 m, p99 0.35 m, max 0.48 m. **0.000 m** at the spawn row r4, shrine r6, Camp Hearth r16, all 13 enemy spawn markers in the box r5, within 1 m of every wall line, on every road surface. Hollows reach to 1.5 m of a Places child by design (RoadCart1 0.03 m, ForkSign1 0.06 m). Road shoulders up to 0.11 m |
| 14 | Spawn/shrine slope | PASS (not the relief) | Max 10.5 deg at the spawn row r4 (at (4.7,123.9), the road ditch) and 10.1 deg at the shrine r6 (the paving edge) - identical without the relief (10.51/10.11). The relief adds 0.00 deg there |
| 15 | Bake cache | PASS | The relief changes the terrain key (cache_extra = relief.gd source) and every scatter key includes the terrain key; first load after a change rebuilt (5.2 s), later loads "loaded 365x365 in 52-97 ms". Exported builds bake every time (no source), as before |
| 16 | Other zones (concern c) | PASS (code) | `grass_field.gd`: every new line sits inside `if patchiness > 0.0` (only `tithelands.tscn` sets it), no new RNG draws, `cap` only applied under the gate. `sculpted_terrain.gd`: both hooks gated on `land.has_method(...)`; only `tithelands_land.gd` defines them. Same code path and key for every other zone. Not rendered (by construction identical) |
| 17 | Intro corridor (concern g) | PASS (data) | Relief 0.000 m in x -3..1, z 103..121; up to 0.29 m at (1,70) in the long corridor (8 m off the road, allowed). Intro camera clearance along x -2.8 and x 0: lowest 1.81 m with and without the relief (at the spawn). Verges dropped 11 plants for the corridor; KeepOut 0. Not watched by eye |
| 18 | Floating/buried (concern b) | PASS by eye, list kept | 21 dressing items stand on relief that varies > 0.12 m under their footprint (`qa_tithe_r3` UNEVEN list): the worst are the round-1 trough/hitching post/bucket/hoof tracks on the new stump mound (11,119.5) (0.18-0.32 m), the firewood stack (-12.4,83.6) 0.34 m, branches (-7.5,93) 0.34 m. Close-ups `r3_qa_trough_*`, `r3_qa_firewood_*`, `r3_qa_branches_*`: no visible gap or sunk end. Walls/roads/places are masked to 0; verges, roots, litter and ivy stems sample the ground per vertex/plant; crows' perches sample the ground at the same point as their prop |
| 19 | Debug print (concern f) | FAIL (nit) | `r2_cottages.gd:598` prints "ivy on ... wall" 5 times per load; `r3_verges.gd:348-349` print the road x and tree picks |
| 20 | Load time (windowed 1920x1080) | PASS when quiet, see issue 2 | Every overhaul node built **13.1 / 13.4 s** after the start (quiet runs); 16.1 s (`qa_tithe_r2`); under the later heavy load 24-25 s. Paired, same load: with OverhaulVerges 22.9/19.7 s vs freed 15.4/14.3 s. OverhaulVerges' own build: **3.1-5.1 s every load** (18 runs) |

### Performance (perf_zone, 1920x1080, best of 4 windows; A = all on, B = `hide:` of all 8 overhaul nodes; interleaved A1 B1 A2 B2)
| Spot | A1 / A2 FPS | B1 / B2 FPS | Ratio of means (pairs) | Draw calls A vs B |
|---|---|---|---|---|
| spawn_north | 43.3 / 49.2 | 48.2 / 58.7 | **87%** (90%, 84%) | 2500/2521 vs 2317/2335 (**+183**; round 2 was +150, so round 3 adds ~+33) |
| camp_hearth | 36.2 / 44.7 | 44.7 / 51.2 | **84%** (81%, 87%) | 1312/1345 vs 1233/1226 (+80..119) |
| road_checkpoint | 43.0 / 44.9 | 49.1 / 41.6 | **97%** (88%, 108%) | 1814/1828 vs 1752/1768 (+62) |
| spawn_south | 56.1 / 68.1 | 60.7 / 76.9 | 90% | 776 vs 705 |
| farms | 42.5 / 58.4 | 50.9 / 40.8 | 110% | 1621/1651 vs 1484/1490 |

Same-run A/B (`ab:`, whole overhaul hidden and shown, measured twice per run): spawn_north 2.10 ms of 18.7 (89%) then -0.28 ms; camp_hearth 0.52 ms of 16.3 (97%) then 1.71 ms of 18.6 (91%). Single nodes jumped ±0.6-7 ms between windows (crows "7.1 ms" in one window, -0.6 ms in the next): the PC load swamps the signal. Draw calls by node at spawn_north: OverhaulDressing 75, OverhaulLights 58, OverhaulCottages 30 (round 2: 81/64/26); OverhaulVerges below the breakdown's threshold. **Verdict on perf: not proven either way.** The means are 84-97%; at spawn_north and camp_hearth they fall under 90%, but every pair spread (81-108%) is wider than the gap. Re-measure on a quiet PC before calling it.

### Visual review (gameplay camera, against round 2 `qa2_*`/`fix_*` and the before pair)
- **Spawn north** (`r3_after_spawn_north_day/night`, `r3_qa_spawn_first_*`): the black rut "rails" are gone; the road reads as an earth track with gravel speckle; no tall grass in the foreground; the two dead trees give a mid-ground silhouette right of the road by day (weak, deep in fog). Night: moonlit road, but the lantern light turns the road speckle orange-pink and busy. Rain day: shrine paving shines, the shoulder darkens a little.
- **Road north** (`r3_qa_road_north_*`): dead tree + tipped cart + lantern compose well. **Hard-edged dark green flat polygons** lie on the pale shoulder (also in `r3_dress_cart_day.png`; not in round 2's `r3_audit_road_mid_day.png`). Issue 4.
- **Verges** (`r3_qa_verge_e_*`, `r3_qa_lantern_night`): wildflower clumps read well; the foxglove reads as an upright stick of orange beads; dock leaves show a knitted/dither pattern up close and read as black blades from 5 m (`r3_qa_trough_day`).
- **Village** (`r3_qa_villageS_*`): new chimney smoke is thin and leaning (good), ivy reads as large flat cut-out leaves (also `r3_cottage_hamlet_nw_day.png`), roof moss visible.
- **Camp** (`r3_qa_camp_approach_*`): shelters readable from the approach; short trampled grass round the hearth.
- **L9 lantern** (concern e, `r3_qa_lantern_night`): from the road at (0.5,84) the post, arm and light pool read clearly; the bush row hides it only from the west side. Acceptable.

### Issues
1. **Should-fix (verified): the round-2 shrub thinning does nothing any more** (owner env-B, `overhaul/r2_bushes.gd:96`). `_thin_old_shrubs` walks only the direct children of `Shrubs`; since `plant_scatter.gd:58-63` loads its build from the BakeScene cache, the MultiMeshes sit one level down under `BakedPlants`. Measured: `OverhaulBushes: old Shrubs [kept, removed, shrunk] = [0, 0, 0]` on every load, Shrubs has 1226 full-size instances (248 near the overhaul area) on top of the new bushes. Not caused by round 3 (the scene cache came in with commit 046991d), but it undoes round-2 issue 1's fix. Fix: walk `node.find_children("*", "MultiMeshInstance3D", true, false)`; `qa_tithe_r2` SHRUBS counting needs the same change (QA will do that).
2. **Should-fix: OverhaulVerges costs 3.1-5.1 s on every load** (owner env-B, `overhaul/r3_verges.gd` `_build`). 158 plants and 3.7k triangles, rebuilt each time (reads 1677 tree colliders, runs Rules per plant). Load is still ~13 s on a quiet PC, but this is the largest new load cost. Cache the result (BakeCache keyed on the terrain key, like the other scatters) or cut the tree scan to the verges' area.
3. **Nit: stale AVOID list** (owner env-B, `overhaul/r3_verges.gd:29-32`): it keeps plants off the plan's prop spots ((7.5,90), (-8,82), (9,78), (8,74)), but env-C moved the props to (14.4,83.4), (-7,86), (15.2,79), (14.2,73.4). KeepOut still passes; plants may clip into the cart/trees. Use the real positions (read them from `dressing_r3_roadside.gd`).
4. **Should-fix (visual): hard-edged dark green patches on the road shoulders** (owner env-A, suspected `overhaul/ground_ribbons.gd` road shader "tongue" + hashed rim). Flat polygons with sharp outlines on the pale shoulder (`r3_qa_road_north_day.png` bottom right, `r3_dress_cart_day.png` right). Soften the tongue mask or keep it inside the ribbon's alpha.
5. **Nit (visual): foxglove and dock** (owner env-B, `overhaul/r3_plants/r3_atlas.gd:66` foxglove card): foxglove reads as an orange bead stick, dock as dithered black blades.
6. **Nit: debug prints** (arch `r2_cottages.gd:598`; env-B `r3_verges.gd:348-349`). Remove.
7. **Nit: stump mound under round-1 props** (owner env-A, `overhaul/r3_ground/relief.gd:18`): the mound moved to (11,119.5) sits under the trough, hitching post and bucket (`dressing_spawn.gd:45-47`, relief range 0.18-0.32 m under them). No gap seen in `r3_qa_trough_*`, but a "tree-stump mound" under a trough has no reason; move it 3 m clear or mask it with the dressing items' footprints.
8. **Info, concern d** (owner env-C, `dressing_r3_roadside.gd:13-14`): the two dead trees are scaled 1.9/1.75, so the dressing's default turns their shadows on (taller than 2.5 m), which adds shadow-pass draws. I could not isolate env-C's +16 under this load; suggest `"shadow": false` on both (they stand in fog). Round 3 total at spawn_north is ~+33 draw calls vs the items' combined budget of +32.
9. **Info:** the "Old Wenna" world label still shows at the right edge of the spawn view (noted in the audit).

### Not tested (owner playtest)
A real 2-PC game; the intro by eye; smoke, crows and rain in motion (stills only); how the relief feels to walk on; perf on a quiet PC (the numbers above are too noisy to pass or fail the 90% rule).

### Verdict
**changes_requested.** Every functional check passes (overhaul check, raids identical with and without the relief, posts, camp, zone, realm, sleep, death, outpost, net, 0 SCRIPT ERROR), the relief is exactly 0 on every protected area, and the gates leave other zones untouched. Fix issues 1, 2 and 4; 3, 5-8 are nits. Perf must be re-measured on a quiet PC (current means 84-97%).

### Round 3 recheck (qa-engineer, 2026-12-05, after the owners' fixes)
The PC was much quieter this time (spawn_north ~90 FPS, as in round 2). QA test change: `tests/qa_tithe_r2.gd:99` now walks Shrubs recursively (the build sits under the BakeScene holder), so its SHRUBS line counts again.

| # | Item | Result | Evidence |
|---|---|---|---|
| RC1 | Import, parse errors (r3_atlas.gd 135/138) | PASS | `--headless --import` exit 0, no error lines; **0 SCRIPT ERROR / parse error in all 22 recheck logs** (zone loads, checks, shots) |
| RC2 | `tithe_overhaul_check` | PASS | `ITEMS dressing=123 solid=7 lights=11`; `CHECKSUM 5075401` twice; keep-out 0; sweeps 0 blocked; raids 2/4, 4/4, 1/4, 1/4 = baseline to the frame (bearing 22 now 26.98 s both ways: the moved mound) |
| RC3 | `zone_check` | PASS | `PASS: 0 problem(s)` |
| RC4 | Shrub thinning (issue 1) | **FIXED** | `OverhaulBushes: old Shrubs [kept, removed, shrunk] = [190, 87, 161]` on cold and cached loads; `qa_tithe_r2`: `SHRUBS 1139 instances, 0 scaled to zero, 0 bottoms > 0.1 m above the ground, 0 sunk`, `PASS: 0 problem(s)` |
| RC5 | `qa_tithe_r3` | PASS | 0 violations on all 8 nodes; relief still 0.000 on every protected area; UNEVEN list down from 21 to 18 (trough, bucket and hoof tracks gone; hitching post 0.18 m) |
| RC6 | 3-player net check | PASS | 68 RESULT lines, 21 `=PASS`, no ERROR/FAIL/timeout |
| RC7 | Verges cache and load time (issue 2) | **FIXED** | Cold (r3_verges cache moved aside): verges built in 6.3 s, all nodes built **19.9 s** after the start. Cached: verges **25 ms**, all nodes built **14.0 s** (`qa_tithe_r2` 14.4 s). Key covers the verge/plant/keep-out/dressing scripts and the terrain key. Small gap: tree positions come from Woods/Oaks settings in `tithelands.tscn`, which the key does not include (a tree re-scatter would need a cache clear) |
| RC8 | AVOID from `dressing_r3_roadside.gd` (issue 3) | FIXED (code) | `r3_verges.gd:68-79` reads the items and debris discs |
| RC9 | Debug prints (issue 6) | FIXED | the "ivy on ..." and road-x/tree-pick prints are gone; the one-line build summaries remain (as in round 2) |
| RC10 | Dead-tree shadows (issue 8) | FIXED (code) | `"shadow": false` on both (`dressing_r3_roadside.gd:13-14`); spawn_north overhaul draw calls now +150..+180 (was +183..+186) |
| RC11 | Mound under the trough (issue 7) | FIXED | mound now at (-27,113) (`relief.gd:18`); trough/bucket no longer on uneven ground |
| RC12 | Green patches on the shoulder (issue 4) | **NOT FIXED, owner corrected** | Still there (`r3_qa_recheck_road_north_day.png`, `r3_qa_recheck_shoulder_day.png`). They stay with OverhaulVerges hidden and vanish with OverhaulDressing hidden, and the tongue shader change did not remove them: they are most likely the round-1 **"plant:dock" debris lines on the Tithe Road shoulder** (`dressing_village.gd:110, :114`, 3.3-5 m from the centre), low flat rosettes that now show hard and dark against env-A's paler shoulder. Owner: env-C (data owner of `dressing_village.gd`), with env-A for the shoulder contrast. Nit, not a blocker |
| RC13 | Foxglove (issue 5) | r3 plants FIXED; **the bead stick is round 1** | The new verges foxglove reads as a purple/pale-green spike (`r3_qa_recheck_shoulder_day.png`). The orange bead stick with a black disc under it (`r3_qa_recheck_foxglove_day.png`) stays with OverhaulVerges hidden and vanishes with OverhaulDressing hidden: it is round-1 dressing (likely `dressing_village.gd:125` "plant:foxglove" line), not env-B's. I had mis-assigned it. Dock leaves in the verges still show a knitted/dither pattern up close (nit, env-B) |

**Perf A/B** (perf_zone, 1920x1080, best of 4 windows, interleaved A = all on / B = 8 overhaul nodes hidden):
| Spot | A FPS | B FPS | Ratio | Draw calls A vs B |
|---|---|---|---|---|
| spawn_north | 91.8 / 86.2 / 91.8 / 87.1 | 47.5 (outlier, a spike from another session) / 93.0 / 94.6 / 92.6 | **95.5%** without the outlier (pairs 93%, 97%, 94%) | 2505-2535 vs 2342-2358 (+150..+180) |
| camp_hearth | 98.9 / 99.4 | 101.2 / 98.9 | **99%** | 1326-1329 vs 1261-1395 |
Noise: B1 at spawn_north halved (47.5) while its neighbours were 86-94, clearly another program; the other runs agree within ±4%. Both spots now pass the 90% rule with margin.

**Shots:** `r3_after_spawn_north_{day,night}.png` re-taken with the exact plan command (road as earth track, no black rails, dead-tree silhouettes right of the road); `r3_qa_recheck_{road_north,shoulder,foxglove,verge_e}_day.png`.

**Recheck verdict: approved.** Issues 1, 2, 3, 6, 7, 8 are fixed; perf passes (95.5% / 99%); load 14.0 s cached, 19.9 s on the first load after a verges change. Left as nits for a later pass: the round-1 dock rosettes on the shoulder and the round-1 foxglove bead stick (env-C, `dressing_village.gd`), and the dithered verge dock leaves (env-B).

## Round 4 (qa-engineer, 2026-12-10)
Scope: `ROUND4_PLAN.md` items A (perched crows), B (life), C (sound and sliders), D1 (env-D), the dressing and lighting fixes from `ROUND4_AUDIT.md`, and the TD's scene wiring. Every check below was run by me in the r4 worktree, one at a time. **Baseline:** a copy of the worktree in my scratch folder with every changed game file put back to `origin/main` (= round 3) and the round-4 files removed (`.git` not copied; nothing in the repo touched), so "round 3" numbers below are from today, same PC, same caches. **PC load:** besides mine, only the idle Kingdom-CombatLab editor and two stale 3 MB `ambience_check` processes ran; perf numbers are steady this time (repeat runs agree within 1-2%).
QA-only test files added: `tests/qa_tithe_r4.gd` (windowed: load time; KeepOut/bodies/shadowed lights of every overhaul node; every perched crow's height over the ground and over the first collider, distance to shrines and roads; small birds and hares vs roads and shrines; moths vs shrines and the shrine candles; flies vs shrines; day / night / Gullet switches of the crows, life and sound layers; every audio player's bus; a crow take-off, a small-bird flush and a hare bolt), `tests/qa_tithe_r4_perf.gd` (windowed same-run perf probe that also switches off the day window lamps, which no `hide:` list reaches), `tests/qa_tithe_r4_imgdiff.gd` (pixel diff of two pictures).

### Checks
| # | Check | Result | Evidence |
|---|---|---|---|
| 1 | `--headless --import` | PASS | exit 0, no error lines |
| 2 | SCRIPT ERROR / Parse Error, terrain rebuild loop | PASS | 0 in every game log (40+ runs). Exactly one `SculptedTerrain: loaded 365x365` per Tithelands load, no Jolt body overflow (the 2 "Jolt" lines in realm runs are RID leaks at exit, identical on the round-3 copy) |
| 3 | `tithe_overhaul_check` | **PASS** (twice) | `ITEMS dressing=124 solid=7 lights=12`; `CHECKSUM 2937073681` twice; keep-out 0; sweeps 0 blocked; raids with = without the dressing to the frame, `0 worse` |
| 4 | Raiders vs round 3 (the builders' "2 worse") | **PASS, not reproduced** | Round-3 copy today: arrived 0/4, 4/4, 1/4, 3/4. Round 4: 0/4, 4/4, 1/4, 3/4, identical to the hundredth of a second (run 2 matches round 3 exactly; run 1 differed only in bearing 22 raider 3: 44.68 s vs 45.03 s, i.e. faster). The same raiders stop at the same spots ((29.4,136.3), (103.0,95.7), (102.6,160.0)). The round-3 report's "2/4, 4/4, 1/4, 1/4" predate the main merge (main changed enemy placement on slopes). No new item blocks or slows a raider: every new dressing item is non-solid (solid count still 7), the life/crow/sound nodes have 0 bodies |
| 5 | `zone_check`, `camp_check`, `posts_check`, `death_check`, `realm_check` | PASS each | `PASS: 0 problem(s)` |
| 6 | `audio_check`, `sound_check`, `ambience_check` | PASS each | `PASS: 0 problem(s)`; ambience_check 61 `ok` lines, 0 FAIL |
| 7 | `qa_tithe_audit` | PASS | 13 overhaul lights (+1: the day fill), **0 shadowed**; solids unchanged |
| 8 | `qa_tithe_walls`, `qa_tithe_props` | PASS | `PASS: 0 problem(s)`; 4 pictures |
| 9 | `qa_tithe_r2`, `qa_tithe_r3` (windowed) | PASS | 0 violations; QA_R3 PASS; round-2/3 nodes built 14.3 / 13.3 s |
| 10 | `qa_tithe_r4` (new) | **FAIL (1)**, see issue 2 | 0 keep-out on all 11 overhaul nodes, 0 bodies on the 3 new nodes, 0 shadowed lights; flies 0.0 m from the Camp Hearth shrine |
| 11 | 3-player net check | PASS | 68 RESULT lines, 21 `=PASS`, as in round 3. Run 1 printed one `[b] ERROR: 2 resources still in use at exit`; run 2 clean (exit-time leak, not reproduced) |
| 12 | Other zones unchanged | PASS | `visual_world_terrain` shots on the round-3 copy and on round 4: `h01_camp_to_castle` mean pixel difference 0.01/255 (identical); `h06_bailey_to_keep` 1.23/255 and `m01_stair_foot_back` 0.07/255, both inside the noise of two round-4 runs of the same view (1.78 and 0.38). Code: `tithe_mode` and `rain_dark` default 0 = old formula; only `tithelands_land.gd` and `GrassField` with `patchiness > 0` set them |
| 13 | Load time (windowed, cached) | PASS | Round-3 nodes built 13.6-13.8 s after the start on both the round-3 copy and round 4 (4 runs). OverhaulLife is ready 3.6 s later (17.4-18.0 s) only because it builds after the Gullet rock; its own build is 340-360 ms in one frame during the loading phase. Loading is not longer |

### Audio (item C)
- Sliders: each of Master/Music/Effects/Ambience/Interface moves only its own bus (ambience_check, -14 dB on the moved bus, others unchanged); values save and come back through `Audio.load_saved`; a keyboard step without a drag is saved 0.6 s later. Both menus use the same panel (`settings_panel.gd`, from `main_menu.gd` and `hud.gd`).
- Buses in the loaded zone (`qa_tithe_r4`): ZoneAudio beds `Ambience` x5, music and boss `Music` x2, OverhaulSounds `Ambience` x6. Every new cue (`crow_takeoff`, `wing_flap`, `bird_flutter`, `owl`, `rabbit_rustle`) is on Ambience. Intro music on Music; the intro **voice-over is on Interface** (builder's choice; the owner may prefer Effects or Master).
- Day: birds 0.36, crickets 0, 1 player playing; night: crickets 1.0, birds 0, leaves 0.65, 4 playing; **Gullet: every layer 0, nothing playing**, take-off sounds suppressed.
- New audio: 12 wav files, **1,862,648 bytes (1.8 MB)**, all synthesised by `tools/synth_ambience.gd`; 4 CREDITS rows cover all 12 (what, path, "computed in code", generator, CC0 1.0, date).
- The owner's `settings.cfg` was intact after every run (ambience_check writes it during the test and puts it back; see nit 10).

### Performance (1920x1080, GTX 1080 Ti)
| Measure | spawn_north | camp_hearth |
|---|---|---|
| perf_zone interleaved A/B, round-4 hide list (A1 B1 A2 B2) | A 85.9 / 89.8, B 92.3 / 98.4 FPS: **92.1 %** | A 113.8 / 113.4, B 127.8 / 131.9: 87.5 % (perf_zone starts measuring before the zone has settled; see the next rows) |
| Same run, settled (perf_zone `ab:` whole hide list, 3 repeats) | 1.96 / 1.02 / 0.99 ms of 9.9-10.8: **~90 %** after warm-up | 0.74 / 0.36 / 0.50 ms of 7.5-8.6: **93-95 %** |
| True no-overhaul (`qa_tithe_r4_perf`: hide list **plus the day window lamps off**), 4 repeats | 1.25 / 1.26 / 1.05 / 1.03 ms of 9.3-9.7: **87.0 / 87.0 / 88.8 / 88.9 %: FAIL** | 0.50 / 0.39 ms of 7.1-7.2: **93.1 / 94.5 %: PASS** |
| Round-3 copy, same-run whole overhaul | 0.62-0.77 ms of 8.6-8.7: 91-93 % | 0.20 ms of 7.3: 97 % |
| Single parts (round 4, settled) | day window lamps **0.33 / 0.44 / 0.44 / 0.33 ms** (13 of 16 WindowLights lamps lit by day); day fill 0.13-0.15 ms (one noisy run -0.09 / +0.56); PerchCrows + Life 0.04-0.07 ms; Dressing 0.42-0.47 ms (round 3: 0.33-0.38) | day lamps -0.04 / 0.17 ms; PerchCrows + Life 0.00-0.03 ms |
| Draw calls | A 2473-2478 vs B 2323-2351 (+127..+150; round 3 +150..+180). Same `spawn_first` view: round-3 copy 2293, round 4 2304 (+11) | A 1268-1270 vs B 1191 (+77) |
The **"1480 -> 2290 draw calls" jump is not real**: the same view draws 2293 on the round-3 copy and 2304 on round 4. The lamps cost pixels, not draw calls: 13 extra unshadowed omni lights (range 7.5) on by day over the village fill the clustered lighting where the spawn camera looks.

### Visual review (gameplay camera; `r4_after_spawn_north_{day,night}.png` with the plan command, `r4_qa_*.png`)
- **Perched crows** (`r4_qa_crow_wall/tree/cart/takeoff`): chunky, dark, readable at 4-14 m; the wall crow stands on the stones, the tree crow on a branch; the take-off (staggered lift, open wings) reads well; at night dark silhouettes on the dead trees. 37 perched (13 wall, 9 ground, 7 tree, 6 fence, 2 cart), largest group 2. Ground crows 0.00 m off the ground (hopping ones excepted). The crow on the village cart rim clips into the side board (nit 8). Wall crows sit 0.05-0.43 m *below* the wall collider top (the collider stands higher than the visible stones; the one checked by eye sits right, the rest not inspected).
- **Small birds, hares, leaves** (`r4_qa_leaves_oak_day`): from 7-11 m I could not find the small birds or the hare in the frame; 21 leaves under the oak are near invisible. Up close (builder's `r4_life_hare.png`) the hare reads pale grey rather than brown (nit 7).
- **Moths** (`r4_qa_moths_lantern_night`): pale specks, visible, but they circle the top of the post about 1 m from the hanging lantern (nit 4). None at shrines (nearest 6.5 m, the camp lean-to lantern; shrine candles 11 m).
- **Flies**: 6 at the scorch (54,136) and 6 **inside the Camp Hearth shrine** (40,128) (issue 2). Not visible by eye in either place (`r4_qa_flies_camp_shrine_day`).
- **Window day glow and fill** (`r4_qa_alehouse_day`): the alehouse framing now reads in warm light; local, not a global brightening. But it costs the perf budget (issue 1).
- **Smoke in fog** (`r4_qa_road_north_day`): the white blobs are gone, but by day the far columns are now invisible rather than darker bands (nit 5).
- **Road**: pale edge strip gone (env-D's `r4_envD_after_zoom_edge`); no green patches seen; the raised smooth slab at the road edge at (6,92) looks the same as round 3 (nit 6).
- **Rain** (`r4_qa_rain_spawn_day`): bare earth and shoulder a little darker, paving shines; modest but present. The test tool still can't show falling rain.
- **Camp from the road** (`r4_qa_camp_approach_day`): the hanging linen on the bare posts gives the camp a silhouette; plain cloth, no marks.
- **Spawn first view**: day almost the same as round 3 (the new path/moss/mud decals are faint from the camera); **new pale white stones** sit on the green and right under the player at `green_oak` (issue 3). Night: the belt-lantern wash (audit item 1) is unchanged (owner decision, not built).
- **Canon**: no crows within 6 m of a shrine (nearest 8.1 m); no moths at shrine candles; no crow cluster (max 2 per perch; the 5 crows on the gallows are round 2's K1, unchanged); no faction marks seen; species are crows, small brown birds, brown hares, moths, flies. **Flies at the Camp Hearth shrine break the guard** (issue 2).

### Issues
1. **Should-fix (verified): spawn_north is under the 90 % perf budget: 87.0-88.9 %** (owner: lighting, `overhaul/overhaul_lights.gd` `_find_day_lamps` / `_process` and `overhaul/lights_data.gd` `WINDOW_DAY`). The day window glow turns on 13 of the 16 WindowLights lamps by day; they cost 0.33-0.44 ms at spawn_north (repeatable, 4 runs), the day fill another ~0.13 ms. A `hide:` list cannot remove them (they live under `DayNight/WindowLights`), which is why perf_zone's A/B shows 92 %. Suggest one lamp per occupied cottage (the one facing the green), or a day emission on the window pane material instead of lights; then re-measure with `qa_tithe_r4_perf`.
2. **Should-fix (verified, canon): flies swirl at the Camp Hearth shrine** (owner: life, `overhaul/r4_life.gd:41` `FLY_SPOTS[0] = (40,128)`). The Camp Hearth *is* a shrine instance at exactly (40,0,128) (`tithelands.tscn:211`); 6 specks orbit 0.9 m up, r 0.8 m, i.e. in the shrine's bowl. Insects gathering at a shrine is the same soul/decay imagery the audit ruled out for moths (`ROUND4_AUDIT.md` canon table). The plan's "cold hearth (40,128)" pointed there; move the spot 3-5 m off the shrine onto the camp's scraps or the burned ground (keep (54,136)). `qa_tithe_r4` fails on it.
3. **Should-fix (visual): new pale white stones on the green** (owner: dressing, `overhaul/dressing_spawn.gd:81-85`, the R4 `kit:block_broken` / `kit:rubble` discs at (-7,112), (5.6,113.6), (4.8,106.4), (-6.2,121.8)). They read as bright white blocks (`r4_qa_green_oak_day.png` bottom, `r4_after_spawn_north_night.png` right) and the player stands inside them at the `green_oak` spot (non-solid). Tint them dark and mossy (as the DT14 piles were) or use a darker kit piece; move (5.6,113.6) off the green's walking line.
4. Nit: moths orbit the lantern post top, not the hanging lantern (owner: life, `r4_life.gd` `_build_moths`: offset to the arm end by the post's yaw).
5. Nit: far smoke columns invisible by day now (owner: lighting, `materials/distant_life.gd`): raise alpha or darken a little so they read as grey bands.
6. Nit: the raised smooth road slab at the edge (audit item 6) unchanged at (6,92) (owner: env-D, `ground_ribbons.gd`).
7. Nit: small birds and hares not readable from 7-11 m, leaves near invisible, the hare is pale grey (owner: life, `r4_life.gd`).
8. Nit: crow on the village cart (-16.2,73.2) clips through the side board (owner: crows, `r4_crows.gd` `_dressing_sites` cart top).
9. Nit: debug prints, 11 lines per load ("life group at...", "life hare at...") (owner: life, `r4_life.gd:151-154`).
10. Nit: `ambience_check` writes the owner's real `user://settings.cfg` during the test and restores it afterwards; a crash mid-test would leave test volumes behind (owner: sound, `tests/ambience_check.gd` `_persistence`).
11. Info: the intro voice-over follows the Interface slider (owner decision).
12. Info: the builders chose hares (not rabbits) and added a night owl, both listed in the audit as owner decisions; the belt lantern at night (audit item 1) is still the owner's call.

### Not tested (owner playtest)
Sounds by ear (levels, loop seams, how the synthesised birdsong and crickets sound); crows, birds and hares in motion at gameplay speed; real rain; a real 2-PC game; the intro by eye.

### Verdict
**changes_requested.** Every functional check passes (overhaul check twice, raids identical to round 3, zone, camp, posts, death, realm, audio, sound, ambience, walls, props, r2, r3, net), 0 SCRIPT ERROR, no terrain rebuild loop, other zones unchanged, sliders and buses correct, nothing plays in the Gullet, audio 1.8 MB with complete credits. Fix issue 1 (perf at spawn_north 87-89 % < 90 %, day window lamps), issue 2 (flies at the Camp Hearth shrine, canon) and issue 3 (white stones on the green); 4-10 are nits.

### Recheck after the round 4 fixes (qa-engineer, 2026-12-10)
PC load: no other Godot process running during the checks or the perf runs (tasklist).

| Check | Result | Evidence |
|---|---|---|
| Import | PASS | exit 0, 0 SCRIPT ERROR / Parse Error |
| tithe_overhaul_check | PASS | dressing=128 solid=7 lights=12, CHECKSUM 3631697156 twice, raids 0/4, 4/4, 1/4, 3/4 identical to baseline, 0 worse |
| qa_tithe_r4 (windowed) | PASS, 0 failures | flies at (44,131) and (54,136), nearest shrine 4.7 m (was at the Camp Hearth); moths nearest shrine candles 11.4 m; scares fire; Gullet silent and hidden |
| qa_tithe_r3 (windowed) | PASS | 0 failures |
| zone_check, audio_check, ambience_check | PASS | 0 problems each; the real settings.cfg was not written (still dated 10:53, volumes unchanged); ambience_check now uses Audio.settings_path = a throw-away file |
| Net check (3 players) | PASS | 68 RESULT lines, 21 =PASS, 0 FAIL, 0 SCRIPT ERROR |
| Debug prints | fixed | only the one-line OverhaulLife summary is left |

**Performance** (qa_tithe_r4_perf, 1920x1080, by day, 3 runs x 2 repetitions per spot). Now 4 of 16 window lamps lit by day.

| Spot | "daylamps" cost | "whole" (overhaul vs none) |
|---|---|---|
| spawn_north | -0.02 to 0.26 ms (97-100 %) | 92.8, 89.2, 92.0, 90.5, 89.4, 90.7 % (mean 90.8 %) |
| camp_hearth | about 0 ms | 92.3, 96.1, 93.6, 93.4, 93.4, 92.4 % |

The day lamps were the fix target and now cost almost nothing (first pass: 0.33-0.44 ms). spawn_north averages above 90 % (first pass 87-89 %); three of six samples sit 0.6-0.8 % under the line, which is within run noise and matches the round-3 copy (91-93 %). Camp passes clearly.

**Visual review (r4_qa2_* shots)**
- Far smoke (r4_qa2_smoke_outpost_day, r4_qa2_smoke_far_day): a dark brown smudge above the Outpost cottages from the road; faint from the village; never glowing. Pass.
- White stones on the green: gone (r4_qa2_spawn_first_day). The new DT14 stone piles could not be seen in any shot, including a close day/night shot of (-7,112) (r4_qa2_stones_day). They may be fully buried (scale 0.34-0.42 and sunk 0.24-0.26 m). Harmless, but the dressing gives nothing to see. Owner: dressing_spawn.gd builder.
- Moths now circle the hanging lantern, not the post top (r4_qa2_moths_lantern_night). Pass.
- Flies: over the camp yard away from the shrine (r4_qa2_flies_day). Pass.
- Birds bigger and darker, the hare brown and readable on the grass (r4_qa2_birds_day, r4_qa2_hare_day). Pass.
- Crows: the cart crow sits on the cart's side board with no clipping; the wall-group crows sit on the gallows beam (r4_qa2_crow_cart, r4_qa2_crow_wall). Pass. Note: visual_tithe_crows still renders dark even at time 0.5, so "true daylight" is the fogged daylight of this zone.
- Suspected, not from round 4: pale, see-through stone blocks next to the bench by the big oak at night (in r4_qa2_moths_lantern_night, also in the first-pass shot). Worth a look by the dressing owner.

**Recheck verdict: approved.** All three blocking issues are fixed (perf at spawn_north now about 90-91 % on average, flies away from the shrine, white stones gone). Notes for later: the new stone piles are not visible; the pale stone blocks by the oak bench at night (older dressing).

## Round 5 (qa-engineer, 2026-12-12)
Reviewed against `ROUND5_PLAN.md` (items A-E plus the TD's integration), the diffs of every round-5 file and the builders' shots. PC load: the two Godot **editors** the owner has open (started 14:04) ran during every check and every perf run, on both sides of each comparison; no other test copies. Checks one at a time.

### Checks
| # | Check | Result | Evidence |
|---|---|---|---|
| 1 | Import (`--headless --import`) | PASS | exit 0, 0 SCRIPT ERROR / Parse Error |
| 2 | `tithe_overhaul_check` | PASS | `ITEMS dressing=130 solid=7 lights=15`; `CHECKSUM 329690784` twice; keep-out 0; walk sweeps 0 blocked; raids bearing 119/253/324/22 arrived 0/4, 4/4, 1/4, 3/4, every time identical to the no-dressing baseline to the hundredth of a second (and to round 4); "0 worse"; `PASS: 0 problem(s)` |
| 3 | `zone_check`, `realm_check`, `camp_check`, `posts_check` | PASS | `PASS: 0 problem(s)` each, 0 SCRIPT ERROR |
| 4 | `qa_tithe_r4` (windowed) | PASS | 0 failures twice. Load: 19.8 s on the first run (plant caches re-baked: `plant_scatter`'s key now includes `plant_kit.gd`/`painterly.gd`), **18.1 s** on the second (round 4: 17.4-18.0 s) |
| 5 | `qa_tithe_r3` (windowed) | PASS | 0 failures; every overhaul node built 13.5 s after the start (round 4: 13.6-13.8 s) |
| 6 | Network check, 3 players | PASS | 68 RESULT lines, 21 =PASS, 0 FAIL, 0 SCRIPT ERROR (same as round 4) |
| 7 | New `qa_tithe_r5` (round-5 props, lights, models, mist) | PASS, 0 failures | 43 props found (42 + the two mill sacks); none floats (lowest mesh -0.18..+0.01 m from the ground), none emissive (mushrooms do not glow), no file name with an enemy-post word, none on the mill pad, within 1.5 m of the race or within 3 m of the weir crossing line; solid ones all 7.8 m or more from a road/track line. 15 overhaul lights, **0 shadowed**; the weir lamp is 4.2 m from the crossing line (rule: 2.5 m); no lamp left at abandoned Farm1. Weir model: 0 collision shapes before and after (the crossing adds no collision). The five river mist rows are present. The check can fail: its first run failed 3 times (the two sacks' colliders, and the round-4 day fill's 26 m range, now exempted as approved in round 4) |
| 8 | New `qa_tithe_r5_race` (the lengthened tailrace) | PASS (probe) | Trench floor 5.85, banks 6.5-8.2 (0.6-2.3 m deep). From x -100, -97 and -94 the player walks out east along the race every time; north from x -94 too. Nobody is trapped. See issue 2 |
| 9 | Other zones unchanged (`visual_world_terrain`, 6 views, round-4 code vs round-5 code, 2 runs each) | PASS | Mean pixel difference round 4 vs round 5: h01 0.22/0.20, h03 0.40/0.21, h06 1.54/1.15 (noise between two runs of the same code: up to 1.75), h08 0.35/0.34, m01 0.24/0.25, m02 0.01/0.00 (all /255). No pixel differs by more than 15 outside the noise boxes. The tiny h01/h08 shift (0.2-0.35, invisible) is above the 0.02-0.04 noise there; it may come from other sessions' uncommitted `water.tres`/`tithelands_env.tres` edits or the shared ivy material's new fade (see issue 5) |

### Performance (perf_zone, 1920x1080, all 17 spots; A = round 5 in the main folder, B = the round-4 worktree `.claude/worktrees/tithelands-r4` at 0adde00; order B0 A0 A1 B1 A2 B2, warm-ups B0/A0 left out)
| Spot | A1 / A2 FPS | B1 / B2 FPS | A vs B | Draw calls A / B | Primitives A / B |
|---|---|---|---|---|---|
| spawn_north | 88.3 / 90.4 | 84.8 / 85.2 | **+5 %** | 2330-2370 / 2454-2491 | 3.39-3.41 M / 3.88-3.89 M |
| camp_hearth | 103.6 / 107.7 | 102.2 / 101.4 | +4 % | 1201 / 1248-1251 | 2.55-2.58 M / 2.72 M |
| farms | 115.3 / 94.4 | 101.8 / 95.3 | +6 % (noisy) | 1362-1407 / 1534-1557 | 2.23-2.27 M / 2.71-2.84 M |
| east_woods | 102.2 / 93.3 | 99.0 / 98.9 | -1 % | 1563-1628 / 1721-1727 | 2.11-2.14 M / 2.46-2.47 M |
| deep_woods | 83.9 / 82.2 | 83.1 / 83.3 | 0 % | 1880-1910 / 2026-2036 | 3.37-3.40 M / 3.79-3.82 M |
| river_bank | 108.9 / 93.0 | 101.8 / 100.1 | 0 % | 1669-1736 / 1759-1802 | 1.66-1.74 M / 2.01-2.09 M |
| mill | 103.0 / 92.8 | 98.3 / 103.6 | -3 % (noise) | 1524-1561 / 1627-1647 | 2.14-2.16 M / 2.53-2.56 M |
| hobb_camp | 93.8 / 79.8 | 88.1 / 91.7 | -3 % (A2 outlier; A0 96.5) | 1852-1936 / 2060-2061 | 2.47-2.52 M / 3.31-3.37 M |
| lane_weir | 99.8 / 95.3 | 92.2 / 96.6 | +3 % | 1648-1657 / 1620-1626 | 1.97-2.04 M / 1.96-1.98 M |

No spot is worse beyond noise; spawn_north and camp_hearth are better, and every spot draws 7-15 % fewer primitives (veg's far trees ending at 220 m). Caveat: B lacks the other sessions' uncommitted work and the three commits after 0adde00, so this is "round 5 as it stands" vs "round 4", not round 5 in isolation. The round-4 budget (spawn_north at about 90 % of no-overhaul) is not affected: round 5 adds nothing in the village core except veg's two mossy piles.

### Visual review (`round5_qa_*`, gameplay camera, day and night; plus the builders' shots)
- **Weir crossing** (`round5_qa_weir_day/night`): the guide posts, sagging rope and stepped ramp read as "cross here" from the lane; the lantern post stands clear of the line and lights the approach at night. The shared river shader's blocky white foam at the apron is unchanged (not round 5's file; arch's note).
- **Mill race** (`round5_qa_race_day`, `round5_arch_mill_wheel_after_day`): water in the pit, wheel dipping, tailrace to the culvert. From the lane the race is half hidden by the bank; reads best from the pond side.
- **Props**: Farm A (`round5_props_farmA_after_day`) reads as harvest work dropped; Farm B (`round5_qa_farmB_day`) as a meal in use (table, upright stools, grindstone), matching the occupied farm; mill yard has sacks, not sheaves. Ford camp, tithe barn and woodyard clusters present (positions checked by `qa_tithe_r5`).
- **Vegetation** (`round5_veg_closeup_after_day`): no checker dither on fronds up close. Crag gate (`round5_qa_crag_day`): the camera is no longer inside a canopy; the tower shows over the slope.
- **Lights at night**: the bridge lamp is small from the north bank (`round5_qa_bridge_night`); the mill doorway glow and the ford fire pool read in the builders' shots. Nothing shadowed.
- **Oak bench** (`round5_qa_oakbench_night`): the pale see-through stones next to the bench are gone. A single pale block still shows by the shrine plaza's edge (left of frame), see issue 4.
- **Spawn first view** (`round5_qa_spawn_day/night`): unchanged from round 4.

### Canon
Checked against the audit's canon table: Farm B fixed (meal in use), mill sheaves swapped for sacks, the Mill Lane lamp by abandoned Farm1 removed, mushrooms not emissive, no writing, no faction colours seen, no new fire in the burned hamlet (no light rows there), no prop within 3 m of a shrine (nearest: mushroom stump 5.8 m from the Quarry Shrine, digging tools 6.4 m from the hamlet gallows). One open point: arch's code gives each end guide post "a pale rag" (`building_landmarks.gd` `_weir_crossing`, `mats.canvas`). The audit asked for no coloured rags; undyed canvas is not a colour, but it is a cloth marker near the White Knights' ivory. I could not make it out in any shot. Owner/TD call (issue 6).

### Issues
1. None blocking.
2. Nit (verified, arch, `building_landmarks.gd` `mill()`): the three low collision walls along the tailrace and at the sluice end ("so nobody falls in by accident") were removed, and the tailrace cut now runs to x -92.5, about 3.2 m from the road line (cut edge ~1 m from the road's edge). The trench is 0.6-2.3 m deep with steep sides. Not a trap (`qa_tithe_r5_race`: the player always walks out east), but a player can drop in from the lane by accident. Suggest one low wall or a kerb of stones on the lane side, or confirm the open trench is intended.
3. Nit (verified, props, `tithelands_dressing.gd`): the two mill-yard sacks (`Storage_Containers/sack_grain`, `sack_slumped`, hideout library) are solid; the props report lists colliders on only the wain, rick, grindstone and table. Off every road and track (12.7 m+), so harmless; just undeclared.
4. Nit (suspected, dressing/veg owner): a pale white block at the shrine plaza's edge at night (`round5_qa_oakbench_night`, left). Possibly older dressing; not round 5's new items.
5. Info (shared files, veg): `plant_kit.gd`'s new fade band (0.7-1.5 m big plants, 0.3-0.9 m small) and the redrawn bracken/dock textures are **not** gated to the Tithelands. Highcrown and the Sallow Mire do not use kit plants (only the ivy material on trees), and their pictures are unchanged (check 9). The Witch Hunter level (`levels/witch_hunter/*`) does use kit plants and will look slightly different; not checked.
6. Owner question (canon): the pale canvas rag on the weir's end guide posts (see Canon).
7. Remains from the audit, not round 5 regressions: pale grey river banks (audit item 1, only a little darker; visible at the crag and the tithe barn), tall dark blades filling the camera at the bridge bank at night (`round5_qa_bridge_night` right; the near-path height cap is for `PlantScatter` only).

### Not tested (owner playtest)
Wading the crossing at gameplay speed; how the mill race and foam move; the new lights and mist in motion; feel of the darker plants up close; a real 2-PC game; the Witch Hunter level's plants.

### Verdict
**approved.** Import clean, 0 SCRIPT ERROR, every regression check passes (overhaul with raids identical to the baseline, zone, realm, camp, posts, r3, r4, 3-player net), the new round-5 checks pass, other zones unchanged, frame rate equal or better at every spot (spawn_north +5 %). Issues 2-7 are nits, questions or leftovers; none blocks a commit.

Files from QA this round: `tests/qa_tithe_r5.gd`, `tests/qa_tithe_r5_race.gd`, this section, shots `docs/tithelands_overhaul/shots/round5_qa_*.png` (17).

## Round 6 (qa-engineer, 2026-12-13)
Reviewed against `ROUND6_PLAN.md`, the diffs of every round-6 file, and the builders' fixes after phase 1. "Before" (B) = worktree `.claude/worktrees/tithelands-r5` at 41b303f (round 5, imported, clean). Phase 1 ran while the owner's editor (PID 5616) and a game started from it (PID 19196) were open. **Phase 2 (everything below unless marked "phase 1") ran with no other Godot process on the PC**: no editor, no game, only my own test copies, one at a time (port 31499).

### Checks
| # | Check | Result | Evidence |
|---|---|---|---|
| 1 | Import after the fixes | PASS | exit 0, 0 SCRIPT ERROR |
| 2 | `tithe_overhaul_check` | PASS | `ITEMS dressing=131 solid=7 lights=16`; `CHECKSUM 1977456378` twice; keep-out 0; walk sweeps 0 blocked; raids 119/253/324/22 arrived **0/4, 4/4, 1/4, 3/4**, identical to the no-dressing baseline; `PASS: 0 problem(s)`. Note: one earlier run in the same session read 253 as 3/4, but its no-dressing baseline also read 3/4 (one raider held at (23.7, 52.5)), so the check still passed; the rerun read 4/4 both ways. Timing noise in the raid march, not the dressing |
| 3 | `zone_check` | PASS (on rerun) | First run: `FAIL walking into the market guards doesn't pull the rest (2 others came)`; rerun: `ok ... (0 others came)`, `PASS: 0 problem(s)`. A timing check, and round 6 touches nothing at the market; see issue 6 |
| 4 | `posts_check`, `outpost_check`, `camp_check`, `realm_check` | PASS | `PASS: 0 problem(s)` each, 0 SCRIPT ERROR |
| 5 | `task_posts_check` (now with the scene's props) | PASS | Mill workers on the sack pile and the hand barrow, hamlet on the dropped tools and the rubble; `PASS: 0 problem(s)` |
| 6 | `qa_tithe_r6_tasks` | PASS | `task props in the scene: 6`, none doubled, no shared spot, every worker's feet on the ground |
| 7 | `qa_tithe_r5` (updated in phase 1) | PASS | 43 props, 7 with colliders; weir 10 shapes (round 5: 0), mill 55 (round 5: 43); `QA_R5 PASS: 0 failure(s)` |
| 8 | `qa_tithe_r5_race` (updated: the TailraceLadder is an exit) | PASS | From x -100 and -97 north, south and east stay in the trench (the crest deck still closes the east end), but `via the TailraceLadder -> (-95.7, 7.91, 0.75) OUT` from both; from x -94 north and east walk out. `QA_R5_RACE PASS: 0 stuck point(s)` (phase 1: 2 stuck) |
| 9 | `qa_tithe_r6` (static), headless and windowed | PASS | `QA_R6 PASS: 0 failure(s)` both. 0 props inside a building (Dressing 203 points, Places 110); lookout ladder foot +0.00 m (was +0.63), top exit 17.91 over the floor at 17.83; watchtower +0.00; crest deck 0 misses, worst 0.064 m (the mill wall no longer pokes through); ramps worst 0.055 m; mill door light **0.96 m** out from the wall face, 0.00 m along it from the door, ground pool 1.46 m; pools: L4 wall 0.10 m, L4 ground 1.56 m (a wall lantern's pool lies in front of the wall, round 5: 1.5 m), L5 cooking fire 0.00, L6 coal 0.00, north lamp 0.30; lantern 1.5 / 11 m / no shadow; 11 barrow stones within 0.02 m of the ground; windowed: no plant inside a standing house, `GLADE ... 0 inside 18 m` |
| 10 | `qa_tithe_r6_walk` (real player, all parts) | PASS | `QA_R6_WALK PASS: 0 failed walk(s)`: crest run and sprint both ways; footbridge and walkway both ways, pond rail holds a sprint; **all six cottage doors in and out** (`step 0.090 m`, 1.2 s each; phase 1: 0.130 m, all six blocked); watchtower up 9.0 s / down 8.6 s; **lookout re-climbed** up 3.6 s / down 3.2 s; gap ramp run and sprint up and down, steepest 1 m step 20.3 degrees (round 5: 40.2) |
| 11 | New `pond` part of `qa_tithe_r6_walk`: the gap at the trimmed race wall | PASS, see issue 2 | Walking north along the yard at x -95.2 / -94.9 / -94.6: `stayed up` (no fall). From the bank where a slip lands (-95.3, -2.8), further in (-96.5, -3.6) and in the pond by the crest: **3 of 8 headings reach dry ground in 6 s** from each (north, north-west, north-east); the south headings end in the trench, which now has the ladder. Nobody is trapped |
| 12 | `visual_mill walk` | PASS | `WALK_RESULT fails=0` |
| 13 | `float_audit` (windowed, Tithelands), A vs B | PASS | No `FLOAT` lines either side; `BAD` lines A 135 / B 145, the same kinds both sides (bracken/bramble overhangs, crows, Highcrown pieces); nothing new around the resized buildings, lookout, ramp or barrow; A has fewer (the 4 outpost boulder overhangs are gone) |
| 14 | `qa_tithe_r3` (windowed) | FAIL 1 (nit) | `NODE OverhaulCottages ... violations 1 ["HamletCottage fallen boards: K3 too close to a road/lane/track (73.5/1.0/7.1)"]`, issue 3. Load: every overhaul node built 13.4 s after the start (round 5: 13.5 s) |
| 15 | `qa_tithe_r4` (windowed), twice | FAIL 1 (same nit) | Run 1: also `FAIL load: not built within 20 s` (20.0 s, the first windowed run after the fixes re-bakes the plant caches, as in round 5); run 2: **17.6 s**, only the HamletCottage keep-out note fails |
| 16 | 3-player network check (`tests/run_net_check.ps1`), twice | FAIL 1, **not round 6** | 68 RESULT lines, players=3, co-op, raid, stealth all PASS; `host_first_enemy_exact_primary=FAIL lost 6.325, want 63.250` (run 2: `lost 0.000`). The same script in the round-5 worktree: `PASS lost 63.250`. Cause: another session's uncommitted `game/enemies/enemy.gd` (new reflex block / dodge: the arena marauder blocks or rolls away from the surge). Issue 7 |
| 17 | Other zones unchanged (`visual_world_terrain`, 6 views; A, B, A again) | PASS | Mean difference A vs B (A vs A noise): h01 0.03 (0.05), h03 0.57 (0.40), h06 1.54 (0.26; round 5 noise up to 1.75), h08 0.04 (0.04), m01 0.13 (0.14), m02 0.01 (0.01), all /255. h06's difference is the animated knight standing elsewhere and a few dark particles in the B frame only; no building, ground or plant changed |
| 18 | Witch Hunter plants close-up | not run | Round 6's plant and grass changes are gated to the Tithelands (read in phase 1); the Witch Hunter level is another session's read-only work |

`qa_tithe_r5_race.gd` change: when north, south and east all fail from a start point, the test walks the player along the trench to the TailraceLadder's foot (`climb_point(0)`), calls `interact`, holds forward until the climb ends, and counts it OUT if the player is back in MOVE 1.5 m or more above the trench floor. A missing ladder fails it ("no TailraceLadder").
`qa_tithe_r6.gd` changes: ladders are skipped in the "inside a building" test (they lean on a wall by design); the pool check now finds the nearest pool of the right kind to each light, wherever it moved, and fails over 1.0 m (2.0 m for the L4 wall lantern's ground pool).
`qa_tithe_r6_walk.gd`: new `pond` part (above). It can fail: it counts a start as TRAPPED when no heading reaches ground above y 7.2.

### Performance (perf_zone, 1920x1080, all 17 spots; A = round 6 in the main folder, B = round 5 worktree; order B0 A0 A1 B1 A2 B2, warm-ups B0/A0 left out; PC quiet, no editor)
| Spot | A1 / A2 FPS | B1 / B2 FPS | A vs B | Draw calls A / B | Primitives A / B |
|---|---|---|---|---|---|
| spawn_north | 86.8 / 87.1 | 80.6 / 83.9 | +6 % | 2387-2392 / 2330-2372 | 3.40 M / 3.35-3.47 M |
| spawn_south | 135.5 / 138.4 | 119.4 / 137.3 | +7 % | 762 / 763 | 1.62 M / 1.62 M |
| farms | 96.8 / 98.7 | 76.6 / 97.9 | +12 % (B1 low) | 1371-1381 / 1358-1397 | 2.13-2.28 M / 2.12-2.30 M |
| river_bank | 105.1 / 98.0 | 83.4 / 106.1 | +7 % (noisy) | 1704-1717 / 1710-1716 | 1.66-1.73 M / 1.70-1.73 M |
| mill | 100.3 / 107.0 | 85.5 / 101.6 | +11 % (B1 low) | 1526-1543 / 1574-1575 | 2.08-2.18 M / 2.19 M |
| hobb_camp | 85.9 / 89.9 | 84.5 / 98.2 | -4 % (B2 high) | 1908-1910 / 1876-1900 | 2.46-2.48 M / 2.42-2.58 M |
| raider_camp | 97.5 / 104.1 | 93.5 / 100.1 | +4 % | 1164-1174 / 1178-1400 | 2.68-2.69 M / 2.72-3.82 M |
| road_checkpoint | 87.5 / 84.1 | 88.0 / 89.3 | -3 % | 1714-1771 / 1748-1749 | 1.75-1.86 M / 1.79-1.83 M |
| east_woods | 111.7 / 96.7 | 87.1 / 115.5 | +3 % | 1587-1589 / 1584-1591 | 2.08-2.09 M / 2.05-2.12 M |
| camp_hearth | 102.3 / 100.1 | 92.0 / 104.5 | +3 % | 1192-1204 / 1195-1197 | 2.43-2.58 M / 2.49-2.52 M |
| deep_woods | 81.4 / 88.3 | 74.0 / 93.2 | +1 % | 1901-1907 / 1899-1914 | 3.36-3.45 M / 3.40-3.41 M |
| quarry_floor | 87.5 / 95.2 | 80.8 / 94.4 | +4 % | 1067-1074 / 1075-1076 | 1.34-1.35 M / 1.34 M |
| barrow | 119.0 / 123.8 | 104.4 / 111.5 | +12 % | 677 / 715 | 2.40 M / 2.71 M |
| lane_weir | 92.8 / 98.9 | 94.1 / 100.9 | -2 % | 1636-1660 / 1632-1659 | 1.98-2.05 M / 1.94-1.96 M |
| lane_mid | 89.7 / 100.8 | 93.6 / 99.3 | -1 % | 1473-1475 / 1440-1455 | 1.82-1.86 M / 1.77-1.80 M |
| lane_late | 76.1 / 79.9 | 75.7 / 69.4 | +8 % | 1553-1564 / 1545-1557 | 1.76-1.80 M / 1.75-1.76 M |
| clearing | 88.3 / 87.8 | 85.8 / 91.5 | -1 % | 1318-1334 / 1318 | 1.55-1.58 M / 1.54 M |

No spot is worse beyond the run-to-run noise (B1 and B2 differ by up to 28 FPS at the same spot). The barrow is faster (trees cleared from the glade: 38 fewer draw calls, 0.3 M fewer primitives). The resized buildings and new collision cost nothing measurable. Zone load 10.06 s (A) vs 10.09 s (B). Caveat: B lacks the other sessions' uncommitted work, so this is "round 6 as it stands" vs "round 5".

### Visual review (`round6_qa_*`, 20 shots, gameplay camera unless "cam"; compared with `round6_before_*`)
- **Barrow glade** (`round6_qa_barrow_day`, cam outside the ring): the stones, the slab tomb and bones read clearly inside an open ring; no trunk inside it. Leaves of trees outside the glade hang into the top of the frame from the camera spot, and it is very dark and misty at day (same as before).
- **Bridge north, the new lamp at (-6, -10)** (`round6_qa_bridge_n_night`): a small lamp shows on the far bank by the bridge; the scene is mostly mist at day. Reads as intended; small.
- **Mill door light** (`round6_qa_milldoor_night`): from the lane the warm light sits low on the east side by the door (the player stands in front of the door in this frame). By the numbers (check 9) the light is 0.96 m out from the door, as in round 5. Not at the old 3 m spot.
- **Crest and walkway** (`round6_qa_crest_cam_day`, `round6_qa_walkway_day`): plank deck with rope rails and posts, the stepped ramp up to the far bank, the sluice walkway with its rail. One pale flat patch on the water under the crest's near end (left middle of the crest shot), see issue 5.
- **Mill yard, lookout, cottages, chapel, crag, gap ramp, Mill Lane, barn, shrine at night** (`round6_qa_millyard_day`, `_lookout_day`, `_alehouse_night`, `_smithy_night`, `_villageS_day`, `_hamlet_day`, `_chapel_day`, `_crag_day`, `_gap_day`, `_mill_lane_r6_day`, `_barn_day`, `_shrine_night`): buildings read at 1.3x without clipping into the ground; the alehouse's window and ground pools sit at its front at night; the lookout ladder now reaches the ground; the gap ramp reads as a road with a lamp post at its foot.
- **Cooking fire** (`round6_qa_cookfire_night`): the pool lights the road by the alehouse yard; centred on the fire.

### Canon
No faction colours, writing, trophies or glow added by round 6 (code and shots). The word "bandit" is not used in round-6 files. HobbTrophy (red banner, skulls by the lookout, `round6_qa_lookout_day`) is an older owner question, unchanged.

### Issues
Phase-1 issues 1 (doors), 2 (trench pit), 3 (mill door light), 4 (props inside buildings), 5 (lookout ladder foot, mill wall in the crest) and 6 (task_posts_check harness) are **fixed and verified** (checks 5, 6, 8, 9, 10).
1. None blocking.
2. Note (verified, arch): the trimmed race wall leaves a gap at its east end. Walking along the yard edge does not drop you through it (check 11); a player who reaches the shallow pond bank there walks out north, north-west or north-east, and the trench below now has the ladder. Not a trap.
3. Nit (verified, arch, `r2_cottages.gd`): at 1.3x the HamletCottage's "fallen boards" now lie 1.0 m from a lane (keep-out K3; boards, not solid). `qa_tithe_r3`/`qa_tithe_r4` fail on it. Either shift the boards or accept and exempt them.
4. Note: the trench is still a closed pit at its east end for walking (the crest deck sits over the culvert); the ladder is now the way out. Fine by the brief; just know it if the ladder ever moves.
5. Suspected (water/arch): a flat pale patch on the water by the crest's mill end in `round6_qa_crest_cam_day`. Could be the river foam (known since round 5) or a reflection. Owner to look in a real game.
6. Flaky (ai, not round 6): `zone_check`'s "market guards don't pull the rest" failed once, passed on the rerun.
7. **Bug, not round 6 (ai / the session editing `game/enemies/enemy.gd`)**: the network surge check's `host_first_enemy_exact_primary` fails twice in the main folder (6.3 and 0.0 damage instead of 63.25) and passes in the round-5 worktree. The uncommitted enemy reflex block/dodge makes the arena marauder block or roll from the surge. The test or the reflex needs an exception before that work is committed.
8. Note (lantern): the uncommitted `player.gd` lantern hunk also sets `light_volumetric_fog_energy` 0.5 to 0.0; probably another session's (phase 1).
9. Info: the barrow glade check counts only the `Woods`/`Oaks` trees; the leaves in the barrow shot are trees outside 18 m.

### Not tested (owner playtest)
Climbing the TailraceLadder and the lookout at game speed with a controller; how the doors feel at the 0.09 m step; the pond bank by the trimmed wall in play; the crest and ramps at full speed with enemies about; the mill door light and moved pools in motion at dusk; a real 2-PC game; the Witch Hunter level's plants.

### Verdict
**Approved with nits.** Every phase-1 failure is fixed and re-verified with the real player (doors, trench ladder, lookout, crest) and the static checks (props, lights, ladders). Import clean, 0 SCRIPT ERROR; overhaul, zone, posts, outpost, camp, realm, task posts and all round 5/6 checks pass; raids match round 5; nothing new floats; other zones unchanged; no spot slower beyond noise. Open: the HamletCottage boards keep-out nit (issue 3), and the network surge failure (issue 7), which comes from another session's uncommitted enemy work, not round 6. Do not commit that `enemy.gd` work with round 6.

Files from QA this round: `tests/qa_tithe_r6.gd`, `tests/qa_tithe_r6_walk.gd`, `tests/qa_tithe_r6_tasks.gd`, updates to `tests/qa_tithe_r5.gd` and `tests/qa_tithe_r5_race.gd`, this section, shots `docs/tithelands_overhaul/shots/round6_qa_*.png` (20).

## Round 7 (qa-engineer, 2026-12-14)
Reviewed against `ROUND7_PLAN.md` and the diffs of every round-7 file (W weather, N sync, S sightline finding). "Before" (B) = worktree `.claude/worktrees/tithelands-r5` at 41b303f (round 5; the plan allows it). A fresh worktree at HEAD `bcd736f` was created as asked, but drive C: had only ~0.5 GB free, so its import cache could not be written; it was removed again with `git worktree remove` (no trace left). So B also lacks round 6 and the other sessions' uncommitted work. The owner's editor (PID 5864, main menu, idle) stayed open the whole time; no other Godot ran beside my own copies, one at a time (port 31499).

### Scope (git diff)
Round-7 edits stay inside the plan's lists: `day_night.gd` (weather), `zone_audio.gd` and `mist.gd` (one storm read each), `hud.gd` (F6 help line and key only, host-guarded), `net_check.gd` (weather lines and a test-side DayNight in the arena), `run_net_check.ps1` (one expected string), new `weather_check.gd`, `visual_weather.gd`, `qa_tithe_r7_sightline.gd`. `tithelands_land.gd` untouched (S changed no game file). The other uncommitted files (`gullet.gd`, `gullet_camp.gd`, `plant_scatter.gd`, `castle_dressing.gd`, `enemy_sleep.gd`, `character_model.gd`, `levels/sallow_mire/*`, `tools/make_zone_scenes.gd`) are other sessions' and were not touched.

### Checks
| # | Check | Result | Evidence |
|---|---|---|---|
| 1 | Import | PASS | exit 0, 0 SCRIPT ERROR |
| 2 | `weather_check` | PASS | 32 ok lines, `WEATHER_CHECK PASS (0 failures)`; settled values: break sun 1.188 / overcast 0.950 / drizzle 0.760 / rain 0.570 / storm 0.502; fog 0.0058 / 0.0078 / 0.0092 / 0.0105 / 0.0142; largest half-second step: sun 0.0114, rain 0.025 |
| 3 | `zone_check` | PASS | `PASS: 0 problem(s)` (first run) |
| 4 | `realm_check` | PASS | `PASS: 0 problem(s)` |
| 5 | `tithe_overhaul_check` | PASS | `ITEMS dressing=131 solid=7 lights=16`, `CHECKSUM 1977456378` twice, raids 0/4, 4/4, 1/4, 3/4 = baseline = round 6 |
| 6 | `qa_tithe_r6` | PASS | `QA_R6 PASS: 0 failure(s)` |
| 7 | `qa_tithe_r7_sightline` (headless and windowed) | PASS, test flaw | Rays from the deck hit the ground at x -45..-47 (y 7.5 / 12.9); one ray (dz -0.6) reaches the mill house roof at 102 m. But the tree part prints `TREES Woods: 0 placed`: it reads `ForestScatter._trees`, which is empty when the trees load from the baked scene, so it counted nothing (issue 6). Also prints the PASS line before its own `_fail` |
| 8 | New `qa_tithe_r7 trees` (windowed, multimesh points) | confirms S | `TREES Woods: 2926 trees; 0 within 3.5 m of the line, 2 within 6 m`: (-37.7, 7.8) 4.8 m off, its ground 13.2 m is above the eye line (11.8 m); (-63.7, -1.3) 4.9 m off, ground 13.8 under the line (15.6), so its crown is likely the next thing in the way if the rim were ever cut |
| 9 | New `qa_tithe_r7 cave` (headless): the cave look in overcast, storm, break | **FAIL 1** | `CAVE overcast exposure 1.1200`, `CAVE storm exposure 1.2880`, `CAVE break exposure 1.1200`; ambient, fog, vol fog, brightness, contrast, sun equal. `FAIL in a cave the exposure differs in the storm: 1.2880 vs 1.1200 overcast (+15.0 %)`. Issue 1 |
| 10 | 3-player network check, 3 runs | FAIL 2 of 3, see issues 2-3 | All 3 runs: `weather_synced=true (weather 4)` for host, a and b; 70 RESULT lines; surge `host_first_enemy_exact_primary=PASS lost 63.250` (round 6's issue 7 is gone). Run 1: `FAIL [net_check host]` and `[net_check a] ERROR: 2 resources still in use at exit`. Run 2: the same on a, plus `Expected got_coins=true` on a and b. Run 3: exit 0, everything passes |
| 11 | Other zones unchanged, `visual_world_terrain` 10 views, A / B / A | PASS | Mean difference A vs B (A vs A noise), /255: h01 0.19 (0.02), h03 0.55 (0.41), h06 2.27 (1.38), h08 0.13 (0.03), m01 0.76 (0.44), m02 0.07 (0.02); Tithelands t01 1.28 (0.15), t02 0.76 (0.27), t09 17.5 (13.9, animated water fills the frame), t10 6.72 (0.13, the round-6 buildings, checked by eye: same light, different geometry). Same scale as round 6 (h06 1.54, m01 0.13); B lacks round 6 and the other sessions' Highcrown and Mire work, so small differences there are expected. Overcast is the old look by construction too: with storm 0 and thin_cloud 0 every new factor is exactly 1 and every new term 0, and `weather_check` compares the settled values with the zone's `_day` values |
| 12 | Code review | see issues 4-5 | Clients never pick weather (timer only under `is_server()`, F6 host-guarded, `_net_sync` authority-only, clamps the state); old saves load (`"raining"` only -> rain/overcast; checked in `weather_check`); `DayNight.raining`, `rain_amount`, `wet_ground`, `set_rain` keep working (intro cinematic, keep_daylight, r4_life, outpost `FX12_rain_splash` comment only, tests); no per-frame allocations (the rain process material and mesh are only touched when storm moves by > 0.02; the rest is value types) |

### Performance (perf_zone, 1920x1080, all 17 spots; A = round 7 in the main folder, B = round 5 worktree, S = A in a settled storm via new `tests/qa_tithe_r7_perf.gd`; order B0 A0 A1 B1 S1 A2 B2 S2, warm-ups B0/A0 left out)
| Spot | A1 / A2 FPS | B1 / B2 FPS | S1 / S2 FPS | A vs B | storm vs A | Draw calls A / B / S | Primitives A / B / S |
|---|---|---|---|---|---|---|---|
| spawn_north | 96.0 / 91.5 | 99.5 / 96.1 | 84.5 / 94.4 | -4 % | -5 % | 2359-2383 / 2317-2341 / 2394-2409 | 3.36 / 3.35 / 3.44 M |
| spawn_south | 130.6 / 134.5 | 138.8 / 126.6 | 134.9 / 131.1 | 0 % | 0 % | 759-761 / 758-760 / 759-761 | 1.61 / 1.61 / 1.63 M |
| farms | 105.8 / 124.1 | 105.9 / 106.0 | 118.2 / 117.8 | +8 % | +3 % | 1353-1374 / 1346-1348 / 1375-1389 | 2.18 / 2.02 / 2.15 M |
| river_bank | 102.3 / 112.3 | 106.3 / 106.0 | 109.5 / 95.9 | +1 % | -4 % | 1688-1724 / 1702-1711 / 1682-1734 | 1.67 / 1.68 / 1.59 M |
| mill | 97.0 / 110.5 | 96.7 / 116.8 | 95.2 / 101.8 | -3 % | -5 % | 1709-1716 / 1525-1558 / 1737-1756 | 2.58 / 2.16 / 2.62 M |
| hobb_camp | 90.0 / 98.5 | 90.2 / 96.4 | 90.4 / 91.2 | +1 % | -4 % | 1875-1931 / 1872-1905 / 1894-1952 | 2.49 / 2.52 / 2.49 M |
| raider_camp | 108.4 / 99.6 | 99.8 / 103.7 | 97.0 / 112.0 | +2 % | 0 % | 1154-1345 / 1152-1156 / 1367-1369 | 3.69 / 2.69 / 3.72 M |
| road_checkpoint | 84.8 / 96.9 | 82.7 / 88.9 | 87.1 / 84.3 | +6 % | -6 % | 1694-1769 / 1695-1736 / 1753-1782 | 1.81 / 1.82 / 1.80 M |
| east_woods | 112.1 / 112.1 | 104.0 / 118.9 | 97.9 / 103.7 | +1 % | -10 % | 1565-1611 / 1567-1604 / 1579-1630 | 2.12 / 2.16 / 2.11 M |
| camp_hearth | 106.9 / 108.9 | 107.0 / 128.2 | 98.4 / 113.5 | -8 % (B2 high) | -2 % | 1200 / 1185-1197 / 1332-1338 | 2.52 / 2.34 / 3.48 M |
| deep_woods | 97.6 / 102.3 | 95.9 / 88.5 | 87.3 / 83.9 | +8 % | -14 % | 1891-1901 / 1883-1889 / 1918-1922 | 3.36 / 3.37 / 3.39 M |
| quarry_floor | 109.4 / 111.1 | 91.6 / 97.5 | 117.3 / 111.3 | +17 % | +4 % | 1069-1074 / 1073-1079 / 1063-1067 | 1.34 / 1.39 / 1.34 M |
| barrow | 133.5 / 126.0 | 122.2 / 124.1 | 125.8 / 121.0 | +5 % | -5 % | 676-677 / 715 / 677 | 2.40 / 2.71 / 2.41 M |
| lane_weir | 103.7 / 98.9 | 97.7 / 106.7 | 100.0 / 97.2 | -1 % | -3 % | 1647-1683 / 1667-1669 / 1660-1675 | 2.02 / 2.05 / 1.99 M |
| lane_mid | 112.9 / 103.9 | 100.2 / 117.2 | 105.3 / 100.3 | 0 % | -5 % | 1480-1492 / 1451-1471 / 1449-1478 | 1.82 / 1.86 / 1.78 M |
| lane_late | 85.7 / 87.5 | 87.2 / 83.1 | 89.9 / 83.8 | +2 % | 0 % | 1566-1570 / 1555-1565 / 1764-1793 | 1.77 / 1.83 / 2.45 M |
| clearing | 93.0 / 95.1 | 83.0 / 90.1 | 103.7 / 89.3 | +9 % | +3 % | 1324-1334 / 1314-1328 / 1530-1538 | 1.56 / 1.63 / 2.23 M |

Dry: A within noise of B everywhere (average 105.4 vs 103.1 FPS; one run to the next moves a spot by up to 21 FPS). Storm: average 102.2 FPS vs 105.4 dry, **+0.3 ms per frame**; the measured GPU time is unchanged at the woods spots (east_woods 4.8 / 4.8 ms, deep_woods 7.3-7.4 / 7.4 ms dry / storm), so deep_woods (-14 %) and east_woods (-10 %) are the lowest but both storm runs sit inside the dry runs' spread on the GPU. Storm costs little. Info: in the storm, camp_hearth, lane_late and clearing draw ~140-210 more calls and up to 0.95 M more primitives (something in the zone reacts to rain); FPS did not move. Zone load 9.0-9.4 s in all runs.

### Weather look (the 21 `round7_weather_*` shots, brightness measured; plus `round7_qa_transition_*`)
- **Overcast** = the old dry look (check 11 and `weather_check`).
- **Break**: a modest step lighter (frame mean bridge 40.9 vs overcast 34.0, village 62.9 vs 55.1), grey-green, never warm or golden; at night it is the same as overcast (54.0 vs 54.5). Good.
- **Drizzle / rain / storm** by day get darker in order (bridge 25.0 / 16.2 / 14.1, village 44.3 / 34.5 / 35.7). **Storm by day at the bridge (14.1) is darker than a dry night at the same spot (16.8)**, and rain by day (16.2) is about the same as that dry night: the far banks become a flat dark wall past ~15 m, the river and the near bank still read. Owner asked for "mostly dark", so this is the owner's call; if it is too dark, the lever is the storm's extra fog (`1 + 0.35 * storm`), not more light. In the village the storm reads better (lamps light the road).
- Night storm reads (lamp pools, wet road shine), rain streaks barely visible at night (as before).
- **Gradual**: overcast -> rain at the bridge by day: rain 0 -> 1 in a straight line over ~21 s, sun 0.950 -> 0.570, fog 0.0078 -> 0.0105, frame mean 32.7, 28.4, 23.6, 18.5, 15.7, 15.7, 15.7 at 0, 6, ..., 36 s (largest step between shots 5.1/255). Streaks start thin at 2 s. No jumps.
- Gullet in a storm: no rain, no storm fog (but see issue 1, exposure).
- Suspected (lighting, not verified): in `rain_day_village` and `storm_day_village` a straight horizontal edge crosses the sky top right (dark fog below, cloud above). Probably the volumetric fog's far edge, likely already there in rain before round 7. Owner to look in a real game.

### Lantern in the Gullet (owner: "yes but test it"; new `qa_tithe_r7 lantern`)
Day, settled overcast, cave 1.00, every enemy frozen, same camera per spot; the lantern is set test-side after the player's own update. new = the game now (1.5, 11 m, colour (1.0, 0.74, 0.5)); old = round 5 (2.2, 15 m, (1.0, 0.68, 0.38)); prop = 2.0, 14 m, new colour. In a cave the glow is 1.36, so the light energy is 2.04 / 2.99 / 2.72. Frame mean and lower-third (floor) mean, /255:

| Spot | new | old | prop | Reads? |
|---|---|---|---|---|
| camp (lamps, fire) | 35.5 / 38.8 | 35.7 / 40.4 | 33.7 / 34.9 | the same; the camp's own light dominates |
| tunnel (wall torch) | 46.9 / 47.4 | 50.8 / 52.6 | 53.6 / 55.4 | fine in all three |
| dig (lit) | 28.1 / 28.2 | 31.2 / 32.2 | 31.8 / 33.4 | fine in all three |
| fight_hall (enemies at 2.5 and 7.5 m, hall lamps) | 33.6 / 37.2, enemy 24.6 | 36.9 / 39.1, enemy 20.0 | 37.9 / 38.9, enemy 17.9 | both enemies' bodies and weapons read in all three |
| fight_dig (captain at 6 m) | 28.4 / 34.5, enemy 17.2 | 31.3 / 39.2, enemy 19.1 | 31.7 / 40.2, enemy 19.9 | reads in all three, a silhouette against the lit dig |
| hidden niche (unlit, walls 2-3 m) | 26.4 / 36.5 | 35.7 / 47.8 | 37.3 / 49.5 | walls and floor read in all; new is 24 % darker on the floor |
| chamber (unlit room) | 12.8 / 24.9 | 14.9 / 29.8 | 15.2 / 31.0 | new: floor to ~4 m, the pillars at 6-8 m almost black, the figure in the far doorway (~9 m) a bare silhouette; old and prop show the pillars dimly and light the figure |

**Verdict:** the softer lantern is fine wherever the Gullet has its own lights (camp, tunnel, dig, hall: every real fight spot I found), and the player can still fight at 3-6 m there. In the unlit side rooms it is 17-24 % darker on the floor and, because the light stops dead at 11 m from the hip (8 m in front of the camera), walls, ledges and enemies beyond ~6-8 m are lost where round 5 still showed them. Not a blocker, but cheap to restore. **Proposal (for the technical director, `game/player/player.gd`, no shadows, no cost):** a cave value blended by the same cave term:
```gdscript
const LANTERN_POWER := 1.5
const LANTERN_CAVE_POWER := 2.0   # underground: the lantern is your only light in the unlit rooms
const LANTERN_RANGE := 11.0
const LANTERN_CAVE_RANGE := 14.0
# in _make_lantern():  _lantern.omni_range = LANTERN_RANGE
# in _update_lantern(), replacing the last line:
	var under := smoothstep(0.2, 0.8, DayNight.cave)
	_lantern.light_energy = _lantern_glow * lerpf(LANTERN_POWER, LANTERN_CAVE_POWER, under)
	_lantern.omni_range = lerpf(LANTERN_RANGE, LANTERN_CAVE_RANGE, under)
```
Shots `round7_qa_lantern_<spot>_prop.png` show it: about the round-5 reach (floor 31 vs 30 in the chamber, 50 vs 48 in the niche) with the new, less orange colour; the surface at night is unchanged (cave 0).

### Sightline (S)
Confirmed. From the bridge deck (eye 6.1 m) the wheel and most of the mill are under the south valley rim (~12.9 m at x -45); the eye line to the wheel runs up to 6 m under the ground (x -64). No scattered tree stands within 3.5 m of the line (check 8; S's own count read nothing, issue 6). One tree at (-63.7, -1.3), 4.9 m off the line, would be next in the way if the rim were ever lowered. The before shots (`round7_sightline_deck_*`) show the river bend between grassy banks and trees on the banks, no mill.

### Issues
1. **Bug (verified, lighting-atmosphere-artist, `day_night.gd`)**: in a cave, a storm raises the exposure 15 % (`CAVE storm exposure 1.2880` vs `1.1200`): `_env.tonemap_exposure *= 1.0 + 0.15 * storm` is not scaled by `(1.0 - cave)`, so the Gullet gets brighter whenever it storms outside. One-line fix: `*= 1.0 + 0.15 * storm * (1.0 - cave)`. `weather_check`'s "a cave looks the same in a storm and when dry" only compares the fog density; it should compare the exposure too (`qa_tithe_r7 cave` does and fails today).
2. **Bug (verified, multiplayer-engineer, `tests/net_check.gd`)**: the 3-player check failed 2 of 3 runs on `ERROR: 2 resources still in use at exit` (host and a in run 1, a in run 2; also `WARNING: 4 ObjectDB instances were leaked`). Cause by reading: net_check now adds a DayNight to the arena, which builds the static colour grade `DayNight._grade` (ImageTexture3D, `palette_grade()`); a static resource is never freed at exit and the runner treats every `ERROR` line as a failure. Not seen before round 7 (the arena had no DayNight). Fix on the test side (e.g. clear `DayNight._grade` / free the DayNight before `quit`), or a cleanup in `day_night.gd` `_exit_tree`.
3. Flaky (unassigned, not weather-related as far as I can see): run 2 `Expected got_coins=true` on a and b; runs 1 and 3 passed it. Rerun before blaming round 7.
4. Nit (suspected, lighting-atmosphere-artist / TD): the intro cinematic saves `DayNight.raining` (a bool) and restores it with `set_rain()`, so a world that was in drizzle, storm or break before the intro comes back as rain or overcast; and `set_rain(true)` during drizzle keeps drizzle, so the intro's "pouring" fades to a drizzle within ~10 s. Only matters if the intro plays on a world that is not overcast.
5. Nit (lighting-atmosphere-artist): `rain_chance = 0` (used by `visual_tithe_overhaul`, `visual_tithe_crows`, `qa_tithe_r4_perf` to keep pictures steady) still lets the weather step to the break after the first hold (4-9 min), so a long picture run can change look half-way. Either let 0 also stop the break, or have those tests hold `_weather_timer`.
6. Test flaw (environment-artist, `tests/qa_tithe_r7_sightline.gd`): the tree count reads `_trees`, which is empty when the trees come from the baked scene (`0 placed`), and the PASS summary is printed before the last `_fail`. Use the multimesh instances (as `qa_tithe_r6` and `qa_tithe_r7 trees` do).
7. Info: the storm by day at the bridge is darker than a dry night there (see "Weather look"). Owner's call.
8. Info: disk C: is nearly full (1.9 GB free at the end). Another worktree import will not fit.

### Not tested (owner playtest)
How the weather feels over a full session (time shares, holds, how often a storm comes); the rain and wind sound in a storm; storm by day at the bridge and in the woods with enemies about (too dark?); the F6 key; a real 2-PC game (does a guest who joins in a storm see it at once); the lantern in the Gullet's unlit rooms in motion, with and without the proposed cave value; the sky edge in rain (suspected above).

### Verdict
**Approved with nits, after issue 1.** Import clean, every listed check passes (weather, zone, realm, overhaul, round 6, sightline), the weather syncs to all three players, other zones and the dry look are unchanged, and the storm costs ~0.3 ms. Fix before commit: issue 1 (cave exposure in a storm, one line) and issue 2 (the network check's exit leak, 2 of 3 runs red). The lantern is acceptable as is; the cave value above is recommended.

Files from QA this round: `tests/qa_tithe_r7.gd` (parts `lantern`, `transition`, `trees`, `cave`), `tests/qa_tithe_r7_perf.gd` (perf_zone with a held weather), `tests/qa_tithe_r7_diff.gd` (picture difference and brightness), this section, shots `docs/tithelands_overhaul/shots/round7_qa_*.png` (21 lantern, 7 transition).
