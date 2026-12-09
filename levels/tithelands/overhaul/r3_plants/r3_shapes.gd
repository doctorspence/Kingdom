extends RefCounted
## Round 3 verge-plant shapes (env-B): templates in the r3 atlas (PlantKit's bracken, foxglove, dock and parsley meshes
## remapped, plus nettle, wildflower tufts, a flat leaf-litter patch) and tree root flares built in world space.
## Templates have the same layout as round 2's (v, n, c, uv, i), so r2_plants Shapes.Batch bakes them (one mesh per patch).

const Atlas := preload("res://levels/tithelands/overhaul/r3_plants/r3_atlas.gd")
const PK := preload("res://game/world/plant_kit.gd")

static var _tpl := {}


static func _new() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "i": PackedInt32Array()}


## Nominal full height (m) of a template at scale 1, for the "nothing tall near the road" rule.
static func height_of(kind: String) -> float:
	match kind:
		"bracken": return 1.35
		"foxglove": return 1.4
		"dock": return 1.0
		"nettle": return 0.95
		"wild": return 0.55
		"parsley": return 1.25
	return 0.3


static func template(kind: String, variant: int) -> Dictionary:
	var key := "%s%d" % [kind, variant]
	if _tpl.has(key):
		return _tpl[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) + 8128
	var t := _new()
	match kind:
		"bracken": _remap(t, PK.mesh("bracken", variant), Atlas.BRACKEN)
		"foxglove": _tuft(t, rng, Atlas.FOXGLOVE, 2, 0.95, 1.4)
		"dock": _tuft(t, rng, Atlas.DOCK, 2, 1.05, 1.0)
		"parsley": _remap(t, PK.mesh("cow_parsley", variant), Atlas.PARSLEY)
		"nettle": _tuft(t, rng, Atlas.NETTLE, 4, 0.75, 0.95)
		"wild": _tuft(t, rng, Atlas.WILD, 3, 0.7, 0.55)
	_tpl[key] = t
	return t


static func _quad(t: Dictionary, p: Array, n: Vector3, cell: int, tint := Color(1, 1, 1)) -> void:
	var base: int = (t.v as PackedVector3Array).size()
	var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for k in 4:
		t.v.append(p[k])
		t.n.append(n)
		t.c.append(tint)
		t.uv.append(Atlas.uv(cell, uvs[k].x, uvs[k].y))
	t.i.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


static func _tuft(t: Dictionary, rng: RandomNumberGenerator, cell: int, n: int, width: float, height: float) -> void:
	for i in n:
		var p := Vector3(rng.randf_range(-0.22, 0.22), 0.0, rng.randf_range(-0.22, 0.22))
		var yaw := rng.randf() * PI
		var w := width * rng.randf_range(0.8, 1.15)
		var h := height * rng.randf_range(0.85, 1.12)
		var tint := Color(1, 1, 1).lerp(Color(0.85, 0.9, 0.75), rng.randf() * 0.6)
		for k in 2:
			var side := Vector3(cos(yaw + k * PI * 0.5), 0.0, sin(yaw + k * PI * 0.5)) * w * 0.5
			_quad(t, [p - side, p + side, p + side + Vector3.UP * h, p - side + Vector3.UP * h], Vector3.UP, cell, tint)


static func _remap(t: Dictionary, m: ArrayMesh, cell: int) -> void:
	var a := m.surface_get_arrays(0)
	var base: int = (t.v as PackedVector3Array).size()
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var cols: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for k in verts.size():
		t.v.append(verts[k])
		t.n.append(norms[k])
		t.c.append(cols[k] if k < cols.size() else Color(1, 1, 1))
		t.uv.append(Atlas.uv(cell, uvs[k].x, uvs[k].y))
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		for k in verts.size():
			t.i.append(base + k)
	else:
		for k in idx.size():
			t.i.append(base + idx[k])


## A flat leaf-litter patch in world space: centre c, half-size s, yaw; corners follow the ground (heights from `ground`).
static func litter(c: Vector2, s: float, yaw: float, ground: Callable) -> Dictionary:
	var t := _new()
	var pts: Array = []
	for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		var o := Vector2(k[0], k[1]).rotated(yaw) * s
		var x := c.x + o.x
		var z := c.y + o.y
		pts.append(Vector3(x, float(ground.call(x, z)) + 0.045, z))
	var base := 0
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for k in 4:
		t.v.append(pts[k])
		t.n.append(Vector3.UP)
		t.c.append(Color(1, 1, 1))
		t.uv.append(Atlas.uv(Atlas.LITTER, uvs[k].x, uvs[k].y))
	t.i.append_array([0, 1, 2, 0, 2, 3])
	return t


## A tree root flare in world space: a ridged ribbon from the trunk (about a metre up) out and down into the ground.
## trunk = base point of the tree, angle = direction, r0 = start radius from the axis, length, width, hgt = start height.
static func root(trunk: Vector2, angle: float, r0: float, length: float, width: float, hgt: float, ground: Callable) -> Dictionary:
	var t := _new()
	var o := Vector2.from_angle(angle)
	var side := Vector2(-o.y, o.x)
	var rows := 6
	for i in rows + 1:
		var f := float(i) / rows
		var d := r0 + length * f
		var w := width * (1.0 - 0.72 * f)
		var centre := trunk + o * d
		var gy := float(ground.call(centre.x, centre.y))
		var ridge := w * 0.55 * (1.0 - 0.5 * f)
		for k in 3:
			var sd := (k - 1) * w
			var p := centre + side * sd
			var py := gy + hgt * pow(1.0 - f, 1.7) - 0.14 * f - absf(k - 1) * ridge * 0.6 + ridge * 0.4
			py = maxf(py, float(ground.call(p.x, p.y)) - 0.1)
			t.v.append(Vector3(p.x, py, p.y))
			var nrm := Vector3(side.x * (k - 1) * 0.7, 1.0, side.y * (k - 1) * 0.7).normalized()
			t.n.append(nrm)
			var shade := 0.8 + 0.2 * f
			t.c.append(Color(shade, shade, shade))
			t.uv.append(Atlas.uv(Atlas.BARK, k * 0.5, f * 0.9))
	for i in rows:
		for k in 2:
			var a := i * 3 + k
			var b := (i + 1) * 3 + k
			t.i.append_array([a, b, a + 1, a + 1, b, b + 1])
	return t
