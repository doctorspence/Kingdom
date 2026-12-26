extends RefCounted
## The tunnel timber sets (Gullet area 3 in docs/gullet_overhaul/AUDIT.md: the old tunnels).
## Four kinds of frame (a sound braced set, an old leaning set with a split cap and a fresh prop wedged
## under it, a set with lagging boards against the rock, a half-collapsed set kept beside the path), dark
## weathered oak and dark iron, wall-bracket torches, a worn plank walk in a few wet spots and angular rubble.
## Every set is ONE merged mesh (one node per set, plus its torch light), built with the Batch helper below.
## The archer nook dressing and the other files of this area (shortcut_gate.gd, secret_wall.gd, loot_chest.gd)
## share Batch and its materials.
## `g` is the Gullet node (game/world/gullet.gd): the layout tables (Gullet.CARVES...) and the root all nodes
## are added to. Decoration only: nothing here has collision.

var g: Gullet
var rng := RandomNumberGenerator.new()
var torch_count := 0
var torch_points: Array[Vector2] = []
## The chests' craftsman's ironwork (loaded late: his kit is built on this file). Half the sets have his forked
## 11th-century straps, the others the ones ending in ram's horns.
var _smith: GDScript = load("res://game/world/oak_craft.gd")
var _forked := false

## Where the four gates are: no timber set within 3 m of any of them.
const GATES := [Vector2(-18, 5.4), Vector2(5.8, 30), Vector2(-45, 4.0), Vector2(49, 22.6)]


func _init(gullet: Gullet) -> void:
	g = gullet
	rng.seed = 3003


# ---- Merged-mesh helper, shared by the whole tunnel area ---------------------------------------

class Slot:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()


class Batch:
	var slots := {}
	var rng: RandomNumberGenerator
	## Height of the floor in this batch's own coordinates (darkens pieces near it: damp and grime).
	var floor_y := 0.0
	var _box: Array
	var _sphere: Array
	static var _mats := {}

	func _init(r: RandomNumberGenerator, floor_at := 0.0) -> void:
		rng = r
		floor_y = floor_at
		_box = BoxMesh.new().get_mesh_arrays()
		var sm := SphereMesh.new()
		sm.radial_segments = 8
		sm.rings = 4
		sm.radius = 1.0
		sm.height = 2.0
		_sphere = sm.get_mesh_arrays()

	## The shared materials, by surface key. Colours come from the vertices (sRGB).
	static func material(key: StringName) -> Material:
		if _mats.has(key):
			return _mats[key]
		if key == &"iron":   # the chests' rusty, pitted iron
			var iron := ShaderMaterial.new()
			iron.shader = load("res://game/world/chest_iron.gdshader")
			_mats[key] = iron
			return iron
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.95
		match key:
			&"wood":
				m.normal_enabled = true
				m.albedo_texture = load("res://assets/textures_aged/oak/color.png")
				m.albedo_color = Color(1.15, 1.35, 1.6)   # holds the old grey-brown: the texture itself is warmer
				m.normal_texture = load("res://assets/textures_aged/oak/normal.png")
				m.normal_scale = 0.9
				m.uv1_triplanar = true
				m.uv1_scale = Vector3.ONE * 1.2
			&"stone":
				var base := load("res://levels/common/materials/dark_stone.tres") as StandardMaterial3D
				m = base.duplicate() as StandardMaterial3D
				m.vertex_color_use_as_albedo = true
				m.vertex_color_is_srgb = true
				m.albedo_color = Color.WHITE
				m.uv1_scale = Vector3.ONE * 1.3
			&"flame":
				m.vertex_color_use_as_albedo = false
				m.albedo_color = Color(1.0, 0.75, 0.35)
				m.emission_enabled = true
				m.emission = Color(1.0, 0.55, 0.15)
				m.emission_energy_multiplier = 2.5
		_mats[key] = m
		return m

	func slot(key: StringName) -> Slot:
		if not slots.has(key):
			slots[key] = Slot.new()
		return slots[key]

	func _push(key: StringName, src: Array, xf: Transform3D, scl: Vector3, col: Color, grime: float) -> void:
		var s := slot(key)
		var base := s.v.size()
		var sv: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var sn: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var si: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		for k in sv.size():
			var p := xf * (sv[k] * scl)
			s.v.append(p)
			s.n.append((xf.basis * sn[k]).normalized())
			var d := lerpf(1.0 - grime, 1.0, clampf((p.y - floor_y) / 1.5, 0.0, 1.0))
			s.c.append(Color(col.r * d, col.g * d, col.b * d, 1.0))
		for ix in si:
			s.i.append(base + ix)

	## An axis-aligned or rotated box centred at `center`.
	func box(key: StringName, center: Vector3, size: Vector3, col: Color, rot := Basis.IDENTITY, grime := 0.35) -> void:
		_push(key, _box, Transform3D(rot, center), size, col, grime)

	## A square-section timber from a to b. t1 is its thickness across (for a post), t2 along the tunnel.
	func beam(key: StringName, a: Vector3, b: Vector3, t1: float, t2: float, col: Color, grime := 0.35) -> void:
		var dir := b - a
		var len := dir.length()
		if len < 0.001:
			return
		var basis := Basis(Quaternion(Vector3.RIGHT, dir / len))
		_push(key, _box, Transform3D(basis, (a + b) * 0.5), Vector3(len, t1, t2), col, grime)

	## A round pole from a to b (r0 at a, r1 at b).
	func pole(key: StringName, a: Vector3, b: Vector3, r0: float, r1: float, col: Color, sides := 8, grime := 0.35) -> void:
		var dir := b - a
		var len := dir.length()
		if len < 0.001:
			return
		var cm := CylinderMesh.new()
		cm.top_radius = r1
		cm.bottom_radius = r0
		cm.height = 1.0
		cm.radial_segments = sides
		cm.rings = 1
		var basis := Basis(Quaternion(Vector3.UP, dir / len))
		_push(key, cm.get_mesh_arrays(), Transform3D(basis, (a + b) * 0.5), Vector3(1.0, len, 1.0), col, grime)

	func blob(key: StringName, center: Vector3, radii: Vector3, col: Color, grime := 0.0) -> void:
		_push(key, _sphere, Transform3D(Basis.IDENTITY, center), radii, col, grime)

	## One triangle, wound clockwise as seen from outside (Godot draws the clockwise side).
	func _tri(s: Slot, a: Vector3, b: Vector3, c: Vector3, outward: Vector3, col: Color) -> void:
		var cr := (b - a).cross(c - a)
		if cr.length() < 0.00001:
			return
		var nn := cr.normalized()
		if nn.dot(outward) < 0.0:
			nn = -nn
		if cr.normalized().dot(nn) > 0.0:
			var t := b
			b = c
			c = t
		var base := s.v.size()
		for p in [a, b, c]:
			s.v.append(p)
			s.n.append(nn)
			var d := lerpf(0.65, 1.0, clampf(((p as Vector3).y - floor_y) / 0.8, 0.0, 1.0))
			s.c.append(Color(col.r * d, col.g * d, col.b * d, 1.0))
		s.i.append(base)
		s.i.append(base + 1)
		s.i.append(base + 2)

	## An angular rock chunk: a jittered, tapered block with flat faces (not a sphere).
	func rock(key: StringName, center: Vector3, size: Vector3, col: Color) -> void:
		var s := slot(key)
		var yaw := Basis(Vector3.UP, rng.randf() * TAU)
		var pts: Array[Vector3] = []
		for ix in 2:
			for iy in 2:
				for iz in 2:
					var taper := 1.0 if iy == 0 else rng.randf_range(0.5, 0.85)
					var o := Vector3((ix * 2 - 1) * size.x * 0.5 * taper * rng.randf_range(0.8, 1.15),
							(iy * 2 - 1) * size.y * 0.5 * rng.randf_range(0.85, 1.1),
							(iz * 2 - 1) * size.z * 0.5 * taper * rng.randf_range(0.8, 1.15))
					pts.append(center + yaw * o)
		var faces := [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
		for f in faces:
			var a: Vector3 = pts[f[0]]
			var b: Vector3 = pts[f[1]]
			var c: Vector3 = pts[f[2]]
			var d: Vector3 = pts[f[3]]
			var out := (a + b + c + d) * 0.25 - center
			var fc := col * rng.randf_range(0.82, 1.08)
			if out.y > 0.1:
				fc = col * 1.12
			fc.a = 1.0
			_tri(s, a, b, c, out, fc)
			_tri(s, a, c, d, out, fc)

	func to_mesh() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for key in slots:
			var s: Slot = slots[key]
			if s.v.is_empty():
				continue
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = s.v
			arr[Mesh.ARRAY_NORMAL] = s.n
			arr[Mesh.ARRAY_COLOR] = s.c
			arr[Mesh.ARRAY_INDEX] = s.i
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mesh.surface_set_material(mesh.get_surface_count() - 1, material(key))
		return mesh


# ---- Colours -----------------------------------------------------------------------------------

## Dark weathered oak: grey-brown, never red.
func _oak() -> Color:
	var v := rng.randf_range(0.82, 1.15)
	return Color(0.86 * v, 0.82 * v, 0.77 * v)


## Fresh-cut wood: pale, for props and wedges.
func _pale() -> Color:
	var v := rng.randf_range(0.9, 1.1)
	return Color(1.0 * v, 0.9 * v, 0.68 * v)


func _iron() -> Color:
	var v := rng.randf_range(0.85, 1.15)
	return Color(0.17 * v, 0.165 * v, 0.16 * v)


func _stone() -> Color:
	var v := rng.randf_range(0.85, 1.1)
	return Color(0.78 * v, 0.74 * v, 0.68 * v)


# ---- Build ---------------------------------------------------------------------------------------

## Four kinds: 0 sound, 1 old and sagging, 2 lagged, 3 half-collapsed.
func build() -> void:
	var broken_left := 2
	for ci in Gullet.CARVES.size():
		var c: Array = Gullet.CARVES[ci]
		var y0: float = c[5] if c.size() > 5 else 0.0
		var h: float = c[4] - y0
		var w: float = c[2] - c[0]
		var d: float = c[3] - c[1]
		if minf(w, d) >= 8.0 or h > 4.6:
			continue
		var along_x := w > d
		var length := w if along_x else d
		var span := d if along_x else w
		var t := 2.0
		var forced := -1
		if ci == 8:
			# The archer nook: one old leaning set at the back, then the nook dressing.
			t = 0.9
			forced = 1
		elif ci == 10:
			t = 5.4  # the hidden chest room: a set between the entrance and the chest
			forced = 0
		var index := 0
		var last_kind := -1
		while t < length - 1.0:
			var p := Vector2(c[0] + t, (c[1] + c[3]) * 0.5) if along_x else Vector2((c[0] + c[2]) * 0.5, c[1] + t)
			t += rng.randf_range(3.6, 6.4)
			index += 1
			var inside := 0
			for o in Gullet.CARVES:
				if p.x > o[0] - 1.0 and p.x < o[2] + 1.0 and p.y > o[1] - 1.0 and p.y < o[3] + 1.0:
					inside += 1
			var near_gate := false
			for s in GATES:
				if p.distance_to(s) < 3.0:
					near_gate = true
			if inside != 1 or near_gate:
				continue
			var kind := forced
			if kind < 0:
				var roll := rng.randf()
				kind = 0 if roll < 0.35 else (1 if roll < 0.62 else 2)
				if roll > 0.9 and broken_left > 0 and length > 11.0 and index > 1:
					kind = 3
				if kind == last_kind:
					kind = (kind + 1) % 3
			if kind == 3:
				broken_left -= 1
			last_kind = kind
			var torch := kind != 3 and ci != 8 and ci != 7 and _torch_clear(p)
			_build_set(ci, p, y0, h, span, along_x, kind, torch, rng.randf() < 0.22 and ci != 8)
	_build_nook()


func _build_set(ci: int, p: Vector2, y0: float, h: float, span: float, along_x: bool, kind: int, torch: bool,
		walk: bool) -> void:
	var b := Batch.new(rng)
	var tp := Vector3.INF
	_forked = absi(int(p.x * 3.0) + int(p.y * 5.0)) % 2 == 0
	match kind:
		0:
			_frame_sound(b, span, h, false)
		1:
			_frame_old(b, span, h)
		2:
			_frame_sound(b, span, h, true)
		_:
			_frame_collapsed(b, span, h)
	if torch:
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		tp = _wall_torch(b, side, span, h)
	if walk:
		_plank_walk(b, span)
	_rubble(b, span, 4 if kind != 3 else 2)
	var mi := MeshInstance3D.new()
	mi.name = "TimberSet%d_%d" % [ci, int(p.x * 10)]
	mi.mesh = b.to_mesh()
	mi.position = Vector3(p.x, y0, p.y)
	mi.rotation.y = (-PI * 0.5 if along_x else 0.0) + rng.randf_range(-0.03, 0.03)
	g.add_child(mi)
	if tp != Vector3.INF:
		_torch_light(mi, tp)
		torch_count += 1


# ---- Frames (local coordinates: x across the tunnel, y up from the floor, z along it) ------------

func _post(b: Batch, x: float, top: float, lean: float, long_stub := false) -> void:
	var col := _oak()
	b.beam(&"wood", Vector3(x, -0.05, 0.0), Vector3(x + lean, top, 0.0), 0.4, 0.36, col, 0.5)
	# A flat stone under the foot.
	b.rock(&"stone", Vector3(x, 0.04, 0.0), Vector3(0.62, 0.1, 0.52), _stone())
	if not long_stub:
		# Iron strap round the head of the post, dark iron, two nails.
		var hx := x + lean
		b.box(&"iron", Vector3(hx, top - 0.3, 0.0), Vector3(0.45, 0.09, 0.4), _iron(), Basis.IDENTITY, 0.0)
		b.box(&"iron", Vector3(hx, top - 0.3, 0.2), Vector3(0.06, 0.06, 0.03), _iron(), Basis.IDENTITY, 0.0)
		var down := Vector3(x - hx, -(top + 0.05), 0.0).normalized()
		for z: float in [-1.0, 1.0]:
			_strap(b, Vector3(hx, top - 0.02, z * 0.181), down, Vector3(0, 0, z), 0.85)


## A nailed strap of the craftsman's, from p along dir on a face with normal n.
func _strap(b: Batch, p: Vector3, dir: Vector3, n: Vector3, length: float) -> void:
	if _forked:
		_smith.forked_strap(b, p, dir, n, length, 0.09)
	else:
		_smith.strap(b, p, dir, n, length, 0.08, 1.1)


func _cap_straps(b: Batch, x: float, cap_y: float) -> void:
	for z: float in [-1.0, 1.0]:
		_strap(b, Vector3(x + signf(x) * 0.36, cap_y, z * 0.252), Vector3(-signf(x), 0, 0), Vector3(0, 0, z), 0.95)
	b.box(&"iron", Vector3(x, cap_y, 0.0), Vector3(0.09, 0.46, 0.55), _iron(), Basis.IDENTITY, 0.0)
	b.box(&"iron", Vector3(x, cap_y + 0.12, 0.28), Vector3(0.07, 0.07, 0.03), _iron(), Basis.IDENTITY, 0.0)
	b.box(&"iron", Vector3(x, cap_y - 0.12, 0.28), Vector3(0.07, 0.07, 0.03), _iron(), Basis.IDENTITY, 0.0)


func _wedges(b: Batch, x: float, y: float, side: float) -> void:
	for k in 2:
		var rot := Basis(Vector3.BACK, side * (0.5 + 0.2 * k)) * Basis(Vector3.UP, rng.randf_range(-0.15, 0.15))
		b.box(&"wood", Vector3(x, y - 0.02 * k, (k * 2 - 1) * 0.11), Vector3(0.24, 0.05, 0.1), _pale(), rot, 0.0)


func _frame_sound(b: Batch, S: float, h: float, lagged: bool) -> void:
	var px := S * 0.5 - 0.3
	var cap_y := h - 0.55
	var post_top := cap_y - 0.2
	for side in [-1.0, 1.0]:
		_post(b, side * px, post_top, rng.randf_range(-0.03, 0.03))
		# Knee brace up to the cap.
		b.beam(&"wood", Vector3(side * (px - 0.22), cap_y - 1.45, 0.0), Vector3(side * (px - 1.05), cap_y - 0.2, 0.0),
				0.17, 0.2, _oak())
		_wedges(b, side * (px - 1.0), cap_y - 0.26, side)
	b.beam(&"wood", Vector3(-S * 0.5 + 0.05, cap_y, 0.0), Vector3(S * 0.5 - 0.05, cap_y, 0.0), 0.4, 0.5, _oak(), 0.1)
	for side in [-1.0, 1.0]:
		_cap_straps(b, side * (S * 0.5 - 0.5), cap_y)
	if lagged:
		_lagging(b, S, cap_y)


## Boards lined up on the inside of the walls between the posts, and a roof of boards over the cap.
func _lagging(b: Batch, S: float, cap_y: float) -> void:
	for side in [-1.0, 1.0]:
		var y := 0.42
		while y < cap_y - 0.35:
			if rng.randf() > 0.15:
				var ln := rng.randf_range(1.7, 2.4)
				b.box(&"wood", Vector3(side * (S * 0.5 - 0.45), y, rng.randf_range(-0.25, 0.25)),
						Vector3(0.06, rng.randf_range(0.19, 0.24), ln), _oak(),
						Basis(Vector3.RIGHT, rng.randf_range(-0.03, 0.03)), 0.5)
			y += 0.26
	var x := -S * 0.5 + 0.35
	while x < S * 0.5 - 0.3:
		b.box(&"wood", Vector3(x, cap_y + 0.27, rng.randf_range(-0.1, 0.1)), Vector3(0.22, 0.05, rng.randf_range(2.0, 2.6)),
				_oak(), Basis(Vector3.UP, rng.randf_range(-0.03, 0.03)), 0.0)
		x += 0.26


## An old, leaning set: the cap is split and has dropped, a fresh pale prop is wedged under the break.
func _frame_old(b: Batch, S: float, h: float) -> void:
	var px := S * 0.5 - 0.3
	var cap_y := h - 0.55
	var post_top := cap_y - 0.2
	_post(b, -px, post_top, 0.16)
	_post(b, px, post_top, -0.1)
	# The cap in two halves: the right half has dropped at the split.
	b.beam(&"wood", Vector3(-S * 0.5 + 0.05, cap_y + 0.04, 0.0), Vector3(0.02, cap_y - 0.03, 0.0), 0.4, 0.5, _oak(), 0.1)
	b.beam(&"wood", Vector3(0.1, cap_y - 0.12, 0.0), Vector3(S * 0.5 - 0.05, cap_y - 0.26, 0.0), 0.4, 0.5, _oak(), 0.1)
	# Pale splinters at the break.
	for k in 4:
		var sx := 0.02 + k * 0.025
		b.box(&"wood", Vector3(sx, cap_y - 0.06 + rng.randf_range(-0.12, 0.12), rng.randf_range(-0.2, 0.2)),
				Vector3(0.05, rng.randf_range(0.12, 0.3), 0.04), _pale(), Basis(Vector3.BACK, rng.randf_range(-0.4, 0.4)), 0.0)
	_cap_straps(b, -S * 0.5 + 0.5, cap_y + 0.03)
	b.box(&"iron", Vector3(S * 0.5 - 0.5, cap_y - 0.25, 0.0), Vector3(0.09, 0.46, 0.55), _iron(),
			Basis(Vector3.BACK, 0.1), 0.0)
	b.beam(&"wood", Vector3(px - 0.2, cap_y - 1.5, 0.0), Vector3(px - 1.0, cap_y - 0.3, 0.0), 0.17, 0.2, _oak())
	# The prop: round, pale, wedged tight under the break, with a wedge at each end.
	b.pole(&"wood", Vector3(1.0, -0.02, 0.05), Vector3(0.42, cap_y - 0.3, 0.05), 0.11, 0.09, _pale(), 8, 0.2)
	_wedges(b, 0.45, cap_y - 0.32, -1.0)
	b.box(&"wood", Vector3(1.0, 0.07, 0.05), Vector3(0.32, 0.12, 0.2), _pale(), Basis(Vector3.BACK, -0.2), 0.0)
	b.box(&"wood", Vector3(0.78, 0.04, 0.05), Vector3(0.18, 0.07, 0.14), _pale(), Basis(Vector3.BACK, 0.3), 0.0)


## Half collapsed, kept to one side: the left post snapped, its half of the cap down on a heap of rubble.
func _frame_collapsed(b: Batch, S: float, h: float) -> void:
	var px := S * 0.5 - 0.3
	var cap_y := h - 0.55
	_post(b, px, cap_y - 0.2, -0.06)
	b.beam(&"wood", Vector3(px - 0.2, cap_y - 1.45, 0.0), Vector3(px - 1.0, cap_y - 0.3, 0.0), 0.17, 0.2, _oak())
	# Cap stub from the good post, its free end splintered and hanging.
	b.beam(&"wood", Vector3(S * 0.5 - 0.05, cap_y, 0.0), Vector3(0.55, cap_y - 0.3, 0.0), 0.4, 0.5, _oak(), 0.1)
	for k in 5:
		b.box(&"wood", Vector3(0.5 + rng.randf_range(-0.04, 0.06), cap_y - 0.3 + rng.randf_range(-0.2, 0.2), rng.randf_range(-0.22, 0.22)),
				Vector3(0.18, 0.05, 0.05), _pale(), Basis(Vector3.BACK, rng.randf_range(-0.7, 0.7)), 0.0)
	_cap_straps(b, S * 0.5 - 0.5, cap_y)
	# The snapped post stub, with a jagged pale top.
	b.beam(&"wood", Vector3(-px, -0.05, 0.0), Vector3(-px + 0.04, 0.95, 0.0), 0.4, 0.36, _oak(), 0.5)
	for k in 4:
		b.box(&"wood", Vector3(-px + rng.randf_range(-0.14, 0.14), 1.0 + rng.randf_range(0.0, 0.18), rng.randf_range(-0.12, 0.12)),
				Vector3(0.07, rng.randf_range(0.14, 0.3), 0.05), _pale(), Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5)), 0.0)
	# The fallen half of the cap, lying along the left wall on the heap.
	var w := -S * 0.5 + 0.55
	b.beam(&"wood", Vector3(w + 0.1, 0.12, -1.5), Vector3(w - 0.05, 0.85, 0.7), 0.4, 0.5, _oak(), 0.5)
	b.box(&"iron", Vector3(w + 0.0, 0.62, 0.15), Vector3(0.55, 0.46, 0.09), _iron(), Basis(Vector3.UP, -0.1), 0.0)
	b.beam(&"wood", Vector3(w + 0.55, 0.1, 0.6), Vector3(w + 0.35, 0.16, 2.0), 0.14, 0.2, _oak())
	# The heap it fell on.
	for k in 9:
		var sz := rng.randf_range(0.2, 0.5)
		b.rock(&"stone", Vector3(-S * 0.5 + rng.randf_range(0.35, 1.0), sz * 0.3, rng.randf_range(-1.6, 1.4)),
				Vector3(sz * 1.2, sz, sz), _stone())


# ---- Torch ---------------------------------------------------------------------------------------

## An iron wall bracket fixed to the inside face of a post, with a wrapped head and a flame.
## Returns where the light goes (set-local).
func _wall_torch(b: Batch, side: float, S: float, h: float) -> Vector3:
	var face := side * (S * 0.5 - 0.5)
	var y := 1.7
	var xh := face - side * 0.27
	b.box(&"iron", Vector3(face - side * 0.012, y, 0.0), Vector3(0.03, 0.26, 0.15), _iron(), Basis.IDENTITY, 0.0)
	b.pole(&"iron", Vector3(face, y, 0.0), Vector3(xh, y + 0.03, 0.0), 0.02, 0.02, _iron(), 6, 0.0)
	b.pole(&"iron", Vector3(xh, y - 0.08, 0.0), Vector3(xh, y + 0.24, 0.0), 0.02, 0.02, _iron(), 6, 0.0)
	b.pole(&"iron", Vector3(xh, y + 0.16, 0.0), Vector3(xh, y + 0.26, 0.0), 0.075, 0.065, _iron(), 8, 0.0)
	b.pole(&"rope", Vector3(xh, y + 0.2, 0.0), Vector3(xh, y + 0.52, 0.0), 0.052, 0.075, Color(0.3, 0.23, 0.15), 8, 0.0)
	for k in 3:
		b.pole(&"iron", Vector3(xh, y + 0.27 + 0.1 * k, 0.0), Vector3(xh, y + 0.285 + 0.1 * k, 0.0), 0.08, 0.08, _iron(), 8, 0.0)
	b.blob(&"flame", Vector3(xh, y + 0.66, 0.0), Vector3(0.07, 0.17, 0.07), Color.WHITE)
	return Vector3(xh, y + 0.62, 0.0)


func _torch_light(parent: Node3D, at: Vector3, energy := 3.6) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = Color(1.0, 0.74, 0.5)
	light.light_energy = energy
	light.omni_range = 7.0
	light.omni_attenuation = 2.6
	parent.add_child(light)
	var tw := light.create_tween().set_loops()
	tw.tween_property(light, "light_energy", energy * 1.2, rng.randf_range(0.1, 0.22))
	tw.tween_property(light, "light_energy", energy * 0.8, rng.randf_range(0.1, 0.22))


# ---- Floor ---------------------------------------------------------------------------------------

## A worn plank walk across a wet spot: boards on two sleepers, some cracked, some gone.
func _plank_walk(b: Batch, S: float) -> void:
	var z0 := rng.randf_range(-0.6, 0.6)
	var half := rng.randf_range(0.9, 1.3)
	for z in [z0 - half, z0 + half]:
		b.box(&"wood", Vector3(rng.randf_range(-0.1, 0.1), 0.0, z), Vector3(1.5, 0.2, 0.13), _oak() * 0.75, Basis.IDENTITY, 0.0)
	var n := 4
	for i in n:
		if rng.randf() < 0.18:
			continue
		var x := (i - (n - 1) * 0.5) * 0.3 + rng.randf_range(-0.03, 0.03)
		var ln := rng.randf_range(2.0, 2.6)
		var wet := _oak() * rng.randf_range(0.55, 0.75)
		wet.b *= 1.05
		b.box(&"wood", Vector3(x, 0.115, z0 + rng.randf_range(-0.2, 0.2)), Vector3(0.26, 0.05, ln), wet,
				Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)) * Basis(Vector3.BACK, rng.randf_range(-0.04, 0.04)), 0.0)


## Fallen rock along the walls, angular, never in the middle of the walking line.
func _rubble(b: Batch, S: float, count: int) -> void:
	for k in count:
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var sz := rng.randf_range(0.14, 0.4)
		b.rock(&"stone", Vector3(side * (S * 0.5 - rng.randf_range(0.5, 1.3)), sz * 0.28, rng.randf_range(-2.0, 2.0)),
				Vector3(sz * rng.randf_range(1.0, 1.5), sz, sz * rng.randf_range(0.9, 1.3)), _stone())
	for k in 3:
		var sz := rng.randf_range(0.05, 0.09)
		b.rock(&"stone", Vector3(rng.randf_range(-S * 0.4, S * 0.4), sz * 0.2, rng.randf_range(-2.0, 2.0)),
				Vector3(sz * 1.3, sz, sz), _stone())


# ---- The archer nook (x -35..-30.8, z 7.5..11.5, archer at (-32.8, 9.8)) -------------------------

## A cramped lookout: a sitting block, a cold lamp, a dropped quiver, a tally board. All visual, nothing solid;
## kept to the walls so the archer's spot and the way in stay clear.
func _build_nook() -> void:
	var b := Batch.new(rng)
	# The sitting block against the north wall (a squared stone block worn smooth on top).
	var seat := Vector3(-31.6, 0.0, 8.15)
	b.box(&"stone", seat + Vector3(0, 0.21, 0), Vector3(0.62, 0.42, 0.46), _stone() * 1.1, Basis(Vector3.UP, 0.2), 0.3)
	b.box(&"stone", seat + Vector3(0, 0.43, 0), Vector3(0.56, 0.03, 0.4), _stone() * 1.25, Basis(Vector3.UP, 0.2), 0.0)
	# The cold lamp on the block: iron cage, dark glass, no flame, no light.
	var lamp := seat + Vector3(0.05, 0.45, 0.0)
	b.box(&"iron", lamp + Vector3(0, 0.02, 0), Vector3(0.17, 0.03, 0.17), _iron(), Basis.IDENTITY, 0.0)
	b.box(&"iron", lamp + Vector3(0, 0.26, 0), Vector3(0.17, 0.03, 0.17), _iron(), Basis.IDENTITY, 0.0)
	b.box(&"iron", lamp + Vector3(0, 0.14, 0), Vector3(0.1, 0.2, 0.1), Color(0.07, 0.065, 0.06), Basis.IDENTITY, 0.0)
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			b.pole(&"iron", lamp + Vector3(cx * 0.08, 0.03, cz * 0.08), lamp + Vector3(cx * 0.08, 0.25, cz * 0.08), 0.01, 0.01, _iron(), 4, 0.0)
	b.pole(&"iron", lamp + Vector3(-0.07, 0.27, 0), lamp + Vector3(0.07, 0.27, 0), 0.012, 0.012, _iron(), 4, 0.0)
	# The dropped quiver: a leather tube on its side with a few arrows still in it.
	var qpos := Vector3(-33.7, 0.1, 8.7)
	var qdir := Vector3(0.8, 0.12, -0.55).normalized()
	b.pole(&"rope", qpos - qdir * 0.3, qpos + qdir * 0.3, 0.075, 0.085, Color(0.36, 0.27, 0.18), 8, 0.0)
	b.pole(&"iron", qpos + qdir * 0.27, qpos + qdir * 0.31, 0.09, 0.09, _iron(), 8, 0.0)
	for k in 3:
		var off := Vector3(0, rng.randf_range(-0.03, 0.03), rng.randf_range(-0.04, 0.04))
		var a0 := qpos - qdir * 0.25 + off
		var a1 := qpos - qdir * 0.62 + off + Vector3(0, 0.02 * k, 0.03 * (k - 1))
		b.pole(&"wood", a0, a1, 0.009, 0.009, _pale() * 0.9, 4, 0.0)
	# Two arrows that fell out, lying apart.
	b.pole(&"wood", Vector3(-33.1, 0.03, 8.25), Vector3(-33.7, 0.03, 8.0), 0.009, 0.009, _pale() * 0.9, 4, 0.0)
	b.pole(&"wood", Vector3(-32.85, 0.03, 8.6), Vector3(-33.2, 0.03, 8.95), 0.009, 0.009, _pale() * 0.9, 4, 0.0)
	# A tally board: a short plank leaned on the west wall, scratched with counted days.
	var bx := -34.62
	b.box(&"wood", Vector3(bx, 0.62, 9.55), Vector3(0.05, 1.2, 0.34), _oak() * 0.9, Basis(Vector3.BACK, -0.12), 0.4)
	for grp in 3:
		for k in 4:
			b.box(&"wood", Vector3(bx + 0.035, 0.55 + 0.22 * grp, 9.55 - 0.1 + 0.06 * k), Vector3(0.012, 0.12, 0.012),
					_pale() * 1.1, Basis(Vector3.BACK, -0.12), 0.0)
		b.box(&"wood", Vector3(bx + 0.035, 0.55 + 0.22 * grp, 9.55), Vector3(0.012, 0.012, 0.3), _pale() * 1.1,
				Basis(Vector3.BACK, -0.12), 0.0)
	# A few loose stones by the block.
	for k in 4:
		var sz := rng.randf_range(0.08, 0.2)
		b.rock(&"stone", Vector3(rng.randf_range(-34.6, -31.0), sz * 0.3, rng.randf_range(7.8, 8.6)),
				Vector3(sz * 1.3, sz, sz), _stone())
	var mi := MeshInstance3D.new()
	mi.name = "NookDressing"
	mi.mesh = b.to_mesh()
	g.add_child(mi)


## Pools of torchlight with dark stretches between: a new torch only where none is closer than 7.6 m.
func _torch_clear(p: Vector2) -> bool:
	for q in torch_points:
		if q.distance_to(p) < 7.6:
			return false
	torch_points.append(p)
	return true
