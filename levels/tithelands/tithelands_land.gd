extends RefCounted
## The Tithelands' land, as designed in ZONE1_OVERHAUL.md section 5.
## Meters, x = east, z = south (north is -z). The river's water is about 5.6 m
## high at the bridge; the village stands on a gentle rise to the south, the
## quarry scarp walls the west, Knight's Gap pinches the road in the north,
## Watchtower Crag and the East Woods fill the east.
##
## Read by SculptedTerrain (see game/world/sculpted_terrain.gd), which bakes
## it into the ground mesh. Change numbers here, then reload the scene.

var noise: FastNoiseLite

## The White Knights Outpost: its pads, yards, road and moat are added in _init().
const OL := preload("res://levels/tithelands/outpost_layout.gd")
## The hay standing in the village (overhaul/dressing_village.gd): (x, z, radius). No bush or weed grows into it.
const HAY_CLEAR: Array[Vector3] = [Vector3(22.0, 86.0, 1.8), Vector3(19.2, 88.0, 1.5), Vector3(19.8, 84.0, 1.5), Vector3(25.6, 89.2, 1.4)]

# ---- the river: points west to east; each point has a half width, a depth,
# a water level and how wide its banks slope (small = steep gorge banks).
var river := {
	"points": PackedVector2Array([
		Vector2(-186, -44), Vector2(-150, -34), Vector2(-122, -14), Vector2(-104, -6),   # mill pond above the weir
		Vector2(-95.5, -6.6), Vector2(-92.5, -7.4),                                  # the weir: a short drop (Mill Lane crosses here)
		Vector2(-84, -10), Vector2(-66, -16), Vector2(-42, -4), Vector2(-20, 6),
		Vector2(0, 2),                                                              # the broken bridge
		Vector2(20, -8), Vector2(40, -14),                                          # the ford: wide and shallow
		Vector2(62, -8), Vector2(84, 6), Vector2(106, 2), Vector2(128, -8),         # into the gorge under the crag
		Vector2(152, -4), Vector2(186, 8)]),
	"half_widths": PackedFloat32Array([5.0, 5.0, 5.5, 6.5, 6.0, 5.5, 5.0, 5.0, 5.0, 5.0, 5.0, 6.0, 8.5, 5.5, 5.0, 4.0, 3.8, 4.5, 5.0]),
	"depths": PackedFloat32Array([1.3, 1.3, 1.2, 1.1, 0.6, 0.5, 0.9, 1.2, 1.3, 1.2, 1.1, 0.9, 0.45, 1.1, 1.3, 1.6, 1.7, 1.5, 1.4]),
	"levels": PackedFloat32Array([6.9, 6.85, 6.8, 6.75, 6.72, 6.0, 5.92, 5.85, 5.75, 5.65, 5.6, 5.5, 5.4, 5.3, 5.2, 5.0, 4.7, 4.4, 4.2]),
	"banks": PackedFloat32Array([3.0, 3.0, 3.5, 4.0, 4.0, 4.0, 4.0, 3.0, 3.0, 4.0, 5.0, 6.0, 9.0, 3.5, 3.0, 2.5, 2.0, 3.0, 3.5]),   # small = the land breaks off in a low cliff (see _relief)
}

# ---- roads: control points (curved through), width, shoulder (how far the
# ground blends back to the land), ditch depth (main road only).
var roads := [
	{  # The Tithe Road: south edge, the village green, down to the broken bridge, the tithe barn, Knight's Gap, north to Highcrown.
		"points": PackedVector2Array([Vector2(3, 200), Vector2(4, 176), Vector2(2, 152), Vector2(-1, 132), Vector2(0, 114),
			Vector2(4, 96), Vector2(9, 76), Vector2(7, 54), Vector2(0, 34), Vector2(-3, 16), Vector2(0, 2), Vector2(2, -12),
			Vector2(7, -30), Vector2(8, -50), Vector2(3, -72), Vector2(-2, -92), Vector2(0, -110), Vector2(1, -128),
			Vector2(-2, -150), Vector2(0, -172), Vector2(0, -184)]),  # out of the village's north gate, on to Highcrown's war camp
		"width": 5.5, "shoulder": 4.0, "ditch": 0.22, "smooth": 7,
	},
	{  # Mill Lane: the green, the two farmsteads, the burned hamlet's street, the mill, across the weir, up to the quarry.
		"points": PackedVector2Array([Vector2(-2, 112), Vector2(-16, 108), Vector2(-30, 104), Vector2(-44, 100), Vector2(-56, 92),
			Vector2(-64, 80), Vector2(-70, 66), Vector2(-76, 52), Vector2(-82, 38), Vector2(-86, 24), Vector2(-88, 10),
			Vector2(-90, -6), Vector2(-94, -20), Vector2(-100, -34), Vector2(-110, -52), Vector2(-118, -70), Vector2(-124, -86),
			Vector2(-132, -98), Vector2(-144, -100)]),
		"width": 4.0, "shoulder": 5.5, "ditch": 0.0, "smooth": 5,   # round 6: the side slopes blend out over 5.5 m (was 3), so the lane is not a raised shelf
	},
	{  # East Lane: the green, the camp hearth, the woods edge, up to the watchtower's south gate.
		"points": PackedVector2Array([Vector2(2, 114), Vector2(14, 114), Vector2(28, 118), Vector2(40, 118), Vector2(54, 110),
			Vector2(66, 98), Vector2(76, 84), Vector2(86, 70), Vector2(96, 58), Vector2(103, 49), Vector2(105, 44)]),
		"width": 4.0, "shoulder": 3.0, "ditch": 0.0, "smooth": 5,
	},
]

# ---- narrow tracks (painted, they follow the ground).
var tracks := [
	{"points": PackedVector2Array([Vector2(-86, 8), Vector2(-77, 9), Vector2(-66, 7), Vector2(-44, 10), Vector2(-24, 22), Vector2(-13, 23), Vector2(-6, 18)])},       # towpath, mill to bridge (along the top of the river cliff)
	{"points": PackedVector2Array([Vector2(6, 12), Vector2(24, 4), Vector2(38, -4), Vector2(42, -16), Vector2(44, -26),
		Vector2(56, -40), Vector2(72, -48), Vector2(90, -58), Vector2(108, -72), Vector2(118, -80)])},                             # over the ford to the raiders
	{"points": PackedVector2Array([Vector2(-80, 42), Vector2(-92, 38), Vector2(-102, 34), Vector2(-108, 32)])},                    # to Hobb's hollow
	{"points": PackedVector2Array([Vector2(60, 104), Vector2(58, 80), Vector2(60, 56), Vector2(63, 38), Vector2(71, 25),
		Vector2(82, 15), Vector2(94, 10), Vector2(104, 11)])},                                                                       # the long way up the crag
	{"points": PackedVector2Array([Vector2(-150, -78), Vector2(-157, -56), Vector2(-160, -30), Vector2(-158, -4), Vector2(-152, 16)])}, # cliff-top path to the overlook
	{"points": PackedVector2Array([Vector2(8, -50), Vector2(16, -50)])},                                                           # into the tithe yard
	{"points": PackedVector2Array([Vector2(-45, 131), Vector2(-42, 138), Vector2(-41, 145), Vector2(-45, 151), Vector2(-49, 156)])},           # the sunken lane up to the chapel
	{"points": PackedVector2Array([Vector2(-7, -121), Vector2(-11, -135), Vector2(-16, -140), Vector2(-22, -144), Vector2(-29, -146),
		Vector2(-38, -150), Vector2(-48, -150), Vector2(-53, -150), Vector2(-60, -145), Vector2(-68, -140), Vector2(-75, -134), Vector2(-70, -128),
		Vector2(-62, -125), Vector2(-57, -125), Vector2(-49, -124), Vector2(-42, -119), Vector2(-40, -118)])},   # a goat path round the back of the Knight's Gap west hill to its crown (an overlook)
]

# ---- cuts: the quarry floor carved into the scarp, a bench along its north
# wall, and a cart ramp up to the bench.
var cuts := [
	{"center": Vector2(-150, -100), "half": Vector2(21, 16), "floor": 12.0, "edge": 1.6, "mode": "carve", "rock": 0.55, "rough": 1.2, "round": 6.0},
	# Worked terraces (Greenwood stage 5): a 3 m step below the north bench, a high step in the
	# north-west corner, a low half-cut step in the south-west corner. The west wall round the
	# Gullet's door and the south wall with the ladder stay as they are.
	{"center": Vector2(-155, -108.6), "half": Vector2(12, 1.6), "floor": 15.0, "edge": 0.5, "mode": "fill", "rock": 0.75},
	{"center": Vector2(-168.5, -112), "half": Vector2(2.6, 5.0), "floor": 16.0, "edge": 0.5, "mode": "fill", "rock": 0.75},
	{"center": Vector2(-167.5, -87.5), "half": Vector2(2.8, 3.2), "floor": 14.5, "edge": 0.5, "mode": "fill", "rock": 0.75},
	{"center": Vector2(-155, -113.5), "half": Vector2(15, 3.4), "floor": 18.0, "edge": 0.8, "mode": "fill", "rock": 0.7},
	{"center": Vector2(-135, -114), "half": Vector2(6.5, 2.6), "floor": 18.0, "floor_end": 12.2, "edge": 1.0, "mode": "fill", "rock": 0.5},
	# The mill race (cut after the pads; the walls come with the mill model, see building_landmarks.gd):
	# the wheel pit, the sluice stub to the pond, and the tailrace to the weir's south end (round 5: it now runs on to x -92.5, where it
	# comes out through the weir's culvert, see weir() in building_landmarks.gd).
	{"center": Vector2(-104, -1.3), "half": Vector2(3.4, 1.0), "floor": 6.3, "edge": 0.25, "mode": "carve", "rock": 0.8, "late": true},
	{"center": Vector2(-106, -3.0), "half": Vector2(0.8, 0.7), "floor": 6.3, "edge": 0.25, "mode": "carve", "rock": 0.8, "late": true},
	{"center": Vector2(-96.65, -1.3), "half": Vector2(4.15, 1.0), "floor": 5.85, "edge": 0.25, "mode": "carve", "rock": 0.8, "late": true},
	# The quarry descent (quarry_descent.gd) enters the cliff here: flatten the apron right up to the face,
	# and the ground surface is left out (see `holes`) where the doorway passes through the cliff.
	{"center": Vector2(-170.25, -98.0), "half": Vector2(1.25, 2.2), "floor": 12.0, "edge": 0.5, "mode": "carve", "rock": 0.6, "late": true},
]

## Rectangles (world meters) where the ground surface is left out so a tunnel can pass through a cliff.
var holes := [
	{"x0": -172.7, "z0": -100.4, "x1": -169.9, "z1": -95.6},  # the quarry descent through the Gullet door cliff
	{"x0": -170.4, "z0": -100.0, "x1": -168.6, "z1": -96.0},  # its doorstep: the cliff's foot stuck out into the opening (floor: quarry_adit.gd)
]

# ---- fields: ploughed strips (ridge and furrow) and pasture, each walled in
# dry stone with a gate gap on edge number `gate`. `dir` is the way the furrows run.
var fields := [
	{"poly": PackedVector2Array([Vector2(-16, 130), Vector2(-32, 128), Vector2(-40, 150), Vector2(-18, 154)]), "kind": "plough", "dir": 80.0, "gate": 0},
	{"poly": PackedVector2Array([Vector2(12, 134), Vector2(34, 136), Vector2(36, 156), Vector2(14, 158)]), "kind": "pasture", "dir": 0.0, "gate": 3},
	{"poly": PackedVector2Array([Vector2(-46, 128), Vector2(-66, 112), Vector2(-78, 120), Vector2(-60, 140)]), "kind": "plough", "dir": 40.0, "gate": 0},
	{"poly": PackedVector2Array([Vector2(-24, 52), Vector2(-50, 56), Vector2(-54, 40), Vector2(-26, 36)]), "kind": "plough", "dir": 10.0, "gate": 0},
	{"poly": PackedVector2Array([Vector2(-30, -30), Vector2(-8, -26), Vector2(-10, -58), Vector2(-34, -62)]), "kind": "pasture", "dir": 0.0, "gate": 1},
]

# ---- dry-stone walls along the roads, and the tithe barn's walled yard.
var walls := [
	{"points": PackedVector2Array([Vector2(-4.5, 124), Vector2(-5, 140), Vector2(-6, 160)]), "height": 1.1, "piers": 12.0},
	{"points": PackedVector2Array([Vector2(5, 126), Vector2(6, 140), Vector2(7, 160)]), "height": 1.1, "piers": 12.0},
	{"points": PackedVector2Array([Vector2(12, -36), Vector2(38, -36), Vector2(38, -64), Vector2(12, -64), Vector2(12, -36)]), "height": 1.6, "piers": 13.0},
	# Old boundary walls, long abandoned, tumbling away into the East Woods.
	{"points": PackedVector2Array([Vector2(62, 127), Vector2(84, 120), Vector2(108, 124), Vector2(131, 139), Vector2(150, 160)]), "height": 0.95, "piers": 0.0, "ruin": 0.4},
	{"points": PackedVector2Array([Vector2(118, 104), Vector2(122, 84), Vector2(132, 70)]), "height": 0.85, "piers": 0.0, "ruin": 0.5},
]

# ---- level spots: (x, z, radius, blend). Camps, the crag summit, the checkpoint
# yard, the village green, and the two reserved sites.
var flats := PackedVector4Array([   # blends widened in the relief pass, so they sit into steeper ground
	Vector4(-4, 111, 13, 12),      # village green
	Vector4(105, 26, 19, 5),      # Watchtower Crag summit
	Vector4(0, -108, 17, 12),      # Knights' checkpoint yard in the gap
	Vector4(-112, 32, 9, 3),      # Hobb's hollow floor
	Vector4(29, -33, 7, 10),       # ford camp
	Vector4(122, -84, 13, 12),     # raiders' farmstead
	Vector4(94, 86, 6, 10),        # woods camp south
	Vector4(64, -55, 6, 10),       # woods camp middle
	Vector4(102, -51, 6, 10),      # woods camp north
	Vector4(40, 127, 7, 10),       # the camp hearth's yard
	Vector4(-152, 16, 5, 3),      # the overlook on the cliff top
	Vector4(-48, 160, 11, 18),    # ruined chapel (built: props/chapel.tscn)
	Vector4(150, -140, 9, 12),    # old barrow (built: props/barrow.tscn)
])

# ---- trampled dirt: (x, z, radius).
var clearings := PackedVector3Array([
	Vector3(-112, 32, 12), Vector3(29, -33, 9), Vector3(122, -84, 15), Vector3(94, 86, 8), Vector3(64, -55, 8),
	Vector3(102, -51, 8), Vector3(0, -108, 14), Vector3(12, -50, 8), Vector3(-92, 8, 7), Vector3(40, 127, 8),
	Vector3(105, 26, 13), Vector3(-46, 90, 6), Vector3(-36, 114, 5), Vector3(-150, -98, 14),
	# The felled clearing and the felling's trampled edges along Mill Lane (Gullet overhaul, area 0).
	Vector3(-124, -78, 15), Vector3(-116, -64, 8), Vector3(-111, -54, 6),
])

# Places kept clear of trees and rocks: (x, z, radius).
# The felled clearing the quarry camp cut for timber (centre, radius), and the Mill Lane stretch
# that is walled in by woods (weir to the clearing); see forest() and lane_woods().
const FELLED := Vector2(-124.0, -78.0)
const FELLED_R := 25.0
const BARROW := Vector2(150.0, -140.0)
const BARROW_GLADE_R := 22.0
var LANE_WOOD := PackedVector2Array([Vector2(-94, -20), Vector2(-100, -34), Vector2(-110, -52), Vector2(-118, -70), Vector2(-124, -86)])
const LANE_WOOD_LEN := 72.6

var keep_clear := PackedVector3Array([
	Vector3(-49, 160, 15), Vector3(150, -140, 22), Vector3(-152, 16, 7), Vector3(-4, 111, 18),
	Vector3(105, 26, 21), Vector3(0, -108, 19), Vector3(122, -84, 16), Vector3(-112, 32, 14),
	Vector3(-150, -100, 24), Vector3(29, -33, 10), Vector3(40, 127, 10),
	Vector3(94, 86, 11), Vector3(64, -55, 11), Vector3(102, -49, 14), Vector3(15, 64, 4),
])

## Overlooks (TERRAIN_IMPROVEMENT_PLAN.md P1, game/world/overlook_views.gd): [x, z, yaw, half angle, length,
## eye above the ground]. Trees and tall plants in front of each are left out so it sees out.
var view_wedges := [
	[-152.0, 16.0, -60.0, 55.0, 70.0, 1.8],    # the scarp overlook: east over the mill, bridge and green, north-east to the castle
	[105.0, 26.0, 45.0, 75.0, 70.0, 11.7],    # the watchtower's top (ladder 9.9 m): north and west over the valley
	[-40.0, -118.0, 180.0, 40.0, 60.0, 1.8],  # Knight's Gap west hill: back south down the valley
	[-40.0, -118.0, 0.0, 40.0, 60.0, 1.8],    # ...and north over the outpost to the castle
	[-48.0, 148.0, 0.0, 50.0, 90.0, 1.8],     # in front of the ruined chapel: the whole valley and the castle
	[-150.0, -121.0, 180.0, 55.0, 40.0, 1.8], # the quarry's north rim: down into the quarry
	[-150.0, -121.0, -110.0, 35.0, 70.0, 1.8], # ...and east over the felling to the valley
]


func setup(n: FastNoiseLite) -> void:
	noise = n
	_tithe_ground_material()


## Round 4 (env-D): the Tithelands terrain gets its own copy of the shared terrain material with `tithe_mode` on
## (browner road layer, more rain darkening). The shared resource, used by Highcrown and the Mire, is never touched.
## Setting `SculptedTerrain.material` would queue a rebuild (and loop), so one frame after each bake the built
## mesh instances that use the shared material are switched to the copy.
static var _tithe_mat: Material
static var _tithe_src: Material
static var _tithe_pending := false


func _tithe_ground_material() -> void:
	var loop := Engine.get_main_loop()
	if not (loop is SceneTree) or _tithe_pending:
		return
	_tithe_pending = true
	(loop as SceneTree).process_frame.connect(_tithe_apply.bind(loop as SceneTree), CONNECT_ONE_SHOT)


func _tithe_apply(tree: SceneTree, tries: int = 0) -> void:
	_tithe_pending = false
	var swapped := false
	var seen := false
	for t in tree.get_nodes_in_group(&"zone_terrain"):
		if t.get("land") != self:
			continue
		var src: Material = t.get("material")
		if not (src is ShaderMaterial):
			continue
		if _tithe_mat == null or _tithe_src != src:
			_tithe_src = src
			_tithe_mat = src.duplicate()
			(_tithe_mat as ShaderMaterial).set_shader_parameter("tithe_mode", 1.0)
			# Round 5: the relief pass's river cliffs and steep banks read as pale grey frost (the brightest thing in
			# the frame). Darker rock in the Tithelands only (the shared default stays 0.82).
			(_tithe_mat as ShaderMaterial).set_shader_parameter("rock_brightness", 0.66)
			# Round 6: the "sandstone" share (ground_extra y) now covers the soil banks; in the Tithelands it is a dark,
			# cool mudstone brown, darker than the limestone it replaces (the shared defaults are 0.40/0.66 warm).
			(_tithe_mat as ShaderMaterial).set_shader_parameter("sand_dark", Color(0.27, 0.225, 0.19))
			(_tithe_mat as ShaderMaterial).set_shader_parameter("sand_pale", Color(0.43, 0.375, 0.32))
			_new_ground(_tithe_mat as ShaderMaterial)
		seen = true
		for mi in t.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.material_override == src:
				m.material_override = _tithe_mat
				swapped = true
			elif m.material_override == _tithe_mat:
				swapped = true
	if seen and not swapped and tries < 300:
		_tithe_pending = true
		tree.process_frame.connect(_tithe_apply.bind(tree, tries + 1), CONNECT_ONE_SHOT)


## The zone's own dirt, stony road and cliff rock (tools/tithe_ground/build.py): four times finer than the shared ones.
static func _new_ground(m: ShaderMaterial) -> void:
	for k: Array in [["mud_c", "mud/color"], ["mud_n", "mud/normal"], ["dirt_c", "dirt/color"], ["path_c", "path/color"],
			["path_n", "path/normal"], ["rock_c", "rock/color"], ["rock_n", "rock/normal"],
			["rock_top_c", "rock_top/color"], ["rock_top_n", "rock_top/normal"]]:
		m.set_shader_parameter(k[0], load("res://assets/textures_painted/tithe_%s.png" % k[1]))
	m.set_shader_parameter("mud_scale", 0.4)
	m.set_shader_parameter("path_scale", 0.42)
	m.set_shader_parameter("rock_scale", 0.18)
	m.set_shader_parameter("path_tint", Color(0.92, 0.88, 0.82))


## Where the valley floor runs: the river's z at a given x.
func river_z(x: float) -> float:
	var p: PackedVector2Array = river.points
	if x <= p[0].x:
		return p[0].y
	for i in p.size() - 1:
		if x <= p[i + 1].x:
			var t := (x - p[i].x) / (p[i + 1].x - p[i].x)
			return lerpf(p[i].y, p[i + 1].y, smoothstep(0.0, 1.0, t))
	return p[p.size() - 1].y


# ---- the brook in the East Woods (west end joins the river) and the chapel's sunken lane.
var brook := PackedVector2Array([Vector2(186, 74), Vector2(171, 66), Vector2(159, 58), Vector2(149, 46),
	Vector2(142, 32), Vector2(135, 18), Vector2(129, 6), Vector2(126, -5)])
var holloway := PackedVector2Array([Vector2(-45, 131), Vector2(-42, 138), Vector2(-41, 145), Vector2(-45, 151), Vector2(-49, 156)])


## (distance to a polyline, position along it 0..1).
func _line_dist(p: Vector2, pts: PackedVector2Array) -> Vector2:
	var best := INF
	var best_t := 0.0
	var total := 0.0
	var lens := PackedFloat32Array()
	for i in pts.size() - 1:
		lens.append(pts[i].distance_to(pts[i + 1]))
		total += lens[i]
	var run := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var ab := pts[i + 1] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var dd := p.distance_to(a + ab * t)
		if dd < best:
			best = dd
			best_t = (run + lens[i] * t) / maxf(total, 0.001)
		run += lens[i]
	return Vector2(best, best_t)


## The west scarp's cliff line (x) at a given z.
func scarp_x(z: float) -> float:
	var base := -140.0 + 6.0 * sin(z * 0.045) + 4.0 * sin(z * 0.11 + 1.0) + noise.get_noise_2d(17.0, z * 3.0) * 2.5
	# Two combes: small wooded valleys bitten back into the scarp (north of the quarry, south of the overlook).
	return base - 10.0 * exp(-pow((z + 152.0) / 8.0, 2.0)) - 9.0 * exp(-pow((z - 46.0) / 7.0, 2.0))


func _g(x: float, z: float, cx: float, cz: float, r: float) -> float:
	var dx := (x - cx) / r
	var dz := (z - cz) / r
	return exp(-(dx * dx + dz * dz) * 2.0)


## The land before roads and the river are cut in.
func natural(x: float, z: float) -> float:
	var dz := z - river_z(x)
	var d := absf(dz)
	var h := 7.0
	if dz > 0.0:
		h += 0.04 * d + 3.0 * (1.0 - exp(-d / 28.0))      # south: gentle rise to the village
	else:
		h += 0.035 * d + 2.6 * (1.0 - exp(-d / 28.0))     # north: to the tithe barn and the gap
	# Rolling ground, calmer near the river.
	var calm := smoothstep(6.0, 30.0, d)
	h += noise.get_noise_2d(x, z) * 1.8 * calm
	h += noise.get_noise_2d(x * 3.1 + 500.0, z * 3.1) * 0.45 * calm
	# South ridge (the woods and the reserved chapel), with a saddle for the road.
	var ridge_s := 8.0 * exp(-pow((z - 162.0) / 16.0, 2.0))
	ridge_s *= 1.0 - 0.65 * exp(-pow((x - 4.0) / 22.0, 2.0))
	h += ridge_s + maxf(0.0, z - 180.0) * 0.12
	# Knight's Gap: a ridge across the north with a notch for the road, and a hill either side.
	var fade := 1.0 - smoothstep(110.0, 150.0, absf(x))
	var ridge_n := 8.0 * exp(-pow((z + 120.0) / 17.0, 2.0)) * fade
	ridge_n *= 1.0 - 0.8 * exp(-pow(x / 20.0, 2.0))
	h += ridge_n
	h += 7.0 * _g(x, z, -44.0, -124.0, 26.0) + 8.0 * _g(x, z, 46.0, -118.0, 28.0)
	# Beyond the gap the land falls toward the fens under Highcrown.
	h -= maxf(0.0, -135.0 - z) * 0.06 * (1.0 - smoothstep(60.0, 140.0, absf(x)))
	# The west scarp: a cliff band, highest in the north, softening into a wooded slope in the south.
	var sx := scarp_x(z)
	var tall := lerpf(13.5, 4.0, smoothstep(40.0, 120.0, z))
	tall = lerpf(tall, lerpf(19.0, 8.0, smoothstep(40.0, 120.0, z)), _quarry_free(x, z))   # relief pass: a higher scarp, the quarry as it was
	# Where the quarry's side walls cut through the scarp, the noses are worn down into shoulders.
	for nose: Vector2 in [Vector2(-133, -84), Vector2(-133, -116)]:
		tall *= 1.0 - 0.55 * exp(-Vector2(x, z).distance_squared_to(nose) / 70.0)
	# Limestone steps: an upper face, a ledge 2 to 4 m wide, a lower face; a ragged, broken
	# brow; and a scree apron of fallen rock at the foot.
	var u := x - sx - noise.get_noise_2d(19.0, z * 4.0) * 1.4
	var lw := 3.0 + 1.0 * noise.get_noise_2d(23.0, z * 1.5)
	var split := 0.5 + 0.12 * noise.get_noise_2d(29.0, z * 2.0)
	var upper := 1.0 - smoothstep(-4.5, -2.5, u)
	var lower := 1.0 - smoothstep(lw - 2.5, lw, u)
	h += tall * (split * upper + (1.0 - split) * lower) + maxf(0.0, sx - x) * 0.05
	var foot := lw
	h += tall * 0.11 * (smoothstep(foot - 1.0, foot + 0.5, u) - smoothstep(foot + 1.0, foot + 9.0, u)) * (0.75 + 0.5 * absf(noise.get_noise_2d(x * 6.0, z * 6.0))) * smoothstep(38.0, 50.0, Vector2(x, z).distance_to(Vector2(-150, -100)))
	# Watchtower Crag: a flat-topped knoll, steep on the river (north) side.
	var cx := (x - 105.0) / (44.0 if x < 105.0 else 34.0)
	var cz := (z - 26.0) / (28.0 if z < 26.0 else 40.0)
	var q := sqrt(cx * cx + cz * cz) + noise.get_noise_2d(x * 5.0 + 900.0, z * 5.0) * 0.12
	var cs := 1.0 - smoothstep(0.55, 1.0, q)
	# Its north-east face over the river breaks into rock terraces (layered outcrops).
	var steps := floorf(cs * 4.0) / 4.0 + smoothstep(0.72, 1.0, fposmod(cs * 4.0, 1.0)) / 4.0
	cs = lerpf(cs, steps, 0.85 * smoothstep(106.0, 114.0, x) * (1.0 - smoothstep(14.0, 24.0, z)))
	h += 13.0 * cs + 5.0 * cs * (1.0 - smoothstep(20.0, 34.0, z)) * smoothstep(88.0, 100.0, x)   # relief pass: 5 m higher over the river; the south and west slopes (East Lane, the long way up) as they were
	# Hobb's hollow: a sunken bowl by the river.
	var hd := Vector2(x + 112.0, z - 32.0).length() / 16.0
	h -= 3.5 * (1.0 - smoothstep(0.5, 1.0, hd))
	# The East Woods climb to a ridge at the east edge.
	h += 7.0 * smoothstep(125.0, 190.0, x)
	# ...over rolling ground with dells where the mist will lie.
	var ew := smoothstep(60.0, 95.0, x)
	# ...but the barrow, the raiders' farmstead and the woods camps keep their ground.
	for site: Vector2 in [Vector2(150, -140), Vector2(122, -84), Vector2(102, -49), Vector2(64, -55), Vector2(94, 86)]:
		ew *= smoothstep(14.0, 30.0, Vector2(x, z).distance_to(site))
	h += ew * (noise.get_noise_2d(x * 1.6 + 300.0, z * 1.6) * 2.4 + noise.get_noise_2d(x * 4.0, z * 4.0 + 90.0) * 0.5)
	h -= 2.6 * _g(x, z, 148.0, 42.0, 24.0) + 2.0 * _g(x, z, 152.0, -36.0, 26.0) + 1.6 * _g(x, z, 82.0, 62.0, 18.0)
	# Knight's Gap: limestone knobs break out on the hill shoulders (not on the road).
	for hc: Vector2 in [Vector2(-44.0, -124.0), Vector2(46.0, -118.0)]:
		var hdist := Vector2(x, z).distance_to(hc)
		var knob := maxf(0.0, (1.0 - absf(noise.get_noise_2d(x * 3.5 + 700.0, z * 3.5))) - 0.72) / 0.28
		h += 3.2 * knob * (1.0 - smoothstep(14.0, 28.0, hdist)) * smoothstep(14.0, 22.0, absf(x))
	# The spoil heap: quarry waste tipped at the foot of the scarp beside the cart ramp.
	h += 2.0 * exp(-Vector2(x + 128.0, z + 121.0).length_squared() / 110.0)
	# The brook: a stony channel from the east ridge down past the crag into the river.
	var bd := _line_dist(Vector2(x, z), brook)
	h -= 1.0 * (1.0 - smoothstep(0.9, 4.5, bd.x))
	# The sunken lane to the chapel, worn deep into the ridge (deepest halfway up).
	var hl := _line_dist(Vector2(x, z), holloway)
	h -= 1.3 * sin(PI * clampf(hl.y, 0.0, 1.0)) * (1.0 - smoothstep(2.2, 6.0, hl.x))
	h += _relief(x, z, dz)
	# Beyond the playable square: hills close the horizon (but not across the north road,
	# where Highcrown stands, nor where the river leaves).
	var out := maxf(absf(x), absf(z)) - 182.0
	if out > 0.0:
		var open_north := exp(-pow(x / 70.0, 2.0)) * (1.0 if z < 0.0 else 0.0)
		h += (10.0 * smoothstep(0.0, 90.0, out) + 0.05 * out) * (1.0 - open_north) + noise.get_noise_2d(x * 0.7, z * 0.7) * 4.0 * smoothstep(0.0, 40.0, out)
	return h


## Kept as it was round the quarry (its floors, ladder and the Gullet door are at fixed heights): 0 there, 1 away from it.
func _quarry_free(x: float, z: float) -> float:
	return smoothstep(45.0, 75.0, Vector2(x, z).distance_to(Vector2(-150.0, -100.0)))


## Relief pass (TERRAIN_IMPROVEMENT_PLAN.md P4, owner 2026-12-06: "the land should change, not just a corner";
## "a small cliff on each side of the river"). Added on top of the land above; only ever raises the ground.
##  - The river runs in a trench: the valley floor stands about 5 m above the water and breaks off in a low
##    cliff at the banks. At the bridge, the ford and the weir the floor ramps down instead, so they stay crossable.
##  - The valley sides climb much higher: the village on a rise, the south ridge and chapel above it, the
##    Knight's Gap hills as real hills with the road in a defile between, the East Woods ridge.
func _relief(x: float, z: float, dz: float) -> float:
	var d := absf(dz)
	var p := Vector2(x, z)
	# The river trench. Crossings: (centre, full radius, fade radius).
	var cross := 0.0
	for c: Vector4 in [Vector4(0, 2, 14, 34), Vector4(40, -14, 16, 36), Vector4(-96, -6, 18, 36)]:
		cross = maxf(cross, 1.0 - smoothstep(c.z, c.w, p.distance_to(Vector2(c.x, c.y))))
	var ramp := lerpf(1.2, 30.0, cross)
	# Measured straight out from the river (not north-south), so the cliff follows the banks where it bends.
	var dr := _line_dist(p, river.points).x
	var lift := 5.0 * smoothstep(0.0, ramp, dr - 6.0)
	# Valley sides: south up to the village and the ridge, north up to the gap.
	if dz > 0.0:
		lift += 9.0 * smoothstep(25.0, 150.0, d)
	else:
		lift += 7.0 * smoothstep(25.0, 110.0, d)
	# The south ridge with the chapel, higher, the road keeping its saddle.
	lift += 10.0 * exp(-pow((z - 162.0) / 18.0, 2.0)) * (1.0 - 0.75 * exp(-pow((x - 4.0) / 24.0, 2.0))) * (1.0 - 0.85 * exp(-pow((x + 44.0) / 20.0, 2.0)))   # a second, gentler saddle where the sunken lane climbs to the chapel
	# Knight's Gap: the ridge higher, the hills either side much higher, the road in a defile.
	var fade := 1.0 - smoothstep(110.0, 150.0, absf(x))
	lift += 6.0 * exp(-pow((z + 120.0) / 18.0, 2.0)) * fade * (1.0 - 0.85 * exp(-pow(x / 18.0, 2.0)))
	# The hills: broad and long east to west, their shoulders lumpy, so they stay green and wooded.
	var lump := 1.0 + 0.3 * noise.get_noise_2d(x * 1.7 + 2100.0, z * 1.7)
	lift += (6.0 * _ge(x, z, -50.0, -126.0, 58.0, 46.0) + 7.0 * _ge(x, z, 52.0, -122.0, 60.0, 46.0)) * lump
	# The East Woods ridge.
	lift += 9.0 * smoothstep(120.0, 190.0, x)
	# Broad swells over open ground, not at the river.
	lift += noise.get_noise_2d(x * 0.45 + 1200.0, z * 0.45) * 3.0 * smoothstep(15.0, 40.0, d)
	return lift * _quarry_free(x, z)


## A soft elliptical hump: 1 at the centre, falling off over rx (east-west) and rz (north-south).
func _ge(x: float, z: float, cx: float, cz: float, rx: float, rz: float) -> float:
	var dx := (x - cx) / rx
	var dz := (z - cz) / rz
	return exp(-(dx * dx + dz * dz) * 2.0)


## How thick the forest is (0..1) at a point.
func forest(x: float, z: float) -> float:
	var f := 0.02
	# East Woods, with a wavy edge.
	var edge_e := 58.0 + 12.0 * sin(z * 0.03) + 6.0 * sin(z * 0.11)
	f = maxf(f, 0.85 * smoothstep(edge_e - 6.0, edge_e + 10.0, x))
	# South ridge woods.
	var edge_s := 148.0 + 6.0 * sin(x * 0.04)
	f = maxf(f, 0.7 * smoothstep(edge_s - 4.0, edge_s + 10.0, z))
	# On top of the scarp.
	f = maxf(f, 0.6 * (1.0 - smoothstep(scarp_x(z) - 16.0, scarp_x(z) - 6.0, x)))
	# The hills either side of Knight's Gap.
	f = maxf(f, 0.85 * smoothstep(0.25, 0.6, _g(x, z, -44.0, -124.0, 34.0)))
	f = maxf(f, 0.85 * smoothstep(0.25, 0.6, _g(x, z, 46.0, -118.0, 36.0)))
	# Along the river: a thin line of trees, thicker downstream.
	var dr := absf(z - river_z(x))
	f = maxf(f, (0.28 + 0.2 * smoothstep(0.0, 120.0, x)) * (smoothstep(7.0, 10.0, dr) - smoothstep(13.0, 20.0, dr)))
	# Thin the woods around the camps' approaches a little.
	# Mill Lane's last stretch: dense enclosed woods from the weir, thinning, then the felled clearing
	# the quarry camp has cut for its timber (Gullet overhaul, area 0).
	if x < -52.0 and x > -175.0 and z < -14.0 and z > -110.0:
		f = maxf(f, 0.85 * lane_woods(x, z))
		# A ragged edge: the woods run on toward the clearing, with tongues of trees reaching in and holes
		# cut out, before the felling takes everything.
		var cd := Vector2(x, z).distance_to(FELLED) + 7.0 * noise.get_noise_2d(x * 0.08 - 40.0, z * 0.08 + 70.0)
		# Trees along the lane's verges survive deeper into the felling (the wood closes in on the lane
		# longest), so the clearing is a reveal at the end of a tree-lined stretch, not heath from afar.
		var lat := _line_dist(Vector2(x, z), LANE_WOOD).x
		cd += 8.0 * smoothstep(4.0, 8.0, lat) * (1.0 - smoothstep(14.0, 22.0, lat))
		f = minf(f, lerpf(0.03, 1.0, smoothstep(FELLED_R - 3.0, FELLED_R + 5.0, cd)))
	# Round 6 (A8): a glade round the barrow, so the mound and its stones read from the approach. Open to about 22 m
	# (also hard keep_clear below), the wood thinning back in over the next 14 m with a ragged edge.
	var bd := Vector2(x, z).distance_to(BARROW) + 4.0 * noise.get_noise_2d(x * 0.12 + 55.0, z * 0.12 - 31.0)
	f *= smoothstep(BARROW_GLADE_R, BARROW_GLADE_R + 14.0, bd)
	return f


## Mill Lane's woodland band (0..1): full from the weir to about (-112, -56), then receding as the
## felling begins. Depth each side shrinks from about 36 m to 22 m. Not on the mill, the river or the quarry floor.
func lane_woods(x: float, z: float) -> float:
	var l := _line_dist(Vector2(x, z), LANE_WOOD)
	var s := l.y * LANE_WOOD_LEN
	var depth := lerpf(36.0, 22.0, smoothstep(30.0, 58.0, s))
	var side := 1.0 - smoothstep(depth - 10.0, depth, l.x)
	# Thinning: full woods carry on to about s=44, then a ragged band of half-cleared gaps (patches of
	# standing trees between cut-over ground) before the felling takes everything.
	var thin := smoothstep(40.0, 66.0, s)
	var along := lerpf(1.0, 0.3, smoothstep(46.0, 70.0, s))
	var patch := smoothstep(-0.25, 0.2, noise.get_noise_2d(x * 0.09 + 300.0, z * 0.09 - 120.0))
	along *= lerpf(1.0, 0.3 + 0.7 * patch, thin)
	var start := 1.0 - smoothstep(-24.0, -17.0, z)            # leaves the mill and the weir's banks alone
	return side * along * start


## Extra ground data for the terrain shader: (leaf litter under the broadleaf
## canopy 0..1, sandstone share of the rock 0..1; the rest is limestone).
func ground_extra(x: float, z: float) -> Vector3:
	var f := forest(x, z)
	var litter := smoothstep(0.2, 0.65, f) * (0.75 + 0.25 * noise.get_noise_2d(x * 2.0 + 40.0, z * 2.0))
	# The felled clearing: trampled dark earth under a mat of leaf litter, bark and chips, not bare pale ground.
	var fd := Vector2(x, z).distance_to(FELLED)
	litter = maxf(litter, (1.0 - smoothstep(FELLED_R - 9.0, FELLED_R + 2.0, fd)) * (0.7 + 0.3 * noise.get_noise_2d(x * 2.0 + 40.0, z * 2.0)))
	# Warm sandstone: low down in the south of the scarp, the crag's skirt, the gorge banks.
	# Round 6: the river banks, the crag's flanks, the gap yard's south slope and the chapel lane's banks read as pale
	# grey "frost" (limestone). Those are soil slopes: dark earth and mudstone (this share draws the darker, browner
	# rock, so nothing gets brighter). The decided pale limestone stays on the scarp, the quarry and the crag's north face.
	var sand := 0.0
	var sx := scarp_x(z)
	sand = maxf(sand, smoothstep(10.0, 60.0, z) * (1.0 - smoothstep(sx + 2.0, sx + 14.0, x)))
	var off_scarp := smoothstep(sx + 6.0, sx + 22.0, x)   # the scarp itself keeps its limestone
	var cq := Vector2((x - 105.0) / 40.0, (z - 26.0) / 36.0).length()
	var crag_n := lerpf(0.35, 1.0, smoothstep(8.0, 30.0, z))   # the north face over the river stays the paler stone
	sand = maxf(sand, 0.9 * crag_n * (smoothstep(0.3, 0.6, cq) - smoothstep(1.1, 1.5, cq)))
	var rdist := absf(z - river_z(x))
	if x > 85.0:
		sand = maxf(sand, 0.9 * (1.0 - smoothstep(8.0, 18.0, rdist)))
	else:
		# The relief pass's river cliffs (west of the gorge): mudstone and sandstone, not all pale limestone.
		sand = maxf(sand, 0.9 * off_scarp * (1.0 - smoothstep(7.0, 16.0, rdist)))
	# The Knights' yard's south slope (the new ramp's flanks) and the chapel lane's sunken banks.
	sand = maxf(sand, 0.85 * (1.0 - smoothstep(0.55, 1.0, Vector2((x - 0.0) / 26.0, (z + 86.0) / 15.0).length())))
	sand = maxf(sand, 0.85 * (1.0 - smoothstep(4.0, 11.0, _line_dist(Vector2(x, z), holloway).x)))
	sand *= 0.85 + 0.15 * noise.get_noise_2d(x * 1.3, z * 1.3 + 200.0)
	# Worked stone: the quarry's cut faces and floor (block scars, pick marks, fresh pale stone).
	var qd := maxf(absf(x + 150.0) - 21.0, absf(z + 100.0) - 16.0)
	var worked := 1.0 - smoothstep(1.0, 5.0, qd)
	# The quarry's dusty pale floor ends at the felled clearing: there the ground is trampled dark earth.
	worked *= smoothstep(12.0, 24.0, fd)
	return Vector3(clampf(litter, 0.0, 1.0), clampf(sand * (1.0 - worked), 0.0, 1.0), worked)


## Fallen boulders: under the scarp, around the crag, along the gorge, a few elsewhere.
func rocks(x: float, z: float) -> float:
	var r := 0.02
	var sx := scarp_x(z)
	r = maxf(r, 0.5 * (smoothstep(sx - 1.0, sx + 3.0, x) - smoothstep(sx + 8.0, sx + 14.0, x)) * (1.0 - smoothstep(30.0, 90.0, z)))
	var cq := Vector2((x - 105.0) / 30.0, (z - 26.0) / 28.0).length()
	r = maxf(r, 0.45 * (smoothstep(0.8, 1.0, cq) - smoothstep(1.1, 1.4, cq)))
	if x > 95.0:
		var dr := absf(z - river_z(x))
		r = maxf(r, 0.4 * (smoothstep(4.0, 6.0, dr) - smoothstep(9.0, 12.0, dr)))
	return r


## Ground clutter (stones, fallen logs, stumps): woods and woods edges mostly.
func clutter(x: float, z: float) -> float:
	return 0.08 + 0.5 * forest(x, z)


## Bushes: along woods edges, scattered in the woods, a few in the open.
func undergrowth(x: float, z: float) -> float:
	var f := forest(x, z)
	var edge := smoothstep(0.1, 0.4, f) * (1.0 - smoothstep(0.6, 0.85, f))
	return 0.03 + 0.25 * f + 0.45 * edge


## Ferns: the shade under the trees.
func ferns(x: float, z: float) -> float:
	return 0.7 * smoothstep(0.3, 0.75, forest(x, z))


## Nettles and weeds: everywhere a little, thicker at woods edges and by the river.
func weeds(x: float, z: float) -> float:
	var dr := absf(z - river_z(x))
	var bank := smoothstep(5.0, 8.0, dr) - smoothstep(10.0, 16.0, dr)
	return 0.08 + 0.22 * undergrowth(x, z) + 0.3 * bank + 0.45 * _disturbed(x, z)  # nettles love trampled, dug and burned ground


# ---- The Greenwood's ground plants (GREENWOOD_OVERHAUL.md 7.2) ----------------------------
# Built from four ideas: shade (how thick the canopy is), the woods' edge, damp
# (near the river, the brook, in hollows) and disturbed ground (camps, ruins,
# the quarry, the burned hamlet). Patches come from slow noise, so plants grow
# in drifts and stands, never sprinkled evenly.

func _patch(x: float, z: float, seed_off: float, cut: float) -> float:
	return smoothstep(cut, cut + 0.25, noise.get_noise_2d(x * 2.5 + seed_off, z * 2.5 - seed_off))


func _edge(f: float) -> float:
	return smoothstep(0.08, 0.3, f) * (1.0 - smoothstep(0.5, 0.8, f))


func _damp(x: float, z: float) -> float:
	var dr := absf(z - river_z(x))
	var d := 1.0 - smoothstep(10.0, 26.0, dr)
	return maxf(d, 1.0 - smoothstep(3.0, 12.0, _line_dist(Vector2(x, z), brook).x))


## Camps, ruins, the burned hamlet, the quarry floor: trampled, burned or dug.
func _disturbed(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := 0.0
	for c: Vector3 in clearings:
		d = maxf(d, 1.0 - smoothstep(c.z, c.z + 10.0, p.distance_to(Vector2(c.x, c.y))))
	d = maxf(d, 1.0 - smoothstep(20.0, 34.0, p.distance_to(Vector2(-72, 58))))   # burned hamlet
	d = maxf(d, 1.0 - smoothstep(14.0, 24.0, p.distance_to(Vector2(-50, 160))))  # chapel ruin
	var qd := maxf(absf(x + 150.0) - 21.0, absf(z + 100.0) - 16.0)
	d = maxf(d, 1.0 - smoothstep(-2.0, 8.0, absf(qd)))                         # quarry margins
	return d


## Bracken: big stands at woods' edges and in clearings and open slopes.
func bracken(x: float, z: float) -> float:
	var f := forest(x, z)
	return (0.75 * _edge(f) + 0.2 * (1.0 - smoothstep(0.1, 0.3, f)) * smoothstep(0.3, 0.7, f + 0.5)) * _patch(x, z, 11.0, 0.0)


## Brambles: path edges (the scatter keeps them to a band beside the paths), wood edges, disturbed ground.
func bramble(x: float, z: float) -> float:
	var f := forest(x, z)
	return 0.25 + 0.3 * _edge(f) + 0.4 * _disturbed(x, z)


## Holly: dark evergreen understory in the oak and beech woods.
func holly(x: float, z: float) -> float:
	return 0.16 * smoothstep(0.45, 0.75, forest(x, z)) * _patch(x, z, 33.0, -0.2)


## Bluebells: drifts in dappled shade (half-open canopy), not too many.
func bluebell(x: float, z: float) -> float:
	var f := forest(x, z)
	return 0.9 * smoothstep(0.3, 0.5, f) * (1.0 - smoothstep(0.75, 0.9, f)) * _patch(x, z, 55.0, 0.15)


## Foxglove: sparse spikes at wood edges, in clearings and on disturbed ground.
func foxglove(x: float, z: float) -> float:
	var f := (0.1 * _edge(forest(x, z)) + 0.18 * _disturbed(x, z)) * _patch(x, z, 77.0, -0.15)
	# Not on Mill Lane's verges (weir to quarry): a lone spike there read as a striped post (Gullet overhaul).
	if x < -85.0 and x > -140.0 and z < -14.0 and z > -95.0:
		f *= smoothstep(8.0, 12.0, _line_dist(Vector2(x, z), LANE_WOOD).x)
	return f


## Wild garlic: damp shade by the brook and river.
func garlic(x: float, z: float) -> float:
	return 0.8 * _damp(x, z) * smoothstep(0.25, 0.55, forest(x, z)) * _patch(x, z, 91.0, 0.0)


## Wood sorrel: low in deep shade.
func sorrel(x: float, z: float) -> float:
	return 0.5 * smoothstep(0.6, 0.85, forest(x, z)) * _patch(x, z, 123.0, 0.05)


## Ivy carpets: round the ruins and old stone, and in patches on the deep wood floor.
func ivy(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var r := 0.0
	for site: Vector2 in [Vector2(-50, 160), Vector2(150, -140), Vector2(-72, 58), Vector2(122, -84), Vector2(105, 26)]:
		r = maxf(r, 0.5 * (1.0 - smoothstep(8.0, 20.0, p.distance_to(site))))
	var iv := maxf(r, 0.12 * smoothstep(0.6, 0.85, forest(x, z)) * _patch(x, z, 140.0, 0.1))
	# Old woodland along Mill Lane: more ivy on the floor under the trunks.
	if x < -52.0 and x > -175.0 and z < -14.0 and z > -110.0:
		iv = maxf(iv, 0.3 * smoothstep(0.35, 0.8, forest(x, z)) * _patch(x, z, 140.0, -0.1))
	return iv


## Mushrooms and bracket fungus: shaded, damp corners where dead wood lies.
func fungi(x: float, z: float) -> float:
	return 0.18 * smoothstep(0.45, 0.8, forest(x, z)) * (0.6 + 0.4 * _damp(x, z)) * _patch(x, z, 160.0, 0.0)


## Scree and rubble: the foot of the scarp, the quarry floor along its walls and round the spoil
## heap, the crag's skirt, the brook's stony bed.
func scree(x: float, z: float) -> float:
	var sx := scarp_x(z)
	var s := 0.45 * (smoothstep(sx + 1.0, sx + 4.0, x) - smoothstep(sx + 8.0, sx + 14.0, x)) * (1.0 - smoothstep(30.0, 100.0, z))
	var qd := maxf(absf(x + 150.0) - 21.0, absf(z + 100.0) - 16.0)
	s = maxf(s, 0.5 * (smoothstep(-7.0, -3.0, qd) - smoothstep(-1.0, 1.0, qd)))
	s = maxf(s, 0.6 * (1.0 - smoothstep(4.0, 9.0, Vector2(x, z).distance_to(Vector2(-128, -121)))))
	var cq := Vector2((x - 105.0) / 30.0, (z - 26.0) / 28.0).length()
	s = maxf(s, 0.2 * (smoothstep(0.85, 1.0, cq) - smoothstep(1.1, 1.35, cq)))
	s = maxf(s, 0.35 * (1.0 - smoothstep(0.5, 2.5, _line_dist(Vector2(x, z), brook).x)))
	return s


## Rock faces on steep ground (the scatter keeps only the steep spots).
func cliffs(x: float, z: float) -> float:
	# Not on the hill west of Knight's Gap: its knobs carry solid boulders instead (OL.HILL_ROCKS).
	if Vector2(x, z).distance_to(Vector2(-44.0, -124.0)) < 32.0:
		return 0.0
	return 0.55


## Fallen wood: in the woods.
func deadwood(x: float, z: float) -> float:
	var d := 0.04 + 0.35 * forest(x, z)
	# Mill Lane's old woodland: more fallen limbs and rotting trunks on the floor.
	if x < -52.0 and x > -175.0 and z < -14.0 and z > -110.0:
		d += 0.22 * smoothstep(0.3, 0.8, forest(x, z))
	return d


# ---- The Greenwood's trees (see GREENWOOD_OVERHAUL.md 7.1) ---------------------------

## Atmosphere by place, for DayNight: (deep woods, quarry, chapel and barrow), each 0..1.
func mood(x: float, z: float) -> Vector3:
	var canopy := smoothstep(0.25, 0.75, woodland(x, z))
	var qd := maxf(absf(x + 150.0) - 21.0, absf(z + 100.0) - 16.0)
	var quarry := 1.0 - smoothstep(4.0, 18.0, qd)
	var p := Vector2(x, z)
	var omen := maxf(1.0 - smoothstep(14.0, 34.0, p.distance_to(Vector2(-50, 160))), 1.0 - smoothstep(14.0, 34.0, p.distance_to(Vector2(150, -140))))
	return Vector3(canopy * (1.0 - omen), quarry, omen)


## Local mist (FogVolumes): [x, z, radius, height, density]. Hollows in the East Woods, along the
## brook, the barrow and the churchyard, the river by the mill pond, dust in the quarry. Not everywhere.
var mist_spots := [
	[148.0, 42.0, 22.0, 5.0, 0.05], [152.0, -36.0, 22.0, 4.5, 0.045], [82.0, 62.0, 15.0, 4.0, 0.04],
	[166.0, 64.0, 12.0, 3.5, 0.05], [134.0, 16.0, 10.0, 3.5, 0.045],
	[150.0, -140.0, 24.0, 4.0, 0.06], [-50.0, 163.0, 18.0, 3.5, 0.05],
	[-150.0, -32.0, 26.0, 3.0, 0.035], [30.0, -14.0, 18.0, 2.5, 0.03],
	[-150.0, -100.0, 18.0, 6.0, 0.018],
	# Banks of fog lying across the open country (2026-11-25, owner asked for more fog).
	[-20.0, 60.0, 20.0, 3.5, 0.07], [42.0, 100.0, 22.0, 3.0, 0.062], [-72.0, 108.0, 24.0, 3.5, 0.07],
	[4.0, -42.0, 14.0, 3.0, 0.045], [-62.0, 2.0, 14.0, 2.5, 0.045], [62.0, -22.0, 24.0, 3.5, 0.062],
	[102.0, -82.0, 22.0, 3.5, 0.062], [-92.0, 58.0, 18.0, 3.0, 0.062], [24.0, 20.0, 20.0, 2.5, 0.075],
	[-6.0, 100.0, 20.0, 3.0, 0.06], [34.0, 62.0, 22.0, 3.5, 0.065], [-44.0, 36.0, 20.0, 3.0, 0.065],
	# River mist in the trench (round 5): over the mill pond, beside the race, below the weir (kept thinner
	# over the crossing so the lane's markers still read), downstream, and toward the bridge (not on its deck).
	[-122.0, -12.0, 14.0, 3.6, 0.11], [-110.0, -9.0, 10.0, 3.2, 0.10], [-84.0, -12.0, 10.0, 3.0, 0.08],
	[-74.0, -14.0, 11.0, 3.2, 0.09], [-34.0, 0.0, 10.0, 2.5, 0.05],
]


const WALL_CLEAR := 2.4  # m from a dry-stone wall's middle to the nearest tree stem: room for its roots


## Is this spot too close to a dry-stone wall for a tree? (Roots and trunks stood in the field walls.)
func _by_wall(p: Vector2) -> bool:
	for w: Dictionary in walls:
		var pts: PackedVector2Array = w.points
		for i in pts.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p) < WALL_CLEAR:
				return true
	for f: Dictionary in fields:
		if not f.get("wall", true):
			continue
		var poly: PackedVector2Array = f.poly
		for i in poly.size():
			if Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()]).distance_to(p) < WALL_CLEAR:
				return true
	return false


## Woodland density for the Woods scatter (the old forest map, all broadleaf now).
func woodland(x: float, z: float) -> float:
	if _by_wall(Vector2(x, z)):
		return 0.0
	return forest(x, z) * smoothstep(2.5, 4.5, _line_dist(Vector2(x, z), brook).x)


## Lone trees in the open: hedgerow and field oaks, ash by the water.
func lone_trees(x: float, z: float) -> float:
	if _by_wall(Vector2(x, z)):
		return 0.0
	var open := 1.0 - smoothstep(0.08, 0.3, forest(x, z))
	var dr := absf(z - river_z(x))
	return open * (0.012 + 0.03 * (smoothstep(7.0, 10.0, dr) - smoothstep(14.0, 22.0, dr)))


## Which species stands here. roll is 0..1 (seeded per spot). Target shares over
## the zone: oak ~50%, beech ~20%, ash ~12%, birch ~10%, yew ~8% (brief section 4).
func tree_kind(x: float, z: float, roll: float) -> String:
	var f := forest(x, z)
	var dr := absf(z - river_z(x))
	var p := Vector2(x, z)
	# Mill Lane's old woodland: a mixed stand (not all broad oaks), in patches of birch and beech, with
	# a few yews and dead snags (Gullet overhaul, area 0). Same band as lane_woods(); not the quarry brow.
	if x < -52.0 and x > -175.0 and z < -14.0 and z > -110.0 and p.distance_to(Vector2(-150.0, -98.0)) > 32.0:
		var n1 := noise.get_noise_2d(x * 0.06 + 500.0, z * 0.06 + 90.0)
		var n2 := noise.get_noise_2d(x * 0.07 - 250.0, z * 0.07 + 640.0)
		var thin := smoothstep(40.0, 66.0, _line_dist(p, LANE_WOOD).y * LANE_WOOD_LEN)
		var lw: Array = [["yew", 0.05], ["birch", 0.12 + 0.2 * smoothstep(-0.1, 0.4, n1) + 0.08 * thin],
				["beech", 0.1 + 0.2 * smoothstep(-0.1, 0.4, n2)], ["ash", 0.22], ["oak_dead", 0.06 + 0.06 * thin]]
		var tot := 0.34
		for e: Array in lw:
			tot += float(e[1])
		var rr := roll * tot
		for e: Array in lw:
			if rr < float(e[1]):
				return e[0]
			rr -= float(e[1])
		return "oak"
	# Ominous places: churchyard, barrow, quarry brow, a dark pocket deep in the East Woods.
	var yew := 0.0
	yew = maxf(yew, 0.9 * (1.0 - smoothstep(18.0, 34.0, p.distance_to(Vector2(-50, 160)))))
	yew = maxf(yew, 0.9 * (1.0 - smoothstep(18.0, 34.0, p.distance_to(Vector2(150, -140)))))
	yew = maxf(yew, 0.5 * (1.0 - smoothstep(20.0, 40.0, p.distance_to(Vector2(-168, -100)))))
	yew = maxf(yew, 0.8 * (1.0 - smoothstep(12.0, 26.0, p.distance_to(Vector2(146, 40)))))
	yew = maxf(yew, 0.35 * (1.0 - smoothstep(10.0, 22.0, p.distance_to(Vector2(-44, -128)))))
	# Yews love limestone: scattered along the scarp top, and a few in the deep woods.
	yew = maxf(yew, 0.3 * (1.0 - smoothstep(scarp_x(z) - 14.0, scarp_x(z) - 3.0, x)))
	yew = maxf(yew, 0.07 * smoothstep(0.6, 0.85, f))
	# Birch: disturbed ground and edges: the quarry, the burned hamlet, scree, wood edges.
	var birch := 0.13 + 0.25 * (smoothstep(0.08, 0.25, f) - smoothstep(0.35, 0.6, f))
	birch = maxf(birch, 0.65 * (1.0 - smoothstep(25.0, 55.0, p.distance_to(Vector2(-145, -98)))))
	birch = maxf(birch, 0.5 * (1.0 - smoothstep(20.0, 40.0, p.distance_to(Vector2(-74, 58)))))
	var sx := scarp_x(z)
	birch = maxf(birch, 0.35 * (smoothstep(sx - 2.0, sx + 2.0, x) - smoothstep(sx + 10.0, sx + 18.0, x)))
	# Beech: the enclosed interiors of the deep woods.
	var beech := 0.32 * smoothstep(0.55, 0.8, f) + 0.25 * smoothstep(90.0, 130.0, x) * smoothstep(0.5, 0.8, f)
	# Ash: damp ground by the water, and the airy edges.
	var ash := 0.18 + 0.3 * (1.0 - smoothstep(12.0, 30.0, dr)) + 0.1 * (1.0 - smoothstep(0.3, 0.6, f))
	var dead := 0.04 + 0.08 * (1.0 - smoothstep(30.0, 50.0, p.distance_to(Vector2(105, 26))))
	var oak := 1.0
	var total := yew + birch + beech + ash + dead + oak
	var r := roll * total
	for pair: Array in [["yew", yew], ["birch", birch], ["beech", beech], ["ash", ash], ["oak_dead", dead]]:
		if r < pair[1]:
			return pair[0]
		r -= pair[1]
	return "oak"


## Hand-placed landmark trees: [kind, x, z, yaw degrees, scale, variant].
var landmark_trees := [
	["oak_ancient", -14.0, 100.0, 60.0, 0.88, 0],   # the great oak on the village green (eased back NW so the shrine reads against open sky)
	# Crossroads Shrine framing, in layers: a beech behind-right, an ash left in the midground, a birch beyond the road on the south approach.
	["beech", -1.5, 103.5, 120.0, 1.0, 1],
	["ash", -17.5, 112.5, 40.0, 0.9, 2],
	["birch", 9.5, 127.0, 200.0, 1.0, 3],
	["oak_ancient", 49.0, 101.0, 140.0, 0.9, 1],   # the hollow oak at the East Lane bend
	["oak_ancient", -44.0, -136.0, 250.0, 0.95, 2],  # on the shoulder of Knight's Gap
	["oak_dead", 126.0, 44.0, 70.0, 1.35, 0],      # the stag-headed oak below the watchtower
	["yew", -66.0, 160.0, 30.0, 1.15, 3],          # churchyard yews
	["yew", -50.0, 177.0, 200.0, 1.0, 0],
	["yew", -34.0, 168.0, 110.0, 0.9, 2],
	["yew", 133.0, -153.0, 10.0, 1.1, 3],          # yews by the barrow
	["yew", 168.0, -126.0, 150.0, 1.0, 1],
	["yew", 160.0, -158.0, 260.0, 0.9, 0],
]

## Enemy spawn points (EnemySpawns in the scene): no trees or rocks on top of a fight.
const SPAWN_CLEAR := [
	Vector2(5, 32), Vector2(0, -110), Vector2(8, -116), Vector2(13, -46), Vector2(8, -28), Vector2(-40, 92),
	Vector2(-72, 60), Vector2(-74, 44), Vector2(-90, 58), Vector2(-92, 6), Vector2(-112, 30), Vector2(-118, 39),
	Vector2(93, 85), Vector2(65, -54), Vector2(101, -50), Vector2(120, -81), Vector2(129, -85), Vector2(113, -90),
	Vector2(99, 30), Vector2(105, 47), Vector2(-152, -72), Vector2(-148, -98), Vector2(-163, -106), Vector2(10, 14),
	Vector2(6, 46), Vector2(-52, 96), Vector2(28, -32), Vector2(6, -62), Vector2(-84, 30), Vector2(-116, -62),
	Vector2(60, 88), Vector2(-30, 88),
]


func _init() -> void:
	for f: Vector4 in OL.PADS:
		flats.append(Vector4(f.x, f.y, f.z, maxf(f.w, 10.0)))   # relief pass: wider blends into the steeper ground
	for c: Vector3 in OL.YARDS:
		clearings.append(c)
	for c: Vector3 in OL.KEEP:
		keep_clear.append(c)
	keep_clear.append_array(OL.hill_rock_keep())
	roads.append(OL.road())
	for s: Vector2 in SPAWN_CLEAR:
		keep_clear.append(Vector3(s.x, s.y, 5.0))
	keep_clear.append(Vector3(-131.0, -76.0, 7.0))  # woodcutters' work site A (architecture-artist: lean-to, sawpit, log sled)
	keep_clear.append(Vector3(-106.0, -60.0, 3.5))  # woodcutters' work site B
	for w: Vector3 in [Vector3(-31.8, -53.4, 0.6), Vector3(125.8, 135.8, 0.6), Vector3(108.2, 122.7, 0.6)]:
		keep_clear.append(w)  # a trunk and stumps that stood through the dry-stone walls (tests/wall_clip_check.gd)
	keep_clear.append(Vector3(-166.5, -98.0, 7.0))  # the Gullet door
	keep_clear.append(Vector3(-150.0, -86.0, 4.0))  # the quarry ladder
	for lt: Array in landmark_trees:
		keep_clear.append(Vector3(lt[1], lt[2], 6.0 if String(lt[0]).begins_with("oak_anc") else 3.5))
	for hay: Vector3 in HAY_CLEAR:
		keep_clear.append(Vector3(hay.x, hay.y, hay.z + 1.6))  # 1.6: the spread of a big bush


## Round 3 T1 (env-A): low relief on the green, verges and field edges, baked into the height grid by
## SculptedTerrain after roads, pads and cuts (see overhaul/r3_ground/relief.gd). Set false to bake the old ground.
const RELIEF: GDScript = preload("res://levels/tithelands/overhaul/r3_ground/relief.gd")
var tithe_relief := true


func relief_apply(h: PackedFloat32Array, rd: PackedFloat32Array, rw: PackedFloat32Array, td: PackedFloat32Array,
		pm: PackedFloat32Array, fp: PackedFloat32Array, n: int, half: float, cell: float, places: Array) -> PackedFloat32Array:
	var out := h
	if tithe_relief:
		out = RELIEF.apply(self, h, rd, rw, td, pm, fp, n, half, cell, places)
	return _gap_ramp(out, n, half, cell)


## Round 6 (A7): a real ramp up the Tithe Road into the Knights' yard. The yard flat (0, -108, r17) stands about 7 m above
## the ground at its south foot and its blend made a 35 degree embankment right across the road at z -80..-92. The road
## now climbs from about z -56 (the ground as it is) to the yard's level at z -92 along a steady slope of about 0.3,
## about 17 degrees instead of 35; the ground either side of the road is pulled up (or down) toward the same slope
## over a few metres so the ramp sits into the hill and does not stand on it. Nothing at or north of z -92 changes.
const RAMP_Z0 := -56.0    # where the climb starts (the ground there is left alone)
const RAMP_Z1 := -92.0    # where it meets the yard's level
## The road's middle line along the ramp: (z, x), from the Tithe Road's control points.
const RAMP_LINE := [[-56.0, 5.6], [-72.0, 3.0], [-92.0, -2.0]]


func _ramp_x(z: float) -> float:
	for i in RAMP_LINE.size() - 1:
		var a: Array = RAMP_LINE[i]
		var b: Array = RAMP_LINE[i + 1]
		if z <= float(a[0]) and z >= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), (float(a[0]) - z) / (float(a[0]) - float(b[0])))
	return float(RAMP_LINE[0][1]) if z > RAMP_Z0 else float(RAMP_LINE[RAMP_LINE.size() - 1][1])


func _gap_ramp(h: PackedFloat32Array, n: int, half: float, cell: float) -> PackedFloat32Array:
	var cz0 := maxi(0, int((RAMP_Z1 - 8.0 + half) / cell))
	var cz1 := mini(n - 1, int((RAMP_Z0 + 2.0 + half) / cell) + 1)
	var h_start := _grid_h(h, n, half, cell, _ramp_x(RAMP_Z0), RAMP_Z0)
	var h_end := _grid_h(h, n, half, cell, _ramp_x(RAMP_Z1), RAMP_Z1 - 3.0)
	var out := h.duplicate()
	for iz in range(cz0, cz1 + 1):
		var z := -half + iz * cell
		var s := clampf((RAMP_Z0 - z) / (RAMP_Z0 - RAMP_Z1), 0.0, 1.0)
		# Eased at both ends so it does not kink where it joins the ground and the yard.
		var se := lerpf(s, smoothstep(0.0, 1.0, s), 0.35)
		var target := lerpf(h_start, h_end, se)
		var m_long := smoothstep(0.0, 0.1, s) * (1.0 - smoothstep(0.0, 6.0, RAMP_Z1 - z))
		if m_long <= 0.0:
			continue
		var xc := _ramp_x(z)
		var core := lerpf(3.5, 13.0, smoothstep(0.0, 1.0, s))
		var fade := 9.0
		for ix in n:
			var x := -half + ix * cell
			var dx := absf(x - xc)
			if dx > core + fade:
				continue
			var m := (1.0 - smoothstep(core, core + fade, dx)) * m_long
			var i := iz * n + ix
			out[i] = lerpf(h[i], target, m)
	return out


func _grid_h(h: PackedFloat32Array, n: int, half: float, cell: float, x: float, z: float) -> float:
	var ix := clampi(roundi((x + half) / cell), 0, n - 1)
	var iz := clampi(roundi((z + half) / cell), 0, n - 1)
	return h[iz * n + ix]


## Part of the terrain bake-cache key: the relief code lives in its own file.
func cache_extra() -> String:
	return RELIEF.source_code if tithe_relief else "norelief"


## How much of the woods here is fir rather than broadleaf (0..1).
func conifer_share(x: float, z: float) -> float:
	var c := 0.45
	c = maxf(c, 0.9 * (1.0 - smoothstep(scarp_x(z) - 14.0, scarp_x(z) - 4.0, x)))  # on the scarp
	c = maxf(c, 0.85 * smoothstep(0.2, 0.5, _g(x, z, -44.0, -124.0, 34.0) + _g(x, z, 46.0, -118.0, 36.0)))  # gap hills
	c = maxf(c, 0.7 * smoothstep(150.0, 170.0, z))  # the south ridge crest
	var dr := absf(z - river_z(x))
	c *= 0.35 + 0.65 * smoothstep(8.0, 30.0, dr)  # alders and willows by the water
	return clampf(c, 0.0, 1.0)


func conifers(x: float, z: float) -> float:
	return forest(x, z) * conifer_share(x, z)


## Broadleaf trees: the rest of the woods, plus lone trees in the fields and hedgerows.
func broadleaf(x: float, z: float) -> float:
	return forest(x, z) * (1.0 - conifer_share(x, z)) + 0.012
