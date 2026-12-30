# KINGDOM: notes for Claude Code

Read automatically at the start of every Claude Code session. Keep it short: the details live in the files below.

## Start of every session
0. If a GitHub remote is set up, `git pull` first: ChatGPT may have added notes to `DESIGN_INBOX.md` on GitHub.
1. `HANDOFF.md`: where we are right now, plus the paths, ports and gotchas.
2. `PRIORITIES.md`: what to do next. It's the only "next" list.
3. `SPEC.md`: the owner's original brief and the "How to work" rules. Never edit it.
4. `WORLD_BIBLE.md`: established world facts, proposed lore and open questions. Preserve its canon-status labels; do not promote proposals to canon.
5. `DESIGN_INBOX.md`: design and art-direction decisions from the owner's ChatGPT chats. Tell the owner what's new under "Waiting", then follow "How Claude Code handles the inbox" in that file.

Before working on an area, read its doc:
| Area | Doc |
|---|---|
| World history, factions, mythology, narrative mysteries and canon status | `WORLD_BIBLE.md` |
| Game design, combat, classes, stats, loot, death, art direction (section 12.1), palette | `DESIGN.md` |
| Zones 1-3 layout and story (Tithelands, Highcrown, Barrow Fells) | `ZONES_DESIGN.md` + the `ZONE*_MAP` images |
| Zone 1 rebuild and performance plan | `ZONE1_OVERHAUL.md` |
| Zone 1 Greenwood look (trees, limestone, plants, light) | `GREENWOOD_OVERHAUL.md` |
| The Gullet dungeon and Harl the Delver | `GULLET_DESIGN.md` + `GULLET_MAP.svg` |
| White Knights Outpost (north end of zone 1), its asset library | `OUTPOST_PLAN.md` + `assets/outpost/MANIFEST.md` + `docs/outpost/` |
| Martial / Vanguard / Mystic classes, subclasses, factions | `CLASS_PLAN.md` |
| Enemy posts, idle life, alert ladder, patrols, moves made together in a fight, nerve, searching (built) | `ENEMY_LIFE_PLAN.md` |
| Enemy loot: what each enemy carries and can drop, creature materials, drop chances | `LOOT_PLAN.md`, all tables in `DROP_TABLES.md` |
| Crouch, stealth, awareness meter, sneak attack (plan, not built) | `STEALTH_PLAN.md` |
| Art and audio shopping list | `ART_NEEDS.md` |
| Checklist by phase, playtest (🧪) items | `TODO.md` |
| The development team: 12 agents in `.claude/agents/` (see "Agent team" below) | `KINGDOM_AGENT_WORKFLOW.md` |
| The game wiki in the team dashboard (characters, monsters, locations, attribute matrix; `tools/wiki/`, portraits by `tests/visual_wiki_portraits.gd`) | `KINGDOM_AGENT_WORKFLOW.md` section K |
| The older AI studio (`kingdom-*` agents) and its board | `AGENT_STUDIO.md` + `AGENT_BOARD.md` |
| ChatGPT ⇄ Claude bridge: inbox entry types, approval rule, outbox, game reports with screenshots, the scheduled check | `CHATGPT_BRIDGE.md` + `CLAUDE_OUTBOX.md` + `reports/LATEST.md` |
| The opening cinematic (camera flight from the crypt to the player's shoulder; route, timing, voice-over) | `docs/INTRO_CINEMATIC.md` + `game/cinematic/intro_route.gd` |
| Highcrown (castle, zone 2), the Sallow Mire (swamp, zone 3), zone travel, the faction tiers, the new enemies | `CASTLE_SWAMP_PLAN.md` |
| Blackthorn Vale, the witch hunters' valley (zone 4, east of the Mire): its enemies, where they stand, its lore and build rounds | `levels/witch_hunter/ENEMIES_AND_LORE_PLAN.md` + `levels/witch_hunter/BUILDINGS_PLAN.md` |

## How to work (from SPEC.md)
- The owner has no coding experience. Explain in plain language.
- Ask before any design change. If the code and a doc disagree, ask before changing either one.
- One step at a time. After each step, say how to run it and what to test.
- Don't gold-plate: get it working, then make it good.
- Everything stays original: no names, lore or assets from other games.
- The currency is **coins**, never "gold".

## Agent team
A permanent team of 12 specialist agents lives in `.claude/agents/`. Rules are in `KINGDOM_AGENT_WORKFLOW.md`; every agent follows it.
- Large or multi-discipline tasks: the `technical-director` (Opus) plans and coordinates them, starting the specialists itself.
- Every team agent can start other team agents (workflow section J).
- Use the specialist for its area (programmers, artists, `world-designer`, `animation-specialist`); run independent tasks in parallel.
- Assign each file to one agent before any parallel editing (workflow section C).
- Respect each agent's `model:` line (Opus: technical-director, qa-engineer, world-designer; Sonnet: the rest). Don't claim a model was used without verifying it.
- `qa-engineer` reviews every substantial change.
- Agents respect the docs and canon labels (workflow section E) and never edit `SPEC.md`.
- The older `kingdom-*` and `highcrown-*` agents are still installed; workflow section H says when to use them.
- Team dashboard (who is doing what, start new tasks): double-click `tools/dashboard/Start dashboard.cmd` (workflow section K).

- Weapon art subteam: `weapon-art-director` (Opus), `weapon-concept-artist` (Sonnet), `weapon-3d-artist` (Sonnet), `weapon-hard-surface-artist` (Sonnet), `weapon-texture-artist` (Sonnet), `weapon-lookdev-artist` (Sonnet), plus existing `animation-specialist` (Sonnet) for weapon grip and animation integration. See `KINGDOM_AGENT_WORKFLOW.md` section L.

## After making changes
- Update `HANDOFF.md` ("Where we are"), tick items in `TODO.md` / `PRIORITIES.md`, and update the area doc if the design changed.
- Commit (local identity "Kingdom Dev"). Commit only your own files: check `git status` first.
- If a GitHub remote is set up, push after committing. ChatGPT reads this project from GitHub (read-only), so unpushed changes are invisible to it.

## Design decisions made in ChatGPT
They arrive in `DESIGN_INBOX.md`: written there by ChatGPT or Codex through GitHub, or pasted in by the owner. If the owner pastes a decision straight into chat, add it to the inbox under "Waiting" first, then handle it like the others.

Since 2026-12-01 the **bridge** in `CHATGPT_BRIDGE.md` applies: an inbox entry marked "decided" counts as the owner's approval (stop only on clashes with `SPEC.md` or established canon, and the other cases listed there). Answer every entry in `CLAUDE_OUTBOX.md`, and run `tools/game_report.ps1` so ChatGPT can see the result in `reports/LATEST.md`. A scheduled task on the owner's PC checks the inbox.

## Posting screenshots to Discord
When the owner asks for a screenshot in Discord, run this (any Claude account on this PC can; the webhook is saved for this Windows user). **Never put the word "Claude" (or claude-1 / claude-2) in a Discord caption** (owner, 2026-12-10): just say what the picture shows.
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\reals\Documents\KINGDOM-AI-BRIDGE\discord\Send-DiscordScreenshots.ps1" -Caption "what the picture shows" "C:\full\path\image.jpg"
```
`tools/game_report.ps1` now posts its new screenshots to Discord by itself, captioned "Game report" (`-NoDiscord` skips it). Game screenshots and videos under 9 MB only. Never print or ask for the webhook URL. Post only when the owner asks, apart from `game_report.ps1`'s automatic post. Test the webhook with `-Check` (posts nothing); put `-Caption` before any file paths.
