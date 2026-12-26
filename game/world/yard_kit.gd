class_name YardKit
extends CastleDressing
## Building blocks for a castle's open yards: shut houses, open sheds, wells, fences, barrels of shot, fires, and
## `_put`, which merges any model of the outpost library into the yard's meshes (one mesh per material and district,
## so hundreds of props cost few draws). The areas themselves are in levels/highcrown/highcrown_yards.gd.
## Built once, then loaded from BakeScene like the castle. Small pieces ("small" batches) stop being drawn far away.

const O := "res://assets/outpost/"
const OM := "res://assets/outpost/materials/"
const FIRE_COLOR := Color(1.0, 0.52, 0.22)
const SMALL_CELL := 36.0
const SMALL_RANGE := 105.0

static var _ymats := {}
var _small := false
var _models := {}


func scene_kind() -> String:
	return "castle_yards_%s" % name


func scene_key() -> String:
	if layout == null or terrain == null or not terrain.has_method(&"_cache_key"):
		return ""
	var tk: String = terrain.call(&"_cache_key")
	if tk == "":
		return ""
	return BakeCache.key(["res://game/world/yard_kit.gd", (get_script() as Script).resource_path, "res://game/world/castle_dressing.gd",
		"res://game/world/bake_scene.gd", "res://game/world/castle_works.gd", "res://game/world/oak_craft.gd", "res://game/world/chest_models.gd", "res://game/world/gullet_timbers.gd", "res://game/world/generated_tree.gd", layout.resource_path], [tk, name])


func _build() -> void:
	_rng.seed = 1207
	_body = StaticBody3D.new()
	_body.name = "Collision"
	add_child(_body)
	_areas()
	_commit()
	for c in get_children():
		var l := c as OmniLight3D
		if l:
			l.distance_fade_enabled = true
			l.distance_fade_begin = 38.0
			l.distance_fade_length = 12.0
			l.shadow_enabled = false


## The level's own script fills this in.
func _areas() -> void:
	pass


# ---- batches, materials, models ----------------------------------------------------

func _st(mat: Material, at: Vector3) -> SurfaceTool:
	var cell := SMALL_CELL if _small else DISTRICT
	var key := "%s%d_%d" % ["s_" if _small else "b_", floori(at.x / cell), floori(at.z / cell)]
	if not _batches.has(key):
		_batches[key] = {}
	var d: Dictionary = _batches[key]
	if not d.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		d[mat] = st
	return d[mat]


## A piece of the craftsman's kit (oak_craft.gd) standing at xf.
func _craft_at(what: String, builder: Callable, args: Array, xf: Transform3D, far := SMALL_RANGE) -> void:
	add_child(CRAFT.node(CRAFT.made(what, builder, args), xf, far))


func _commit() -> void:
	for key: String in _batches:
		var d: Dictionary = _batches[key]
		for mat: Material in d:
			var mi := MeshInstance3D.new()
			mi.name = "Yard_" + key
			mi.mesh = (d[mat] as SurfaceTool).commit()
			mi.material_override = mat
			if key.begins_with("s_"):
				mi.visibility_range_end = SMALL_RANGE
				mi.visibility_range_end_margin = 6.0
			add_child(mi)
	_batches.clear()


## An outpost material for code-built shapes: the same paint, laid on by position (triplanar), optionally tinted.
func _ym(n: String, tint := Color.WHITE) -> StandardMaterial3D:
	var k := n + tint.to_html()
	if not _ymats.has(k):
		var m: StandardMaterial3D = (load(OM + n + ".tres") as StandardMaterial3D).duplicate()
		m.resource_name = "yard_" + k
		m.uv1_triplanar = true
		if is_equal_approx(m.uv1_scale.x, m.uv1_scale.y):
			m.uv1_scale = Vector3.ONE * m.uv1_scale.x   # the same size on every side of a wall
		if n in ["linen", "linen_stripes", "limestone", "rubble"]:
			tint = tint.lerp(Color.WHITE, 0.7)   # these are weathered in the picture itself now
		m.albedo_color *= tint
		_ymats[k] = m
	return _ymats[k]


## A material of a single glow (coals, lit windows).
func _glow_mat(c: Color, e: float) -> StandardMaterial3D:
	var k := "glow%s%.2f" % [c.to_html(), e]
	if not _ymats.has(k):
		var m := StandardMaterial3D.new()
		m.resource_name = "yard_" + k
		m.albedo_color = c * 0.6
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = e
		_ymats[k] = m
	return _ymats[k]


func _at(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, _h(x, z) + up, z)


func _model(asset: String) -> Array:
	if _models.has(asset):
		return _models[asset]
	var path := ""
	for f in DirAccess.get_files_at(O + asset.get_slice("/", 0)):
		f = f.trim_suffix(".remap")
		if f.begins_with(asset.get_slice("/", 1) + "_") and f.ends_with(".scn"):
			path = O + asset.get_slice("/", 0) + "/" + f
	var faces: Array = []
	var shapes: Array = []
	if path == "":
		push_error("YardKit: no model " + asset)
	else:
		var n: Node3D = (load(path) as PackedScene).instantiate()
		for c in n.find_children("*", "", true, false):
			var xf := Transform3D()
			var p: Node = c
			while p != n:
				if p is Node3D:
					xf = (p as Node3D).transform * xf
				p = p.get_parent()
			if c is MeshInstance3D:
				var mi := c as MeshInstance3D
				for s in mi.mesh.get_surface_count():
					faces.append([mi.mesh, s, mi.get_active_material(s), xf])
			elif c is CollisionShape3D:
				shapes.append([(c as CollisionShape3D).shape, xf])
		n.free()
	_models[asset] = [path, faces, shapes]
	return _models[asset]


## An outpost model, merged into the yard: "carpenter/CR02". `up` lifts it off the ground.
func _put(asset: String, x: float, z: float, yaw := 0.0, up := 0.0, s := 1.0, solid := true) -> void:
	_put3(asset, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * s), _at(x, z, up)), solid)


func _put3(asset: String, xf: Transform3D, solid := true) -> void:
	var m := _model(asset)
	var was := _small
	_small = true
	for f: Array in m[1]:
		_st(f[2], xf.origin).append_from(f[0], f[1], xf * (f[3] as Transform3D))
	_small = was
	if solid:
		for sh: Array in m[2]:
			var cs := CollisionShape3D.new()
			var t: Transform3D = xf * (sh[1] as Transform3D)
			var k := t.basis.get_scale().x
			cs.shape = sh[0] if is_equal_approx(k, 1.0) else _scaled(sh[0], k)
			cs.transform = t.orthonormalized()
			_body.add_child(cs)


func _scaled(sh: Shape3D, k: float) -> Shape3D:
	var r: Shape3D = sh.duplicate()
	if r is BoxShape3D:
		(r as BoxShape3D).size *= k
	elif r is CylinderShape3D:
		(r as CylinderShape3D).radius *= k
		(r as CylinderShape3D).height *= k
	return r


## A model that has flames, lights or decals: kept as its own scene.
func _scene(path: String, x: float, z: float, yaw := 0.0, up := 0.0) -> void:
	var n: Node3D = (load(path) as PackedScene).instantiate()
	n.position = _at(x, z, up)
	n.rotation.y = deg_to_rad(yaw)
	add_child(n)


## Boxes placed relative to a spot and a yaw (degrees).
func _b(mat: Material, at: Vector3, yaw: float, off: Vector3, size: Vector3, solid := false, pitch := 0.0, roll := 0.0) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	_box(mat, Transform3D(b * Basis(Vector3.RIGHT, deg_to_rad(pitch)) * Basis(Vector3.BACK, deg_to_rad(roll)), at + b * off), size, solid)


## A beam from a to b.
func _beam(mat: Material, a: Vector3, b: Vector3, w: float, solid := false) -> void:
	var d := b - a
	var y := d.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	_box(mat, Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5), Vector3(w, d.length(), w), solid)


func _fire_light(at: Vector3, energy: float, reach: float) -> void:
	_light(at, FIRE_COLOR, energy, reach)


# ---- buildings ---------------------------------------------------------------------

## Two roof slabs with a real thickness over a rect, the ridge along the longer side (or `along_x`).
func _pitched(mat: Material, r: Rect2, eave: float, rise: float, over: float, thick: float, along_x: bool, solid := true) -> void:
	var b := Basis() if along_x else Basis(Vector3.UP, -PI * 0.5)
	var ln := (r.size.x if along_x else r.size.y) + over * 2.0
	var half := (r.size.y if along_x else r.size.x) * 0.5
	var c := Vector3(r.get_center().x, eave + rise, r.get_center().y)
	var a := atan2(rise, half)
	var sl := half / cos(a) + over
	for s: float in [-1.0, 1.0]:
		var sb := b * Basis(Vector3.RIGHT, s * a)
		_box(mat, Transform3D(sb, c + sb * Vector3(0, thick * 0.5 - 0.02, s * sl * 0.5)), Vector3(ln, thick, sl), solid)
	_box(mat, Transform3D(b, c + Vector3.UP * thick * 0.75), Vector3(ln + 0.1, thick * 0.9, thick * 1.5), false)


## A shut building over `r`: rubble foot, walls ("stone" or timber and daub), steep roof, a door on `side` ("n s e w"),
## lit windows, chimneys. Options: stone, roof (material), door (offset along the side; NAN = none), win (offsets),
## dark (offsets of shuttered windows), chim (fractions along the ridge), back (windows on the far side too).
func _house(r: Rect2, side: String, h: float, o := {}) -> float:
	var c := r.get_center()
	var g := INF
	for p: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		g = minf(g, _h(p.x, p.y))
	var stone: bool = o.get("stone", false)
	var wall := STONE if stone else _ym("daub", Color(0.74, 0.7, 0.64))
	var oak := _ym("oak_stained")
	var along_x := r.size.x >= r.size.y
	var b := Basis() if along_x else Basis(Vector3.UP, -PI * 0.5)
	var ln := r.size.x if along_x else r.size.y
	var wd := r.size.y if along_x else r.size.x
	var rise := wd * float(o.get("pitch", 0.52))
	var at := Vector3(c.x, g, c.y)
	_box(_ym("rubble", Color(0.72, 0.72, 0.7)), Transform3D(b, at + Vector3.UP * 0.25), Vector3(ln + 0.24, 1.5, wd + 0.24), false)
	_box(wall, Transform3D(b, at + Vector3.UP * h * 0.5), Vector3(ln, h, wd), true)
	var st := _st(wall, at)
	for s: float in [-1.0, 1.0]:   # gable ends
		var x := s * ln * 0.5
		_tri(st, at + b * Vector3(x, h, s * wd * 0.5), at + b * Vector3(x, h, -s * wd * 0.5), at + b * Vector3(x, h + rise, 0))
	if not stone:
		var n := maxi(2, roundi(ln / 2.3))
		for k in n + 1:
			for s: float in [-1.0, 1.0]:
				_box(oak, Transform3D(b, at + b * Vector3(lerpf(-ln, ln, float(k) / n) * 0.5, (h + 1.0) * 0.5, s * wd * 0.5)), Vector3(0.24, h - 1.0, 0.16), false)
		for s: float in [-1.0, 1.0]:
			_box(oak, Transform3D(b, at + b * Vector3(0, 1.05, s * wd * 0.5)), Vector3(ln + 0.14, 0.22, 0.2), false)
			_box(oak, Transform3D(b, at + b * Vector3(0, h - 0.12, s * wd * 0.5)), Vector3(ln + 0.14, 0.26, 0.22), false)
			_box(oak, Transform3D(b, at + b * Vector3(s * ln * 0.5, h - 0.12, 0)), Vector3(0.2, 0.26, wd), false)
			_beam(oak, at + b * Vector3(s * (ln * 0.5 + 0.02), 1.1, 0), at + b * Vector3(s * (ln * 0.5 + 0.02), h + rise * 0.9, 0), 0.2)
			for t: float in [-1.0, 1.0]:   # corner braces, and the gable's collar
				_beam(oak, at + b * Vector3(s * (ln * 0.5 - 0.1), 1.1, t * (wd * 0.5 + 0.03)), at + b * Vector3(s * (ln * 0.5 - 1.7), h - 0.2, t * (wd * 0.5 + 0.03)), 0.16)
				_beam(oak, at + b * Vector3(s * (ln * 0.5 + 0.03), h, t * wd * 0.28), at + b * Vector3(s * (ln * 0.5 + 0.03), h + rise * 0.72, 0), 0.15)
	_pitched(o.get("roof", _ym("thatch", Color(0.62, 0.58, 0.5))), r, at.y + h, rise, float(o.get("over", 0.55)), float(o.get("thick", 0.34)), along_x)
	var nn: Vector2 = {"n": Vector2(0, -1), "s": Vector2(0, 1), "e": Vector2(1, 0), "w": Vector2(-1, 0)}[side]
	var face := Vector3(c.x + nn.x * r.size.x * 0.5, g, c.y + nn.y * r.size.y * 0.5)
	var yaw := rad_to_deg(atan2(nn.x, nn.y))
	var door: float = o.get("door", 0.0)
	if not is_nan(door):
		_put3("cottages/CO03", Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), face + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(door, 0, 0.1)))
	for w: float in o.get("win", []):
		_window(face, yaw, w, true)
	for w: float in o.get("dark", []):
		_window(face, yaw, w, false)
	for f: float in o.get("chim", []):
		var cp := at + b * Vector3(lerpf(-ln, ln, f) * 0.5, 0, 0)
		_stack(cp + Vector3.UP * (h + rise * 0.4), rise * 0.6 + 1.7, 0.62)
	return g


## A chimney stack: `w` half its width; smoke rises from the top (stage 5).
func _stack(foot: Vector3, h: float, w: float, smoke := 1.0) -> void:
	_box(STONE, Transform3D(Basis(), foot + Vector3.UP * h * 0.5), Vector3(w * 2.0, h, w * 2.0), true)
	_box(DARK_STONE, Transform3D(Basis(), foot + Vector3.UP * (h - 0.35)), Vector3(w * 2.0 + 0.24, 0.2, w * 2.0 + 0.24), false)
	_box(_ym("goods_coal"), Transform3D(Basis(), foot + Vector3.UP * (h + 0.02)), Vector3(w * 1.3, 0.08, w * 1.3), false)
	if smoke > 0.0:
		_smoke_at(foot + Vector3.UP * h, smoke)


func _window(face: Vector3, yaw: float, off: float, lit: bool, up := 2.05) -> void:
	var oak := _ym("oak_stained")
	var pane: Material = _glow_mat(Color(1.0, 0.5, 0.2), 0.75) if lit else _ym("oak_weathered")
	_b(pane, face, yaw, Vector3(off, up, 0.03), Vector3(0.8, 0.9, 0.1))
	for s: float in [-1.0, 1.0]:
		_b(oak, face, yaw, Vector3(off + s * 0.46, up, 0.06), Vector3(0.14, 1.12, 0.18))
		_b(oak, face, yaw, Vector3(off, up + s * 0.5, 0.06), Vector3(1.06, 0.14, 0.2))
		if lit:
			_b(_ym("oak_weathered"), face, yaw, Vector3(off + s * 0.86, up, 0.12), Vector3(0.62, 0.95, 0.06))
	_b(oak, face, yaw, Vector3(off, up, 0.09), Vector3(0.06, 0.9, 0.05))
	_b(oak, face, yaw, Vector3(off, up, 0.09), Vector3(0.8, 0.06, 0.05))


## An open shed: posts, braces, plates and a roof over `r`. `back`: the sides closed with boards ("n", "sw"...).
func _shed(r: Rect2, h: float, roof: Material, back := "", mids := 1) -> float:
	var c := r.get_center()
	var g := _h(c.x, c.y)
	var oak := _ym("oak_weathered")
	var along_x := r.size.x >= r.size.y
	var b := Basis() if along_x else Basis(Vector3.UP, -PI * 0.5)
	var ln := (r.size.x if along_x else r.size.y) - 0.3
	var wd := (r.size.y if along_x else r.size.x) - 0.3
	var at := Vector3(c.x, g, c.y)
	for s: float in [-1.0, 1.0]:
		for k in mids + 2:
			var x := lerpf(-ln, ln, float(k) / (mids + 1)) * 0.5
			_box(oak, Transform3D(b, at + b * Vector3(x, h * 0.5 - 0.2, s * wd * 0.5)), Vector3(0.28, h + 0.4, 0.28), true)
			_box(STONE, Transform3D(b, at + b * Vector3(x, 0.1, s * wd * 0.5)), Vector3(0.5, 0.35, 0.5), false)
			for t: float in [-1.0, 1.0]:
				if absf(x + t * 0.8) < ln * 0.5:
					_beam(oak, at + b * Vector3(x, h - 0.95, s * wd * 0.5), at + b * Vector3(x + t * 0.8, h - 0.1, s * wd * 0.5), 0.13)
		_box(oak, Transform3D(b, at + b * Vector3(0, h, s * wd * 0.5)), Vector3(ln + 0.5, 0.26, 0.24), false)
	for k in mids + 2:
		_box(oak, Transform3D(b, at + b * Vector3(lerpf(-ln, ln, float(k) / (mids + 1)) * 0.5, h + 0.02, 0)), Vector3(0.22, 0.24, wd), false)
	var rise := wd * 0.42
	_pitched(roof, r, g + h + 0.1, rise, 0.45, 0.2, along_x)
	for side in back:
		var n: Vector2 = {"n": Vector2(0, -1), "s": Vector2(0, 1), "e": Vector2(1, 0), "w": Vector2(-1, 0)}[side]
		var horiz := n.x == 0.0
		var bh := minf(1.2, h * 0.84)   # chest high: whoever chases you can see over it and come round
		_box(_ym("oak_weathered", Color(0.8, 0.78, 0.75)), Transform3D(Basis(), at + Vector3(n.x * (r.size.x * 0.5 - 0.15), bh * 0.5, n.y * (r.size.y * 0.5 - 0.15))),
			Vector3(r.size.x - 0.3, bh, 0.1) if horiz else Vector3(0.1, bh, r.size.y - 0.3), true)
	return g


# ---- yard pieces -------------------------------------------------------------------

## A well: a ring of stones, dark water, a windlass under a little roof, buckets.
func _well(x: float, z: float) -> void:
	var g := _h(x, z)
	for k in 12:
		var a := TAU * k / 12.0
		for r in 2:
			var aa := a + r * TAU / 24.0
			_box(STONE if (k + r) % 3 else DARK_STONE, Transform3D(Basis(Vector3.UP, -aa), Vector3(x + cos(aa) * 1.12, g + 0.12 + r * 0.46, z + sin(aa) * 1.12)), Vector3(0.44, 0.48, 0.68), false)
	_cylinder(_ym("goods_dark"), Vector3(x, g - 0.2, z), 1.0, 0.72, 12, false)
	_collision_cylinder(Vector3(x, g - 0.2, z), 1.34, 1.0)
	var oak := _ym("oak_stained")
	for s: float in [-1.0, 1.0]:
		_box(oak, Transform3D(Basis(), Vector3(x + s * 1.3, g + 1.35, z)), Vector3(0.22, 2.8, 0.22), true)
		_beam(oak, Vector3(x + s * 1.3, g + 2.0, z), Vector3(x + s * 0.7, g + 2.65, z), 0.12)
	_tube(oak, Vector3(x - 1.5, g + 1.75, z), Vector3(x + 1.75, g + 1.75, z), 0.13, 8)
	_tube(_ym("rope"), Vector3(x - 0.45, g + 1.75, z), Vector3(x + 0.45, g + 1.75, z), 0.19, 8)
	_tube(_ym("rope"), Vector3(x, g + 1.7, z), Vector3(x, g + 0.95, z), 0.025, 5)
	_put3("blacksmith/BS15", Transform3D(Basis(), Vector3(x, g + 0.68, z)), false)
	_beam(IRON, Vector3(x + 1.75, g + 1.75, z), Vector3(x + 1.75, g + 1.35, z), 0.05)
	_beam(IRON, Vector3(x + 1.75, g + 1.38, z), Vector3(x + 2.05, g + 1.38, z), 0.05)
	_pitched(_ym("shingles", Color(0.75, 0.75, 0.75)), Rect2(x - 1.45, z - 0.95, 2.9, 1.9), g + 2.75, 0.85, 0.25, 0.12, true)
	_put("blacksmith/BS15", x + 1.7, z + 1.1, 40.0)


## A low hurdle fence (woven wands between stakes) along a line, about knee to hip high.
func _hurdles(a: Vector2, b: Vector2, h := 0.95) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 2.0))
	var yaw := -rad_to_deg((b - a).angle())
	var w := a.distance_to(b) / n
	var stake := _ym("oak_weathered")
	for k in n:
		var p := a.lerp(b, (k + 0.5) / n)
		var at := _at(p.x, p.y)
		_b(_ym("wicker", Color(0.62, 0.58, 0.5)), at, yaw, Vector3(0, h * 0.45, 0), Vector3(w - 0.06, h * 0.86, 0.09), true)
		_b(_ym("goods_twigs"), at, yaw, Vector3(0, h * 0.88, 0), Vector3(w, 0.07, 0.14))
		for e in 2:
			_b(stake, at, yaw, Vector3((e - 0.5) * (w - 0.1), h * 0.5, 0), Vector3(0.1, h + 0.25, 0.1))


## Post and rail, three split rails high.
func _rails(a: Vector2, b: Vector2, h := 1.35) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 2.6))
	var oak := _ym("oak_weathered")
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		_box(oak, Transform3D(Basis(Vector3.UP, k * 0.7), _at(p.x, p.y, h * 0.5)), Vector3(0.18, h + 0.3, 0.18), false)
		if k < n:
			var q := a.lerp(b, float(k + 1) / n)
			for l in 3:
				_beam(oak, _at(p.x, p.y, h * (0.3 + 0.3 * l) + _rng.randf_range(-0.04, 0.04)), _at(q.x, q.y, h * (0.3 + 0.3 * l) + _rng.randf_range(-0.04, 0.04)), 0.1)
	var m := a.lerp(b, 0.5)
	_collision_box(Transform3D(Basis(Vector3.UP, -(b - a).angle()), _at(m.x, m.y, h * 0.5)), Vector3(a.distance_to(b) + 0.16, h, 0.2))


## Hurdles round a rect with gaps: gaps = [[side, from, to] in metres along x (n, s) or z (e, w)].
func _pen(r: Rect2, gaps: Array, h := 0.95, rails := false) -> void:
	for side: String in ["n", "s", "w", "e"]:
		var horiz := side in ["n", "s"]
		var lo := r.position.x if horiz else r.position.y
		var hi := r.end.x if horiz else r.end.y
		var fixed: float = {"n": r.position.y, "s": r.end.y, "w": r.position.x, "e": r.end.x}[side]
		var cuts := [lo]
		for g: Array in gaps:
			if g[0] == side:
				cuts.append(g[1])
				cuts.append(g[2])
		cuts.append(hi)
		for k in range(0, cuts.size(), 2):
			if cuts[k + 1] - cuts[k] > 0.3:
				var a := Vector2(cuts[k], fixed) if horiz else Vector2(fixed, cuts[k])
				var b := Vector2(cuts[k + 1], fixed) if horiz else Vector2(fixed, cuts[k + 1])
				if rails:
					_rails(a, b, h)
				else:
					_hurdles(a, b, h)


## A raised bed of plants along x.
func _plant_row(x0: float, x1: float, z: float, plant: String, size: float, step: float, ragged := 0.3) -> void:
	var c := (x0 + x1) * 0.5
	_box(_ym("goods_mud"), Transform3D(Basis(), _at(c, z, 0.02)), Vector3(x1 - x0, 0.3, 1.15), false)
	var x := x0 + step * 0.5
	while x < x1:
		if _rng.randf() > ragged * 0.5:
			var s := size * _rng.randf_range(0.7, 1.15)
			var zz := z + _rng.randf_range(-0.25, 0.25)
			if plant == "goods_leek":
				for k in 3:
					_beam(_ym(plant, Color(0.55, 0.58, 0.5)), _at(x, zz, 0.15), _at(x + _rng.randf_range(-0.2, 0.2), zz + _rng.randf_range(-0.2, 0.2), 0.15 + s * 1.9), 0.06)
			else:
				_ellipsoid(_ym(plant, Color(0.55, 0.55, 0.45)), _at(x, zz, 0.15 + s * 0.45), Vector3(s, s * 0.8, s), 7, 5)
		x += step


## Round stone shot in a pyramid, `n` balls along the base.
func _shot(x: float, z: float, n := 4, r := 0.26) -> void:
	var g := _h(x, z)
	for l in mini(n, 3):
		for i in n - l:
			for j in 3 - l:
				_ellipsoid(_ym("rubble", Color(0.7, 0.7, 0.68)), Vector3(x + (i + l * 0.5 - (n - 1) * 0.5) * r * 2.0, g + r + l * r * 1.5, z + (j + l * 0.5 - 1.0) * r * 2.0), Vector3.ONE * r, 7, 4)
	_collision_box(Transform3D(Basis(), Vector3(x, g + r * 2.0, z)), Vector3(n * r * 2.0, r * 4.0, r * 6.0))


## A bundle of great ballista bolts lying on two blocks.
func _bolts(x: float, z: float, yaw := 0.0) -> void:
	var at := _at(x, z)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	for s: float in [-0.7, 0.7]:
		_b(_ym("oak_weathered"), at, yaw, Vector3(s, 0.1, 0), Vector3(0.2, 0.2, 1.1))
	for l in 2:
		for k in 4 - l:
			var o := Vector3(0, 0.28 + l * 0.17, (k - (3 - l) * 0.5) * 0.24)
			_tube(_ym("oak_weathered"), at + b * (o + Vector3(-1.1, 0, 0)), at + b * (o + Vector3(1.0, 0, 0)), 0.055, 6)
			_frustum(IRON, at + b * (o + Vector3(1.0, 0, 0)), 0.09, 0.0, 0.32, 5, b * Basis(Vector3.BACK, -PI * 0.5))
			_b(RED, at, yaw, o + Vector3(-0.95, 0, 0), Vector3(0.3, 0.2, 0.02))
	_collision_box(Transform3D(b, at + Vector3.UP * 0.3), Vector3(2.4, 0.6, 1.0))


## A tall timber hoist: a post, a jib with a hook and rope, a treadle drum.
func _crane(x: float, z: float, yaw: float, h: float, reach: float, load_up := 1.2) -> void:
	var at := _at(x, z)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var oak := _ym("oak_stained")
	_b(oak, at, yaw, Vector3(0, h * 0.5, 0), Vector3(0.36, h, 0.36), true)
	for k in 4:
		var d := Vector3(cos(k * PI * 0.5), 0, sin(k * PI * 0.5))
		_beam(oak, at + b * (d * 1.1 + Vector3.UP * 0.1), at + Vector3.UP * 1.5, 0.18)
	_beam(oak, at + b * Vector3(-0.9, h - 0.3, 0), at + b * Vector3(reach, h + 0.4, 0), 0.26)
	_beam(oak, at + b * Vector3(0, h * 0.62, 0), at + b * Vector3(reach * 0.6, h + 0.05, 0), 0.18)
	_tube(_ym("rope"), at + b * Vector3(reach, h + 0.4, 0), at + b * Vector3(reach, load_up, 0), 0.035, 5)
	_tube(_ym("rope"), at + b * Vector3(reach, h + 0.45, 0), at + b * Vector3(0, 1.3, 0.35), 0.03, 5)
	_tube(oak, at + b * Vector3(-0.1, 1.25, 0.25), at + b * Vector3(-0.1, 1.25, 0.95), 0.24, 8)


## Pieces with fire in them: a bed of glowing coals with little flames.
func _coals(at: Vector3, w: float, d: float) -> void:
	_box(_ym("goods_coal"), Transform3D(Basis(), at), Vector3(w, 0.12, d), false)
	for k in 7:
		var p := Vector3(_rng.randf_range(-0.38, 0.38) * w, 0.07, _rng.randf_range(-0.38, 0.38) * d)
		_box(_glow_mat(Color(1.0, 0.32, 0.08), 2.2), Transform3D(Basis(Vector3.UP, k * 0.9), at + p), Vector3(0.17, 0.09, 0.13), false)


## A soft column of smoke (`s` its size).
func _smoke_at(at: Vector3, s: float) -> void:
	add_child(smoke(at, s))


## A cloud of flies over something foul: dark specks, only drawn from close by.
func _flies(at: Vector3, r: float, n: int) -> void:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = r
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.9
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 2.5
	pm.turbulence_noise_scale = 1.5
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.022, 0.016)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.02, 0.02)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.draw_pass_1 = q
	p.amount = n
	p.lifetime = 2.5
	p.preprocess = 2.5
	p.visibility_aabb = AABB(Vector3(-r - 2, -1, -r - 2), Vector3(r * 2 + 4, 4, r * 2 + 4))
	p.visibility_range_end = 22.0
	p.position = at
	add_child(p)


static func smoke(at: Vector3, s: float) -> GPUParticles3D:
	var parts := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.25, 1, 0)
	pm.spread = 9.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.5
	pm.gravity = Vector3(0.12, 0.06, 0)
	pm.scale_min = 1.1 * s
	pm.scale_max = 2.0 * s
	var cv := CurveTexture.new()
	var c := Curve.new()
	c.max_value = 3.0
	c.add_point(Vector2(0, 0.45))
	c.add_point(Vector2(1, 2.6))
	cv.curve = c
	pm.scale_curve = cv
	var ramp := GradientTexture1D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.add_point(0.12, Color(1, 1, 1, 0.9))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
	ramp.gradient = g
	pm.color_ramp = ramp
	parts.process_material = pm
	var quad := QuadMesh.new()
	quad.material = CastleWorks.soft_smoke()
	parts.draw_pass_1 = quad
	parts.amount = 14
	parts.lifetime = 9.0
	parts.preprocess = 9.0
	parts.visibility_aabb = AABB(Vector3(-6, -2, -6), Vector3(22, 26, 12))
	parts.visibility_range_end = 120.0
	parts.position = at
	return parts
