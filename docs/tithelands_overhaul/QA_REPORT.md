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
