# Highcrown Keep: look overhaul, per-area treatment (stage 1)

*World designer, 2026-12-02, for the "Keep look overhaul" (owner, 2026-12-01: "huge improvement, more realistic"; "keep going, don't need any approval").*
*This is a LOOK plan only. Every route, lock, shortcut, encounter, spawn, chest, shrine, boss and flag stays exactly as built (`docs/highcrown/AS_BUILT.md`). Canon status is marked on every story line: **[canon]** = supported by `WORLD_BIBLE.md` or an owner decision; **[plan]** = in `MASTER_PLAN.md` as a design fact (layout, room use), not lore; `idea, not decided yet` = mine, needs the owner.*

## 0. Rules for every builder

- **Reference** (structure only): a 12th to 13th century English great tower keep (the Rochester / Hedingham / Dover type): ashlar dressings on squared rubble walls, a battered plinth, flat pilaster buttresses, string courses at the floor lines, small openings low and larger ones high, entry at the first floor from a forebuilding, fireplaces and window seats set into the walls. No names or assets from other games.
- **Coordinates** (from `highcrown_layout.gd`): keep centre (0, -84.5); outer faces x ±12.6, z -71.9 (south) and -97.1 (north); walls 1.4 m; **room inside x -11.2..11.2, z -95.7 (north wall) .. -73.3 (south wall)**. North is -z. Floors: K1 24 (ceiling 34), K2 35 (45), K3 46 (56), K4 57 (75). Roof terrace 78. SW turret (Spire Stair) centred (-12.6, -71.9), bore 3.2.
- **Walk lines**: `KEEP_LANES` / `ROOF_LANES` in `levels/highcrown/highcrown_dressing.gd`. `_prop_ok` drops anything within `LANE_CLEAR` (1.4 m) of a lane, measured flat (it ignores height, so nothing can go under a stair that a lane runs up).
- **Stairwell cuts** (floor holes with a 1.1 m wall round them): K2 and K4 at x -9.8..-7.4, z -92.5..-87.7; K3 at x 7.4..9.8, z -81.8..-77. The flights themselves: K1 to K2 along x -8.6 (z -77 up to -92.5), K2 to K3 along x 8.6 (z -92.5 up to -77), K3 to K4 along x -8.6 (z -77 up to -92.5).
- **Keep clear**: a 3 m circle round each pack's spawn ((0, -84) on K1 and K2, (0, -86) on K4), the Keep Shrine (3, 46, -86) by 2 m, every door by 2 m, the Crown Chest (2.6, 78.05, -76; note `MASTER_PLAN.md` section 7 says x 0).
- **Throne Hall (K4)**: no blockers on the floor (decision, `MASTER_PLAN.md` 11 item 2). New things stand only in a **1.2 m band along the walls** or on the 2 m dais. The dressing must not answer the owner's open T1/T2/T3 choice (section 4 below).
- **Colour**: White Knights palette only for cloth and paint: ivory #E5E0CE, dark red #A52F35, tarnished gold #C3A45B, charcoal iron #292B30, red cross pattee on white. Stone is pale cut limestone (existing `assets/castle/` textures), hand-painted. **No green light or green-glowing material anywhere in the keep** (section 9). Damp and moss stay dull grey-olive so they never read as corruption.
- **Performance**: QA target 60 FPS at 1280x720 in the Throne Hall (`MASTER_PLAN.md` E1). Light shafts are textured cards or fog volumes, not extra shadowed lights; at most the existing lit-torch count per floor plus one new warm anchor light.
- **Reuse first**: helpers already in `game/world/castle_dressing.gd` (`_table`, `_bunk`, `_chest`, `_weapon_rack`, `_armour_stand`, `_peg_row`, `_bookcase`, `_chair`, `_standard`, `_shield`, `_curtain`, `_wall_torch`, `_brazier`, `_candle`, `_candelabra`, `_chandelier`, `_stained_window`, `_barrel`, `_crate`), the outpost library (`assets/outpost/MANIFEST.md`: WK01-WK12, CP03/04/05/11-17, BS13/19, IN05/06/08/13/16/17/18, MK08/14/15/16, CR07, DT06/07) and `assets/props/MANIFEST.md` (LT01-LT07).

## 1. The outside

**What it is [canon/plan]:** the White Knights' great tower at the heart of their seat, the landmark seen from the bailey and from the Tithelands; severe and institutional, as the Order wants to be seen.

**Masonry and form (priority order)**
1. **Battered plinth**: the wall foot slopes out from y 26.5 down to the ground (24), at most 0.5 m out at the bottom, capped by a chamfered plinth course. Broken at the Keep Gate (0, 24, -71.9) and the East Postern (12.6, 24, -84.5). On the south face it must leave the forecourt (z -71.9..-67.5) at least 4.0 m clear; QA re-walks the forecourt and the `WellCourt` pack's ground on the east side.
2. **Wall surface**: squared rubble in courses (the existing pale stone, a little darker and more varied block to block) with **paler ashlar dressings**: long-and-short quoins where each face meets a corner turret, ashlar round every opening, ashlar on the buttresses.
3. **Pilaster buttresses**: one flat buttress (2.4 m wide, 0.4 m out) at the middle of the north, east and west faces, plinth to parapet. On the south face, two at x ±6 (the Forebuilding Bridge door at x 0, y 35 stays clear).
4. **String courses at the floor lines**: a chamfered course just under each floor outside (y 34.5, 45.5, 56.5) and a corbel table under the parapet (y 76). These replace today's dark bands at 42, 54 and 66, which match no floor (section 10 item 2).
5. **Windows, low to high** (cut as deep reveals with a dark back, not through-holes, unless the architecture artist prefers real openings and re-checks the indoor boxes):
   - K1: **arrow loops** only, plain slits 0.15 x 1.6 m with a small round foot; 3 per face, sill y 26.5; none within 2 m of a door.
   - K2: **small round-headed single lights**, 0.5 x 1.4 m, 3 per face, sill y 38.
   - K3: **paired round-headed lights under one arch** (two-light), 1.4 x 2.2 m overall, 2 per face, sill y 49; the north face pair sits either side of the bridge door.
   - K4: **tall two-light windows with plate tracery** (a pierced roundel in the head, pointed arch), 1.8 x 7.4 m, matching the stained windows inside: east and west faces at z -90.5, -86.5, -82.5, -78.5, sill y 63.3; south face two at x -2 and 5 (clear of the SW turret). North face: none at that height (the throne hanging is behind it); a small round window high in the gable band (y 72) only.
   - The step from round heads low to pointed tracery high suggests the upper floor was remodelled later. `idea, not decided yet` as history; as pure architecture it needs no lore.
6. **Parapet and hoarding**: keep today's low wall and merlons exactly (the Spire Walk's collision). Add **putlog holes** (square sockets, 0.3 m, every 1.8 m) in a row at y 75.5 on every face, and **timber hoarding** (a roofed timber gallery 1.4 m out from the face, shingled lean-to roof, red-and-ivory painted boards on the south face only) on the four faces between the turrets. Visual only, but solid collision so nobody can climb out onto it, and a sloped roof nobody can stand on. This is not P8 (walkable balconies at 57, still PROPOSED-later).
7. **Corner turrets**: keep the three solid ones and the SW stair turret. Add slit loops up the SW turret following the stair (section 6), a moulded collar under each cap, conical caps in grey slate with a lead finial. A small iron weathervane on each cap, plain arrow shape, no emblem.
8. **Spire**: keep its size (9 x 9 m, 78 to 92, pyramid to about 108). Treat the box as a **belfry stage**: one pair of louvred round-headed openings per face, a corbel table at its top, a lead-grey (or slate) spire with lead ridge rolls and a gilt cross pattee finial.
9. **The Order's banners**: keep the two long south-face banners (x ±6.5); add one WK01 long banner centred on the east and west faces between buttress and turret, WK03 pennants on CP03 poles on the three solid turret caps, and keep the great standard on the spire's south face. The south side is what the Tithelands see: it gets the most cloth.
10. **Weathering**: rain streaks (darker, slightly green-grey) under every sill, string course and putlog hole; soot above the K1 loops and the roof braziers; the north face (weather side) darker and stained overall; lichen patches on the plinth and turret feet; bird droppings white under the spire louvres and the corbel table. Lighter, cleaner stone round the K4 windows supports the "remodelled later" read.

**Light**: pale overcast daylight; at night the K4 windows glow warm from the chandeliers inside (emissive glass, visible through fog, the way `highcrown_art.gd` already does lit windows for the skyline); the lower floors show only a faint torch glow in a few loops. Roof braziers make a crown of small fires.

**Skyline**: `game/world/highcrown_art.gd` `_keep()` (the Tithelands' distant view) must get the same silhouette: hoarding band, belfry openings, turret caps, window rhythm (K4 large, lower small).

## 2. K1, the Keep Guardroom (y 24)

**What it is [plan]:** the ground floor of the tower: the guard who keep the Keep Gate (S) and the East Postern (E), and the tower's store. In a real keep this floor is storage with only loops for light; here it is also the gate guard's post.

**Free areas** (lanes: x 0 from the gate to the centre, then east to the postern; and x -8.6 up the stair): NE x 2..11, z -95.7..-86; SE x 2..11, z -82..-73.3 (keep the winch); NW x -7..-1.5, z -95.7..-88; west wall strip x -11.2..-10.1 only.

**Furnishing, in priority order**
1. Keep the **winch** (5, -74.3) and rebuild it heavier: a timber drum on two posts, a spoked wheel, the chain rising through a slot in the ceiling (CP16 chain bundle beside it).
2. **Store bay** along the north wall, x 2..9.8, z -95.7..-93.6 (behind the mess table, west of the east-wall racks): stacked barrels and sacks (CP14, MK08, IN08), crates (CP15), a CR07 plank pile; it reads as the tower's store. The mess table stays at (5, -91) with its light. The 3 m circles round the K1 spawns (0, -84) and (0, -87.5) stay empty.
3. **Well head** NW at (-4.5, -91), 1.4 m round stone kerb, timber windlass, BS15 bucket on the rim. A keep must have its own water; no lore needed. Must not collide with anything below: the Reliquary Stair runs under x 0..18, so x -4.5 is clear.
4. **Weapon racks** stay on the east wall (z -91.5, -89, -79.5, -77), with a CP11 spear rack and CP12 weapon chest added by the postern door's north jamb (x 10.5, z -88).
5. **Bunks** stay on the north wall (x -4.5, -2, 0.6) as straw pallets (IN16) for the gate watch.
6. **Duty board** (IN20 notice board, plain) by the gate's west jamb (x -2.5, z -73.6): chalk tallies of the watch. CP10 guard benches either side of the gate.
7. **Splayed loop embrasures** inside each arrow loop (the wall reveals widening inward, stepped sill).

**Light**: the darkest floor. Thin blades of cold daylight from the loops across the flagstones, dust hanging in them; the torches are the real light (keep the existing lit set); one warm pool over the store and mess table. Ceiling beams black with soot above each torch.

**Storytelling**: rushes and straw trodden into the floor near the bunks; a worn path in the flagstones from the gate to the stair foot (a darker, polished decal along the lane, not a prop); a dropped gauntlet and a dice cup on the mess table; the postern door barred from inside with a heavy timber bar on iron brackets (it opens from inside, as built). **Nothing green** at the postern, even though the Reliquary Stair beyond it leads down to the depths.

## 3. K2, the Knights' Quarters (y 35)

**What it is [plan]:** the knights' sleeping hall, the first floor you enter from the Forebuilding Bridge, like the entrance floor of a real keep. The `KnightsQuarters` pack (Templar, zealots) fights here.

**Free areas** (lanes: x 0 from the south door to z -91, across the north to the x 8.6 stair foot, and in from the K1 stair top): west x -11.2..-1.4, z -86..-73.3; east x 1.4..7.2, z -89..-73.3; north wall strip z -95.7..-93.9.

**Furnishing, in priority order**
1. **Hooded fireplace** on the north wall at x -4.5 (stone hood on corbels, 2.4 m wide, 0.8 m deep, hearth flush with the floor): the warm anchor of the floor. Move the two western armour stands to the west wall's south half. BS13 firewood stack and IN13 basket beside it.
2. **Bunks** stay on the west wall (z -77.5, -80.5, -83.5) as proper box beds with IN17 linen, a chest at each foot (existing), a WK05 shield above each.
3. **Armour stands** (existing `_armour_stand`) in a row on the east side facing the room, x 6..7, z -88..-80, with mail on them; CP13 shield display between.
4. **Long table** (existing, at (4, -82)) with IN05/IN06 benches, MK16 bowls, IN09 mugs, a candle; kept as is in position.
5. **Peg rows** with helmets and cloaks either side of the south door (existing); a WK12 banner stand by the door's east side (x 2.2, z -74.5).
6. **Small round-headed windows** with stepped sills inside (3 per wall, as the exterior), deep reveals.
7. **Garderobe door** in the west wall at z -86.5 (a closed timber door in a recess, not openable): the latrine in the wall thickness every real keep had.

**Light**: the fire on the north wall gives a broad orange glow; small cold shafts from the windows on the east and west walls; torches as built. The red runner (existing) catches the firelight.

**Storytelling [canon-safe]**: a disciplined, cramped life: beds made tight, boots in pairs, a whetstone and oil on a bench, a psalter-sized book and a cross pattee hung over every bed, a list of the Order's rules on a board by the door (WK06, text unreadable). One bed stripped and its chest left open and empty (someone gone; why is not told).

## 4. K3, the Command Chambers and the Keep Shrine (y 46)

**What it is [plan]:** where the keep's officers planned, wrote and sealed orders; the North door leads over the Keep North Bridge to the north wall walk (route R4 arrives here). The Keep Shrine stands at (3, -86) **[canon: an old shrine neither faction controls]**.

**Free areas** (lanes: from the K2 stair top (8.6, -77) to (0, -80), to the K4 stair foot (-8.6, -77) and up x -8.6; x 0 north to the door; (0, -80) to the shrine): NW x -7.2..-1.4, z -95.7..-82; NE x 1.4..11.2, z -95.7..-90; east x 5..11.2, z -90..-82 (the shrine's side, keep it calm); the south wall strip.

**Furnishing, in priority order**
1. **War table** stays at (-4, -88) with its map and markers and chairs. Replace the blue rug with a **red-and-ivory** one (blue is outside the Order's palette; see section 10 item 5).
2. **Clerk's desk** on the south wall at x 4, z -74 (sloped writing desk, stool, inkhorn, a seal press, sealing wax, WK09 sealed notices stacked); a **lectern** with a great ledger at x -4, z -74.
3. **Bookcases** stay on the north wall (x 5, 6.8, 8.6); add a locked chest of scrolls (existing `_chest` at (-6.5, -94.9)) and a pigeonhole rack.
4. **A wall map**: a large painted cloth map of the country south of Highcrown on the west wall at z -84 (hung, 4 x 3 m, above head height, x -11.1).
5. **Window seats**: in each two-light window, a stone bench in the reveal (decor only; the seats are in the wall thickness).
6. **Braziers** at the north door (existing, (±2.8, -94.7)); a pair of WK02 narrow banners either side of the door inside.
7. **The shrine's corner** stays as built: candles on the east wall, the standard behind it. Nothing else within 2 m.

**Light**: the brightest of the lower floors by day (larger windows, cold); the shrine's amber (`SHRINE_LIGHT`) stays the warmest, most saturated colour on the floor, so the eye finds it; braziers warm the north door; candle pools on the war table and the clerk's desk.

**Storytelling**: an office of order and paper: tidy stacks, a ruler and dividers on the map, wax drips, a duty roster. Markers on the map cluster round the Tithelands. On the map, some villages crossed through in red: `idea, not decided yet` (it would hint at the Cleansing, which is only a proposal in `MASTER_PLAN.md` 11 item 7). The Order's furniture keeps a careful distance from the shrine, as if they would rather not stand near it: `idea, not decided yet`.

## 5. K4, the Throne Hall (y 57, 18 m high)

**What it is [plan]:** the hall of audience at the top of the Order's tower, under the roof. **Who sits, or sat, on its throne is open** (T1 Throne Guard as built, T2 empty throne, T3 new boss: the owner's choice, `STAGE_REVIEW.md` 4). The dressing below suits all three and adds nothing that implies a ruler, a fight or an absence.

**Free areas**: the 1.2 m wall band on every side, the dais (x -4..4, z -95.7..-93.7). The lane runs up from the stair top (-8.6, -92.5), along z -93.8 to x -6, then down x -6 to z -88 and across to the turret door (-9.4, -75.2): the west wall band from z -93.8 to -88 and the stretch round the turret door stay empty. The 20 x 20 m floor stays empty.

**Furnishing, in priority order**
1. **Walls, lower 6 m**: limewash with **painted false ashlar** (thin red ochre lines on ivory), the most period-true change in the whole keep; a painted dado of red hangings below 2 m.
2. **Windows**: the 8 stained windows (existing, east and west) get deep splayed stone reveals and the plate-tracery heads that match the outside. Glass colours limited to ivory, red, gold and grey (no green, no blue).
3. **Blind arcade** at y 66..72 between the windows on all four walls: a row of shallow round arches (0.3 m deep), the look of a wall gallery without one.
4. **Columns and transverse ribs** stay; give the ribs chamfered edges and carved corbels (plain heads or foliage, no faces of known people).
5. **Floor**: replace the "marble" overlay with **inlaid two-colour floor tiles** (red and cream, small patterns), keep the mosaic border and the central medallion with the cross pattee; keep the red runner. Overlays only, no height change.
6. **Dais and throne**: keep both (sizes fixed). A canopy (cloth tester) over the throne hung from the wall, not from posts. The great hanging and red curtains stay.
7. **Candelabra and braziers** stay where they are; chandeliers stay.
8. **T2 variant, not to build until the owner chooses**: dust sheets over the throne and the candelabra, the hanging banners furled, cold braziers, unlit chandeliers (as `MASTER_PLAN.md` E1 already says). Build it as a switchable layer if cheap, never as the default.

**Light**: cold daylight shafts from the east and west windows falling across the floor in long stripes, dust drifting in them; stained colour pooled on the tiles; chandeliers and dais braziers warm the centre; the vault above fades into darkness between the ribs (do not light the ceiling). Keep the throne the brightest warm point in the room.

**Storytelling [canon-safe]**: severity and ceremony: the cross pattee everywhere, the runner worn pale down its middle, wax built up under the candelabra, the dais step polished by kneeling. Nothing that says who sits here, whether a fight happened, or whether the hall is abandoned.

## 6. The inner stairs (x -8.6 and x 8.6)

**What they are [plan]:** the straight flights linking K1 to K4 (built "open under, rails both sides").

**Treatment**: make them read as **stone flights on a solid masonry spine**: a stepped stone stringer on each side with a chamfered coping (the existing rails), worn and dished treads in the middle (texture, not geometry), iron rings in the wall for a rope handrail on the wall side. The open side gets a thick oak handrail on stone posts at 1.1 m (the rail height stays as built). The underside: a stone half-arch or timber shoring, **no props under them** (the lane check is flat and would drop them anyway). Light: one wall torch at the foot and one at the head of each flight (existing floor torches cover most); a cold window shaft on the K3 to K4 flight. Storytelling: candle stubs in a niche halfway up; a scuffed, darker line where a hand slides along the rail.

## 7. The Spire Stair (SW turret, y 57 to 78)

**What it is [plan]:** a narrow spiral to the roof, 5.8 turns. Every real keep has one in a corner.

**Treatment**: the turret wall gets **slit loops** every half turn (cold daylight in stripes on the steps, the wind heard through them), a **rope handrail** through iron staples on the outer wall, dished stone treads, a stone newel with a roll moulding. Torches stay (`_spiral_torches`, one lit in two) with soot streaks above each. Near the top: feathers and droppings (jackdaws in the slits), a draught moving a torch flame. The top door: heavy, iron-studded, barred, as built. No props on the steps.

## 8. The Spire Walk (roof, y 78)

**What it is [plan]:** the keep's roof walk round the spire; the view over the whole fortress and the reward at the top (the Crown Chest).

**Free areas** (lane: a loop at x ±8.5, z -92 and -77, from the turret door): the outer strip |x| 9.9..12.0 and z beyond the loop to the parapet; the inner strip between the lane and the spire is too narrow (2.6 m from the spire face) for anything but things fixed to the spire.

**Furnishing, in priority order**
1. **Lead roof**: the floor as grey lead sheets with rolled seams and drainage channels to stone **gargoyle spouts** (plain beast heads) through the parapet at mid-face; puddles after rain.
2. **Braziers** stay at the three corners; make them LT03 plinth braziers or CP05 iron ones. A spare fuel store (BS13 firewood, under a canvas) by the NE corner.
3. **Watch post**: a CP10 bench and a CP17 lantern on the spire's south face; a horn hung on a peg.
4. **The spire base**: the four torches stay; the great standard stays; a door in the spire's south face (closed, not openable: the belfry stair).
5. **Crown Chest** untouched at (2.6, -76).

**Light**: open overcast sky, wind; at night the brazier fires and the four spire torches; the lit K4 windows below are not visible from here. Storytelling: a sentry's life: worn stone at the crenels where they lean, a chalk tally on a merlon. A beacon basket on the spire for signalling to the outpost: `idea, not decided yet`. A bell in the belfry: `idea, not decided yet` (it needs audio and may suggest a call mechanic).

## 9. Corruption and black stone: none in the keep

Per `MASTER_PLAN.md` (section 2, the B1 table) and the code (`_blackstone` is used only in B1: the Vault, the Reliquary's caskets, the depths), **no keep floor has black stone**. The owner's rule is "toxic green only where the black stone is" (`MASTER_PLAN.md` "Colour", 2026-11-29). So the keep gets **no green glow, no crystals, no veined stone**, and nothing should hint at corruption up here. `WORLD_BIBLE.md` section 6 keeps black stone, the green glow and the Order's secret use of forbidden magic OPEN or general; the keep must not answer any of it.

## 10. Contradictions and loose ends (flagged, not fixed)

1. `castle_dressing.gd` `_keep_throne_hall` comment calls K4 "Aldous Grey's arena"; D-005 keeps him in the Great Hall. Stale comment.
2. Outside windows (`castle_works.gd` `_keep`) sit at y 36, 48, 60, 72 on all four faces: none at K1, none lined up with the K4 stained windows (y 63.3..70.7), some on the north face where the throne hanging hangs inside. The dark bands at 42, 54, 66 match no floor. Section 1 replaces both.
3. `MASTER_PLAN.md` section 7 has the Crown Chest at (0, 78.05, -76); the layout has x 2.6.
4. `HIGHCROWN_FORTRESS_PLAN.md` row 7 still says "tower 60 m"; the built and decided keep is 78 m with a spire to about 108.
5. `MASTER_PLAN.md` L3-4 specifies a blue rug in K3; blue is not in the White Knights palette (`DESIGN.md` 12.1). I suggest red and ivory; the owner or art direction decides.
6. `MASTER_PLAN.md` E1 says the Throne Hall is dressed "for whichever of T1, T2 or T3 the owner picks"; the as-built dressing is the full court. Fine for T1 and T3; T2 needs the variant in section 5 item 8.

## 11. Canon check

Everything above is architecture, furniture and light, except these, which are **`idea, not decided yet`** and must not be built as fact without the owner:
- The upper floor's pointed windows as a later remodelling (any building history of Highcrown; `WORLD_BIBLE.md` 3 keeps its history open). As a visual style choice it can be built; as stated history it cannot.
- Villages crossed through in red on the K3 map (hints at the Cleansing, a proposal only).
- The Order's furniture keeping its distance from the Keep Shrine (touches the open shrine mythology, `WORLD_BIBLE.md` 4).
- A beacon on the spire for signalling the outpost; a bell in the belfry.
- **The Lord Censor**: he is not in `WORLD_BIBLE.md`; his name is a suggestion and his papers carry neutral text (AGENT_DECISIONS, 2026-11-30). This plan therefore puts **no sign of the Censor's rule in the keep**: no seals, no orders, no confiscations with his mark. Any such detail would be a new idea for the owner.
- The empty, stripped bed in K2 says only that someone is gone; keep it at that.

Canon used: the White Knights hold Highcrown, are zealous, institutional and severe, wear ivory and red with the cross pattee [canon]; old shrines neither faction controls [canon]; the corruption glows toxic green, only at black stone [owner decision]; D-005 and the T1/T2/T3 open choice [owner decision]; room uses, floors and positions [plan].
