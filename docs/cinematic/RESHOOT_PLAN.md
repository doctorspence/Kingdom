# Opening cinematic: reshoot plan (December 2026)

*Written by world-designer on 2026-12-10 for the lead, who implements it in `game/cinematic/intro_route.gd` and `tools/narrate_intro.py`. Nothing here is built yet. Every key was checked against the layout files and against free-camera pictures taken in the live world (listed at the end). Positions are in each zone's own metres, as in the route file. Canon labels follow `WORLD_BIBLE.md`.*

## 1. What changes, in short

| Baseline problem | Fix in this plan |
|---|---|
| 8-14 s: tunnel walls fill the frame | The crypt shot now stays inside the Crypt Hall. It is a straight dolly back up the hall's centre line, with the Hollow Templar centred the whole time. The sewer shot is one straight 30 m flooded drain with figures standing in it. Total tunnel time is now under 2 s. |
| 22 s: the Great Hall exit looks back past a barrel | The hall is shot straight down the centre aisle (carpet, tables, pillars, Aldous before the throne), so the door is framed dead centre. Outside, the camera passes 2 m beside the Inner Gate guards with a brazier on each side. It fades out inside the Rule Gate's dark passage. |
| A daylight dip at the village (it broke the "dips only in dark places" rule) | Gone. From the Rule Gate to the player's shoulder is **one unbroken shot**. The only dips left are in the crypt stair, the drain and the Rule Gate passage. |
| 42 s: the camera flies through a hedgerow bush | A bush (top at about y 21) stands on the old x 0 line at Tithelands z 62-70. The camera now has keys every 10-12 m that follow the ground, and flies 4.8-5.0 m up from z 44 to z 76 (y 23.9 over the bush). The old 86 m gap between keys let the hills rise above the camera. |
| Thin siege camp | The camera flies low (h 3.4-4.4) past the parts of the camp that are on the road: the Bridgehead trio, the braziers, the palisade gap, the Checkpoint sergeant and the funnel. The ground rise at the zone's south edge (z 206-229) then gives a natural crane-up over the camp. The camp's fires and tents stand 36-90 m off the road, which is a dressing limit, not a camera one (see open questions). |
| New Tithelands work barely seen | The run now goes through the outpost village and the Knight's Gap defile, down to the river cliffs and the broken bridge (the Knights' road patrol stands on it), and up the valley. It slows past the framing dead trees, the timber stack, the smoking cottages and the great oak. It lands on the framed first view (shrine, oak, dead trees, road north, VillageE). |
| The bailey was skipped | The road shot starts in the Rule Gate passage, so it now shows the Rule Gate guards, the bell-ringer, both drill squads, the ramp checkpoint, the Yard Gate, Odo Vane in the Gate Yard, and the archers over the Great Gate. |

**Length:** about 49.4 s (crypt 7.4, sewers 4.0, keep 5.8, road 32.2). My estimate comes from the key distances and the speed and ease rules in `intro_cinematic.gd`. Measure it with `visual_intro speeds`. To get closer to 52 s without touching the owner's speeds, raise the road shot's `ease_end` from 85 to 100, which adds about 1.5 s to the slow landing.

**Speeds (owner's rules kept):** 8 m/s indoors after a very slow start on the Templar (0.6 m/s, building up over 16 m). Outdoors it is 22 m/s: the road shot builds from 8 to 22 over its first 24 m so the hand-over from indoors feels continuous, then slows only into the player (85 m, down to 2 m/s). Nothing stops and nothing slows mid-route. Outdoors the look direction is fixed (north, `look_player`), so there is no yaw at all. Indoors the yaw stays within a few degrees, because every shot runs on a straight centre line.

**Rain** is unchanged (it rains from the Great Hall's south door onward and keeps raining at game start).

## 2. The keys, ready to paste into `shots()`

Same variables as now: `d = -6.0` (Depths floor), `s = -1.0` (sewer floor), `k = 24.0` (inner castle floor), `nan = NAN`.

### Shot 1: crypt (0-7.4 s)
The Hollow Templar stands motionless at the south end of the Crypt Hall. The camera starts 3.5 m in front of him at chest height and backs straight north up the hall's centre line (x -68.4) with him always centred: every key aims at him, so there is no yaw at all. At z -25.5 it rises to 3.3 m over the floor and passes 1.2-1.5 m above the Cleanser at z -26 and between the two Drowned at z -30.2. They slide into frame from below and stand between the camera and the Templar, with the tombs and green braziers either side. It backs out through the north door into the dark Crypt Stair and dips to black there. At the door it is 2.8 m up, so the Templar still shows over the Cleanser's head. Pitch drifts from +3 to -3 degrees over the whole shot.

```gdscript
{
	"name": "crypt", "zone": "highcrown", "speed": 8.0, "ease_start": 16.0, "ease_from": 0.6, "pre": 0.4, "fade_in": 0.5, "fade_out": 0.6,
	"keys": [
		[-68.4, d, -19.0, 0.0, {"look": Vector3(-68.4, -4.1, -15.5), "h": 1.7, "fov": 58.0}],
		[-68.4, d, -22.0, 0.0, {"look": Vector3(-68.4, -4.1, -15.5), "h": 2.2}],
		[-68.4, d, -25.5, 0.0, {"look": Vector3(-68.4, -4.1, -15.5), "h": 3.3}],   # over the Cleanser (-68.4, -26)
		[-68.4, d, -31.0, 0.0, {"look": Vector3(-68.4, -4.1, -15.5), "h": 3.3}],   # between/over the two Drowned (z -30.2)
		[-68.4, d, -36.5, 0.0, {"look": Vector3(-68.4, -4.1, -15.5), "h": 3.1}],
		[-68.4, d, -40.6, 0.0, {"look": Vector3(-68.4, -4.1, -15.5), "h": 2.8}],   # the north door (3.2 wide)
		[-68.4, d, -46.0, 0.0, {"look": Vector3(-68.4, -4.1, -15.5), "h": 2.5}],   # in the dark Crypt Stair: fade out
	],
},
```
Idling: the Hollow Templar (`enemy_hc_vigil_knight`, (-68.4, -15.5)); the Crypt pack: a Cleanser (-68.4, -26.0) and two Drowned (-67.0 / -69.7, -30.2). The 1.2 s hold for the Templar (`HOLD_*`) still applies: the first frame has him in clear view.

### Shot 2: sewers (7.4-11.4 s)
The Culvert Chamber and the long drain toward the gorge (CulvertsA, a straight run along z 46.8). The camera starts in the chamber's east doorway, looking west into the flooded chamber, where two Drowned stand in the water. It backs east down the drain. At x 125-127 it passes 0.7 m over the heads of two Bleachers standing in the water. The tunnel is 3.6 m high, too narrow to go round them. They then stand lit by the wall torches as the drain recedes behind them. It dips to black at x 144.5, still in the dark: the gorge daylight starts at about x 148.

```gdscript
{
	"name": "sewers", "zone": "highcrown", "speed": 8.0, "pre": 0.2, "fade_in": 0.6, "fade_out": 0.6,
	"keys": [
		[114.0, s, 46.8, 0.0, {"look": Vector3(104.0, 0.4, 46.8), "h": 1.8, "fov": 66.0, "lag": 14.0}],
		[120.0, s, 46.8, 0.0, {"h": 2.3, "lag": 14.0}],
		[126.0, s, 46.8, 0.0, {"h": 2.5, "lag": 14.0}],    # over the two Bleachers (x 125.0 / 126.8)
		[131.0, s, 46.8, 0.0, {"h": 2.4, "lag": 14.0}],
		[138.0, s, 46.8, 0.0, {"h": 2.1, "lag": 14.0}],
		[144.5, -0.25, 46.8, 0.0, {"h": 1.9, "lag": 14.0}],  # the floor ramps up toward the mouth here: explicit floor, NOT nan (nan = the ground ABOVE the tunnel)
	],
},
```
Idling: two Drowned (CulvertChamber pack, (106.8 / 109.4, 45.1)) and two Bleachers (CulvertLurkers, (125.0 / 126.8, 46.6)).
Not used: the Cistern. Shot from its east or north door it is very dark and the camera would start facing a wall 2 m away (pictures `sA1`-`sA3`, `sB1`). The drain reads far better (`sD3`, `sD4`, `sD5`).

### Shot 3: keep (11.4-17.2 s)
The Great Hall, straight down its centre aisle (x 0, on the red runner, between the benches at x ±3.15 and the pillars at x ±7.3). The camera starts 6 m in front of Aldous Grey, who stands before the throne and the great red-cross banner. It backs south past the chandeliers and long tables and out of the south door, which stays framed dead centre. On the Rule Gate ramp it eases 2.4 m east, enough to pass 1.6 m beside the two Inner Gate zealots (z -15) and the crossbowman (z -20). They face south, so they are seen face-on, with the lit hall door behind them and a brazier either side (x ±5.4, z -21.6). It fades out inside the Rule Gate's dark passage. The last four keys have explicit aims, so the camera does not tilt up the ramp: pitch settles at about +5 degrees.

```gdscript
{
	"name": "keep", "zone": "highcrown", "speed": 8.0, "pre": 0.2, "fade_in": 0.7, "fade_out": 0.6,
	"keys": [
		[0.0, k, -48.0, 0.0, {"look": Vector3(0.0, 25.8, -54.0), "h": 1.9, "fov": 64.0, "lag": 16.0}],   # Aldous at (0, -54)
		[0.0, k, -40.0, 0.0, {"h": 2.0, "lag": 16.0}],
		[0.0, k, -32.0, 0.0, {"h": 2.1, "lag": 16.0}],
		[0.0, k, -26.0, 0.0, {"h": 2.2, "lag": 16.0}],   # the south door (6 wide)
		[1.6, nan, -21.0, 0.0, {"h": 2.4, "look": Vector3(0.0, 25.8, -40.0)}],
		[2.4, nan, -15.0, 0.0, {"h": 2.5, "look": Vector3(0.5, 24.8, -34.0)}],   # 1.6 m beside the Inner Gate zealots (x ±0.8)
		[1.6, nan, -9.5, 0.0, {"h": 2.5, "look": Vector3(0.3, 23.0, -28.0)}],
		[0.8, nan, -5.0, 0.0, {"h": 2.4, "look": Vector3(0.2, 21.6, -24.0)}],    # inside the Rule Gate passage (x -3..3): fade out
	],
},
```
Idling: Aldous Grey (`enemy_hc_aldous_grey`, (0, -54)); the Inner Gate pack, two zealots (±0.8, -15) and a crossbowman (0, -20), on watch facing south.

### Shot 4: road (17.2-49.4 s), one unbroken shot to the player
Fixed look north (`look_player`), with `look_down` raised from 2.5 to 4.0 (pitch about -7.6 degrees). That is closer to the player camera's -15 degrees, so the tilt into the hand-over is smaller and only happens over the last 13 m at walking speed. The keys follow the ground (`nan`) every 8-14 m. The heights are set from measured ground heights and enemy positions.

```gdscript
{
	"name": "road", "zone": "highcrown", "speed": 22.0, "ease_start": 24.0, "ease_from": 8.0,
	"ease_end": 85.0, "ease_to": 2.0, "look_player": true, "look_down": 4.0,
	"pre": 0.2, "fade_in": 0.6, "fade_out": 0.0,
	"keys": [
		# The Rule Gate passage (dark) and the Outer Bailey.
		[0.0, nan, -3.5, 0.0, {"h": 3.0, "fov": 68.0}],
		[0.0, nan, 1.0, 0.0, {"h": 4.0}],     # over the Rule Gate guards (zealots ±0.8, heads y 16.8; camera y 19.0)
		[0.0, nan, 6.0, 0.0, {"h": 4.2}],     # over the Bell-ringer (0, 6)
		[0.0, nan, 16.0, 0.0, {"h": 4.0}],    # between the two drill squads (W at x -14, E at x +15)
		[0.0, nan, 26.0, 0.0, {"h": 4.0}],
		[0.0, nan, 36.0, 0.0, {"h": 4.0}],    # over the ramp checkpoint (zealots ±0.8, crossbowman at z 30)
		[-1.0, nan, 44.0, 0.0, {"h": 3.8}],
		[-2.0, nan, 52.0, 0.0, {"h": 3.4}],   # down the yard ramp, through the Yard Gate (x -3..3; the opening's top is about y 12, camera y 10.4)
		# The Gate Yard: over and beside Odo Vane (0, 65), who idles and wanders a little.
		[-2.0, nan, 60.0, 0.0, {"h": 4.4}],
		[-2.0, nan, 68.0, 0.0, {"h": 4.6}],   # camera y 10.6, his head about 9
		[-1.4, nan, 76.0, 0.0, {"h": 3.2}],
		# Under the Great Gate (dark passage), over the drawbridge, through the barbican.
		[0.0, nan, 84.0, 0.0, {"h": 2.6}],
		[0.0, nan, 92.0, 0.0, {"h": 2.6}],
		[0.0, nan, 99.0, 0.0, {"h": 2.8}],
		[0.0, nan, 104.0, 0.0, {"h": 3.4}],   # over the Bridgehead's three zealots (heads y 7.8, camera y 9.4)
		[0.0, nan, 112.0, 0.0, {"h": 3.2}],   # the barbican gate: its opening is only about 4.4 m high
		# The siege lines.
		[0.0, nan, 124.0, 0.0, {"h": 3.4}],
		[0.0, nan, 135.0, 0.0, {"h": 3.6}],   # the palisade gap (x ±12.6, barricades at ±7.2); the trench patrol's crossbowman crosses here
		[0.0, nan, 145.0, 0.0, {"h": 3.8}],
		[0.0, nan, 154.0, 0.0, {"h": 4.0}],   # over the Checkpoint sergeant (0, 153); its crossbowman at (4, 160)
		[0.0, nan, 166.0, 0.0, {"h": 4.2}],
		[0.0, nan, 180.0, 0.0, {"h": 4.4}],
		[0.0, nan, 194.0, 0.0, {"h": 4.4}],
		[0.0, nan, 206.0, 0.0, {"h": 4.2}],   # from here the ground climbs 13 m to the zone edge: the camp drops away below
		[0.0, nan, 214.0, 0.0, {"h": 4.0}],
		[0.0, nan, 222.0, 0.0, {"h": 4.0}],
		# The Tithelands (world metres): the outpost's north gate (Highcrown z 229 = Tithelands z -183).
		[0.0, nan, -183.0, 0.0, {"zone": "tithelands", "h": 3.4}],
		[0.0, nan, -174.0, 0.0, {"h": 3.4}],  # under the gate's beam, over the gate zealots (heads y 27.2, camera y 28.8)
		[0.0, nan, -164.0, 0.0, {"h": 4.0}],
		[0.0, nan, -150.0, 0.0, {"h": 4.0}],  # market (W) and inn (E), a Knight pair at each
		[0.0, nan, -136.0, 0.0, {"h": 4.0}],
		[0.0, nan, -124.0, 0.0, {"h": 4.0}],  # Knight's Gap: the defile between the two hills
		[0.0, nan, -112.0, 0.0, {"h": 4.0}],  # over the outpost patrol (three zealots, z -116)
		[0.0, nan, -100.0, 0.0, {"h": 4.0}],
		[0.0, nan, -86.0, 0.0, {"h": 4.0}],
		[0.0, nan, -72.0, 0.0, {"h": 4.0}],
		[0.0, nan, -58.0, 0.0, {"h": 4.0}],   # the tithe barn on the right
		[0.0, nan, -44.0, 0.0, {"h": 4.0}],
		[0.0, nan, -30.0, 0.0, {"h": 4.0}],
		[0.0, nan, -18.0, 0.0, {"h": 3.8}],
		[0.0, nan, -9.0, 0.0, {"h": 3.6}],
		[0.0, nan, -4.0, 0.0, {"h": 4.5}],    # over the Knights' road patrol on the broken bridge (heads y 7.9, camera y 10.2)
		[0.0, nan, 2.0, 0.0, {"h": 5.4}],     # over the river (ground 4.45): camera y 9.85
		[0.0, nan, 8.0, 0.0, {"h": 4.0}],
		[0.0, nan, 15.0, 0.0, {"h": 3.8}],
		[0.0, nan, 24.0, 0.0, {"h": 4.0}],
		[0.0, nan, 34.0, 0.0, {"h": 4.4}],
		[0.0, nan, 44.0, 0.0, {"h": 4.8}],
		[0.0, nan, 56.0, 0.0, {"h": 5.0}],
		[0.0, nan, 66.0, 0.0, {"h": 5.0}],    # over the bush at x 0..3, z 62-70 (the 42 s problem)
		[0.0, nan, 76.0, 0.0, {"h": 4.8}],
		# The last stretch, relative to the player (x to the right, y over the ground, z behind the back).
		# The player stands at about world (-2.8, 120.4), so x 2.8 here is world x 0.
		[2.8, 4.0, -34.0, 0.0, {"zone": "player"}],   # world (0, 86.4): 7 m clear of the west framing dead tree (-7, 86)
		[1.4, 3.4, -22.0, 0.0],                        # world (-1.4, 98.4): between the dead trees, under the great oak's edge
		[0.0, 3.2, -10.0, 0.0],                        # passes about 1 m over the player's head
		[0.0, 0.0, 0.0, 0.0, {"cam": true}],
	],
},
```
Idling, in order:
- Rule Gate guards (2 zealots, z 1), the Bell-ringer (0, 6), DrillSquadW (3 recruits and a zealot, (-14, 16)), DrillSquadE (2 zealots and a Cleanser, (15, 26)), the ramp checkpoint (2 zealots and a crossbowman, z 30-36).
- Odo Vane (Gate Yard boss, (0, 65)), the Yard Bows on the yard walls (x ±18, y 20), the Gate Bows over the Great Gate (x ±6.9, y 38), the Wall Bows (x ±45, y 34).
- The Bridgehead (3 zealots, z 104), the ballista crossbowmen (x ±30.6, z 126), the trench patrol's crossbowman (crossing the road at z 130), the Checkpoint sergeant (z 153) and crossbowman (4, 160). In the fog at the far sides: the CampFire recruits (-54, 152), the EngineCrew (-63, 170), the RoadPicket (62, 172) and the kennel dogs (86, 156).
- In the outpost: the gate zealots and crossbowmen (z -177 to -175), the Checkpoint Knights (-20, -170) and (19, -167), the Market (-12, -148), Inn (14, -148) and Forge (-36, -151) pairs, the Gap watch (z -132) and the outpost patrol (z -116).
- In the valley: a Knight at (6, -62), the road bandits (10, -82), the barn marauder (13, -46), the Knight by the barn (8, -28), the ford camp marauders (27, -31.5), the Knights' road patrol on the bridge (three zealots, z -4), the bridge marauder (10, 14), the gaunt hounds on their road beat (5, 32), the RoadMid marauder (6, 46), and the Farms and HamletRoad marauders (-40, 92) and (-52, 96) at the left of the last frames.
- Faction fights cannot start on camera: they need a player within 70 m, and the player stands at z 120. The road patrol waits until a player comes within 45 m.

## 3. Things the lead should check when building it
1. Run `visual_intro walls` on the new route. It checks collision only, so bushes and branches need eyes: run `sheets 0 50 1`. The tightest spots are:
   - the outpost gate's beam (world z -176, camera y 28.8);
   - the barbican gate (Highcrown z 112, camera y 9.0 under a lintel at about y 10.2);
   - the Yard Gate (z 54);
   - the crypt's north door (z -40.7, h 2.8).
2. Re-time the voice from the measured windows (`visual_intro speeds` prints `windows:`). My estimate is `crypt=7.40,sewers=4.02,keep=5.76,road=32.20`.
3. The player key `x` assumes the start spot at world x -2.8 (measured: player (-2.8, 26.18, 120.4), camera (-2.68, 28.66, 123.30), pitch -15 degrees, fov 58). The player keys are relative, so another spawn spot still works.
4. The `nan` rule: never use `nan` for an underground key (it returns the land surface above the tunnel). Every key in shots 1-2 has an explicit floor.
5. Found while measuring (not cinematic problems, but they show in the outpost; for `ai-programmer` / `environment-artist`):
   - The two outpost gate-tower crossbowmen (`GateTowerBowW/E`, marker y 18.55) stand about 7 m under the ground (ground y 25.4 since the relief pass). They are buried, so the "archers on walls" beat at the village gate is missing.
   - A `bandit_sword` was at Tithelands (-67.5, -12.0, -109.5), about 40 m under the Knight's Gap west hill.

## 4. Voice-over (replaces `SCRIPT` in `tools/narrate_intro.py`)

Canon check (WORLD_BIBLE.md):
- **ESTABLISHED, safe to say:** the White Knights claim to keep order; they are a military and religious order; ivory is their look; players are outsiders who belong to neither faction at character creation; Highcrown lies north of the start.
- **Not said:** what the crypt is for (burial place for the Order: PROPOSED), what the green glow is (OPEN), anything about the shrines (OPEN) or forbidden magic.

| Current line | Decision | Why |
|---|---|---|
| "Beneath Highcrown, something is kept." | **Keep** | Says nothing about what or why: the crypt's purpose stays open. The owner has heard and accepted take B. |
| "Every castle has its drains. Not all that lies in them is dead." | **Trim** to "Not all that lies below is dead." | The sewer shot is now 4 s; the first sentence was filler. It stays true to the picture (Drowned, and living Bleachers, in the water) and does not explain the Drowned. |
| "Above, the White Knights keep their vows in clean ivory." | **Keep** | ESTABLISHED: a religious-military order dressed in ivory; the irony fits "public image versus behaviour". |
| "They call it order." | **Keep** | ESTABLISHED (they claim to preserve order). Lands on the Rule Gate guards and the drill court. |
| "Order has walls. Order has crossbows." | **Keep, retimed** | Now lands under the Great Gate (archers overhead), over the drawbridge and into the barbican. |
| "You never knelt. No banner will claim you." | **Trim the tense** to "No banner claims you." | "Will claim" predicts the future, but the bible keeps that open: the outpost Knights can be won over later, and Shobek and Kimbah become allies. Present tense is true at character creation. |
| "The road north is waiting." | **Keep** | Lands as the camera settles on the player, who faces north toward the outpost and Highcrown. |

The camp, outpost, Gap and bridge (about 26-38 s) are deliberately silent. The picture carries them, and the brief asks for a short, spare voice.

```python
SCRIPT = [
    ("crypt",   1.3, [("Beneath Highcrown,", 0.84, 0.45, -1.0), ("something is kept.", 0.76, 0.0, -2.0)]),
    ("sewers",  0.5, [("Not all that lies below", 0.82, 0.30, -2.0), ("is dead.", 0.70, 0.0, -1.0)]),
    ("keep",    0.5, [("Above, the White Knights keep their vows", 0.88, 0.15, 0.5), ("in clean ivory.", 0.78, 0.0, -0.5)]),
    ("road",    1.0, [("They call it order.", 0.76, 0.0, 0.0)]),
    ("road",    6.0, [("Order has walls.", 0.86, 0.60, 0.5), ("Order has crossbows.", 0.80, 0.0, 1.0)]),
    ("road",   21.5, [("You never knelt.", 0.76, 0.70, 1.5), ("No banner claims you.", 0.84, 0.0, 0.0)]),
    ("road",   28.8, [("The road north", 0.78, 0.25, 0.0), ("is waiting.", 0.68, 0.0, -0.5)]),
]
```
Where each line falls (estimated): 1.3 s Templar close-up, the camera still crawling. 7.9 s the drain. 11.9 s Aldous and the hall. 18.2 s out of the Rule Gate. 23.2 s under the Great Gate and into the barbican. 38.7 s climbing out of the river valley. 46.0-48.6 s the last metres onto the player's shoulder (the hand-over is at about 49.4 s; the tool cuts the file at total - 0.15 s).

Subtitles for `SUBTITLES` (approximate; take the exact begin and end times from the narration tool's printout):
```gdscript
const SUBTITLES := [
	[1.3, 4.7, "Beneath Highcrown, something is kept."],
	[7.9, 10.4, "Not all that lies below is dead."],
	[11.9, 16.0, "Above, the White Knights keep their vows in clean ivory."],
	[18.2, 19.9, "They call it order."],
	[23.2, 26.4, "Order has walls. Order has crossbows."],
	[38.7, 42.3, "You never knelt. No banner claims you."],
	[46.0, 48.7, "The road north is waiting."],
]
```

New lines I considered and left out, each **idea, not decided yet**:
- At the outpost gate, about 29.5 s: "Even their peace has a toll." (the checkpoint has a toll table). It hints at how the Knights treat travellers, which is a lore call for the owner.
- At the bridge, about 37 s: "The bridge is broken. The Knights still stand on it." It is literally true of the picture, but makes the voice busier.

## 5. Open design questions for the owner
1. **The siege camp from the road.** The camp's fires and tents (the camp fire at (-54, 152), the engine crew, the tents) stand 36-90 m off the road and vanish in the rain fog. Should the camera detour toward one, which means a sideways slide outdoors and breaks the straight-line rule? Or should a small soldiers' fire with two or three recruits be added beside the road at about Highcrown (±12, 180-190)? That is a layout change for `environment-artist` / `ai-programmer`; **idea, not decided yet**.
2. **The Great Hall fade-in.** The keep shot fades in on a lit hall, not in a dark place. All other dips are hidden in the dark. Is that acceptable, or should the keep shot start in the dark?
3. **The final tilt.** Outdoors the camera looks 7.6 degrees down and the player's camera 15 degrees, so the last 13 m tilt down by 7 degrees at walking speed. Should the whole road run at -15 degrees (no tilt, but more ground and less castle in frame)? Or should the lead add a per-key `look_down` in `intro_cinematic.gd`, which needs approval?
4. **The bailey and Odo Vane.** The road shot now includes the Outer Bailey and flies over and beside the Gate Yard boss (about 2 m to his side and 1.6 m above his head). Keep this, or start outdoors inside the Great Gate's dark passage as before (about 4 s shorter, Odo seen from afar)?
5. **The buried gate archers** (section 3.5): should they be fixed before the reshoot? The brief's "archers on walls" at the outpost currently rests on the zealots and crossbowmen standing at the gate.

## 6. Pictures taken for this plan
All in `C:\Users\reals\AppData\Roaming\Godot\app_userdata\Kingdom\shots\world\` (`spot_<name>.png`, 1280x720, free camera at the planned key positions and aims). The 2x2 contact sheets are in `C:\Users\reals\AppData\Local\Temp\claude\s\950274137984\scratchpad\sheets\` (scratch; may be cleared).
- Crypt: `c8` (opening frame), `c9` (over the Drowned), `w9` (north door), `c1`-`c7`.
- Sewers: `sD5` (start), `sD3`, `sD4` (the drain and the Bleachers), `sD6` (clearance over a Bleacher); rejected `sA1`-`sA3`, `sB1` (Cistern), `sD1`, `sD2`.
- Keep: `h9`/`h7` (start on Aldous), `h1`-`h3` (aisle), `h4`/`h5` (door, ramp), `h8`/`b0` (Rule Gate passage).
- Bailey and gates: `b1`-`b4`, `b5`/`b6`/`v1`-`v3` (Odo Vane), `o9`/`v4` (Great Gate), `o3`-`o5`, `o10` (barbican).
- Siege lines: `o6`, `v5`, `o11`, `o12`, `o7`, `o7b`, `o8`, `v6`, `b7`.
- Tithelands: `t1`, `w1` (outpost gate), `t2`, `t3`/`t18`/`t19` (Knight's Gap), `t4`, `t5`, `t17`, `w2`, `t12`, `t13`/`w3`/`t6` (Knights on the broken bridge), `w4`/`t7`/`t16` (river valley), `t8`, `t9`/`t14`/`t15`/`ts2` (the bush), `f1`, `w5`, `w8`, `w6`/`f3` (framing dead trees), `w7`/`f4`, `fin` (the player's own first view).

Measuring tool (scratch, not in the project): `C:\Users\reals\AppData\Local\Temp\claude\s\950274137984\scratchpad\tool\main.gd` and `spots.gd`. They take spot pictures with heights over the ground (`g4.0`), print ground heights (`G,zone,x,z`) and list the enemies in a rectangle (`E,zone,x0,z0,x1,z1`). Run with `--script <path>\main.gd` and the same `INTRO_PORT` / `INTRO_SHOTS` variables.
