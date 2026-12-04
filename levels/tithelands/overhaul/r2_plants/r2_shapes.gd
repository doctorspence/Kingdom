extends RefCounted
## Round 2 plant shapes (env-B): chunky card-built templates (shrub mounds, saplings, crop tufts, hay ricks) and
## PlantKit's weeds re-mapped into the shared atlas, plus the Batch that bakes many placed templates into ONE
## mesh per patch (one draw call per patch, one material). Fixed seeds only.

const Atlas := preload("res://levels/tithelands/overhaul/r2_plants/r2_atlas.gd")
const PK := preload("res://game/world/plant_kit.gd")

static var _tpl := {}


## A template: {v, n, c, uv, i} packed arrays, base near y = 0, centred on x/z.
static func template(kind: String, variant: int) -> Dictionary:
	var key := "%s%d" % [kind, variant]
	if _tpl.has(key):
		return _tpl[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) + 4242
	var t := _new()
	match kind:
		"hawthorn": _mound(t, rng, Atlas.HAWTHORN, 17, 0.8, 1.15, 0.95, 0.12, 0.0)
		"blackthorn": _mound(t, rng, Atlas.BLACKTHORN, 18, 0.85, 0.95, 0.8, 0.08, 0.0)
		"hazel":
			_stems(t, rng, 3, 0.45, 1.0, 0.07)
			_mound(t, rng, Atlas.HAZEL, 13, 0.85, 1.35, 1.0, 0.42, 0.55)
		"gorse": _mound(t, rng, Atlas.GORSE, 14, 0.9, 0.62, 0.85, 0.04, 0.0)
		"elder":
			_stems(t, rng, 2, 0.4, 0.8, 0.06)
			_mound(t, rng, Atlas.ELDER, 14, 0.95, 1.1, 1.0, 0.32, 0.25)
		"hedge_hawthorn":
			_stems(t, rng, 2, 0.5, 0.7, 0.08)
			_mound(t, rng, Atlas.HAWTHORN, 34, 0.95, 1.2, 1.15, 0.1, 0.0)
		"hedge_blackthorn":
			_stems(t, rng, 2, 0.5, 0.7, 0.07)
			_mound(t, rng, Atlas.BLACKTHORN, 36, 0.95, 1.15, 1.0, 0.08, 0.0)
		"hedge_hazel":
			_stems(t, rng, 4, 0.6, 1.1, 0.08)
			_mound(t, rng, Atlas.HAZEL, 26, 1.0, 1.4, 1.2, 0.25, 0.3)
		"hedge_elder":
			_stems(t, rng, 3, 0.5, 0.9, 0.07)
			_mound(t, rng, Atlas.ELDER, 28, 1.0, 1.25, 1.1, 0.2, 0.2)
		"sapling_h":
			_stems(t, rng, 1, 0.1, 1.15, 0.07)
			_mound(t, rng, Atlas.HAWTHORN, 8, 0.36, 0.55, 0.55, 0.85, 0.0)
		"sapling_z":
			_stems(t, rng, 2, 0.12, 1.2, 0.05)
			_mound(t, rng, Atlas.HAZEL, 6, 0.36, 0.5, 0.6, 0.9, 0.0)
		"tall_h":  # a hedgerow standard: trunk and a roundish crown
			_stems(t, rng, 1, 0.0, 2.0, 0.17)
			_mound(t, rng, Atlas.HAWTHORN, 15, 1.1, 1.3, 1.1, 1.6, 0.0)
		"tall_z":
			_stems(t, rng, 3, 0.3, 2.1, 0.09)
			_mound(t, rng, Atlas.HAZEL, 13, 1.1, 1.5, 1.2, 1.5, 0.0)
		"crop": _tuft(t, rng, Atlas.CROP, 5, 0.8, 0.55)
		"crop_gold": _tuft(t, rng, Atlas.CROP_GOLD, 5, 0.8, 0.7)
		"rick": _rick(t, rng, variant)
		"holly": _remap(t, PK.mesh("holly", variant), Atlas.HOLLY)
		"bramble": _remap(t, PK.mesh("bramble", variant), Atlas.BRAMBLE)
		"tussock": _remap(t, PK.mesh("tussock", variant), Atlas.TUSSOCK)
		"thistle": _remap(t, PK.mesh("thistle", variant), Atlas.THISTLE)
		"dock": _remap(t, PK.mesh("dock", variant), Atlas.DOCK)
		"parsley": _remap(t, PK.mesh("cow_parsley", variant), Atlas.PARSLEY)
		"rush": _remap(t, PK.mesh("rush", variant), Atlas.RUSH)
	_tpl[key] = t
	return t


static func _new() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "i": PackedInt32Array()}


static func _quad(t: Dictionary, p: Array, n: Vector3, cell: int, uv0 := Vector2.ZERO, uv1 := Vector2.ONE, tint := Color(1, 1, 1)) -> void:
	var base: int = (t.v as PackedVector3Array).size()
	var uvs := [Vector2(uv0.x, uv1.y), Vector2(uv1.x, uv1.y), Vector2(uv1.x, uv0.y), Vector2(uv0.x, uv0.y)]
	for k in 4:
		t.v.append(p[k])
		t.n.append(n)
		t.c.append(tint)
		t.uv.append(Atlas.uv(cell, uvs[k].x, uvs[k].y))
	t.i.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


## A dome of cards facing outward (golden-angle spiral, layered), `lift` above the ground, vase = how much it
## narrows towards the foot (0 = round dome).
static func _mound(t: Dictionary, rng: RandomNumberGenerator, cell: int, cards: int, radius: float, height: float, size: float, lift: float, vase: float) -> void:
	for i in cards:
		var f := (i + 0.5) / cards
		var y := f
		var rr := sqrt(maxf(1.0 - y * y, 0.02))
		var phi := i * 2.39996 + rng.randf_range(-0.3, 0.3)
		var u := Vector3(rr * cos(phi), y, rr * sin(phi))
		var shell := rng.randf_range(0.55, 1.0)
		var narrow := 1.0 - vase * (1.0 - y)
		var p := Vector3(u.x * radius * shell * narrow, lift + u.y * height * (0.55 + 0.45 * shell), u.z * radius * shell * narrow)
		var n := (u + Vector3.UP * 0.35).normalized()
		_card(t, rng, p, n, size * rng.randf_range(0.85, 1.2), cell)
	# a skirt of low cards so no ground shows under the foliage
	var skirt := maxi(3, cards / 4)
	for i in skirt:
		var a := (i + rng.randf()) * TAU / skirt
		var u := Vector3(cos(a), 0.25, sin(a)).normalized()
		_card(t, rng, Vector3(u.x * radius * 0.8, lift * 0.6 + 0.12, u.z * radius * 0.8), u, size * 0.75, cell)


static func _card(t: Dictionary, rng: RandomNumberGenerator, p: Vector3, n: Vector3, size: float, cell: int) -> void:
	var ref := Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT
	var s1 := n.cross(ref).normalized().rotated(n, rng.randf() * TAU)
	var s2 := n.cross(s1).normalized()
	var h1 := s1 * size * 0.5
	var h2 := s2 * size * 0.5
	var tint := Color(1, 1, 1).lerp(Color(0.8, 0.86, 0.72), rng.randf())
	_quad(t, [p - h1 - h2, p + h1 - h2, p + h1 + h2, p - h1 + h2], (n + Vector3.UP * 0.6).normalized(), cell, Vector2.ZERO, Vector2.ONE, tint)


## Thin crossed bark strips for stems and trunks.
static func _stems(t: Dictionary, rng: RandomNumberGenerator, count: int, spread: float, height: float, width: float) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var foot := Vector3(cos(a), 0, sin(a)) * spread * rng.randf_range(0.0, 1.0) * (0.4 if count == 1 else 1.0)
		var top := foot + Vector3(cos(a), 0, sin(a)) * spread * 0.5 + Vector3.UP * height * rng.randf_range(0.85, 1.0)
		for k in 2:
			var side := Vector3(cos(a + k * PI * 0.5 + 0.7), 0, sin(a + k * PI * 0.5 + 0.7)) * width * 0.5
			_quad(t, [foot - side, foot + side, top + side * 0.6, top - side * 0.6], Vector3.UP, Atlas.BARK, Vector2(0.1, 0.0), Vector2(0.9, 1.0), Color(1, 1, 1))


## A little upright clump: crossed cards (crops and weeds that are not in PlantKit).
static func _tuft(t: Dictionary, rng: RandomNumberGenerator, cell: int, n: int, width: float, height: float) -> void:
	for i in n:
		var p := Vector3(rng.randf_range(-0.22, 0.22), 0.0, rng.randf_range(-0.22, 0.22))
		var yaw := rng.randf() * PI
		var w := width * rng.randf_range(0.8, 1.15)
		var h := height * rng.randf_range(0.85, 1.15)
		for k in 2:
			var side := Vector3(cos(yaw + k * PI * 0.5), 0.0, sin(yaw + k * PI * 0.5)) * w * 0.5
			_quad(t, [p - side, p + side, p + side + Vector3.UP * h, p - side + Vector3.UP * h], Vector3.UP, cell)


## PlantKit's mesh moved into an atlas cell (its uv 0..1 of a card -> the cell).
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


## A haystack (rick): a round stack with a bulging body, a domed top and a ragged skirt. Unit: radius 1, height 1.6.
## variant 0 tidy, 1 slumped and leaning (old).
static func _rick(t: Dictionary, rng: RandomNumberGenerator, variant: int) -> void:
	var seg := 14
	var prof: Array = []  # [y, radius]
	if variant == 0:
		prof = [[0.0, 1.0], [0.25, 1.1], [0.6, 1.13], [0.95, 1.03], [1.2, 0.87], [1.42, 0.64], [1.6, 0.36], [1.72, 0.13], [1.77, 0.0]]
	else:
		prof = [[0.0, 1.05], [0.18, 1.1], [0.5, 1.08], [0.82, 0.92], [1.05, 0.7], [1.22, 0.42], [1.32, 0.18], [1.38, 0.0]]
	var base: int = (t.v as PackedVector3Array).size()
	var rows := prof.size()
	for r in rows:
		var y: float = prof[r][0]
		var rad: float = prof[r][1]
		for s in seg + 1:
			var a := TAU * s / seg
			var jit := 1.0
			if r > 0 and r < rows - 1:
				jit = 1.0 + rng.randf_range(-0.06, 0.06)
			var lean := Vector3(0.18, 0, 0.06) * y * y if variant == 1 else Vector3.ZERO
			var p := Vector3(cos(a) * rad * jit, y, sin(a) * rad * jit) + lean
			if s == seg:
				p = (t.v as PackedVector3Array)[base + r * (seg + 1)]
			t.v.append(p)
			t.n.append((Vector3(cos(a) * 0.5, 0.9, sin(a) * 0.5)).normalized())
			t.c.append(Color(1, 1, 1))
			t.uv.append(Atlas.uv(Atlas.HAY, float(s) / seg, y / 1.8))
	for r in rows - 1:
		for s in seg:
			var a0 := base + r * (seg + 1) + s
			var b0 := base + (r + 1) * (seg + 1) + s
			t.i.append_array([a0, b0, a0 + 1, a0 + 1, b0, b0 + 1])
	# loose straw hanging at the foot: a few drooping cards
	for k in 9:
		var a := TAU * k / 9.0 + rng.randf() * 0.3
		var o := Vector3(cos(a), 0, sin(a))
		var side := o.cross(Vector3.UP) * 0.3
		var foot := o * 1.12
		var top := o * 0.98 + Vector3.UP * 0.5
		_quad(t, [foot - side, foot + side, top + side * 0.7, top - side * 0.7], Vector3.UP, Atlas.HAY, Vector2(0.1, 0.1), Vector2(0.5, 0.5), Color(0.95, 0.9, 0.8))


# ---- Batch -------------------------------------------------------------------------------------

## Collects placed templates and bakes them into one ArrayMesh with the atlas material.
class Batch extends RefCounted:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var count := 0
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)

	func add(t: Dictionary, xf: Transform3D, tint: Color) -> void:
		var base := v.size()
		var tv: PackedVector3Array = t.v
		var tn: PackedVector3Array = t.n
		var tc: PackedColorArray = t.c
		var nb := xf.basis.inverse().transposed()
		for k in tv.size():
			var p := xf * tv[k]
			v.append(p)
			n.append((nb * tn[k]).normalized())
			var col := tc[k]
			c.append(Color(col.r * tint.r, col.g * tint.g, col.b * tint.b, 1.0))
			lo = lo.min(p)
			hi = hi.max(p)
		uv.append_array(t.uv)
		var ti: PackedInt32Array = t.i
		for k in ti.size():
			idx.append(base + ti[k])
		count += 1

	func is_empty() -> bool:
		return count == 0

	func mesh(mat: Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		m.surface_set_material(0, mat)
		return m
