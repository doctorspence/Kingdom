class_name GrassField
extends Node3D
## Tufts of grass that grow around the camera: a few hundred per patch of
## ground, only on grassy ground (not roads, mud, rock or riverbanks), swaying
## in the wind. Patches far from you are removed, so the cost stays small
## however big the zone is. The same spot always grows the same grass.

@export var terrain: ZoneTerrain
## Size of one patch of ground (meters).
@export var chunk_size := 12.0
## How many patches it may plant at once (every 0.15 s).
@export var per_update := 2
## How many patches out from the camera grass grows.
@export var view_chunks := 4
@export var tufts_per_chunk := 440
@export var seed_value := 3
@export var material: Material = preload("res://levels/common/materials/grass.tres")
## 0 = the same even carpet as always. 1 = patches of tall and short, lush and dry grass, and rank
## growth along roads and walls (two fixed noise fields, so the same spot always looks the same).
@export_range(0.0, 1.0) var patchiness := 0.0
## More and thinner blades in each tuft, to stand among the filler grass (turf_field.gd): the Tithelands, the Vale.
@export var fine_blades := false

var _chunks := {}  # Vector2i -> MultiMeshInstance3D
var _tuft: ArrayMesh
var _timer := 0.0
var _last_cell := Vector2i(99999, 99999)
var _n_big := FastNoiseLite.new()
var _n_small := FastNoiseLite.new()
var _wall_lines: Array = []
var _n_type := FastNoiseLite.new()
var _n_bare := FastNoiseLite.new()
var _n_hue := FastNoiseLite.new()
var _n_clump := FastNoiseLite.new()
var _n_crop := FastNoiseLite.new()
## Paved ground where no grass may stand: [centre Vector2, radius]. Filled from the zone's Places
## (cobble paving, every shrine and the camp hearth); more can be added by hand.
var clear_zones: Array = []


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)  # nothing to see: keep the automated checks fast
		return
	_tuft = _make_tuft(fine_blades)
	_n_big.seed = 8801
	_n_big.frequency = 0.03
	_n_small.seed = 8802
	_n_small.frequency = 0.11
	_n_type.seed = 8811
	_n_type.frequency = 0.075
	_n_bare.seed = 8812
	_n_bare.frequency = 0.055
	_n_hue.seed = 8813
	_n_hue.frequency = 0.05
	_n_clump.seed = 8821
	_n_clump.frequency = 0.38
	_n_crop.seed = 8822
	_n_crop.frequency = 0.12
	_find_paved()
	if terrain and terrain.land and terrain.land.get("walls") != null:
		for w in terrain.land.walls:
			_wall_lines.append(w.points)


func _find_paved() -> void:
	var places := get_parent().get_node_or_null("Places") if get_parent() else null
	if places == null:
		return
	for c in places.get_children():
		var n3 := c as Node3D
		if n3 == null:
			continue
		var lp := to_local(n3.global_position)
		var at := Vector2(lp.x, lp.z)
		if "Paving" in String(c.name) or "Cobble" in String(c.name):
			clear_zones.append([at, 7.3 * n3.scale.x])
		elif c.get("shrine_id") != null:
			clear_zones.append([at, 2.2])


## 0 on paved ground, rising to 1 about a metre past its rim (so a few short tufts may sit in the cracks of the rim).
func _paved_factor(x: float, z: float) -> float:
	var f := 1.0
	for zn in clear_zones:
		var d: float = Vector2(x, z).distance_to(zn[0]) - float(zn[1])
		if d < 1.2:
			f = minf(f, smoothstep(0.0, 1.2, d))
	return f


func _process(delta: float) -> void:
	_timer -= delta
	var cam := get_viewport().get_camera_3d()
	if cam == null or terrain == null or _timer > 0.0:
		return
	_timer = 0.15
	var here := _cell_of(to_local(cam.global_position))  # (the zone may stand anywhere in the open world)
	# Grow up to two missing patches per update (nearest first) so there is no hitch.
	var made := 0
	for ring in view_chunks + 1:
		for dz in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dz)) != ring:
					continue
				var cell := here + Vector2i(dx, dz)
				if not _chunks.has(cell) and made < per_update:
					_chunks[cell] = _make_chunk(cell)
					made += 1
	# Remove patches that are now far behind you.
	for cell in _chunks.keys():
		if maxi(absi(cell.x - here.x), absi(cell.y - here.y)) > view_chunks + 2:
			(_chunks[cell] as Node).queue_free()
			_chunks.erase(cell)


func _cell_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / chunk_size), floori(p.z / chunk_size))


func _make_chunk(cell: Vector2i) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(cell.x, cell.y, seed_value))
	var origin := Vector2(cell.x, cell.y) * chunk_size
	var spots: Array[Transform3D] = []
	var dryness := PackedFloat32Array()
	var hue := PackedFloat32Array()
	for i in tufts_per_chunk:
		var x := origin.x + rng.randf() * chunk_size
		var z := origin.y + rng.randf() * chunk_size
		if terrain.outside(x, z) > -3.0:
			continue  # past the edge of the ground mesh: tufts would float in the air
		var y := terrain.height_at(x, z)
		var slope := (absf(terrain.height_at(x + 1.0, z) - y) + absf(terrain.height_at(x, z + 1.0) - y))
		if slope > 0.7 or y < terrain.water_level_at(x, z) + 0.3:
			continue
		var paved := _paved_factor(x, z)
		if paved <= 0.0 or rng.randf() > paved:
			continue  # no grass through the cobbles (a few short tufts only at the very rim)
		# The quarry floor and its opening are worked stone and dust: no grass there, thinning out over the next few metres.
		var qd := maxf(absf(x + 150.0) - 21.0, absf(z + 100.0) - 16.0)
		if qd < 14.0 and rng.randf() > smoothstep(6.0, 14.0, qd):
			continue
		var w := terrain._ground_weights(Vector3(x, y, z), slope)
		# Thicker where it is properly grassy, thin along edges, none on bare ground.
		var keep := pow(w.r, 1.6)
		var big := 0.0
		var size_mult := 1.0
		var cap := 99.0
		var trample := 0.0
		if patchiness > 0.0:
			# Big soft patches (thin and short here, thick and tall there) and a finer second layer.
			big = clampf(_n_big.get_noise_2d(x, z) * 1.6 + 0.5, 0.0, 1.0)
			var fine := clampf(_n_small.get_noise_2d(x, z) * 1.6 + 0.5, 0.0, 1.0)
			keep *= lerpf(1.0, lerpf(0.45, 1.25, big), patchiness)
			size_mult = lerpf(1.0, lerpf(0.7, 1.5, fine), patchiness)
			var road_d := terrain._distance_to_lines(terrain.roads, Vector2(x, z))
			var rank := road_d > 2.8 and road_d < 4.5
			if not rank:
				for wl in _wall_lines:
					var wd := _dist_to_polyline(wl, Vector2(x, z))
					if wd > 0.4 and wd < 1.5:
						rank = true
						break
			if rank:
				size_mult *= lerpf(1.0, 1.3, patchiness)
			# Patch types a few metres across: cropped turf, tall rank grass, bare trampled earth.
			var typ := _n_type.get_noise_2d(x, z)
			var bare := _n_bare.get_noise_2d(x + 300.0, z)
			var turf := smoothstep(0.12, 0.38, typ)
			var tall := smoothstep(-0.12, -0.4, typ)
			size_mult *= lerpf(1.0, 0.42, turf * patchiness)
			size_mult *= lerpf(1.0, 1.55, tall * patchiness)
			keep *= lerpf(1.0, 1.35, turf * patchiness)
			# bare trampled earth: worst near the roads and on the green, empty clearings elsewhere
			var worn := smoothstep(0.45, 0.68, bare) * lerpf(0.18, 1.0, smoothstep(5.5, 3.0, road_d))
			keep *= 1.0 - worn * patchiness * 0.8
			# the village green: where the ground is bare brown, short cropped turf still grows in patches
			var green := smoothstep(16.0, 8.0, Vector2(x, z).distance_to(Vector2(-3.0, 113.0))) * smoothstep(3.0, 4.2, road_d) * (1.0 - worn)
			if green > 0.0:
				keep = maxf(keep, 0.55 * green * (0.5 + 0.5 * smoothstep(-0.2, 0.3, typ)))
				size_mult *= lerpf(1.0, 0.55, green)
			big = clampf(big - 0.5 * turf + 0.25 * tall, 0.0, 1.0)
			# Round 3 (Tithelands only, patchiness > 0): 1-2 m clumps with gaps, more cropped patches,
			# a low strip along the road and in the first view, a trampled camp. Never adds tufts.
			var clump := clampf(_n_clump.get_noise_2d(x, z) * 1.8 + 0.5, 0.0, 1.0)
			keep *= lerpf(1.0, lerpf(0.3, 1.2, clump), patchiness)
			size_mult *= lerpf(1.0, lerpf(0.8, 1.2, clump), patchiness)
			var crop := smoothstep(0.1, 0.3, _n_crop.get_noise_2d(x - 90.0, z + 40.0))
			keep *= lerpf(1.0, 0.8, crop * patchiness)
			size_mult *= lerpf(1.0, 0.45, crop * patchiness)
			# Round 6: the same low strip beside the narrow tracks (towpath, bridge banks), where the camera sits
			# at about 1.5 m and tall blades filled the frame at night.
			var track_d := terrain._distance_to_lines(terrain.tracks, Vector2(x, z))
			var near_road := smoothstep(7.0, 3.0, road_d)
			var near_path := maxf(near_road, smoothstep(6.0, 2.5, track_d))
			var near_view := smoothstep(14.0, 6.0, Vector2(x, z).distance_to(Vector2(-2.8, 116.0)))
			cap = minf(lerpf(3.0, 0.8, maxf(near_road, near_view)), lerpf(3.0, 0.5, near_path))
			var camp_d := Vector2(x, z).distance_to(Vector2(40.0, 128.0))
			var camp := smoothstep(18.0, 9.0, camp_d)
			if camp > 0.0:
				var ang := atan2(z - 128.0, x - 40.0)
				var path_d := INF
				for pa in [0.4, 1.9, 3.3, 4.8]:
					path_d = minf(path_d, absf(sin(ang - pa)) * camp_d)
				var path := smoothstep(1.3, 0.6, path_d) * smoothstep(2.5, 4.0, camp_d)
				var tramp := clampf(camp * 0.75 + path, 0.0, 1.0)
				keep *= 1.0 - 0.6 * tramp
				size_mult *= lerpf(1.0, 0.4, tramp)
				cap = minf(cap, lerpf(3.0, 0.55, camp))
				trample = tramp
			# Round 4 (Tithelands only): the bare ground at the foot of the spawn view gets clumps of cropped turf
			# and a few grass tufts, kept low inside the intro corridor (x -3..3, z -41..85 and x -3..1, z 103..121).
			var sv_d := Vector2(x, z).distance_to(Vector2(-2.8, 110.0))
			var sv := smoothstep(15.0, 7.0, sv_d) * smoothstep(1.8, 3.0, road_d)
			if sv > 0.0:
				var sclump := smoothstep(0.34, 0.6, _n_clump.get_noise_2d(x + 40.0, z - 25.0) * 1.8 + 0.5)
				keep = maxf(keep, 0.95 * sv * sclump * patchiness)
				var in_corridor := (absf(x) < 3.0 and z > -41.0 and z < 85.0) or (x > -3.0 and x < 1.0 and z > 103.0 and z < 121.0)
				cap = minf(cap, 0.45 if in_corridor else 0.9)
				if sclump > 0.0:
					size_mult *= lerpf(1.0, 0.6, sv * sclump)
		if rng.randf() > keep:
			continue
		# Under the trees the turf gives way to leaf litter: fewer, shorter tufts.
		var shade := 0.0
		if terrain.land and terrain.land.has_method("woodland"):
			shade = smoothstep(0.2, 0.7, float(terrain.land.call("woodland", x, z)))
		if rng.randf() < shade * 0.75:
			continue
		var scl := rng.randf_range(0.55, 1.45) * size_mult * (1.0 - 0.35 * shade)
		if patchiness > 0.0:
			scl = minf(scl, cap)
		var grow := Vector3.ONE * scl
		if fine_blades:   # a taller tuft is not a fatter one
			grow = Vector3(pow(scl, 0.6), scl, pow(scl, 0.6))
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(grow)
		spots.append(Transform3D(basis, Vector3(x, y - 0.04, z)))
		if patchiness > 0.0:
			dryness.append(clampf((1.0 - big) * 1.3 - 0.15 + 0.5 * trample + rng.randf_range(-0.08, 0.08), 0.0, 1.0) * patchiness)
			hue.append(clampf(_n_hue.get_noise_2d(x, z) * 2.2, -1.0, 1.0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _tuft
	mm.use_custom_data = patchiness > 0.0
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		if patchiness > 0.0:
			mm.set_instance_custom_data(i, Color(dryness[i], hue[i] * 0.5 + 0.5, 1.0, 0.0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _rain_material() if patchiness > 0.0 else material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = (view_chunks + 0.5) * chunk_size
	mmi.visibility_range_end_margin = chunk_size
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(mmi)
	return mmi


func _dist_to_polyline(pts: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in pts.size() - 1:
		var a := pts[i]
		var ab := pts[i + 1] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * t))
	return best


## One tuft: a clump of fine, tapering blades that bend as they rise. Most are short and
## leafy, a few stand taller (and a very few carry a seed head), all leaning outward from the
## middle like real grass. COLOR.r = height along the blade, COLOR.g = blade shade.
func _make_tuft(fine := false) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := 22 if fine else 12
	for b in blades:
		var a := rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		# The blade's flat face is turned at random around its own length.
		var face := rng.randf() * TAU
		var side := Vector3(cos(face), 0, sin(face))
		var dist := absf(rng.randfn(0.0, 0.11 if fine else 0.07))
		var root := out * dist
		var tall := rng.randf() < 0.22
		var height := rng.randf_range(0.2, 0.42) if not tall else rng.randf_range(0.45, 0.78)
		var lean := rng.randf_range(0.05, 0.28) * (1.0 + height)
		var half := (rng.randf_range(0.006, 0.0105) if fine else rng.randf_range(0.011, 0.02)) * (1.0 + 0.5 * height)
		var shade := rng.randf()
		# Rows up the blade: height fraction, width fraction.
		var rows := [Vector2(0.0, 1.0), Vector2(0.33, 0.9), Vector2(0.66, 0.62), Vector2(0.9, 0.3)]
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		var prev_t := 0.0
		for k in rows.size():
			var t: float = rows[k].x
			# Bends outward more and more toward the tip (a curve, not a straight lean).
			var p: Vector3 = root + out * lean * t * t + Vector3.UP * height * t * (1.0 - 0.18 * t)
			var l: Vector3 = p - side * half * float(rows[k].y)
			var r: Vector3 = p + side * half * float(rows[k].y)
			if k > 0:
				_vert(st, prev_l, prev_t, shade)
				_vert(st, prev_r, prev_t, shade)
				_vert(st, r, t, shade)
				_vert(st, prev_l, prev_t, shade)
				_vert(st, r, t, shade)
				_vert(st, l, t, shade)
			prev_l = l
			prev_r = r
			prev_t = t
		var tip := root + out * lean + Vector3.UP * height * 0.84
		_vert(st, prev_l, prev_t, shade)
		_vert(st, prev_r, prev_t, shade)
		_vert(st, tip, 1.0, shade)
	return st.commit()


func _vert(st: SurfaceTool, v: Vector3, height_factor: float, shade: float) -> void:
	st.set_color(Color(height_factor, shade, 0.0))
	st.set_normal(Vector3.UP)
	st.add_vertex(v)


static var _rain_mat: Material
static var _rain_src: Material


## Tithelands only (patchiness > 0): a copy of the grass material whose blades darken more in rain.
func _rain_material() -> Material:
	if not (material is ShaderMaterial):
		return material
	if _rain_mat == null or _rain_src != material:
		_rain_src = material
		_rain_mat = material.duplicate()
		(_rain_mat as ShaderMaterial).set_shader_parameter("rain_dark", 0.22)
	return _rain_mat
