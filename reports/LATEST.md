# KINGDOM game report (latest)

*Made by `tools/game_report.ps1` on the owner's PC, 2026-12-01 02:22. Rules: `CHATGPT_BRIDGE.md`. Earlier reports are in this file's git history.*

- **Branch / last commit:** `main` / e5fa154 Opening cinematic: a camera flight from Highcrown's crypt back through the sewers, Great Hall, gate, siege camp, village and Tithelands to the player's shoulder
- **What changed / why this report:** Test of the ChatGPT game report: standard Tithelands shots, one requested spot (looking north toward Highcrown's gate), the movement check

## Checks
| Check | Result | First failures |
|---|---|---|
| `movement_check` | PASS: 0 problem(s) |  |

## Frame rate at the standard spots
- FPS env_bandit_camp: 55 (1540 draw calls, 3434k primitives)
- FPS env_bandit_camp_in: 51 (648 draw calls, 1105k primitives)
- FPS env_ford_camp: 67 (1180 draw calls, 2511k primitives)
- FPS env_raider_camp: 49 (1199 draw calls, 5083k primitives)
- FPS env_camp_hearth: 46 (1053 draw calls, 3888k primitives)
- FPS env_road_crossroads: 46 (557 draw calls, 1476k primitives)
- FPS env_river_bank: 60 (1458 draw calls, 2169k primitives)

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

### spot_toward_highcrown
![spot_toward_highcrown](shots/spot_toward_highcrown.jpg)

