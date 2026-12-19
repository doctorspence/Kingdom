# Tithelands overhaul, round 7: plan, file owners, progress

*technical-director (Opus), 2026-12-14. A small round (owner: small rounds, 3 items, 2-3 agents). Owner's answers to the round-6 questions, in chat 2026-12-14: (1) "idc dont ask me that rn": hamlet, bridge and Hobb's men stay OPEN, not asked again for now; (2) Hobb's trophy pole: not answered, left alone; (3) "do ur recomended": keep the zone fog, open a sightline to the mill through the trees; (4) "yes but want it mostly dark and cloudy rainy": build a fuller weather system; (5) "yes but test it": the softer belt lantern also dims the cave lantern, accepted if it tests OK.*

**Where:** the main folder. Round 6 (312750e) is in the history of the checked-out branch `codex/kingdom-playtest-1213` (another session switched the folder to it). Other sessions' **uncommitted** work at the start (`git status`): `game/characters/character_model.gd`, `game/world/castle_dressing.gd`, `game/world/enemy_sleep.gd`, `game/world/gullet.gd`, `game/world/gullet_camp.gd`, `game/world/plant_scatter.gd`, `levels/sallow_mire/sallow_mire.tscn`, `levels/sallow_mire/mire_pools.gd`, `tools/make_zone_scenes.gd`. Never edit, revert, stash or commit those. Nobody commits. Nobody edits `HANDOFF.md` or `SPEC.md`. `tithelands_env.tres` and `water.tres` are read-only (weather changes the environment at run time in code).

## 1. Items and owners (exclusive)
| # | Owner | Item | May modify (only these) |
|---|---|---|---|
| W | `lighting-atmosphere-artist` | Weather that changes over time: overcast, drizzle, rain, storm, a rare brief thinner-cloud break; mostly dark and rainy; gradual; host decides, clients follow; no rain underground | `game/world/day_night.gd`, `game/audio/zone_audio.gd` (weather reads only), `game/world/mist.gd` (weather reads only), `game/ui/hud.gd` (the F6 debug key lines only), new `tests/weather_check.gd`, new `tests/visual_weather.gd` |
| S | `environment-artist` | Sightline from the broken bridge to the mill: remove or thin a few trees at the river bend so the wheel (or the mill roof and wheel housing) reads through the mist | `levels/tithelands/tithelands_land.gd` (tree clearing only), new `tests/qa_tithe_r7_sightline.gd` if useful |
| N | `multiplayer-engineer` (after W) | Review the weather sync against the `game/net/` conventions; add a weather assertion to the network check | `tests/net_check.gd` (weather lines only), `tests/run_net_check.ps1` (expected strings only); `day_night.gd` sync lines only if a bug is found (W finished by then) |
| Q | `qa-engineer` (after all) | Review W, S, N; lantern in the Gullet vs round 5 (2.2 / 15 m) | `docs/tithelands_overhaul/QA_REPORT.md` (Round 7), new `tests/qa_tithe_r7*.gd`, shots `round7_qa_*` |
| TD | technical-director | plan, docs, integration, a tiny cave-lantern value if QA finds caves too dark | this file, `STATUS.md`, `PRIORITIES.md`, `TODO.md`, `DESIGN_INBOX.md`, `CLAUDE_OUTBOX.md`, `game/player/player.gd` (lantern lines only, only if needed) |

## 2. Weather design (W)
- States: **break** (thinner cloud), **overcast**, **drizzle**, **rain**, **storm**. Overcast = today's dry look exactly (no change to the baseline, so dry-weather tests and other zones stay pixel-identical). Wet states darken as rain does today, storm most. Break is a little lighter than overcast, never warm or golden, rare and short.
- Mostly dark: rough share of time overcast 30 %, drizzle 25 %, rain 25 %, storm 12 %, break 8 %. Changes step through neighbours (no break straight to storm). Holds of minutes (4-9 like today; break 1.5-3).
- Gradual: rain, cloud and fog ease over tens of seconds. The ground wets and dries as now.
- Host picks the state and sends it with the clock (same `@rpc("authority")` sync, joiners get it on connect); saved in `to_dict` with the old `"raining"` key still read.
- Compatible: `DayNight.raining`, `rain_amount`, `wet_ground`, `set_rain(on)` keep working (intro cinematic, HUD F6, outpost vfx, tests set them). A new world starts overcast; the first change comes after the first hold, so perf and visual checks stay deterministic.
- Underground and indoors (`cave`): no rain, as today. All zones share the one DayNight (the streamed realm), so the weather is global.
- Cost: the one rain particle system (6000 max) is reused; drizzle uses fewer. No new shadowed lights, no new full-screen passes.

## 3. Order
W and S in parallel. N after W. Then Q alone on the PC for timing checks (perf before = worktree `.claude/worktrees/tithelands-r5` at 41b303f, or a fresh one at the round-6 commit). TD files the docs meanwhile.
Accept: import clean, 0 SCRIPT ERROR; `weather_check`, `zone_check`, `tithe_overhaul_check`, `realm_check`, `qa_tithe_r6`, the 3-player net check (weather assertion passes; surge failure only if it already fails on HEAD); FPS within noise at the 17 `perf_zone` spots in dry weather, and storm costs little; shots of each weather state by day and night; the mill reads from the bridge.

## 4. Progress notes (TD)
- **W (lighting):** done; `day_night.gd`, `zone_audio.gd`, `mist.gd`, `hud.gd` (F6), new `weather_check.gd`, `visual_weather.gd`, 21 shots `round7_weather_*`.
- **S (environment):** no change possible by trees (0 on the line; the valley rim blocks). Its diagnostic test was superseded by QA's `qa_tithe_r7 trees` and removed by the TD. Owner question.
- **N (multiplayer):** sync reviewed; `_net_sync` made reliable; `weather_synced` in the net check.
- **Q (qa):** approved with nits; must-fix: storm brightened caves; net-check "resources still in use" at exit.
- **TD fixes after QA:** `day_night.gd` storm exposure `* (1.0 - cave)`; `rain_chance` 0 now holds the weather (no break mid picture run); `tests/net_check.gd` frees DayNight's static colour grade at exit; `player.gd` cave lantern (QA's proposal: `LANTERN_CAVE_POWER` 2.0, `LANTERN_RANGE` 11, `LANTERN_CAVE_RANGE` 14, blended by `DayNight.cave`). Rechecked: import, `weather_check`, `qa_tithe_r7 cave` (storm = overcast underground), net check.
