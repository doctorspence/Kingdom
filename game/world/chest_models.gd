extends RefCounted
## The loot chests' models: four kinds of 12th-century English chest, each a merged body mesh and a lid
## mesh that turns on its hinge. Built from boxes and prisms with the Gullet's Batch helper (gullet_timbers.gd)
## and its dark iron. Built once per kind and shared by every chest of that kind.
## The wood is realistic, not hand-painted like the rest of the world (owner, 2026-12-23): class Oak below gives
## each board its own grain direction and edges, and chest_oak.gdshader / chest_carve.gdshader draw it.
## The iron has its own aged look too (chest_iron.gdshader).
##   BOARDED  a plank-and-stile chest: two wide uprights at each end run down to the floor as its feet, the
##            boards are pegged between them, the flat lid has end clamps and strap hinges with curled ends,
##            and the front is chip-carved with compass-drawn six-petal roses. The common household and
##            soldier's chest.
##   DUGOUT   a dug-out chest: one oak log hollowed with an adze, its split-off top for the lid, held together
##            by wrapped iron bands, with two locks. Old, crude and very heavy.
##   COFFER   an iron-bound coffer: oak almost hidden under iron bands and straps that end in ram's-horn
##            scrolls, studded, with three hasps and three locks (three keys held by three keepers).
##   ARK      a gable-lidded ark: a stile chest with a roof-shaped lid like a small house, the boards painted
##            in faded red ochre, an iron ridge and roses on the gable ends. For relics and records.
## Front is +Z, the hinge is at the back, the origin is the floor under the chest's middle.

const TIM := preload("res://game/world/gullet_timbers.gd")

enum { BOARDED, DUGOUT, COFFER, ARK }

const OAK := Color(0.78, 0.72, 0.66)
const OAK_DARK := Color(0.6, 0.55, 0.5)
const OAK_END := Color(0.9, 0.8, 0.68)       # end grain, paler
const CARVE := Color(0.3, 0.27, 0.24)        # the cut lines of the chip carving
const IRON := Color(0.17, 0.165, 0.16)
const IRON_HI := Color(0.26, 0.245, 0.23)    # rivet and stud heads, a touch brighter
const OCHRE := Color(0.62, 0.3, 0.22)        # faded red paint (the ark)

static var _cache := {}


## Batch with real boards: every wood face knows its grain, its edges and its height above the floor (see
## chest_oak.gdshader for what each vertex carries). Iron goes through the plain Batch.
class Oak extends "res://game/world/gullet_timbers.gd".Batch:
	const SIDE := 1.0
	const END := 0.5
	const PAINTED := 0.0
	const FAR := 100.0                    # "no edge here"
	var hollow := AABB()                  # the space inside the chest: faces round it get darker with depth
	var w_v := PackedVector3Array()
	var w_n := PackedVector3Array()
	var w_t := PackedFloat32Array()
	var w_c := PackedColorArray()
	var w_uv := PackedVector2Array()
	var w_uv2 := PackedVector2Array()
	var w_f := PackedFloat32Array()
	var w_i := PackedInt32Array()
	var c_v := PackedVector3Array()
	var c_n := PackedVector3Array()
	var c_t := PackedFloat32Array()
	var c_uv := PackedVector2Array()
	var c_i := PackedInt32Array()
	static var _oak: ShaderMaterial
	static var _cut: ShaderMaterial
	static var _iron: ShaderMaterial

	static func oak_material() -> ShaderMaterial:
		if _oak == null:
			_oak = ShaderMaterial.new()
			_oak.shader = load("res://game/world/chest_oak.gdshader")
			_oak.set_shader_parameter(&"scan", load("res://assets/textures/wood/color.jpg"))
			_oak.set_shader_parameter(&"scan_normal", load("res://assets/textures/wood/normal.jpg"))
			_oak.set_shader_parameter(&"scan_rough", load("res://assets/textures/wood/rough.jpg"))
			_cut = ShaderMaterial.new()
			_cut.shader = load("res://game/world/chest_carve.gdshader")
			_iron = ShaderMaterial.new()
			_iron.shader = load("res://game/world/chest_iron.gdshader")
		return _oak

	func vert(p: Vector3, n: Vector3, t: Vector3, uv: Vector2, seed: float, f: Vector4, col: Color, mode: float) -> void:
		w_v.append(p)
		w_n.append(n)
		w_t.append_array([t.x, t.y, t.z, 1.0])
		w_uv.append(uv)
		w_uv2.append(Vector2(p.y - floor_y, seed))
		w_f.append_array([f.x, f.y, f.z, f.w])
		if mode == PAINTED:
			w_c.append(Color(col.r, col.g, col.b, mode))
		else:
			w_c.append(Color(col.r / OAK.r * 0.5, col.g / OAK.g * 0.5, col.b / OAK.b * 0.5, mode))

	## One rectangular face: middle c, t along the grain, u across it, half sizes ht and hu. It faces t x u.
	## n0 and n1 (optional) are the normals at its -u and +u edges, for rounded surfaces.
	func face(c: Vector3, t: Vector3, u: Vector3, ht: float, hu: float, col: Color, mode: float, uv0: Vector2,
			seed: float, edge_u := true, n0 := Vector3.ZERO, n1 := Vector3.ZERO) -> void:
		var n := t.cross(u)
		var base := w_v.size()
		var inside := hollow.has_volume() and hollow.grow(0.002).has_point(c + n * 0.004)
		for k: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
			var p := c + t * ht * k.x + u * hu * k.y
			var cc := col
			if inside:
				cc = col * lerpf(0.3, 0.95, clampf((p.y - hollow.position.y) / hollow.size.y, 0.0, 1.0))
			var nn := n
			if n0 != Vector3.ZERO:
				nn = n0 if k.y < 0.0 else n1
			vert(p, nn, t, uv0 + Vector2(ht * k.x, -hu * k.y), seed,
					Vector4(ht * k.x, hu * k.y, ht, hu if edge_u else FAR), cc, mode)
		w_i.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

	func box(key: StringName, center: Vector3, size: Vector3, col: Color, rot := Basis.IDENTITY, grime := 0.35) -> void:
		if key != &"wood":
			super(key, center, size, col, rot, grime)
			return
		# The grain runs along the longest side; the two faces across it are end grain.
		var g := size.max_axis_index()
		var seed := rng.randf()
		var mode := PAINTED if col.a < 0.1 else SIDE
		for a in 3:
			for s: float in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[a] = s
				var t := Vector3.ZERO
				t[g if a != g else (g + 1) % 3] = 1.0
				var u := n.cross(t)
				var end := a == g
				var uv0 := Vector2(rng.randf_range(0.0, 7.0), rng.randf_range(0.0, 7.0))
				if end:   # the heart of the tree lies outside the board
					uv0 = Vector2(rng.randf_range(-0.1, 0.1), rng.randf_range(0.08, 0.2))
				face(center + rot * (n * size[a] * 0.5), rot * t, rot * u, absf(t.dot(size)) * 0.5, absf(u.dot(size)) * 0.5,
						OAK * 0.9 if end and mode == PAINTED else col, END if end else mode, uv0, seed + a * 0.13 + s * 0.05)

	## A knife-cut groove from p to q on a face with normal n, width w.
	func cut(p: Vector3, q: Vector3, n: Vector3, w: float) -> void:
		var t := (q - p).normalized()
		var u := n.cross(t).normalized()
		var base := c_v.size()
		var len := p.distance_to(q)
		var u0 := rng.randf() * 3.0
		for k: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 1), Vector2(1, -1)]:
			c_v.append(p + t * (len * k.x + (k.x * 2.0 - 1.0) * w * 0.2) + u * w * 0.5 * k.y + n * 0.0012)
			c_n.append(n)
			c_t.append_array([t.x, t.y, t.z, 1.0])
			c_uv.append(Vector2(u0 + len * k.x, k.y))
		c_i.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

	func to_mesh() -> ArrayMesh:
		var mesh := super()
		oak_material()
		for i in mesh.get_surface_count():   # the chests' iron is aged; the Gullet's own stays as it was
			if mesh.surface_get_material(i) == material(&"iron"):
				mesh.surface_set_material(i, _iron)
		var arr := []
		if not w_v.is_empty():
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = w_v
			arr[Mesh.ARRAY_NORMAL] = w_n
			arr[Mesh.ARRAY_TANGENT] = w_t
			arr[Mesh.ARRAY_COLOR] = w_c
			arr[Mesh.ARRAY_TEX_UV] = w_uv
			arr[Mesh.ARRAY_TEX_UV2] = w_uv2
			arr[Mesh.ARRAY_CUSTOM0] = w_f
			arr[Mesh.ARRAY_INDEX] = w_i
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
					Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			mesh.surface_set_material(mesh.get_surface_count() - 1, _oak)
		if not c_v.is_empty():
			arr = []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = c_v
			arr[Mesh.ARRAY_NORMAL] = c_n
			arr[Mesh.ARRAY_TANGENT] = c_t
			arr[Mesh.ARRAY_TEX_UV] = c_uv
			arr[Mesh.ARRAY_INDEX] = c_i
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mesh.surface_set_material(mesh.get_surface_count() - 1, _cut)
		return mesh


## {body: ArrayMesh, lid: ArrayMesh, hinge: Vector3, open_deg: float, size: Vector3 (collision box)}
static func build(kind: int) -> Dictionary:
	if _cache.has(kind):
		return _cache[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1150 + kind
	var d: Dictionary
	match kind:
		DUGOUT:
			d = _dugout(rng)
		COFFER:
			d = _coffer(rng)
		ARK:
			d = _ark(rng)
		_:
			d = _boarded(rng)
	_cache[kind] = d
	return d


# ---- the four chests ------------------------------------------------------------------------------

static func _boarded(rng: RandomNumberGenerator) -> Dictionary:
	var W := 1.2
	var D := 0.62
	var H := 0.66
	var b := Oak.new(rng)
	_stile_body(b, rng, W, D, H, 0.15, false)
	# Chip carving: a rose on each front stile's foot and two big roses on the upper front board.
	for s in [-1.0, 1.0]:
		_rose(b, Vector3(s * (W * 0.5 - 0.085), 0.26, D * 0.5 + 0.002), Vector3.BACK, 0.058)
		_rose(b, Vector3(s * 0.25, 0.53, D * 0.5 - 0.05 + 0.022), Vector3.BACK, 0.1)
	# A carved band of arcading along the lower front board: small round arches.
	for k in 7:
		var x := lerpf(-0.36, 0.36, k / 6.0)
		_arc(b, Vector3(x, 0.24, D * 0.5 - 0.05 + 0.022), Vector3.RIGHT, Vector3.UP, 0.05, 0.0, PI, 0.01, CARVE, 6)
		b.cut(Vector3(x - 0.05, 0.24, D * 0.5 - 0.03), Vector3(x - 0.05, 0.19, D * 0.5 - 0.03), Vector3.BACK, 0.012)
		b.cut(Vector3(x + 0.05, 0.24, D * 0.5 - 0.03), Vector3(x + 0.05, 0.19, D * 0.5 - 0.03), Vector3.BACK, 0.012)
	# The lock plate and keyhole under the lid's front edge.
	_lock_plate(b, Vector3(0, 0.57, D * 0.5 - 0.05 + 0.02), 0.13, 0.15)
	var hinge := Vector3(0, H, -D * 0.5)
	var lid := Oak.new(rng, -H)
	_flat_lid(lid, rng, W + 0.06, D + 0.04, 0.045)
	for sx in [-0.3, 0.3]:
		_strap_hinge(lid, sx, D + 0.04, 0.045, 0.42)
	_hasp(lid, Vector3(0, -0.035, D - 0.016))   # bent down under the lid's overhang onto the lock plate
	return {body = b.to_mesh(), lid = lid.to_mesh(), hinge = hinge, open_deg = -104.0, size = Vector3(W, 0.72, D)}


static func _dugout(rng: RandomNumberGenerator) -> Dictionary:
	var L := 1.32
	var hd := 0.32
	var top := 0.5
	var b := Oak.new(rng)
	# The log's section: flat sides, a rounded belly, the flat sawn top where the lid was split off.
	var body := PackedVector2Array([Vector2(hd, top), Vector2(hd, 0.25), Vector2(hd - 0.045, 0.11),
			Vector2(hd - 0.14, 0.03), Vector2(0.0, 0.0), Vector2(-hd + 0.14, 0.03), Vector2(-hd + 0.045, 0.11),
			Vector2(-hd, 0.25), Vector2(-hd, top)])
	_prism(b, body, -L * 0.5, L * 0.5, OAK * 0.93, OAK_END, true, true)
	# The hollow cut into it, and the sawn rim round that.
	_trough(b, L * 0.5, hd, top, L * 0.5 - 0.1, hd - 0.06, 0.14)
	for s in [-1.0, 1.0]:
		# A carry ring on each end.
		_ring(b, Vector3(s * (L * 0.5 + 0.035), 0.36, 0), Vector3(s, 0, 0), 0.06)
	# Two wedges under the belly so it does not rock.
	for s in [-1.0, 1.0]:
		b.box(&"wood", Vector3(s * 0.42, 0.035, 0), Vector3(0.14, 0.07, 0.46), OAK_DARK, Basis.IDENTITY, 0.1)
	# Wrapped iron bands (round the walls and belly, open over the top).
	for x in [-0.56, -0.2, 0.2, 0.56]:
		_band(b, body, x, 0.075, 0.014, true)
		for k in [1, 7]:
			var p := Vector3(x, body[k].y, body[k].x)
			var out := Vector3(0, body[k].y - 0.25, body[k].x).normalized()
			b.box(&"iron", p + out * 0.018, Vector3(0.03, 0.03, 0.03), IRON_HI, Basis.IDENTITY, 0.0)
	# Two locks.
	for sx in [-0.38, 0.38]:
		_lock_plate(b, Vector3(sx, 0.4, hd + 0.008), 0.12, 0.14)
	var hinge := Vector3(0, top, -hd)
	var lid := Oak.new(rng, -top)
	var lp := PackedVector2Array([Vector2(hd * 2.0, 0.0), Vector2(hd * 2.0 - 0.02, 0.05), Vector2(hd * 2.0 - 0.12, 0.1),
			Vector2(hd, 0.125), Vector2(0.12, 0.1), Vector2(0.02, 0.05), Vector2(0.0, 0.0)])
	_prism(lid, lp, -L * 0.5, L * 0.5, OAK * 0.97, OAK_END, true)
	for x in [-0.56, -0.2, 0.2, 0.56]:
		_band(lid, lp, x, 0.075, 0.014, true)
	for sx in [-0.38, 0.38]:
		_hasp(lid, Vector3(sx, -0.05, hd * 2.0 + 0.02))
	return {body = b.to_mesh(), lid = lid.to_mesh(), hinge = hinge, open_deg = -100.0, size = Vector3(L, 0.64, hd * 2.0)}


static func _coffer(rng: RandomNumberGenerator) -> Dictionary:
	var W := 1.12
	var D := 0.66
	var H := 0.62
	var foot := 0.07
	var b := Oak.new(rng)
	# Oak box on four corner stiles (the stiles are its feet).
	b.hollow = AABB(Vector3(-W * 0.5 + 0.055, 0.16, -D * 0.5 + 0.055), Vector3(W - 0.11, H - 0.16, D - 0.11))
	var ph := (H - foot) * 0.5
	for k in 2:
		var py := foot + ph * (k + 0.5)
		for sd in [-1.0, 1.0]:
			b.box(&"wood", Vector3(0, py, sd * (D * 0.5 - 0.0375)), Vector3(W - 0.04, ph - 0.003, 0.035), OAK * rng.randf_range(0.84, 0.96))
			b.box(&"wood", Vector3(sd * (W * 0.5 - 0.0375), py, 0), Vector3(0.035, ph - 0.003, D - 0.11), OAK * rng.randf_range(0.84, 0.96))
	b.box(&"wood", Vector3(0, 0.145, 0), Vector3(W - 0.11, 0.03, D - 0.11), OAK * 0.8)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.box(&"wood", Vector3(sx * (W * 0.5 - 0.045), H * 0.5, sz * (D * 0.5 - 0.045)), Vector3(0.09, H, 0.09), OAK_DARK, Basis.IDENTITY, 0.12)
			# Corner angle irons over each stile.
			b.box(&"iron", Vector3(sx * (W * 0.5 + 0.002), H * 0.5 + 0.02, sz * (D * 0.5 - 0.04)), Vector3(0.008, H - 0.04, 0.09), IRON, Basis.IDENTITY, 0.0)
			b.box(&"iron", Vector3(sx * (W * 0.5 - 0.04), H * 0.5 + 0.02, sz * (D * 0.5 + 0.002)), Vector3(0.09, H - 0.04, 0.008), IRON, Basis.IDENTITY, 0.0)
	# Bands all round, low and at the rim.
	for y in [foot + 0.05, H - 0.03]:
		for sd in [-1.0, 1.0]:
			b.box(&"iron", Vector3(0, y, sd * (D * 0.5 - 0.007)), Vector3(W + 0.012, 0.055, 0.026), IRON, Basis.IDENTITY, 0.0)
			b.box(&"iron", Vector3(sd * (W * 0.5 - 0.007), y, 0), Vector3(0.026, 0.055, D + 0.012), IRON, Basis.IDENTITY, 0.0)
		for k in 9:
			var x := lerpf(-W * 0.5 + 0.12, W * 0.5 - 0.12, k / 8.0)
			b.box(&"iron", Vector3(x, y, D * 0.5 + 0.009), Vector3(0.024, 0.024, 0.012), IRON_HI, Basis.IDENTITY, 0.0)
	# Front straps ending in ram's horns above the low band; three locks between them.
	var fz := D * 0.5 + 0.007
	for sx in [-0.44, -0.15, 0.15, 0.44]:
		b.box(&"iron", Vector3(sx, (H - 0.03 + 0.22) * 0.5, fz), Vector3(0.05, H - 0.03 - 0.22, 0.01), IRON, Basis.IDENTITY, 0.0)
		_horns(b, Vector3(sx, 0.22, fz), Vector3.DOWN, Vector3.BACK, 0.045)
		for y in [0.3, 0.42]:
			b.box(&"iron", Vector3(sx, y, fz + 0.005), Vector3(0.022, 0.022, 0.01), IRON_HI, Basis.IDENTITY, 0.0)
	for sx in [-0.295, 0.0, 0.295]:
		_lock_plate(b, Vector3(sx, 0.48, fz + 0.002), 0.11, 0.14)
	# Ends: two straps with horns and a carry ring; back: the hinge straps.
	for s in [-1.0, 1.0]:
		var ex: float = s * (W * 0.5 + 0.007)
		for sz in [-0.13, 0.13]:
			b.box(&"iron", Vector3(ex, (H - 0.03 + 0.22) * 0.5, sz), Vector3(0.01, H - 0.03 - 0.22, 0.05), IRON, Basis.IDENTITY, 0.0)
			_horns(b, Vector3(ex, 0.22, sz), Vector3.DOWN, Vector3(s, 0, 0), 0.04)
		_ring(b, Vector3(s * (W * 0.5 + 0.03), 0.42, 0), Vector3(s, 0, 0), 0.065)
	for sx in [-0.295, 0.0, 0.295]:
		b.box(&"iron", Vector3(sx, H - 0.12, -D * 0.5 - 0.007), Vector3(0.06, 0.2, 0.01), IRON, Basis.IDENTITY, 0.0)
		_horns(b, Vector3(sx, H - 0.22, -D * 0.5 - 0.007), Vector3.DOWN, Vector3.FORWARD, 0.035)
	var hinge := Vector3(0, H, -D * 0.5)
	var lid := Oak.new(rng, -H)
	var LD := D + 0.03
	lid.box(&"wood", Vector3(0, 0.03, LD * 0.5), Vector3(W + 0.03, 0.06, LD), OAK * 0.92, Basis.IDENTITY, 0.0)
	lid.box(&"wood", Vector3(0, 0.07, LD * 0.5), Vector3(W - 0.05, 0.03, LD - 0.08), OAK * 0.88, Basis.IDENTITY, 0.0)
	# The iron rim round the lid's edge.
	lid.box(&"iron", Vector3(0, 0.03, LD * 0.5), Vector3(W + 0.042, 0.04, LD + 0.012), IRON, Basis.IDENTITY, 0.0)
	# Three straps over the lid from the hinges to the hasps, studded, horns spreading at the back.
	for sx in [-0.295, 0.0, 0.295]:
		lid.box(&"iron", Vector3(sx, 0.088, LD * 0.5), Vector3(0.055, 0.008, LD - 0.06), IRON, Basis.IDENTITY, 0.0)
		for k in 4:
			lid.box(&"iron", Vector3(sx, 0.094, lerpf(0.12, LD - 0.08, k / 3.0)), Vector3(0.022, 0.012, 0.022), IRON_HI, Basis.IDENTITY, 0.0)
		_horns(lid, Vector3(sx, 0.089, 0.05), Vector3.FORWARD, Vector3.UP, 0.04)
		_hasp(lid, Vector3(sx, -0.04, D + 0.018))
	# A cross-strap near the front edge, joining the three.
	lid.box(&"iron", Vector3(0, 0.088, LD - 0.1), Vector3(W - 0.12, 0.008, 0.045), IRON, Basis.IDENTITY, 0.0)
	return {body = b.to_mesh(), lid = lid.to_mesh(), hinge = hinge, open_deg = -100.0, size = Vector3(W, 0.76, D)}


static func _ark(rng: RandomNumberGenerator) -> Dictionary:
	var W := 1.04
	var D := 0.58
	var H := 0.58
	var b := Oak.new(rng)
	_stile_body(b, rng, W, D, H, 0.14, true)
	for s in [-1.0, 1.0]:
		_rose(b, Vector3(s * 0.22, 0.38, D * 0.5 - 0.05 + 0.022), Vector3.BACK, 0.11)
		# Iron straps up each front stile and over the corners.
		b.box(&"iron", Vector3(s * (W * 0.5 - 0.085), H * 0.5 + 0.08, D * 0.5 + 0.005), Vector3(0.05, H - 0.16, 0.01), IRON, Basis.IDENTITY, 0.0)
		_horns(b, Vector3(s * (W * 0.5 - 0.085), 0.24, D * 0.5 + 0.005), Vector3.DOWN, Vector3.BACK, 0.035)
	_lock_plate(b, Vector3(0, 0.49, D * 0.5 - 0.05 + 0.02), 0.12, 0.14)
	var hinge := Vector3(0, H, -D * 0.5)
	var lid := Oak.new(rng, -H)
	var LD := D + 0.04
	var rh := 0.25
	# The roof: a solid gable, painted, with roof boards overhanging it.
	var gp := PackedVector2Array([Vector2(LD, 0.0), Vector2(LD * 0.5, rh), Vector2(0.0, 0.0)])
	_prism(lid, gp, -W * 0.5 - 0.01, W * 0.5 + 0.01, OAK * 0.8, _paint(rng))
	var slope := Vector2(LD * 0.5, rh)
	var tilt := atan2(rh, LD * 0.5)
	var blen := slope.length() + 0.04
	for s in [-1.0, 1.0]:
		var nrm := Vector3(0, LD * 0.5, s * rh).normalized()
		var mid := Vector3(0, rh * 0.5, LD * 0.5 + s * LD * 0.25)
		lid.box(&"wood", mid + nrm * 0.016, Vector3(W + 0.08, 0.03, blen), OAK * 0.95, Basis(Vector3.RIGHT, s * tilt), 0.0)
		# Iron straps down each slope, over the hinges and the hasp.
		for sx in [-0.3, 0.3]:
			lid.box(&"iron", mid + nrm * 0.034 + Vector3(sx, 0, 0), Vector3(0.05, 0.008, blen - 0.02), IRON, Basis(Vector3.RIGHT, s * tilt), 0.0)
		# Roses on the gable ends.
		_rose(lid, Vector3(s * (W * 0.5 + 0.012), rh * 0.36, LD * 0.5), Vector3(s, 0, 0), 0.065)
	# The iron ridge and its finials.
	lid.box(&"iron", Vector3(0, rh + 0.03, LD * 0.5), Vector3(W + 0.1, 0.03, 0.045), IRON, Basis.IDENTITY, 0.0)
	for s in [-1.0, 1.0]:
		lid.blob(&"iron", Vector3(s * (W * 0.5 + 0.05), rh + 0.065, LD * 0.5), Vector3(0.028, 0.045, 0.028), IRON_HI, 0.0)
	lid.blob(&"iron", Vector3(0, rh + 0.06, LD * 0.5), Vector3(0.025, 0.035, 0.025), IRON_HI, 0.0)
	_hasp(lid, Vector3(0, -0.035, D - 0.022))
	return {body = b.to_mesh(), lid = lid.to_mesh(), hinge = hinge, open_deg = -100.0, size = Vector3(W, 0.9, D)}


# ---- shared parts ---------------------------------------------------------------------------------

## A plank-and-stile box: four wide uprights that are also the feet, two boards a side pegged between them,
## a floor inside at `foot`. Open at the top (the lid closes it). `painted`: boards in faded ochre.
static func _stile_body(b: Oak, rng: RandomNumberGenerator, W: float, D: float, H: float, foot: float, painted: bool) -> void:
	var sw := 0.17
	var st := 0.07
	var inset := 0.05                     # the boards sit behind the stiles' faces
	b.hollow = AABB(Vector3(-W * 0.5 + 0.06, foot + 0.03, -D * 0.5 + 0.07), Vector3(W - 0.12, H - foot - 0.03, D - 0.14))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var c := Vector3(sx * (W * 0.5 - sw * 0.5), H * 0.5, sz * (D * 0.5 - st * 0.5))
			b.box(&"wood", c, Vector3(sw, H, st), OAK * rng.randf_range(0.88, 0.98), Basis.IDENTITY, 0.15)
	var bw := W - 2.0 * sw + 0.04
	var mid := foot + (H - foot) * 0.5
	for sz in [-1.0, 1.0]:
		var z: float = sz * (D * 0.5 - inset)
		for k in 2:
			var y0 := foot + (H - foot) * 0.5 * k
			var col := _paint(rng) if painted else OAK * rng.randf_range(0.86, 1.0)
			b.box(&"wood", Vector3(0, y0 + (H - foot) * 0.25, z), Vector3(bw, (H - foot) * 0.5 - 0.004, 0.04), col, Basis.IDENTITY, 0.1)
		# Pegs through the stiles into the board ends.
		for sx in [-1.0, 1.0]:
			for y in [foot + 0.06, mid - 0.06, mid + 0.06, H - 0.06]:
				b.box(&"wood", Vector3(sx * (W * 0.5 - sw + 0.04), y, sz * (D * 0.5 - 0.012)), Vector3(0.021, 0.021, 0.03), OAK_DARK * 0.8, Basis(Vector3.BACK, rng.randf_range(-0.3, 0.3)), 0.0)
	# The two ends: boards between the front and back stiles.
	for sx in [-1.0, 1.0]:
		for k in 2:
			var col := _paint(rng) if painted else OAK * rng.randf_range(0.86, 1.0)
			b.box(&"wood", Vector3(sx * (W * 0.5 - 0.04), foot + (H - foot) * (0.25 + 0.5 * k), 0),
					Vector3(0.04, (H - foot) * 0.5 - 0.004, D - 2.0 * st + 0.02), col, Basis.IDENTITY, 0.1)
		_ring(b, Vector3(sx * (W * 0.5 - 0.01), H - 0.17, 0), Vector3(sx, 0, 0), 0.055)
	# The floor and the dark inside.
	b.box(&"wood", Vector3(0, foot + 0.015, 0), Vector3(W - 0.1, 0.03, D - 0.1), OAK * 0.8, Basis.IDENTITY, 0.0)


## A flat lid in its hinge's space (the hinge runs along X at the origin, the lid reaches to +Z): one thick
## top of two boards with a clamp across each end grain.
static func _flat_lid(b: Oak, rng: RandomNumberGenerator, W: float, D: float, t: float) -> void:
	for k in 2:
		b.box(&"wood", Vector3(0, t * 0.5, D * (0.25 + 0.5 * k)), Vector3(W - 0.235, t, D * 0.5 - 0.002), OAK * rng.randf_range(0.88, 1.0))
	for s in [-1.0, 1.0]:
		b.box(&"wood", Vector3(s * (W * 0.5 - 0.06), t * 0.5 + 0.003, D * 0.5), Vector3(0.12, t + 0.006, D), OAK_DARK, Basis.IDENTITY, 0.0)
		for z in [0.1, D * 0.5, D - 0.1]:
			b.box(&"wood", Vector3(s * (W * 0.5 - 0.06), t - 0.007, z), Vector3(0.021, 0.03, 0.021), OAK_DARK * 0.8, Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)))


## A strap hinge on a flat lid at x: the strap runs forward from the back edge and ends in ram's horns, and
## its knuckle wraps the back edge.
static func _strap_hinge(b: Oak, x: float, D: float, t: float, length: float) -> void:
	b.box(&"iron", Vector3(x, t + 0.004, length * 0.5), Vector3(0.05, 0.008, length), IRON, Basis.IDENTITY, 0.0)
	_horns(b, Vector3(x, t + 0.005, length), Vector3.BACK, Vector3.UP, 0.04)
	b.box(&"iron", Vector3(x, t * 0.5, -0.006), Vector3(0.06, t + 0.02, 0.014), IRON, Basis.IDENTITY, 0.0)
	b.pole(&"iron", Vector3(x - 0.04, 0.0, -0.012), Vector3(x + 0.04, 0.0, -0.012), 0.014, 0.014, IRON, 6, 0.0)
	for z in [0.08, 0.2, 0.32]:
		b.box(&"iron", Vector3(x, t + 0.009, z), Vector3(0.02, 0.008, 0.02), IRON_HI, Basis.IDENTITY, 0.0)


## A hasp hanging from the lid's front edge (its top at `at`): a flat bar with a slot and a ring at its foot.
static func _hasp(b: Oak, at: Vector3) -> void:
	b.box(&"iron", at + Vector3(0, -0.04, 0), Vector3(0.045, 0.12, 0.012), IRON, Basis.IDENTITY, 0.0)
	b.box(&"iron", at + Vector3(0, -0.07, 0.007), Vector3(0.016, 0.04, 0.004), Color(0.05, 0.05, 0.05), Basis.IDENTITY, 0.0)
	b.box(&"iron", at + Vector3(0, 0.02, -0.002), Vector3(0.06, 0.03, 0.016), IRON_HI, Basis.IDENTITY, 0.0)


## A lock plate centred at `c` on a front face: an iron plate with a keyhole and four rivets.
static func _lock_plate(b: Oak, c: Vector3, w: float, h: float) -> void:
	b.box(&"iron", c, Vector3(w, h, 0.012), IRON, Basis.IDENTITY, 0.0)
	b.box(&"iron", c + Vector3(0, -0.02, 0.007), Vector3(0.016, 0.045, 0.004), Color(0.03, 0.03, 0.03), Basis.IDENTITY, 0.0)
	b.box(&"iron", c + Vector3(0, 0.008, 0.007), Vector3(0.026, 0.026, 0.004), Color(0.03, 0.03, 0.03), Basis.IDENTITY, 0.0)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			b.box(&"iron", c + Vector3(sx * (w * 0.5 - 0.018), sy * (h * 0.5 - 0.018), 0.008), Vector3(0.018, 0.018, 0.008), IRON_HI, Basis.IDENTITY, 0.0)


## A drop ring for carrying, on a face whose outward normal is `n` (a staple and a hanging ring).
static func _ring(b: Oak, c: Vector3, n: Vector3, r: float) -> void:
	b.box(&"iron", c + Vector3(0, r * 0.15, 0), Vector3(0.03, 0.05, 0.03), IRON, Basis.IDENTITY, 0.0)
	var u := Vector3.UP.cross(n).normalized()
	_arc(b, c + n * 0.015 - Vector3(0, r, 0), u, Vector3.UP, r, 0.0, TAU, 0.014, IRON, 10, n)


## A pair of ram's-horn scrolls where a strap ends: `w` is the way the strap runs (the horns curl back from
## its end), `n` the face's outward normal, `r` the horn's size.
static func _horns(b: Oak, end: Vector3, w: Vector3, n: Vector3, r: float) -> void:
	var u := w.cross(n).normalized()
	_spiral(b, end + u * r, u, w, r, PI, -PI * 1.55, 0.016, n)
	_spiral(b, end - u * r, u, w, r, 0.0, PI * 1.55, 0.016, n)


## An iron scroll drawn on a face: from angle a0, sweeping `sweep`, its radius shrinking to 40 percent.
static func _spiral(b: Oak, c: Vector3, u: Vector3, v: Vector3, r: float, a0: float, sweep: float, t: float, n: Vector3) -> void:
	var segs := 9
	var prev := c + (u * cos(a0) + v * sin(a0)) * r
	for i in range(1, segs + 1):
		var f := float(i) / segs
		var a := a0 + sweep * f
		var rr := r * (1.0 - 0.6 * f)
		var p := c + (u * cos(a) + v * sin(a)) * rr
		_seg(b, &"iron", prev, p, t * (1.0 - 0.4 * f), 0.008, n, IRON)
		prev = p


## A drawn arc (carved line or iron) of radius r round c on the face spanned by u and v.
static func _arc(b: Oak, c: Vector3, u: Vector3, v: Vector3, r: float, a0: float, sweep: float, t: float,
		col: Color, segs := 8, n := Vector3.ZERO) -> void:
	var nn := u.cross(v).normalized() if n == Vector3.ZERO else n
	var key := &"iron" if col == IRON else &"wood"
	var prev := c + (u * cos(a0) + v * sin(a0)) * r
	for i in range(1, segs + 1):
		var a := a0 + sweep * float(i) / segs
		var p := c + (u * cos(a) + v * sin(a)) * r
		_seg(b, key, prev, p, t, 0.006 if key == &"wood" else 0.012, nn, col)
		prev = p


## A thin flat bar from p to q lying on a face with outward normal n: width t across, depth d out of the face.
## In wood it is a carved groove instead.
static func _seg(b: Oak, key: StringName, p: Vector3, q: Vector3, t: float, d: float, n: Vector3, col: Color) -> void:
	var dir := q - p
	var len := dir.length()
	if len < 0.0005:
		return
	if key == &"wood":
		b.cut(p, q, n.normalized(), t * 1.5)
		return
	var x := dir / len
	var z := n.normalized()
	var y := z.cross(x)
	b.box(key, (p + q) * 0.5, Vector3(len + t * 0.6, t, d), col, Basis(x, y, z), 0.0)


## A compass-drawn six-petal rose (hexafoil), chip-carved: the circle and six arcs of the same radius
## centred on it, as cut lines. On a face with outward normal n.
static func _rose(b: Oak, c: Vector3, n: Vector3, R: float) -> void:
	var v := Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD
	var u := v.cross(n).normalized()
	v = n.cross(u).normalized()
	var lift := c
	_arc(b, lift, u, v, R, 0.0, TAU, 0.009, CARVE, 18, n)
	_arc(b, lift, u, v, R * 1.14, 0.0, TAU, 0.006, CARVE, 18, n)
	for k in 6:
		var a := TAU * k / 6.0
		var pc := lift + (u * cos(a) + v * sin(a)) * R
		_arc(b, pc, u, v, R, a + PI - PI / 3.0, PI * 2.0 / 3.0, 0.008, CARVE, 6, n)


## An iron band wrapped round a prism section `pts` (Vector2(z, y), as in _prism) at x, width w, thickness t.
## `open_top`: no band across the closing edge (from the last point back to the first).
static func _band(b: Oak, pts: PackedVector2Array, x: float, w: float, t: float, open_top: bool) -> void:
	var cen := Vector2.ZERO
	for p in pts:
		cen += p
	cen /= pts.size()
	var n := pts.size()
	for i in (n - 1 if open_top else n):
		var p := pts[i]
		var q := pts[(i + 1) % n]
		var a := Vector3(x, p.y, p.x)
		var e := Vector3(x, q.y, q.x)
		var dir := e - a
		var len := dir.length()
		if len < 0.001:
			continue
		var m2 := (p + q) * 0.5
		var out := Vector3(0, m2.y - cen.y, m2.x - cen.x)
		var side := Vector3.RIGHT.cross(dir / len)
		if side.dot(out) < 0.0:
			side = -side
		b.box(&"iron", (a + e) * 0.5 + side * t * 0.5, Vector3(w, len + t, t), IRON,
				Basis(Vector3.RIGHT, side.cross(Vector3.RIGHT), side), 0.0)


## A solid prism along X from x0 to x1 with the convex section `pts` (each point is Vector2(z, y)), the grain
## along X. The ends are end grain, or a painted board if `cap` is a paint. `open_top` leaves out the closing
## face (last point to first); `rounded` smooths the bends, for a log.
static func _prism(b: Oak, pts: PackedVector2Array, x0: float, x1: float, col: Color, cap: Color, rounded := false,
		open_top := false) -> void:
	var cen := Vector2.ZERO
	for p in pts:
		cen += p
	cen /= pts.size()
	var n := pts.size()
	var normals: Array[Vector3] = []
	for i in n:
		var d := (pts[(i + 1) % n] - pts[i]).normalized()
		var nn := Vector3(0, d.x, -d.y)
		var m2 := (pts[i] + pts[(i + 1) % n]) * 0.5 - cen
		normals.append(nn if nn.dot(Vector3(0, m2.y, m2.x)) > 0.0 else -nn)
	var seed := b.rng.randf()
	var uv0 := Vector2(b.rng.randf() * 5.0, b.rng.randf() * 5.0)
	var run := 0.0
	for i in n:
		var p := pts[i]
		var q := pts[(i + 1) % n]
		var len := p.distance_to(q)
		if not (open_top and i == n - 1):
			var m2 := (p + q) * 0.5
			var nn := normals[i]
			var u := nn.cross(Vector3.RIGHT)
			var pq := Vector3(0, q.y - p.y, q.x - p.x)
			var flip := -1.0 if pq.dot(u) > 0.0 else 1.0
			var at_p := _bend(nn, normals[(i + n - 1) % n]) if rounded else nn
			var at_q := _bend(nn, normals[(i + 1) % n]) if rounded else nn
			b.face(Vector3((x0 + x1) * 0.5, m2.y, m2.x), Vector3.RIGHT, u, (x1 - x0) * 0.5, len * 0.5, col, Oak.SIDE,
					uv0 + Vector2(0, flip * (run + len * 0.5)), seed, not rounded,
					at_p if flip < 0.0 else at_q, at_q if flip < 0.0 else at_p)
		run += len
	var painted := cap.a < 0.1
	for side: float in [-1.0, 1.0]:
		var nn := Vector3(side, 0, 0)
		var t := Vector3.UP.cross(nn)
		var base := b.w_v.size()
		var s2 := b.rng.randf()
		for p in pts:
			var at := Vector3(x0 if side < 0.0 else x1, p.y, p.x)
			var f := Vector2(t.dot(at) - t.z * cen.x, p.y - cen.y)
			b.vert(at, nn, t, Vector2(f.x, -f.y), s2, Vector4(f.x, f.y, Oak.FAR, Oak.FAR), cap, Oak.PAINTED if painted else Oak.END)
		for i in range(1, n - 1):
			var tri := [base, base + i, base + i + 1]
			var cr := (b.w_v[tri[1]] - b.w_v[tri[0]]).cross(b.w_v[tri[2]] - b.w_v[tri[0]])
			if cr.dot(nn) > 0.0:   # Godot draws the clockwise side
				tri = [base, base + i + 1, base + i]
			b.w_i.append_array(tri)


## The normal shared by two neighbouring facets, or the facet's own at a sharp corner.
static func _bend(a: Vector3, other: Vector3) -> Vector3:
	return (a + other).normalized() if a.dot(other) > 0.55 else a


## The adze-cut hollow of the dug-out chest: a rim at height `top` (half sizes hx, hz) round an opening (ix, iz)
## that goes down to `low`.
static func _trough(b: Oak, hx: float, hz: float, top: float, ix: float, iz: float, low: float) -> void:
	var X := Vector3.RIGHT
	var Z := Vector3.BACK
	var c := OAK * 0.95
	b.hollow = AABB(Vector3(-ix, low, -iz), Vector3(ix * 2.0, top - low, iz * 2.0))
	var h := (top - low) * 0.5
	for s: float in [-1.0, 1.0]:
		var o := Vector2(b.rng.randf() * 5.0, b.rng.randf() * 5.0)
		b.face(Vector3(0, top, s * (hz + iz) * 0.5), X, -Z, hx, (hz - iz) * 0.5, c, Oak.SIDE, o, b.rng.randf())
		b.face(Vector3(s * (hx + ix) * 0.5, top, 0), X, -Z, (hx - ix) * 0.5, iz, c, Oak.SIDE, o * 1.7, b.rng.randf())
		b.face(Vector3(0, low + h, s * iz), X * -s, Vector3.UP, ix, h, c, Oak.SIDE, o * 2.3, b.rng.randf())
		b.face(Vector3(s * ix, low + h, 0), Z * s, Vector3.UP, iz, h, c, Oak.END, Vector2(0, 0.05), b.rng.randf())
	b.face(Vector3(0, low, 0), X, -Z, ix, iz, c, Oak.SIDE, Vector2(2.2, 3.1), b.rng.randf())


## Faded red ochre over oak, a little different board to board.
static func _paint(rng: RandomNumberGenerator) -> Color:
	var c := OCHRE.lerp(OAK * 0.8, rng.randf_range(0.15, 0.4))
	c.a = 0.0      # marks the board as painted (class Oak)
	return c
