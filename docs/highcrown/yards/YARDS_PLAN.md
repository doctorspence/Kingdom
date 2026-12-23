# Highcrown's yards: what goes where

**Status: PLAN, waiting for the owner's approval (2026-12-23). Nothing in the game has changed.**
Maps: `YARDS_MAP_BAILEY.png` (lower yard) and `YARDS_MAP_WARD.png` (upper yard). Numbers below match the maps.
How it looks today: `before_bailey.jpg`, `before_ward.jpg`.

## What is wrong today
1. **The ground is a lawn.** Both yards are green grass right up to the walls. Hundreds of men, horses and carts would have worn it to mud and stone.
2. **No streets.** Only the King's Way (gate to gate) is drawn. No door is joined to any other door.
3. **Nothing says what a place is for.** The smithy is an empty roof with smoke coming out of it: no forge, no anvil. The stables hold bare partitions. The "Well Court" guards have no well.
4. **No water, no kitchen, no bakery, no latrine.** A garrison could not live here a day.
5. **The leftovers are scattered evenly**: a cart here, a crate there, so every corner looks the same.
6. **Raw rock** shows on both sides of the ramp up to the Great Hall, the grandest approach in the castle.

## The idea
A castle yard is a small working town. Things sit where the work needs them, so the plan follows five chains:

| Chain | How it runs on the map |
|---|---|
| **Bread and ale** | Granary > bakehouse (8) and brewhouse (9), sharing firewood (13), with the well (10) in front > mess hall > garrison kitchen (11) |
| **Horses** | Hay barn (31) > stables (30) > well and troughs (32) > paddock (33) > muck heap (34); farrier (29) between smithy and stables |
| **War** | Charcoal and iron (28) > smithy (27) > armoury > bowyer (38) > archery lanes (5); bolts and stone shot (23, 26) at the foot of the two stairs to the wall ballistae |
| **Building** | Timber (21) > saw trestle (20) > carpenter (19) > engine yard (22); masons (41, 42) beside the broken wall they are mending (43) |
| **The lord's table** | Hen yard (53), garden (54), orchard (55), fishpond (56), dovecote (57) > kitchen (47) and its well (49) > covered way (48) > Great Hall |

Rules used to place things:
- **Fire stays away from hay and grain:** at least 10 m between a forge or oven and the granary, stables or hay barn.
- **Dirt goes downhill and out:** latrines (15, 66) and the refuse chute (69) hang over the ditch and the Midden, which is already the castle's rubbish pit.
- **Smells sit together** in the south-east: kennels, pens, slaughter, muck. The noble wing is as far from them as the castle allows.
- **The keep stands clear.** Nothing is built against it, because attackers could hide there.
- **The lower yard is rough, the upper yard is cared for:** mud, noise and animals below; paving, gardens and graves above.

## The ground (this does the most work)
- Cobbled streets with stone gutters on the main lines, trampled mud on the side paths, straw at the stables, sawdust, soot and flour at the workshops.
- Grass survives only along wall feet, in the gardens, the orchard and the graveyard.
- Late summer, kept dark: spoiled cabbages, rotting apples, puddles. Nothing warm or cheerful.

## What stays exactly as it is
- Every wall, stair, door, lock, chest, shrine, secret and boss arena.
- **Every enemy and patrol.** Many now make sense where they stand: the drill squad faces the practice posts, the recruits are at the forge, the well guards have a well.
- **The fights' cover keeps its place and size** but becomes something real:

| Today | Becomes |
|---|---|
| Crate stack by the archery lanes (34, 8) | spare straw targets |
| Wagon row (-50, 24) | timber wagons for the carpenters |
| Wagon row (50, 44) | supply carts waiting to be counted |
| Wagon row (74, 14) | armoury wagon and scrap iron |
| Crate stack (-108, 22) | flour and grain sacks on pallets |
| Crate stack (110, 20) | the masons' stone blocks |
| Crate stack (78, 60) | feed bins and hay |
| Low wall (-104, 36) | wall of the weapon-cleaning place |
| Low wall (-44, -49) | wall of the healing-herb garden |
| Low wall (40, -78) | wall of the wash yard |
| Crate stack (26, -84), (-80, -60) | firewood stack; infirmary stores |

Six small loose props (a barrel group, a crate stack, two spear racks, two carts) shift 1 to 6 m to fit.

## New things to build
- **12 new buildings:** bakehouse, brewhouse, garrison kitchen, barracks latrine, hay barn, slaughter shed, Great Kitchen, wash-house, dovecote, wood store, infirmary, ward latrine.
- **6 new open sheds** (carpenter, tally shelter, charcoal store, farrier, bowyer, masons' lodge) and the covered way.
- They are **outsides only**: shut doors, lit windows, smoke. You cannot go in.
- **Already made, reused:** the outpost's forge tools, workbenches, hay, troughs, saddles, carts, barrels, clothes lines, hen coop, garden beds, market sacks; the logging camp's saw trestle; the siege tents and ballista.
- **New models needed:** wells, ovens and chimneys, vats, practice posts, tilt target, straw targets, pillory, scaffold hoist, apple trees, yews, beehives, herb beds, fishpond.

## Things to watch when building
- **Enemies have no path map.** They walk straight and step round what blocks them. Compact buildings are fine; long fences could trap them. Every pen gets wide gateways and is tested with a chase.
- **Hidden passage (59):** the open stairwell south of the Noble Wing would be covered by a wood store. The way in and out must not change.
- **Frame rate:** the bailey view already draws about 2,200 pieces. New work is merged into the castle's baked meshes, small props fade with distance, and new fires cast no shadows. Measured before and after each stage.

## Order of work (each stage is shown to the owner)
1. **Ground and streets**, both yards, and the ramp walls (44).
2. **Bailey, west half:** 3 to 23.
3. **Bailey, east half:** 1, 2, 24 to 43.
4. **Inner Ward:** 45 to 70.
5. **Life:** smoke, fire glow, flies, crows, hammer and animal sounds; then a full test of routes, enemies, co-op and frame rate.

## Questions for the owner
1. **Horses and farm animals.** The game has no models for them. Suggested: build the stables and pens to look just used (tack, hay, muck, sounds) now, and make animals as a separate job.
2. **The justice ground (40)**, a pillory, whipping post and empty iron cage east of the Drill Court, where the whole garrison sees it. It shows how the Order rules. Suggested: keep, with no bodies.

## How the plan was checked
`yards_plan.py` holds every position. It tests each piece against the built castle (walls, doors, stairs, gates, routes on the ground, enemies, closed patrol loops, shrines, chests, cover, streets, fire distances) and draws the maps from the same numbers. Result: 0 problems.
It checks positions on paper only. It does not test chasing enemies, jumping or frame rate; those are tested in the game at each stage.

```
Godot_console --headless --path . --script res://docs/highcrown/yards/dump_layout.gd -- layout.json
python docs/highcrown/yards/yards_plan.py layout.json
```
Pictures of the yards in the game: `tests/visual_yards.gd` (how to run is at the top of the file).

## Preview pictures (rough stand-ins, not in the game)

`preview/` holds before and after pictures. `tests/yards_preview.gd` puts rough versions of this plan into the castle only while
`tests/visual_yards.gd` runs with `preview`; the game never loads it. It reads `yards_plan.json`, exported from `yards_plan.py`.
The pictures are brightened, and the ones from above have the fog switched off. Enemies are removed.
