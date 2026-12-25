# KINGDOM agent workflow: how the development team works together

*Set up 2026-12-01. Every agent on the team reads this before working. It adds to `CLAUDE.md`; it never overrides `SPEC.md` (never edited), `CLAUDE.md` or the owner. If they disagree, the owner and `SPEC.md` win.*

The team is 12 Claude Code subagents in `.claude/agents/`. Each one is a Markdown file with a `model:` line (`opus` or `sonnet`), a description Claude uses to pick it, a tool list, and its instructions.

| Agent (file) | Model | Discipline |
|---|---|---|
| `technical-director` | opus | Lead: plans, delegates, assigns files, integrates, reviews architecture |
| `gameplay-programmer` | sonnet | Player movement, combat, stamina, health/damage, abilities, interactions |
| `ai-programmer` | sonnet | Enemy/NPC behaviour, aggro, navigation, patrols, bosses |
| `multiplayer-engineer` | sonnet | `game/net/`, authority, replication, sync, join/leave |
| `qa-engineer` | opus | Independent testing, regression, review, acceptance |
| `environment-artist` | sonnet | Terrain, ground, vegetation, rocks, roads, natural props |
| `architecture-artist` | sonnet | Buildings, castles, walls, gates, towers, bridges, interiors |
| `lighting-atmosphere-artist` | sonnet | Lighting, fog, shadows, sky, weather look, grading |
| `world-designer` | opus | World structure, zones, dungeons, storytelling, canon |
| `character-artist` | sonnet | Human characters, armour, clothing, equipment (UAL1) |
| `creature-enemy-artist` | sonnet | Enemies, creatures, bosses, creature skeletons |
| `animation-specialist` | sonnet | Animation, blending, retargeting, animation state |
| `player-combat-specialist` | opus | How the player moves and reacts in a fight: roll, guard walk, shield pushback, hit reactions, attack variants (`game/characters/combat_body.gd`). Added 2026-12-01 at the owner's request; the 13th agent |

## A. Project hierarchy
- **Owner**: final say on design, canon, scope, commits and pushes.
- **Technical Director**: coordinates assignments, delegates, tracks dependencies, resolves conflicts, reviews architecture. Does not build most features itself.
- **Specialist agents**: own their discipline, implement delegated work, say what they depend on, report completion.
- **QA Engineer**: independently validates changes, reports bugs and regressions to the responsible agent, confirms acceptance criteria.
- **World Designer**: maintains world consistency and canon; reviews proposed narrative and environmental changes.

### How agents are actually started (Claude Code 2.1.332, checked 2026-12-01)
- **Subagent mode (default).** The main Claude Code session starts an agent by name (the Agent tool, or the owner typing "use the qa-engineer agent to ..."). The agent works in its own fresh context and returns one report. **Every team agent has the Agent tool and can start other team agents itself** (tested 2026-12-01: technical-director started qa-engineer). So the Technical Director can run a whole job: start the specialists, collect their reports, start QA. Rules for this are in section J.
- **Agent Teams mode.** `.claude/settings.json` sets `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1` (experimental). Start the lead in an interactive terminal in this folder: `claude --agent technical-director`. The lead spawns teammates by agent name, they share a task list (`TaskCreate` / `TaskList` / `TaskUpdate`) and message each other directly (`SendMessage`). Teams don't work in `claude -p` mode.
- Agents only know what is in the files and in the brief they are given. Briefs must be self-contained.

## B. Parallel execution
Agents work at the same time whenever their tasks are independent (separate files, no waiting on each other's output). Several agents run in parallel when the main session or the starting agent starts them together.

Examples:
- **Environmental overhaul:** environment-artist (terrain, grass, vegetation, props) + architecture-artist (buildings, walls) + lighting-atmosphere-artist (fog, lighting) + world-designer (storytelling, consistency review), then qa-engineer validates.
- **Combat overhaul:** gameplay-programmer (player combat, stamina) + ai-programmer (enemy combat behaviour) + animation-specialist (attack and reaction clips) + multiplayer-engineer (sync), then qa-engineer runs regression.
- **Character creation:** character-artist (human models, armour) + creature-enemy-artist (creatures) + animation-specialist (rigs and clips), then qa-engineer checks integration.

**Don't launch an agent on a dependent task before its inputs are ready** (e.g. animation timing before the attack's design is fixed, QA before the build is done, lighting a room before its walls exist).

## C. File ownership and conflict prevention (mandatory)
Before launching parallel agents, the Technical Director (or the main session):
1. Lists every file each agent needs to modify.
2. Gives each file **one owner** for the stage. The list goes in each agent's brief.
3. Names shared dependencies. Shared hot files: `game/player/player.gd`, `game/enemies/enemy.gd`, `game/net/*`, `project.godot`, shared level scenes (`levels/*/*.tscn`), `HANDOFF.md`, `TODO.md`, `PRIORITIES.md`, `DESIGN.md`.
4. Never lets two agents modify the same scene, script or doc at the same time.
5. Serializes unavoidable shared edits: one agent finishes, then the next starts.
6. Integrates the specialists' changes after they finish (the Technical Director).
7. Runs `git status` before and after each implementation stage.

Every agent:
8. Runs `git status` before editing. If a file it needs has changes it did not make, it **stops and reports**. Other sessions often work in this folder at the same time (`HANDOFF.md`, "Two sessions at once").
9. Never overwrites, reverts, stashes or discards another agent's or session's uncommitted work, including "to resolve a conflict".

Separate branches or git worktrees (Agent tool `isolation: "worktree"`) are fine for long, risky work that must not disturb `main`, but don't add them for small tasks.

## D. Communication: every agent's report
Every agent ends with this, in plain language (the owner has no coding experience):
```
- Task assigned:
- Files inspected:
- Files modified: (or "none")
- Dependencies: (what this needed / what waits on it)
- Implementation completed:
- Tests performed: (exact check names / commands)
- Tests passed or failed: (real output for failures)
- Remaining problems:
- Work needing another agent: (which agent, what, which files)
- Agents I started: (name, one-line brief, result; or "none")
- Verified vs assumed: (what I checked myself vs what I'm taking on trust)
```
Agents report to whoever started them (the Technical Director or the main session). In Agent Teams mode teammates may also message each other directly for reviews and questions.

## E. Canon and design protection
All agents read the docs for their area first (`CLAUDE.md` has the table). Four labels, used everywhere:
- **Established canon**: approved and documented (`SPEC.md`, owner decisions, `WORLD_BIBLE.md` ESTABLISHED).
- **Approved implementation**: approved design, ready to build (`DESIGN.md`, `DESIGN_INBOX.md` Filed, `PRIORITIES.md`).
- **`idea, not decided yet`**: a proposal only. Never built, never written into a doc as fact.
- **Experimental**: a test build not yet approved to stay.

Never turn a proposal into established lore or a permanent game system without the owner's approval. `WORLD_BIBLE.md` keeps its own labels (ESTABLISHED / PROPOSED / OPEN / RETIRED): preserve them. Ask the owner before any design change (`CLAUDE.md`, "How to work"). Everything original; currency is coins.

## F. Quality control
Every assignment has **acceptance criteria** before work starts. QA checks, as relevant:
- Godot 4.7.2 compatibility: project imports (`--headless --path . --import` after new `class_name` scripts) and loads.
- Broken references (missing scripts, resources, node paths).
- Runtime errors in the console.
- Collision (no falling through, no invisible walls, nothing floating: `float_audit`).
- Navigation and routes (walk checks with a real player body).
- Multiplayer (`tests/run_net_check.ps1`).
- Performance (`perf_zone` before/after).
- Visual consistency with `DESIGN.md` 12.1 (`visual_env` screenshots).
- Existing functionality (the regression checks for the touched area).

Checks run one at a time on port 31499; port 31415 is the owner's live game. Commands are in `HANDOFF.md` "Things to know". Nobody claims a check passed without running it. QA separates verified bugs from suspected issues. Things a headless check can't judge (feel, looks, real multi-PC network) are listed for the owner to playtest.

## G. Git workflow
- Check the current branch and `git status` before starting.
- Never commit unfinished work. Never commit another agent's or session's unrelated changes.
- Don't overwrite uncommitted changes.
- Commit logically grouped, reviewed (QA-verified) work, only when the owner has authorized commits for that work. Local identity "Kingdom Dev".
- **Don't push without the owner's authorization.** (`CLAUDE.md` says to push after committing so ChatGPT can see the work; for agent-team work, ask the owner first.)
- Never modify `SPEC.md`.

## H. The older studio agents
Before this team, the project set up other agents that are **still in `.claude/agents/`** (owner's choice, 2026-12-01: keep both):
- The `kingdom-*` studio (10 agents, led by `kingdom-creative-director`, rules in `AGENT_STUDIO.md`, board in `AGENT_BOARD.md`).
- The Highcrown team (`highcrown-architect`, `godot-level-builder`, `highcrown-environment`, `highcrown-qa`), for the Highcrown legacy dungeon only (`docs/highcrown/`).

Several old agents overlap with the new ones:
| New agent | Overlapping older agent |
|---|---|
| `technical-director` | `kingdom-technical-architect` (review), `kingdom-creative-director` (lead) |
| `gameplay-programmer`, `ai-programmer` | `kingdom-gameplay-engineer` |
| `qa-engineer` | `kingdom-qa-playtest`, `highcrown-qa` |
| `world-designer` | `kingdom-world-level`, `highcrown-architect` |
| `environment-artist`, `lighting-atmosphere-artist` | `kingdom-technical-artist`, `highcrown-environment` |
| `character-artist`, `creature-enemy-artist`, `animation-specialist` | `kingdom-character-animation` |

Rules while both exist:
1. **Use the new team by default** for new work.
2. Use a Highcrown agent only to continue Highcrown work under `docs/highcrown/`.
3. The new team has no game designer (numbers/specs), UI/UX or integration/build role. For that work use `kingdom-game-designer`, `kingdom-ui-ux` or `kingdom-integration-build`, following this file's sections C, D and G.
4. Never run an old and a new agent on the same task or the same files.
5. Retiring the old agents is the owner's call.

## I. Models
Set by the `model:` line in each agent file. `opus` and `sonnet` are aliases for the newest model of that family. Change one agent by editing its line; change one run by passing a model when starting the agent (the starter's choice wins over the file); **the environment variable `CLAUDE_CODE_SUBAGENT_MODEL` overrides every agent's line**, so leave it unset to get the assigned models. If an agent can't get its model, it should say so, not claim it ran on it.

Checked 2026-12-01 (each agent's own report of the model in its system prompt): `technical-director` and `qa-engineer` reported claude-opus-5-5; `gameplay-programmer` reported claude-sonnet-5-5.

## J. Agents starting other agents
Every team agent can start another with the Agent tool (by name). The started agent runs in a fresh context, knows only its brief, and returns its report to the agent that started it.
1. **The Technical Director is the normal starter.** It starts specialists for a planned job and QA afterwards.
2. **A specialist starts another agent only for work its own assignment needs and that is outside its discipline**, e.g. the gameplay-programmer asking the animation-specialist for a clip, or any agent asking qa-engineer to check its finished work. Never to hand off its own assigned work, and never for unrelated work it noticed (report that instead).
3. **The brief must be self-contained**: the task, why, the exact files the new agent may edit, acceptance criteria, and "report using section D".
4. **File ownership still applies (section C).** Never give a started agent a file you, or any other running agent, are editing. If the work needs such a file, finish your edit first, or report to the Technical Director instead.
5. **Keep chains short.** At most two levels below the agent the owner or main session started (e.g. technical-director -> gameplay-programmer -> animation-specialist). Never start an agent of your own type, and never start the agent that started you.
6. **Parallel only when independent**: start several at once only when their files don't overlap and none needs another's output.
7. **Report it**: list every agent you started, its brief in one line, and its result, in your own section D report. A started agent's claims are not verified until QA checks them.
8. Owner approvals still apply: a started agent cannot approve design changes, commits or pushes, and neither can the agent that started it.

## K. The team dashboard
A page on the owner's PC that shows every agent and what it is doing, starts new tasks, and has the game wiki.
- **Open it:** double-click `tools/dashboard/Start dashboard.cmd`. It opens http://localhost:8765 in the browser. Close its window to stop it. Only this PC can reach it.
- **The team:** one card per agent with its model. An amber card is working (task and session shown); otherwise it shows the last thing it did and the model that actually ran. Older studio agents are folded away at the bottom.
- **Recent agent runs:** every agent run in the last 7 days, including agents started by other agents, with the model really used.
- **Claude Code sessions:** every session open in this project and whether it is busy or idle.
- **New task:** a title, what to do, who leads it (default `technical-director`), and how much it may do without asking (Auto, Accept edits, Plan only, Ask me). It starts a new background Claude Code session (`claude --bg --agent <agent> --permission-mode <mode>`) with "Follow CLAUDE.md and KINGDOM_AGENT_WORKFLOW.md" in front of the task. Open it with `claude attach <id>` in a terminal; `claude stop <id>` stops it.
- **States and Retry:** a dashboard task shows `working` only while Claude Code says its session is busy. Otherwise it shows `finished`, `stopped` or `failed: usage limit`, with the session's last message. A task that failed or stopped gets a **Retry** button: it starts a new session with the same title, instructions, agent and mode, and the old row then says "retried as <id>".
- **Two Claude accounts (the orchestrator):** `tools/dashboard/accounts.json` lists the owner's accounts: Claude1 (Spencer2) in the normal `~/.claude` folder and Claude2 (Spencer) in `~/.claude-account2`. Every `claude` command the dashboard runs uses the chosen account's folder (`CLAUDE_CONFIG_DIR`). The New task form has a "Which Claude account runs it" box (remembered between visits). The bar at the top shows each account: who it is signed in as, how many of its sessions are busy, and whether it hit its usage limit in the last 5 hours; a signed-out account has a **Log in** button that opens a terminal running `claude auth login` for that account (the owner signs in there). Sessions and agent runs from both accounts are listed together with an account tag, and Open attaches with the right account. A task that failed on a usage limit gets **Retry on <the other account>**. Every task is told which account it runs on and which other tasks are running, so both accounts can work in this folder without editing the same files.
- **Game wiki (2026-12-10):** the **Game wiki** link at the top (http://localhost:8765/wiki) opens a wiki of the game: overview, characters (classes, paths, people, named foes), monsters (every enemy with a portrait, stats, attacks, loot and where it appears), items (numbers and where each one drops), locations (with their chests and a plan of who stands where), factions, an **attribute matrix** (every enemy's numbers side by side) and a reader for every design doc, with search (`/`). It reads the game's own files each time (`python -I tools/wiki/build_wiki_data.py`: `data/enemies`, `data/loot`, `data/items`, `data/vendors`, `data/enemy_looks`, `data/classes`, `data/subclasses`, `data/factions`, and the level and spawn files for "found in"), so it is never out of date. Hand-written text (zones, story people, canon labels) is in `tools/wiki/content.json`: keep its labels in step with `WORLD_BIBLE.md` and never mark a proposal as established. In the matrix, typing a new value only **proposes** it (saved in `tools/wiki/proposals.json`, local); **Send to the team** fills the New task form with "apply these changes" (for `gameplay-programmer`), and nothing changes in the game until that task runs. Portraits: `tools/wiki/portraits/<enemy file>.png`, made by `tests/visual_wiki_portraits.gd` (windowed, about 30 s for all; name enemy ids after it to redo only those). Run it after adding or re-dressing an enemy. Needs Python (the dashboard says so if it is missing).
- **Needs you and Open:** dashboard tasks run as background sessions, which the Claude app's sidebar doesn't show. When one is stuck on a permission prompt (Claude Code reports `status: waiting`, `waitingFor: permission prompt`), the page shows a red banner at the top, a red card on the agent, `needs you: permission prompt` in the lists, and "(1)" in the browser tab title. Its **Open** button opens a terminal window on this PC attached to that task (`claude attach <id>`), to answer it or talk to it; closing the window leaves the task running. Every background task in the lists has an Open button.
- Files: `tools/dashboard/server.ps1` (the server), `index.html` (the page), `accounts.json` (the accounts), `tasks.log` and `tasks/<id>.json` (tasks started from the page and their full instructions; local, not committed).
- It reads Claude Code's own record files (`~/.claude/projects/.../subagents/*.meta.json` and `claude agents --json`). They aren't a published format, so a Claude Code update could break parts of the page.


## L. Weapon art department (specialist subagents)
The weapon-art pipeline has six dedicated weapon agents plus the existing animation specialist. Start `weapon-art-director` (Opus) as the lead for a multi-weapon or multi-stage weapon assignment; it coordinates the specialists and reports to the main session / technical director. For a single asset, the orchestrator may start only the needed specialists.

| Agent | Model | Responsibility |
|---|---|---|
| `weapon-art-director` | **Opus** | Weapon visual standards, family consistency, reviews, approval checklist and coordination; no production mesh work |
| `weapon-concept-artist` | **Sonnet** | Original weapon designs, silhouette, orthographic/modeling sheets and material callouts |
| `weapon-3d-artist` | **Sonnet** | High-poly/source and game-ready weapon geometry, components, scale, pivots and exports |
| `weapon-hard-surface-artist` | **Sonnet** | Retopology, UVs, mesh cleanup, LODs, collision proxies and optimization |
| `weapon-texture-artist` | **Sonnet** | Hand-painted material textures for metal, wood, leather, cloth, wear and faction details |
| `weapon-lookdev-artist` | **Sonnet** | Godot preview scenes, weapon material presentation, gameplay readability and visual review |
| `animation-specialist` (existing) | **Sonnet** | Grip alignment, weapon sockets, draw/sheath/attack/block animation compatibility and character integration; coordinate with `character-artist` |

### Recommended order and handoffs
1. Weapon Art Director confirms the approved brief, existing assets, style, gameplay use and acceptance criteria.
2. Weapon Concept Artist delivers the approved design sheet and modeling callouts.
3. Weapon 3D Artist builds the source mesh and hands it to Weapon Hard-Surface Artist for game-ready cleanup, UVs and export preparation. They may collaborate, but one agent owns each file at a time.
4. Weapon Texture Artist creates materials from the approved UVs and concept.
5. Weapon Look-Development Artist validates the assembled asset in Godot under neutral and gameplay lighting; model/texture fixes return to their original owners.
6. Existing Animation Specialist verifies grip, socket, draw/sheath and combat animation fit with the Character Artist where needed.
7. Weapon Art Director performs the final visual review. QA Engineer or the relevant QA agent checks import/runtime regressions for integrated assets.

Do not launch all specialists automatically for every weapon. For a small simple weapon, the 3D Artist may own geometry and UVs while the Texture Artist and Lookdev Artist are called only when needed. For a full weapon family, parallelize only independent concepts or assets; each asset file has one writer. These agents create art assets only: weapon damage, attack timing, rarity, drop rules, unlocks and combat behavior remain with the established design/engineering owners and require the usual approval process.
