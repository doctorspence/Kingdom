# KINGDOM: Natural Terrain and Elevation Plan

**Status: every recommendation in this document is PROPOSED — not yet approved.** Nothing here has been built, and no terrain or gameplay has been changed. Each item needs the owner's go-ahead before work starts.

*Written 2026-12-06 from the terrain inspection in [WORLD_BIBLE.md section 10](../../WORLD_BIBLE.md#10-the-land-as-built-terrain-inspection-2026-12-06). All pictures are real renders from the current game (`main` at 0f00f06); `_clear` pictures have the fog thinned for inspection only. Positions are realm metres (x east, z south, north is -z, y up); Highcrown's own numbers are realm z + 412.*

The inspiration is the broad feeling of a large open-world fantasy game with strong geography: rolling land, ridges you climb, valleys you look down into, and a castle on the skyline you slowly work out how to reach. Nothing is copied from any game; this plan is about landforms and sightlines only.

---

## 1. Where we start

From the inspection:

| Zone | Flat (under 3 m of relief in 40 m) | Real hills or drops (over 20 m) | Main problem |
|---|---|---|---|
| Tithelands | 10% | 1% | A gentle bowl: rolling everywhere, but nothing big. River barely cuts the ground. |
| Highcrown | 44% | 15% | Flat terraces joined by sheer steps; flat plain outside the walls. |
| Sallow Mire | 58% (82% inside the rim) | 8% | A flat basin inside a square, even bank. |

Two things stop every view before the land even matters:
1. **Fog.** As played, the view closes at 60 to 100 m.
2. **Trees on every summit.** The scarp top, Watchtower Crag, the Knight's Gap hills, the south ridge and the Postern Stair top are wooded to the edge (the crag also has a palisade), so none of them works as an overlook.

The good news: the route already has the right shape. It rises from the Tithelands (about 5 to 30 m) to Highcrown (Inner Castle 29 m, Keep roof 83 m) and falls into the Mire (about -6 m). The Keep roof looking south and the Postern Stair foot looking back up are already the kind of moment we want.

![The best view in the game today: the Keep roof looking south over the whole Tithelands](screenshots/wt_h04_keep_roof_south_clear.jpg)
![Fog thinned: the Tithelands from 140 m up. A bowl with a straight road and flat edges](screenshots/wt_t12_zone_aerial_north_clear.jpg)

---

## 2. Principles (PROPOSED)

1. **Every climb ends in a view.** Any hill a player can climb should reward them with a sightline to at least one place they have been and one they have not.
2. **Three layers of height.** Low ground (river, mire, ravine floors), mid ground (farmland, roads, settlements on spurs and shelves) and high ground (ridges, crags, the castle). Today almost everything is mid ground.
3. **Landmarks seen from many places.** The Keep's spire, the watchtower on its crag, the quarry crane on the scarp, the great oak on the green, and one new landmark per zone (see section 5). Each should show from at least three places in its own zone and one in the next.
4. **Roads obey the land.** Roads follow valleys, cross ridges at saddles, climb in long diagonals or switchbacks and bend around hills. A road should never go straight over a hill or run ruler-straight across a plain.
5. **The edge of the world is a mountain, not a wall.** The zone squares end in ranges that rise far behind the playable edge, instead of straight banks and flat slabs.
6. **Fog frames, it doesn't erase.** Keep the bleak, misty mood the owner chose, but let big silhouettes (the Keep, the crag, ridgelines) read through it. See section 7: this one is the owner's call.
7. **Generated, not hand-painted.** The land is made by `tithelands_land.gd`, `highcrown_land.gd` and `sallow_mire_land.gd` and baked by `SculptedTerrain`. Every change below is a change to those scripts (plus building pads and tree rules), so it can be tuned and redone.

---

## 3. Highest-priority improvements

Ranked by how much they change the feel against how much they cost and risk.

| # | Improvement | Why first | Cost and risk |
|---|---|---|---|
| **P1** | **BUILT 2026-12-06 (owner: "start on P1, open the six overlooks"; see 4.1).** **Open six overlooks** (section 4.1): clear the trees from the tops and cliff edges of the scarp overlook, Watchtower Crag, the Knight's Gap west hill, the south ridge at the chapel, the Postern Stair top and the quarry rim; lower the crag's palisade on its north and west sides | Turns hills we already have into views. The fastest way to get "look back at where I was" moments | Low. Tree and scatter rules only; no ground changes |
| **P2** | **Sightline fog pass** (section 7): keep the near mist, but let the Keep and ridgelines show as silhouettes out to about 300 to 400 m on most days, with thick-fog weather still possible | Without it, no change to the land can be seen | Low to build; needs the owner's decision on mood |
| **P3** | **Backdrop ranges** (section 4.5): replace the straight edge banks and flat slabs with distant hills and mountains outside every zone | Gives scale; removes the "floating slab" look | Medium. Outside the playable square, so no gameplay or building changes |
| **P4** | **FIRST PASS BUILT 2026-12-06 (owner: "the land should change, not just a corner of the map"; "a small cliff on each side of the river"; see 4.2).** **Sculpt the Tithelands valley** (section 4.2): deepen the river valley, raise Knight's Gap and the south ridge, put the village on a spur | Fixes the flattest, most-played zone | Medium to high. Building pads, roads and the Gullet entrance depend on these heights |
| **P5** | **Lift Highcrown above its approach** (section 4.3): the castle should crown a rise, with the road climbing to it | The castle is the main distant goal; today it stands on a plain | High. The fortress layout and the realm seam depend on these heights |
| **P6** | **Break the Mire's square rim and flat floor** (section 4.4) | The flattest zone; easy wins on its rim | Medium |
| **P7** | **Re-route roads to follow the land** (section 6) | Comes with P4 to P6 | Goes with each zone's sculpt |
| **P8** | **New ravines and connecting paths** (sections 4.2, 4.6) | Adds "unexpected connection" moments | Medium. Each one is a small new route |

Suggested order: P1 and P2 together (small, and they show us how far views should reach), then P3, then one zone sculpt at a time (P4, then P6, then P5), with P7 and P8 inside each.

---

## 4. Specific locations

### 4.1 Overlooks to open (P1)

| Overlook | Where (realm) | Ground today | What to do | What you should see |
|---|---|---|---|---|
| **Scarp overlook** | -152, 16 | 25.7 m | Clear a 25 m half-circle of trees on the east side of the clifftop; a few stones or a fallen wall to sit the view | East: the mill and weir, the broken bridge, the village green and its oak, Watchtower Crag; north-east: Knight's Gap and the castle |
| **Watchtower Crag** | 105, 26 | 22.1 m | Clear the north and west slopes below the summit; lower or break the palisade on those sides; make the tower's top floor climbable | North: the gorge, the raider farmstead, the barrow, the castle; west: the whole valley to the scarp |
| **Knight's Gap west hill** | -40, -118 | 27.6 m | A footpath up from the checkpoint yard; clear the crown | South: back down the valley you crossed to the green; north: the outpost's roofs below and the castle beyond |
| **South ridge, chapel** | -48, 160 | about 23 m | Clear the north slope in front of the chapel | The whole valley in one picture, with the castle at the far end. This is the "first view of the goal" |
| **Quarry north rim** | -150, -120 | about 27 m | Clear the rim's edge; a rope rail and a winch post | Down into the quarry; east over Mill Lane's felling to the valley |
| **Postern Stair top** | 36, -625 | 19.2 m | Clear the stunted trees either side of the stair head | Down over the whole Mire to the sunken chapel's knoll |

#### Built (2026-12-06)

How it works: a land script lists `view_wedges` (viewpoint, direction, width, reach, eye height). `game/world/overlook_views.gd` drops any scattered tree or plant in front of a viewpoint whose top would rise into a view line falling about 6 degrees from the eye; within 6 m of the viewpoint everything tall goes. Trees further down the slope stay, so you look out over a canopy instead of a bare hill. `ForestScatter` and `PlantScatter` use it; the bake cache refreshes by itself. No ground was changed.

| Overlook | Done | Not done |
|---|---|---|
| Scarp overlook | East wedge (55° each side, 70 m) cleared; the castle and the village show | Seat stones or a fallen wall; a few near trees on the slope below still cut into the middle of the view |
| Watchtower Crag | Trees cleared north and west of the tower, judged from the tower top (eye 11.7 m above the ground) | The palisade was **kept**: it guards the watchtower_south shortcut gate. The view is from the tower top instead of the summit ground. The tower top's parapet is high for a standing player |
| Knight's Gap west hill | Goat path up from the checkpoint yard (new track in `tithelands_land.gd`: west along the yard, then up the x -24 shoulder to the crown; route_check: 56 m, nothing steep or blocking); crown cleared south and north | — |
| South ridge chapel | North slope in front of the chapel cleared; the village, the scarp and the castle in one view | — |
| Quarry north rim | Rim cleared down into the quarry and east over the felling | Rope rail and winch post |
| Postern Stair top | Stair head cleared (`highcrown_land.gd`, `sallow_mire_land.gd`) | The Mire below is still a flat drowned forest; that is P6 |

Before and after (fog thinned for comparison; `tests/visual_world_terrain.gd clear only=p1_`):

| | Before | After |
|---|---|---|
| Chapel | ![](screenshots/p1/chapel_north_before.jpg) | ![](screenshots/p1/chapel_north_after.jpg) |
| Crag, tower top west | ![](screenshots/p1/crag_tower_west_before.jpg) | ![](screenshots/p1/crag_tower_west_after.jpg) |
| Crag, tower top north | ![](screenshots/p1/crag_tower_north_before.jpg) | ![](screenshots/p1/crag_tower_north_after.jpg) |
| Scarp overlook | ![](screenshots/p1/scarp_overlook_before.jpg) | ![](screenshots/p1/scarp_overlook_after.jpg) |
| Gap hill, south | ![](screenshots/p1/gap_hill_south_before.jpg) | ![](screenshots/p1/gap_hill_south_after.jpg) |
| Gap hill, north | ![](screenshots/p1/gap_hill_north_before.jpg) | ![](screenshots/p1/gap_hill_north_after.jpg) |
| Quarry rim, east | ![](screenshots/p1/quarry_rim_east_before.jpg) | ![](screenshots/p1/quarry_rim_east_after.jpg) |
| Quarry rim, down | ![](screenshots/p1/quarry_rim_down_before.jpg) | ![](screenshots/p1/quarry_rim_down_after.jpg) |
| Postern Stair top | ![](screenshots/p1/postern_top_before.jpg) | ![](screenshots/p1/postern_top_after.jpg) |

In the game the fog still closes these views at 60-100 m; P2 decides how far they reach.

Pictures from the inspection, before P1:

![Today: the crag summit is boxed in by its palisade and trees](screenshots/wt_t04_crag_summit_north_clear.jpg)
![Today: the scarp top already shows the castle over the trees. Clearing the edge would open the valley too](screenshots/wt_t06_scarp_top_east_clear.jpg)
![Today: the south ridge sees the castle only through a hole in the canopy](screenshots/wt_t07_south_ridge_north_clear.jpg)
![Today: the Postern Stair top, the Mire is hidden behind dead trees](screenshots/wt_h08_postern_down_mire_clear.jpg)

### 4.2 Tithelands (P4)

Target shape: a real river valley between higher ground on every side, so the zone is a bowl you descend into from the south and climb out of to the north.

| Feature | Today | Proposed |
|---|---|---|
| **River valley** | Banks 1 to 4 m; the floor is barely below the fields | Lower a 60 to 90 m wide corridor along the river by 3 to 6 m, with terraced banks (flood meadow, then a 2 to 4 m step up to the fields). The bridge then sits in a hollow you see from both roads |
| **The village** | On a gentle rise (green at about 13.7 m) | Lift the green onto a **spur** about 6 to 8 m above the valley floor, falling away on its north side, so from the oak you look down the road to the bridge |
| **Knight's Gap** | Two 8 m hills, gap at about 15 m | Raise the hills to 20 to 25 m above the road with rocky faces toward the road; keep the saddle where the road crosses. A real pass, not two mounds |
| **South ridge** | 8 m with a saddle for the road | Raise to 15 to 18 m, longer and more uneven east to west, so the road climbs in over a brow and the valley opens below |
| **West scarp** | 12 to 20 m cliff band, good | Keep. Vary its height more along its length (higher in the north), add one or two buttresses and a scree fan, and a second, lower shelf in the south |
| **The gorge under the crag** | Short, banks 2 to 3 m | Deepen to 8 to 12 m with rock walls for about 80 m (x 84 to 150), so the river runs out of the zone through a real cut. The "long way up the crag" track can then run along its lip |
| **The brook** | A shallow stony channel from the east ridge | Cut into a **ravine** 6 to 10 m deep through the East Woods, crossed by a log bridge and a ford; a game trail runs along its floor to the gorge: a hidden low route between the woods camps and the raiders |
| **Fields west of the road** | Flat strips | Lay them on gentle slopes (2 to 4°) facing south and east, with lynchets (small earth steps between strips) |
| **East Woods ridge** | Climbs to the zone's east edge | Make it a proper wooded ridge (25 to 35 m) with one rocky knoll above the trees as a landmark |

#### Built: the relief pass (2026-12-06)

The owner asked for the whole land to change, with the river between low cliffs. Done as one function, `_relief()` in `tithelands_land.gd`, added on top of the old land. It only raises the ground, and leaves the quarry as it was (`_quarry_free()`: its floors, ladder and the Gullet door are at fixed heights). Everything built snaps to the ground, so buildings, walls, gates and spawns follow it.

| Feature | Before | Now |
|---|---|---|
| River | Grass banks 1 to 2 m above the water | Runs in a trench: the valley floor stands about 5 m above the water and breaks off in a rock cliff on both banks (steeper `banks` in the river table). At the bridge, the ford and the weir the floor ramps down instead, so all three still cross. The towpath runs along the cliff top |
| Valley sides | A shallow bowl | Climb 7 to 9 m more to the north and south: the village on a rise, the gap road climbing to the checkpoint |
| South ridge | 8 m | 18 m, the road keeping its saddle, a second gentler saddle where the sunken lane climbs to the chapel (chapel ground about 23 m higher than before) |
| Knight's Gap hills | Two 8 m mounds | Broad lumpy hills, the west one about 20 m above the checkpoint yard, green on their flanks (kept under the 31 degrees where the ground turns to rock) with rock on the crowns; the road in a defile between |
| Watchtower Crag | 13 m | 18 m over the river; the south and west slopes as they were (East Lane, the long way up) |
| West scarp | 13.5 m in the north | 19 m in the north, 8 m in the south; as it was round the quarry |
| East Woods ridge | +7 m at the edge | +16 m |
| Open ground | Small ripples | Broad swells, up to 3 m |

Height range inside the playable square: 3 to 33 m before, 3 to about 55 m now. Level spots (camps, outpost pads, the green, the checkpoint yard) have wider blends so they sit into the steeper ground instead of in round cuts.

Paths re-routed for the new ground: the towpath (along the cliff top), the goat path up the Gap west hill (now round the back of the hill from the road north of the checkpoint, found with a slope-limited path search). route_check: every road and track is as steep as before the pass or less (the old Mill Lane, crag track and cliff-path warnings are unchanged).

`tools/relief_map.gd` draws a top-down map of the baked land (height colours, hill shading, contours every 2.5 m).

| Before | After |
|---|---|
| ![](screenshots/relief/relief_map_before.jpg) | ![](screenshots/relief/relief_map_after.jpg) |

In game (fog thinned for comparison, `tests/visual_world_terrain.gd clear`):

| | Before | After |
|---|---|---|
| River cliffs, west of the bridge | ![](screenshots/relief/r01_river_cliffs_west_before.jpg) | ![](screenshots/relief/r01_river_cliffs_west_after.jpg) |
| River cliffs, east of the ford | ![](screenshots/relief/r02_river_cliffs_east_before.jpg) | ![](screenshots/relief/r02_river_cliffs_east_after.jpg) |
| The river from above | ![](screenshots/relief/r03_river_aerial_before.jpg) | ![](screenshots/relief/r03_river_aerial_after.jpg) |
| The mill and weir (a crossing: banks ramp down) | ![](screenshots/relief/r05_mill_weir_before.jpg) | ![](screenshots/relief/r05_mill_weir_after.jpg) |
| The bridge (a crossing) | ![](screenshots/relief/t02_bridge_low_before.jpg) | ![](screenshots/relief/t02_bridge_low_after.jpg) |
| South end of the village, looking down the valley | ![](screenshots/relief/r04_valley_from_south_before.jpg) | ![](screenshots/relief/r04_valley_from_south_after.jpg) |
| The chapel overlook | ![](screenshots/relief/p1_chapel_north_before.jpg) | ![](screenshots/relief/p1_chapel_north_after.jpg) |
| South ridge | ![](screenshots/relief/t07_south_ridge_north_before.jpg) | ![](screenshots/relief/t07_south_ridge_north_after.jpg) |
| The village from the air | ![](screenshots/relief/t11_village_aerial_before.jpg) | ![](screenshots/relief/t11_village_aerial_after.jpg) |

Still to do for P4: the gorge under the crag (deeper), the brook ravine, the fields on slopes, a rocky knoll on the East Woods ridge, and P2 (the fog still closes the views).

### 4.3 White Knights Outpost and Highcrown (P5)

| Feature | Today | Proposed |
|---|---|---|
| **Outpost** | Level with the war camp and Siege Lines | Keep the outpost at its height on the Gap's north slope. Let the land north of it fall into a shallow valley, **the Lees** (a stream, wet meadows, the camp), then rise again to the castle. From the outpost gate you look across a valley up at the walls |
| **Castle mound** | Siege Lines at 6 m, Inner Castle at 24 m on a plain | Raise the ground the fortress stands on so the curtain wall sits on a **rise 15 to 25 m above the Lees**, with the Inner Castle highest. Outside the walls the ground falls away in natural slopes, not terraces. (The terraces inside the walls stay: they are built.) |
| **The approach road** | A straight 200 m road from the camp to the barbican | Climb the rise in two long diagonals with one hairpin, passing under the walls before reaching the gate, the classic approach under the defenders' eyes |
| **West hill** | A 22 m straight-edged rise | Make it a ridge with a rocky crest that looks across at the Keep; the North Ravine cuts down from it toward the Mire |
| **East gorge** | Cliff under the east wall, straight banks | Keep the cliff; make the far bank a broken, rising hillside with a path to a viewpoint opposite the castle (see V8 in section 5) |

![Today: Highcrown from 120 m up. The fortress stands on a flat plain](screenshots/wt_h07_highcrown_aerial_clear.jpg)
![Today: the outpost and the castle sit at the same level](screenshots/wt_o05_outpost_aerial_clear.jpg)

### 4.4 Sallow Mire (P6)

| Feature | Today | Proposed |
|---|---|---|
| **The rim** | An even bank around a square basin | The **castle cliff** in the south stays, raised further where it can be seen from the Mire. The north and west rims become irregular wooded hills of different heights (10 to 35 m), with one gap where a stream drains out. The east rim becomes a long, low escarpment |
| **The floor** | Hummocks under 2 m | Keep the drowned flats, but add **three or four islands** 3 to 8 m high (old hill-tops the water rose around), one carrying the sunken chapel so it stands on a knoll visible from the stair |
| **The causeway** | Flat on the water | Runs from island to island, sometimes on raised banks, so it reads as an old road that once crossed hills |

![Today: the Mire from 170 m up, a flat basin inside a square bank, with the castle beyond](screenshots/wt_m02_mire_aerial_clear.jpg)
![Today: the Postern Stair foot looking back at the Keep. Keep this; make more like it](screenshots/wt_m01_stair_foot_back_clear.jpg)

### 4.5 Backdrop ranges at the edge of the world (P3)

Today each zone ends in a straight bank, and past it flat slabs stop in grey nothing. Proposed: a ring of non-walkable backdrop land beyond each playable square, built from the same terrain system (or a separate low-detail mesh) and visible from the overlooks:

- **West of the Tithelands:** limestone uplands rising behind the scarp to 60 to 80 m, so the scarp reads as the edge of high country.
- **South:** rolling farmland and woods falling away (the way the player arrived from), with a distant ridge.
- **East:** the East Woods rolling on into hills.
- **North of the Mire:** a long range of dark, high hills (100 to 200 m), the far horizon you see from the Keep roof. This also hints at the lands beyond zone 3.
- **East of Highcrown:** the Crown Water's valley continuing north, with hills on the far side.

Players should never see the end of the ground.

### 4.6 The Gullet

The quarry and the Gullet's interior already use height well. Proposed additions:
- **Open the quarry rim** (P1) so it can be looked into from above, and the valley seen from the rim.
- **A high exit:** a one-way shortcut or late exit from the Gullet that comes out on the **scarp top** near the overlook (-152, 16), so after the dungeon you step out high above the valley you crossed to get there. This touches the Gullet's design (GULLET_DESIGN.md) and needs the owner's approval as a design change.
- **The cliff-top path** (already a track from the quarry to the overlook) becomes a proper route along the scarp edge with two or three glimpses down into the valley.

---

## 5. Viewpoints and landscape compositions

The moments we want, mapped to real places. "Exists" means it can be seen today with the fog thinned; "needs" lists the items above it depends on.

| # | Viewpoint | Where | Looking at | The moment | Status |
|---|---|---|---|---|---|
| V1 | **Keep roof, south** | Keep, about 83 m | Bailey, outpost, Knight's Gap, the whole Tithelands, the scarp | You look back over everything you crossed to get here | Exists (needs P2 to be seen as played) |
| V2 | **Keep roof, north** | Keep, about 83 m | The Mire basin, the sunken chapel's knoll, the northern range | The next region laid out below you | Needs P3, P6 |
| V3 | **South ridge chapel** | -48, 160 | The valley, the bridge, the gap, the castle on its rise | First sight of the goal, early in the game | Needs P1, P5 |
| V4 | **Scarp overlook** | -152, 16 | Mill, bridge, green, crag, castle | Looking down into the valley you just walked through | Needs P1 |
| V5 | **Watchtower Crag** | 105, 26 | Gorge, raider farm, barrow, castle | Reward for the climb; plan your route north | Needs P1 |
| V6 | **Knight's Gap west hill** | -40, -118 | Back down the valley to the green; forward to the outpost and castle | The turning point between the zones | Needs P1, P4 |
| V7 | **Outpost north gate** | 0, -184 | Across the Lees, up at the castle walls | The castle as a climb you must make | Needs P5 |
| V8 | **Gorge far bank** | about 170, -400 | The castle on its cliff above the river | The castle from a side you can't enter from | Needs P5 |
| V9 | **Postern Stair top** | 36, -625 | Down over the Mire | Descending into a new, lower world | Needs P1 |
| V10 | **Postern Stair foot** | 36, -742 | Back up the cliff to the Keep | Looking up at where you were standing | Exists |
| V11 | **Mire island, sunken chapel** | the Mire's north end | The whole castle above its cliff, with the Mire between | The castle from the far end of the journey | Needs P6 |

**Landmarks** (what each view should be able to pick out):
- **The Keep and its spire**, seen from every overlook in all three zones.
- **The watchtower on its crag**, seen across the Tithelands and from the Keep roof.
- **The quarry crane on the scarp**, seen from the bridge, the green and the crag.
- **The great oak on the green**, seen from the scarp, the crag and the Knight's Gap hill.
- **New, Tithelands:** the rocky knoll above the East Woods ridge (4.2).
- **New, Mire:** the sunken chapel on its island knoll, and perhaps a giant dead tree beside it.
- **The old barrow's standing stones**, on a rise north-east of the woods, seen from the crag.

---

## 6. Roads and paths that follow the land (P7)

| Road | Today | Proposed |
|---|---|---|
| **Tithe Road, south edge to the green** | Nearly straight | Comes in over the south ridge's saddle, then curves down its north face to the green |
| **Tithe Road, green to the bridge** | Nearly straight down a gentle slope | Leaves the spur in a long bend (west then back east), dropping 6 to 8 m to the bridge, so the bridge comes into view round the bend |
| **Tithe Road, bridge to Knight's Gap** | Straight past the tithe barn | Climbs out of the valley along a shelf on the west side, then turns into the pass at an angle |
| **Outpost to castle** | Straight 200 m | Down into the Lees, over a stream, then two diagonals and a hairpin up the castle rise (4.3) |
| **Mill Lane** | Winds along the river, good | Keep; add a short climb onto the scarp's foot before the quarry track |
| **East Lane** | Climbs to the crag's south gate | Keep the climb; swing it round the crag's east shoulder so the tower appears above you halfway |
| **Causeway (Mire)** | Flat over water | Island to island (4.4) |

Paths:
- **The cliff-top path** along the scarp, from the quarry rim to the overlook (exists as a track; make it a real route).
- **The gorge lip path** from the crag down to the river cut.
- **The brook ravine trail** through the East Woods to the gorge (new, 4.2).
- **A goat path** up the Knight's Gap west hill from the checkpoint yard (new).
- **The castle's west ravine**: a hidden way from the west hill down the North Ravine toward the Mire. It must stay closed in play until the owner decides how it fits the castle's encounters (the realm keeps parts of this edge walled on purpose: `KEEP_CLOSED` in `levels/realm/realm.gd`).

Rules for any new or moved road: a road takes the gentlest line (under about 8° for the main road, 15° for lanes, steeper only on footpaths); it crosses ridges at saddles and rivers at narrows or fords; it never ends at nothing.

---

## 7. Fog and sightlines: needs the owner's decision

The owner asked for the current thick fog (HANDOFF, "Dark lighting pass", 2026-11-25), and it suits the bleak mood. It also hides every view in this plan. Options, all **PROPOSED**:

1. **Distance silhouettes:** keep the near fog and mist banks as they are, but thin the far fog so big shapes (the Keep, ridgelines, the crag) read as dark silhouettes out to 300 to 400 m. Detail still fades in the mist.
2. **Weather variety:** a range from thick fog to clear-ish days on the existing day clock, so some visits give long views and others don't.
3. **Height-aware fog:** thicker in the low ground (river, Mire, Lees), thinner on high ground, so climbing literally lifts you out of the mist.

Options 1 and 3 together fit the "climb and look back" goal best. The owner should look at the as-played and `_clear` pictures side by side before choosing.

---

## 8. What must not break

- **Buildings sit on pads** that follow the ground: any change near the village, farms, mill, tithe barn, outpost or castle means moving or re-levelling pads, then checking every building in pictures.
- **The Gullet's entrance** (the quarry floor at 12 m, the adit at -170, -98, the descent tunnel and its hole in the ground) depends on the scarp heights. Keep the quarry's numbers when sculpting around it.
- **Zone seams:** the Tithelands and Highcrown meet at the war camp (Highcrown sits 5 m lower; the land script blends a 25 m band). Highcrown and the Mire meet at the Postern Stair. Any height change at an edge must match on both sides.
- **The fortress is generated** from `highcrown_layout.gd`: raising the castle rise (P5) means moving its terraces, ramps, stairs, tunnels and the culvert mouth together. This is the riskiest item.
- **Walkability:** keep the main routes at walkable slopes; new cliffs need either a way round or a clear "you can't climb this" look.
- **Performance:** larger height ranges and backdrop ranges add draw distance. Check with `perf_zone` after each step.
- **Checks to run after each step:** `realm_check`, `tools/route_check.gd`, `castle_sight_check` (Highcrown), and new pictures from `tests/visual_world_terrain.gd` at the same viewpoints as this plan, before and after.

---

## 9. Decisions needed from the owner

1. Approve, reorder or drop the priorities in section 3.
2. Fog: which option in section 7, if any.
3. P5: is lifting Highcrown onto a rise worth reworking the fortress's ground, or should we only lower the land around it (the Lees) and keep the castle's numbers?
4. Section 4.6: may the Gullet get a high exit onto the scarp top?
5. Backdrop ranges (P3): how high and how far, and should the northern range hint at a named region?
