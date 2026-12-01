# Highcrown Keep: master plan (legacy dungeon, layout v4)

> **D-005 (owner, 2026-11-29): Aldous Grey stays the Great Hall boss.** This overrules section 11 item 1. The lines marked "D-005" below replace the boss move. The Great Hall's grand stair (C25) and upper door (C26) are locked until he dies, the back door C28 goes back to opening on his death, and the Throne Hall's contents are an open question for the owner (`STAGE_REVIEW.md` section 4).

*Highcrown Architect, 2026-11-29. This is a plan: **nothing in it is built yet** unless it is tagged EXISTING. The audit it rests on is in `docs/highcrown/AUDIT.md`. The pictures are in `docs/highcrown/HIGHCROWN_MASTER_PLAN.svg` (whole fortress and routes) and `docs/highcrown/HIGHCROWN_FLOOR_PLANS.svg` (B1, L1, L2, L3, L4).*

## 0. How to read this

- **Coordinates** are metres in Highcrown's own space, the same numbers as `levels/highcrown/highcrown_layout.gd`: **x east, z south (north is -z), y up**. All the existing numbers are kept.
- **Map convention** (the same as `tests/export_zone_map.gd`): 2048 x 2048 px, top-down orthographic, north up, covering the whole 460 m zone, with a 50 m grid. **pixel x = (x + 230) x 4.4522, pixel y = (z + 230) x 4.4522**, so (0, 0) is the centre pixel (1024, 1024), and 1 px is 0.2246 m.
- **Status tags**:
  - **EXISTING**: built now; the plan keeps it unchanged.
  - **MODIFIED**: built now; the plan changes it.
  - **NEW**: to be built in this redesign.
  - **PROPOSED-later**: an idea, not in these stages; the owner decides.
- "Opens from X" for a locked door means the side you must stand on to open it by hand. Once open, it stays open for the whole world (a world flag in the host's save).
- **Levels.** B1 is below ground (-6 m depths, -1 m culverts). L1 is the Outer Bailey (12 m; the Gate Yard is at 6, the outer wall walks at 34). L2 is the Inner Castle ground (24 m). L3 is the Upper Keep and the high walls (30 to 46 m). L4 is the Throne and the Spire (57 to 78 m).
- **Room types** come from the owner's interior sheet: Great Hall, Chapel, Noble, Barracks, Armoury, Smithy, Gatehouse, Tower/Walk, Archive, Prison, Stables, Storage. The underground also uses the crypt sheets' room kinds: Reliquary, Catacomb, Experiment, Ossuary, Ritual, Sewer.
- **Floor materials** come from the sheet's floor list: stone, worn stone, castle tile, marble, mosaic, wood plank, herringbone, red rug, blue rug, carpet runner (laid over a floor).

### Height ladder
| y (m) | What is at this height |
|---|---|
| -6 | the Forbidden Depths: crypt, vault, experiments, Reliquary, the new Gaol and Ossuary |
| -1 | the culverts, CulvertChamber, the new Cistern |
| 6 | Siege Lines, Gate Yard |
| 8 | the new **Midden** (pit west of the inner castle) |
| 12 | Outer Bailey ground |
| 20.4 / 20 | barracks and granary roofs; Gate Yard wall tops |
| 24 | Inner Castle ground; Great Hall; Keep Guardroom (K1) |
| 30 | Noble Wing upper floor; Archive upper floor (new) |
| 31.4 / 36.4 | Commandery roof / Noble Wing roof (new walkable roofs) |
| 34 | outer curtain walks |
| 35 | Great Hall galleries; Keep Knights' Quarters (K2) |
| 44 / 46 | Rule Wall walk / inner wall walks; Keep Command Chambers (K3) |
| 57 to 75 | Throne Hall (K4) |
| 78 | Spire Walk (the keep roof); the spire rises to about 108 |

---

## 1. Rooms and spaces, level by level

Extents are x range and z range. "Floor" is the walking y.

### 1.1 Exterior and cliffs
| ID | Name (code name) | Type / floor | x | z | Floor y | Status |
|---|---|---|---|---|---|---|
| X1 | Siege Lines (`TERRACES[0]`) | camp; trampled earth | -153..151 | 97..202 | 6 | EXISTING |
| X2 | Outer Approach: Bridgehead, ditch, drawbridge (`DRAWBRIDGE`) | gatehouse approach; planks | -7..7 (bridge) | 86.9..110 | 6 (ditch 1) | EXISTING |
| X3 | East Cliff Path (`LEDGES[0]`) | ledge; planks | 136..146 | 9..99 | 6 to 12 | MODIFIED: a landing at (142, 12, 26) for the Gorge Tower door |
| X4 | Gorge and Sluice (CulvertsA mouth) | sewer mouth; wet rock | 150..170 | 40..55 | 0.6 | EXISTING |
| X5 | **Westfoot** (the path along the outside of the west curtain) | exterior path; worn stone, earth | -150..-137 | -8..97 | 6 to 8 | NEW (land shaping) |
| X6 | **Midden** (walled pit below the inner west wall; the castle's refuse and drain outfall) | sewer yard; mud, worn stone | -133..-106 | -112..-8 | 8 | NEW (land) |
| X7 | **Scarp Ledges** (`LEDGES[1]`) | ledge on posts against the rock; planks; drop on the **west** side | -110..-107 | -79..-12 | 8 to 24 | NEW |
| X8 | **North Ravine** (closes the way round) | impassable ravine | -222..-96 | -128..-104 | about 8, cliff sides | NEW (land) |
| X9 | Westscar (the west hill) | optional hill, dead end with a view | < -145 | -100..100 | 14 to 30 | EXISTING ground; it must not connect to the north (X8) |
| X10 | North slope and Sallow Mire exit (`EXITS[1]`) | exterior | -96..106 | -222..-104 | 17 to 23 | EXISTING; reachable only through the North Postern once X8 is built |

### 1.2 L1: the Outer Bailey (12 m)
| ID | Name (code name) | Type / floor | x | z | Floor y | Status |
|---|---|---|---|---|---|---|
| L1-1 | Great Gate gatehouse (`GATES` GreatGate) | Gatehouse; stone | -13.7..13.7 | 77.6..91.6 | 6 (passage) | EXISTING (an interior is PROPOSED-later P2) |
| L1-2 | Gate Yard (Odo's arena) | courtyard; worn stone | -17.1..17.1 | 54.9..83.7 | 6 | EXISTING |
| L1-3 | Drill Court (bailey centre, guard posts, stake lanes) | courtyard; worn stone | -40..40 | -3..42 | 12 | EXISTING |
| L1-4 | Barracks (`Barracks`) | Barracks; wood plank | -132.6..-120 | 22..58 | 12, roof 20.4 | EXISTING |
| L1-5 | Granary (`Granary`) | Storage; wood plank | -132.6..-120 | 3..16 | 12, roof 20.4 | EXISTING |
| L1-6 | Mess Hall (`MessHall`) | Barracks (mess); worn stone | -96..-80 | 46..58 | 12 | EXISTING |
| L1-7 | Armoury (`Armoury`) | Armoury; castle tile | 81.9..94.5 | -1.8..12.6 | 12 | EXISTING |
| L1-8 | Stables (`Stables`) | Stables; straw over worn stone | 83.7..96.3 | 26.1..53.1 | 12 | EXISTING |
| L1-9 | Smithy (`Smithy`) | Smithy; worn stone | 50.4..61.2 | 65.7..74.7 | 12 | EXISTING |
| L1-10 | Kennels (`Kennels`) | Stables (dogs); straw | 99..109 | 66..74 | 12 | EXISTING |
| L1-11 | Outer wall walks (south, east, west curtains) | Tower/Walk; stone | ring at x +-135, z 84.6 | | 34 | EXISTING |
| L1-12 | **Gorge Tower** (tower at (135, 26), made hollow) | Tower/Walk; stone; spiral 12 to 34 | 129.5..140.5 | 20.5..31.5 | 12, 34 | MODIFIED |
| L1-13 | **Armoury Tower** (the Rule Wall's SE corner tower at (100.8, -5.4), made hollow below 24) | Tower/Walk + Armoury store; castle tile | 95.3..106.3 | -10.9..0.1 | 12 to 24 | MODIFIED |
| L1-14 | Rule Wall walk | Tower/Walk; stone | -135..135 | -5.4 | 44 | EXISTING (counted with L3 in the floor plans) |

### 1.3 L2: the Inner Castle (24 m)
| ID | Name (code name) | Type / floor | x | z | Floor y | Status |
|---|---|---|---|---|---|---|
| L2-1 | Inner ward (graves, chapel close, keep yard) | courtyard; worn stone | -100.8..100.8 | -102.6..-5.4 | 24 | EXISTING |
| L2-2 | **Great Hall** (`GreatHall`) | Great Hall; marble with a red carpet runner, throne dais | -13.5..13.5 | -67.5..-26.1 | 24 (ceiling 44) | MODIFIED: grand stair, galleries at 35, a door at 35 in the north wall. **D-005: still Aldous Grey's arena**; the stair and the upper door stay locked until he dies (C25, C26) |
| L2-3 | Chapel (`Chapel`) | Chapel; mosaic | -66.6..-52.2 | -57.6..-28.8 | 24 | EXISTING (dressing upgrade: stained-glass window, hooded statues, lectern) |
| L2-4 | Noble Wing (`NobleWing`) | Noble; herringbone with blue rugs | 53.1..69.3 | -60.3..-29.7 | 24, upper 30 | MODIFIED: walkable flat roof (36.4), secret east door |
| L2-5 | Guard Quarters (`GuardQuarters`) | Barracks; wood plank | -67.5..-47.7 | -90.9..-78.3 | 24 | EXISTING |
| L2-6 | Commandery (`Commandery`) | Armoury / office; castle tile | 27..39 | -26..-16 | 24, roof 31.4 | MODIFIED: flat roof, roof hatch, doors locked from inside |
| L2-7 | Archive (`Archive`) | Archive; wood plank | -39..-27 | -76..-60 | 24, upper 30 | MODIFIED: walls 8 m to 12 m high, an upper floor, the Censor's Cabinet |
| L2-8 | **Keep Guardroom** (keep floor K1) | Gatehouse (guard room, winch for the Keep Gate); worn stone | -11.2..11.2 | -95.7..-73.3 | 24 | NEW |
| L2-9 | **Herald's Strongroom** (Noble Tower ground floor, secret) | Storage (strongroom); stone | 71..78 | -61..-53 | 24 | NEW |
| L2-10 | Keep forecourt (the 4.4 m gap behind the Great Hall) | courtyard; stone | -13.5..13.5 | -71.9..-67.5 | 24 | EXISTING ground |

### 1.4 L3: the Upper Keep and the high walls (30 to 46 m)
| ID | Name | Type / floor | x | z | Floor y | Status |
|---|---|---|---|---|---|---|
| L3-1 | **Great Hall galleries** (west, north, east) | Great Hall balcony; wood plank with a red rug runner | W -13..-10; N -13..13; E 10..13 | W -67..-46.8; N -67..-64; E -67..-30 | 35 | NEW |
| L3-2 | **Forebuilding Bridge** (covered timber bridge, Great Hall to keep) | Tower/Walk; planks | -1.5..1.5 | -72.0..-67.4 | 35 | NEW |
| L3-3 | **Knights' Quarters** (keep floor K2) | Barracks (officers): bunks, armour stands; herringbone | -11.2..11.2 | -95.7..-73.3 | 35 | NEW |
| L3-4 | **Command Chambers + Keep Shrine** (keep floor K3) | Noble / war room: map table, banners; castle tile with a blue rug | -11.2..11.2 | -95.7..-73.3 | 46 | NEW |
| L3-5 | **Keep North Bridge** (K3 to the north wall walk) | Tower/Walk; stone | -1.2..1.2 | -100.6..-97.2 | 46 | NEW |
| L3-6 | Noble Wing upper floor | Noble: canopy bed, bookcase, portrait; wood plank | 53.6..68.8 | -59.8..-45.6 | 30 | EXISTING |
| L3-7 | **Upper Archive + Censor's Cabinet** (secret) | Archive: tall shelves, ladder, globe, reading desk; wood plank | -38.5..-27.5 | -75.5..-68 (cabinet -75.5..-72) | 30 | NEW |
| L3-8 | **Commandery roof** | roof; slate leads | 26.6..39.4 | -26.4..-15.6 | 31.4 | NEW (MODIFIED hall) |
| L3-9 | **Noble Wing roof** | roof; slate leads | 52.7..69.7 | -60.7..-29.3 | 36.4 | NEW (MODIFIED hall) |
| L3-10 | **Noble Tower** (hollow square tower, half-size 5) | Tower/Walk; stone; spiral 36.4 to 46 | 69.6..79.6 | -62..-52 | 24 (secret room), 36.4, top 46 | NEW |
| L3-11 | **Sky Bridge** (Noble Tower top to the east mid tower) | Tower/Walk; planks, rails | 79.6..95.3 | -55.5..-53.5 | 46 | NEW |
| L3-12 | Inner wall ring South: Rule Wall walk (44), SW and SE corner towers, the inner west walk, NW tower, north walk west of x -20 | Tower/Walk; stone | | | 44 / 46 | EXISTING |
| L3-13 | Inner wall ring North: inner east walk north of z -12, east mid tower, NE tower, north walk east of x -20 | Tower/Walk; stone | | | 46 | EXISTING (newly separated by gates) |
| L3-14 | **Scarp Tower** (square tower at (-100.8, -79.2), made hollow) | Tower/Walk; stone; spiral 24 to 46 | -106.3..-95.3 | -84.7..-73.7 | 24, 46 | MODIFIED |

### 1.5 L4: Throne and Spire (57 to 78 m)
| ID | Name | Type / floor | x | z | Floor y | Status |
|---|---|---|---|---|---|---|
| L4-1 | **Throne Hall** (keep floor K4, 18 m high; **D-005: no boss**; its climax is T1, T2 or T3, owner to choose, `STAGE_REVIEW.md` 4) | Great Hall / throne room: dais, throne, red curtains, candelabra; marble with a red carpet runner | -11.2..11.2 | -95.7..-73.3 | 57 (ceiling 75) | NEW |
| L4-2 | **Spire Stair** (spiral in the keep's SW turret, radius 3.2 to 4.0) | Tower/Walk; stone | -16.6..-8.6 | -75.9..-67.9 | 57 to 78 | NEW |
| L4-3 | **Spire Walk** (the keep roof round the spire; the view over the whole fortress) | roof; stone leads | -12.6..12.6 (spire -4.5..4.5) | -97.1..-71.9 (spire -89..-80) | 78 | NEW (keep top lowered from about 102, decided, section 11 item 3) |

### 1.6 B1: crypts, depths and culverts
Room types and set pieces follow the owner's crypt sheets. The corruption (the black stone) glows **toxic green** (owner decision), against warm candles and torches.
| ID | Name (code name) | Type / floor | x | z | Floor y | Set piece / identity | Status |
|---|---|---|---|---|---|---|---|
| B1-1 | Culverts A (`CulvertsA`) | Sewer; wet stone, water channel | 114.5..154.8 | 45..48.6 | 0.6 to -1 | grated mouth in the gorge | EXISTING |
| B1-2 | Culvert Chamber (`CulvertChamber`) | Sewer (flooded); stone | 101.7..114.3 | 39.6..50.4 | -1 | green-tinged runoff falling from a pipe | MODIFIED: north door (x 104) |
| B1-3 | Culverts B + Stables Grate (`CulvertsB`) | Sewer; stone | 96..101.5 | 39.7..43.1 | -1 | the iron grate under the stables | MODIFIED: grate gate |
| B1-4 | Stables Shaft (`StablesShaft`) | Sewer shaft, ladder | 91.4..95.9 | 39.2..43.7 | -1 to 12 | | EXISTING |
| B1-5 | **Culverts C** | Sewer; stone | 102.3..105.7 | 22..39.6 (then west to 88) | -1 | | NEW |
| B1-6 | **Cistern** | Sewer (flooded hall with pillars); stone, water | 72..88 | 15..29 | -1 (water at -0.4) | vaulted cistern with drain grates | NEW |
| B1-7 | **Undercroft Stair** | Catacomb; worn stone | 78.3..81.7 | -12..15 (then west to 61) | -1 to -6 | runs under the Rule Wall | NEW |
| B1-8 | **Gaol** (cell block) | **Prison**: barred cells both sides, stocks, chains; worn stone | 43..61 | -18..-6 | -6 | the prisoners are walked from here to the experiments | NEW (owner decision) |
| B1-9 | **Gaoler's Room** | Prison (gaoler's room): desk, key board, brazier; wood plank | 48..56 | -26..-20 | -6 | | NEW |
| B1-10 | **Gaol Passage** (Gaol to the Experiment Hall's south door) | Catacomb; worn stone | 28.3..43 | -20.7..-10.3 | -6 | a drag-channel worn in the floor | NEW |
| B1-11 | Experiment Hall (`ExperimentHall`) | **Experiment / alchemy lab**: green specimen tanks, pipes, slab tables, shelves of green flasks; castle tile, stained | 12.6..34.2 | -47.7..-20.7 | -6 | the alchemy lab | MODIFIED: south door (x 30) |
| B1-12 | Depths Mid (`DepthsMid`) | Catacomb; stone | -10.6..12.4 | -28.7..-25.3 | -6 | | EXISTING |
| B1-13 | Vault (`Vault`) + Vault Shrine | Storage (confiscated relics): shelves of green black stone; stone | -25.2..-10.8 | -34.2..-19.8 | -6 | | EXISTING (re-lit green) |
| B1-14 | Depths West (`DepthsWest`) | Catacomb; stone | -61..-25.4 | -28.7..-25.3 | -6 | | EXISTING |
| B1-15 | **Ossuary** (secret, off Depths West) + **Ossuary Cut** | **Ossuary**: bone walls, skull niches, a cage with remains; bone-strewn stone | -48..-38 | -40..-32 | -6 | bonework | NEW |
| B1-16 | Crypt Hall (`CryptHall`) | Catacomb (tombs, sarcophagi); worn stone | -75.6..-61.2 | -40.5..-13.5 | -6 | the **gated crypt door flanked by hooded knight statues** goes on its west door | MODIFIED: west door + Midden Grate |
| B1-17 | **Midden Drain** | Sewer; wet stone | -118..-75.6 | -28.6..-25.4 | 8 to -6 | culvert with a grate onto the Midden | NEW |
| B1-18 | Crypt Stair (`CryptStair`) | Catacomb stair | -70..-57.8 | -74..-40.7 | 24 to -6 | | EXISTING |
| B1-19 | Depths South (`DepthsSouth`), **re-dressed as the Processional** | **Catacomb processional**: hooded statues every 4 m both sides, banners; marble | -1.7..25.1 | -59.6..-47.9 | -6 | the **long statue-lined hall** to the Reliquary | MODIFIED (dressing only) |
| B1-20 | **Ritual Chamber** (a bay off the Processional) | **Ritual / containment**: a green ritual circle in the floor, a containment cage, chained stocks; stone | 6..16 | -64..-56 | -6 | ritual and containment circle | NEW |
| B1-21 | Reliquary (`Reliquary`, the brief's "Reliquary Crypt") | **Reliquary**: the red-carpeted reliquary altar with candles, green caskets, the **giant fallen stone head** of a broken statue; marble with a red carpet runner | -14.4..14.4 | -86.4..-59.4 | -6 (h 10) | Aubrecht's arena | EXISTING (re-dressed, re-lit green) |
| B1-22 | Reliquary Stair (`ReliquaryStair`) | Catacomb stair | 0..18 | -114..-85.5 | -6 to 24 | | MODIFIED: its top ends at the keep's east postern |

**Where the prison is, and why.** The Gaol sits between the culvert route and the Experiment Hall: the cell block (B1-8) under the Rule Wall's inner side, the Gaoler's Room (B1-9) beside it, and the Gaol Passage worn smooth where prisoners were dragged to the experiments. Its **route role**: it is the **link** that makes the sewers a real alternate route (culverts, Cistern, Undercroft, Gaol, Experiment Hall). Its **encounter**: the Gaolers (see section 6).

---

## 2. Connections

Type: stair, spiral, ladder, bridge, drop, door, locked door (shortcut), secret, gate (boss), tunnel. "One-way" means it can only be used one way until something opens it.

| # | From | To | Type | Coordinates (x, y, z) | Way | What opens it | Status |
|---|---|---|---|---|---|---|---|
| C1 | X1 Siege Lines | X2 Approach | road | (0, 6, 100) | two-way | | EXISTING |
| C2 | X2 | L1-2 Gate Yard | Great Gate + Odo's fog | fog (0, 6, 80.55) | two-way | the fog seals during the fight | EXISTING |
| C3 | L1-2 | L1-3 Drill Court | Yard Gate + ramp | (0, 6, 54) to (0, 12, 42) | one-way, then two-way | Odo's death (`hc_odo_killed`) | EXISTING |
| C4 | L1-2 | Gate Yard west wall top | stair | (-15.6, 6, 58.5) to (-15.6, 20, 77.5) | two-way | | EXISTING |
| C5 | L1-3 | L1-11 south walk | 2 stairs | (+-23.5, 12, 81.1) to (+-57.5, 34, 81.1) | two-way | | EXISTING |
| C6 | L1-3 | L1-11 east walk | stair | (131.5, 12, 73.5) to (131.5, 34, 39.5) | two-way | | EXISTING |
| C7 | L1-3 | Rule Wall walk | stair | (-45, 12, -1.9) to (-93, 44, -1.9) | two-way | | EXISTING |
| C8 | Rule Wall walk | L2-1 inner ward | stair | (-88, 44, -8.9) to (-56, 24, -8.9) | two-way | | EXISTING |
| C9 | L2-1 | L1-3 | **Rule Gate** (shortcut) | (0, 17.33, -5.4) | opens from the north (inner) | by hand | EXISTING |
| C10 | L1-4 Barracks yard | barracks roof | timber stair | (-118.3, 12, 30) to (-118.3, 20.4, 44) | two-way | | EXISTING |
| C11 | barracks roof | granary roof | bridge | (-126.3, 20.4, 22.4) to (-126.3, 20.4, 15.6) | two-way | | EXISTING |
| C12 | barracks roof | west walk | timber scaffold | (-131.8, 20.4, 31) to (-131.8, 34, 53) | two-way | | EXISTING |
| C13 | west walk | Rule Wall NW tower | wall-top stair | (-135, 34, 21.5) to (-135, 44, 1.6) | two-way | | EXISTING |
| C14 | Rule Wall corner towers | inner west / east walk | short stairs | (+-100.8, 44, -7.4) to (+-100.8, 46, -10.9) | two-way | | EXISTING |
| C15 | L2-1 | inner west walk | stair | (-97.5, 24, -14.5) to (-97.5, 46, -46.5) | two-way | | EXISTING |
| C16 | **East Walk Gate** (ring North to ring South) | | locked door on the walk | (100.8, 46, -12.0), 2.6 wide | opens from the **north** | by hand | NEW |
| C17 | **North Walk Gate** | | locked door on the walk | (-20.0, 46, -102.6), 2.6 wide, across the walk | opens from the **east** (keep side) | by hand | NEW |
| C18 | X3 Cliff Path | L1-3 | breach | (135, 12, 9) | two-way | | EXISTING |
| C19 | X3 Cliff Path | L1-12 Gorge Tower | door | (140.5, 12, 26) | two-way | | NEW |
| C20 | L1-12 | L1-3 bailey | locked door | (129.5, 12, 26) | opens from **inside the tower (east)** | by hand | NEW |
| C21 | L1-12 | east walk | spiral | centre (135, 26), 12 to 34 | two-way | | NEW |
| C22 | L1-7 Armoury yard | L1-13 Armoury Tower | door | (100.8, 12, 0.1), south face | two-way | | NEW |
| C23 | L1-13 | L2-1 inner ward | spiral, then a locked door | spiral 12 to 24; door (95.3, 24, -9.1), west face | opens from the **west (inner ward)** | by hand: **the armoury shortcut** | NEW |
| C24 | L2-1 | L2-2 Great Hall | door (6 m) | (0, 24, -26.1) | two-way, sealed in the fight | | EXISTING: **D-005: Aldous's fog gate stays** (`GreatHallFog`) |
| C25 | L2-2 | L3-1 galleries | **grand stair** | (-11.5, 24, -29.0) to (-11.5, 35, -45.0), w 2.4, top landing 1.8 m | two-way **after Aldous** | **D-005:** a gate across the stair's foot, `GreatHallStairGate` (-11.5, 24, -28.6), w 3.0, opens on `hc_aldous_killed` | NEW (D-005 lock) |
| C26 | L3-1 north gallery | L3-2 Forebuilding Bridge | door in the hall's north wall at 35 | (0, 35, -67.5), w 3.0 | two-way **after Aldous** | **D-005:** `GreatHallUpperDoor` in the doorway, opens on `hc_aldous_killed` | NEW (D-005 lock) |
| C27 | L3-2 | L3-3 Knights' Quarters (K2) | door in the keep's south face at 35 | (0, 35, -71.9), w 3.0 | two-way | | NEW |
| C28 | L2-2 | L2-10 keep forecourt | Great Hall back door (shortcut) | (10, 24, -67.7), w 4 | after Aldous | **D-005: revert to `hc_aldous_killed`** (the code was switched to "by hand from the forecourt"; switch it back) | EXISTING (restored) |
| C29 | L2-10 | L2-8 Keep Guardroom (K1) | **Keep Gate** (locked) | (0, 24, -71.9), w 3.0 | opens from the **north (inside)** | by hand | NEW |
| C30 | L2-8 (K1) | L3-3 (K2) | straight stair | (-8.6, 24, -77.0) to (-8.6, 35, -92.5), w 2.4, landing 1.8 | two-way | | NEW |
| C31 | L3-3 (K2) | L3-4 (K3) | straight stair | (8.6, 35, -92.5) to (8.6, 46, -77.0), w 2.4, landing 1.8 | two-way | | NEW |
| C32 | L3-4 (K3) | L4-1 Throne Hall (K4) | straight stair + **Throne fog** | (-8.6, 46, -77.0) to (-8.6, 57, -92.5); fog (-8.6, 57, -93.6), w 3.0 | two-way | **D-005: no Throne fog** unless the owner picks T3 | NEW (stair only) |
| C33 | L4-1 | L4-3 Spire Walk | spiral (SW turret) | centre (-12.6, -71.9), 57 to 78 | two-way | | NEW |
| C34 | L3-4 (K3) | L3-13 north walk | **Keep North Bridge** | (0, 46, -97.2) to (0, 46, -100.6), w 2.4; opens the walk's south parapet at x -1.5..1.5 | two-way | | NEW |
| C35 | L2-8 (K1) | B1-22 Reliquary Stair top | **Keep East Postern** (locked) | (12.6, 24, -84.5), w 3.0 | opens from **inside (west)** | by hand | NEW (stair top MODIFIED to end at (18, 24, -84.5)) |
| C36 | B1-21 Reliquary | B1-22 | Reliquary back door | (0, -6, -87.66) | after Aubrecht | `hc_aubrecht_killed` | EXISTING |
| C37 | L2-1 | X10 | North Postern | (36, 24, -102.6) | after Aubrecht | `hc_aubrecht_killed` | EXISTING |
| C38 | L2-1 | L3-8 Commandery roof | timber stair (east side) | (40.8, 24, -15.0) to (40.8, 31.43, -26.0), exit (38.0, 31.4, -25.5), w 2.4 | two-way | | NEW |
| C39 | L3-8 | L2-6 Commandery inside | **drop through a roof hatch** | hatch 1.6 x 1.6 at (35.5, 31.4, -18.5), a 7.4 m drop | one-way down | | NEW |
| C40 | L2-6 | L2-1 | Commandery west door (locked) | (27, 24, -21), w 3.0 | opens from **inside (east)** | by hand | MODIFIED (the south door is walled up) |
| C41 | L3-8 | L3-9 Noble Wing roof | sloping plank bridge | (38.4, 31.4, -25.4) to (54.0, 36.4, -31.0), w 2.4 | two-way | | NEW |
| C42 | L3-9 | L3-10 Noble Tower | door | (69.6, 36.4, -57.0), w 2.6 | two-way | | NEW |
| C43 | L3-10 | its top (46) | spiral | centre (74.6, -57.0), 36.4 to 46 | two-way | | NEW |
| C44 | L3-10 top | L3-13 east mid tower (100.8, -54) | **Sky Bridge** | (79.6, 46, -55.0) to (95.3, 46, -54.0), w 2.4 | two-way | | NEW |
| C45 | L2-4 Noble Wing | L2-9 Herald's Strongroom | **secret wall** (east wall door) | door (69.3, 24, -57.0), w 2.6; secret wall in it | push to open | | NEW |
| C46 | L2-4 | hidden passage, then the bailey | secret wall (fixed) + passage + door | wall (64.8, 24, -29.9) **turned to span x**; exit (64.8, 12, -5.4) opens from the north | push; by hand | MODIFIED (bug fix) |
| C47 | L2-7 Archive | L3-7 Upper Archive | the hall's own upper-floor stair | west wall, 24 to 30 | two-way | | NEW (`upper`) |
| C48 | L3-7 | Censor's Cabinet | secret wall in a timber partition at z -72 | (-33, 30, -72), w 2.4 | push | | NEW |
| C49 | L2-4 | L3-6 Noble upper floor | the hall's own upper-floor stair | | two-way | | EXISTING |
| C50 | X1 | X5 Westfoot | path | (-140, 6, 97) | two-way | | NEW |
| C51 | X5 | X6 Midden | path round the Rule Wall's NW tower | (-145, 8, -5) to (-130, 8, -15) | two-way | | NEW |
| C52 | X6 | X7 Scarp Ledges | ledges | points: (-110, 8, -12), (-108, 11, -28), (-108, 15, -44), (-108, 19, -62), (-108, 22.5, -72), (-107.4, 24, -79.2) | two-way | | NEW |
| C53 | X7 | L3-14 Scarp Tower | door (west face) | (-106.3, 24, -79.2), w 2.6 | two-way | | NEW |
| C54 | L3-14 | inner west walk | spiral | centre (-100.8, -79.2), 24 to 46 | two-way | | NEW |
| C55 | L3-14 | L2-1 inner ward | locked door (east face) | (-95.3, 24, -79.2), w 2.6 | opens from the **east (inner ward)** | by hand | NEW |
| C56 | X6 | B1-17 Midden Drain | culvert mouth | (-118, 8, -27) | two-way | | NEW |
| C57 | B1-17 | B1-16 Crypt Hall | **Midden Grate** (locked) | (-75.6, -6, -27), w 3.2 | opens from the **east (crypt side)** | by hand | NEW |
| C58 | X4 Gorge | B1-1 | culvert mouth | (154.8, 0.6, 46.8) | two-way | | EXISTING |
| C59 | B1-2 | B1-3 / B1-4 | tunnel + **Stables Grate** | grate (99.0, -1, 41.4), w 3.4, across CulvertsB | opens from the **west (shaft side)** | by hand | NEW (the old plan's shortcut 3) |
| C60 | B1-4 | L1-8 Stables | ladder | (93.6, -1 to 12, 39.5) | two-way | | EXISTING |
| C61 | B1-2 | B1-5 Culverts C | door + tunnel | (104, -1, 39.6) to (104, -1, 22) to (88, -1, 22) | two-way | | NEW |
| C62 | B1-6 Cistern | B1-7 Undercroft Stair | tunnel | (80, -1, 15) to (80, -1, 10) to (80, -6, -4) to (80, -6, -12) to (61, -6, -12) | two-way | | NEW |
| C63 | B1-7 | B1-8 Gaol | door (east) | (61, -6, -12), w 3.4 | two-way | | NEW |
| C64 | B1-8 | B1-9 Gaoler's Room | short cut | (52, -6, -18) to (52, -6, -20), w 2.6 | two-way | | NEW |
| C65 | B1-8 | B1-11 Experiment Hall | Gaol Passage + **Cell-Block Gate** | (43, -6, -12) to (30, -6, -12) to (30, -6, -20.7); gate at the Gaol's west door (43, -6, -12) | opens from the **west (experiment side)**; also opened by the **lever in the Gaoler's Room** | shut at first; lever or by hand (decided, item 6) | NEW |
| C66 | L2-3 Chapel | B1-18 to B1-16 | crypt stair | (-59.4, 24, -48.6) and on | two-way | | EXISTING |
| C67 | B1-14 | B1-15 Ossuary | **secret wall** + stub | stub (-43, -6, -28.7) to (-43, -6, -32); wall (-43, -6, -29.2), turned to span x | push | | NEW |
| C68 | B1-19 Processional | B1-20 Ritual Chamber | archway | (11, -6, -55.7), opening 3 m | two-way | | NEW |
| C69 | B1-19 | B1-21 Reliquary | Reliquary fog | (0, -6, -59.6) | sealed in the fight | | EXISTING |
| C70 | Commandery / Noble roofs | | drop | the Noble roof's south edge to the Commandery roof: not used (the bridge does this) | | | (no extra drops beyond C39 and the Gate Yard wall) |

**Vertical links, counted:** 12 existing straight stairs; 9 new straight flights (grand stair, 3 keep flights, Commandery stair, plus the halls' own upper-floor stairs); 5 new spirals (Gorge, Armoury, Noble, Scarp Towers, Spire Stair); 2 bridges onto a tower or wall at height (Sky Bridge, Keep North Bridge), plus 2 more bridges (Forebuilding, Commandery to Noble); 1 new drop; 2 ledge climbs; 1 ladder. Lifts: none (one is PROPOSED-later P1).

---

## 3. Routes (ordered room lists)

**R1. Main route (the brief's 9 steps):** X1 Siege Lines, X2 Outer Approach (Bridgehead), C2 Great Gate, L1-2 Gate Yard (**Odo**), C3 Yard Gate, L1-3 Outer Bailey (Ramp Checkpoint, Drill Court), C7 Rule Wall stair, Rule Wall walk, C8, L2-1 inner ward ("Inner Gate": the Rule Gate C9 is opened from here), Chapel Shrine, L2-2 **Great Hall (boss: Aldous Grey; D-005)**, C25 grand stair and C26 (both open when he dies), L3-1 galleries, C26/C27 Forebuilding Bridge, L3-3 Knights' Quarters (K2), C31, L3-4 Command Chambers (**Keep Shrine**), C32, L4-1 **Throne Hall (climax T1/T2/T3, owner to choose; D-005)**, C33, L4-3 Spire Walk. *D-005: on R1, Aldous must die before the keep. On R4 the rooftops reach the keep without him (the rooftops already skipped the Great Hall). Making him required for everyone is option G in `STAGE_REVIEW.md` 4.*

**R2. East Cliff Path (existing, now with a tower):** X1, the gorge track, X3 ledges, then either C18 breach into the bailey (as now), or C19 the Gorge Tower, C21 spiral up to the east walk (34), ambush the cliff crossbowmen from behind, then down C6 into the bailey. C20 opens the tower's bailey door from inside.

**R3. West Cliff Route (new):** X1 west end, C50 X5 Westfoot (under the west walk's crossbows), C51 X6 Midden (Midden Shrine), C52 X7 Scarp Ledges (crossbows above on the inner west walk), C53 L3-14 Scarp Tower, then either C54 up to the inner west walk (46), along ring South, and down C15 into the inner ward (or on to the Rule Wall), or C55 open the tower's ward door from the inner side later (shortcut). **Skips:** the Gate Yard, the bailey and the Rule Wall. **Costs:** a long exposed climb under fire (decided, section 11 item 5: a full alternate route).

**R4. Rooftop route (east, new): elevated access to the restricted keep.** L2-1, C38 Commandery stair, L3-8 Commandery roof (optional C39 drop into the strongroom), C41 bridge, L3-9 Noble Wing roof, C42/C43 Noble Tower, C44 Sky Bridge (46), L3-13 east walk (ring North), NE tower, north walk, C34 Keep North Bridge, L3-4 Command Chambers (Keep Shrine). **Skips:** the Great Hall and the keep's lower floors. **Opens:** C16 and C17 (the wall gates) as shortcuts back to ring South.

**R5. Sewer route (the underground alternate route, new):** X4 Gorge, B1-1 Culverts A, B1-2 Culvert Chamber, C61 B1-5 Culverts C, B1-6 Cistern, C62 B1-7 Undercroft Stair (under the Rule Wall), B1-8 **Gaol**, C65 Gaol Passage, B1-11 Experiment Hall, then either west by Depths Mid, the Vault (Vault Shrine), Depths West and the Crypt, up C66 to the **chapel** (the inner castle), or north by the B1-19 Processional to the B1-21 **Reliquary (Aubrecht)**, then the Reliquary Stair to the keep's east postern (C35, opens from inside) and the keep yard. **Skips:** every surface encounter from the Bridgehead to the inner ward. **Costs:** the culvert lurkers, the Cistern's drowned, the Gaolers, the Experiments pack.

**R6. Old depths route (existing, kept):** chapel, crypt stair, crypt, Depths West, Vault, Depths Mid, Experiment Hall, Processional, Reliquary, Reliquary Stair.

**R7. Armoury loop (shortcut route):** inner ward, C23 open the Armoury Tower door from the ward side, spiral down, C22, armoury yard, Stables Shrine (about 50 m away).

**R8. The rooftop route in the west (existing):** L1-4 Barracks, C10, roof, C11 granary (chest), C12 scaffold, west walk, C13, Rule Wall walk, C8 down into the inner ward.

---

## 4. Shortcuts and the loops they close

| # | Shortcut | Opens from | Loop it closes ("I've been here before") | Status |
|---|---|---|---|---|
| S1 | Yard Gate (C3) | Odo's death | Gate Yard and bailey to the Siege Shrine | EXISTING |
| S2 | Rule Gate (C9) | inner side | inner ward to the Drill Court: the wall you climbed over | EXISTING |
| S3 | **Stables Grate** (C59) | shaft side | Stables Shrine to the culverts, the Cistern and the Gaol | NEW |
| S4 | Hidden passage + SecretDoorExit (C46) | the noble wing (secret) | Noble Wing to the bailey by the armoury | MODIFIED (fix) |
| S5 | **Armoury Tower** (C23) | inner ward | inner east ward to the armoury yard and the Stables Shrine | NEW (the brief's armoury shortcut) |
| S6 | **Gorge Tower** door (C20) | inside the tower | bailey to the Cliff Path's middle | NEW |
| S7 | **Keep Gate** (C29) | inside the keep | Keep Guardroom to the keep forecourt and the Great Hall back door: the Chapel Shrine to the keep in under a minute | NEW |
| S8 | **Keep East Postern** (C35) | inside the keep | keep to the Reliquary Stair (after Aubrecht, the depths) | NEW |
| S9 | **East Walk Gate** (C16) | ring North | the rooftop route's walls to the Rule Wall and the bailey stairs | NEW |
| S10 | **North Walk Gate** (C17) | keep side | Command Chambers to the NW tower, the inner west walk and the inner west stair | NEW |
| S11 | **Scarp Tower** ward door (C55) | inner ward | inner ward to the Midden and the Westfoot (the West route) | NEW |
| S12 | **Midden Grate** (C57) | crypt | the depths to the Midden, the Westfoot and the Siege Lines | NEW |
| S13 | **Commandery door** (C40) | inside | the strongroom you dropped into, back to the ward | NEW |
| S14 | Reliquary back door (C36) | Aubrecht's death | Reliquary to the keep side | EXISTING |
| S15 | North Postern (C37) | Aubrecht's death | to the Sallow Mire | EXISTING |
| S16 | **Cell-Block Gate** (C65) | experiment side, or the Gaoler's lever (sewer side) | sewer route to the depths (decided, item 6) | NEW |
| S17 | **Great Hall back door** (C28), stair gate and upper door (C25, C26) | Aldous's death (D-005) | the keep forecourt and the Keep Gate (S7) back to the Great Hall and the Chapel Shrine | EXISTING / NEW locks |

*D-005: S7 is only a loop after Aldous dies. Before that, the forecourt is a dead end for anyone who comes down through the keep from the rooftops.*

---

## 5. Checkpoints (shrines)
| Shrine | Position | Floor y | Status |
|---|---|---|---|
| Siege Lines Shrine (`hc_siege`) | (97.2, 178.2) | ground | EXISTING |
| Gate Yard Shrine (`hc_gateyard`) | (10.8, 59.4) | 6 | EXISTING |
| Stables Shrine (`hc_stables`) | (77.4, 50.4) | 12 | EXISTING |
| Chapel Shrine (`hc_chapel`) | (-45, -23.4) | 24 | EXISTING |
| Vault Shrine (`hc_vault`) | (-18, -21.6) | -6 | EXISTING |
| **Keep Shrine** (`hc_keep`) | (3.0, -86.0), keep K3, clear of both stairwells (x -9.8..-7.4 and 7.4..9.8) | 46 | NEW |
| **Midden Shrine** (`hc_midden`) | (-124.0, -16.0) | 8 | NEW |

Seven shrines. The Keep Shrine is the last one before the throne. It is also where the rooftop route arrives, so both approaches meet at a safe spot. *D-005: still worth having: it is the rest point at the top, where R1 (after Aldous) and R4 meet, and the respawn for whatever the Throne Hall holds.*

---

## 6. Encounters and bosses

Only existing enemy kinds are used: `zealot`, `wk_recruit`, `wk_crossbowman`, `wk_cleanser`, `wk_bellringer`, `wk_acolyte`, `wk_executioner`, `war_dog`, `bleacher`, `drowned`, plus `wk_sergeant`, `wk_templar`, `wk_inquisitor` and `sir_gaspard` as named rares or fixed elites. There is **no navmesh** (enemies steer straight at you), so every fight below stays on one floor and uses stairs as chokepoints. Ranged enemies stand on galleries and walks. All existing packs (`PACKS`) stay where they are unless listed here.

| Pack (new name) | Make-up | Where (x, y, z) | Notes | Status |
|---|---|---|---|---|
| ~~GreatHallMuster~~ | | | **dropped (D-005)**: Aldous stays | |
| ~~GalleryBows~~ | | | **dropped (D-005)**: the galleries are shut during his fight, and bows up there would shoot into a boss arena. The existing `HallPatrol` stays | |
| KeepGuardroom (K1) | 2 zealots, 1 crossbowman | (0, 24, -84) | met when you come down from K2 to open the Keep Gate | NEW |
| KnightsQuarters (K2) | 1 Templar (fixed elite), 2 zealots; Sergeant named 15% | (0, 35, -84) | the keep's main fight before the shrine | NEW |
| ThroneHall (K4) | **D-005: owner to choose** T1 Throne Guard (existing kinds, no fog), T2 the empty throne (no fight), or T3 a new boss (needs approval) | (0, 57, -86) | no `hc_aldous_throne_killed`. Arena box and fog only with T3 | PROPOSED |
| NorthWalkGuard | 2 crossbowmen, 1 zealot; Templar named 15% | (40, 46, -102.6) | ring North, guarding the Keep North Bridge | NEW |
| EastWalkPatrol | 2 zealots patrolling the walk | (100.8, 46, -20) to (100.8, 46, -95) | ring North | NEW |
| SkyBridgeBow | 1 crossbowman, perched, facing west | (100.8, 46, -54) | covers the Sky Bridge | NEW |
| NobleRoof | 1 zealot, 1 crossbowman (perched) | (61, 36.4, -40) | rooftop fight | NEW |
| ArmouryTower | 1 acolyte | (100.8, 12, -3) | small | NEW |
| ScarpBows | 2 crossbowmen, perched on the inner west walk, facing west | (-100.8, 46, -30), (-100.8, 46, -64) | rain on the Scarp Ledges | NEW |
| WestfootWatch | 1 crossbowman perched on the west walk facing west; 2 war dogs at the Westfoot's north end | (-135, 34, 50); dogs (-142, 8, 0) | | NEW |
| MiddenScavengers | 2 bleachers, 2 war dogs | (-118, 8, -50) | | NEW |
| ScarpTower | 1 zealot | (-100.8, 24, -79.2) | inside the tower | NEW |
| CulvertCLurker | 1 bleacher | (104, -1, 30) | | NEW |
| Cistern | 3 drowned (wading) | (80, -1, 22) | flooded fight | NEW |
| **Gaolers** (the prison's encounter) | **1 Executioner (the Gaoler)** and 1 acolyte in the Gaoler's Room; 2 acolytes and 1 cleanser in the cell block; 2 drowned "prisoners" in open cells (they wake when the fight starts) | Gaoler (52, -6, -23); block (52, -6, -12) | the Gaoler ("Brother Crake", suggestion; lore in section 11 item 7) stands by the lever; no key item, the lever works any time | NEW |
| ProcessionGuard | the existing ReliquaryGuard moves into the Processional; plus 1 acolyte in the Ritual Chamber | (12, -6, -54), (11, -6, -60) | | MODIFIED |
| Ossuary | none (a reward room) | | | |

**Bosses (the three existing ones are kept):**
| Boss | Arena | Approach | Reward / reason | Plan |
|---|---|---|---|---|
| Sir Odo Vane, Warden of the Gate | Gate Yard (EXISTING) | the drawbridge, under the gate bows | opens the Yard Gate; he holds the front door | unchanged |
| Lord Censor Aubrecht | Reliquary (EXISTING) | the Processional, past the Ritual Chamber | opens the Reliquary door and the North Postern; he ran the Cleansing from the depths | unchanged (re-dressed green) |
| High Commander Aldous Grey | **the Great Hall (EXISTING; D-005)** | the inner ward and the Chapel Shrine (C24 fog) | holds the way into the keep. His kill (`hc_aldous_killed`, unchanged) opens C25, C26 and C28. Arena box CORRECTED to centre (0, 31.5, -46.8), size 25.2 x 17 x 39.6, so a death on the stair still counts | **D-005: unchanged** |

---

## 7. Treasure (new chests; loot tables as today)
| Chest | Position (x, y, z) | Table | Why there |
|---|---|---|---|
| Crown Chest | (0, 78.05, -76) | named | the top of the castle. *D-005: kept, ungated (T1: you earn it by beating the Throne Guard below)* |
| Gallery Chest | (11.5, 35.05, -31.5) | elite | Great Hall east gallery, the far end |
| Commandery Strongbox | (33, 24.05, -24) | elite | the reward for the roof-hatch drop |
| Herald's Coffer | (74.6, 24.05, -57) | named | the secret strongroom |
| Censor's Papers | (-33, 30.05, -74) | named | the secret cabinet; the Papers themselves are a readable object beside it (text: section 11 item 7) |
| Gaol Chest | (57, -5.95, -16) | elite | the end cell |
| Ossuary Reliquary | (-43, -5.95, -37) | named | the secret ossuary (holds the casket and plate, section 11 item 7) |
| Midden Chest | (-127, 8.05, -95) | elite | the Midden's far end |
| Gorge Tower Chest | (135, 34.05, 23) | elite | the tower top |

---

## 8. Dressing kits for the environment stages
**General rule.** Hand-painted, chunky, readable shapes. The palette is White Knight ivory, dark red, tarnished gold and charcoal iron, with the red cross pattee as the one emblem. Furniture is real-world size inside 1.3x rooms.

**Interior kit (one set per room type, from the owner's interior sheet):**
- **Great Hall**: throne dais and throne, pillars, red curtains, banners, long tables and benches, candelabra, chandeliers (existing), a gallery balustrade.
- **Chapel**: a stained-glass cross window, hooded knight statues, altar, lectern, pews (existing), candles.
- **Noble**: canopy bed, bookcase, portrait, dining table, red and blue rugs.
- **Barracks**: bunks, spear racks, helmets on pegs, cross shields, footlockers.
- **Armoury**: weapon racks, armour stands, chests, a grindstone.
- **Smithy**: hooded forge, anvil, bellows, hanging tools, quench barrel.
- **Gatehouse**: portcullis, winch, ballista, murder-hole grating.
- **Tower / Walk**: timber stairs, hoardings, braziers, ammunition crates.
- **Archive**: tall shelves, library ladder, globe, reading desk, scroll racks.
- **Prison**: barred cells (cell door and bar panels), stocks, wall shackles, a gaoler's desk, a key board, a lever.
- **Stables**: horses (stand-ins), hay, tack, troughs.
- **Storage**: crates, a covered wagon, barrels, sacks.
- **Interactables**: doors (the ShortcutGate look), levers, winch, cage.
- **Floors**: stone, worn stone, castle tile, marble, mosaic, wood plank, herringbone, red rug, blue rug, carpet runner (one painted texture each, `tools/paint_castle_textures.gd`).

**B1 kit (from the crypt sheets):**
- catacomb arches, columns and niche walls with grated arches;
- tombs and sarcophagi, including one with a carved effigy;
- hooded knight statues, a defiled statue with green cracks, and the **giant fallen stone head**;
- the **gated crypt door with two hooded statues** (Crypt Hall west door);
- the **red-carpeted reliquary altar** with candles (the Reliquary);
- the **statue-lined processional** (Depths South);
- green specimen tanks, pipes, slab tables, shelves of green flasks (the Experiment Hall);
- bone walls, skull niches, bone piles, a hanging cage with remains (the Ossuary);
- a ritual circle, containment cage, standing shackles and stocks (the Ritual Chamber, the Gaol);
- corrupted growths: green crystals, dripping roots, fungus (near the black stone only);
- sewer pieces: grated culvert arches, floor grates, pipes, falling green-tinged runoff (the Culverts and the Cistern);
- lighting: green braziers, green hanging lanterns, green cage lanterns, with warm candles and torches as the contrast.

**Colour (owner decision, 2026-11-29):** the black stone's corruption is **toxic green everywhere**, Highcrown and the Gullet alike. Warm amber stays the safe light (shrines, candles).

---

## 9. Kit additions the build needs (`game/world/castle_works.gd` and the scene tool)

| # | Addition | Why |
|---|---|---|
| K1 | A yaw (degrees) for `GATE_DOORS`, `FOG_GATES` and `SECRET_WALL(S)`, used in `make_zone_scenes.gd` `_gate_door` / `_fog_gate` / the secret wall | doors that open from the south, east or west; fixes the noble secret wall |
| K2 | `SECRET_WALLS` list (several walls; the old single entry becomes item 0) | the strongroom, the cabinet, the ossuary |
| K3 | `HOLLOW_TOWERS`: [tower index or new position, floors, doors [side, offset, width, floor y], spiral {from y, to y, turn direction}] | the Gorge, Armoury, Noble and Scarp Towers; the keep's SW turret |
| K4 | Spiral stair piece: a central post, steps, a walkable helical slope, an outer wall with door gaps, headroom of at least 2.6 m per turn, slope 35 degrees or less | the towers |
| K5 | Hollow keep: `KEEP_FLOORS` [y, doors [side, offset, width]], inner stairs from `STAIRS`, floors cut over the stairwells, a 1 m wall round each stairwell, an indoor box per floor, the roof terrace at the top. `KEEP_SIZE.y` 78 to 54 | L2 to L4 |
| K6 | Hall upgrades: doors with a floor y (upper doors), `galleries` [rects at a y with rails], `partitions` [line with gaps], `hatch` [rect in a flat roof], `upper_y` (a configurable upper floor height) | the Great Hall, the Archive, the Commandery |
| K7 | Parapet openings for bridges: at both ends of a bridge on a flat roof (fix `castle_works.gd:898-902`), on towers (`_tower_ways`), and on wall walks (a `WALK_OPENINGS` list) | the Sky Bridge, the Keep North Bridge, the Commandery bridge |
| K8 | `LADDERS` and `WATERS` lists replacing the hard-coded `_ladders` / `_water` | the Cistern water; future ladders |
| K9 | `_ledge` gets a "drop side" option (rail and posts on the west or east) | the Scarp Ledges |
| K10 | Per-district meshes: batch by material **and** by district (a 60 m grid plus "underground"), and hide the underground batch while the camera is above ground and not near a stairwell | performance as the fortress grows |
| K11 | A lever interactable that sets a world flag (it can reuse `ShortcutGate.open_flag`) | the Gaoler's lever (C65) |

---

## 10. Build stages (for the Sonnet builder, environment and QA agents)

**File ownership.** Nobody edits another agent's files in the same stage.
| Owner | Files |
|---|---|
| **Level builder** (`godot-level-builder`) | `levels/highcrown/highcrown_layout.gd`, `levels/highcrown/highcrown_land.gd`, `game/world/castle_works.gd` (structure: everything except `_room_dressing`, `_blackstone` and lights), `tools/make_zone_scenes.gd` (`_highcrown` and its helpers only), `levels/highcrown/highcrown.tscn` and `data/spawns/spawn_hc_*.tres` (both regenerated by the tool), `tools/make_zone_enemies.gd` (only if the owner picks T3; D-005: Aldous's data is unchanged) |
| **Environment** (`highcrown-environment`) | `game/world/castle_dressing.gd` (NEW: props, furniture, lights and set pieces per room, read from data), `levels/highcrown/highcrown_dressing.gd` (NEW data), `assets/castle/**`, `tools/paint_castle_textures.gd`, `game/world/highcrown_art.gd` (the skyline seen from the Tithelands); the recolour step's files (stage E3) |
| **QA** (`highcrown-qa`) | `tests/fortress_walk_check.gd`, `tests/highcrown_locks_check.gd` (NEW), `tests/highcrown_routes.gd` (NEW: the route lists of section 3 as data), `tests/export_zone_map.gd`, `tests/visual_new_zone.gd`, `tests/zone_travel_check.gd` |
| **Architect** | `docs/highcrown/*` only |
| Main session | `HIGHCROWN_FORTRESS_PLAN.md`, `HANDOFF.md`, `AGENT_HANDOFFS.md`, `PRIORITIES.md`, `TODO.md`, commits |

`castle_works.gd` is the one shared risk. In stage 0 the builder **moves** `_room_dressing`, `_blackstone`, `_torch` dressing and the hall extras that are pure furniture (tables, bunks, pews, stalls, stores, candles, chandeliers, banners, throne, carpet, altar) **into `castle_dressing.gd`**, and adds a `Dressing` node to the scene. From then on the environment agent never touches `castle_works.gd`.

Every stage ends with these checks, run one at a time: `make_zone_scenes -- highcrown`, then `fortress_walk_check` (PASS 0, also `r035`), `zone_check`, `zone_travel_check` and `enemy_check`, plus a screenshot set from `visual_new_zone`. The stage's own check is listed with it.

| Stage | Who | What | Done when | Check |
|---|---|---|---|---|
| **0. Foundations** | builder | K1, K2 (and turn the noble secret wall: fixes C46), K7, K8, K9, K10; split the dressing out into `castle_dressing.gd` (no visual change) | the fortress looks the same; meshes are per district; the noble doorway is blocked until pushed | QA's NEW `highcrown_locks_check`: every lock blocks a 0.35 m capsule while shut, opens only from its stated side, and stays open after a world reload. FPS at the 6 standard views not lower than before |
| **1. Land: close the way round, shape the west** | builder | X5 Westfoot, X6 Midden floor at 8, X8 North Ravine (x -222..-96, z -128..-104, floor about 8, cliff sides of 45 degrees or more), the Midden's east face cut sheer at x -104..-106 | the only way from the Siege Lines to the north exterior is through the North Postern | QA: a NEW "outside loop" walk from (-150, 6, 110) to (36, -136.8) **must fail**; walks X1 to X5 to X6 pass |
| **2. Kit: hollow towers and spirals** | builder | K3, K4; L1-12 Gorge Tower first (with the X3 landing) as the test piece | a body climbs 12 to 34 and back; doors line up | walk check routes R2 (both branches) |
| **3. Keep and Great Hall (main route L2 to L4)** | builder | K5, K6; L2-8, L3-3, L3-4, L4-1, L4-2, L4-3; L3-1 galleries, C25 grand stair, C26/C27 Forebuilding Bridge, C34 Keep North Bridge (its gate side comes in stage 4); Keep Gate C29 and East Postern C35; ReliquaryStair top moved | a body walks from the Great Hall door to the Spire Walk; every keep floor has headroom and an indoor box | route R1 from the inner ward to the Spire Walk; a flood over the keep finds no open edges; a screenshot from the Great Hall floor shows the galleries |
| **4. Walls and the east rooftops** | builder | L2-6 / L2-4 flat roofs, C38 to C44, L3-10 Noble Tower, L3-11 Sky Bridge, C16 / C17 wall gates, C39 hatch, C40 Commandery door, C45 strongroom | R4 walks to the Keep Shrine spot; ring North can't be reached from ring South while C16 and C17 are shut | routes R4, R8; locks check C16, C17, C40 |
| **5. Armoury shortcut** | builder | L1-13 Armoury Tower (hollow, spiral 12 to 24), C22, C23 | R7 works; the gate opens only from the ward | routes R7; locks C23 |
| **6. B1 expansion** | builder | B1-5, B1-6 (water), B1-7, B1-8, B1-9, B1-10 with C65 gate and lever (K11), B1-11 south door, B1-15 + C67, B1-16 west door + B1-17 + C57 grate, B1-20 Ritual Chamber, C59 Stables Grate | R5 and R6 walk end to end; every new room is dark (indoor 1.0) | routes R5, R6; the floors probe; locks C57, C59, C65, C67 |
| **7. West route** | builder | X7 Scarp Ledges (drop side west), L3-14 Scarp Tower (hollow, spiral 24 to 46), C53, C54, C55 | R3 walks from the Siege Lines to the inner west walk | route R3; the flood over the ledges finds no open edge |
| **8. Archive and secrets** | builder | L2-7 walls 12 m high with an upper floor, L3-7 partition and Censor's Cabinet (C48) | the cabinet is reachable only by pushing the wall | locks C45, C48 |
| **9. Encounters, shrines, chests, bosses** | builder | the section 6 packs, section 5 shrines, section 7 chests; **D-005 replaces the boss move.** Stage 9a, the Great Hall lock: `GreatHallStairGate` and `GreatHallUpperDoor` (open on `hc_aldous_killed`), C28 reverted to `hc_aldous_killed`, the GreatHallArena box corrected, the Keep and Midden Shrines. Stage 9b: the packs (without GreatHallMuster and GalleryBows), the chests, and the Throne Hall's T1/T2/T3 once the owner chooses | `enemy_check` passes; every pack stands on a floor; no pack spawns inside geometry | `enemy_check`, `boss_check`, a NEW spawn probe (every spawn point has floor within 0.5 m below and 2 m of headroom); the 3-player `net_travel_check` |
| **E1. Dressing L2 to L4** (in parallel from stage 3) | environment | interior kit for the Great Hall, galleries, keep floors, Throne Hall, Noble, Archive, Commandery; floor textures. *D-005: the Great Hall's throne dais stays Aldous's seat; the Throne Hall is dressed for whichever of T1, T2 or T3 the owner picks (for T2, an empty throne under dust sheets with the banners taken down)* | every new room has its type's set | QA screenshots; FPS not lower than 60 at 1280x720 in the Throne Hall |
| **E2. Dressing B1** (in parallel from stage 6) | environment | the B1 kit: Gaol, Cistern, Processional statues, Ritual Chamber, Ossuary, gated crypt door, fallen head, reliquary altar, alchemy lab | as section 1.6 | QA screenshots |
| **E3. Green recolour** (any time after stage 0) | environment | every violet black-stone glow turns toxic green: `castle_works.gd` `_blackstone` (emission 0.45/0.25/0.9; it moves to `castle_dressing.gd` in stage 0, so do this after stage 0) and the Reliquary torch colour (0.6/0.5/1.0, `castle_works.gd:1034`); Harl's glow textures (`assets/characters/bandit/bandit_paint.gd`, `bandit_harl_glow`, `bandit_harl_stone_glow`, `bandit_harl_pick_glow`, rebuilt with `tools/build_bandit.gd`) and their materials (`bandit_harl*.tres`); the Corrupted Grip's purple wash (search `enemy.gd` and the effect code); `game/enemies/stone_burst.gd` (today it glows **red**: change only if it shows black stone); Gullet lights and materials. **Search the whole project for violet/purple colours first** and list each hit | no violet black stone anywhere | `boss_check` (Harl); screenshots of Harl, the Gullet and the Reliquary |
| **E4. Skyline** | environment | `highcrown_art.gd`: the Tithelands' view shows the lowered keep with its spire | | a Tithelands screenshot |
| **10. Maps and final QA** | QA (+ architect review) | `export_zone_map` labels in v3/v4 numbers (drop the x 0.9); a new underground and floor-plan export; check that every room in section 1 exists where this plan says | the maps match the scene; all routes R1 to R8 pass with locks closed (the locks check) and open (the walk check) | the full check set, the 3-player net check, FPS at 12 views |

---

## 11. Owner questions (settled)
*The owner said "keep going without asking" (2026-11-29), so the Creative Director settled these on the owner's behalf. Each one is **decided for this build** and easy to reverse; the owner can overrule any of them. Names stay suggestions. Logged as D-004 in `AGENT_DECISIONS.md`.*

1. **OVERRULED by the owner (D-005, 2026-11-29): Aldous Grey stays in the Great Hall.** What follows is kept only as a record. **Old text, no longer in force:** **Decided (Creative Director, for the owner, 2026-11-29): High Commander Aldous Grey moves from the Great Hall to the Throne Hall (K4); the Great Hall becomes the GreatHallMuster elite fight; the Great Hall back door (C28) becomes an ordinary shortcut opened by hand from the north (forecourt) side.** Reason: it reuses an existing boss and his code, gives the throne a commander who belongs there, and no new identity or lore is needed. The throne kill uses a **new flag `hc_aldous_throne_killed`** (not the old `hc_aldous_killed`), the same way Harl got a new flag, so an old save that killed him in the Great Hall still meets him at the throne.
2. **Throne Hall size.** **Decided (Creative Director, for the owner, 2026-11-29): keep the keep's footprint (22.4 x 22.4 m arena, 18 m high).** Reason: widening it moves the Reliquary Stair and grows the scope. Conditions for the builder and environment: no pillars, tables or other blockers in the floor; columns and candelabra stand against the walls only; the dais is shallow (2 m deep or less) against the north wall, so the clear floor stays about 20 x 20 m. QA runs the 3-player net check in the arena and reports how it feels; if it is too tight, the fix is P8 (balconies) or widening, which goes back to the owner.
3. **Lowering the keep's top to 78 m.** **Decided (Creative Director, for the owner, 2026-11-29): yes.** Reason: the Spire Walk is the reward view over the whole fortress, and the spire (about 108 m) still tops every tower, so the skyline keeps its shape (stage E4 redraws it).
4. **The North Ravine.** **Decided (Creative Director, for the owner, 2026-11-29): build it.** Reason: without it the whole fortress can be walked round (AUDIT risk 1), which breaks every route. Arrivals from the Sallow Mire before Aubrecht dies can only go back to the mire; that is acceptable, because the mire is normally reached through Highcrown.
5. **How much the alternate routes skip.** **Decided (Creative Director, for the owner, 2026-11-29): the sewer route (R5) and the West route (R3) stay full alternate routes; they may skip the Gate Yard (Odo), the bailey and the Rule Wall.** Reason: true alternate ways in are the heart of a legacy dungeon, and each one pays its own price (the Gaolers and the Cistern; the exposed climb under crossbows). Neither skips the keep: the throne is still reached only through the Great Hall and keep floors (R1) or the rooftops (R4), and both end at the Keep Shrine. Reversible by one door each (C65, and a new door at the Scarp Tower's spiral top).
6. **The Cell-Block Gate (C65).** **Decided (Creative Director, for the owner, 2026-11-29): shut at first; opened by the lever in the Gaoler's Room (sewer side, B1-9) or by hand from the experiment side.** Reason: the sewers remain a full route (item 5), but the Gaolers fight becomes the toll you pay to get through. The lever works at any time (the Gaoler stands beside it, so in practice you fight him to reach it); no key item.
7. **Lore of the new places.** **PROPOSAL ONLY, NOT CANON (owner, 2026-11-30: "Neutral text for now"; see `WORLD_BIBLE.md` section 5, which says crypt lore and the green glow need the owner's approval).** The game uses neutral item texts (the Papers cannot be read, the note is tallies, the relic is a plain "Ossuary Casket") and no name for the Gaoler. The text below is kept only as a proposal for the owner to approve or reject. Was: Decided (Creative Director, for the owner, 2026-11-29). Reason: it stays inside existing canon (the Order condemns forbidden magic while using it; the Cleansing; the Experiment Hall's "chained people the stone changed"; the Gullet's "others found it first") and adds no new faction, god or history. All names are suggestions. Shown through dressing and readable objects only, no cutscenes.
   - **The Gaol and its prisoners.** The people the Order "cleansed" out of the villages: tithe defaulters, hedge healers, anyone found with a sliver of black stone in a pocket. Each cell door has a name chalked on it; the names of those walked to the experiments are crossed through with the red cross. The two drowned in the open cells are prisoners who came back from the slab changed. They were put back in their cells because nobody wanted to fill in the form for a death. They wake when the fighting starts.
   - **The Gaoler** (a fixed elite `wk_executioner`, named "Brother Crake, the Gaoler", suggestion). He walked every prisoner down the Gaol Passage himself; the drag channel in the floor is his work. His key board has a hook per cell, and most hooks are empty. A readable note on his desk: *"Have never lost a prisoner. Have only ever delivered them."* Not a boss: no fog, no health bar beyond an elite's.
   - **The Ritual Chamber.** Where the Censor's acolytes tried to make the stone take a person on purpose. The subject is locked in the stocks inside the green circle and a shard is brought closer each day; the circle is meant to keep what happens inside it. The cage is for when it doesn't. It is the plainest proof in Highcrown that the Order practises the very rites it burns the Dark Ages for.
   - **The Ossuary's relic.** A walled-up bone room the Order wrote out of its records. In the cage hang the remains of one of its own early knights, his bones veined green: the first of them the stone changed, generations before Aubrecht. The chest (Ossuary Reliquary, named table) holds a plain casket with his finger bone and a scratched plate: *"Brother of the first muster. He held it too long. Do not record."* It shows the Order has known what the stone does for a very long time.
   - **The Censor's Papers** (a readable object in the Censor's Cabinet, beside the chest; the full text):
     > *To the High Commander, by my hand only.*
     > *Of the forty brought down this season, thirty-one did not take. Six took badly; they are back in the Gaol, since they will not stay on the slab. Three took well. "Well" is the wrong word. They remember nothing and obey everything.*
     > *You ask whether this is heresy. When the Dark Ages do it, it is heresy. When we do it, it is stewardship.*
     > *Burn the tithe rolls for the hamlets we cleansed. There is no one left to collect the coins from, and the auditors will ask why.*
     > *The Gaoler asks for more chains. Give him rope. It is cheaper.*
     > *The stone is patient. So am I.*
     > *A., Censor of the Order*

## 12. PROPOSED-later (not in these stages)
- P1 **Censor's Lift**: a private lift from the keep's K1 down to the Reliquary (30 m). It is architecturally justified, but needs new networked moving-floor code.
- P2 **Gatehouse interior**: a winch room in the Great Gate's towers with a stair to the gate bows (38).
- P3 **South curtain guard-tower interiors** (towers at +-67.5, 84.6) using the hollow tower piece.
- P4 **Granary to Barracks cellar passage** (a hidden passage between L1 buildings).
- P5 **Westscar lookout**: a ruined beacon on the west hill with a view of the whole west face (reward: chest).
- P6 **Captain's Stair**: a restricted spiral in the keep's NE turret linking K1 and K3 directly.
- P7 **Mess Hall and Smithy upper floors**.
- P8 **A real throne approach outside**: timber hoardings round the keep at 57 (balconies on the Throne Hall).

## 13. Map files
- `docs/highcrown/HIGHCROWN_MASTER_PLAN.svg`: 2048 x 2048, the whole zone at the convention above. It shows existing, modified, new and proposed geometry drawn differently, the routes R1 to R8, the shortcuts, the shrines and the bosses. **PLAN, not as built.**
- `docs/highcrown/HIGHCROWN_FLOOR_PLANS.svg`: 2048 x 2048, five panels (B1, L1, L2, L3, L4). Each panel names its x and z window.
- Labels use the IDs and code names above, so they can be checked against the scene.
