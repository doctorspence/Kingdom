# Highcrown Keep: as built (stage 10)

*Highcrown QA, 2026-11-30, on commit `15079f3` plus the working tree. Built positions are from `levels/highcrown/highcrown_layout.gd` and were confirmed against the scene by `tests/highcrown_map_check.gd` (every shrine, door, secret wall, fog gate, arena, lever and chest node is where the layout says; every hall, room, keep floor, gallery and tunnel point has real floor at its labelled height; its `mutate` mode fails as it should). Plan positions are `MASTER_PLAN.md` section 1 and 2. Maps: `HIGHCROWN_AS_BUILT.png` (whole zone) and `HIGHCROWN_AS_BUILT_FLOORS.png` (B1, L1, L2, L3, L4), both made by `tests/export_highcrown_asbuilt.gd`.*

Status key: **built** = where the plan says (within 0.5 m, or only the plan's rounding); **moved** = built, at a documented different place; **not built** = absent.

## 1. Rooms

### Exterior (X)
| ID | Room (scene name) | Plan position | Built position | Status |
|---|---|---|---|---|
| X1 | Siege Lines (`TERRACES[0]`) | x -153..151, z 97..202 | x -153..151.2, z 97.2..202.5 | built |
| X2 | Outer Approach, drawbridge (`DRAWBRIDGE`) | x +-7, z 86.9..110 | (0, 99) to (0, 86.9), w 7 | built |
| X3 | East Cliff Path (`LEDGES[0]`) + Gorge Tower landing | x 136..146, z 9..99; landing (142, 12, 26) | the ledge passes (141.7, 12, 26), (141.8, 9..50); rail gap at the tower door | built |
| X4 | Gorge and Sluice (CulvertsA mouth) | x 150..170, z 40..55 | mouth (154.8, 0.6, 46.8) | built |
| X5 | Westfoot | x -150..-137, z -8..97 | QUIET x -150..-137.5, z -8..101 | built |
| X6 | Midden | x -133..-106, z -112..-8, y 8 | land x -150..-106, z -112..-8 (wider, west side) | built (wider) |
| X7 | Scarp Ledges (`LEDGES[1]`) | x -110..-107, z -79..-12, 8 to 24 | (-110, 8, -12) to (-107.4, 24, -79.2), drop on the west | built |
| X8 | North Ravine | x -222..-96, z -128..-104 | `RAVINE` x -250..-96, z -128..-104.6 | built (25 m wider to the west) |
| X9 / X10 | Westscar; north slope and Mire exit | as is | as is | built (existing) |

### L1, the Outer Bailey
| ID | Room | Plan | Built | Status |
|---|---|---|---|---|
| L1-1 | GreatGate | (0, 84.6) | (0, 84.6) | built |
| L1-2 | Gate Yard (`GateYardArena`) | x -17.1..17.1, z 54.9..83.7 | centre (0, 69.3), 34.2 x 28.8 | built |
| L1-3 | Drill Court | x -40..40, z -3..42 | the bailey terrace, guard posts at (+-11, 37) | built |
| L1-4 | Barracks | x -132.6..-120, z 22..58 | centre (-126.3, 40), 12.6 x 36 | built |
| L1-5 | Granary | x -132.6..-120, z 3..16 | centre (-126.3, 9.5), 12.6 x 13 | built |
| L1-6 | MessHall | x -96..-80, z 46..58 | centre (-88, 52), 16 x 12 | built |
| L1-7 | Armoury | x 81.9..94.5, z -1.8..12.6 | centre (88.2, 5.4), 12.6 x 14.4 | built |
| L1-8 | Stables | x 83.7..96.3, z 26.1..53.1 | centre (90, 39.6), 12.6 x 27 | built |
| L1-9 | Smithy | x 50.4..61.2, z 65.7..74.7 | centre (55.8, 70.2) | built |
| L1-10 | Kennels | x 99..109, z 66..74 | centre (104, 70) | built |
| L1-11 | Outer wall walks (34) | ring x +-135, z 84.6 | `WALLS` 0..2 | built |
| L1-12 | Gorge Tower (hollow) | (135, 26), 129.5..140.5 | `HOLLOW_TOWERS` GorgeTower, spiral 12 to 34 | built |
| L1-13 | Armoury Tower (hollow) | (100.8, -5.4), spiral 12 to 24 | `HOLLOW_TOWERS` ArmouryTower; ward door at z -8.6 (plan -9.1) | built (door 0.5 m moved) |
| L1-14 | Rule Wall walk (44) | z -5.4 | `WALLS[3]` | built |

### L2, the Inner Castle
| ID | Room | Plan | Built | Status |
|---|---|---|---|---|
| L2-1 | Inner ward | x +-100.8, z -102.6..-5.4 | `TERRACES[4]` | built |
| L2-2 | GreatHall | x -13.5..13.5, z -67.5..-26.1 | centre (0, -46.8), 27 x 41.4; galleries, grand stair, upper door | built |
| L2-3 | Chapel | x -66.6..-52.2, z -57.6..-28.8 | centre (-59.4, -43.2), 14.4 x 28.8 | built |
| L2-4 | NobleWing | x 53.1..69.3, z -60.3..-29.7 | centre (61.2, -45), 16.2 x 30.6; flat roof 36.4, secret east door | built |
| L2-5 | GuardQuarters | x -67.5..-47.7, z -90.9..-78.3 | centre (-57.6, -84.6), 19.8 x 12.6 | built |
| L2-6 | Commandery | x 27..39, z -26..-16 | centre (33, -21), 12 x 10; roof 31.4, hatch (35.5, -18.5), west door | built |
| L2-7 | Archive | x -39..-27, z -76..-60 | centre (-33, -68), 12 x 16, walls 12, upper floor 30 | built |
| L2-8 | Keep Guardroom (K1) | x -11.2..11.2, z -95.7..-73.3 | `KEEP` (0, -84.5), 25.2 square, wall 1.4 | built |
| L2-9 | Herald's Strongroom | x 71..78, z -61..-53 | NobleTower shell centre (74.6, -57), floor 24 | built |
| L2-10 | Keep forecourt | x -13.5..13.5, z -71.9..-67.5 | same | built |

### L3 and L4
| ID | Room | Plan | Built | Status |
|---|---|---|---|---|
| L3-1 | Great Hall galleries | W z -67..-46.8, N, E z -67..-30 | W z -67..-43.2 (3 m longer to the south), N and E as planned, at 35 | built (west gallery longer) |
| L3-2 | Forebuilding Bridge | z -72..-67.4 at 35 | (0, 35, -67.4) to (0, 35, -72), w 3 | built |
| L3-3 | Knights' Quarters (K2) | keep, 35 | `KEEP_FLOORS` 35 | built |
| L3-4 | Command Chambers + Keep Shrine (K3) | keep, 46; shrine (3, -86) | floor 46; KeepShrine (3, 46, -86) | built |
| L3-5 | Keep North Bridge | z -100.6..-97.2 at 46 | same, w 2.4 | built |
| L3-6 | Noble Wing upper floor | 30 | `upper` extra | built |
| L3-7 | Upper Archive + Censor's Cabinet | 30; cabinet z -75.5..-72 | upper_y 30, partition z -72, CensorSecretWall (-33, 30, -72) | built |
| L3-8 | Commandery roof | 31.4 | `flatroof`, hatch, stair C38 4.6 m south of the plan (foot (40.8, 24, -10.4)) | built (stair moved) |
| L3-9 | Noble Wing roof | 36.4 | `flatroof`; C41 bridge far end (52.8, 36.4, -31.5) not (54, -31) | built (bridge end moved) |
| L3-10 | Noble Tower | 69.6..79.6, z -62..-52 | `TOWERS[16]` (74.6, -57), half 5 | built |
| L3-11 | Sky Bridge | (79.6, 46, -55) to (95.3, 46, -54) | same | built |
| L3-12 / 13 | Inner wall rings South / North | 44 / 46 | `WALLS` 4..6, East Walk Gate and North Walk Gate split them | built |
| L3-14 | Scarp Tower (hollow) | (-100.8, -79.2), spiral 24 to 46 | `HOLLOW_TOWERS` ScarpTower | built |
| L4-1 | Throne Hall (K4) | floor 57, 18 m high | `KEEP_FLOORS` 57; T1 ThroneGuard pack, no boss, no fog (D-005) | built (climax T1; the owner's T1/T2/T3 choice still open) |
| L4-2 | Spire Stair | keep SW turret, 57 to 78 | `KEEP_TURRET`, centre (-12.6, -71.9) | built |
| L4-3 | Spire Walk | 78; spire -4.5..4.5 | `KEEP_SIZE.y` 54 -> 78 | built |

### B1
| ID | Room | Plan | Built | Status |
|---|---|---|---|---|
| B1-1 | CulvertsA | x 114.5..154.8, z 46.8 | same | built |
| B1-2 | CulvertChamber | x 101.7..114.3, z 39.6..50.4 | same; north door x 104 | built |
| B1-3 | CulvertsB + Stables Grate | x 96..101.5; grate (99, -1, 41.4) | tunnel x 96.03..101.52; **StablesGrate at (95.85, -1, 41.4)**, in the shaft's doorway | moved (grate 3 m west) |
| B1-4 | StablesShaft | x 91.4..95.9 | centre (93.6, 41.4), 4.5 | built |
| B1-5 | CulvertsC | x 102.3..105.7, z 22..39.6, then west to 88 | (104, 39.42) to (104, 22) to (88.18, 22) | built |
| B1-6 | Cistern | x 72..88, z 15..29 | centre (80, 22), 16 x 14; water -0.4 | built |
| B1-7 | Undercroft Stair | x 78.3..81.7, z -12..15, then west to 61 | `Undercroft` (80, -1, 14.8) to (61.2, -6, -12) | built |
| B1-8 | Gaol | x 43..61, z -18..-6 | centre (52, -12), 18 x 12; CellBlockGate (42.4, -6, -12) | built |
| B1-9 | GaolersRoom | x 48..56, z -26..-20 | centre (52, -23), 8 x 6; lever (55.75, -6, -24) | built |
| B1-10 | Gaol Passage | x 28.3..43, z -20.7..-10.3 | `GaolPassage` (42.8, -12) to (30, -12) to (30, -20.5) | built |
| B1-11 | ExperimentHall | x 12.6..34.2, z -47.7..-20.7 | same; south door x 30 | built |
| B1-12 / 13 / 14 | DepthsMid, Vault, DepthsWest | as is | as is | built (existing) |
| B1-15 | Ossuary + Cut | x -48..-38, z -40..-32 | centre (-43, -36), 10 x 8; secret wall (-43, -6, -29.3) | built |
| B1-16 | CryptHall | x -75.6..-61.2, z -40.5..-13.5 | same; MiddenGrate (-76.2, -6, -27) | built |
| B1-17 | Midden Drain | x -118..-75.6, z -27, 8 to -6 | `MiddenDrain` (-118, 8, -27) to (-75.8, -6, -27) | built |
| B1-18 | CryptStair | as is | as is | built (existing) |
| B1-19 | DepthsSouth (Processional) | x -1.7..25.1, z -59.6..-47.9 | `DepthsSouth` (23.4, -47.9) to (0, -59.6) | built |
| B1-20 | **RitualChamber** | x 6..16, z -64..-56 | **centre (20.8, -60.9), x 16.8..24.8, z -64.9..-56.9** (its south wall is the Processional's north wall; the plan's place overlaps the Reliquary) | moved |
| B1-21 | Reliquary | x -14.4..14.4, z -86.4..-59.4 | same | built |
| B1-22 | ReliquaryStair | 0..18, top (18, 24, -84.5) | `ReliquaryStair` ends (18, 24, -84.5) | built |

Counts (rows above): **69 rows; 67 built where planned (some with small noted tweaks: wider Midden and Ravine, west gallery 3 m longer, C38 stair 4.6 m south, C41 bridge end, Armoury Tower door 0.5 m), 2 moved (RitualChamber, Stables Grate), 0 not built.**

## 2. Other things the plan fixed in place (shrines, chests, gates, packs)
- **Shrines (7):** all built. MiddenShrine is at (-126, -14), plan (-124, -16): moved 2.8 m.
- **Chests (9 new):** built. Moved: Crown Chest (2.6, 78.05, -76), plan x 0 (2.6 m); Herald's Coffer (74.6, 24.05, -55), plan z -57 (2 m); Ossuary Reliquary (-40.6, -5.95, -37), plan x -43 (2.4 m); Gorge Tower Chest (135, 34.05, 29), plan z 23 (6 m). Others as planned.
- **Gates and secret walls (C16-C67):** all built as `GATE_DOORS` / `SECRET_WALLS`, same coordinates except the ArmouryTowerDoor (95.8, 24, -8.6; plan 95.3, -9.1), StablesGrate (95.85; plan 99.0), MiddenGrate (-76.2; plan -75.6), CellBlockGate (42.4; plan 43).
- **Packs (section 6):** all built except those the plan itself dropped (GreatHallMuster, GalleryBows, D-005); ThroneHall is the T1 ThroneGuard. SkyBridgeBow stands at (97, 46, -50), plan (100.8, -54); ScarpTower pack at (-97.4, -79.2), plan (-100.8).
- **D-005 locks:** GreatHallStairGate, GreatHallUpperDoor, GreatHallBackDoor (all on `hc_aldous_killed`) built.

## 3. PROPOSED-later items still not built (section 12, as the plan left them)
P1 Censor's Lift. P2 Gatehouse interior. P3 South curtain guard-tower interiors. P4 Granary-to-Barracks cellar passage. P5 Westscar lookout. P6 Captain's Stair (keep NE turret). P7 Mess Hall and Smithy upper floors. P8 Throne approach balconies. Also not built, by owner decision D-005: the Throne fog (`THRONE_FOG` is kept in the layout, unused) and any Throne Hall boss; the owner's T1 / T2 / T3 choice remains open.

## Keep look overhaul (2026-12-02/03)
Look only. No layout, door, lock, spawn, chest, shrine or flag moved. Plan: `docs/highcrown/keep_overhaul/TREATMENT.md`; QA: `QA_FINAL.md` in that folder.
- **Shell** (`castle_works.gd` `_keep`, `_keep_turret` and the "outside" block):
  - Keep-only materials from `assets/castle/keep/`. The keep's inner stairs and their parapets use `keep_stair`.
  - Window reveals are drawn only, so the walls keep their old collision. The plinth is drawn only.
  - The roof west parapet collider (x -12, y 79, z -78..-90) is now drawn.
  - Door fixtures are listed in `CastleWorks.keep_fixtures`, which is saved with the bake.
  - Keep indoor factor: K1-K3 0.9, turret 1.0.
- **Dressing** (`castle_dressing.gd` keep functions, `_k_*` helpers, and the "interiors" and "light" blocks):
  - New collision follows each piece's drawn shape and keeps the KEEP_LANES walk lines clear.
  - Throne Hall floor: no collision blockers (D-005).
  - The K3 hearth is on the north wall, west of the door. The K4 great hearth is on the south wall, between the arcade arches.
- **Lights:**
  - Warm lights, all flickering: K1 12, K2 13, K3 14 (plus the shrine), K4 21, roof 7, outside 10.
  - 16 window spotlights.
  - Shadows: 5 lights cast them (the hearths of K2, K3 and K4, and the two K4 dais braziers), and ShadowBudget allows the nearest 3.
