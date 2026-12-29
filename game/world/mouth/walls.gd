extends "res://game/world/mouth/mouth_part.gd"
## The quarry's other walls, out of scanned rock (Poly Haven, CC0, assets/CREDITS.md): buttresses and ledges laid along the terrain's
## faces, broken tops, fallen blocks and gravel at the foot, dry grass and heather on the rims and the hill seen from the door.
## Everything here is laid out in the zone's own metres (x east, z south, floor y 12) and turned into the mouth's metres at the end.
## Meshes: tools/gullet_mouth/walls.py.

const SHADER := preload("res://game/world/mouth/walls.gdshader")
const DIR := "res://assets/quarry_mouth/walls/"
const PH := "res://assets/quarry_mouth/polyhaven/"
const SCAN := {"cliff_a": "namaqualand_cliff_02", "cliff_b": "namaqualand_cliff_02", "mount": "mountainside",
		"block_a": "namaqualand_boulder_03", "block_b": "namaqualand_boulder_02", "stone": "namaqualand_boulder_05"}

## Where nothing may be dropped: [x, z, r] (the ladder, the workers' gear, stacks, crane, enemy places, Mill Lane's end).
const KEEP := [[-150.0, -86.0, 2.4], [-155.0, -87.6, 1.8], [-152.0, -85.3, 1.0], [-156.5, -86.0, 1.0], [-143.8, -88.6, 2.0],
		[-146.8, -88.2, 2.0], [-137.8, -86.4, 2.4], [-163.0, -106.0, 2.6], [-137.0, -107.2, 2.6], [-155.0, -105.8, 3.0],
		[-133.5, -92.5, 2.4], [-151.5, -107.7, 1.7], [-147.0, -107.5, 1.7], [-149.4, -106.2, 1.0], [-143.6, -110.2, 1.4],
		[-140.6, -110.6, 1.4], [-150.0, -108.5, 2.0], [-154.0, -113.6, 1.8], [-158.0, -114.4, 2.8], [-143.0, -106.6, 1.4],
		[-139.8, -104.0, 1.4], [-141.6, -106.6, 0.8], [-140.0, -106.0, 1.4], [-131.5, -104.4, 2.5], [-130.8, -88.5, 2.5],
		[-137.0, -98.6, 3.0], [-148.0, -98.0, 5.0], [-138.0, -90.0, 1.0], [-148.5, -100.5, 1.2], [-150.0, -91.0, 1.2], [-150.0, -78.5, 3.0]]

var _rng := RandomNumberGenerator.new()
var _sets := {}                              # "sector/mesh" -> transforms
var _faces := PackedVector3Array()
var _col := {}
var _ground_mat: Material
var _heaps := SurfaceTool.new()      # all the slopes, in the zone's metres
var _heap_count := 0
var _to_local := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(-98.0, -12.0, 169.0))


func build() -> void:
	if terrain == null:
		return
	_rng.seed = 4417
	_ground_mat = _find_ground_mat()
	_heaps.begin(Mesh.PRIMITIVE_TRIANGLES)
	# south wall (the ladder's)          from                 to                  into the rock  floor  most it rises
	_run_wall("south", Vector2(-169.0, -88.0), Vector2(-139.5, -88.0), Vector2(0, 1), 12.0, 14.0)
	# its buttresses [x, z to start from, into the rock, floor, how far out, scale, height]; the first two close a deep cleft
	_buttress("south", Vector2(-161.9, -88.0), Vector2(0, 1), 12.0, 2.5, 0.52, 12.5)
	_buttress("south", Vector2(-156.4, -88.0), Vector2(0, 1), 12.0, 0.35, 0.44, 11.0, true)
	_buttress("south", Vector2(-143.2, -88.0), Vector2(0, 1), 12.0, 1.8, 0.45, 7.5)
	# the face that turns south past the ladder wall, seen beside Mill Lane
	_run_wall("south", Vector2(-136.5, -83.0), Vector2(-136.5, -62.0), Vector2(-1, 0), 11.8, 8.0)
	_buttress("south", Vector2(-136.5, -73.0), Vector2(-1, 0), 11.8, 1.5, 0.5, 7.0)
	# north: the low step (quarried: wedge-cut faces between the rough stretches), the middle bench, the tall face behind the crane
	_run_step("north", -167.0, -143.0, -106.0, 12.0, 3.0)
	_run_step("north", -166.0, -141.0, -109.4, 15.0, 3.0)
	_run_wall("north", Vector2(-169.0, -112.6), Vector2(-139.0, -112.6), Vector2(0, -1), 18.0, 9.5)
	_buttress("north", Vector2(-163.5, -113.0), Vector2(0, -1), 18.0, 1.5, 0.45, 9.0)
	_buttress("north", Vector2(-147.0, -113.0), Vector2(0, -1), 18.0, 1.2, 0.4, 7.0)
	_buttress("north", Vector2(-152.0, -113.0), Vector2(0, -1), 17.0, 1.9, 0.42, 12.0)   # two tall faces through the rows
	_buttress("north", Vector2(-142.0, -113.0), Vector2(0, -1), 17.0, 1.7, 0.5, 10.5)
	# rubble slopes, from the floor up to a bench and from bench to bench [from, to, into the rock, floor, how high]
	_slope("north", Vector2(-168.0, -106.0), Vector2(-142.0, -106.0), Vector2(0, -1), 12.0, 1.9)
	_slope("north", Vector2(-167.0, -109.2), Vector2(-141.0, -109.2), Vector2(0, -1), 15.0, 2.1)
	_slope("north", Vector2(-167.0, -112.4), Vector2(-139.0, -112.4), Vector2(0, -1), 18.0, 1.7)
	_slope("south", Vector2(-168.0, -88.0), Vector2(-157.5, -88.0), Vector2(0, 1), 12.0, 1.8)
	_slope("south", Vector2(-147.0, -88.0), Vector2(-139.5, -88.0), Vector2(0, 1), 12.0, 1.3)
	_slope("south", Vector2(-136.5, -82.0), Vector2(-136.5, -62.0), Vector2(-1, 0), 11.8, 1.5)
	# the nose north of the clearing
	_run_wall("east", Vector2(-134.0, -117.0), Vector2(-134.0, -93.0), Vector2(1, 0), 12.0, 9.0)
	_buttress("east", Vector2(-135.0, -111.0), Vector2(1, 0), 12.0, 1.2, 0.48, 9.0)
	_slope("east", Vector2(-135.0, -114.0), Vector2(-135.0, -93.0), Vector2(1, 0), 12.0, 1.4)
	# the straight lips of the benches, broken
	_ledge("south", Vector2(-169.0, -90.8), Vector2(-165.6, -90.8), 14.5)
	_ledge("north", Vector2(-167.0, -108.2), Vector2(-142.0, -108.2), 15.0)
	_ledge("north", Vector2(-168.0, -111.2), Vector2(-140.0, -111.2), 18.0)
	_hill()
	_heaps.generate_normals()
	if _ground_mat != null:
		put(_heaps.commit(), _to_local, _ground_mat, 0.0, false).set_instance_shader_parameter(&"quarry_on", 1.0)
	var tuft_mat := _tuft_mat()
	var scan_mats := {}
	var made := {}
	for k: String in _sets:
		var n: String = k.split("/")[1]
		if n in ["grass", "heath", "roots"]:
			if not made.has(n):
				made[n] = _roots() if n == "roots" else _tuft(n == "heath")
			many(made[n], _sets[k], tuft_mat, 75.0, false)
			continue
		var scan: String = "rock_face_03" if n == "cut" else SCAN[n]
		var shady := k.begins_with("north/")
		var key := scan + ("/shade" if shady else ("/fire" if k.begins_with("south/") else ""))
		if not scan_mats.has(key):
			scan_mats[key] = _mat(scan)
			if key.ends_with("/fire"):
				(scan_mats[key] as ShaderMaterial).shader = _fire_shader()
			if shady:
				(scan_mats[key] as ShaderMaterial).set_shader_parameter(&"bright", 1.45)
				(scan_mats[key] as ShaderMaterial).set_shader_parameter(&"fill", 0.14)
		if not made.has(n):
			made[n] = _cut_face() if n == "cut" else load(DIR + n + ".obj")
		many(made[n], _sets[k], scan_mats[key], 70.0 if n == "stone" else 0.0, (n.begins_with("cliff") or n == "mount") and not k.begins_with("east"))
	if not "rawcol" in OS.get_cmdline_user_args():
		# One closed skin over all the rock, the crag's too, so nobody slips in between the pieces (tools/gullet_mouth/quarry_col.py).
		_faces = (load(DIR + "quarry_col.obj") as Mesh).get_faces()
		for i in _faces.size():
			_faces[i] = _to_local * _faces[i]
	if not _faces.is_empty():
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(_faces)
		_shape(sh, Transform3D.IDENTITY)


## The walls' shader with its own lamp lighting, for the ladder wall: within reach of the campfire a lamp's orange is taken
## most of the way to white, or the grey rock reads as painted rust. The sun is left as it is.
func _fire_shader() -> Shader:
	var s := Shader.new()
	s.code = SHADER.code + """
void light() {
	vec3 lc = LIGHT_COLOR;
	if (!LIGHT_IS_DIRECTIONAL) {
		lc = mix(lc, vec3(dot(lc, vec3(0.3, 0.55, 0.15))), 0.55 * smoothstep(13.0, 9.0, distance(wp, fire)));
	}
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * lc / PI;
}
"""
	return s


func _mat(scan: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"scan_c", load(PH + "%s/%s_diff.jpg" % [scan, scan]))
	m.set_shader_parameter(&"scan_n", load(PH + "%s/%s_nor.jpg" % [scan, scan]))
	m.set_shader_parameter(&"scan_r", load(PH + "%s/%s_arm.jpg" % [scan, scan]))
	m.set_shader_parameter(&"rock", load(PH + "rock_face_03/rock_face_03_diff.jpg"))
	var noise := (load("res://levels/common/materials/terrain_pbr.tres") as ShaderMaterial).get_shader_parameter(&"noise_tex") as Texture2D
	m.set_shader_parameter(&"noise_tex", noise)
	m.set_shader_parameter(&"fire", Vector3(-155.0, 12.6, -87.6))   # the workers' campfire, in world metres
	return m


func _h(x: float, z: float) -> float:
	return terrain.height_at(x, z)


func _clear(x: float, z: float, r: float) -> bool:
	for c: Array in KEEP:
		if Vector2(x - c[0], z - c[1]).length() < c[2] + r:
			return false
	return true


func _add(sector: String, n: String, xf: Transform3D, bump := false) -> void:
	var local := _to_local * xf
	if n == "block_b":
		n = "block_a"
	if n in ["grass", "heath", "roots", "stone"]:
		sector = "all"
	elif sector == "hill":
		sector = "east"
	var k := sector + "/" + n
	if not _sets.has(k):
		_sets[k] = []
	_sets[k].append(local)
	if bump:
		_bump(n, xf)


## Its true shape, as far up as anyone can touch it from the floor or a bench.
func _bump(n: String, xf: Transform3D) -> void:
	if n == "cut":
		var box := BoxMesh.new()
		box.size = Vector3(1.5, 2.8, 0.8)
		for v in box.get_faces():
			_faces.append(_to_local * xf * (v + Vector3(0, 1.4, -0.4)))
		return
	if not _col.has(n):
		var src: String = SCAN[n]
		_col[n] = (load(PH + "%s/%s_col.obj" % [src, src]) as Mesh).get_faces()
	var f: PackedVector3Array = _col[n]
	var mirror := n == "cliff_b"
	var local := _to_local * xf
	for i in range(0, f.size(), 3):
		var a := f[i]
		var b := f[i + 1]
		var c := f[i + 2]
		if mirror:
			a.x = -a.x
			b.x = -b.x
			c.x = -c.x
			var t := b
			b = c
			c = t
		_faces.append_array([local * a, local * b, local * c])


## First place going into the rock where the ground stands above `y`.
func _foot(from: Vector2, inward: Vector2, y: float) -> Vector2:
	for i in 40:
		var p := from + inward * (i * 0.25)
		if _h(p.x, p.y) > y:
			return p
	return from + inward * 5.0


static func _face(inward: Vector2, yaw_off: float, tip: float, roll: float, s: Vector3, at: Vector3) -> Transform3D:
	var b := Basis(Vector3.UP, atan2(-inward.x, -inward.y) + yaw_off) * Basis(Vector3.RIGHT, tip) * Basis(Vector3.BACK, roll)
	return Transform3D(b * Basis.from_scale(s), at)


## A stretch of the long cliff scan, its face `out` metres before the terrain's foot `f`, reaching from floor `y0` up `high`.
## The scan leans back as it lies, so it is tipped forward to stand upright; wide and high stay near each other (no drawn-out layers).
func _stretch(sector: String, n: String, f: Vector2, inward: Vector2, y0: float, high: float, out: float, wide: float, bump: bool, lean := 0.0) -> void:
	var sy := high / 6.6
	var sz := sy * 0.65
	var p := f + inward * (2.75 * sz - out)
	_add(sector, n, _face(inward, _rng.randf_range(-0.07, 0.07), atan(0.6 * sz / sy), lean + _rng.randf_range(-0.05, 0.05),
			Vector3(wide, sy, sz), Vector3(p.x, y0 + 0.75 * sy - 0.3, p.y)), bump)


## A tall face: overlapping stretches of cliff in two rows, the lower standing further out (a ledge between them), blocks and turf
## on the broken top, rubble at the foot.
func _run_wall(sector: String, from: Vector2, to: Vector2, inward: Vector2, floor_y: float, most: float) -> void:
	var length := from.distance_to(to)
	var dir := (to - from) / length
	var mid := from + dir * length * 0.5
	var deep := _foot(mid, inward, floor_y + 0.8) + inward * 3.0
	var rows := 2 if clampf(_h(deep.x, deep.y) - floor_y, 2.0, most) > 7.5 else 1
	var i := 0
	for r in rows:
		var s := 4.0 + r * 1.5
		while s < length - 2.0:
			var at := from + dir * s
			var foot := _foot(at, inward, floor_y + 0.8)
			var back := foot + inward * 3.0
			var tall := clampf(_h(back.x, back.y) - floor_y, 2.0, most)
			var row_h := tall / rows
			var high := row_h + _rng.randf_range(0.6, 1.8)
			var wide := clampf(high / 6.6 * _rng.randf_range(0.65, 0.85), 0.3, 0.75)
			var near_ladder := absf(at.x + 150.0) < 10.0 * wide + 1.5 and at.y > -92.0 and at.y < -84.0
			var out := _rng.randf_range(0.7, 1.3) if r == 0 else _rng.randf_range(0.1, 0.45)
			if near_ladder:
				out = 0.15
				if r == rows - 1:
					high = row_h + 0.2
			var f := _foot(at, inward, floor_y + 0.8 + r * row_h * 0.6)
			var lift := 0.0
			if sector == "north":
				var size := _rng.randf_range(0.7, 1.35)
				wide *= size
				high *= lerpf(1.0, size, 0.7)
				lift = _rng.randf_range(-0.9, 0.7) * r
			if sector == "north" and i % 3 == 1:   # rolled well over, so its blocks no longer lie in courses
				_stretch(sector, "cliff_b" if i % 2 == 0 else "cliff_a", f, inward, floor_y + r * (row_h - 0.6) + lift, high * 1.15, out + 0.25, wide * 0.6, true,
						(0.55 if i % 2 == 0 else -0.45))
			elif i % 3 == 2 and not near_ladder and (sector != "north" or r == 0):   # a jagged crag between the blocky stretches, the same rock as round the door
				_crag(sector, f, inward, floor_y + r * (row_h - 0.6) + lift, high, out, wide)
			else:
				_stretch(sector, "cliff_a" if i % 2 == 0 else "cliff_b", f, inward, floor_y + r * (row_h - 0.6) + lift, high, out, wide, r == 0 or not near_ladder)
			s += wide * _rng.randf_range(10.5, 12.5)
			i += 1
	_brow(sector, from, to, inward, floor_y, most)
	_rubble(sector, from, to, inward, floor_y)


## A wide piece of the tall crag scan set in a row of cliff.
func _crag(sector: String, f: Vector2, inward: Vector2, y0: float, high: float, out: float, wide: float) -> void:
	var sx := wide * 1.5
	var p := f + inward * (2.3 * sx - out - 0.2)
	_add(sector, "mount", _face(inward, _rng.randf_range(-0.2, 0.2), 0.0, _rng.randf_range(-0.1, 0.1), Vector3(sx, high / 9.6, sx), Vector3(p.x, y0 - 0.4, p.y)), true)


## A crag standing well out from a face.
func _buttress(sector: String, at: Vector2, inward: Vector2, floor_y: float, out: float, wide: float, high: float, blocky := false) -> void:
	var f := _foot(at, inward, floor_y + 0.8)
	var sz := wide * 1.25
	var p := f + inward * (2.3 * sz - out)
	var yaw := _rng.randf_range(-0.2, 0.2)
	var roll := _rng.randf_range(-0.05, 0.05)
	if blocky:   # the cliff's blocks: the crag scan's thin blades poked through the pieces beside it here
		var keep_state := _rng.state
		_stretch(sector, "cliff_b", f, inward, floor_y, high, out, wide, true)
		_rng.state = keep_state
	else:
		_add(sector, "mount", _face(inward, yaw, 0.0, roll, Vector3(wide, high / 10.5, sz), Vector3(p.x, floor_y - 0.5, p.y)), true)
	for i in 5:
		_fallen(sector, f - inward * _rng.randf_range(out - 0.2, out + 0.9) + inward.orthogonal() * _rng.randf_range(-2.4, 2.4), _rng.randf_range(0.3, 0.75))


## A heap of spoil and scree against a face: its own surface in the terrain's stony earth, with blocks and stones over it.
## It dies away where something stands (the camp's gear, the stacks, the ladder).
func _slope(sector: String, from: Vector2, to: Vector2, inward: Vector2, floor_y: float, most: float) -> void:
	var length := from.distance_to(to)
	var dir := (to - from) / length
	var cols := int(length / 0.7) + 1
	const ROWS := 6
	var pts := PackedVector3Array()
	var highs := PackedFloat32Array()
	for c in cols + 1:
		var s := length * c / cols
		var at := from + dir * s
		var f := _foot(at, inward, floor_y + 0.8)
		var hm := most * clampf(0.55 + 0.6 * sin(s * 0.62 + from.x) + 0.35 * sin(s * 1.7 + from.y), 0.0, 1.0)
		hm *= minf(clampf(s / 2.0, 0.0, 1.0), clampf((length - s) / 2.0, 0.0, 1.0))
		# nothing heaped over what stands there
		for t: float in [0.3, 1.0, 2.0]:
			var q := f - inward * t
			if not _clear(q.x, q.y, 0.3):
				hm *= 0.15 if t < 1.0 else 0.4
		highs.append(hm)
		var reach := hm * 1.5 + 0.4
		for r in ROWS:
			var t := r / float(ROWS - 1)
			var q := f + inward * 0.35 * (1.0 - t) - inward * reach * t
			var rough := (sin(q.x * 3.1 + q.y * 1.3) + sin(q.x * 1.7 - q.y * 4.1)) * 0.09 * (1.0 - t)
			var y := floor_y + hm * pow(1.0 - t, 1.25) + rough
			if r == ROWS - 1:
				y = minf(_h(q.x, q.y), floor_y) - 0.12
			pts.append(Vector3(q.x, y, q.y))
	var st := _heaps
	var base := _heap_count
	_heap_count += pts.size()
	for v in pts:
		st.set_color(Color(0, 0, 0, 1))
		st.set_uv(Vector2.ZERO)
		st.set_uv2(Vector2(1.0, 99.0))
		st.add_vertex(v)
	for c in cols:
		if highs[c] < 0.12 and highs[c + 1] < 0.12:
			continue
		for r in ROWS - 1:
			var a := c * ROWS + r
			for tri: Array in [[a, a + ROWS, a + ROWS + 1], [a, a + ROWS + 1, a + 1]]:
				var i0: int = tri[0]
				var i1: int = tri[1]
				var i2: int = tri[2]
				if (pts[i1] - pts[i0]).cross(pts[i2] - pts[i0]).y > 0.0:   # front faces wind clockwise
					var swap := i1
					i1 = i2
					i2 = swap
				st.add_index(base + i0)
				st.add_index(base + i1)
				st.add_index(base + i2)
				_faces.append_array([_to_local * pts[i0], _to_local * pts[i1], _to_local * pts[i2]])
		# blocks and stones bedded into it
		for j in 3:
			var r := _rng.randi_range(0, ROWS - 2)
			var u := _rng.randf()
			var p := pts[c * ROWS + r].lerp(pts[(c + 1) * ROWS + r + 1], u)
			if _clear(p.x, p.z, 0.0):
				var big := j == 0 and _rng.randf() < 0.45
				var k := _rng.randf_range(0.28, 0.55) if big else _rng.randf_range(0.14, 0.4)
				if big:
					_add(sector, "block_a" if _rng.randf() < 0.5 else "block_b", Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.6, 0.6),
							_rng.randf() * TAU, _rng.randf_range(-0.6, 0.6))).scaled(Vector3(k, k, k)), p - Vector3(0, 0.45 * k, 0)))
				else:
					_add(sector, "stone", Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf() * TAU,
							_rng.randf_range(-0.5, 0.5))).scaled(Vector3(k, k, k)), p - Vector3(0, 0.15 * k, 0)))
		if _rng.randf() < 0.22 and highs[c] > 0.3:
			var p := pts[c * ROWS + 3]
			_add(sector, "grass", Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), p - Vector3(0, 0.05, 0)))


## The material the terrain's quarry chunks are drawn with.
func _find_ground_mat() -> Material:
	for mi: MeshInstance3D in terrain.find_children("*", "MeshInstance3D", true, false):
		if mi.get_instance_shader_parameter(&"quarry_on") == 1.0:
			return mi.material_override
	return null


## The broken top: blocks bedded deep into the lip, turf hanging over it, roots down the face.
func _brow(sector: String, from: Vector2, to: Vector2, inward: Vector2, floor_y: float, most: float) -> void:
	var length := from.distance_to(to)
	var dir := (to - from) / length
	var s := 0.5
	while s < length:
		var at := from + dir * s
		var foot := _foot(at, inward, floor_y + 0.8)
		var deep := foot + inward * 3.0
		var top := minf(_h(deep.x, deep.y), floor_y + most + 1.0)
		var lip := _foot(at, inward, top - 0.4)
		if _clear(lip.x, lip.y, 1.0):
			var big := _rng.randf()
			var k := lerpf(0.7, 1.8, big * big)
			var p := lip + inward * _rng.randf_range(0.4, 0.9)
			_add(sector, "block_a" if _rng.randf() < 0.6 else "block_b", Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.2, 0.2),
					_rng.randf() * TAU, _rng.randf_range(-0.2, 0.2))) * Basis.from_scale(Vector3(k, k * _rng.randf_range(0.45, 0.75), k)),
					Vector3(p.x, minf(_h(p.x, p.y), top) - 0.55 * k, p.y)), k > 1.1)
		# turf along the very edge, tipped out over the drop
		var tipped := Basis(inward.orthogonal().normalized().x * Vector3.RIGHT + inward.orthogonal().normalized().y * Vector3.BACK, 0.7)
		if tipped * Vector3.UP != Vector3.UP and (tipped * Vector3.UP).dot(Vector3(inward.x, 0, inward.y)) > 0.0:
			tipped = tipped.inverse()
		for j in 4:
			var g := lip + inward * _rng.randf_range(-0.05, 0.25) + dir * _rng.randf_range(-1.0, 1.0)
			var k := _rng.randf_range(1.0, 1.9)
			_add(sector, "grass", Transform3D(tipped * Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(k, k, k)), Vector3(g.x, _h(g.x, g.y) - 0.08, g.y)))
		for j in 3:
			_grass(sector, "grass", lip + inward * _rng.randf_range(0.2, 1.8) + dir * _rng.randf_range(-1.0, 1.0), _rng.randf_range(0.8, 1.6))
		if _rng.randf() < 0.4:
			var r := lip - inward * 0.25
			_add(sector, "roots", _face(inward, _rng.randf_range(-0.2, 0.2), 0.0, 0.0, Vector3.ONE * _rng.randf_range(0.7, 1.4), Vector3(r.x, top - 0.45, r.y)))
		s += _rng.randf_range(1.1, 2.2)


func _grass(sector: String, kind: String, p: Vector2, k: float) -> void:
	_add(sector, kind, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(k, k, k)), Vector3(p.x, _h(p.x, p.y) - 0.04, p.y)))


## A fallen block on the ground at p, if the place is free. Under 0.4 m high nothing bumps into it.
func _fallen(sector: String, p: Vector2, k: float, y := INF) -> void:
	if not _clear(p.x, p.y, k * 1.3):
		return
	var n := "block_a" if _rng.randf() < 0.55 else "block_b"
	var gy := _h(p.x, p.y) if y == INF else y
	var xf := Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf() * TAU, _rng.randf_range(-0.35, 0.35))).scaled(
			Vector3(k, k * _rng.randf_range(0.7, 1.2), k)), Vector3(p.x, gy - 0.25 * k, p.y))
	_add(sector, n, xf, k > 0.45)


func _scree(sector: String, p: Vector2, k: float, y := INF) -> void:
	if _clear(p.x, p.y, 0.0) or k < 0.35:
		var gy := _h(p.x, p.y) if y == INF else y
		_add(sector, "stone", Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3))).scaled(
				Vector3(k, k, k)), Vector3(p.x, gy - 0.12 * k, p.y)))


## Debris at the foot: a few big fallen blocks, drifts of smaller ones and gravel, thinning away from the face.
func _rubble(sector: String, from: Vector2, to: Vector2, inward: Vector2, floor_y: float) -> void:
	var length := from.distance_to(to)
	var dir := (to - from) / length
	var s := 0.8
	while s < length:
		var at := from + dir * s
		var f := _foot(at, inward, floor_y + 0.8)
		var drift := _rng.randf()
		var p := f - inward * _rng.randf_range(0.5, 1.3)
		_fallen(sector, p, _rng.randf_range(0.35, 0.6) + (0.55 if drift > 0.72 else 0.0))
		if drift > 0.45:
			_fallen(sector, p - inward * _rng.randf_range(0.2, 0.8) + dir * _rng.randf_range(-1.0, 1.0), _rng.randf_range(0.2, 0.4))
		for j in int(2 + drift * 5):
			var g := f - inward * (_rng.randf() * _rng.randf() * 3.0 + 0.2) + dir * _rng.randf_range(-1.0, 1.0)
			_scree(sector, g, _rng.randf_range(0.14, 0.34))
		if _rng.randf() < 0.5:
			var t := f - inward * _rng.randf_range(0.2, 1.0)
			if _clear(t.x, t.y, 0.0):
				_grass(sector, "grass", t, _rng.randf_range(0.5, 1.0))
		s += _rng.randf_range(1.0, 2.0)


## A bench face about 3 m high: rough stretches of rock and squared, wedge-split faces turn about, a little out from the terrain.
func _run_step(sector: String, x0: float, x1: float, z: float, floor_y: float, tall: float) -> void:
	var x := x0 + 1.6
	var i := 0
	var inward := Vector2(0, -1)
	while x < x1:
		var f := _foot(Vector2(x, z), inward, floor_y + 0.8)
		var tight := not _clear(x, f.y + 0.6, 0.0)
		if i % 2 == 0:
			var high := tall + _rng.randf_range(-0.2, 0.7)
			_stretch(sector, "cliff_a" if i % 4 == 0 else "cliff_b", f, inward, floor_y, high, 0.15 if tight else _rng.randf_range(0.35, 0.8),
					_rng.randf_range(0.22, 0.3), true)
			x += _rng.randf_range(3.0, 3.8)
		else:
			for j in 2:   # two blocks' worth, one split further back than the other
				var out := 0.12 if tight else _rng.randf_range(0.15, 0.6)
				var p := Vector2(x + j * 1.35 - 0.5, f.y + out + 0.45 - 0.22 * j)
				_add(sector, "cut", Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.04, 0.02), _rng.randf_range(-0.12, 0.12), _rng.randf_range(-0.03, 0.03) + 0.09 * j)).scaled(
						Vector3(_rng.randf_range(0.85, 1.15), tall * _rng.randf_range(0.55, 1.05) / 3.0, 1.0)), Vector3(p.x, floor_y - 0.15, p.y)), true)
			for h: Array in [[0.15, 0.62], [1.15, 0.42], [2.0, 0.3]]:   # [height, size]
				var k: float = h[1]
				var at := Vector2(x + 0.2 + _rng.randf_range(-0.2, 0.2), f.y + (0.3 if tight else 0.55))
				_add(sector, "block_a", Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.5, 0.5))) * Basis.from_scale(
						Vector3(k * 0.8, k * 1.4, k * 0.8)), Vector3(at.x, floor_y + h[0] - 0.2, at.y - 0.25 * h[0])), true)
			x += _rng.randf_range(3.0, 3.6)
		i += 1
	if floor_y < 13.0:
		_rubble(sector, Vector2(x0, z), Vector2(x1, z), inward, floor_y)


## A squared face 1.6 m wide and 3 m high as the quarrymen left it: a broken-off top corner, uneven dressing and a row of wedge holes.
func _cut_face() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 911
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 6
	const NY := 8
	var grid := []
	for j in NY + 1:
		for i in NX + 1:
			var x := -0.8 + 1.6 * i / NX
			var y := 3.0 * j / NY
			var z := r.randf_range(-0.07, 0.07) + (0.09 if j % 3 == 2 else 0.0)
			if i == 0 or i == NX:
				z -= 0.16
			if j == NY:
				y += r.randf_range(-0.18, 0.12)
				z -= 0.12
			if i >= NX - 1 and j >= NY - 1:   # the missing corner
				y -= 0.45 if i == NX else 0.22
				z -= 0.2
			grid.append(Vector3(x, y, z))
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:   # a-b-c-d clockwise seen from outside
		for v: Vector3 in [a, b, c, a, c, d]:
			st.set_color(col)
			st.set_uv(Vector2(v.x + v.z * 0.6, -v.y - v.z * 0.4) / 2.7)
			st.add_vertex(v)
	for j in NY:
		for i in NX:
			var k := j * (NX + 1) + i
			quad.call(grid[k], grid[k + NX + 1], grid[k + NX + 2], grid[k + 1], Color.WHITE)
	var back := Vector3(0, 0, -0.8)
	for i in NX:   # top
		var k := NY * (NX + 1) + i
		quad.call(grid[k], grid[k] + back, grid[k + 1] + back, grid[k + 1], Color.WHITE)
	for j in NY:   # sides
		var l := j * (NX + 1)
		var e := l + NX
		quad.call(grid[l] + back, grid[l + NX + 1] + back, grid[l + NX + 1], grid[l], Color.WHITE)
		quad.call(grid[e], grid[e + NX + 1], grid[e + NX + 1] + back, grid[e] + back, Color.WHITE)
	for i in 5:   # wedge holes, narrower at the foot
		var x := -0.62 + i * 0.29 + r.randf_range(-0.03, 0.03)
		var y := 1.95 + r.randf_range(-0.03, 0.03)
		var z := 0.14
		quad.call(Vector3(x - 0.02, y, z), Vector3(x - 0.06, y + 0.2, z), Vector3(x + 0.06, y + 0.2, z), Vector3(x + 0.02, y, z), Color(0.34, 0.31, 0.28))
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## A few roots hanging out over a lip and down the face (local: +z out of the face, y 0 at the lip).
func _roots() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 55
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in 6:
		var p := Vector3(r.randf_range(-0.5, 0.5), 0.45, r.randf_range(-0.35, -0.1))
		var w := r.randf_range(0.022, 0.045)
		var drop := r.randf_range(0.7, 2.0)
		for k in 6:
			var t := (k + 1) / 6.0
			var q := Vector3(p.x + r.randf_range(-0.12, 0.12), 0.45 - drop * t * t - 0.12 * t, minf(-0.2 + t * 1.2, 0.3) + r.randf_range(-0.06, 0.06))
			var w2 := w * 0.75
			for v: Vector3 in [p - Vector3(w, 0, 0), q - Vector3(w2, 0, 0), q + Vector3(w2, 0, 0), p - Vector3(w, 0, 0), q + Vector3(w2, 0, 0), p + Vector3(w, 0, 0)]:
				st.set_color(Color(0.13, 0.09, 0.06))
				st.set_normal(Vector3(0, 0.4, 0.9))
				st.add_vertex(v)
			p = q
			w = w2
	return st.commit()


## A straight ledge: blocks of every size sat on and over its lip so the line is lost, and fallen ones under it.
func _ledge(sector: String, from: Vector2, to: Vector2, top: float) -> void:
	var length := from.distance_to(to)
	var dir := (to - from) / length
	var s := 0.4
	while s < length:
		var p := from + dir * s + Vector2(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3))
		p += Vector2(0, -0.25)
		if _clear(p.x, p.y, 0.5):
			var k := _rng.randf_range(0.45, 1.1)
			if _h(p.x, p.y) > top - 0.6:
				var xf := Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3))) * Basis.from_scale(
						Vector3(k, k * _rng.randf_range(0.6, 1.0), k)), Vector3(p.x, top - k * _rng.randf_range(0.55, 0.9), p.y))
				_add(sector, "block_a" if _rng.randf() < 0.65 else "block_b", xf, true)
			_scree(sector, p + Vector2(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.5, 0.5)), _rng.randf_range(0.2, 0.34), top)
			if _rng.randf() < 0.45:
				_grass(sector, "grass", p + Vector2(_rng.randf_range(-0.8, 0.8), _rng.randf_range(-0.8, 0.8)), _rng.randf_range(0.6, 1.1))
		s += _rng.randf_range(0.9, 1.9)


## The big hill north-east: rock breaking out of the heath in a few bands, tufts of heather and dead grass between.
func _hill() -> void:
	for c: Array in [[-121.0, -119.0], [-112.0, -125.0], [-117.0, -133.0], [-104.0, -119.0], [-99.0, -132.0], [-108.0, -141.0], [-93.0, -122.0]]:
		var at := Vector2(c[0], c[1])
		var down := -Vector2(_h(at.x + 2.0, at.y) - _h(at.x - 2.0, at.y), _h(at.x, at.y + 2.0) - _h(at.x, at.y - 2.0)).normalized()
		if down == Vector2.ZERO:
			down = Vector2(0, 1)
		var across := down.orthogonal()
		for j in 2:
			var p := at + across * (j * 4.0 - 2.0) + down * _rng.randf_range(-1.0, 1.0)
			var sy := _rng.randf_range(0.34, 0.5)
			var sc := Vector3(sy * _rng.randf_range(0.85, 1.1), sy, sy * 0.8)
			_add("hill", "cliff_a" if j == 0 else "cliff_b", _face(-down, _rng.randf_range(-0.3, 0.3), 0.3, _rng.randf_range(-0.12, 0.12),
					sc, Vector3(p.x, _h(p.x, p.y) - 2.6 * sy, p.y)))
		for j in 4:
			var p := at + across * _rng.randf_range(-6.0, 6.0) + down * _rng.randf_range(0.5, 4.0)
			var k := _rng.randf_range(0.6, 1.4)
			_add("hill", "block_a", Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, 0.0)).scaled(Vector3(k, k, k)),
					Vector3(p.x, _h(p.x, p.y) - 0.45 * k, p.y)))
	var placed := 0
	while placed < 420:
		var p := Vector2(_rng.randf_range(-128.0, -88.0), _rng.randf_range(-148.0, -104.0))
		if p.x < -131.0 or _h(p.x, p.y) < 14.0:
			continue
		var heath := _rng.randf() < 0.6
		var k := _rng.randf_range(1.0, 2.2)
		for j in 3:
			_grass("hill", "heath" if heath else "grass", p + Vector2(_rng.randf_range(-0.9, 0.9), _rng.randf_range(-0.9, 0.9)), k * _rng.randf_range(0.6, 1.0))
			placed += 1


## A tuft of blades: tall and straw for dead grass, short, dense and brown-purple for heather.
func _tuft(heath: bool) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 77 if heath else 31
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in (22 if heath else 16):
		var a := r.randf() * TAU
		var root := Vector3(cos(a), 0, sin(a)) * r.randf() * (0.3 if heath else 0.13)
		var lean := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.04, 0.28)
		var tip := root + lean + Vector3.UP * r.randf_range(0.14, 0.3) * (1.0 if heath else 1.7)
		var side := Vector3(-sin(a), 0, cos(a)) * (0.035 if heath else 0.014)
		var dark := Color(0.14, 0.09, 0.07) if heath else Color(0.2, 0.16, 0.09)
		var light := Color(0.34, 0.2, 0.24) if heath else Color(0.62, 0.52, 0.3)
		for v: Array in [[root - side, dark], [tip, light.lerp(dark, r.randf() * 0.5)], [root + side, dark]]:
			st.set_color(v[1])
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	return st.commit()


func _tuft_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	m.metallic_specular = 0.1
	return m
