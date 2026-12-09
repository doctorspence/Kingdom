extends RefCounted
## Shared pieces for the Tithelands overhaul round 2 architecture work (r2_cottages.gd, r2_walls.gd):
## materials (the building kit's own painted ones, plus a moss and a dirt one), a plank/bar helper that
## orients a box between two points, and the hanging-cloth builder (one surface, drawn by cloth_wind.gdshader).
## Everything is plain meshes: no physics, no collision, nothing here is solid.

const Kit := preload("res://assets/hideout/Materials/kit.gd")
const MATS := "res://assets/buildings/materials/"
const CLOTH_SHADER := preload("res://levels/tithelands/overhaul/r2_arch/cloth_wind.gdshader")

static var _cache := {}


static func building_mat(nm: String) -> Material:
	var key := "b_" + nm
	if not _cache.has(key):
		_cache[key] = load(MATS + nm + ".tres")
	return _cache[key]


## Moss: the painted moss texture, a little brighter and yellower than the grass so it reads on grey wood and stone.
static func moss() -> StandardMaterial3D:
	if _cache.has("moss"):
		return _cache["moss"]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures_painted/moss/color.png")
	m.albedo_color = Color(0.5, 0.64, 0.34)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures_painted/moss/normal.png")
	m.normal_scale = 1.2
	m.roughness = 1.0
	m.uv1_scale = Vector3(0.7, 0.7, 0.7)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache["moss"] = m
	return m


static func leaf() -> StandardMaterial3D:
	if _cache.has("leaf"):
		return _cache["leaf"]
	var m := moss().duplicate() as StandardMaterial3D
	m.albedo_color = Color(0.26, 0.36, 0.18)
	_cache["leaf"] = m
	return m


## Ivy: leaf clumps, lighter and more saturated than the bush leaf so they read on dark daub in dim light.
static func ivy() -> StandardMaterial3D:
	if _cache.has("ivy"):
		return _cache["ivy"]
	var m := moss().duplicate() as StandardMaterial3D
	m.albedo_color = Color(0.5, 0.64, 0.26)
	_cache["ivy"] = m
	return m


## Moss on thatch: duller and darker than the foundation moss (it sits in a mat of old straw, not on bright stone).
static func roof_moss() -> StandardMaterial3D:
	if _cache.has("roof_moss"):
		return _cache["roof_moss"]
	var m := moss().duplicate() as StandardMaterial3D
	m.albedo_color = Color(0.3, 0.4, 0.2)
	m.uv1_scale = Vector3(1.6, 1.6, 1.6)
	_cache["roof_moss"] = m
	return m


## Fresh straw for roof patches: the thatch material pushed lighter so the repair reads against old grey thatch.
static func fresh_thatch() -> Material:
	if _cache.has("fresh_thatch"):
		return _cache["fresh_thatch"]
	var m: Material = building_mat("thatch").duplicate()
	if m is BaseMaterial3D:
		(m as BaseMaterial3D).albedo_color = Color(1.0, 0.88, 0.6)
	_cache["fresh_thatch"] = m
	return m


static func cloth(tint_name := "") -> ShaderMaterial:
	if _cache.has("cloth"):
		return _cache["cloth"]
	var m := ShaderMaterial.new()
	m.shader = CLOTH_SHADER
	m.set_shader_parameter("weave", load("res://assets/textures_painted/plaster/color.png"))
	_cache["cloth"] = m
	return m


## A box from a to b (long axis z), w wide in `side` direction, h thick. The plank / pole / bar of everything here.
static func bar(mb: Kit.MB, m: Material, a: Vector3, b: Vector3, w: float, h: float, side := Vector3.UP, jit := 0.006) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.001:
		return
	var z := d / len
	var s := side - z * side.dot(z)
	if s.length() < 0.05:
		s = Vector3.RIGHT - z * Vector3.RIGHT.dot(z)
	var x := s.normalized()
	var y := z.cross(x)
	mb.box(m, (a + b) * 0.5, Vector3(w, h, len), Basis(x, y, z), jit)


## A round pole from a to b.
static func pole(mb: Kit.MB, m: Material, a: Vector3, b: Vector3, r0: float, r1 := -1.0, sides := 6) -> void:
	mb.cyl(m, a, b, r0, r0 if r1 < 0.0 else r1, sides, 0.05, true)


## A sloped board roof: boards run from the inner edge to the outer edge, side by side from the left to the right
## edge. p_il / p_ir = inner left / right corner, p_ol / p_or = outer corners (any four points; they need not be flat).
static func board_roof(mb: Kit.MB, m: Material, p_il: Vector3, p_ir: Vector3, p_ol: Vector3, p_or: Vector3, board := 0.24, thick := 0.05) -> void:
	var n := maxi(2, int(round(p_il.distance_to(p_ir) / board)))
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var tm := (t0 + t1) * 0.5
		var a := p_il.lerp(p_ir, tm)
		var b := p_ol.lerp(p_or, tm)
		var side := (p_ir - p_il).normalized()
		var wob := mb.rng.randf_range(-0.012, 0.012)
		bar(mb, m, a + Vector3(0, wob, 0), b + Vector3(0, wob, 0), (p_il.distance_to(p_ir) / n) - 0.012, thick, side, 0.006)


## A faceted dome (moss clump, soil heap, leaf clump): base ring at `at`, rising by radii.y. Own triangles, so no
## degenerate pole triangles (Kit.MB.blob's smooth normals warn about those). `full` adds an underside ring for hanging bushes.
static func dome(mb: Kit.MB, m: Material, at: Vector3, radii: Vector3, yaw := 0.0, segs := 7, full := false) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var base: Array[Vector3] = []
	var mid: Array[Vector3] = []
	var low: Array[Vector3] = []
	for k in segs:
		var a := TAU * k / segs
		var rr := mb.rng.randf_range(0.82, 1.15)
		base.append(at + bs * Vector3(cos(a) * radii.x * rr, 0.0, sin(a) * radii.z * rr))
		mid.append(at + bs * Vector3(cos(a + 0.25) * radii.x * 0.72 * rr, radii.y * 0.72, sin(a + 0.25) * radii.z * 0.72 * rr))
		low.append(at + bs * Vector3(cos(a + 0.25) * radii.x * 0.6 * rr, -radii.y * 0.7, sin(a + 0.25) * radii.z * 0.6 * rr))
	var top := at + bs * Vector3(0, radii.y, 0)
	var bot := at + bs * Vector3(0, -radii.y * 0.9, 0)
	var cen := at + Vector3(0, radii.y * 0.2, 0)
	var uvs := Vector2(at.x + at.z, at.y)
	for k in segs:
		var k2 := (k + 1) % segs
		var o1 := (base[k] + mid[k] + base[k2] + mid[k2]) * 0.25 - cen
		mb.tri(m, base[k], mid[k], mid[k2], o1, Vector2(0, 0), Vector2(0, 0.4), Vector2(0.4, 0.4))
		mb.tri(m, base[k], mid[k2], base[k2], o1, Vector2(0, 0), Vector2(0.4, 0.4), Vector2(0.4, 0))
		mb.tri(m, mid[k], top, mid[k2], (mid[k] + mid[k2] + top) / 3.0 - cen, Vector2(0, 0.4), Vector2(0.2, 0.8), Vector2(0.4, 0.4))
		if full:
			mb.tri(m, base[k], low[k2], low[k], (base[k] + low[k] + base[k2] + low[k2]) * 0.25 - cen, Vector2(0, 0), Vector2(0.4, -0.4), Vector2(0, -0.4))
			mb.tri(m, base[k], base[k2], low[k2], (base[k] + low[k] + base[k2] + low[k2]) * 0.25 - cen, Vector2(0, 0), Vector2(0.4, 0), Vector2(0.4, -0.4))
			mb.tri(m, low[k], low[k2], bot, (low[k] + low[k2] + bot) / 3.0 - cen, Vector2(0, -0.4), Vector2(0.4, -0.4), Vector2(0.2, -0.8))


static func lump(mb: Kit.MB, m: Material, at: Vector3, radii: Vector3, seed_: int, yaw := 0.0) -> void:
	dome(mb, m, at, radii, yaw, 6)


# ---- hanging cloth -------------------------------------------------------------------------------

## Adds one piece of cloth to a surface builder: it hangs from the segment `top_a` -> `top_b` (the line it is tied to),
## `drop` metres down (along `down`, normally straight down), nu x nv quads, with a little gather along the top.
## tear 0..1 makes the hem ragged in the shader, `sag` pulls the middle of the top line down a little.
static func add_cloth(st: SurfaceTool, top_a: Vector3, top_b: Vector3, drop: float, color: Color, tear := 0.0, sag := 0.04, down := Vector3.DOWN, nu := 6, nv := 7, out := Vector3.ZERO) -> void:
	var across := top_b - top_a
	var col := Color(color.r, color.g, color.b, tear)
	var verts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	for j in nv + 1:
		var fv := float(j) / nv
		for i in nu + 1:
			var fu := float(i) / nu
			var p := top_a.lerp(top_b, fu) + down * (drop * fv)
			# gather: the cloth is a little narrower toward the hem and ripples by hand
			p.y += -sag * sin(fu * PI) * (1.0 - fv)
			verts.append(p)
			uvs.append(Vector2(fu, fv))
	var normal_hint := out
	if normal_hint == Vector3.ZERO:
		normal_hint = (down.cross(across)).normalized()
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			var b := a + 1
			var c := a + nu + 2
			var d := a + nu + 1
			for tri in [[a, b, c], [a, c, d]]:
				var n := (verts[tri[1]] - verts[tri[0]]).cross(verts[tri[2]] - verts[tri[0]]).normalized()
				# Godot draws the clockwise side: seen from the `out` side the triangle must run clockwise
				var order: Array = tri if n.dot(normal_hint) <= 0.0 else [tri[0], tri[2], tri[1]]
				for k in order:
					st.set_color(col)
					st.set_uv(uvs[k])
					st.set_normal(normal_hint)
					st.add_vertex(verts[k])


static func cloth_mesh(st: SurfaceTool) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	mesh.surface_set_material(0, cloth())
	return mesh
