# HIGHCROWN: the White Knights' fortress (legacy dungeon plan)

*Started 2026-11-28. The owner's brief (pasted in chat): Highcrown should be one of KINGDOM's largest and most memorable experiences, a huge interconnected fortress the party fights its way into, with many parts and levels, optional routes, hidden treasure, shortcuts, elite enemies and several bosses; inspired by the scale and structure of famous castle legacy dungeons (our own layout, names and art). From the countryside it must dominate the skyline. This replaces the first-version walled town of `CASTLE_SWAMP_PLAN.md` (zone travel, enemies and the swamp stay).*

## The fortress in one picture (south to north, climbing)
| # | Part | Height | What it is | Fights |
|---|---|---|---|---|
| 1 | **The Siege Lines** | 6 m | Where you arrive. The Order's war camp in front of the walls: tents, trenches, palisades, rows of stakes, checkpoints, ballistae on platforms aimed at the road, a trebuchet, a supply yard. Smoke from cook fires. | Recruits, Swordsmen, Crossbowmen, war dogs; a checkpoint at each trench line |
| 2 | **The Barbican and the Great Gate** | 6 → 12 m | A dry ditch, a drawbridge, a twin-tower gatehouse with arrow slits and crossbowmen above, and a walled **Gate Yard** inside: a killing ground. | **Boss 1: Sir Odo Vane, Warden of the Gate** in the Gate Yard |
| 3a | **The Cliff Path** (optional route) | 4 → 12 m | East of the gate, narrow ledges along the gorge cliff under the wall, crossbow fire from above, to a breach in the east wall. | Crossbowmen on the wall, a Templar Champion (rare) at the breach |
| 3b | **The Culverts** (optional route) | −3 m | Through the Sluice in the gorge into the sewers under the bailey: dark tunnels, a flooded chamber, up a ladder into the stables. | Drowned (escaped from the depths), Bleachers |
| 4 | **The Outer Bailey** | 12 m | Barracks, stables, armoury, smithy and the **Drill Court**, a big open courtyard for large group fights. Stairs up to the **wall walks**; **guard towers** with an elite and a chest on top. Rooftops of the barracks reach the inner wall. | Large groups, Bell-ringers, Cleansers, Knight Sergeant (rare) |
| 5 | **The Rule Wall** | 12 → 24 m | The inner wall and the Rule Gate, barred from inside. Get over it by the wall walk and the barracks roofs, then open the gate from behind: the shortcut back. | Crossbowmen on the walk, Acolytes |
| 6 | **The Inner Castle** | 24 m | **The Great Hall** (inside: pillars, long tables, a high gallery), the Order's chapel, the noble wing with an upper gallery, guard quarters. A **hidden passage** from the noble wing drops back into the stables. | Interiors: tighter, deliberate fights. **Boss 2: High Commander Aldous Grey** in the Great Hall |
| 7 | **The Keep** | 24 m, tower 60 m | The landmark seen from the Tithelands. Its back door is the North Postern, the way to the Sallow Mire. | Inquisitor (rare), elite guards |
| 8 | **The Forbidden Depths (the Reliquary)** | −6 m | Behind the chapel altar a long stair goes down: crypts, vaults of confiscated black stone, a hall of "experiments" (chained people the stone changed). | Drowned, Cleansers, Acolytes. **Boss 3: Lord Censor Aubrecht**: a disciplined knight, then (phase 2) he breaks a reliquary and fights with the black stone |

## Shortcuts (each stays open for the world once opened)
1. The Great Gate's **portcullis winch**, from inside the Gate Yard (after Odo Vane, or reached by the cliff path or the culverts first).
2. The **Rule Gate**, from inside the inner castle.
3. The **stables grate**, opening the culverts from above.
4. The **hidden passage** from the noble wing down to the stables (a secret wall).
5. The **Reliquary door**: a gate from the depths back up into the keep, after Aubrecht.
6. The **North Postern**, out to the Sallow Mire (opens when Aubrecht dies).

## Treasure
Chests on top of the guard towers, at the end of the cliff path, in the flooded culvert, in the noble wing's upper gallery, behind the hidden passage, in the depths' vault. Tier 2 commanders and the three bosses drop the best loot.

## Shrines
Siege Lines (arrival), Gate Yard (after Odo Vane), Outer Bailey (the stables), Inner Castle (the chapel), the Depths (halfway).

## How it's built (for Claude Code)
- `levels/highcrown/highcrown_layout.gd`: every position. `levels/highcrown/highcrown_land.gd`: the ground (terraces, ditch, gorge, cliff). `game/world/castle_works.gd`: builds walls with **walkable wall walks**, towers, gatehouses, **stairs**, **interiors** (halls with doors, floors, galleries), **tunnels**, ledges, bridges, siege engines, palisades and stakes, smoke. Interiors and tunnels are registered as indoor (DayNight dims the sky there).
- `tools/make_zone_scenes.gd` writes the scene (spawns, bosses, fog gates, shortcut gates, chests, ladders, secret wall, shrines). `tools/make_zone_enemies.gd` makes the bosses.
- The Tithelands' view of Highcrown (`game/world/highcrown_art.gd`) grows taller, with more towers, banners, smoke and siege engines.

## Stages
| # | Stage | Status |
|---|---|---|
| 1 | Building kit: walkable walls, stairs, interiors, tunnels, ledges | done (first version) |
| 2 | The whole fortress laid out, every part reachable, routes and shortcuts | done (first version; not walked by hand) |
| 3 | Bosses, fog gates, chests, enemies everywhere | done: 3 bosses, 9 chests, 5 shrines, 55 enemy spots |
| 4 | The skyline from the Tithelands | first step: the Highcrown backdrop there is 1.6x bigger |
| 5 | Art pass: real wall and roof textures, interior dressing, lights, more props | first pass done (2026-11-28) |
| 6 | Tuning for 1-3 players (playtest) | later |

## Progress notes
- 2026-11-28, first version built. Heights: Siege Lines 6 m, bailey 12 m, inner castle 24 m, depths -6 m; walls 22 to 46 m tall (walks at 34, 44, 46 m); the keep 78 m with a spire, turrets up to 76 m. The North Postern opens only after Lord Censor Aubrecht dies (the way to the Sallow Mire). Not done yet: rooftop route over the barracks, the noble wing's upper gallery is plain, interiors are bare, siege engines and walls are untextured boxes, no lift. Checks: zone_travel_check, net_travel_check (2 players), zone, enemy, combat, boss all pass. FPS in the pictures 45 to 60 at 1280x720 (lower than the Tithelands: lights and wall meshes are not culled yet).

- 2026-11-28, art pass 1:
  - **Textures:** hand-painted textures made in code (`tools/paint_castle_textures.gd` → `assets/castle/`): pale cut-stone blocks for the walls, towers and keep; a darker, damp version for footings, tunnels and crypts; flagstone floors; slate roofs and tower cones.
  - **Walls:** corbels under every wall walk, arrow slits, and White Knight banners down the walls.
  - **Great Hall:** a stepped dais with a throne and the Order's banner, a red-and-gold carpet, three chandeliers, and banners between the windows. (Finished as a 12th-century English hall on 2026-12-26: inlaid tiles, limewashed and painted walls, round arches, an oak roof, a woven runner.)
  - **Commandery:** (rebuilt 2026-12-27) the Order's war room: painted shields round the walls, a campaign map with counters, arms and armour, a scribe's table, an oak ceiling.
  - **Chapel:** (rebuilt 2026-12-27) a Norman chapel: carved pews, a zigzag arch, a star-painted vault over the altar and the crypt stair, coloured glass.
  - **Crypt:** stone tombs with shrouds.
  - **Vault:** shelves of confiscated black stone.
  - **Experiment hall:** iron cages, chains and a table.
  - **Reliquary:** glowing black-stone caskets.
  - **Lights:** they now fade out past about 40 m, which roughly doubled the frame rate in the fortress pictures (77 to 127 at 1280x720). The halls are brighter inside.
  - **Still plain:** the siege engines, the gatehouse shapes, house-sized details. (The noble wing was finished as a lord's 12th-century hall and bedchamber on 2026-12-26.)

## Open questions for the owner
- Boss names (Sir Odo Vane, High Commander Aldous Grey, Lord Censor Aubrecht) are suggestions.
- Should the North Postern (to the swamp) only open after the last boss (as planned), or from the start?

## Encounter design (layout v3, 2026-11-29)
*Owner's direction: design the fortress around encounters, WoW-dungeon style. Every pack should give a decision (fight it, sneak round it, take another route, or risk pulling it with a neighbour), with controlled density: no huge empty courts with random scatter, no sprinting past everything, no overcrowding. Status: built (positions in `levels/highcrown/highcrown_layout.gd` `PACKS`, `COVER`; the scene tool makes one fixed-size spawn table per kind and count, `spawn_hc_<kind>_<n>`, and one spawn point per member, so every pack's make-up is always the same). The enemy AI's awareness and chain-pull limits are the Technical Architect's separate work; the packs are spaced 15 to 25 m apart so careless fighting can pull a neighbour, but never a whole chain.*

**How to read the tables.** Zealot = Swordsman (shield). "Perched" = never moves (a wall, tower or roof). "Watch" = faces the way the players come. Named = a tier-2 rare that sometimes replaces the pack's first member.

### 1. The approach: the Siege Lines (ground 6)
| Pack | Make-up | Where | Guard / patrol | Purpose | The way round |
|---|---|---|---|---|---|
| RoadPicket | 1 Zealot, 1 Recruit | the King's Way bend (62, 172) | watch toward the arrival | first contact: small and readable | south behind the tents |
| Kennels | 3 War Dogs | among the east tents (86, 156) | idle | punishes the bypass east of the road | stay on the road |
| CampFire | 3 Recruits | west tents (-54, 152) | idle | optional fight, camp loot | ignore it (far from the road) |
| EngineCrew | 2 Recruits, 1 Zealot | west trebuchet (-63, 170) | idle | optional | ignore it |
| Checkpoint | 2 Zealots in the palisade funnel, 1 Crossbowman behind; named Knight Sergeant 15% | the trench-line gap (0, 154) | watch south | the road's chokepoint: shields in front, a bow behind | round the east end of the palisade (past the Kennels) |
| TrenchPatrol | 2 Zealots, 1 Crossbowman | walks the inner trench (z 128) from x -48 to 48 | patrol | crosses the road: wait for it or fight it in the open | time it |
| BallistaW / E | 1 Crossbowman each, perched on the ballista platforms | (-30.6 / 30.6, 126) | perched | ranged cover over the road | the wagon rows and crate stacks break their sight |
| Bridgehead | 3 Zealots; named Templar 12% | before the drawbridge (0, 104) | watch south | last fight before the gate, under the gate bows | none (the Cliff Path and the Culverts skip the gate itself) |

### 2. The outer walls and the Gate Yard
| Pack | Make-up | Where | Purpose |
|---|---|---|---|
| WallBowW / E | 1 Crossbowman each, perched | south walk (±45, 34 m) | rain on the bridgehead |
| GateBows | 2 Crossbowmen, perched | gatehouse top (±6.9, 38 m) | the same |
| Warden | **Boss 1: Sir Odo Vane** | the Gate Yard (0, 65) | the yard is his arena |
| YardBows | 2 Crossbowmen, perched | yard wall tops (±18, 20 m) | pressure during the boss; two stone screens in the yard break their sight |

### 3. The two ways round the Great Gate
| Pack | Make-up | Where | Purpose |
|---|---|---|---|
| CliffBows | 2 Crossbowmen, perched, facing the gorge | east walk (135, 34 m) at z 60 and 34 | the Cliff Path is narrow (rails, no falling) but exposed |
| BreachGuard | 2 Zealots; named Templar 15% | inside the breach (127, 11) | the ledge is the chokepoint: one at a time; the Smuggler's Chest is behind them |
| CulvertLurkers | 2 Bleachers | the culvert tunnel (126, -1) | dark corridor fight |
| CulvertChamber | 2 Drowned | the flooded chamber | then the ladder up into the stables (the Stables Shrine is beside it) |

### 4. The Outer Bailey: checkpoint, Drill Court, barracks quarter, stables
| Pack | Make-up | Where | Guard / patrol | Purpose | The way round |
|---|---|---|---|---|---|
| RampCheckpoint | 2 Zealots, 1 Crossbowman behind; named Knight Sergeant 15% | the top of the yard ramp between two guard posts (0, 36) | watch south | the bailey's front door | none from the yard; the culvert and cliff routes come in elsewhere |
| DrillSquadW | 3 Recruits, 1 Zealot | west lane of the Drill Court (-14, 16) | idle | the court is the higher-risk multi-pack area | the west wagon row and the stake hedges split the court into lanes |
| DrillSquadE | 2 Zealots, 1 Cleanser | east lane (15, 26) | idle | the same | |
| CourtRinger | 1 Bell-ringer | the court's north end (0, 6) | idle | if it rings it calls both squads: kill it first, or keep out of its sight | the lanes |
| CourtExtra | 2 Zealots, only with 4+ players | (-30, 28) | idle | more for big groups | |
| RuleGateGuard | 2 Zealots | before the barred Rule Gate (0, 1) | watch south | the gate is shut from this side anyway | |
| RuleStairGuard | 2 Zealots, 1 Crossbowman | the foot of the stair up the Rule Wall (-41, 3) | watch east | the **direct** way over the Rule Wall: a stair chokepoint under the Rule Wall bows | the rooftop route |
| RuleWalkBows | 3 Crossbowmen, perched | the Rule Wall walk (44 m) | watch south | cover the court and the stair | |
| BarracksSleepers | 3 Recruits, 1 Crossbowman | inside the Barracks (enterable: doors east and south) | idle | a room fight you can choose to take | the rooftop stair passes outside |
| BarracksPatrol | 2 Zealots, 1 Crossbowman | walks the barracks yard north-south (x -108) | patrol | crosses the foot of the rooftop stair: time it | |
| RoofWatch / GranaryRoof | 1 Crossbowman each, perched | on the barracks and granary roofs | watch | guards the rooftop route and the Quartermaster's Box on the granary roof | |
| MessHall | 2 Recruits, 1 Acolyte | the mess hall (pass-through, doors north and south) | idle | links the barracks yard and the court | go round it |
| WestWalk | 1 Zealot (moves on the walk), 1 Crossbowman (perched) | west walk (-135, 34 m) | | the rooftop route's last fight before the Rule Wall | none: it is the route |
| Stables | 2 War Dogs, 1 Recruit | the stables (88, 34) | idle | near the shrine and the culvert ladder | |
| KennelYard | 3 War Dogs | the kennels (104, 70) | idle | next to the east stair: a careless fight there pulls them | |
| Smithy | 2 Recruits, 1 Cleanser | the smithy (55.8, 70.2) | idle | optional | |
| Armoury | **Executioner** (fixed elite), 2 Zealots | the armoury (88.2, 5.4) | idle | guards the armoury near the breach and the hidden door | leave it |
| EastWalkBow | 1 Crossbowman, perched | east walk over the stables lane | | ranged cover | |
| SouthWalkGuard | 2 Zealots on the south walk, only with 3+ players | (-60, 34 m) | | more for groups | |

**Rooftop route (new):** a timber stair up the barracks' east side → the flat barracks roof (a plank bridge leads to the granary roof and its chest) → a timber scaffold up to the west wall walk → along it → a stair up the wall top to the north-west tower → the Rule Wall walk → down the inner stair into the inner castle. It skips the Rule Wall stair's guards but passes the patrol, the roof bows and the west walk pair.

### 5. The Inner Castle
| Pack | Make-up | Where | Guard / patrol | Purpose |
|---|---|---|---|---|
| StairFoot | 2 Zealots | the foot of the inner stair (-51, -12) | watch the stair | a chokepoint as you come down off the wall |
| InnerGate | 2 Zealots, 1 Crossbowman | inside the Rule Gate (0, -15) | watch the gate | they guard the gate you open as a shortcut; you come at them from the side |
| HallPatrol | 2 Zealots, 1 Crossbowman | walks round the Great Hall | patrol | crosses every way to the hall's door: wait for it or fight it |
| Graves | 2 Zealots, 1 Cleanser; named Sir Gaspard 10% | the honoured graves (-90, -28.8) | idle | optional corner |
| ChapelClose | 2 Acolytes, 1 Zealot; named Inquisitor 12% | the chapel close (-40, -42), low wall and screens | idle | before the chapel door |
| ChapelNave | 2 Acolytes, 1 Cleanser | in the chapel | idle | guards the crypt stair |
| Commandery | 2 Zealots, 1 Crossbowman | the commandery (33, -21) | idle | optional room |
| Aldous | **Boss 2: High Commander Aldous Grey** | the Great Hall | | |
| NobleHall / NobleGallery | 2 Acolytes, 1 Zealot below; 1 Crossbowman perched on the gallery | the noble wing | | the gallery chest and the secret wall |
| GuardQuarters | 3 Recruits, 1 Crossbowman | the guard quarters (two doors) | idle | a barracks room fight |
| Archive | 2 Acolytes, 1 Cleanser; named Inquisitor 20% | the archive (restricted records, a chest) | idle | optional |
| Postern | 2 Zealots, 1 Crossbowman; named Templar 12% | the North Postern | watch north | the way out to the Sallow Mire |
| InnerBows | 2 Crossbowmen, perched, facing in | inner west and east walls (46 m) | | cover the ward |

### 6. The crypts and the Forbidden Depths
| Pack | Make-up | Where | Purpose |
|---|---|---|---|
| CryptLanding | 1 Acolyte, 1 Zealot | the crypt stair's landing (9 m) | a narrow stair fight |
| Crypt | 2 Drowned, 1 Cleanser | the crypt hall among the tombs | |
| VaultWarden | **Executioner** (fixed elite), 1 Zealot | the corridor to the Vault (watch east) | guards the Vault Shrine and the Reliquary Vault chest: a corridor chokepoint |
| Experiments | 3 Drowned, 1 Cleanser; named Executioner 12% | the experiment hall | the hall's pillars and cages break sight |
| ExperimentsBack | 2 Acolytes | the hall's back | close enough to join a loud fight |
| ReliquaryGuard | 2 Zealots; named Inquisitor 20% | the corridor before the Reliquary fog (watch west) | last guard before the boss |
| Aubrecht | **Boss 3: Lord Censor Aubrecht** | the Reliquary | |

### Section review (does each part work?)
- **Decision before each fight:** yes on the approach (road / east bypass / time the patrol), at the gate (bridge, cliff, culverts), in the bailey (court lanes vs. ringer, Rule stair vs. rooftops), in the inner castle (patrol timing, side approach to the gate guard). The depths are a straight line on purpose (dungeon finale), with optional rooms.
- **Accidental big pulls:** the Drill Court is the deliberate risk (the ringer). Elsewhere packs are 15 to 25 m apart, inside separate yards or rooms; the patrols are the main way a fight grows.
- **Sneaking:** the Siege Lines' east side, the cliff and culverts, the rooftop route, the court's lanes. Packs on routes you must take: Bridgehead (unless you take the cliff or culverts), RampCheckpoint (unless you came by the culverts or the breach), WestWalk or RuleStairGuard, StairFoot, ReliquaryGuard, the bosses.
- **Ranged enemies:** always behind melee or perched (walls, towers, roofs, the gallery); every perch has cover under it (wagons, crates, screens, doorways).
- **Breaking line of sight:** cover was added for exactly this (`COVER`: wagon rows, crate stacks 2.2 m high, low walls, 2.6 m screens), plus the buildings.
- **1 to 10 players:** the yards are 20 to 40 m across, doors 3 m and more; 3 packs only appear with 3+ or 4+ players. Still to tune by playtest (stage 6).
- **Weak spots still open:** the depths are linear; patrol routes are mostly straight lines (the AI walks them abreast). The inner ward's east side now has the East Ward patrol (L-shaped) and the Well Court squad (2026-11-29).

## Progress: layout v3, shrink and walk fixes (2026-11-29)
- **Smaller (10%):** every x and z of the fortress times 0.9 around the zone's center (the numbers in `highcrown_layout.gd` and `highcrown_land.gd` are already scaled; `L.S = 0.9` is kept for reference). Heights, wall thickness, gate, door, stair and corridor widths are unchanged; halls and underground rooms are 10% smaller. Arrival from the Tithelands is now at (108, 180), from the mire at (36, -121); `tests/zone_travel_check.gd` follows. Every position the scene tool places (shrines, arrivals, exits, boss rooms, fog gates, shortcut gates, the secret wall, chests, packs) now comes from lists in the layout, so the fortress has one source of positions.
- **Less open ground:** new buildings (commandery, archive, granary, mess hall, kennels, two guard posts at the ramp), cover (wagon rows, crate stacks, low walls, screens, stake hedges in the Drill Court), more props; the Siege Lines' camp is tighter.
- **New routes:** the rooftop route (barracks stair, barracks roof, a plank bridge to the granary roof, a scaffold to the west walk, a stair up the wall top to the Rule Wall walk); the east square tower and the breach moved (the Cliff Path is longer, the breach is now at z 9).
- **The walk check** (`tests/fortress_walk_check.gd`, new): rays on every floor, a player-sized body walking 33 routes (every stair up and down, every wall walk, the gate route, the Rule Wall, crypt to Reliquary, culverts, cliff, hidden passage, rooftops, bridges) and a flood over every castle floor that reports open edges and holes into the void. **Before: 166 problems. After: 0** (also with the player's own 0.35 m radius).
- **Bugs found and fixed:** stairs had no rails or end walls (open drops of up to 32 m), their walking slope sat under the visible steps and left a lip at the top; stairs now walk along the step noses, have a flat landing where you step off sideways, balustrades on open sides and a rail across the top; stairs that started inside towers or ran through them (the bailey stairs, the inner west stair, the Rule Wall stair) were moved; the parapets at stair tops were missing on both sides of the walk (now only the stair's side opens); tower tops had gaps between merlons (now a ring parapet, open only where a walk or stair comes in); the Rule Wall's corner towers stood 2 m higher than the walk and blocked it (now level with it, with a short stair up to the inner walls); gate arches had no parapets; the breach left the walk open (rubble ends); wall corners had slits; hall floors were 0.16 m slabs you could not step onto (now flush, the ground is kept smooth round halls); the chapel floor and pews covered the crypt stair (now cut open, with a 1 m wall round the stairwell and across its end); tunnel corner floors stuck up into the flights; tunnel flights did not reach the corner floors (0.9 m drops); double-corner landings walled the way off (simplified); the terrain poked into the hidden passage and the Reliquary stair (holes now follow the tunnel exactly, the ground is lowered at tunnel mouths, and a dip outside the north wall was removed); the Great Hall's back door was behind the throne dais (moved to the side); a tomb blocked the crypt's east door and a cage the experiment hall's door; the hidden passage chest blocked the passage; the stables shaft ladder put you back down inside its wall at the top, and the stalls crossed the shaft; the culvert mouth had boulders in it; the drawbridge ends had a lip; the cliff ledges had no rails and the ground stuck up through them; the keep's corner turrets cut the north wall walk; the ballistas on the south walk were buried in the wall.
- **Checks:** `fortress_walk_check` PASS (0), `zone_travel_check` PASS, `zone_check` PASS, `enemy_check` PASS. FPS in the pictures 85 to 108 at 1280x720 (the first air view 40 while it warms up).
- **Still to do:** the culvert's flooded chamber is shallow (decorative water); the rooftop route has no cover for the roof bows yet (by design you are exposed up there); playtest the packs with 1, 3 and 6 players.

## Progress: follow-ups (2026-11-29)
- **The stables grate** (`GATE_DOORS` "StablesGrate", flag `opened_hc_stables_grate`): a one-way gate in the stables shaft's culvert doorway. It opens from the culvert side only, so the culvert route round the Great Gate still works; once opened, the stables lead back down to the culverts and the gorge for everyone.
- **The east ward:** two new packs, `EastWardPatrol` (a zealot and a cleanser on an L-shaped walk from the commandery past the noble wing to behind the Great Hall) and `WellCourt` (two recruits and a crossbowman by the keep's east side, 12% chance of an Executioner). 61 packs.
- **Alarms:** White Knights call within 14 m (outpost pass, was 35); Bell-ringers keep 45, Recruits and Crossbowmen do not call. Perception: Crossbowmen 1.2, Recruits 0.85.
- **The Gatebar** is thicker (7.2 cm square bar, a bigger claw) so it reads as a gate bar in the hand.

## Progress: the Executioner and safe spots (2026-11-29)
- **The Armoury safe spot:** the Executioner stood in the 1.9 m gap between the Armoury's two long tables. The table tops are only half a metre high, so you could hit him across one while he pushed into it. The pack now stands in the open strip by the west door (83.9, 5.4), keeping watch on the door. The Commandery's zealots had the same trap (moved by its door), and the Mess Hall acolyte stood on a table (moved off it).
- **A harder Executioner:** 1300 health (was 950), poise 190, full-speed swings (was 0.85), combo chance 0.45, runs at 4.3, perception 1.3, shorter rests between swings, and a new **Headsman's charge**: from 4 to 7.5 m he lunges five metres into an overhead (parryable, blockable).
- **Smarter chasing (every enemy, `enemy.gd`):** an enemy held up by a table, wall or doorway jamb looks along it for the nearest spot with a clear way on and goes there, running (only if it can see or hear you: slip out of sight and earshot and it still loses you). It no longer heads for its spot in the ring when that spot is through a wall. It keeps track of you round a corner while you're within hearing. Any non-boss melee enemy with a long-range attack (a gap-closer) uses it from range.
- **No safe spots:** an enemy that gets no closer to you for 7 s while you're out of its reach gives up, walks home healing (20% a second) and ignores you unless you come within reach. Damage from a ledge or across an obstacle doesn't stick. Checked in `aggro_check` (round a table, round a 9 m wall, giving up on a block it can't climb).

## Progress: the approach and the open world (2026-11-30)
The plan: `docs/approach/approach_plan.png` (drawn by `tools/render_approach_plan.gd`), to scale.
- **One place, like a real castle town.** North out of the Tithelands' outpost (the Order's village) through its new **north gate** (a timber gatehouse in a palisade, `outpost.gd _north_gate`, `outpost_layout.gd NORTH_GATE`), over cleared ground, through the Order's **war camp** (the Siege Lines), to a new **barbican** (a walled forecourt with a gate and four small towers) in front of the ditch, the drawbridge and the Great Gate. The outpost's moat, drawbridge and stand-in castle are gone; the road runs straight on (Highcrown's `ROADS[0]` now starts at its south edge; the old bend is a track to the Siege Lines Shrine and the Gorge Path).
- **Where the zones sit:** `Net.ZONE_ORIGINS` (Highcrown at (0, 5, -412): its x is the Tithelands' x, its ground 5 m lower, so the camp at 6 m meets the village road at 13 m). The world map (`map_panel.gd REALM`) uses the same places.
- **No loading between the Tithelands and Highcrown:** `levels/realm/realm.tscn` (`realm.gd`) loads both side by side. One player, session, HUD, sky and day/night; the edge walls, exits and stand-ins between them are left out; each zone's backdrop hills and their trees give way to the other (`SculptedTerrain.neighbours`), and Highcrown's ground blends to the Tithelands' along the shared edge (`SculptedTerrain.seams`, within 2 cm). It is the game's world now (`Net.WORLD_SCENE`); the Sallow Mire is still its own map (the North Postern loads it). Each zone still runs on its own for the checks.
- **World positions:** zones can sit anywhere, so code that looks up the ground from a world position uses `ZoneTerrain.at(tree, pos)`, `ground_y(pos)` and `to_zone(pos)` (spawning, ground snapping, ladders, set dressing, the mist, trees and plants, exploration, the map, day/night's mood).
- Checks: `realm_check` (walk out of the gate into the camp, one of everything, the seam, fast travel between the zones without loading), `zone_travel_check` and `net_travel_check` (two players: the friend walks into the camp and the host sees it, then the party goes to the Mire), `zone_check` (no moat or stand-in castle; the north gate; the skyline at the real gate), `fortress_walk_check` (the barbican's walks).
- **The Sallow Mire joins the open world (2026-12-01):** the whole world (the Tithelands, Highcrown and the Mire) is walked without a loading screen; only fast travel moves you (and that's instant). The Mire is a drowned basin under the castle's north side at (36, -7.5, -842): its cliff top along the south is level with Highcrown's ground north of the walls (they meet within 1 cm). The way down is the **Postern Stair**, now a ramp cut up the cliff from the stair foot (Mire z 108, its shrine moved with it) to the top (z 199), about 15 degrees, at the end of a new path from the North Postern (Highcrown `ROADS[2]`, x 36 = the Mire's x 0). Where Highcrown's river gorge meets the Mire (Highcrown x 95 and east) the border stays walled (`realm.gd KEEP_CLOSED`), so you can't go round the castle and up the stair to the postern before Aubrecht falls. Each zone's spawner now fills only its own spawn points; "underground" (the dark, warm light) is measured in the camera's own zone, so the Mire isn't dark and Highcrown's sewers still are. Checks: `realm_check` (down the stair into the Mire), `zone_travel_check` (the Mire on its own hands you into the open world at the North Postern; fast travel between all three zones never loads), `net_travel_check` (the party goes to the Mire, both players at the stair foot, no loading).
- **Zones stream in and out (2026-12-01):** the open world no longer builds every zone at the start (that took 30 s or more). `levels/realm/realm.gd`: the one-per-world parts (player, session, HUD, sky, day and night) live in its `Core`; only the zone you start in loads at first; another zone loads in the background as anyone comes within 160 m of it and is let go once everyone is 260 m past it; fast travel (and the F9 key) to a zone that isn't loaded loads it, then moves you (`realm.ensure`). Edge walls open only between two loaded zones, the Tithelands' painted castle shows only while Highcrown isn't loaded, and each zone has a never-added copy (its "oracle") whose ground gives the seams their heights. Co-op: the host decides; a friend's game loads every zone before joining, so the host's enemy spawners always exist there.
- **Fast zone loads:** builders keep what they built as a scene in `user://bake_cache/` and load it back (`game/world/bake_scene.gd`, which the streamer also reads on worker threads ahead of time): the castle (13 s to 0.2 s), its dressing (0.8 s to 0.2 s), the ground, the woods and the plants; rocks and clutter are placed a few milliseconds a frame. BakeCache and the ground's height-grid cache now name their files by key, so copies of the game on other branches no longer overwrite each other's. The worst frame while walking from the village into the camp and down into the Mire is now about 0.4 s (it was a 25 s freeze), with warm caches. (Exported games have no script source, so nothing is cached there yet.)
- 2026-12-02/03, **Keep look overhaul** (owner: "improve the Keep", "keep improving it", plus a lighting direction): look only. The keep's outside has real masonry (quoins, string courses, plinth, buttresses), window types per floor, machicolations, turret and spire detail, banners and weathering, and torches at every door. Every floor is furnished for what it is. All light comes from visible flames and windows, with pools of light and darkness between them. Routes, locks, encounters and loot are unchanged. Details, pictures and QA: `docs/highcrown/keep_overhaul/`; as built: `docs/highcrown/AS_BUILT.md` "Keep look overhaul".

## The Siege Lines as an army's camp (2026-12-27)
From the inbox brief of 2026-12-01 (a camp that defends the castle; engines face the open field, away from the walls). The footprint, trenches, palisade lines, road and enemy packs are where they were, and so are the old solid pieces, except the 12 old tents (replaced) and a cart that stood in the trench at (18, 117). What is new to bump into or use: the new tents, watchtowers, notice boards, benches and hearths are solid too, plank bridges cross the trenches at x ±44 and ±60, and a striped pole closes the left half of the road at z 164 (the right half is open).
- **Defences, field to wall:** rows of pointed stakes, palisades with a fighting step, plank crossings over boarded trenches, four roofed watchtowers with lanterns, ballistae and trebuchets on gun platforms. The two trebuchets used to face the castle; they now face south like the rest.
- **The camp:** a command pavilion and officers' tent, sleeping lines, a bow line with pavises, an engine yard, horse lines and kennels, a wagon park, an east field, cookfires with smoke.
- **The ground:** trodden earth and wheel ruts painted from the layout (`docs/highcrown/siege_ground.py` -> `levels/highcrown/ground/siege_ground.png`, blended in by `terrain_pbr.gdshader`).
- **Gone:** the pale scattered blocks (`highcrown_land.gd clutter()`), and some mist inside the camp.
- **Before (top) and after:** `docs/craft_kit/siege_camp_before_after.jpg`; the last two pairs are the outpost gate.
- **Code:** `levels/highcrown/highcrown_siege.gd` (the `SiegeCamp` node). `SIEGE_LOOKS` in `highcrown_layout.gd` makes `castle_works.gd _siege()` build only the solid shapes; set it to false for the old look.
