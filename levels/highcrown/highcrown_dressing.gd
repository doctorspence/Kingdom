extends RefCounted
## Data for the castle's dressing (game/world/castle_dressing.gd): colours and light values.
## Owned by the environment agent. Stage 0 moved these out of CastleWorks without changing them
## (stage E3: the black-stone glow and the Reliquary's torches are now the shared toxic green, StoneGlow).

## Wall torches and sconces (tunnels, underground rooms).
const TORCH_COLOR := Color(1.0, 0.55, 0.28)
const TORCH_ENERGY := 2.4
## Torch colour per underground room name (anything else uses TORCH_COLOR).
const ROOM_TORCH := {}
## The flame you see on a torch or candle.
const FLAME_ALBEDO := Color(1.0, 0.7, 0.35)
const FLAME_EMISSION := Color(1.0, 0.55, 0.2)
const FLAME_ENERGY := 3.0
## Black stone (the vault's shelves, the Reliquary's caskets).
const BLACKSTONE_ALBEDO := Color(0.04, 0.03, 0.05)
const BLACKSTONE_EMISSION := StoneGlow.EMISSION
const BLACKSTONE_ENERGY := 0.45
## The carpet's gold braid.
const GOLD := Color(0.72, 0.55, 0.2)
## The warm light inside a hall, and the braziers' light.
const HALL_LIGHT_COLOR := Color(1.0, 0.6, 0.3)
const HALL_LIGHT_ENERGY := 3.2
const BRAZIER_LIGHT_COLOR := Color(1.0, 0.62, 0.3)
const BRAZIER_LIGHT_ENERGY := 1.8
const BRAZIER_LIGHT_RANGE := 10.0


# ---- stage E1: the upper castle (Great Hall, keep floors, Throne Hall, spire, Gorge Tower) ----

## Palette of the White Knights: ivory, dark red, tarnished gold, charcoal iron; the red cross pattee.
const IVORY := Color(0.88, 0.85, 0.76)
const PATTEE_RED := Color(0.62, 0.07, 0.08)
const GLASS_RED := Color(0.75, 0.10, 0.12)
const GLASS_BLUE := Color(0.14, 0.24, 0.72)
const GLASS_GOLD := Color(0.95, 0.68, 0.20)
const GLASS_ENERGY := 0.9

## Light budget (every light fades from 38 m, fully gone at 50 m, and casts no shadow): a hall or a
## keep floor gets 4 to 9 real lights; the rest of its fire is a lit flame you see (no light).
const LANE_CLEAR := 1.4
const FLOOR_LIGHT_COLOR := Color(1.0, 0.62, 0.32)
const FLOOR_LIGHT_ENERGY := 4.0
const FLOOR_LIGHT_RANGE := 13.0
const CHANDELIER_LIGHT_ENERGY := 2.4
const THRONE_LIGHT_ENERGY := 4.0
const THRONE_LIGHT_RANGE := 20.0
const SHRINE_LIGHT := Color(1.0, 0.78, 0.45)
const STAIR_LIGHT_ENERGY := 4.5
const STAIR_LIGHT_RANGE := 10.0

## Walk lines the dressing keeps 1.4 m clear (polylines in x, z). A prop with collision whose edge comes
## closer than LANE_CLEAR to one is left out (the dressing counts and prints what it dropped).
## Great Hall (floor 24): door to the dais, door to the grand stair and up it, dais to the back door.
const GH_LANES := [
	[Vector2(0, -26), Vector2(0, -59)],
	[Vector2(0, -28), Vector2(-11.5, -28), Vector2(-11.5, -45)],
	[Vector2(0, -58), Vector2(10, -58), Vector2(10, -67.5)],
]
## Keep floors by floor y (the stairs climb along x -8.6 and x 8.6; the doors are at x 0).
const KEEP_LANES := {
	24: [
		[Vector2(0, -72), Vector2(0, -75), Vector2(-8.6, -75), Vector2(-8.6, -92.5)],
		[Vector2(0, -78), Vector2(0, -84.5), Vector2(11.5, -84.5)],
	],
	35: [
		[Vector2(0, -72), Vector2(0, -91), Vector2(8.6, -92.5), Vector2(8.6, -77)],
		[Vector2(-8.6, -92.5), Vector2(0, -91)],
	],
	46: [
		[Vector2(8.6, -77), Vector2(0, -80), Vector2(-8.6, -77), Vector2(-8.6, -92.5)],
		[Vector2(0, -80), Vector2(0, -96)],
		[Vector2(0, -80), Vector2(3.0, -86.0)],
	],
	57: [
		[Vector2(-8.6, -91), Vector2(-8.6, -93.8), Vector2(-6.0, -93.8), Vector2(-6.0, -88), Vector2(-8.6, -76.5), Vector2(-9.4, -75.2)],
	],
}
## The Spire Walk (roof, y 78): a loop round the spire, from the turret door.
const ROOF_LANES := [
	[Vector2(-9.4, -75.2), Vector2(-8.5, -92), Vector2(8.5, -92), Vector2(8.5, -77), Vector2(-8.5, -77)],
]

## Noble Wing ground floor (doors: west at z -39.6, the secret south door at x 64.8) and its upper floor (30;
## the stair arrives at (55.1, -45.4); the Noble's Coffer stands at (61.2, -55.8)).
const NOBLE_LANES := [
	[Vector2(52.5, -39.6), Vector2(58.0, -39.6), Vector2(64.8, -34.0), Vector2(64.8, -29.0)],
	[Vector2(55.1, -34.0), Vector2(55.1, -45.4)],
]
const NOBLE_UPPER_LANES := [
	[Vector2(55.1, -45.4), Vector2(55.1, -50.0), Vector2(61.2, -55.8)],
]
## The Commandery (doors: west (27, -21), south (33, -16)).
const COMMANDERY_LANES := [
	[Vector2(26.0, -21.0), Vector2(33.0, -21.0), Vector2(33.0, -15.0)],
]

## Roof clutter walk lines: the Commandery roof (31.4: the timber stair's landing, the plank bridge to the Noble roof) and
## the Noble Wing roof (36.4: the bridge's end at the south-west corner to the Noble Tower's door).
const COMMANDERY_ROOF_LANES := [
	[Vector2(38.0, -21.9), Vector2(38.4, -25.4)],
	[Vector2(38.0, -21.9), Vector2(34.0, -21.9), Vector2(34.0, -18.5)],
]
const NOBLE_ROOF_LANES := [
	[Vector2(52.8, -31.5), Vector2(60.0, -45.0), Vector2(69.4, -57.0)],
]
