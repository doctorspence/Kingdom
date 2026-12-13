# Tithelands overhaul, round 5: visual audit of the untouched parts of zone 1 (world-designer, 2026-12-12)

*world-designer (Opus 5.5), item E of `ROUND5_PLAN.md`. A fresh look from the gameplay camera (third person, pitch 6) at the parts of zone 1 that rounds 1-4 did not work on: the mill and weir, Mill Lane and the two farmsteads, the burned hamlet, the broken bridge and towpath, the ford camp, the tithe barn, Watchtower Crag, the Knights' road through Knight's Gap, the chapel ridge and barrow, and the East Woods. Nothing in the game was changed. Coordinates are zone metres (x east, z south, so north is -z). Every fix below is `idea, not decided yet` until the technical-director (TD) assigns it; KeepOut (`overhaul/keep_out.gd`) has the last word on any placement.*

## How the shots were taken
Four runs of `visual_tithe_overhaul` at 1600x900 on the main folder, while arch, props, veg and light were editing at the same moment:

| Run (label) | Time (local) | Times of day | Spots |
|---|---|---|---|
| `r5aud` | 14:05-14:06 | day, night | mill, weir, farms, hamlet, towpath, bridge, ford, barn, crag, gap, outpost_s, chapel, barrow, eastwoods, eastlane |
| `r5aud2` | 14:08-14:10 | day, dusk, night | weircross, farmA, lane_green, hamlet_n, crag_gate, crag_track, gap2, chapel_cam (free camera), barrow_cam (free camera) |
| `r5aud3` | 14:10-14:11 | day, dusk, night (barrowfar: all three) | greenwood, bridge_road, millyard, barrowfar |
| `r5aud4` | 14:11-14:12 | day | gap_high, river_high (free cameras 22-25 m up, to understand the ground) |

All copied to `shots/round5_audit_<spot>_<time>.png` (index at the end). **Limits:**
- Other agents' work was half in and half out. By 14:08 light's lantern post at the weir approach was in (it shows in `weircross_*`), and light's browner far-smoke change in `distant_life.gd` was in (the brown sky blots in `gap2_day`, `farmA_day`, `bridge_road_day`, `millyard_day`). I can't tell which mill-race or props changes were in each shot. Re-shoot before judging any of A-D.
- In `r5aud2`, every `at:` spot after a `cam:` spot reused the free camera (they all showed the barrow). I deleted those and re-took them in `r5aud3`. Tool nit for the TD: see note N2.
- FPS printed during the shots (15-82) is not a measurement: several Godot sessions were running.
- The `at:` spots put the player among enemies at the farms, the gap and the outpost, so some shots show enemies in fighting stance (`farmA_*`, `outpost_s_*`).

## Top 10 weaknesses, ranked (biggest hurt from the gameplay camera first)

### 1. Every steep earth bank is pale grey "frost": the brightest thing in the frame by day
- **What:** the river cliffs from the relief pass (at the bridge, the ford, the mill and the weir), the embankment of the Knights' yard in the gap, the sunken lane's banks under the chapel and the crag's slopes are painted in pale speckled limestone. From the gameplay camera it reads as snow, frost or concrete and is lighter than anything near it, so it flattens the depth that the fog should give and draws the eye away from the landmarks. Shots: `round5_audit_bridge_day`, `_ford_day`, `_gap_day`, `_chapel_day`, `_crag_track_day`, `_weircross_day`, `_river_high_day`; at night it turns into a lit blue-grey sheet (`_bridge_night`, `_ford_night`).
- **Where:** all along the river from the weir (-95, -7) to the gorge (85, -60); the gap yard's south slope round (0, -96); the chapel lane (-44, 135..150); the crag's flanks round (105, 26).
- **Likely cause:** `levels/common/terrain_pbr.gdshader` paints any steep slope as rock (pale limestone: `lime_pale` (0.71, 0.69, 0.64), `rock_brightness` 0.82). `tithelands_land.gd` `ground_extra()` turns rock into warm sandstone only on the scarp's south end, the crag's skirt and the gorge (x > 85); the relief pass made new 5 m earth cliffs along the whole river (HANDOFF, 2026-12-06), and they fall through to pale limestone.
- **Fix:** in `ground_extra()`, give the river-cliff band (about 4-14 m from the river line for x < 85) and the gap yard's south fill the warm sandstone / dark mudstone share (the decided Greenwood geology already says "dark mudstone on soil slopes"). Optionally, in `_tithe_apply()` set a Tithelands-only `rock_brightness` of about 0.65 on the Tithelands' own material copy. Keep the scarp, the quarry and the crag's north face pale: pale limestone there is decided (`GREENWOOD_OVERHAUL.md` stage 1).
- **Owner:** TD (`levels/tithelands/tithelands_land.gd`, after arch has finished its late cuts). The shader is read-only and is not needed.
- **Effort:** small (a few lines), plus a terrain rebake and a `visual_world_terrain` before/after to show the other zones are unchanged (the material copy is Tithelands-only).
- **Owner approval:** not needed (visual only, follows decided design).

### 2. Reeds and tall grass fill the camera at the river banks, with a checkerboard dither
- **What:** standing on the ford bank or the bridge bank, reed and grass blades taller than the camera fill a third of the screen as black blades. Close up, the broad leaves show a hard checkerboard dither (`round5_audit_ford_day`, `_ford_night`, `_bridge_day` bottom right, `_towpath_day`).
- **Where:** the ford's south bank (30..40, -5..0), the bridge's south bank (-5..5, 14..20), the towpath (-60..-20, 7..20).
- **Likely cause:** riverside reeds and dock in the plant scatter, plus the distance-fade dither on leaf cards (`leaves.tres` / `plant_kit.gd`).
- **Fix:** this is already veg's item C ("plant cards that show a checkerboard dither up close (ford/verges)"). My addition: within about 1.5 m of a road, track or ford line, cap reed and grass height at about 1.1 m, so the camera at 1.6-2 m looks over them. Keep the tall reeds further out on the water's edge, where they frame the view.
- **Owner:** veg (`plant_scatter.gd`, `plant_kit.gd`, `r3_verges.gd`, `leaves.tres`), gated to the Tithelands.
- **Effort:** small-medium.
- **Owner approval:** not needed.

### 3. Knight's Gap: the road runs into a grey rampart
- **What:** coming north up the Tithe Road past the carpenter and the cottage (z -60..-85), the road meets a smooth grey wall across the whole valley floor and seems to end there (`round5_audit_gap_day`, `_gap2_day`, `_gap2_night`). From above (`_gap_high_day`), the Knights' checkpoint yard is a raised plateau with a steep pale embankment on its south side. The defile between the two hills, which is the point of Knight's Gap, can't be read.
- **Where:** the yard flat at (0, -108), radius 17 m; its south edge at about (0, -93..-96).
- **Likely cause:** `tithelands_land.gd` `flats` row `Vector4(0, -108, 17, 12)`. The flat keeps its height after the relief pass raised the gap ridge, and the 12 m blend becomes a steep fill slope where the valley drops to the south. Weakness 1 then paints that slope pale.
- **Fix:** lengthen the yard's blend on the south side (12 to about 24 m) or let the flat follow the road's gradient, so the road visibly climbs a ramp into the yard. Fix 1 colours the slope earth-brown.
- **Owner:** TD (`tithelands_land.gd`). Not in this round's item list. Recommend **not this round** unless it is free after the mist rows.
- **Effort:** small in code, but it re-bakes the ground under the Knights' posts (`OutpostPatrol` (0, -116), `OutpostGapWatch` (0, -132)), the outpost dressing and the hill rocks. Run `posts_check`, `zone_check`, the outpost check and a route check.
- **Owner approval:** not needed in principle (the road doesn't move; it's ground shape inside the decided layout), but it changes walkable ground at an enemy post. The TD should decide whether to ask.

### 4. The broken bridge can't be seen from its own road
- **What:** from the Tithe Road 30 m south of the bridge (`round5_audit_bridge_road_day`, `_night`) and from the near bank (`_bridge_day`, `_bridge_night`), the bridge doesn't show at all: no deck, no broken end, no piers, just fog and pale banks. It is a named landmark and the valley's main crossing. `ZONE1_OVERHAUL.md` 5.3 wants the mill wheel, the tithe compound and Knight's Gap visible from it, which today's fog doesn't allow at all (see contradiction C2).
- **Where:** the bridge at (0, 2); approach (−2, 32) to (0, 14).
- **Likely cause:** dense day fog plus the river mist, a dark bridge against dark water, and the pale banks (weakness 1) taking the eye.
- **Fix (focal points, not brighter fog, per the BRIEF):** light's lantern at the south end (R5-2, (3.6, 11)) is the right start. Add a matching lamp on the **north** end, so the two lights frame the gap: two lamps with darkness between them say "broken span". Add a small fog clearing over the bridge, like the green's (`overhaul_lights.gd` `_add_clearing`), and keep any new river mist off the bridge deck and its approaches. Re-shoot after fix 1.
- **Owner:** light (`lights_data.gd`, `overhaul_lights.gd`); TD for any mist row near the bridge.
- **Effort:** small.
- **Owner approval:** not needed.

### 5. Far smoke now shows as brown ink stains in the daytime sky
- **What:** the distant smoke columns read as hard-edged dark brown blotches hanging over the treeline, like stains on the picture, not smoke (`round5_audit_gap2_day` top left, `_farmA_day`, `_bridge_road_day`, `_millyard_day` right, `_river_high_day`). In the same shots, distant warm lights show as small white dots floating in the grey sky by day (`_farmA_day`, `_gap_high_day`).
- **Likely cause:** light's round-5 change in `overhaul/materials/distant_life.gd`: colour (0.2, 0.17, 0.14), alpha 0.62, bigger quads. Round 4 had the opposite problem (white puffs). Against the grey day fog, brown at that alpha reads as a stain.
- **Fix:** colour toward a cool grey a little darker than the fog (about 0.30, 0.31, 0.32), alpha 0.35-0.45, a softer and longer vertical falloff, and fog acting on them. Keep only columns that rise from a believable source (a chimney, a camp). Day distant lights: by day, fade them to almost nothing beyond about 60 m.
- **Owner:** light (this round, its own file).
- **Effort:** small.
- **Owner approval:** not needed.

### 6. Campfires show through the fog as columns of glowing beads
- **What:** from the road and the tithe barn, the ford camp's fire shows as a vertical string of round white or orange orbs 2-6 m tall, like will-o'-the-wisps (`round5_audit_barn_day`, `_barn_night` right, `_bridge_road_day`, `_bridge_road_night`, `_ford_night`). In a world where "green glow" and shrine lore are OPEN (`WORLD_BIBLE.md` sections 4 and 6), floating lights are easy to misread as something supernatural.
- **Where:** the ford camp fire at (29, -33); the same applies to the four other outdoor fires in `tithelands.tscn` ((123.5, -80.5), (94, 86), (64, -55), (102, -51)).
- **Likely cause:** `game/world/campfire.gd` draws its flames, sparks and default smoke as unshaded round billboards (flames and sparks additive). Through fog, the additive flame discs rising on `lift` read as beads; the default smoke is 8 round grey discs.
- **Fix:** set `wispy_smoke = true` on the five outdoor Tithelands campfire nodes in `tithelands.tscn` (the Gullet already does this: `gullet.gd` line 496). If the beads still show, give the flame particles a visibility range of about 40 m (that's a `campfire.gd` change; the file is shared and read-only this round, so not this round). Enemies find fires by their `Campfire` class, not by these settings, so posts are unaffected.
- **Owner:** TD (`tithelands.tscn`).
- **Effort:** tiny.
- **Owner approval:** not needed.

### 7. The weir crossing still doesn't say "cross here"; the foam is blocky
- **What:** from Mill Lane's approach (`round5_audit_weircross_day`, `_dusk`, `_night`; `_weir_day`, `_weir_night`), you see a narrow wet crest with posts going away to the far bank, but nothing says you can wade it: no worn ground going into the water on either bank, and on the far bank the lane doesn't visibly continue (trees and a pale bank). Below the weir, the foam shows as hard white squares, like pixel noise (`_weir_day` and `_weir_night` bottom centre). At dusk a bright white hot spot sits on the water at the weir foot (`_weircross_dusk` left).
- **Where:** the crossing, which light's notes put at about (-91, -4) to (-94, -10); the lane meets the water at (-90, -6) and leaves it at (-94, -20).
- **Likely cause:** item A is in progress (arch: guide posts, rope, trodden stones). The foam is `building_landmarks.gd` `_foam`. The hot spot is probably the water's specular highlight under the dusk sky.
- **Fix (for arch, inside item A):** (a) a worn, darker earth ramp where the lane meets the water on **both** banks, so the far bank shows where to come out; (b) stepping stones that only just break the surface, flat-topped and in a line a little upstream of the posts (wading must still look like wading, since there's no collision); (c) soft streaked foam instead of square cards; (d) a plain hemp handline, with no paint or coloured cloth on the posts (see the canon check).
- **Owner:** arch (`building_landmarks.gd` `weir`, `_foam`). The banks' ground tone could also go into fix 1 (TD).
- **Effort:** medium (already planned).
- **Owner approval:** not needed for visual markers. A walkable crest needs the owner (proposal P1).

### 8. Watchtower Crag's gate path: the camera ends up inside a tree
- **What:** on the last stretch of East Lane to the tower's south gate, and at the start of the long way up, the gameplay camera sits inside a canopy: the screen is a wall of dithered leaf cards, the tower only shows through a hole (`round5_audit_crag_day`, `_crag_gate_day`). The crag is landmark 2 of the zone plan, and this is the moment the player should see it.
- **Where:** East Lane's end, about (100..106, 44..58); the tower gate at (105, 41).
- **Likely cause:** forest scatter trees on the woods edge right at the lane's end; their crowns hang below camera height on the slope.
- **Fix:** keep trees at least 4-5 m off East Lane's last 20 m and off the gate apron (105, 41..56), or give trees there high crowns (the ancient oaks already keep leaves above 3.4 m). Leaves the tower framed by trunks instead of buried in leaves.
- **Owner:** veg (`forest_scatter.gd`, gated) or TD (a `keep_clear` row in `tithelands_land.gd`). If trees move, clear the verges cache (STATUS round 3 nit: it ignores the tree layout).
- **Effort:** small.
- **Owner approval:** not needed (removing a few trees off a lane; enemies at `TowerOutside` (105, 47) get more open ground: run `posts_check`).

### 9. Mill Lane from the green to the hamlet reads as a pale raised pavement
- **What:** the lane surface between the green and the burned hamlet is smooth, pale pinkish grey, slightly raised, with hard edges: a sidewalk rather than a cart lane (`round5_audit_farms_day`, `_farmA_day`, `_farmA_night`). The Tithe Road got brown ruts and feathered rims in rounds 3-4; Mill Lane didn't. Beyond z 60 (into the hamlet, `_hamlet_n_day`) the plain terrain lane with its dark wheel marks looks better than the ribbon. Also on the verges: an orange-and-black banded spike (probably a seed-head plant card) stands at the lane edge and reads as a striped surveyor's pole (`_farms_day` left, `_farmA_day` and `_farmA_night` foreground).
- **Where:** Mill Lane ribbon, x -78..-7.5, z 60..125 (`dressing_village.gd` line 22).
- **Likely cause:** `overhaul/ground_ribbons.gd` on road 1 with the round-1 settings (narrower, paler, no ruts). The spike is in the verges (`r3_verges.gd` or the plant kit).
- **Fix:** give road 1 the round-4 Tithe Road look, toned down for a lane: browner, one pair of narrow cart ruts, feathered rims, a little grass up the middle. For the spike: find the card and swap or darken it (veg).
- **Owner:** `ground_ribbons.gd` and `dressing_village.gd` are read-only this round, so the ribbon is **not this round** (next env round). The spike: veg (`r3_verges.gd`), this round.
- **Effort:** small-medium (ribbon), small (spike).
- **Owner approval:** not needed.

### 10. Mill yard: a blank plank box on stilts hides the mill, and the mill reads like a cottage
- **What:** from Mill Lane, the first thing you see of the mill yard is Hobb's lookout: a flat plank box on four posts, no ladder, no rail, no roof, standing between the lane and the mill door (`round5_audit_millyard_day`; left edge of `_mill_day`, `_mill_night`). The mill behind it is no bigger than a village cottage. A stone mill on a weir should be one of the valley's biggest buildings, and it looks small next to the outpost's 1.3x buildings up the road (`_gap2_day`).
- **Where:** `HobbLookout` (-102, 17); the mill (-104, 3.5).
- **Likely cause:** `levels/tithelands/props/lookout.tscn`, an early grey-box piece; the mill is still real-world size (`DESIGN.md` 12.1: "The Tithelands' existing buildings are still real-world size; resizing them is an open question").
- **Fix (visual, keeping its footprint and collision):** dress the lookout as a lookout: a ladder, a waist rail, a hide or brush screen, a rope and a water skin. Moving it to the hollow's rim, as `ZONE1_OVERHAUL.md` 5.3 planned, is a layout change (proposal P6). The mill's size is the open 1.3x question (proposal P3).
- **Owner:** `lookout.tscn` is read-only this round: **not this round** (architecture-artist next round). The mill's size: the owner.
- **Effort:** small (lookout dressing); large (resize).
- **Owner approval:** the lookout's look, no; its position and the mill's size, yes.

### Also noticed (below the top 10)
- **Barrow:** the standing stones are smooth rounded capsules (eggs or pills, not weathered slabs), and the mound doesn't read from the approach under the dense canopy (`round5_audit_barrow_day`, `_barrowfar_*`, `_barrow_cam_day`, `_barrow_cam_night`). The leaf cards of the tree beside it look like stacks of planks up close. The site is reserved "used later" (decided 2026-11-22), so this is visual polish only, for a later round (`barrow.tscn`).
- **Tithe barn:** strong silhouette, but by day its walls are one flat dark mass (`_barn_day`). A low warm doorway glow at dusk would help: a Knights' post is there (`TitheBarn` spawns zealots and hounds).
- **Burned hamlet:** the best-composed area of this audit (`_hamlet_day`, `_hamlet_n_day`, `_hamlet_n_dusk`): chimney stacks, charred frames and the one standing cottage read well. At night, a crow flying near the camera shows as a giant bird silhouette against the moon (`_hamlet_night`). Leave the hamlet alone apart from props.
- **East Woods / Greenwood:** reads well (`_eastwoods_day`, `_greenwood_day`). The wildflower cards are evenly spaced (white and blue spikes), and the brook's carved bank is the same pale grey slab as weakness 1 (`_greenwood_day` right).
- **Chapel ridge:** the ruin and grave stubs make a good silhouette from the lane top (`_chapel_cam_day`). On the sunken lane itself, the banks are weakness 1 (`_chapel_day`).
- **Night foreground** is still lit orange by the belt lantern (`_hamlet_night`, `_farmA_night`, `_bridge_road_night`). That is round 4's owner question 1, unchanged.
- **Perf note (not visual):** `campfire.gd` lights cast shadows (`shadow_enabled = true`); five outdoor fires in the zone. Older than the overhaul; QA may want to know.

## Canon check of round 5's items (A-D)
Status labels are from `WORLD_BIBLE.md`. The Tithelands is **ESTABLISHED** as "a grounded, bleak medieval landscape of roads, settlements, woodland, mud, rain and faction pressure" (section 3). `DESIGN.md` 490 establishes "farms and a burned hamlet", a river with a broken bridge, a ruined watchtower and the quarry. I read the work in progress in `tithelands_dressing.gd` and `lights_data.gd` (uncommitted, 14:15) as well as the plan.

| Item | Verdict | Notes |
|---|---|---|
| A. Weir crossing markers (guide posts, rope handline, stepping stones) | **Fine** | Ordinary rural fixtures, no lore. Keep the posts plain wood and the rope plain hemp: no painted bands, no coloured rags (ivory/red reads as White Knights, rust/black as Dark Ages, `WORLD_BIBLE.md` section 2), no carved marks, no writing. The stepping stones mustn't look like a bridge or a walkable crest: see contradiction C1 and proposal P1. |
| A. Mill race, wheel, millstones, sack hoist | **Fine** | Working-mill details; the miller isn't a named character, and nothing here implies one. |
| B. Farm and rural (hay wain, rick, scythe, pitchfork, rake, wheat stooks, sheaves) | **Fine, one nit** | The **season** isn't stated anywhere (OPEN by silence). Round 4 read the plants as early-to-mid summer (foxglove, cow parsley, full leaf); hay fits that (haymaking is June-July), but wheat stooks and sheaves are the grain harvest, about August. Not a canon break in an original world; see proposal P10. |
| B. Farmstead A: "the harvest was being brought in when they ran" | **Fine** | Matches round 2's abandoned Farm1 (dark windows, cold chimney) and the BRIEF ("increasingly abandoned", "abandoned carts, broken tools"). It implies people fled, which the BRIEF allows. Keep it non-specific: no blood, no bodies, no weapons in the field. |
| B. Farmstead B: "a harvest supper laid out in the yard and never eaten" | **Flag (contradiction C3)** | Farm2 is the occupied farm: round 2 made it "holding on, wary", and it has a lit window and chimney smoke (`lights_data.gd` `WINDOW_HOUSES`, `CHIMNEY_HOUSES`). A meal "never eaten" says the family vanished, which clashes with the smoke and light. The props themselves are fine. Make it read as a meal in use or just cleared (upright stools, a covered dish, a jug), not abandoned or spoiled food, and change the code comment. |
| B. Burned hamlet: smashed pottery, dropped tools, tableware | **Fine** | Fits the established burned hamlet and the existing bones and body-under-cloth group (2026-11-29). Keep the tableware broken and dirty, scattered, not a set meal (a laid meal would mean survivors live in the ruin: a new event). No fresh food, no fresh fire. |
| B. Mill yard: grindstone, hand barrow, **sheaves** | **Fine, one accuracy nit** | A mill grinds threshed grain, which arrives in sacks; sheaves go to a barn and a threshing floor. Swap the sheaves at the mill for grain sacks (Storage group). The grindstone and hand barrow are fine. |
| B. Ford camp: bowls, a jug, bread on a board | **Fine** | Says "people ate here recently", which fits a camp. |
| B. Tithe barn: tithe wain, sheaves, the "reeve's table" | **Fine** | Orderly tithe business suits a Knights' post (`TitheBarn` spawns zealots and hounds; `ZONE1_OVERHAUL.md` 5.3: "the Knights' tax collectors work here"). "Reeve" is only a code comment; no named official. No ledgers or tallies with legible writing (BRIEF: no writing on signs; inscriptions are a deliberate storytelling tool, `WORLD_BIBLE.md` section 7). No red-cross cloth on the table unless the TD wants the Knights' emblem there (the emblem is established for the Knights, but this round's rule is no faction marks). |
| B. Mill Lane woodyard and verges: sawhorse, axe block, hollow log, mushroom stump, branches | **Fine** | Fits the woodcutters' felling already built further along the lane. **Mushrooms must not glow**: green glow is an OPEN mystery (`WORLD_BIBLE.md` section 6). |
| B. File names | **Fine** | None contains `cart`, `crate`, `barrel`, `campfire` or `log_seat` (`enemy_post.gd` matches exact file names). `TL05_hand_barrow` contains "barrow", not "barrel": safe. |
| D. Lantern post at the weir approach (R5-1, (-85.8, -0.5)) | **Fine** | A lamp at a dangerous crossing near a working mill. |
| D. Lantern post at the bridge (R5-2, (3.6, 11)), "the bridge guards' post" | **Fine** | `BridgeGuard` (10, 14) spawns Dark Ages marauders, so it reads as raiders holding the crossing. Plain lantern, no trophies or banners. |
| D. Lantern post on Mill Lane (R5-3, (-57.6, 84.5)) | **Flag** | Someone has to light it every night. It stands beside Farm1, which round 2 deliberately made dark and abandoned, with the `Farms` marauder spawn (-40, 92) and the hamlet gallows nearby. A tended lamp there undercuts "abandoned". Move it toward the village end of the lane (by Farm B, the occupied farm, about (-40, 102)), or drop it. |
| D. Firelight in the mill doorway (R5-4), "raider-held mill" | **Fine** | The `Mill` spawn (-92, 6) is Dark Ages marauders, so a fire inside reads as them. It's a fire with a reason; don't add trophies or rust-and-black banners to the mill (that would be a new dressing story for the faction). |
| D. Ford camp fire glow (R5-5) | **Fine** | There is a real fire there. |
| D. Burned hamlet lights | **Fine as planned** | The plan says "cold, no fresh fire", and no hamlet light is in `lights_data.gd` yet. Keep it that way: a fresh fire or a lit window in the hamlet would imply survivors or a new raid, which is a new event. Moonlight, mist and at most a faint cold ember smear on one charred beam. |
| D. River mist at the mill pond and the weir | **Fine, one readability note** | Mist by the mill pond is already a mood spot (`mist.gd`). Keep any new mist low (under about 0.6 m) and thin over the crossing line, or it undoes item A's readability. |
| C. Vegetation | **Fine** | No lore weight. |

**New events or lore implied by round 5:** none found, apart from the two flags above (Farm B "never eaten", the Mill Lane lamp by abandoned Farm1). No emblems, inscriptions, fresh fires, new bodies or graves were added in the work I could read.

## Contradictions found (flagged, not reconciled)
- **C1. Weir bridge versus wading.** `ZONE1_OVERHAUL.md` 5.2 and 5.3 say Mill Lane crosses "the weir bridge" and the mill has "a footbridge over the race". The built weir is "Visual only (you still wade across)" (`game/world/building_landmarks.gd`, `weir()` header; `ZONE1_OVERHAUL.md` itself says so in its progress notes, line 19). Round 5 builds markers for a wade. The owner should say which is intended (P1, P2).
- **C2. Sightlines versus fog.** `ZONE1_OVERHAUL.md` 5.3 promises views from the bridge to the mill wheel, the tithe compound and Knight's Gap. `WORLD_BIBLE.md` section 10 records the fog closing views at 60-100 m, and these shots show the bridge itself invisible at 30 m by day. The doc's sightlines aren't achievable in today's fog without the owner deciding (P11).
- **C3. Farm B.** Round 2's "holding on, wary" occupied farm (lit window, smoke) versus round 5's "supper never eaten" props comment (canon table).
- **C4. Hobb's camp versus its spawns (worth a check; not round 5).** `DESIGN.md` 417 has Hobb the Unhanged as an "elite bandit chief" at a "bandit camp near the mill". In `tithelands.tscn` the camp (`HobbCamp`, `HobbCampBack`) and the mill (`Mill`) spawn Dark Ages marauders (`spawn_marauder_pair`, `spawn_marauders`), and light's notes call the mill "raider-held". Bandits and the Dark Ages may be the same people or not; that isn't written anywhere. Not touched.
- **C5. Mill Shrine.** `ZONE1_OVERHAUL.md` 5.3: "Mill Shrine moves to the lane junction by the weir". It stands at (-80, 20), about 28 m from the weir junction (-90, -6), on the lane. Minor; the doc may just be loose.

## Proposals for the owner (each `idea, not decided yet`)
1. **P1. Make the weir crest walkable** (or lay a plank walk along its top), as `ZONE1_OVERHAUL.md` describes ("across the weir bridge"). *Why:* a dry crossing is easier to read than a wade, and the crest is already there. *Changes:* new collision and navigation across the river at (-91..-94, -4..-10); the marauders at the mill could then path across it. *Risk:* enemy pathing and the camp-raid marches change; it's a route change, so `route_check`, `posts_check` and `camp_check` are needed. `idea, not decided yet`.
2. **P2. A footbridge over the mill race** (plank, one rail) between the yard and the lane, as the zone plan lists. *Why:* the new race (item A) cuts the yard; a footbridge shows how the miller crossed it. *Risk:* new collision in the mill yard, near the `Mill` enemy post. `idea, not decided yet`.
3. **P3. Resize the Tithelands' old buildings to 1.3x** (open since 2026-11-25, `PRIORITIES.md` P2). *Why:* the mill, cottages, tithe barn, chapel and watchtower look small next to the outpost's 1.3x buildings, most visibly in the gap where the two styles meet (`_gap2_day`) and at the mill (`_mill_day`); 1.3x doors suit the over-the-shoulder camera. *Changes:* every building pad, KeepOut rings, rounds 1-4 dressing near walls, window lights and pools, door positions, collision and navigation. *Risk:* large; all four rounds of dressing around the village would need re-checking. Suggest starting with the mill and the tithe barn (outside the village core) if yes. `idea, not decided yet`.
4. **P4. Marauders working at the mill:** a "Task" post using the new grindstone and grain sacks (`ENEMY_LIFE_PLAN.md` lists "mill" for tasks). *Why:* "raider-held mill" becomes something you see. *Changes:* a new entry in `enemy_post.gd` `PROPS` (AI code) and props whose file names enemies search for. *Risk:* AI change, naming rule, `posts_check`. `idea, not decided yet`.
5. **P5. Bandits picking through the burned hamlet** (the zone plan's "Bandits are picking through it"): Task posts kneeling at the new dropped tools and pottery. Same changes and risks as P4. `idea, not decided yet`.
6. **P6. Move Hobb's lookout to the hollow's rim,** as the zone plan wanted ("a lookout on the rim"), out of the mill yard. *Why:* it currently hides the mill from the lane (weakness 10) and isn't at the hollow. *Changes:* moves a structure that may carry an enemy post. *Risk:* layout and encounter change. `idea, not decided yet`.
7. **P7. A real ramp into the Knights' yard in the gap** (weakness 3), if the TD considers the ground under an enemy post a layout matter. `idea, not decided yet`.
8. **P8. Clear a small glade at the barrow** so the mound and stones read from the approach, and replace the capsule stones with weathered slabs. *Why:* landmark 5 of the zone plan is invisible today. *Changes:* tree removal round (150, -140); a site the owner reserved "used later" (2026-11-22). *Risk:* low technically; touches a reserved site. `idea, not decided yet`.
9. **P9. Who burned the hamlet, and who broke the bridge?** Both are ESTABLISHED as places (`DESIGN.md` 490) but their causes aren't written anywhere. Props in round 5 imply only "people ran". Recommend keeping both **OPEN** for now and not dressing in a cause (no faction gear among the ruins) until the owner picks one. If the owner wants a hint, it should be one consistent with the PROPOSED story thread in `ZONES_DESIGN.md` section 2. `idea, not decided yet`.
10. **P10. State the season.** The plants say early-to-mid summer; the new wheat stooks say late summer harvest. *Why:* future props (stooks, apples, leaf fall) need one answer. Suggestion: late summer (July-August), which fits hay, stooks, foxglove going to seed and full leaf. *Risk:* none in code. `idea, not decided yet`.
11. **P11. One long view from the bridge.** A permanent thin-fog corridor along the river so the mill wheel's silhouette and the tithe barn's roof show from the bridge (the zone plan's sightline). *Changes:* the approved day fog look, locally. *Risk:* perf (none, it's fog), mood (less murk). `idea, not decided yet`.

## Notes for the TD
- **N1. Routing.** This round: weakness 2 and the spike in 9 go to veg; 4 and 5 to light; 7 to arch; 1, 6 and the mist rows to the TD; 8 to veg or the TD. Not this round (read-only files): 3 (unless the TD takes it), the ribbon in 9 (`ground_ribbons.gd`), 10 (`lookout.tscn`). The canon flags go to props (Farm B comment and dressing, mill sheaves) and light (R5-3 lamp).
- **N2. Shot tool.** In `tests/visual_tithe_overhaul.gd`, after a `cam:` spot, later `at:` spots keep the free camera. Either reset to the player camera per spot or document "put `cam:` spots last".
- **N3.** The before shots in `shots/round5_before_*` don't cover the crag, the gap yard, the barrow or the Mill Lane ribbon; my `round5_audit_*` shots can serve as the "before" for those.

## Shot index (all in `docs/tithelands_overhaul/shots/`)
- Mill and weir: `round5_audit_mill_{day,night}`, `_weir_{day,night}`, `_weircross_{day,dusk,night}`, `_millyard_{day,dusk,night}`
- Mill Lane and farms: `_farms_{day,night}`, `_farmA_{day,dusk,night}`, `_lane_green_{day,dusk,night}`
- Burned hamlet: `_hamlet_{day,night}`, `_hamlet_n_{day,dusk,night}`
- Bridge and towpath: `_bridge_{day,night}`, `_bridge_road_{day,dusk,night}`, `_towpath_{day,night}`, `_river_high_day`
- Ford and tithe barn: `_ford_{day,night}`, `_barn_{day,night}`
- Watchtower Crag and East Lane: `_crag_{day,night}`, `_crag_gate_{day,dusk,night}`, `_crag_track_{day,dusk,night}`, `_eastlane_{day,night}`
- Knight's Gap and outpost: `_gap_{day,night}`, `_gap2_{day,dusk,night}`, `_gap_high_day`, `_outpost_s_{day,night}`
- Chapel and barrow: `_chapel_{day,night}`, `_chapel_cam_{day,dusk,night}`, `_barrow_{day,night}`, `_barrow_cam_{day,dusk,night}`, `_barrowfar_{day,dusk,night}`
- East Woods: `_eastwoods_{day,night}`, `_greenwood_{day,dusk,night}`
