extends "res://game/world/mouth/mouth_part.gd"
## The heavy squared timber mouth of the Gullet, the boarded working on the ledge above, the long timbers leaning on the
## rock, the broken frame by the door and the sharpened stakes (art pass 2026-12-29). Nothing inside x +-1.65, y 0..3.5.

const Kit := preload("res://game/world/mouth/timber_kit.gd")
const OAK := "res://assets/quarry_mouth/timber/oak.tres"
const END := "res://assets/quarry_mouth/timber/endgrain.tres"

var _rope := SurfaceTool.new()
var _oak := SurfaceTool.new()   # every piece ends up in these two, so the lot is drawn in two calls
var _cuts := SurfaceTool.new()
var _out := 0.0   # how far the whole door frame stands forward, so that the rock does not swallow it
var _rock := PackedVector3Array()   # the rock's own collision triangles round the mouth, to seat timber against it


func build() -> void:
	_read_rock()
	_rope.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rope.set_smooth_group(0xFFFFFFFF)
	_out = _frame_out()
	_finish(_door(), Vector3(0, 0, _out))
	for k: Kit in [_upper(), _lean(), _low_frame(), _stakes(), _debris()]:
		_finish(k)
	put(_oak.commit(), Transform3D.IDENTITY, load(OAK)).name = "Oak"
	put(_cuts.commit(), Transform3D.IDENTITY, load(END)).name = "CutEnds"
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = Color(0.3, 0.25, 0.17)
	hemp.vertex_color_use_as_albedo = true
	hemp.roughness = 1.0
	_rope.generate_normals()
	put(_rope.commit(), Transform3D(Basis.IDENTITY, Vector3(0, 0, _out)), hemp, 60.0).name = "Rope"


func _read_rock() -> void:
	var cliff := get_parent().get_node_or_null(^"Cliff") if get_parent() else null
	if cliff == null:
		return
	for cs: CollisionShape3D in cliff.find_children("*", "CollisionShape3D", true, false):
		var sh := cs.shape as ConcavePolygonShape3D
		if sh == null:
			continue
		var f := sh.get_faces()
		for i in range(0, f.size() - 2, 3):
			var a := cs.transform * f[i]
			var b := cs.transform * f[i + 1]
			var c := cs.transform * f[i + 2]
			if maxf(a.z, maxf(b.z, c.z)) > -0.6 and minf(a.y, minf(b.y, c.y)) < 10.0 \
					and maxf(a.x, maxf(b.x, c.x)) > -7.5 and minf(a.x, minf(b.x, c.x)) < 8.5:
				_rock.append_array([a, b, c])


## How far out of the cliff the rock stands at x, y (`none` if there is no rock there).
func face_z(x: float, y: float, none := 0.3) -> float:
	var best := -100.0
	var from := Vector3(x, y, 6.0)
	for i in range(0, _rock.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(from, Vector3(0, 0, -1), _rock[i], _rock[i + 1], _rock[i + 2])
		if hit != null:
			best = maxf(best, (hit as Vector3).z)
	return none if best < -99.0 else best


## Where a lintel's middle must lie so that it shows in front of the rock at height y.
func _proud(y: float, depth: float, least: float) -> float:
	var f: Array[float] = []
	for i in 13:
		f.append(face_z(-2.6 + i * 0.44, y, 0.0))
	f.sort()
	return clampf(f[9] + 0.22 - depth * 0.5, least, 1.3)


## The stone's front beside the posts, less the posts' own depth.
func _frame_out() -> float:
	var f: Array[float] = []
	for x: float in [-2.45, -2.22, -2.0, -1.88, 1.88, 2.0, 2.22, 2.45]:
		for y: float in [0.5, 1.3, 2.1, 2.9, 3.7, 4.3]:
			f.append(face_z(x, y, 0.0))
	f.sort()
	return clampf(f[int(f.size() * 0.85)] + 0.1 - 0.8, 0.0, 0.9)


## A wooden peg driven through a joint, its head standing proud along `out`.
func _peg(k: Kit, p: Vector3, out := Vector3.BACK, w := 0.1) -> void:
	var d := (out + Vector3(k.rng.randf_range(-0.1, 0.1), k.rng.randf_range(-0.1, 0.1), 0)).normalized()
	k.beam(p - d * 0.06, p + d * k.rng.randf_range(0.06, 0.11), w, w, {"a": "none", "bend": Vector2.ZERO, "taper": 0.85, "tone": 0.6, "fresh": 0.15, "jitter": 0.006}, 6)


## A splinter lifting off a beam's edge, from a to the torn tip b.
func _splinter(k: Kit, a: Vector3, b: Vector3, w := 0.07) -> void:
	k.beam(a, b, w, w * 0.45, {"a": "none", "b": "point", "taper": 0.45, "fresh": 0.45, "tone": 0.9, "jitter": 0.004})


func _finish(k: Kit, at := Vector3.ZERO) -> void:
	for pair: Array in [[_oak, k.mesh(k.oak)], [_cuts, k.mesh(k.end)]]:
		var m: ArrayMesh = pair[1]
		if m.get_surface_count() > 0:
			(pair[0] as SurfaceTool).append_from(m, 0, Transform3D(Basis.IDENTITY, at))


## A beam you bump into: drawn and solid in one.
func _post(k: Kit, a: Vector3, b: Vector3, w: float, h: float, o := {}, round_n := 0) -> void:
	k.beam(a, b, w, h, o, round_n)
	var f := Kit.frame_of(a, b, o.get("roll", 0.0))
	if o.get("door", false):
		f.origin.z += _out
	solid(f, Vector3(w, h, a.distance_to(b)))


## A peeled log lying into the rock, its sawn face toward the yard.
func _log_end(k: Kit, x: float, y: float, z: float, r: float, o := {}) -> void:
	var opts := {"a": "none", "bend": Vector2.ZERO, "taper": 1.0, "tone": 0.95}
	opts.merge(o, true)
	k.beam(Vector3(x, y, -0.3), Vector3(x + k.rng.randf_range(-0.05, 0.05), y, z), r * 2.0, r * 2.0, opts, 11)
	if absf(x) > 2.45 and y < 3.0:
		solid(Transform3D(Basis.IDENTITY, Vector3(x, y, z * 0.5 + _out)), Vector3(r * 1.8, r * 1.8, z))


func _door() -> Kit:
	var k := Kit.new(41)
	for s: float in [-1.0, 1.0]:
		var gy := ground(s * 2.2, 0.8)
		# the jamb inside and the great post before it
		_post(k, Vector3(s * 1.86, gy - 0.15, 0.14), Vector3(s * 1.85, 4.3, 0.14), 0.36, 0.4, {"door": true, "foot": gy, "bend": Vector2(s * 0.01, 0), "tone": 0.7})
		_post(k, Vector3(s * 2.28, gy - 0.15, 0.56), Vector3(s * 2.22, 4.32, 0.52), 0.52, 0.5, {"door": true, "foot": gy, "bend": Vector2(0, 0.03), "taper": 0.92, "tone": 0.9})
		# short knee braces, their feet on the post's inner face, all above the way
		k.beam(Vector3(s * 2.07, 3.28, 0.6), Vector3(s * 1.03, 4.36, 0.6), 0.28, 0.28, {"a": "none", "b": "none", "tone": 0.92})
		# wedges driven in over the post heads
		k.beam(Vector3(s * 2.7, 4.3, 0.72), Vector3(s * 2.12, 4.25, 0.72), 0.24, 0.17, {"taper": 0.3, "fresh": 0.25, "bend": Vector2.ZERO})
		# pegs through every joint
		_peg(k, Vector3(s * 2.24, 3.3, 0.78))
		_peg(k, Vector3(s * 2.2, 4.1, 0.77))
		_peg(k, Vector3(s * 1.2, 4.19, 0.75))
		_peg(k, Vector3(s * 2.25, 4.46, 1.04), Vector3.BACK, 0.13)
	# the rails over the way and the cap on the posts
	# (in front of whatever stone hangs over the way: black boarding with two rails across it, as in the picture)
	var zr := 0.0
	for x: float in [-1.4, -0.7, 0.0, 0.7, 1.4]:
		for y: float in [3.75, 4.05]:
			zr = maxf(zr, face_z(x, y, 0.0) - _out)
	zr = minf(zr, 0.5)
	var bx0 := -1.95
	while bx0 < 1.9:
		var bw0 := k.rng.randf_range(0.3, 0.46)
		k.beam(Vector3(bx0 + bw0 * 0.5, 3.6, zr + 0.02), Vector3(bx0 + bw0 * 0.5, 4.32, zr + 0.02), bw0 + 0.03, 0.05, {"tone": k.rng.randf_range(0.14, 0.24), "jitter": 0.006})
		bx0 += bw0
	k.beam(Vector3(-2.0, 3.7, zr + 0.18), Vector3(2.0, 3.68, zr + 0.18), 0.3, 0.26, {"tone": 0.8, "bend": Vector2.ZERO})
	k.beam(Vector3(-1.98, 4.08, zr + 0.12), Vector3(1.98, 4.1, zr + 0.12), 0.2, 0.18, {"tone": 0.72})
	k.beam(Vector3(-2.78, 4.45, 0.52), Vector3(2.72, 4.5, 0.52), 0.62, 0.42, {"bend": Vector2(0, -0.04), "tone": 0.9})
	# rough boards behind the packing, so no light comes through
	var lag := -2.55
	while lag < 2.5:
		var lw := k.rng.randf_range(0.34, 0.5)
		k.beam(Vector3(lag + lw * 0.5, 4.2, -0.3), Vector3(lag + lw * 0.5, k.rng.randf_range(5.6, 5.85), -0.3), lw + 0.03, 0.08, {"tone": k.rng.randf_range(0.3, 0.45)})
		lag += lw
	# the packing between the cap and the lintels: short squared ends of uneven size
	for b: Array in [[-2.15, 0.4, 0.95], [-1.45, 0.26, 0.64], [-0.42, 0.34, 0.8], [0.3, 0.26, 0.93], [0.78, 0.2, 0.7], [1.35, 0.36, 0.6], [2.22, 0.38, 0.9]]:
		var bx: float = b[0]
		var bw: float = b[1]
		k.beam(Vector3(bx, 4.83, -0.2), Vector3(bx + k.rng.randf_range(-0.04, 0.04), 4.82, b[2]), bw, 0.32, {"a": "none", "bend": Vector2.ZERO, "tone": k.rng.randf_range(0.55, 0.85)})
	# two great lintels of unlike length, far wider than the door, and a short third on top; they stand proud of the stone
	var z1 := _proud(5.2, 0.54, 0.8 + _out) - _out
	var z2 := _proud(5.68, 0.68, 0.58 + _out) - _out
	var z3 := _proud(6.14, 0.4, 0.36 + _out) - _out
	k.beam(Vector3(-3.7, 5.18, z1), Vector3(3.12, 5.22, z1 + 0.04), 0.54, 0.45, {"bend": Vector2(0, -0.06), "taper": 0.9, "tone": 0.92, "a": "broken"})
	k.beam(Vector3(-2.9, 5.72, z2), Vector3(3.0, 5.65, z2 + 0.04), 0.68, 0.56, {"bend": Vector2(0.02, -0.035), "tone": 0.82})
	k.beam(Vector3(-3.2, 6.1, z3), Vector3(1.25, 6.16, z3 + 0.04), 0.4, 0.32, {"tone": 0.72})
	k.beam(Vector3(-3.05, 5.66, -0.1), Vector3(-3.08, 5.68, z2 + 0.5), 0.5, 0.52, {"a": "none", "tone": 0.9, "taper": 1.0}, 11)
	# the pale knob the rope hangs from, and another at the lintel's right end
	k.beam(Vector3(-0.98, 4.9, 0.4), Vector3(-1.02, 4.92, z1 + 0.48), 0.3, 0.28, {"a": "none", "fresh": 0.3, "tone": 1.0}, 10)
	k.beam(Vector3(3.08, 5.66, 0.1), Vector3(3.1, 5.64, z2 + 0.4), 0.42, 0.42, {"a": "none", "tone": 1.0}, 10)
	# the broken log standing out to the right
	k.beam(Vector3(1.6, 4.78, 0.9), Vector3(3.95, 4.88, 1.42), 0.46, 0.42, {"b": "broken", "bend": Vector2(0, 0.05), "taper": 0.88, "tone": 1.0}, 10)
	# log ends poking out of the rock beside the frame, each only as far as the stone there asks
	for l: Array in [[-2.78, 2.34, 0.18, 0.95], [-2.74, 1.92, 0.24, 0.95], [-3.18, 2.12, 0.15, 0.9], [-3.0, 1.44, 0.16, 0.66],
			[2.82, 2.36, 0.23, 0.95], [2.76, 1.8, 0.14, 0.7]]:
		var out := clampf(face_z(l[0], l[1]) - _out + k.rng.randf_range(0.18, 0.4), 0.7, 1.9)
		_log_end(k, l[0], l[1], out, l[2], {"tone": l[3]})
	# the long prop on the right, footed clear of the way
	_post(k, Vector3(3.95, ground(3.95, 1.9) - 0.1, 1.9), Vector3(2.66, 4.68, 0.92), 0.38, 0.34, {"door": true, "foot": ground(3.95, 1.9), "bend": Vector2(0.04, 0), "a": "cut"})
	Kit.rope(_rope, [Vector3(-1.02, 5.08, 1.26), Vector3(-0.95, 4.62, 1.24), Vector3(-0.35, 3.96, 0.95), Vector3(0.45, 3.68, 0.68), Vector3(1.2, 3.82, 0.44)], 0.034)
	Kit.rope(_rope, [Vector3(-1.02, 5.08, 1.26), Vector3(-1.13, 4.65, 1.35), Vector3(-1.08, 4.15, 1.25)], 0.028)
	# pegs in the lintels and torn slivers where the wood has given
	for p: Vector3 in [Vector3(-2.25, 5.2, z1 + 0.27), Vector3(2.2, 5.21, z1 + 0.29), Vector3(-2.0, 5.72, z2 + 0.34), Vector3(1.85, 5.66, z2 + 0.36), Vector3(-1.7, 3.69, zr + 0.34), Vector3(-0.1, 3.7, zr + 0.34), Vector3(1.7, 3.69, zr + 0.34)]:
		_peg(k, p, Vector3.BACK, 0.13)
	_splinter(k, Vector3(0.9, 5.36, z1 + 0.24), Vector3(1.75, 5.62, z1 + 0.4), 0.1)
	_splinter(k, Vector3(-2.6, 4.98, z1 + 0.24), Vector3(-3.45, 4.8, z1 + 0.34), 0.11)
	_splinter(k, Vector3(2.45, 2.0, 0.78), Vector3(2.62, 2.85, 0.94), 0.11)
	_splinter(k, Vector3(-2.45, 0.9, 0.78), Vector3(-2.64, 0.15, 0.98), 0.12)
	_splinter(k, Vector3(-2.4, 1.2, 0.78), Vector3(-2.3, 0.3, 0.9), 0.07)
	return k


## The second opening on the ledge, boarded up and half lost in shade.
func _upper() -> Kit:
	var k := Kit.new(77)
	# the back of the recess the rock leaves: everything here stands off it
	var back := -0.5
	for p: Vector2 in [Vector2(5.8, 7.6), Vector2(6.5, 8.2), Vector2(7.2, 7.8), Vector2(6.2, 8.7)]:
		back = maxf(back, face_z(p.x, p.y, -0.5))
	var o := clampf(back + 0.25, -0.18, 1.2) + 0.18   # how far the whole thing moves out
	for x: float in [5.12, 7.88]:
		k.beam(Vector3(x, 6.9, 0.05 + o), Vector3(x + (0.08 if x < 6.0 else -0.04), 9.25, 0.05 + o), 0.3, 0.3, {"foot": 6.95, "tone": 0.82})
	k.beam(Vector3(4.55, 9.32, 0.22 + o), Vector3(8.6, 9.26, 0.22 + o), 0.42, 0.34, {"bend": Vector2(0, -0.05)})
	k.beam(Vector3(4.9, 9.72, 0.1 + o), Vector3(8.25, 9.76, 0.1 + o), 0.45, 0.36)
	for x: float in [5.45, 6.05, 6.9, 7.45]:
		k.beam(Vector3(x, 8.94, -0.3 + o), Vector3(x + k.rng.randf_range(-0.05, 0.05), 8.95, k.rng.randf_range(0.28, 0.5) + o), 0.2, 0.2, {"a": "none", "tone": 0.85}, 9)
	# boards across the hole, with black between them
	var bx := 5.34
	while bx < 7.7:
		var w := k.rng.randf_range(0.26, 0.4)
		var top := 8.8 if k.rng.randf() < 0.75 else k.rng.randf_range(7.9, 8.5)
		k.beam(Vector3(bx + w * 0.5, 6.95, -0.18 + o), Vector3(bx + w * 0.5 + k.rng.randf_range(-0.07, 0.07), top, -0.18 + o), w, 0.07,
			{"foot": 6.95, "tone": k.rng.randf_range(0.5, 0.75), "b": "broken" if top < 8.7 else "cut", "bevel": 0.2, "jitter": 0.008})
		bx += w + k.rng.randf_range(0.04, 0.16)
	k.beam(Vector3(5.1, 7.55, -0.06 + o), Vector3(7.95, 7.75, -0.06 + o), 0.09, 0.26, {"tone": 0.78})
	k.beam(Vector3(5.15, 8.5, -0.05 + o), Vector3(7.9, 8.28, -0.05 + o), 0.09, 0.22, {"tone": 0.72})
	# a broken pole leaning across the front
	k.beam(Vector3(5.75, 6.9, 0.75 + o), Vector3(6.15, 9.85, 0.42 + o), 0.13, 0.13, {"b": "broken", "bend": Vector2(0.05, 0)}, 8)
	for p: Vector3 in [Vector3(5.14, 9.3, 0.44), Vector3(7.87, 9.27, 0.44), Vector3(5.3, 7.57, 0.02), Vector3(7.7, 7.73, 0.02), Vector3(5.4, 8.47, 0.02), Vector3(7.65, 8.3, 0.02)]:
		_peg(k, p + Vector3(0, 0, o))
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.008, 0.006, 0.005)
	var q := QuadMesh.new()
	q.size = Vector2(2.9, 2.6)
	put(q, Transform3D(Basis.IDENTITY, Vector3(6.5, 8.2, -0.38 + o)), black, 0.0, false)
	return k


## Two long dark baulks leaning on the rock left of the door.
func _lean() -> Kit:
	var k := Kit.new(5)
	for t: Array in [[Vector3(-3.9, 0, 2.5), Vector3(-5.5, 6.25, 0.85), 0.46, 0.3], [Vector3(-4.95, 0, 2.75), Vector3(-6.45, 5.3, 1.1), 0.4, 0.26]]:
		var a: Vector3 = t[0]
		a.y = ground(a.x, a.z) - 0.1
		var top: Vector3 = t[1]
		top.z = clampf(face_z(top.x, top.y, top.z - 0.2) + 0.22, 0.4, 2.2)
		a.z = maxf(a.z, top.z + 0.55)
		for i in 7:   # the foot goes out until no knob of rock comes through the baulk
			var u := 0.1 * i
			var q := a.lerp(top, u)
			a.z = maxf(a.z, (face_z(q.x, q.y, -1.0) + 0.18 - top.z * u) / (1.0 - u))
		a.z = minf(a.z, 4.0)
		_post(k, a, top, t[2], t[3], {"foot": a.y + 0.1, "tone": 0.62, "b": "broken" if a.x < -5.0 else "cut"})
	return k


## A broken frame lying back against nothing much, by the right side of the door.
func _low_frame() -> Kit:
	var k := Kit.new(13)
	var gy := ground(3.7, 3.4)
	for p: Array in [[2.95, 0.16, 1.02, 3.85], [3.42, 0.14, 1.12, 3.72], [4.18, 0.17, 1.2, 3.8], [4.56, 0.15, 1.24, 3.92]]:
		var x: float = p[0]
		var a := Vector3(x + 0.06, ground(x, p[3]) - 0.05, p[3])
		var b := Vector3(x - 0.14, gy + float(p[2]), 2.85)
		_post(k, a, b, p[1], 0.13, {"foot": gy, "b": "broken" if x < 3.0 else "cut", "tone": k.rng.randf_range(0.82, 1.0)})
	_post(k, Vector3(2.78, gy + 0.92, 2.9), Vector3(4.55, gy + 1.0, 2.9), 0.12, 0.17, {"foot": gy})
	# one rail come away, lying before it
	k.beam(Vector3(3.0, ground(3.0, 4.15) + 0.06, 4.15), Vector3(4.5, ground(4.5, 4.4) + 0.05, 4.4), 0.14, 0.1, {"a": "broken", "foot": gy - 0.3})
	return k


## Broken supports and splintered wood lying about the doorway, clear of the way in.
func _debris() -> Kit:
	var k := Kit.new(61)
	# a snapped prop: its stump still standing left of the door, the rest down beside it
	var g := ground(-3.15, 1.75)
	_post(k, Vector3(-3.15, g - 0.1, 1.75), Vector3(-3.02, g + 0.95, 1.7), 0.3, 0.28, {"b": "broken", "foot": g, "tone": 0.8})
	_post(k, Vector3(-2.98, ground(-2.98, 2.2) + 0.13, 2.2), Vector3(-3.85, ground(-3.85, 3.9) + 0.12, 3.9), 0.28, 0.26, {"a": "broken", "foot": g - 0.4, "tone": 0.85})
	# a fallen cap piece and boards right of the door, against the broken frame
	_post(k, Vector3(2.85, ground(2.85, 1.7) + 0.14, 1.7), Vector3(4.9, ground(4.9, 2.35) + 0.1, 2.35), 0.3, 0.24, {"b": "broken", "foot": ground(3.5, 2.0) - 0.4, "tone": 0.75})
	for b: Array in [[-3.3, 2.7, -2.75, 3.95], [3.3, 4.7, 4.5, 4.55], [2.9, 5.0, 3.6, 5.7], [-2.95, 4.4, -3.9, 4.75]]:
		var a := Vector3(b[0], ground(b[0], b[1]) + 0.05, b[1])
		var c := Vector3(b[2], ground(b[2], b[3]) + 0.06, b[3])
		k.beam(a, c, k.rng.randf_range(0.13, 0.22), 0.06, {"a": "broken", "b": "broken" if k.rng.randf() < 0.5 else "cut", "tone": k.rng.randf_range(0.65, 0.95), "jitter": 0.008})
	# chips and splinters strewn at the foot of the frame
	for i in 26:
		var x := k.rng.randf_range(2.45, 4.6) * (-1.0 if i % 2 == 0 else 1.0)
		var z := k.rng.randf_range(1.1, 4.2)
		var at := Vector3(x, ground(x, z) + 0.035, z)
		var dir := Vector3(1, 0, 0).rotated(Vector3.UP, k.rng.randf() * TAU) * k.rng.randf_range(0.14, 0.45)
		k.beam(at, at + dir, k.rng.randf_range(0.03, 0.09), 0.03, {"a": "broken", "fresh": k.rng.randf_range(0.0, 0.5), "bend": Vector2.ZERO, "jitter": 0.006})
	return k


## Sharpened stakes standing on the right.
func _stakes() -> Kit:
	var k := Kit.new(29)
	#        x      z    height  thick  lean x, z
	for s: Array in [[10.75, 5.2, 3.1, 0.3, -0.16, 0.05], [11.15, 5.65, 2.45, 0.26, 0.22, 0.1], [10.95, 6.4, 1.7, 0.22, -0.4, 0.2],
			[11.7, 8.0, 2.6, 0.28, 0.12, -0.06], [12.15, 9.4, 3.0, 0.3, -0.08, 0.1], [12.5, 9.9, 1.9, 0.22, 0.45, 0.0], [10.6, 3.9, 2.2, 0.24, 0.3, -0.1]]:
		var x: float = s[0]
		var z: float = s[1]
		var gy := ground(x, z)
		var a := Vector3(x, gy - 0.15, z)
		var b := Vector3(x + float(s[4]), gy + float(s[2]), z + float(s[5]))
		var w: float = s[3]
		k.beam(a, b, w, w, {"a": "none", "b": "point", "foot": gy, "taper": 0.85, "tone": k.rng.randf_range(0.7, 0.95)}, 9)
		var tip := b + (b - a).normalized() * w * 1.6
		solid(Kit.frame_of(a, tip), Vector3(w * 0.85, w * 0.85, a.distance_to(tip)))
	return k
