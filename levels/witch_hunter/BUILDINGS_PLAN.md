# Witch-Hunter Zone: buildings plan (for the architecture artists)

World designer, 2026-12-09. A layout spec: what each building is, why it stands there, and exactly
where it goes. Nothing here is built yet, and nothing here is canon. The place names come from the
owner's planning map. They are not in `WORLD_BIBLE.md` yet. Every building story below is
`idea, not decided yet`.

Owner's request: "start building out the buildings, they should be high detail and unique and fit
into the designated areas well". Look: `ART_DIRECTION.md` (cool violet night; warm light only from
small lanterns, candles and hearths; silhouettes first; chunky pixel textures).

## 0. How to read this

- **Map metres:** x runs east, y runs north, 0 to 360. Ground heights come from
  `source/witch_hunter_height_m.f32`.
- **Centre** is the middle of the footprint rectangle.
- **Yaw** is in degrees clockwise on the map. At 0 the building's front faces south (-y), at 90 west,
  180 north and 270 east. "Front" means the door side or the main face.
- **W x D:** W is the building's local width (across its front) and D is its depth (front to back),
  in metres. These are wall-to-wall footprints. Eaves, jetties and buttresses may overhang them by
  up to about 0.6 m.
- **Scale 1.3x real.** Doors are about 2.6-2.9 m tall and storeys about 3.6-4 m. The player is about
  1.8 m tall.
- **Architecture:** 12th-13th c. English. Timber frame (cruck, square-panel, close studding, jetties),
  rubble walls with dressed-stone quoins and openings, and Early Gothic detail: lancets, pointed
  arches, plate tracery, simple geometric tracery on the grandest windows. There is no brick, and no
  Tudor or Wealden detail.
- **Checks:** every footprint below was checked by script (`wh.py` in the session scratchpad)
  against the height map, every road point and every dressing piece in the `plan_*.txt` lists, plus
  the fence and wall runs in `dressing_layout.gd` LINES.
  - Roads: main road half-width 2.2 m, buildings at least 1.5 m off the edge. Paths and trails
    half-width 1.1 m, buildings at least 1 m off the edge.
  - "clr" in this doc means the gap from the building edge to the road edge.
  - "Ground" is the lowest to highest ground under the footprint.
  - Where a road is meant to end at a door or run through a gate, this doc says so.
- **"Remove":** the dressing pieces (id, x, y) that stand inside a footprint. Delete them from
  `dressing_layout.gd`, or move them where this doc says. If a piece belongs to a SET, the set
  name is in brackets.
- **Warm lights:** use one or two real OmniLights per building, colour #FF9A3C, short range (6-10 m)
  and soft flicker. Everything else is emissive window glow only.

---

## 1. Hunter's Ridge (pad 82,328, ground 43.7)

Trails 13 and 14 both end at (82, 320) at the south foot of the pad. The scaffold, ladder and
woodpiles at x 63-70 (west) look like a builders' yard. Leave them: they fit a tower being repaired.

| ID | Building | Centre x, y | Yaw | W x D | Height | Roof | Door / faces | Remove |
|---|---|---|---|---|---|---|---|---|
| R1 | Watchtower | 84.5, 331.0 | 0 | 8 x 8 | stone shaft 16.5 m; timber hoarding 16.5-19.5 m; stair turret cap 22 m; banner pole to 25 m | flat lead fighting deck; shingled pent roof on the hoarding; conical slate cap on the stair turret | first-floor door at +4.0 m on the south face, reached by an external timber stair along the south wall (rising west to east); faces the yard and the trail end | none |
| R2 | Barmkin (walled yard) | outline 82.5, 329.0 | 0 | 18 x 13 outer | wall 3.5 m, 1 m thick, crenellated breastwork | none | gate gap 3.5 m wide in the south wall at x 82, y 322.5, facing the trail end (82, 320), 2.5 m away | none |
| R3 | Guard bothy | 77.0, 328.5 | 270 (faces east) | 6 x 4 | 1 storey, eaves 3.2 m, ridge 5.5 m | lean-to against the inside of the west barmkin wall; turf over planks | door in the east face, opening into the yard | none |

- **Story (`idea, not decided yet`):** the hunters' look-out over the whole valley. Its signal
  fire answers the Abbey and the settlement.
- **R1 detail:** battered (sloped) plinth 1.2 m high. Rubble walls with dressed quoins. Arrow slits
  on each face. Two-light lancet windows on the third storey. Timber hoarding (a covered wooden
  gallery on projecting beams) runs round the top, with drop-holes. A square stair turret on the NE
  corner rises above the deck.
- **R1 top:** an iron signal-brazier cage on a stone hearth in the middle of the deck. The banner
  pole is on the turret.
- **R2 detail:** a plain stone yard wall. The gate has a timber lintel and a pair of plank doors.
  Keep the inside clear for a fight.
- **Clearance:** trails 5.9 m from R1. The barmkin's south wall is 1.4 m from the trail edge, and
  the trail ends at its gate. Ground 43.7-43.9 (flat).
- **Warm lights:**
  - Signal brazier on the deck (the zone's highest warm point; keep it modest, flickering, one light).
  - Lantern on a bracket by the barmkin gate.

## 2. Ridge Camp (pad 55,280, ground 29.5)

Path 5 ends at (55, 280) from the south. Trail 14 leaves from there eastward. Trail 13 runs
east-west along y 292 just north of the camp. The ground is flat at 29.5 from x 40 to 62 and from
y 270 to 286, and rises behind (north of) y 287. All tents and fires stay.

| ID | Building | Centre x, y | Yaw | W x D | Height | Roof | Door / faces | Remove |
|---|---|---|---|---|---|---|---|---|
| C1 | Hunters' longhouse | 48.5, 285.6 | 0 | 13 x 6.5 | 1 storey + loft; eaves 3.0 m, ridge 8 m | steep thatched roof, hipped at both ends, smoke hole at the ridge | door in the middle of the south face at (48.5, 282.4), facing the camp hub (55, 280) | none |
| C2 | Lean-to stable | 63.0, 287.0 | 0 | 8 x 4.5 | open front 3.0 m, back 2.2 m | single-pitch shingle roof sloping north | open south front; 3 stalls with hay racks | none |
| C3 | Watch platform | 34.5, 271.0 | 0 | 3.6 x 3.6 | deck at +5.5 m, waist rail, small pent roof to +8 m | plank pent roof | ladder on the north side, inside the camp | none |
| C4 | Palisade (log, 3 m, sharpened tops) | runs below | - | - | 3 m | - | 2 gates | none |

- **Story (`idea, not decided yet`):** the hunters' forward camp. The longhouse is the only roof
  over their heads: trophies on the walls, a long hearth down the middle.
- **C1 detail:** low cruck frame with wattle-and-daub walls and a stone footing. Antlers and skulls
  hang over the door. The back (north) wall is cut into the slope: ground under the NW corner is
  2.9 m higher (29.5 to 32.4), so build a dry-stone terrace plinth along the north and west sides.
- **C2:** rough poles. Its back is 1.0 m from trail 14's edge (OK).
- **C3:** four tall posts with cross-bracing. It stands on the higher west corner (ground 30.3-31.9)
  and looks south-west over the valley and the Mire. Tent pieces at (36.5-39.6, 268-275) are 1+ m
  away.
- **C4 palisade runs** (map points; checked against the roads, smallest gap in brackets):
  - NW: (32.5, 287) → (42.0, 288.9), joining the existing west barricade to the longhouse's west
    gable [1.7 m].
  - Middle: (55.0, 288.9) → (59.0, 289.25), between the longhouse and the stable [3.4 m].
  - NE: (67.0, 289.25) → (69.5, 287.0), then an **east gate** 6 m wide over trail 14 [2.5 m].
  - E: (73.5, 282) → (78.5, 279) → (79.5, 276) (the existing road_barrier) → (77, 271.5) →
    (76.5, 270.5), meeting the existing spike barricade [1.4 m].
  - South gate: (51.8, 267.4) → (56.5, 267.8); **south gate gap 5.5 m over path 5**; then
    (62.0, 268.4) → (68.0, 269.0) [1.5 / 1.8 m]. The posts follow the ground, which drops to about
    25 at the path gully.
- **Keep open:** the hub at (55, 280); both gates; the lane between the longhouse and the fire ring
  at (43.5, 275).
- **Warm lights:**
  - Hearth glow through the longhouse door.
  - Lantern on the east gate post.

## 3. Blackthorn Abbey (pad 215,272, ground 28.0): the centrepiece

**Layout logic.** The church runs east-west like an English abbey: west door, altar at the east.

- **Path 6** ends at (184, 272), so the west front and its great door face it.
- **Road 3** ends at (224, 255) inside the existing gate piers and fences. The precinct
  **gatehouse** stands on that spot, and the road ends in its passage.
- **The cloister is on the north side** of the nave (as at some real English houses). The existing
  column line at y 294.5 (x 204-220) and the fallen columns at (196.5, 293) become its north arcade.
- **Path 7** starts at (230, 285) beside the sacristy door north of the choir.
- **East end:** the monks' graveyard (graves, iron fence at x 237.5, iron gate at 237.6, 268.7)
  stays. The east end stops at x 235, leaving a 2.5 m walk round to that gate.

| ID | Part | Centre x, y | Yaw | W x D | Height | Roof | Door / faces | Remove / move |
|---|---|---|---|---|---|---|---|---|
| A1 | Precinct gatehouse | 225.5, 255.0 | 0 (faces south) | 13 x 6 (passage 7 m clear, x 222-229) | 2 storeys + parapet: 10 m; front corner turrets 12.5 m | lead flat behind crenellations | road 3 runs into the passage and ends there; inner arch opens north onto a 4 m court before the south transept door | move brazier (219, 257) to about (217.3, 257) |
| A2 | Nave (main vessel) + west front | 202.75, 273.0 | 90 (faces west) | 10 x 32.5 (x 186.5-219) | aisle-height walls 7.5 m; clerestory 17 m; ridge 23 m; west gable 24 m with corner pinnacles to 27 m | steep 55° roof; west 3 bays fallen (bare rafters, open sky); east bays roofed | great west door at (186.5, 273), facing path 6's end (184, 272), 2.5 m away; north door into the cloister at x 214 | remove column_broken (189.1, 278.3) [ruin_arch] |
| A3 | South aisle | 205.0, 265.75 | 0 | 28 x 4.5 (x 191-219) | outer wall 7.5 m, mostly roofless | lean-to roof, almost all gone | small south door at x 205 | none |
| A4 | Crossing + bell tower | 223.5, 273.0 | 0 | 9 x 10 | tower to 27 m (belfry stage 20-27 m); broken stone spire to about 38 m | spire snapped off, jagged top | open to nave, transepts and choir | none |
| A5 | South transept | 223.5, 265.0 | 0 (faces south) | 9 x 6 | gable 19 m | roof half fallen | south door (223.5, 262) facing the gatehouse court | none |
| A6 | North transept | 223.5, 281.0 | 180 | 9 x 6 | gable 19 m | roofed | north side joins the east range; night stair inside | none |
| A7 | Presbytery / choir | 231.5, 273.0 | 270 (east window faces east) | 10 x 7 (x 228-235) | walls 15 m, east gable 21 m | roofed, ridge sagging | no door; great east window over the graveyard | none |
| A8 | Sacristy | 231.0, 280.25 | 180 (faces north) | 6 x 4.5 | 1 storey, 6 m | stone-slab lean-to | north door (231, 282.5): **path 7 starts 2.5 m away** | none |
| A9 | Cloister (outline) | 207.0, 286.75 | 0 | 24 x 17.5 (x 195-219, y 278-295.5) | arcade walks 4.5 m, mostly fallen | lean-to walk roofs gone | entered from the nave's north door | keep all the columns here; they are the arcade |
| A10 | East range (chapter house below, dormitory ruin above) | 223.0, 288.25 | 0 | 8 x 8.5 (y 284-292.5) | 2 storeys, roofless, 9 m | none (open) | west door onto the cloister walk | none; wall_stub (225.5, 294) is its broken north end |

- **Story (`idea, not decided yet`):** a great abbey abandoned after something it kept
  underground was disturbed. The witch hunters now hold its gate. This is a hook only.
- **A2 nave, south wall:** eight bays of tall paired lancets under a pointed relieving arch, and
  three-light plate-tracery windows in the clerestory.
- **A2 west front:**
  - A deep, many-ordered pointed portal with shafts and dog-tooth moulding.
  - Over the portal, a great window of three stepped lancets with a quatrefoil above (some tracery
    broken).
  - Big clasping buttresses with gabled tops and pinnacles. Blind arcading at the bottom.
- **Flying buttresses on the south side only** (the cloister leans on the north side): seven flyers
  leap from the aisle buttresses at x ≈ 193, 197, 201, 205, 209, 213, 217 to the clerestory. Two of
  them have fallen; their pieces lie in the south aisle.
- **A4 tower:** paired louvred lancets on each face of the belfry stage, a corbel table, and
  pinnacles at the corners. The jagged spire is the zone's tallest silhouette against the violet
  sky, so it must read from Hunter's Ridge and from the settlement.
- **A7 east window:** a large geometric-tracery window. A few panes still hold dark glass. Most of
  the light inside comes from the candles below it.
- **A1 gatehouse:**
  - The existing iron fences end at its front corners. Trim the west fence's last metre where it
    touches the corner.
  - The existing gate piers stand about 1 m in front and stay.
  - The gate passage has a pointed arch at each end and a rib vault, with a statue niche above
    the outer arch.
- **A9 cloister:** existing columns (204-220, 294.5) with the column_fall set at (196.5, 293), plus
  the mourner statue (200.5, 290.5) in the garth. Keep them all. Build low walls and the arcade
  stubs to match.
- **Clearance:**
  - Path 6 is 1.4 m from the nave's NW corner, and it ends at the west door.
  - Path 7 is 1.1 m from the north transept and 1.4 m from the sacristy.
  - Road 3's rounded end cap reaches about 0.3 m under the west pier inside the gate passage. Trim
    the cobble end there or let it run under. The passage is 7 m clear for a 4.4 m road.
  - Ground under the gatehouse is 26.5-28.0 (the road climbs through it), so give it a stepped
    plinth. Everything else is flat at 27.8-28.1.
- **Keep open:**
  - The west forecourt (x 182-187).
  - The court between the gatehouse and the south transept (y 258-262).
  - The 2.5 m walk east of the presbytery to the graveyard gate (237.6, 268.7).
  - The cloister's north edge (y 295.5), where the ground drops away.
- **Warm lights:**
  - Candle cluster at the high altar under the east window (A7): glow through the tracery.
  - Lantern in the gate passage (A1).
  - Optional: a candle in one nave niche.

## 4. Cemetery Hill (pad 170,220, ground 21.0)

The graves form a ring: west rows at x 158-162, east rows at x 178-183, and the south row with a
crypt at y 211-214. The iron fence ring has its gap at x 169.2-171.8, y 233.35. The iron gate and
its pillars stand 2 m north of it, at y 235. Road 9 passes to the north at y about 243.

| ID | Building | Centre x, y | Yaw | W x D | Height | Roof | Door / faces | Remove |
|---|---|---|---|---|---|---|---|---|
| K1 | Cemetery chapel (west tower and spire inside the footprint at x 164-168.5) | 170.5, 219.0 | 180 (main face north, toward the gate) | 13 x 7 (x 164-177, y 215.5-222.5) | nave walls 6.5 m, ridge 11 m; tower 12 m + stone broach spire to 21 m | steep stone-slate roof; octagonal broach spire | north porch (K2) | none |
| K2 | North porch | 171.0, 223.75 | 180 | 3.5 x 2.5 | 4.5 m gable | stone slab | pointed doorway at (171, 225), in line with the gate | none |
| K3 | Lychgate (timber frame over the existing iron gate) | 171.0, 235.2 | 180 (faces road 9) | posts 8.8 x 2.2; roof 9.6 x 3.0 | posts 2.9 m, ridge 5.2 m | steep oak-shingle gable roof | the existing iron gate and pillars stay under the roof | none (the posts stand outside the pillars at x 166.6 and 175.4) |

- **Story (`idea, not decided yet`):** the chapel of rest where the settlement's dead (and the
  hunters' victims?) are blessed before burial. A candle is always kept burning.
- **K1 detail:**
  - Coursed rubble with ashlar quoins. Three single lancets on each long side.
  - East gable: a stepped three-lancet window with **stained-glass glow** (deep red, violet and
    amber panes, lit from inside).
  - Sanctus bell-cote on the east gable. The west tower has slit windows and paired belfry
    lancets.
- **K2/K3:** porch with stone benches inside. The lychgate is oak with curved braces and a coffin
  bench along one side.
- **Path:** the three grave slabs on the axis, at (171.2, 225.8), (170.8, 228.6) and (171.0, 231.5),
  lie exactly on the gate-to-porch line. Keep them as ledger stones set into a flagstone walk from
  the porch (y 225) to the fence gap (y 233.35).
- **Clearance:** road 9 is 4.0 m from the lychgate. The fence ring is 0.5 m south of the lychgate
  posts. Ground 20.3-21.0.
- **Warm lights:**
  - Candles inside the chapel (they light the stained glass). This is the one strong window glow on
    the hill.
  - Lantern hanging under the lychgate roof.

## 5. Witch-Hunter Settlement (pads 112,188 at 13.5 and 105,163 at 10.5)

**Layout logic.** The village has two terraces. A 3 m bank between them runs along y 176-182.

- **The junction (105, 175)** is the village centre. Road 1 arrives from the south, road 3 leaves
  south-east to the market and then east, and paths 2 and 5 leave west.
- **Coming in from the south:** you pass the checkpoint banners (y 139-144) and the paddock on your
  left, then the inn on your left, the smithy and the market street on your right, and ahead the
  junction, the notice board and the ramp up to the well.
- **The upper terrace** is the "square": the well (113.5, 181) at its foot, the pyre (93, 188.5) on
  its west side, and the Hunters' Hall on its north side, looking down over it all.
- **No two houses are alike**: footprint, height, roof, jetty and materials all change (see the
  Materials column).

| ID | Building | Centre x, y | Yaw | W x D | Storeys / ridge | Roof | Materials / jetty | Door / faces | Remove / move |
|---|---|---|---|---|---|---|---|---|---|
| T1 | **Inn** (`idea, not decided yet`: name such as "The Tallow Candle") | 97.0, 157.5 | 270 (faces east) | 12 x 10 | 2 + attic; ridge 13 m | H-plan: central hall roof plus two gabled cross-wings toward the road; red-brown clay tile; louvre | close studding; upper floor jettied 0.6 m over the front | front door (102, 157.5) facing road 1 (clr 2.7); hanging sign on an iron bracket at the north wing | none |
| T2 | House H2, gable-fronted town house | 94.0, 169.9 | 180 (faces north) | 6 x 8.5 | 2.5; ridge 12.5 m | steep stone-slate, gable to the street | double jetty (both upper floors), dark oak close studding, ochre daub | door (94, 174.2) facing path 2 (clr 1.3) | none |
| T3 | House H1, cruck cottage | 85.75, 170.5 | 180 (faces north) | 7 x 6 | 1.5; eaves 3 m, ridge 7.5 m | thick thatch, fully hipped, low eaves | cruck blades showing in the gable; limewashed wattle-and-daub; no jetty | door (85.75, 173.5) facing path 2 (clr 3.1) | none |
| T4 | Granary | 82.0, 159.0 | 0 (faces south) | 6.5 x 5 | 1 + loft, on 9 staddle stones 0.9 m high; ridge 7 m | thatch, half-hipped | weatherboarded; loose timber steps | door (82, 156.5) facing the woodyard (81, 149) | none |
| T5 | House H3, junction corner house | 116.35, 171.7 | 52 (faces south-west) | 8 x 6.5 | 2; ridge 11 m | hipped clay tile | rubble-stone ground floor; timber upper floor jettied on two sides with a carved corner post | door (113.8, 169.7) facing road 3 / the junction (clr 1.6) | none |
| T6 | House H5, shop house | 126.5, 168.75 | 0 (faces south) | 7 x 7.5 | 1.5; ridge 8.5 m | oak shingles, catslide at the back | square-panel frame with big curved braces; drop-down shutter counters | door (126.5, 165) facing the stalls and road 3 (clr 6.2) | none |
| T7 | House H6, first-floor hall house | 135.0, 169.0 | 0 (faces south) | 7 x 8 | 2; ridge 11.5 m | stone slate, ridge parallel to the street | stone undercroft; timber-framed upper floor; external stone stair to an upper door | upper door at the top of the stair on the south face; undercroft door below | none |
| T8 | **Smithy** | 129.25, 145.6 | 180 (faces north) | 8.5 x 8 | 1 + loft; ridge 8 m; chimney stack 10.5 m | stone slate; timber pent roof over an open forge bay | coursed rubble; big stone forge chimney; anvil, quench trough and tyre-plate outside | open forge bay facing road 3 (clr 1.8) | none |
| T9 | House H7, aisled hall house | 140.0, 147.25 | 180 (faces north) | 10 x 7.5 | 1 tall storey; eaves 2.6 m, ridge 10 m | huge half-hipped thatch with smoke gablets | low walls with heavy posts; no jetty | door (140, 151) facing road 3 (clr 2.0) | none (oak at 146.5, 151 stays 1.5 m east) |
| T10 | **Hunters' Hall** (hunters' seat and inquisitor's chapel) | 116.0, 195.25 | 0 (faces south) | 17 x 9.5 | 2; walls 9 m, ridge 16 m; bell-cote on the east gable to 19 m | steep lead-grey stone slate; crested ridge | ashlar ground floor; upper hall with tall paired lancets; the east bay is a chapel with a geometric-tracery window | porch with a pointed arch at (116, 190.5), looking down the square to the well and the junction | none |
| T11 | House H8, lodging house | 132.0, 186.75 | 90 (faces west) | 9 x 7.5 | 2 + attic; ridge 13.5 m | clay tile with a gabled dormer | jettied front; diagonal (St Andrew's cross) bracing; dark-tarred timber, pale daub | door (128.25, 186.75) facing the square | none |
| T12 | House H9, byre-house | 100.25, 196.5 | 0 (faces south) | 9.5 x 6 | 1; eaves 2.4 m, ridge 6.5 m | turf over thatch, long and low | dry-stone lower walls; people at one end, a cow byre at the other (byre door with a dung channel) | door (100.25, 193.5) facing the pyre square | move handcart (101, 197.5) to about (93, 197) |

- **Story (`idea, not decided yet`):** a frontier village that grew round a hunters' chapter
  house. The pyre in the square, the notice board at the junction and the checkpoint at the south
  road show who rules it.
- **Open question for the owner:** are the witch hunters White Knights? The Inquisitor is a White
  Knights enemy in `CASTLE_SWAMP_PLAN.md`, so an "inquisitor's chapel" points that way. If yes, the
  hall's banners use the ivory and dark-red cross-pattée identity. If no, they need their own
  emblem.
- **T10 detail:** an iron cage hangs from a gallows bracket beside the porch. A stone bench runs
  along the front. The hall must be the tallest roof in the village, so it reads as
  "the authority".
- **Slopes:**
  - Inn: 10.1-10.5.
  - T5: 10.5-11.6, because its back corner touches the terrace bank. Give it a stepped stone
    footing.
  - T7: 10.4-11.2. T9: 10.7-11.4.
  - Upper terrace houses: 13.4-13.6.
- **Gaps:**
  - Inn to T2: 1.65 m (an alley).
  - T3 to T2: 1.75 m (a ginnel into the back yard).
  - T6 to T7: 1.5 m.
  - T7 to the east fence: 1 m.
  - T12 to the hall: 2.5 m.
- **Keep open:**
  - All road corridors.
  - **The ramp from the junction up to the well** (x 104-116, y 175-184).
  - The 3.5 m lane behind the market stalls (y 161-165, x 122-140).
  - The inn's back yard and the granary yard (x 75-91, y 151-166), reached from path 2 by the
    ginnel and from the west.
  - The pyre and its torches and banners (x 88-98, y 185-192).
  - The well, trough and bench (x 109-117, y 180-183).
  - The notice board and warning sign at the junction (99-101, 169-171).
- **Warm lights (at most about 8 in the village):**
  - Inn: lantern under the sign, and the hall window glow.
  - Smithy: forge hearth (orange; the strongest warm point in the village).
  - Hunters' Hall: chapel window candles, and a lantern at the porch.
  - T11: one window.
  - T6: one shop lantern.
  - The other houses: one dim window each, emissive only.

## 6. Old Keep Ruins (pad 310,320, ground 34.0)

Paths 7 and 8 both end at (310, 320) from the south-west, so that is the bailey entrance. Existing
curtain-wall stubs stand at (303.5, 332), (320, 333) and (326.5, 321.5). Join them up.

| ID | Building | Centre x, y | Yaw | W x D | Height | Roof | Door / faces | Remove / move |
|---|---|---|---|---|---|---|---|---|
| O1 | Round keep (broken) | 319.0, 325.0 | 61 (breach door faces south-west) | round, 14 m outer diameter, walls 3 m thick | tallest side (NE) 22 m with a corbelled parapet stub; broken down to 6-8 m on the SW; battered plinth 2 m | none: open to the sky; one floor of joist sockets; a spiral stair in the wall thickness | ground-level breach and doorway at (312.9, 321.6), facing the path end (310, 320) | none |
| O2 | Collapsed gatehouse | 303.3, 314.9 | 54 (faces south-west, down the paths) | 11 x 7 (passage 5 m clear; halves centred at (300.95, 318.14) and (305.65, 311.66), each 3 x 7) | west half-tower stands to 11 m; east half fallen to a 3 m rubble stump; arch gone | none | paths 7 and 8 run through the passage (clr 1.1-1.5 to the halves) | move brazier (301.5, 317) to about (297.5, 314.5); remove bones (304, 313), which lie on the path |
| O3 | Curtain wall (ruined, 2-6 m, 2.2 m thick, gaps) | runs below | - | - | - | - | - | none |

- **Story (`idea, not decided yet`):** the older lords' keep, slighted long before the abbey fell.
  The witch hunters' path still ends here, as if they come to look at something.
- **O1 detail:** round donjon of coursed rubble with arrow loops. The broken face shows its
  thickness and the spiral stair. Big fallen masonry blocks lie at the foot of the SW. The
  existing wall-stub pieces at 7.2-8.3 m from the centre stay just outside the keep.
- **O3 curtain runs** (all on ground 33.9-34.1; smallest road gap in brackets):
  - W: from O2's west corner (299.5, 318.5) → (296.5, 323.5) → (296.0, 326.0) (the existing
    wall_ruin) → (298.5, 330.0) → (303.5, 332.0) (existing stub) [4.0 m].
  - N: (303.5, 332) → (311, 335) → (320, 333) (existing stub) [12.5 m].
  - E: (326.5, 321.5) (existing stub) → (326, 314) → (321, 309).
  - S: (321, 309) → (314, 306.5) → O2's east corner (308.5, 309.5) [6.2 m].
  - The column_fall set (315.5, 309.5) lies just inside the south run as fallen work. Leave it.
- **Keep open:** the gate passage; the bailey between the gate and the keep breach (the path end
  at 310, 320).
- **Warm lights:**
  - The moved brazier outside the gate.
  - One candle-lantern inside the keep breach.

## 7. Marshwatch Outpost (pad 35,100, ground 7.0)

Main road 0 ends at (35, 100) in the middle of the pad. Road 1 runs north from (50, 93) and path 2
from (54, 106). The spike barricade already rings the west and north sides (x 22-33, y 96-113.5).

The real mire does not reach the pad. The nearest wet ground, below the 1.25 m water level, is at
x 36-40, y 150-156, beside path 2, about 50 m north. So the stilt hut stands in the outpost, and a
separate landing goes at that wet spot.

| ID | Building | Centre x, y | Yaw | W x D | Height | Roof | Door / faces | Remove / move |
|---|---|---|---|---|---|---|---|---|
| M1 | Stilt watch hut | 29.0, 106.5 | 270 (faces east) | 6.5 x 5.2 | floor on 12 posts at +3.2 m; walls to +6.4 m; ridge +9 m; open look-out gallery on the north and west sides | steep reed thatch | ladder and door on the east face at (31.6, 106.5), facing the road end (35, 100) | none (barricade 0.5 m+ off the NW corner) |
| M2 | Storehouse | 27.0, 97.5 | 240 (faces north-east) | 7 x 5 | 1 storey on a 0.5 m stone sill; ridge 6 m | shingle | plank door (29.2, 98.8) facing the road end | none (weapon_rack at 28, 92.5 is now 2.5 m clear) |
| M3 | Mire landing (boardwalk + mooring post + punt) | 43.5, 153.0 | 90 | 1.6 wide x 11 long (x 38-49) | deck 0.6 m above the ground | none | its east end meets path 2's edge (it starts at the path); its west end is over water (ground 1.1) | none |

- **Story (`idea, not decided yet`):** the hunters' southern watch over the Mire road. The landing
  is where they pole out into the bog after their quarry.
- **M1 detail:** posts on stone pads, with diagonal braces. Wattle walls daubed with mud, a
  smoke-blackened gable, and a horn hanging on the gallery.
- **M2:** a low log-and-plank shed with barrels inside.
- **Clearance:** road 0 is 2.5 m from M1 and 3.5 m from M2. Ground 7.0 flat.
- **Warm lights:**
  - Lantern on M1's gallery (seen from the road).
  - Lantern on the landing's mooring post.

## 8. Forgotten Monastery (pad 295,95, ground 19.5)

Main road 4 climbs in from the WSW and ends at (295, 95). The monks' graveyard (x 318-324,
y 89-111, between ruined walls at y 85 and y 112) stays. The existing ruin pieces at
y 110-113 (284-310) become the cloister's north walk.

| ID | Building | Centre x, y | Yaw | W x D | Height | Roof | Door / faces | Remove / move |
|---|---|---|---|---|---|---|---|---|
| N1 | Bell tower | 288.0, 100.0 | 0 (faces south) | 5.5 x 5.5 | 20 m; belfry lancets at 15-19 m; top broken, one bell still hanging in a timber frame | none (open top) | door (288, 97.25) facing the road (clr 1.7) | none |
| N2 | Refectory (west gable standing) | 306.0, 89.0 | 90 (gable faces west) | 7 x 14 (x 299-313, y 85.5-92.5) | west gable standing to 13 m with a tall triple lancet; other walls 2-5 m | none | doorway in the west gable at (299, 89), facing the road end (295, 95) | none |
| N3 | Chapter house | 312.5, 99.0 | 90 (faces west, into the cloister) | 7 x 10 (x 309-316, y 94-104) | walls 7 m; part of a rib vault still standing over the east bay | none | triple-arched west entrance at (309, 99) | none |
| N4 | Cloister (outline) | 300.75, 105.0 | 0 | 16.5 x 12 (x 292.5-309, y 99-111) | arcade stubs 1-4 m | none | south walk entrance at about (296.5, 99), 1.8 m from the road end | none: the existing ruin_halfarch and column_fall pieces at y 109.6-114 stay as the north-east and north walk remains |

- **Story (`idea, not decided yet`):** a small daughter house of the Abbey. It emptied first.
  Only the bell is left, and some say it still rings.
- **N1 detail:** slender rubble tower with clasping buttresses. Pointed lancets climb a stair
  inside.
- **N2 west gable:** it greets the road at its end. Three graded lancets under a pointed relieving
  arch, ivy, and a broken bellcote at the apex.
- **N3:** grave slabs set in the floor. Stone benches run round the walls.
- **Clearance:** road 4 is 1.7 m from N1, 2.5 m from N2 and 1.8 m from N4. Ground 18.7-19.9.
- **Keep open:** the arrival court around the road end (x 291-299, y 93-99); the walk from the
  court east past the chapter house to the graveyard.
- **Warm lights:**
  - Candles in N3 (on the bench under the vault).
  - The existing brazier (284.2, 94.2) stays by the road.

## 9. Southern Exit (pad 180,12, ground 11.0)

Main road 0 enters from the map edge at (180, 0) and runs north. Main road 4 branches east at
(180, 12). The gatehouse sits south of that junction, so road 4 branches just inside it.

| ID | Building | Centre x, y | Yaw | W x D | Height | Roof | Door / faces | Remove |
|---|---|---|---|---|---|---|---|---|
| S1 | Gatehouse: two towers + gate block | towers at 174.25, 5.0 and 186.25, 5.0; gate block between them | 0 (faces south, outward) | each tower 5 x 8 (half-round front); **passage 7 m clear** (x 176.75-183.75, y 1-9) | towers 14 m crenellated; gate block 11 m with a portcullis chamber | conical slate caps on the towers; flat gate block roof behind crenellations | road 0 runs straight through (clr 1.1-1.3 to the towers, 7 m clear); doors into the towers face the passage | none |
| S2 | Curtain wall, west stub | 165.0, 4.5 | 0 | 13.5 x 2 (x 158.25-171.75) | 7 m with a wall-walk; west end broken down to rubble against the rising valley side | - | - | none |
| S3 | Curtain wall, east stub | 195.0, 4.5 | 0 | 12.5 x 2 (x 188.75-201.25) | 7 m, broken at the east end | - | - | none |

- **Story (`idea, not decided yet`):** the valley's south gate, where the hunters' land starts.
  Tolls and questions are taken here.
- **S1 detail:**
  - The portcullis is half-raised, a black iron grid with spikes. The outer arch is pointed with a
    machicolation slot above.
  - Arrow loops in the towers. Banners on both tower tops.
  - A timber hoard balcony over the inner arch.
- **Clearance:** road 4 is 2.2 m from the east tower. The walls are 6.2 m off road 0. Ground
  10.4-11.6 under the walls and 10.7-11.0 under the gate.
- **Keep open:** the full 7 m passage and the road 0/4 fork at (180, 12). The tussock at
  (198.8, 6.2) is 0.7 m north of the east wall (fine).
- **Warm lights:**
  - Lantern in the passage vault.
  - The existing fire baskets (190.6, 13) and (169.5, 18.5) stay inside the gate.

## 10. The Hollow (190,100): optional

Almost all water. The only dry, flat spot is a shelf on the north shore, at about x 189-201,
y 108.5-114, ground about 3.0.

| ID | Building | Centre x, y | Yaw | W x D | Height | Roof | Door / faces | Remove |
|---|---|---|---|---|---|---|---|---|
| W1 | Hermit's stilt hut with a jetty | 195.5, 111.0 | 0 (faces south, over the water) | 6 x 5 hut + jetty 1.5 x 4.5 from (195.5, 108.5) to (195.5, 104) | floor on short stilts at +1.2 m; ridge 6 m | shaggy reed thatch, crooked ridge | door on the south face, onto the jetty | none |

- **Story (`idea, not decided yet`):** someone lives alone in the Hollow and is not a witch. Or is.
  It could tie to the Mire Witch of `CASTLE_SWAMP_PLAN.md`, or stay unexplained.
- **Detail:** bundles of herbs, skulls of small animals, a coracle tied to the jetty.
- **Reaching it:** wade across from path 12 (x 164), or climb down the NE slope
  (x 205-212, y 112-120).
- **Clearance:** no road within 8 m. The water's edge is at y about 106.5. Ground 2.4-3.1.
- **Warm lights:** one candle in the window. A faint witch-green (#7CFFB0) glow from a jar is
  optional; it is the zone's rare accent.

---

## 11. Cross-zone notes

- **Silhouette ranking (tallest first):**
  1. Abbey spire, about 38 m above the pad (66 m map height).
  2. Hunter's Ridge tower, 22-25 m on a 44 m ridge (about 68 m).
  3. Old Keep, 22 m.
  4. Monastery bell tower, 20 m.
  5. Cemetery spire, 21 m.
  6. Hunters' Hall bell-cote, 19 m.

  Each should read on its own skyline from the settlement.
- **Mood:** small warm points only. No large lit windows except the cemetery chapel's stained glass
  and the Abbey's east window candles.
- **Texture:** chunky pixel textures. Stone is cool grey-blue; timber is near-black; daub is dull
  ochre or grey, desaturated so the cobbles stay brightest.
- **CLEARINGS** in `dressing_layout.gd` may need to grow when these are built:
  - Settlement smithy and H7: x 125-145, y 143-151.5. This area is outside the current
    clearings, so the random scatter must keep out.
  - Ridge Camp watch platform.
  - Abbey gatehouse.
  - The Marshwatch landing.
- **Not touched:** no existing road moves. No game file was edited.
