# KINGDOM: start here (ChatGPT, Codex and other AI assistants)

KINGDOM is a dark fantasy co-op action RPG in **Godot 4.7.2 (GDScript)**: host-and-play for 1-10 players, Souls-style combat plus a hotbar. The owner has no coding experience. Claude Code builds the game on the owner's PC with a team of agents; this file tells any other assistant how to join in.

Repository: `https://github.com/doctorspence/Kingdom`, branch **`main`** (always the latest shared state).

## Read in this order
1. `HANDOFF.md`: where the project is right now ("Where we are", newest first).
2. `PRIORITIES.md`: the only "what's next" list.
3. `SPEC.md`: the owner's original brief and rules. Never edit it.
4. `WORLD_BIBLE.md`: lore, with canon labels (ESTABLISHED / PROPOSED / OPEN). Never promote a proposal to canon.
5. `CHATGPT_BRIDGE.md`: how to hand work to Claude Code, and how to see the results.
6. `CLAUDE.md`: the table of which doc covers which area (combat, zones, classes, loot, art direction...).

## The rules (from SPEC.md)
- Explain in plain language; the owner isn't a programmer.
- Ask the owner before any design change. If code and a doc disagree, ask before changing either.
- One step at a time; get it working, then make it good.
- Everything original: no names, lore or assets from other games.
- The currency is **coins**, never "gold".

## How to work on the game
**Design, ideas, tasks (ChatGPT in chat):** write an entry into `DESIGN_INBOX.md` under **Waiting** (format in `CHATGPT_BRIDGE.md` section 1), or give it to the owner to paste. Entries marked `decided` count as the owner's approval; Claude Code picks them up, builds them, and answers in `CLAUDE_OUTBOX.md`, with screenshots and check results in `reports/LATEST.md`.

**Code changes (Codex or another coding agent):**
- Work on your own branch (for example `codex/<topic>`) and open a pull request into `main`; don't push straight to `main`.
- Claude Code agents may be editing the same checkout on the owner's PC. Commit only files you changed; check `git status` first.
- Commit identity: "Kingdom Dev". Never commit `exports/` (big videos) or `.godot/`.
- Add a line to `HANDOFF.md` "Where we are" saying what you changed and what you checked.

## Running the game and checks (needs the owner's PC or Godot 4.7.2)
- Open the folder in Godot 4.7.2, or run `Play-WitchHunter.cmd` for the Witch-Hunter world test.
- Import / script-error check: `godot --headless --path . --import`
- Automated checks: `godot --headless --path . --script res://tests/run.gd -- <check>` (for example `combat_check`, `zone_check`, `realm_check`, `menu_check`). 3-player network check: `tests/run_net_check.ps1`.
- The Terrain3D plugin (`addons/terrain_3d/`) is in the repo; the Witch-Hunter world needs it.

## Map of the code
- `game/`: player, enemies, combat, characters, net (multiplayer), ui, world systems.
- `levels/`: the zones (Tithelands, Highcrown, Sallow Mire, Gullet, realm = the open world, witch_hunter = world test).
- `data/`: `.tres` data for classes, enemies, weapons, items, loot tables.
- `tests/`: headless checks and picture tests. `tools/`: build scripts, dashboard, wiki, game report.
- `assets/`: models, textures, sounds. `docs/`: detailed plans and concept notes.
