extends Node3D
## Tithelands overhaul round 2, item 2 (walls): weathers the existing dry-stone walls (the two road walls and the four
## field enclosures A-D; field E, the tithe barn's, is out of scope). Additive: reads the same wall lines and free runs
## as game/world/stone_walls.gd (StoneWalls.lines_of / runs_of, read-only here) and draws on top of them:
##   moss on the tops and on the shady (north) face, ivy on some stretches, dirt and weed tufts at the foot,
##   spilled stones where a stretch has slumped or fallen (StoneWalls.SLUMPS lowers or opens the wall itself, collider included),
##   wooden repairs (woven hurdles, rough planks) in the low spots, bramble through the fallen run in field C.
## One mesh per wall line: a stone surface and a growth surface (vertex colours), plus one wood surface where there is a repair.
## Nothing here is solid. Fixed seeds only (the line's own first point).

const Kit := preload("res://assets/hideout/Materials/kit.gd")
const Arch := preload("res://levels/tithelands/overhaul/r2_arch/arch_kit.gd")
const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")

@export var terrain: ZoneTerrain

## Filled by the owner: problems found by KeepOut.check for this node's solid/placed pieces (read by tests).
var violations := PackedStringArray()
var line_count := 0
var tri_total := 0
var spill_stones := 0

## Which of StoneWalls.lines_of() are weathered (0, 1 = road walls; 5-8 = fields A-D) and how much:
## [moss chance per metre, ivy chance per stretch, weed density, dirt density].
const LINES := {
	0: [0.55, 0.3, 0.5, 0.5], 1: [0.5, 0.2, 0.45, 0.45],
	5: [0.5, 0.2, 0.55, 0.5], 6: [0.35, 0.1, 0.45, 0.4], 7: [0.6, 0.45, 0.8, 0.6], 8: [0.9, 0.7, 1.0, 0.7],
}
## Where the spilled stones go for each StoneWalls.SLUMPS entry: a direction away from the wall (x, z), or (0, 0) = into the field.
const SPILL := [Vector2(-1, 0), Vector2(1, 0), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
## What stands in each slump: "" nothing, "hurdle" a woven panel, "planks" rough planks, "bramble" a bramble grown through.
const REPAIR := ["", "", "", "hurdle", "hurdle", "hurdle", "planks", "bramble", "", ""]

var _rng := RandomNumberGenerator.new()


class Bag:
	extends RefCounted
	var stone := SurfaceTool.new()
	var growth := SurfaceTool.new()
	var wood: Kit.MB
	var origin := Vector3.ZERO
	var tris := 0
	var wood_used := false

	func _init(o: Vector3, seed_: int) -> void:
		origin = o
		stone.begin(Mesh.PRIMITIVE_TRIANGLES)
		growth.begin(Mesh.PRIMITIVE_TRIANGLES)
		wood = Kit.MB.new(seed_)


func _ready() -> void:
	if terrain == null or DisplayServer.get_name() == "headless":
		return  # visual only, nothing here is solid
	_build.call_deferred()


func _build() -> void:
	var sculpt := terrain as SculptedTerrain
	if sculpt == null or sculpt.land == null:
		return
	terrain.height_at(0, 0)
	var lines := StoneWalls.lines_of(sculpt.land)
	var stone_mat := _stone_material()
	var growth_mat := _growth_material()
	for idx in LINES:
		if idx >= lines.size():
			continue
		var w: Dictionary = lines[idx]
		var pts: PackedVector2Array = w.points
		var par: Array = LINES[idx]
		_rng.seed = hash(pts) + 17
		var runs := StoneWalls.runs_of(sculpt, w)
		if runs.is_empty():
			continue
		var bag := Bag.new(Vector3(pts[0].x, terrain.height_at(pts[0].x, pts[0].y), pts[0].y), hash(pts))
		var centroid := _centroid(pts)
		for r in runs:
			_run(bag, r[0], r[1], par, centroid)
		# the slumps that sit on this line
		for si in StoneWalls.SLUMPS.size():
			var s: Array = StoneWalls.SLUMPS[si]
			var sp := Vector2(s[0], s[1])
			var sn := _snap(pts, sp)
			if sn[2] > 0.8:
				continue
			_slump(bag, si, sn[0], sn[1], float(s[2]), float(s[3]), w, centroid)
		_commit(bag, stone_mat, growth_mat, "Wall%d" % idx)
		line_count += 1


func _stone_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures_painted/cliff/color.png")
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures_painted/cliff/normal.png")
	m.roughness_texture = load("res://assets/textures_painted/cliff/rough.png")
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.9, 0.9, 0.9)
	m.vertex_color_use_as_albedo = true
	return m


func _growth_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures_painted/moss/color.png")
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures_painted/moss/normal.png")
	m.roughness = 1.0
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(1.4, 1.4, 1.4)
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _commit(bag: Bag, stone_mat: Material, growth_mat: Material, nm: String) -> void:
	var mesh := ArrayMesh.new()
	for pair in [[bag.stone, stone_mat], [bag.growth, growth_mat]]:
		var sm: ArrayMesh = (pair[0] as SurfaceTool).commit()
		if sm != null and sm.get_surface_count() > 0:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sm.surface_get_arrays(0))
			mesh.surface_set_material(mesh.get_surface_count() - 1, pair[1])
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.position = bag.origin
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 130.0
	add_child(mi)
	tri_total += bag.tris
	if bag.wood_used:
		var wm := bag.wood.build()
		var wi := MeshInstance3D.new()
		wi.name = nm + "Wood"
		wi.mesh = wm
		wi.position = bag.origin
		wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wi.visibility_range_end = 110.0
		add_child(wi)


# ---- geometry helpers --------------------------------------------------------------------------------------

func _centroid(pts: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	return c / pts.size()


## The nearest point of a polyline: [point, direction, distance].
func _snap(pts: PackedVector2Array, p: Vector2) -> Array:
	var best := [pts[0], Vector2.RIGHT, INF]
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var q := a + ab * t
		var d := q.distance_to(p)
		if d < float(best[2]):
			best = [q, ab.normalized(), d]
	return best


func _ground(p: Vector2) -> float:
	return terrain.height_at(p.x, p.y)


func _at(p: Vector2, y: float, bag: Bag) -> Vector3:
	return Vector3(p.x, y, p.y) - bag.origin


## One triangle, clockwise seen from `out` (Godot draws the clockwise side), with a flat outward normal.
func _tri(st: SurfaceTool, bag: Bag, a: Vector3, b: Vector3, c: Vector3, out: Vector3, col: Color) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-10:
		return
	if n.dot(out) > 0.0:
		var t := b
		b = c
		c = t
		n = -n
	var nn := -n.normalized()
	for v in [a, b, c]:
		st.set_color(col)
		st.set_normal(nn)
		st.add_vertex(v)
	bag.tris += 1


func _jit(c: Color, amt: float) -> Color:
	var k := _rng.randf_range(-amt, amt)
	return Color(clampf(c.r + k, 0, 1), clampf(c.g + k * 0.8, 0, 1), clampf(c.b + k * 0.5, 0, 1))


## A low faceted dome: base plane at `c`, up along bs.y by radii.y, x/z radii in the other axes.
func _dome(st: SurfaceTool, bag: Bag, c: Vector3, bs: Basis, radii: Vector3, col: Color, segs := 6) -> void:
	var base: Array[Vector3] = []
	var mid: Array[Vector3] = []
	for k in segs:
		var a := TAU * k / segs + _rng.randf_range(-0.2, 0.2)
		var rr := _rng.randf_range(0.8, 1.15)
		base.append(c + bs * Vector3(cos(a) * radii.x * rr, 0.0, sin(a) * radii.z * rr))
		mid.append(c + bs * Vector3(cos(a + 0.3) * radii.x * 0.72 * rr, radii.y * 0.72, sin(a + 0.3) * radii.z * 0.72 * rr))
	var top := c + bs * Vector3(_rng.randf_range(-0.1, 0.1) * radii.x, radii.y, 0.0)
	var cen := c + bs * Vector3(0, radii.y * 0.3, 0)
	for k in segs:
		var k2 := (k + 1) % segs
		var col2 := _jit(col, 0.05)
		var o1 := (base[k] + mid[k] + base[k2] + mid[k2]) * 0.25 - cen
		_tri(st, bag, base[k], mid[k], mid[k2], o1, col2)
		_tri(st, bag, base[k], mid[k2], base[k2], o1, col2)
		var o2 := (mid[k] + mid[k2] + top) / 3.0 - cen
		_tri(st, bag, mid[k], top, mid[k2], o2, _jit(col, 0.07))


## A lumpy stone like StoneWalls' own: a box with jittered corners.
func _stone(bag: Bag, c: Vector3, yaw: float, size: Vector3, tilt: Basis, col: Color) -> void:
	var bs := Basis(Vector3.UP, yaw) * tilt
	var h := size * 0.5
	var cs: Array[Vector3] = []
	for k in 8:
		var sx := -1.0 if k & 1 == 0 else 1.0
		var sy := -1.0 if k & 2 == 0 else 1.0
		var sz := -1.0 if k & 4 == 0 else 1.0
		var j := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * minf(size.y, size.x) * 0.2
		cs.append(c + bs * (Vector3(sx * h.x, sy * h.y, sz * h.z) + j))
	var faces := [[0, 1, 3, 2], [4, 6, 7, 5], [0, 2, 6, 4], [1, 5, 7, 3], [2, 3, 7, 6], [0, 4, 5, 1]]
	for f in faces:
		var fc := col
		if f == [2, 3, 7, 6]:
			fc = col.lerp(Color(0.55, 0.62, 0.38), 0.3)
		elif f == [0, 4, 5, 1]:
			fc = col.darkened(0.4)
		var o := (cs[f[0]] + cs[f[1]] + cs[f[2]] + cs[f[3]]) * 0.25 - c
		_tri(bag.stone, bag, cs[f[0]], cs[f[1]], cs[f[2]], o, fc)
		_tri(bag.stone, bag, cs[f[0]], cs[f[2]], cs[f[3]], o, fc)


func _stone_col() -> Color:
	var base := _rng.randf_range(0.42, 0.8)
	var warm := _rng.randf_range(-0.06, 0.08)
	var c := Color(base + warm, base, base - warm * 0.6)
	if _rng.randf() < 0.3:
		c = c.lerp(Color(0.42, 0.5, 0.3), _rng.randf_range(0.2, 0.45))
	return c


func _moss_col() -> Color:
	return Color(_rng.randf_range(0.38, 0.55), _rng.randf_range(0.55, 0.75), _rng.randf_range(0.22, 0.34))


func _ivy_col() -> Color:
	return Color(_rng.randf_range(0.12, 0.2), _rng.randf_range(0.3, 0.42), _rng.randf_range(0.1, 0.16))


## A tuft of grass blades (single triangles, the growth material draws both sides).
func _tuft(bag: Bag, c: Vector3, scale: float, col: Color) -> void:
	var n := _rng.randi_range(4, 6)
	for k in n:
		var a := _rng.randf() * TAU
		var lean := Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.04, 0.18) * scale
		var hgt := _rng.randf_range(0.2, 0.5) * scale
		var w := Vector3(-sin(a), 0, cos(a)) * 0.03 * scale
		var cc := _jit(col, 0.06)
		var tip := c + lean + Vector3(0, hgt, 0)
		var nrm := Vector3(cos(a), 0.2, sin(a))
		_tri(bag.growth, bag, c - w, c + w, tip, nrm, cc)
		_tri(bag.growth, bag, c - w, c + w, tip, -nrm, cc)


# ---- one run of wall -----------------------------------------------------------------------------------------

func _run(bag: Bag, r: PackedVector2Array, height: float, par: Array, centroid: Vector2) -> void:
	var s := PackedFloat32Array([0.0])
	for i in range(1, r.size()):
		s.append(s[i - 1] + r[i].distance_to(r[i - 1]))
	var total := s[s.size() - 1]
	# moss on top, and on the shady face
	var u := _rng.randf_range(0.0, 0.8)
	while u < total:
		var p := _pt(r, s, u)
		var dir := _dir(r, s, u)
		var g := _ground(p)
		var top := g + height + 0.05
		if _rng.randf() < par[0] * 0.9:
			var bs := Basis(Vector3.UP, atan2(-dir.y, dir.x))
			var nb := _rng.randi_range(2, 3)
			for k in nb:
				var off := dir * _rng.randf_range(-0.35, 0.35) + Vector2(-dir.y, dir.x) * _rng.randf_range(-0.12, 0.12)
				var q := p + off
				_dome(bag.growth, bag, _at(q, g + height - 0.02 + _rng.randf_range(-0.03, 0.04), bag), bs, Vector3(_rng.randf_range(0.2, 0.42), _rng.randf_range(0.07, 0.13), _rng.randf_range(0.16, 0.28)), _moss_col())
		# the shady face (north, -z): moss hugging the stones
		if _rng.randf() < par[0] * 0.8:
			var side := Vector2(-dir.y, dir.x)
			if side.y > 0.0:
				side = -side
			var y := _rng.randf_range(0.12, minf(height - 0.1, 0.8))
			var thick := lerpf(0.33, 0.23, y / maxf(height, 0.1))
			var qn := p + side * (thick - 0.02)
			var n3 := Vector3(side.x, 0, side.y)
			var ax := Vector3(dir.x, 0, dir.y)
			var bs2 := Basis(ax, n3, ax.cross(n3))
			_dome(bag.growth, bag, _at(qn, g + y, bag), bs2, Vector3(_rng.randf_range(0.2, 0.45), _rng.randf_range(0.06, 0.1), _rng.randf_range(0.1, 0.2)), _moss_col())
		u += _rng.randf_range(0.5, 1.3)
	# ivy on some stretches
	var iv := _rng.randf_range(1.0, 3.0)
	while iv < total - 1.5:
		if _rng.randf() < par[1]:
			var len := _rng.randf_range(2.0, 5.0)
			_ivy(bag, r, s, iv, minf(iv + len, total), height)
			iv += len
		iv += _rng.randf_range(3.0, 7.0)
	# dirt and weeds along both feet
	var bu := 0.0
	while bu < total:
		var p := _pt(r, s, bu)
		var dir := _dir(r, s, bu)
		var g := _ground(p)
		for sd: float in [-1.0, 1.0]:
			var side := Vector2(-dir.y, dir.x) * sd
			var shady := side.y < -0.2 or (absf(side.y) <= 0.2 and side.x < 0.0)
			if _rng.randf() < par[3]:
				var q := p + side * _rng.randf_range(0.28, 0.5)
				_dome(bag.growth, bag, _at(q, _ground(q) - 0.01, bag), Basis(Vector3.UP, atan2(-dir.y, dir.x)), Vector3(_rng.randf_range(0.3, 0.6), 0.05, _rng.randf_range(0.2, 0.34)), Color(_rng.randf_range(0.2, 0.28), _rng.randf_range(0.15, 0.2), _rng.randf_range(0.1, 0.13)))
			if _rng.randf() < par[2] * (1.0 if shady else 0.6):
				var q2 := p + side * _rng.randf_range(0.3, 0.62)
				var wcol := Color(_rng.randf_range(0.28, 0.4), _rng.randf_range(0.36, 0.48), _rng.randf_range(0.14, 0.2))
				if _rng.randf() < 0.25:
					wcol = Color(0.5, 0.45, 0.2)  # gone to seed
				_tuft(bag, _at(q2, _ground(q2) - 0.02, bag), _rng.randf_range(0.8, 1.5) * (1.2 if shady else 1.0), wcol)
		bu += _rng.randf_range(0.7, 1.4)


func _pt(r: PackedVector2Array, s: PackedFloat32Array, u: float) -> Vector2:
	var lo := 0
	var hi := s.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if s[mid] < u:
			lo = mid
		else:
			hi = mid
	var t := clampf((u - s[lo]) / maxf(s[hi] - s[lo], 0.0001), 0.0, 1.0)
	return r[lo].lerp(r[hi], t)


func _dir(r: PackedVector2Array, s: PackedFloat32Array, u: float) -> Vector2:
	var d := _pt(r, s, minf(u + 0.3, s[s.size() - 1])) - _pt(r, s, maxf(u - 0.3, 0.0))
	return d.normalized() if d.length() > 0.001 else Vector2.RIGHT


## Ivy over a stretch: clumps of leaves climbing both faces and over the top, highest in the middle.
func _ivy(bag: Bag, r: PackedVector2Array, s: PackedFloat32Array, u0: float, u1: float, height: float) -> void:
	var u := u0
	while u < u1:
		var t := (u - u0) / maxf(u1 - u0, 0.1)
		var reach := height * (0.35 + 0.7 * sin(t * PI)) * _rng.randf_range(0.8, 1.1)
		var p := _pt(r, s, u)
		var dir := _dir(r, s, u)
		var g := _ground(p)
		for sd: float in [-1.0, 1.0]:
			if _rng.randf() < 0.25:
				continue
			var side := Vector2(-dir.y, dir.x) * sd
			var n3 := Vector3(side.x, 0, side.y)
			var ax := Vector3(dir.x, 0, dir.y)
			var bs := Basis(ax, n3, ax.cross(n3))
			var count := maxi(2, int(reach / 0.25))
			for k in count:
				var y := reach * (float(k) + _rng.randf()) / count
				var thick := lerpf(0.33, 0.23, clampf(y / maxf(height, 0.1), 0.0, 1.0))
				var q := p + side * (thick - 0.03) + dir * _rng.randf_range(-0.12, 0.12)
				_dome(bag.growth, bag, _at(q, g + y, bag), bs, Vector3(_rng.randf_range(0.14, 0.24), _rng.randf_range(0.07, 0.13), _rng.randf_range(0.1, 0.17)), _ivy_col(), 5)
		if reach > height * 0.9:
			_dome(bag.growth, bag, _at(p, g + height - 0.03, bag), Basis(Vector3.UP, atan2(-dir.y, dir.x)), Vector3(0.28, 0.1, 0.22), _ivy_col(), 5)
		u += _rng.randf_range(0.22, 0.34)


# ---- slumps: spilled stones, repairs ----------------------------------------------------------------------------------

func _slump(bag: Bag, si: int, c: Vector2, dir: Vector2, radius: float, left: float, w: Dictionary, centroid: Vector2) -> void:
	var h := float(w.get("height", 1.0))
	var side := Vector2(-dir.y, dir.x)
	var want: Vector2 = SPILL[si]
	if want == Vector2.ZERO:
		want = centroid - c
	if side.dot(want) < 0.0:
		side = -side
	var g := _ground(c)
	var fallen := left <= 0.0
	var lost := h * (1.0 - left)
	# stones: more where more wall is gone, thinning with distance from the wall
	var count := int(clampf(lost * radius * 22.0, 12.0, 70.0))
	for k in count:
		var along := _rng.randf_range(-radius, radius) * (1.0 if not fallen else 0.9)
		var out := _rng.randf_range(0.0, 1.0)
		out = out * out * (1.5 if not fallen else 1.0) + (0.0 if fallen else 0.35)
		var q := c + dir * along + side * (out if not fallen else _rng.randf_range(-1.1, 1.1))
		var gq := _ground(q)
		var mound := 0.0
		if fallen:
			var dd := 1.0 - clampf((absf(along) / radius + absf(out) / 1.2) * 0.5, 0.0, 1.0)
			mound = dd * 0.28 * _rng.randf_range(0.5, 1.0)
		var sz := Vector3(_rng.randf_range(0.2, 0.5), _rng.randf_range(0.12, 0.26), _rng.randf_range(0.16, 0.34))
		var tilt := Basis.from_euler(Vector3(_rng.randf_range(-0.35, 0.35), 0, _rng.randf_range(-0.35, 0.35)))
		_stone(bag, _at(q, gq + sz.y * 0.4 + mound, bag), _rng.randf() * TAU, sz, tilt, _stone_col())
		spill_stones += 1
	if fallen:
		# the broken ends of the wall: a few stones stepped down, moss on them
		for e: float in [-1.0, 1.0]:
			var q := c + dir * e * (radius + 0.1)
			for k in 4:
				var sz := Vector3(_rng.randf_range(0.3, 0.55), _rng.randf_range(0.14, 0.24), _rng.randf_range(0.4, 0.55))
				var qq := q - dir * e * _rng.randf_range(0.0, 0.5)
				_stone(bag, _at(qq, _ground(qq) + sz.y * 0.4 + k * 0.17, bag), atan2(-dir.y, dir.x), sz, Basis(), _stone_col())
		for k in 5:
			var q2 := c + dir * _rng.randf_range(-radius, radius) + side * _rng.randf_range(-0.8, 0.8)
			_dome(bag.growth, bag, _at(q2, _ground(q2) + 0.14, bag), Basis(Vector3.UP, _rng.randf() * PI), Vector3(0.3, 0.1, 0.24), _moss_col())
	if si == 1:
		# RW2: a square pier of stones stands at each end of the slump, so the broken stretch is framed
		for e: float in [-1.0, 1.0]:
			var q := c + dir * e * (radius + 0.25)
			var gq := _ground(q)
			var y := 0.0
			while y < h + 0.15:
				var ch := _rng.randf_range(0.18, 0.26)
				_stone(bag, _at(q, gq + y + ch * 0.5 - 0.04, bag), atan2(-dir.y, dir.x) + _rng.randf_range(-0.05, 0.05), Vector3(0.9, ch * 0.95, 0.9), Basis(), _stone_col())
				y += ch
			_stone(bag, _at(q, gq + y + 0.06, bag), atan2(-dir.y, dir.x), Vector3(1.06, 0.13, 1.06), Basis(), _stone_col())
	# keep-out check of the spill itself (the side away from the wall's own line)
	_check("slump%d" % si, c + side * 1.0, 0.7 + radius * 0.45, 0.4)
	match REPAIR[si]:
		"hurdle":
			_hurdle(bag, c, dir, h * left, h)
		"planks":
			_planks(bag, c, dir, h * left, h)
		"bramble":
			_bramble(bag, c, dir, radius)


## A woven hurdle: stakes and rows of wattle, filling a low spot up to about the wall's full height.
func _hurdle(bag: Bag, c: Vector2, dir: Vector2, low: float, full: float) -> void:
	var mb := bag.wood
	bag.wood_used = true
	var wood := Arch.building_mat("oak_grey")
	var half := 1.0
	var a := c - dir * half
	var b := c + dir * half
	var ga := _ground(a)
	var gb := _ground(b)
	var y0 := minf(ga, gb) + low - 0.05
	var y1 := minf(ga, gb) + full - 0.02
	var fwd := Vector3(dir.x, 0, dir.y)
	var side := Vector3(-dir.y, 0, dir.x)
	for k in 6:
		var t := float(k) / 5.0
		var p := (Vector3(a.x, 0, a.y)).lerp(Vector3(b.x, 0, b.y), t) - bag.origin
		var top := y1 + (0.08 if k % 5 == 0 else 0.0) + mb.rng.randf_range(-0.03, 0.03)
		Arch.pole(mb, wood, Vector3(p.x, y0, p.z), Vector3(p.x, top, p.z), 0.028, 0.024, 5)
	var rows := int((y1 - y0) / 0.13)
	for row in rows:
		var y := y0 + 0.06 + row * 0.13
		for k in 5:
			var t0 := float(k) / 5.0
			var t1 := float(k + 1) / 5.0
			var off0 := 0.035 * (1.0 if (k + row) % 2 == 0 else -1.0)
			var off1 := -off0
			var p0 := Vector3(a.x, 0, a.y).lerp(Vector3(b.x, 0, b.y), t0) - bag.origin + side * off0
			var p1 := Vector3(a.x, 0, a.y).lerp(Vector3(b.x, 0, b.y), t1) - bag.origin + side * off1
			Arch.bar(mb, wood, Vector3(p0.x, y, p0.z), Vector3(p1.x, y + 0.02, p1.z), 0.035, 0.04, Vector3.UP, 0.004)


## Rough planks nailed to two posts across a low spot.
func _planks(bag: Bag, c: Vector2, dir: Vector2, low: float, full: float) -> void:
	var mb := bag.wood
	bag.wood_used = true
	var planks := Arch.building_mat("planks_grey")
	var oak := Arch.building_mat("oak_grey")
	var side := Vector2(-dir.y, dir.x)
	var half := 0.95
	var g := _ground(c)
	var y0 := g + low - 0.04
	var y1 := g + full - 0.08
	for e: float in [-1.0, 1.0]:
		var p := c + dir * e * half
		var pv := Vector3(p.x, 0, p.y) - bag.origin
		Arch.pole(mb, oak, Vector3(pv.x, y0 - 0.1, pv.z), Vector3(pv.x, y1 + 0.1, pv.z), 0.05, 0.045, 5)
	var n := maxi(3, int((y1 - y0) / 0.2))
	for k in n:
		var y := y0 + 0.1 + (y1 - y0 - 0.12) * float(k) / maxf(n - 1, 1)
		var tilt := _rng.randf_range(-0.04, 0.04)
		var o := side * 0.06
		var a := c - dir * (half + 0.12) + o
		var b := c + dir * (half + _rng.randf_range(-0.1, 0.12)) + o
		Arch.bar(mb, planks, Vector3(a.x - bag.origin.x, y - tilt, a.y - bag.origin.z), Vector3(b.x - bag.origin.x, y + tilt, b.y - bag.origin.z), 0.17, 0.035, Vector3.UP, 0.004)


## Bramble grown through a fallen run: arching thorny stems and leaf clumps.
func _bramble(bag: Bag, c: Vector2, dir: Vector2, radius: float) -> void:
	var stem := Color(0.28, 0.2, 0.14)
	for k in 7:
		var a := c + dir * _rng.randf_range(-radius, radius)
		var p0 := Vector3(a.x, _ground(a), a.y) - bag.origin
		var head := Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(0.6, 1.1), _rng.randf_range(-0.5, 0.5))
		var prev := p0
		for j in 4:
			var t := float(j + 1) / 4.0
			var pnext := p0 + head * Vector3(t, sin(t * PI * 0.6), t) + Vector3(0, 0.0, 0.0)
			_prism(bag, prev, pnext, 0.022, stem)
			prev = pnext
		_dome(bag.growth, bag, prev + Vector3(0, -0.05, 0), Basis(), Vector3(_rng.randf_range(0.25, 0.4), 0.18, _rng.randf_range(0.2, 0.3)), _ivy_col(), 6)
		_dome(bag.growth, bag, p0.lerp(prev, 0.55), Basis(), Vector3(0.2, 0.12, 0.18), _ivy_col(), 5)


func _prism(bag: Bag, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	var z := d.normalized()
	var x := z.cross(Vector3.UP)
	if x.length() < 0.05:
		x = z.cross(Vector3.RIGHT)
	x = x.normalized() * r
	var y := z.cross(x).normalized() * r
	var ring0: Array[Vector3] = [a + x, a + y, a - x, a - y]
	var ring1: Array[Vector3] = [b + x, b + y, b - x, b - y]
	for k in 4:
		var k2 := (k + 1) % 4
		var o: Vector3 = (ring0[k] + ring0[k2]) * 0.5 - a
		_tri(bag.growth, bag, ring0[k], ring1[k], ring1[k2], o, col)
		_tri(bag.growth, bag, ring0[k], ring1[k2], ring0[k2], o, col)


## KeepOut check of a slump's spill / repair (a square around its centre).
func _check(nm: String, c: Vector2, half: float, tall: float) -> void:
	if not OS.is_debug_build():
		return
	var zone := get_parent() as Node3D
	var g := _ground(c)
	var box := AABB(Vector3(c.x - half, g, c.y - half), Vector3(half * 2.0, tall, half * 2.0))
	for v in KeepOut.check(zone, terrain, Vector3(c.x, g, c.y), box, false, ""):
		violations.append("%s @(%.1f,%.1f): %s" % [nm, c.x, c.y, v])
		push_warning("OVERHAUL keep-out: %s @(%.1f,%.1f): %s" % [nm, c.x, c.y, v])
