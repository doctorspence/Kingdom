# KINGDOM game report (latest)

*Made by `tools/game_report.ps1` on the owner's PC, 2026-12-13 22:49. Rules: `CHATGPT_BRIDGE.md`. Earlier reports are in this file's git history.*

- **Branch / last commit:** `main` / f866103 AGENTS.md start page for ChatGPT/Codex
- **What changed / why this report:** Everything synced to main for ChatGPT; see AGENTS.md

## Checks
| Check | Result | First failures |
|---|---|---|
| `combat_check` (run by hand) | FAIL (2) | light attack hits the Marauder (0 damage); two blocks in a row are counted. Cause: the new enemy reflex block |

## Frame rate at the standard spots
- FPS env_bandit_camp: 37 (1898 draw calls, 2294k primitives)
- FPS env_bandit_camp_in: 37 (1352 draw calls, 2021k primitives)
- FPS env_ford_camp: 52 (1757 draw calls, 2522k primitives)
- FPS env_raider_camp: 47 (1356 draw calls, 3625k primitives)
- FPS env_camp_hearth: 77 (1342 draw calls, 3448k primitives)
- FPS env_road_crossroads: 77 (743 draw calls, 1504k primitives)
- FPS env_river_bank: 65 (1673 draw calls, 1614k primitives)

## Screenshots
Midday unless the note says otherwise. `env_*` are the standard Tithelands spots; `spot_*` are requested spots.

### env_bandit_camp
![env_bandit_camp](shots/env_bandit_camp.jpg)

### env_bandit_camp_in
![env_bandit_camp_in](shots/env_bandit_camp_in.jpg)

### env_camp_hearth
![env_camp_hearth](shots/env_camp_hearth.jpg)

### env_ford_camp
![env_ford_camp](shots/env_ford_camp.jpg)

### env_raider_camp
![env_raider_camp](shots/env_raider_camp.jpg)

### env_river_bank
![env_river_bank](shots/env_river_bank.jpg)

### env_road_crossroads
![env_road_crossroads](shots/env_road_crossroads.jpg)

