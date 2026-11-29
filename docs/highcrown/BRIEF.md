# Highcrown Keep: the owner's brief (pasted in chat 2026-11-29, verbatim)

Reference pictures in this folder: reference_legacy_dungeon.webp (the target layout) and reference_asset_sheet.webp (the asset collection to build from).

Added 2026-11-29 (owner, in chat, no text): reference_crypts_sheet_a.webp and reference_crypts_sheet_b.webp, "The White Knight Crypts" asset sheets for B1 (heretical reliquaries, defiled statues, experiment hall and alchemy tanks, catacomb architecture, bonework and ossuaries, corrupted growths, ritual and containment, restraints, sewers, key set pieces, VFX). They light the corruption in toxic green; the game's black stone currently glows violet (castle_works.gd), so the colour is an open question for the owner.

Added 2026-11-29 (owner, in chat, no text; the picture was not saved to disk, so the owner needs to drop it here as reference_interiors_sheet.webp): "Highcrown Keep: Interior Asset Collection", one panel per room type: Great Hall / throne room, chapel / sanctum, noble wing, barracks, armoury, smithy, gatehouse, towers and wall walks, archives / library, prison / holding, stables, storage, exterior detail, modular kit, floor variants (stone, worn stone, castle tile, marble, mosaic, wood plank, herringbone, red and blue rugs, carpet runner), lighting and decor, interactables (doors, levers, winch, cage).

KINGDOM — HIGHCROWN KEEP
Full Legacy Dungeon Redesign + Opus/Sonnet Subagent Team
You are the lead level designer, world architect, technical director, and development coordinator for KINGDOM.
Your assignment is to transform the existing Highcrown Keep into a massive, interconnected, multi-level fortress dungeon inspired by the exploration, verticality, shortcuts, and interconnected architecture of Elden Ring's Legacy Dungeons.
I have attached a visual reference image showing the desired direction for Highcrown Keep.
IMPORTANT: The attached image is a DESIGN REFERENCE. Do not simply recreate it as a picture, minimap, or decorative structure. Build the actual playable environment in the Godot project.
The goal is to make Highcrown feel like a real medieval fortress transformed into a massive, explorable action RPG dungeon.
The player should be able to explore courtyards, towers, battlements, interiors, rooftops, underground passages, crypts, and forbidden chambers.
It should feel like a place with history, military purpose, verticality, secrets, and interconnected architecture.
1. MODEL ROUTING AND SUBAGENT ORGANIZATION
This project must use Opus and Sonnet appropriately.
The main Claude Code session should run on Opus.
Use Opus for:

* Overall architectural decisions.
* Level design.
* Dungeon progression.
* Spatial planning.
* Coordinate mapping.
* Route and shortcut design.
* Vertical architecture.
* Technical architecture.
* Reviewing existing systems.
* Evaluating design decisions.
* Reviewing implementation quality.
* Identifying technical risks.

Use Sonnet for:

* GDScript implementation.
* Godot scene construction.
* Modular building implementation.
* Collision and navigation.
* Room and corridor construction.
* Asset integration.
* Lighting implementation.
* Enemy placement implementation.
* UI and map implementation.
* Automated testing.
* Bug fixing.
* Integration and verification.

Create or use these specialized subagents
Use Claude Code's native subagent system.
If the agents do not already exist, create their definitions under `.claude/agents/`.
Do not overwrite existing agent definitions without inspecting them first.
Agent 1: Highcrown Architect
Model: Opus
Suggested file: `.claude/agents/highcrown-architect.md`
Responsibilities:

* Analyze existing Highcrown geometry.
* Design the full Legacy Dungeon layout.
* Plan room connections.
* Plan vertical levels.
* Plan alternate routes.
* Plan shortcuts.
* Plan underground integration.
* Establish coordinate-accurate room placement.
* Review the final architecture.

This agent should think like a senior Soulslike level designer.
It should produce the master architectural plan before implementation begins.
Agent 2: Godot Level Builder
Model: Sonnet
Suggested file: `.claude/agents/godot-level-builder.md`
Responsibilities:

* Build the approved architectural layout.
* Modify Godot scenes and GDScript.
* Construct rooms and corridors.
* Create vertical connections.
* Implement doors and shortcuts.
* Integrate existing assets.
* Configure collision and navigation.
* Preserve existing systems.

This agent should implement the architect's approved plan rather than independently redesigning the castle.
Agent 3: Technical Art and Environment
Model: Sonnet
Suggested file: `.claude/agents/highcrown-environment.md`
Responsibilities:

* Modular medieval architecture.
* Castle walls and towers.
* Interior construction.
* Battlements.
* Roofs.
* Staircases.
* Lighting.
* Environmental storytelling.
* Reusable architectural assets.
* Visual integration.

Follow KINGDOM's established hand-painted classic MMORPG visual direction.
Agent 4: QA and Integration
Model: Sonnet
Suggested file: `.claude/agents/highcrown-qa.md`
Responsibilities:

* Test player traversal.
* Check collision.
* Check navigation.
* Check vertical connections.
* Check inaccessible rooms.
* Check disconnected routes.
* Check doors and shortcuts.
* Check multiplayer traversal.
* Check performance.
* Verify map coordinates against the actual implementation.

How to delegate
The main Opus session must coordinate the work.
Use the native Task/subagent delegation mechanism available in the current Claude Code version.
Delegate work according to the model assignments above.
Do not simply write a plan and perform all implementation in the Opus session.
The intended workflow is:

1. Opus Architect audits and designs the level.
2. Opus reviews and approves the coordinate plan.
3. Sonnet Level Builder implements the architecture.
4. Sonnet Environment builds and integrates architectural detail.
5. Sonnet QA tests the result.
6. Opus reviews the completed work and directs corrections.

Agents may work in parallel on genuinely independent tasks.
Do not allow multiple agents to edit the same files simultaneously.
Assign file ownership before parallel implementation.
The main Opus session must reconcile agent results and resolve conflicts.
If a subagent cannot use the assigned model or the native delegation mechanism is unavailable, report that limitation. Do not silently pretend the model routing occurred.
Use the current Claude Code-supported subagent configuration and model identifiers. Do not assume experimental Agent Teams is enabled or required.
2. AUDIT THE EXISTING GODOT PROJECT FIRST
Before making changes:
Read:

* KINGDOM_MASTER_CONTEXT.md, if available.
* SPEC.md.
* HANDOFF.md.
* DESIGN.md.
* DESIGN_INBOX.md.
* Relevant zone and world-design documents.

Inspect the actual Godot project.
Find and study:

* Existing Highcrown Keep scene.
* `highcrown_layout.gd` and related layout scripts, if present.
* Existing castle walls, towers, courtyards, buildings, roads, terrain and surrounding geography.
* Existing underground sewer and culvert layout.
* Existing room coordinates and vertical elevations.
* Existing entrances, exits, doors, staircases and tunnels.
* Enemy spawning and encounter systems.
* Navigation and collision systems.
* Multiplayer systems.
* Checkpoints and respawn systems.

The existing layout is the foundation.
Do not discard existing work or replace the castle with an unrelated design.
First produce an audit explaining:

1. Existing geometry and coordinates.
2. Existing rooms and structures.
3. Existing underground connections.
4. Current playable routes.
5. Missing geometry and connections.
6. Technical limitations.
7. Proposed redesign.

Do not begin major modifications until the existing layout is understood.
3. COORDINATE AND MAP REQUIREMENTS
All planning and map documentation must follow the existing project coordinate convention:

* Map dimensions: 2048 × 2048.
* Top-down orthographic map.
* North is up.
* X increases east.
* Z increases south.
* Coordinate grid: 50 meters.

The new Highcrown master map must be a standalone map.
Do not overlay the new design on the original map image.
The map should resemble the attached visual reference:

* Detailed top-down castle plan.
* Clearly identified rooms and districts.
* Walls, courtyards, towers, passages and staircases.
* Main route and alternate routes.
* Locked doors and unlockable shortcuts.
* Vertical connections.
* Separate floor plans for each level.
* Underground plan.
* Boss encounters, checkpoints and important locations.

The master map must represent actual proposed Godot geometry, not arbitrary invented coordinates.
Every room and connection must have a coordinate or reference to actual scene geometry.
4. OVERALL CASTLE STRUCTURE
Transform Highcrown into a multi-level Legacy Dungeon.
L1 — Outer Bailey
Preserve and develop:

* Gateyard.
* Barracks.
* Stables.
* Smithy.
* Armoury.
* Guard posts.
* Outer courtyard.
* Storage and supply buildings.
* Wall walkways.
* Defensive towers.

Add:

* Multiple interconnected buildings.
* Interior rooms.
* Upper floors where architecturally appropriate.
* Guard towers with staircases.
* Wall-walk connections.
* Rooftop traversal.
* Hidden passages between buildings.

The player should explore the outer bailey rather than simply walk through one large courtyard.
L2 — Inner Castle / Great Hall
Preserve and develop:

* Great Hall.
* Chapel.
* Noble Wing.
* Inner Castle.
* Guard Quarters.
* Archive.

Add:

* Multiple interconnected interior spaces.
* Grand staircases.
* Side corridors.
* Upper balconies.
* Guard rooms.
* Noble chambers.
* Chapel access.
* Hidden rooms.
* Locked doors.
* Alternate routes around major encounters.

The Great Hall should be a major visual landmark and encounter space.
L3 — Upper Keep
Include:

* Command chambers.
* High-ranking knight quarters.
* Reliquary access.
* Upper archives.
* Tower interiors.
* Elevated battlements.
* Roof connections.
* Secret rooms.
* Restricted staircases.

This level should connect to multiple areas of the inner castle.
L4 — Spire / Throne
Include:

* Keep spire.
* Throne chamber.
* High command chambers.
* Elevated towers.
* Rooftop traversal.
* Final approach.
* Major boss encounter.

The throne should feel like the ultimate destination of the castle assault.
B1 — Underground / Crypts / Culverts
Integrate the existing underground layout.
Do not replace the existing sewer system.
Preserve and inspect:

* Crypt Hall.
* Depths West.
* Depths Mid.
* Depths South.
* Vault.
* Reliquary Crypt.
* Reliquary Stair.
* Experiment Hall.
* Archive.
* Guard Quarters.
* Hidden Passage.
* Culvert A.
* Culvert B.
* Culvert C.

Inspect actual coordinates and connections before changing them.
Develop the underground into a complete second dungeon beneath Highcrown.
Include:

* Sewer passages.
* Flooded chambers.
* Crypts.
* Ancient stone corridors.
* Prison or containment areas where appropriate.
* Forbidden laboratories.
* Hidden vaults.
* Secret chambers.
* Underground shortcuts.
* Connections into the castle above.

The underground must offer a meaningful alternate route through Highcrown.
5. MULTIPLE ROUTES AND SHORTCUTS
Highcrown must not be a linear corridor from the front gate to the throne.
Create an interconnected network with several ways to reach important areas.
Main route

1. Siege Lines.
2. Outer Approach.
3. Great Gate.
4. Gateyard.
5. Outer Bailey.
6. Inner Gate.
7. Great Hall.
8. Upper Keep.
9. Throne Spire.

Cliffside route

* Access from exterior castle walls.
* Narrow paths and dangerous ledges.
* Alternative access into the fortress.
* Connections to wall walkways and towers.

Rooftop route

* Climbable structures.
* Roof-to-roof connections.
* Tower balconies.
* Elevated access to restricted sections.
* Drops into courtyards or interior spaces.

Sewer route

* Use existing culverts.
* Allow players to enter from surrounding terrain.
* Connect to lower castle chambers.
* Provide access to crypts and hidden areas.
* Create routes that bypass selected surface encounters.

Armoury shortcut

* A locked or blocked connection between outer bailey and inner castle.
* Players unlock it from the interior.
* Once unlocked, it creates a permanent shortcut.

Tower and wall routes

* Exterior stairs.
* Wall walks.
* Guard towers.
* Internal tower staircases.
* Elevated bridges and connecting passages.

Hidden passages

* Secret doors.
* Concealed corridors.
* Discoverable entrances.
* Connections between important rooms.

Every shortcut should connect meaningful parts of the dungeon.
6. VERTICAL LEVEL DESIGN
Highcrown must have genuine verticality.
Do not simply create five flat maps stacked on top of one another.
Build actual navigable vertical connections.
Examples:

* Staircases connecting floors.
* Spiral tower staircases.
* Ladders where appropriate.
* Ramps.
* Bridges.
* Balconies.
* Battlements.
* Roof access.
* Drop-down passages.
* Lifts only where architecturally justified.
* Sewer access below ground.

A player standing in the Great Hall should be able to discover balconies and upper walkways.
A player exploring exterior walls should be able to reach towers and elevated sections.
A player in the underground should discover routes leading into the castle above.
The vertical layout must make architectural sense.
7. ELDEN RING-STYLE EXPLORATION
Apply Legacy Dungeon principles:

* Large recognizable landmarks.
* Multiple approaches to important spaces.
* Shortcuts that loop back to familiar areas.
* Hidden routes that reward curiosity.
* Locked doors that create anticipation.
* Elevation changes.
* Dangerous optional encounters.
* Secret rooms.
* Strong enemy placements.
* Memorable boss arenas.
* Safe checkpoints placed strategically.
* Routes that gradually reveal the scale of the fortress.

The player should regularly discover:
"I've been here before, but now I can reach this area from another direction."
Avoid long empty hallways and meaningless corridors.
Every space should serve exploration, combat, storytelling, navigation or reward.
8. ENCOUNTERS AND BOSSES
Use existing enemy and combat systems.
Create distinct encounter areas:

* Gate defense.
* Barracks patrols.
* Courtyard groups.
* Guard checkpoints.
* Chapel encounter.
* Great Hall encounter.
* Noble Wing encounters.
* Upper Keep elite enemies.
* Underground enemies.
* Reliquary encounter.
* Experiment Hall encounter.
* Final throne encounter.

Plan multiple major boss encounters throughout the fortress.
Each should have:

* Distinct arena.
* Identifiable approach.
* Meaningful reward.
* Reason to exist in the fortress.
* Connection to White Knights hierarchy and lore.

Do not arbitrarily add enemies or bosses that conflict with established KINGDOM lore.
New boss identities or major lore should be proposed for approval.
9. WHITE KNIGHTS ARCHITECTURE AND ATMOSPHERE
Highcrown is the White Knights' fortress.
It should communicate:

* Military discipline.
* Religious authority.
* Wealth and power.
* Oppressive control.
* Hidden corruption.
* Forbidden knowledge.

Use grounded medieval English castle architecture:

* Stone curtain walls.
* Gatehouses.
* Battlements.
* Towers.
* Great Hall.
* Chapel.
* Noble chambers.
* Armouries.
* Barracks.
* Courtyards.
* Crypts.
* Underground stone passages.

The exterior should appear imposing, defensive and functional.
The interior should become increasingly grand and unsettling as players advance.
Maintain KINGDOM's established hand-painted classic MMORPG visual direction.
Avoid photorealistic modern architecture, generic fantasy castles, and decorative structures that do not serve gameplay.
10. IMPLEMENTATION REQUIREMENTS
Build the actual playable level in Godot 4.7.2.
Preserve:

* Existing terrain and surrounding geography.
* Existing coordinate conventions.
* Existing world connections.
* Existing collision.
* Existing navigation.
* Existing enemy systems.
* Existing multiplayer architecture.
* Existing player controls and combat.
* Existing checkpoint and respawn architecture.
* Existing underground geometry where reusable.

Use modular, reusable architecture.
Do not create one enormous unmanageable scene.
Organize the castle into logical sub-scenes or modular components where appropriate.
Potential organization:

* Highcrown_Exterior.
* Outer_Bailey.
* Inner_Castle.
* Great_Hall.
* Upper_Keep.
* Throne_Spire.
* Castle_Towers.
* Castle_Rooftops.
* Castle_Underground.
* Castle_Crypts.
* Castle_Culverts.
* Castle_Connections.

Follow existing project naming conventions rather than forcing these names.
All geometry must have appropriate:

* Collision.
* Navigation.
* Player access.
* Enemy access.
* Lighting.
* Multiplayer behavior.

Check for disconnected platforms, inaccessible doors, broken staircases, invalid navigation and collision problems.
11. BUILD IN PHASES
Phase 1 — Audit and architectural plan
Opus Architect:

* Inspect entire existing castle.
* Map current geometry.
* Map underground.
* Create coordinate-accurate master plan.
* Identify proposed changes.

Opus main session reviews the plan before implementation.
Phase 2 — Structural layout
Sonnet Level Builder:

* Build major castle levels.
* Establish vertical connections.
* Create main route.
* Connect underground.

Opus reviews architecture and spatial progression.
Phase 3 — Alternate routes
Sonnet Level Builder:

* Cliffside access.
* Rooftop routes.
* Sewer connections.
* Shortcuts.
* Hidden passages.

Opus reviews connectivity and progression.
Phase 4 — Playable interiors
Sonnet Level Builder and Environment:

* Rooms.
* Towers.
* Halls.
* Chambers.
* Collision.
* Navigation.
* Architectural detail.
* Assets for each room, like armor stands, benches, Castle walls, towers, battlements and gates
* Stone staircases, arches and bridges
* Doors, portcullises and dungeon gates
* Thrones, altars, statues and religious symbols
* Barracks furniture, weapon racks and armor stands
* Crates, barrels, tables, benches and storage
* Torches, braziers, lanterns and candles
* Crypt coffins, sarcophagi, chains and torture devices
* Sewer grates, pipes, culvert pieces and stone debris

Phase 5 — Encounters
Sonnet implementation:

* Integrate enemy placements.
* Add approved boss encounters.
* Add checkpoints and rewards.

Opus reviews encounter pacing and placement.
Phase 6 — Polish and verification
Sonnet Environment:

* Lighting.
* Environmental storytelling.
* Architectural detail.

Sonnet QA:

* Navigation testing.
* Multiplayer testing.
* Performance testing.
* Route verification.

Opus conducts final design review and directs corrections.
Do not attempt to construct everything in one unverified operation.
12. AUTONOMOUS EXECUTION
Continue working through authorized tasks without asking for approval at every small step.
The main Opus session should actively coordinate subagents, inspect their work, resolve conflicts, and continue through the implementation phases.
Subagents should report:

* Files changed.
* Features completed.
* Tests performed.
* Problems discovered.
* Remaining work.

Do not allow an agent to make unrelated changes.
Stop and request approval before:

* Destructive changes.
* Major lore decisions.
* 
* Changing save formats in ways that risk existing data.
* Scope expansions beyond this assignment.
* 



13. DOCUMENTATION AND MAP OUTPUTS
Create a coordinate-accurate Highcrown master layout.
It must include:

* Standalone 2048 × 2048 top-down map.
* North-up orientation.
* 50 m coordinate grid.
* X east / Z south.
* All major rooms.
* All major routes.
* Shortcut connections.
* Vertical connections.
* Separate floor plans for L1, L2, L3, L4 and B1.
* Labels matching actual Godot scene locations.

Update appropriate design documentation.
Clearly distinguish:

* Existing geometry.
* Modified geometry.
* Newly created geometry.
* Proposed but unimplemented ideas.

Do not claim a map or feature is implemented merely because it appears in a design image.
14. FINAL ACCEPTANCE CRITERIA
Highcrown is not complete until:

* The actual playable fortress has multiple interconnected levels.
* The player can explore outer bailey, inner castle, upper keep and spire.
* Underground is connected to the larger dungeon.
* Multiple routes exist between important areas.
* Several shortcuts connect previously explored spaces.
* Rooftops, towers and walls are traversable where designed.
* Vertical connections work.
* Doors and passages are functional.
* Navigation and collision work.
* Enemy encounters work with existing combat systems.
* Multiplayer players traverse the environment correctly.
* The throne area is reachable through designed progression.
* The map accurately represents the implemented level.

The final experience should feel like exploring a massive, interconnected medieval fortress—not walking through disconnected rooms. Just like Dark Souls or Elden Ring castles.
The attached image is the new map. Opus is responsible for the design and architecture. Sonnet is responsible for implementation and verification. Work together to build the actual playable Highcrown Keep.