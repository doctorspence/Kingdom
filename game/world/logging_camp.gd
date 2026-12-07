extends Node3D
## The woodcutters' work site of the bandit mining camp (Gullet overhaul, area 0).
## The outlaws holed up in the old quarry fell the woods along Mill Lane for mine props, frames,
## scaffold planks and fuel. Two spots:
##   Site A, the woodyard in the felled clearing west of the lane: an open-fronted pole lean-to with
##     a tool wall, a log on a sawing trestle with a two-man pit saw, sawhorses, a chopping block with
##     axes, a half-split log with wedges and a mallet, a log sled with two chained logs, and a stack of
##     squared beams and props ready to drag down to the mine.
##   Site B, a roadside chopping spot east of the lane.
## Everything is built here in code from boxes and prisms into one mesh per site (one surface per
## material), with simple box collision on the big solid pieces only. No lights.
## Positions are world x, z; heights come from the terrain. The node takes the terrain's own transform
## so the coordinates stay in the zone's metres when the zone streams in at an offset.

@export var terrain: SculptedTerrain

## Mill Lane's centreline (the land's road points), used to face the sites at the lane and to keep
## every piece at least LANE_CLEAR metres from it.
const LANE := [Vector2(-90, -6), Vector2(-94, -20), Vector2(-100, -34), Vector2(-110, -52), Vector2(-118, -70),
	Vector2(-124, -86), Vector2(-132, -98)]
const LANE_CLEAR := 5.5
const SITE_A := Vector2(-131.0, -76.0)
const SITE_B := Vector2(-106.0, -60.0)

var _surf := {}      # material key -> SurfaceTool
var _mats := {}
var _unit_box: ArrayMesh
var _unit_cyl := {}  # "sides_caps" -> ArrayMesh
var _shapes: Array = []  # [Transform3D, Vector3 size] of collision boxes
var _rng := RandomNumberGenerator.new()
var _frame_yaw := 0.0
var _origin := Vector2.ZERO
var _min_lane := 1e9


func _ready() -> void:
	_build.call_deferred()


const SLICE_US := 4000
var _t0 := 0
var _min_road := 1e9


## Yield to the next frame once ~4 ms have been spent, so the zone streaming in does not hitch.
func _tick() -> bool:
	if Time.get_ticks_usec() - _t0 > SLICE_US:
		await get_tree().process_frame
		_t0 = Time.get_ticks_usec()
		return is_inside_tree()
	return true


func _build() -> void:
	if terrain == null:
		return
	global_transform = terrain.global_transform
	_rng.seed = 7721
	_t0 = Time.get_ticks_usec()
	if not await _site_a():
		return
	_flush("LoggingCampA")
	if not await _site_b():
		return
	_flush("LoggingCampB")
	_scenes()
	if _min_road < LANE_CLEAR:
		push_warning("LoggingCamp: a drawn piece is only %.1f m from the road" % _min_road)


# ------------------------------------------------------------------ frames and ground

func _start_site(site: Vector2) -> void:
	_origin = site
	var best := 1e9
	var near := site
	for i in LANE.size() - 1:
		var p := Geometry2D.get_closest_point_to_segment(site, LANE[i], LANE[i + 1])
		if p.distance_to(site) < best:
			best = p.distance_to(site)
			near = p
	var f := near - site
	_frame_yaw = atan2(f.x, f.y)  # local +z faces the lane


## Site-local (lx, lz) to a zone x, z.
func _w(lx: float, lz: float) -> Vector2:
	var c := cos(_frame_yaw)
	var s := sin(_frame_yaw)
	return _origin + Vector2(lx * c + lz * s, -lx * s + lz * c)


func _ground(lx: float, lz: float) -> float:
	var p := _w(lx, lz)
	return terrain.height_at(p.x, p.y)


## A piece's transform: sits on the ground at (lx, lz), turned by phi (radians) on top of the site's facing.
func _piece(lx: float, lz: float, phi := 0.0, dy := 0.0) -> Transform3D:
	var p := _w(lx, lz)
	_check_lane(p)
	return Transform3D(Basis(Vector3.UP, _frame_yaw + phi), Vector3(p.x, terrain.height_at(p.x, p.y) + dy, p.y))


func _check_lane(p: Vector2) -> void:
	for i in LANE.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, LANE[i], LANE[i + 1])
		_min_lane = minf(_min_lane, q.distance_to(p))
	_min_road = minf(_min_road, _road_dist(p))


## Distance to the road as the game draws it (the smoothed road lines), as forest_scatter.gd measures it.
func _road_dist(p: Vector2) -> float:
	if terrain.roads.is_empty():
		return 1e9
	return terrain._distance_to_lines(terrain.roads, p)


## Y of the ground under a piece-local point, relative to the piece origin.
func _gy(xf: Transform3D, c: Vector3) -> float:
	var w := xf * Vector3(c.x, 0, c.z)
	return terrain.height_at(w.x, w.z) - xf.origin.y


# ------------------------------------------------------------------ materials and primitives

func _m(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m: Material
	match key:
		"aged": m = _wood_tint(Color(1.4, 1.2, 0.98))
		# the shared fresh-wood material is tinted 1.95 and glares white: a warm tan here
		"fresh": m = _wood_tint(Color(1.25, 0.98, 0.68))
		"dark": m = load("res://assets/hideout/Materials/wood_dark.tres")
		"grey": m = _wood_tint(Color(1.0, 0.95, 0.9))
		"iron": m = load("res://assets/hideout/Materials/iron.tres")
		"rope": m = load("res://assets/hideout/Materials/rope.tres")
		"hemp":
			var hm := (load("res://assets/hideout/Materials/rope.tres") as StandardMaterial3D).duplicate() as StandardMaterial3D
			hm.albedo_color = Color(0.4, 0.31, 0.19)
			m = hm
		"burlap": m = load("res://assets/hideout/Materials/cloth_burlap.tres")
		"bark": m = load("res://levels/common/materials/bark.tres")
		"thatch": m = load("res://levels/common/materials/thatch.tres")
		"chips": m = _wood_tint(Color(0.72, 0.52, 0.34))
		"dust": m = _wood_tint(Color(0.38, 0.29, 0.2))
	_mats[key] = m
	return m


## The hideout wood material with its own tint (textured, so nothing reads as a flat colour).
func _wood_tint(c: Color) -> Material:
	var w := (load("res://assets/hideout/Materials/wood_aged.tres") as StandardMaterial3D).duplicate() as StandardMaterial3D
	w.albedo_color = c
	w.vertex_color_is_srgb = true
	return w


func _box_mesh() -> ArrayMesh:
	if _unit_box == null:
		var b := BoxMesh.new()
		b.size = Vector3.ONE
		_unit_box = ArrayMesh.new()
		_unit_box.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.get_mesh_arrays())
	return _unit_box


func _cyl_mesh(sides: int, caps: bool) -> ArrayMesh:
	var k := "%d_%s" % [sides, caps]
	if not _unit_cyl.has(k):
		var c := CylinderMesh.new()
		c.top_radius = 1.0
		c.bottom_radius = 1.0
		c.height = 1.0
		c.radial_segments = sides
		c.rings = 1
		c.cap_top = caps
		c.cap_bottom = caps
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, c.get_mesh_arrays())
		_unit_cyl[k] = am
	return _unit_cyl[k]


func _add(mat: String, mesh: ArrayMesh, t: Transform3D) -> void:
	if not _surf.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surf[mat] = st
	(_surf[mat] as SurfaceTool).append_from(mesh, 0, t)
	var bb := mesh.get_aabb()
	for cx in [0.0, 1.0]:
		for cy in [0.0, 1.0]:
			for cz in [0.0, 1.0]:
				var w := t * (bb.position + bb.size * Vector3(cx, cy, cz))
				var rd := _road_dist(Vector2(w.x, w.z))
				_min_road = minf(_min_road, rd)


## An oriented box. xf: piece transform; c: centre in piece space; rot: piece-space rotation.
func _box(xf: Transform3D, c: Vector3, size: Vector3, mat: String, rot := Basis.IDENTITY, solid := false) -> void:
	var t := xf * Transform3D(rot, c)
	t.basis = t.basis.scaled_local(size)
	_add(mat, _box_mesh(), t)
	if solid:
		var ct := xf * Transform3D(rot, c)
		_shapes.append([ct, size])


## A prism or cylinder from a to b (piece space).
func _cyl(xf: Transform3D, a: Vector3, b: Vector3, r: float, mat: String, sides := 8, caps := true) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.001:
		return
	var y := d / l
	var x := y.cross(Vector3.UP)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(y)
	var t := xf * Transform3D(Basis(x * r, y * l, z * r), (a + b) * 0.5)
	_add(mat, _cyl_mesh(sides, caps), t)


## A round log: bark sides, pale cut ends.
func _log(xf: Transform3D, a: Vector3, b: Vector3, r: float, mat := "bark", sides := 9) -> void:
	_cyl(xf, a, b, r, mat, sides, false)
	var d := (b - a).normalized()
	_cyl(xf, a - d * 0.004, a + d * 0.025, r * 0.985, "fresh", sides, true)
	_cyl(xf, b + d * 0.004, b - d * 0.025, r * 0.985, "fresh", sides, true)


## A basis whose y runs along `up` and whose z points as near `fwd` as possible.
func _aim(up: Vector3, fwd: Vector3) -> Basis:
	var y := up.normalized()
	var x := y.cross(fwd).normalized()
	if x.length() < 0.01:
		x = Vector3.RIGHT
	var z := x.cross(y)
	return Basis(x, y, z)


func _flush(node_name: String) -> void:
	var am := ArrayMesh.new()
	for k in _surf:
		var before := am.get_surface_count()
		(_surf[k] as SurfaceTool).commit(am)
		if am.get_surface_count() > before:
			am.surface_set_material(before, _m(k))
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = am
	mi.visibility_range_end = 170.0
	mi.visibility_range_end_margin = 10.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(mi)
	if not _shapes.is_empty():
		var body := StaticBody3D.new()
		body.name = node_name + "Body"
		add_child(body)
		for s in _shapes:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = s[1]
			cs.shape = bs
			cs.transform = s[0]
			body.add_child(cs)
	_surf.clear()
	_shapes.clear()


# ------------------------------------------------------------------ tools

func _axe(xf: Transform3D, base: Vector3, tip: Vector3, fwd: Vector3, mat := "aged") -> void:
	_cyl(xf, base, tip, 0.024, mat, 6, true)
	var bs := _aim(tip - base, fwd)
	var dir := (tip - base).normalized()
	# the head: poll behind the eye, blade out front
	var head := xf * Transform3D(bs, tip - dir * 0.07)
	var t1 := head * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0))
	t1.basis = t1.basis.scaled_local(Vector3(0.05, 0.17, 0.07))
	_add("iron", _box_mesh(), t1)
	var t2 := head * Transform3D(Basis.IDENTITY, Vector3(0, -0.005, 0.12))
	t2.basis = t2.basis.scaled_local(Vector3(0.022, 0.2, 0.17))
	_add("iron", _box_mesh(), t2)


func _maul(xf: Transform3D, base: Vector3, tip: Vector3, fwd: Vector3) -> void:
	_cyl(xf, base, tip, 0.026, "aged", 6, true)
	var dir := (tip - base).normalized()
	var bs := _aim(tip - base, fwd)
	# a block of oak on the end, bound with an iron ring at each end
	var c := tip - dir * 0.02
	_cyl(xf, c - bs.x * 0.11, c + bs.x * 0.11, 0.075, "dark", 8, true)
	_cyl(xf, c - bs.x * 0.085, c - bs.x * 0.07, 0.082, "iron", 8, true)
	_cyl(xf, c + bs.x * 0.07, c + bs.x * 0.085, 0.082, "iron", 8, true)


func _adze(xf: Transform3D, base: Vector3, tip: Vector3, fwd: Vector3) -> void:
	_cyl(xf, base, tip, 0.022, "aged", 6, true)
	var bs := _aim(tip - base, fwd)
	var dir := (tip - base).normalized()
	var head := xf * Transform3D(bs, tip - dir * 0.03)
	var t := head * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.07))
	t.basis = t.basis.scaled_local(Vector3(0.05, 0.04, 0.16))
	_add("iron", _box_mesh(), t)
	var t2 := head * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, -0.05, 0.15))
	t2.basis = t2.basis.scaled_local(Vector3(0.07, 0.015, 0.1))
	_add("iron", _box_mesh(), t2)


func _froe(xf: Transform3D, base: Vector3, tip: Vector3, fwd: Vector3) -> void:
	# an iron blade with the handle set through its eye, at right angles
	var bs := _aim(tip - base, fwd)
	var dir := (tip - base).normalized()
	_cyl(xf, base, tip, 0.024, "aged", 6, true)
	var t := xf * Transform3D(bs, tip - dir * 0.0)
	t = t * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.17))
	t.basis = t.basis.scaled_local(Vector3(0.016, 0.05, 0.36))
	_add("iron", _box_mesh(), t)


func _wedge(xf: Transform3D, c: Vector3, yaw: float, lean := 0.0) -> void:
	var t := xf * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean), c)
	t.basis = t.basis.scaled_local(Vector3(0.05, 0.14, 0.09))
	_add("iron", _box_mesh(), t)
	var t2 := xf * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean), c + Vector3(0, 0.075, 0))
	t2.basis = t2.basis.scaled_local(Vector3(0.06, 0.02, 0.1))
	_add("iron", _box_mesh(), t2)


func _mallet(xf: Transform3D, c: Vector3, yaw: float) -> void:
	# lying on its side
	var r := Basis(Vector3.UP, yaw)
	_cyl(xf, c, c + r * Vector3(0.38, 0.0, 0.0), 0.022, "aged", 6, true)
	_cyl(xf, c + r * Vector3(0.36, 0, -0.1) + Vector3(0, 0.0, 0), c + r * Vector3(0.36, 0, 0.1), 0.065, "dark", 8, true)


func _chips(xf: Transform3D, around: Vector3, spread: float, n: int) -> void:
	for i in n:
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * spread
		var p := around + Vector3(cos(a) * d, 0, sin(a) * d)
		p.y = _gy(xf, p) + 0.02
		var s := Vector3(_rng.randf_range(0.06, 0.2), 0.02, _rng.randf_range(0.04, 0.09))
		_box(xf, p, s, "fresh" if _rng.randf() < 0.55 else "chips", Basis(Vector3.UP, _rng.randf() * TAU))


## A flat patch of sawdust and bark scraps.
func _dust(xf: Transform3D, c: Vector3, r: float) -> void:
	# no flat disc: a scatter of tiny dark flecks, thickest in the middle
	for i in int(r * 14.0):
		var a := _rng.randf() * TAU
		var d := _rng.randf() * _rng.randf() * r
		var p := c + Vector3(cos(a) * d, 0, sin(a) * d)
		p.y = _gy(xf, p) + 0.012
		_box(xf, p, Vector3(_rng.randf_range(0.03, 0.09), 0.015, _rng.randf_range(0.03, 0.07)), "dust", Basis(Vector3.UP, _rng.randf() * TAU))


## A split log (a triangular quarter-round) lying, or standing on end.
func _split(xf: Transform3D, c: Vector3, yaw: float, tilt := PI * 0.5, r := 0.13, l := 0.42, mat := "bark") -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
	var dir := b * Vector3.UP * l * 0.5
	_cyl(xf, c - dir, c + dir, r, "fresh" if mat == "bark" and _rng.randf() < 0.4 else mat, 3, true)


# ------------------------------------------------------------------ pieces

## A framed saw standing in a kerf: a flat blade at x = 0 and a round stile at x = `wid`, joined by a top and a
## bottom bar. `small` adds a twisted-cord tensioner across the top and a toggle stick; otherwise the top man's
## tiller and the pit man's box handle.
func _frame_saw(xf: Transform3D, base: Vector3, h: float, wid: float, small: bool) -> void:
	var bl := xf * Transform3D(Basis.IDENTITY, base + Vector3(0, h * 0.5, 0))
	bl.basis = bl.basis.scaled_local(Vector3(0.11 if not small else 0.05, h * 0.92, 0.01))
	_add("iron", _box_mesh(), bl)
	var sy := 0.03 if small else 0.045
	_cyl(xf, base + Vector3(wid, 0, 0), base + Vector3(wid, h, 0), sy, "aged", 6, true)
	_cyl(xf, base + Vector3(-0.04, h, 0), base + Vector3(wid + 0.04, h, 0), sy * 0.9, "aged", 6, true)
	_cyl(xf, base + Vector3(-0.04, 0.0, 0), base + Vector3(wid + 0.04, 0.0, 0), sy * 0.9, "aged", 6, true)
	if small:
		_cyl(xf, base + Vector3(-0.03, h + 0.06, 0), base + Vector3(wid + 0.03, h + 0.06, 0), 0.01, "hemp", 5, true)
		_cyl(xf, base + Vector3(wid * 0.5, h + 0.02, -0.05), base + Vector3(wid * 0.5, h + 0.1, 0.05), 0.012, "aged", 5, true)
	else:
		_cyl(xf, base + Vector3(wid * 0.5, h + 0.02, -0.17), base + Vector3(wid * 0.5, h + 0.02, 0.17), 0.027, "aged", 6, true)
		_box(xf, base + Vector3(wid * 0.5, -0.06, 0.0), Vector3(0.07, 0.1, 0.38), "aged")


## A sawhorse: a round top rail on two splayed leg pairs, each leg to its own ground height.
func _horse(lx: float, lz: float, phi: float, log_on := false) -> void:
	var xf := _piece(lx, lz, phi)
	var top := 0.72
	_cyl(xf, Vector3(-0.55, top, 0), Vector3(0.55, top, 0), 0.06, "aged", 7, true)
	for sx in [-0.4, 0.4]:
		for sz in [-1.0, 1.0]:
			var foot := Vector3(sx + sx * 0.12, 0, sz * 0.32)
			foot.y = _gy(xf, foot) - 0.03
			_cyl(xf, Vector3(sx, top - 0.02, sz * 0.03), foot, 0.04, "aged", 6, true)
	if log_on:
		# a log half sawn: the kerf runs in from one end, a pale cut face
		_log(xf, Vector3(-0.95, top + 0.17, 0), Vector3(0.95, top + 0.17, 0.02), 0.15)
		_box(xf, Vector3(-0.62, top + 0.17, 0.0), Vector3(0.62, 0.012, 0.28), "dark", Basis.IDENTITY)
		# a small framed saw left standing in the kerf
		_frame_saw(xf, Vector3(-0.2, top + 0.17, 0.0), 0.5, 0.15, true)
	_chips(xf, Vector3(0, 0, 0), 0.9, 7)


func _trestle_saw(lx: float, lz: float, phi: float) -> void:
	var xf := _piece(lx, lz, phi)
	var top := 0.95
	# two A-frame trestles under a squared seat
	for sx in [-1.15, 1.15]:
		_cyl(xf, Vector3(sx, top, -0.28), Vector3(sx, top, 0.28), 0.07, "aged", 7, true)
		for sz in [-1.0, 1.0]:
			var foot := Vector3(sx, 0, sz * 0.5)
			foot.y = _gy(xf, foot) - 0.04
			_cyl(xf, Vector3(sx, top - 0.02, sz * 0.2), foot, 0.055, "aged", 6, true)
		_cyl(xf, Vector3(sx, 0.4, -0.38), Vector3(sx, 0.4, 0.38), 0.035, "aged", 6, true)
	# the big log, a third of the way sawn lengthways, a pale plank peeling off
	_log(xf, Vector3(-1.65, top + 0.27, 0), Vector3(1.65, top + 0.27, 0.0), 0.26, "bark", 10)
	_box(xf, Vector3(-0.2, top + 0.27, 0.0), Vector3(2.4, 0.015, 0.4), "dark")
	# the framed pit saw: a long blade held in a rectangular wooden frame, a tiller for the top man, a box handle for the pit man
	_frame_saw(xf, Vector3(-0.1, top - 0.35, 0.0), 1.3, 0.45, false)
	# collision
	_shapes.append([xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0)), Vector3(3.5, 1.2, 0.8)])
	_dust(xf, Vector3(0.0, 0, 0.0), 1.0)
	_chips(xf, Vector3(0, 0, 0), 1.7, 14)


## The stack of squared beams and the round props beside it, on bearers.
func _beam_stack(lx: float, lz: float, phi: float) -> void:
	var xf := _piece(lx, lz, phi)
	var len := 3.0
	for bz in [-1.3, 1.3]:
		var bp := Vector3(0, 0, bz)
		var gy := _gy(xf, bp) - 0.05
		_cyl(xf, Vector3(-0.8, gy + 0.08, bz), Vector3(0.8, gy + 0.08, bz), 0.075, "bark", 6, true)
	var y0 := 0.2
	var rows := [4, 3, 2]
	for r in rows.size():
		var n: int = rows[r]
		for i in n:
			var x := (i - (n - 1) * 0.5) * 0.26
			var w := 0.22
			var shift := _rng.randf_range(-0.12, 0.12)
			var mat := "fresh" if _rng.randf() < 0.5 else "aged"
			_box(xf, Vector3(x, y0 + r * 0.22, shift), Vector3(w, 0.2, len - 0.1 * _rng.randi_range(0, 2)), mat, Basis(Vector3.UP, _rng.randf_range(-0.03, 0.03)))
	_shapes.append([xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.38, 0)), Vector3(1.1, 0.8, len)])
	# round props beside it: a bundle of poles lashed with rope, one end propped on a bearer
	var pxf := _piece(lx + 1.05, lz + 0.1, phi + 0.05)
	for i in 6:
		var cx := 0.0 + (i % 3 - 1) * 0.17
		var cy := 0.16 + (i / 3) * 0.14
		_log(pxf, Vector3(cx, cy, -1.5 + _rng.randf_range(-0.1, 0.1)), Vector3(cx, cy, 1.4 + _rng.randf_range(-0.1, 0.1)), 0.08, "bark", 7)
	for lz2 in [-0.6, 0.7]:
		_cyl(pxf, Vector3(-0.28, 0.22, lz2), Vector3(0.28, 0.22, lz2), 0.095, "rope", 7, false)
	_shapes.append([pxf * Transform3D(Basis.IDENTITY, Vector3(0, 0.22, 0)), Vector3(0.62, 0.4, 3.0)])
	_chips(xf, Vector3(0, 0, 0), 2.3, 8)


## A two-wheeled timber cart: plank bed, solid plank wheels with iron tyres, shafts resting on the
## ground, a few round props lashed on.
func _cart(lx: float, lz: float, phi: float) -> void:
	var xf := _piece(lx, lz, phi)
	var ay := 0.55   # axle height
	var wr := 0.55
	for sx in [-0.78, 0.78]:
		# wheel: three boards pegged together, iron tyre as a slightly wider ring
		_cyl(xf, Vector3(sx - 0.04, ay, 0), Vector3(sx + 0.04, ay, 0), wr - 0.02, "fresh" if sx < 0 else "aged", 14, true)
		_cyl(xf, Vector3(sx - 0.05, ay, 0), Vector3(sx + 0.05, ay, 0), wr, "iron", 14, false)
		_cyl(xf, Vector3(sx - 0.07, ay, 0), Vector3(sx + 0.07, ay, 0), 0.09, "dark", 8, true)
	_cyl(xf, Vector3(-0.95, ay, 0), Vector3(0.95, ay, 0), 0.05, "dark", 7, true)
	# bed on the axle, sloping down toward the shafts
	var bed := Basis(Vector3.RIGHT, -0.07)
	_box(xf, Vector3(0, ay + 0.12, -0.15), Vector3(1.4, 0.07, 1.9), "aged", bed)
	for sx in [-0.7, 0.7]:
		_box(xf, Vector3(sx, ay + 0.3, -0.15), Vector3(0.05, 0.3, 1.9), "aged", bed)
	_box(xf, Vector3(0, ay + 0.3, -1.08), Vector3(1.4, 0.3, 0.05), "aged", bed)
	# shafts reaching forward to the ground
	for sx in [-0.5, 0.5]:
		var gy := _gy(xf, Vector3(sx, 0, 2.2))
		_cyl(xf, Vector3(sx, ay + 0.1, 0.6), Vector3(sx, gy + 0.06, 2.4), 0.045, "fresh", 6, true)
	_cyl(xf, Vector3(-0.5, ay + 0.1, 2.0), Vector3(0.5, ay + 0.1, 2.0), 0.03, "rope", 5, false)
	# the load: round props lashed across
	for i in 5:
		var py := ay + 0.26 + (i / 3) * 0.15
		var px := (i % 3 - 1) * 0.3 + (0.15 if i >= 3 else 0.0)
		_log(xf, Vector3(px, py, -1.35), Vector3(px, py + 0.04, 0.95 + _rng.randf_range(-0.2, 0.2)), 0.075, "bark", 7)
	for lzz in [-0.5, 0.4]:
		_cyl(xf, Vector3(-0.5, ay + 0.4, lzz), Vector3(0.5, ay + 0.4, lzz), 0.03, "rope", 5, false)
	_shapes.append([xf * Transform3D(Basis.IDENTITY, Vector3(0, ay + 0.2, -0.2)), Vector3(1.7, 0.9, 2.3)])


## A log sled: two runners with upturned noses, cross bearers, two logs chained on.
func _sled(lx: float, lz: float, phi: float) -> void:
	var xf := _piece(lx, lz, phi, 0.02)
	var half := 1.6
	for sx in [-0.52, 0.52]:
		var gf := _gy(xf, Vector3(sx, 0, half))
		var gb := _gy(xf, Vector3(sx, 0, -half))
		var g := maxf(gf, gb) * 0.5 + minf(gf, gb) * 0.5
		_box(xf, Vector3(sx, 0.09 + g * 0.0, 0.0), Vector3(0.14, 0.15, 2.9), "aged")
		# the nose curls up
		_box(xf, Vector3(sx, 0.17, half + 0.25), Vector3(0.14, 0.14, 0.55), "aged", Basis(Vector3.RIGHT, -0.4))
	for bz in [-1.0, 0.0, 1.0]:
		_box(xf, Vector3(0, 0.23, bz), Vector3(1.3, 0.12, 0.16), "dark")
		# stakes at the bearer ends keep the logs from rolling off
		_box(xf, Vector3(-0.64, 0.4, bz), Vector3(0.07, 0.34, 0.07), "aged", Basis(Vector3.FORWARD, 0.0), false)
		_box(xf, Vector3(0.64, 0.4, bz), Vector3(0.07, 0.34, 0.07), "aged")
	_log(xf, Vector3(-0.27, 0.5, -1.45), Vector3(-0.27, 0.5, 1.2), 0.2, "bark", 9)
	_log(xf, Vector3(0.27, 0.5, -1.2), Vector3(0.27, 0.5, 1.4), 0.2, "bark", 9)
	# an iron-linked chain slung across both logs, and its hanging tail
	for bz in [-0.55, 0.65]:
		_box(xf, Vector3(0, 0.71, bz), Vector3(0.84, 0.035, 0.05), "iron")
		_box(xf, Vector3(-0.47, 0.5, bz), Vector3(0.035, 0.5, 0.05), "iron")
		_box(xf, Vector3(0.47, 0.5, bz), Vector3(0.035, 0.5, 0.05), "iron")
	# a tow rope
	_cyl(xf, Vector3(-0.5, 0.2, half + 0.4), Vector3(-0.2, 0.05, half + 1.3), 0.02, "rope", 5, true)
	_cyl(xf, Vector3(0.5, 0.2, half + 0.4), Vector3(0.2, 0.05, half + 1.3), 0.02, "rope", 5, true)
	_cyl(xf, Vector3(-0.28, 0.05, half + 1.3), Vector3(0.28, 0.05, half + 1.3), 0.025, "aged", 6, true)
	_shapes.append([xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0)), Vector3(1.4, 0.8, 3.2)])


## A chopping block with felling axes bitten into it, split logs and chips around.
func _chop_block(lx: float, lz: float, phi: float, axes := 2) -> void:
	var xf := _piece(lx, lz, phi)
	var h := 0.52
	_log(xf, Vector3(0, -0.04, 0), Vector3(0, h, 0), 0.3, "bark", 11)
	_box(xf, Vector3(0.0, h - 0.005, 0.0), Vector3(0.04, 0.01, 0.36), "dark", Basis(Vector3.UP, 0.6))
	if axes >= 1:
		_axe(xf, Vector3(-0.18, h + 0.62, 0.38), Vector3(-0.1, h + 0.02, 0.0), Vector3(0, 0.0, -1.0))
	if axes >= 2:
		_axe(xf, Vector3(0.2, h + 0.66, -0.3), Vector3(0.12, h + 0.02, 0.05), Vector3(0, 0, 1.0))
	_chips(xf, Vector3(0, 0, 0), 1.3, 14)
	_dust(xf, Vector3(0, 0, 0), 0.7)
	# split billets lying about
	for i in 7:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(0.5, 1.2)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		p.y = _gy(xf, p) + 0.1
		_split(xf, p, _rng.randf() * TAU, PI * 0.5, 0.11, _rng.randf_range(0.3, 0.5))
	# a few standing on end waiting to be split
	for i in 2:
		var a := 2.0 + i * 1.7
		var p := Vector3(cos(a) * 0.75, 0, sin(a) * 0.75)
		p.y = _gy(xf, p)
		_log(xf, p, p + Vector3(0, 0.38, 0), 0.15, "bark", 8)


## A log lying half split: a dark crack, two wedges driven in, the mallet beside it.
func _split_log(lx: float, lz: float, phi: float) -> void:
	var xf := _piece(lx, lz, phi)
	var gy := _gy(xf, Vector3(0, 0, 0))
	_log(xf, Vector3(-0.85, 0.22 + gy, 0), Vector3(0.85, 0.22 + gy, 0), 0.22, "bark", 9)
	_box(xf, Vector3(0.28, 0.43 + gy, 0.0), Vector3(1.0, 0.02, 0.05), "dark")
	_wedge(xf, Vector3(0.1, 0.48 + gy, 0.0), 0.0, 0.0)
	_wedge(xf, Vector3(0.55, 0.47 + gy, 0.0), 0.15, 0.0)
	_mallet(xf, Vector3(-0.2, 0.04 + gy, 0.55), 0.7)
	_wedge(xf, Vector3(0.35, 0.05 + gy, -0.5), 0.8, 1.45)
	_chips(xf, Vector3(0, 0, 0), 1.1, 6)
	_shapes.append([xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.22 + gy, 0)), Vector3(1.8, 0.44, 0.46)])


## A rope lashing round a pole at a (piece space), the pole running along `axis`.
func _lash(xf: Transform3D, at: Vector3, axis: Vector3, r: float) -> void:
	_cyl(xf, at - axis * 0.035, at + axis * 0.035, r * 1.3, "rope", 7, true)


## The woodcutters' lean-to: peeled poles, open front facing the lane, a shingled roof of bark slabs
## with a patched scrap of canvas, a stake wall at the back with the tools hung on it.
func _lean_to(lx: float, lz: float) -> void:
	var xf := _piece(lx, lz, 0.0)
	var hw := 2.5       # half width
	var zf := 1.5       # front posts (toward the lane)
	var zb := -1.5      # rear posts
	var hf := 2.5
	var hb := 1.55
	var posts := [[-hw, zf, hf], [hw, zf, hf], [-hw, zb, hb], [hw, zb, hb]]
	for p in posts:
		var gy := _gy(xf, Vector3(p[0], 0, p[1]))
		var top := Vector3(p[0], p[2], p[1])
		_log(xf, Vector3(p[0], gy - 0.2, p[1]), top, 0.1, "fresh" if p[1] > 0.0 else "aged", 8)
		_lash(xf, top - Vector3(0, 0.1, 0), Vector3.UP, 0.1)
		_shapes.append([xf * Transform3D(Basis.IDENTITY, Vector3(p[0], p[2] * 0.5 - 0.1, p[1])), Vector3(0.26, p[2] + 0.2, 0.26)])
	# a middle front post, leaning a little, as an outlaw-built shed would have
	var mx := 0.1
	var gym := _gy(xf, Vector3(mx, 0, zf + 0.05))
	_log(xf, Vector3(mx, gym - 0.2, zf + 0.05), Vector3(mx + 0.06, hf - 0.02, zf), 0.085, "fresh", 7)
	# wall plates (round poles) front and back
	_log(xf, Vector3(-hw - 0.35, hf + 0.06, zf), Vector3(hw + 0.35, hf + 0.06, zf), 0.09, "fresh", 8)
	_log(xf, Vector3(-hw - 0.2, hb + 0.06, zb), Vector3(hw + 0.2, hb + 0.06, zb), 0.09, "aged", 8)
	# rafters: rough round poles from the front plate down to the back, each lashed at the plates
	var rb_pt := Vector2(hb + 0.14, zb - 0.35)   # (y, z) low end
	var rf_pt := Vector2(hf + 0.14, zf + 0.45)   # high end
	var n := 7
	for i in n:
		var x := -hw - 0.15 + i * (2 * hw + 0.3) / (n - 1)
		_cyl(xf, Vector3(x, rf_pt.x, rf_pt.y), Vector3(x, rb_pt.x, rb_pt.y), 0.05, "aged", 6, true)
		_lash(xf, Vector3(x, hf + 0.1, zf), Vector3(0, 0, 1), 0.05)
		_lash(xf, Vector3(x, hb + 0.1, zb), Vector3(0, 0, 1), 0.05)
	# battens across the rafters
	var sl := rf_pt - rb_pt
	var ang := atan2(sl.x, sl.y)
	var nrm := Vector3(0, sl.y, -sl.x).normalized()
	var slen := sl.length()
	for k in 6:
		var t := (k + 0.5) / 6.0
		var c2 := rb_pt.lerp(rf_pt, t)
		_cyl(xf, Vector3(-hw - 0.3, c2.x + 0.06, c2.y), Vector3(hw + 0.3, c2.x + 0.06, c2.y), 0.03, "grey", 5, true)
	# the roof: rows of overlapping bark slabs, lowest first, each a little proud of the one above
	var rows := 6
	for r in rows:
		var t := (r + 0.6) / float(rows)
		var c2 := rb_pt.lerp(rf_pt, t)
		var ctr := Vector3(0, c2.x, c2.y) + nrm * (0.09 + 0.012 * r)
		var nx := 7
		for i in nx:
			var x := -hw - 0.2 + (i + 0.5) * (2 * hw + 0.4) / nx + _rng.randf_range(-0.07, 0.07)
			var rbas := Basis(Vector3.RIGHT, -ang - 0.07) * Basis(Vector3.UP, _rng.randf_range(-0.07, 0.07))
			var mat := "aged" if _rng.randf() < 0.55 else ("fresh" if _rng.randf() < 0.4 else "bark")
			_box(xf, ctr + Vector3(x, _rng.randf_range(-0.01, 0.02), _rng.randf_range(-0.04, 0.04)), Vector3(_rng.randf_range(0.6, 0.78), 0.045, slen / rows * 1.55), mat, rbas)
	_shapes.append([xf * Transform3D(Basis(Vector3.RIGHT, -ang), Vector3(0, (hf + hb) * 0.5 + 0.2, (zf + zb) * 0.5 - 0.0)), Vector3(2 * hw + 0.8, 0.16, slen)])
	# the patch: a scrap of old canvas pegged over the right half of the roof, weighted with poles
	var cc := rb_pt.lerp(rf_pt, 0.55)
	var cbas := Basis(Vector3.RIGHT, -ang)
	_box(xf, Vector3(1.35, cc.x, cc.y) + nrm * 0.2, Vector3(1.9, 0.02, slen * 0.52), "burlap", cbas * Basis(Vector3.UP, -0.05))
	for hz in [0.38, 0.78]:
		var c3 := rb_pt.lerp(rf_pt, hz)
		var yy := Vector3(0, c3.x, c3.y) + nrm * 0.26
		_cyl(xf, yy + Vector3(0.4, 0, 0), yy + Vector3(2.35, 0, 0), 0.04, "fresh", 6, true)
	# a ridge of brush along the high front edge
	for i in 9:
		var x := -hw - 0.1 + i * (2 * hw + 0.2) / 8.0
		_box(xf, Vector3(x, hf + 0.27, zf + 0.4), Vector3(0.62, 0.1, 0.35), "thatch", Basis(Vector3.RIGHT, -ang) * Basis(Vector3.UP, _rng.randf_range(-0.3, 0.3)))
	# the back wall: stakes driven in side by side, two lashed rails
	var sx := -hw
	var wi := 0
	while sx <= hw + 0.001:
		var gy := _gy(xf, Vector3(sx, 0, zb - 0.02))
		var hgt := hb + 0.02 + _rng.randf_range(-0.12, 0.0)
		_cyl(xf, Vector3(sx, gy - 0.1, zb - 0.03), Vector3(sx, hgt, zb - 0.03), 0.055, "fresh" if wi % 3 == 0 else "aged", 6, true)
		sx += 0.2
		wi += 1
	for ry2 in [0.5, 1.2]:
		_cyl(xf, Vector3(-hw, ry2, zb + 0.04), Vector3(hw, ry2, zb + 0.04), 0.04, "fresh", 6, true)
	_shapes.append([xf * Transform3D(Basis.IDENTITY, Vector3(0, hb * 0.5, zb - 0.02)), Vector3(2 * hw, hb, 0.2)])
	# the left side closed with stakes too, running back to front for half the depth
	var sz := zb
	while sz < 0.0:
		var gy := _gy(xf, Vector3(-hw, 0, sz))
		_cyl(xf, Vector3(-hw, gy - 0.1, sz), Vector3(-hw, lerpf(hb, hf, (sz - zb) / (zf - zb)) - 0.05, sz), 0.055, "aged" if int(sz * 5.0) % 2 == 0 else "fresh", 6, true)
		sz += 0.2
	_shapes.append([xf * Transform3D(Basis.IDENTITY, Vector3(-hw, 0.7, zb * 0.5 - 0.1)), Vector3(0.2, 1.4, 1.4)])
	# the tool wall: a peg rail across the stakes, the tools hung on it
	var ry := 1.15
	_cyl(xf, Vector3(-hw + 0.3, ry, zb + 0.12), Vector3(hw - 0.3, ry, zb + 0.12), 0.03, "dark", 6, true)
	for px in [-1.9, -1.45, -0.9, -0.35, 0.2, 0.75, 1.4]:
		_box(xf, Vector3(px, ry, zb + 0.07), Vector3(0.06, 0.06, 0.1), "dark")
	_axe(xf, Vector3(-1.9, 0.5, zb + 0.2), Vector3(-1.9, 1.3, zb + 0.2), Vector3(0, 0, 1))
	_axe(xf, Vector3(-1.45, 0.5, zb + 0.2), Vector3(-1.4, 1.35, zb + 0.2), Vector3(0, 0, 1))
	_adze(xf, Vector3(-0.9, 0.5, zb + 0.2), Vector3(-0.9, 1.2, zb + 0.2), Vector3(0, 0, 1))
	_froe(xf, Vector3(-0.35, 0.65, zb + 0.2), Vector3(-0.35, 1.2, zb + 0.2), Vector3(0, 0, 1))
	_maul(xf, Vector3(0.2, 0.5, zb + 0.2), Vector3(0.2, 1.25, zb + 0.2), Vector3(0, 0, 1))
	# a coil of rope on the peg at the right
	_cyl(xf, Vector3(0.75, ry - 0.2, zb + 0.14), Vector3(0.75, ry - 0.2, zb + 0.26), 0.17, "rope", 9, true)
	# a leather bag slung on the last peg
	_box(xf, Vector3(1.4, ry - 0.2, zb + 0.18), Vector3(0.22, 0.3, 0.12), "burlap")
	# inside: a stump to sit on, a rolled blanket, scattered shavings
	_dust(xf, Vector3(0.7, 0, -0.4), 1.7)
	_log(xf, Vector3(1.7, _gy(xf, Vector3(1.7, 0, -0.5)) - 0.03, -0.5), Vector3(1.7, 0.42, -0.5), 0.2, "bark", 9)
	_cyl(xf, Vector3(-2.2, 0.17, -0.2), Vector3(-2.2, 0.17, 0.7), 0.15, "burlap", 7, true)
	# chopped kindling stacked against the right front post
	for r in 3:
		for i in 4 - r:
			_cyl(xf, Vector3(hw - 0.5 + i * 0.16 + r * 0.08, 0.1 + r * 0.14, 0.2), Vector3(hw - 0.5 + i * 0.16 + r * 0.08, 0.1 + r * 0.14, 1.1), 0.065, "bark", 6, true)
	_chips(xf, Vector3(0, 0, 0.3), 2.8, 12)


# ------------------------------------------------------------------ sites

func _site_a() -> bool:
	_start_site(SITE_A)
	# everything within about 6.5 m of the site centre (the felling keep-clear circle is 7 m)
	_lean_to(0.0, -3.0)
	if not await _tick(): return false
	_trestle_saw(-2.4, 1.4, 0.0)
	_beam_stack(-4.5, -1.8, PI * 0.5)
	if not await _tick(): return false
	_sled(2.2, 3.4, -PI * 0.5 + 0.3)
	_cart(-4.1, 3.5, PI * 0.5)
	if not await _tick(): return false
	_horse(0.9, 1.5, 0.25, true)
	_horse(-0.7, 0.0, -0.15, false)
	_coil(2.6, -0.5)
	if not await _tick(): return false
	_chop_block(4.0, 0.6, 0.0, 2)
	_split_log(3.9, -2.2, 0.5)
	if not await _tick(): return false
	# a few felled-limb offcuts at the back right
	for i in 5:
		var xf := _piece(3.3 + _rng.randf_range(-0.4, 0.5), -4.0 + _rng.randf_range(-0.4, 0.4), _rng.randf() * TAU)
		_log(xf, Vector3(0, 0.07, 0), Vector3(0, 0.07, _rng.randf_range(0.8, 1.1)), 0.07, "bark", 6)
	return true


func _site_b() -> bool:
	_start_site(SITE_B)
	_chop_block(-0.3, -0.2, 0.3, 1)
	_split_log(-1.1, -1.5, -0.4)
	if not await _tick(): return false
	_horse(1.5, -0.6, 0.6, false)
	# a pile of billets
	var xf := _piece(1.6, -1.8, 0.2)
	for r in 3:
		for i in 4 - r:
			_cyl(xf, Vector3(-0.3 + i * 0.2 + r * 0.1, 0.1 + r * 0.17, -0.4), Vector3(-0.3 + i * 0.2 + r * 0.1, 0.1 + r * 0.17, 0.4), 0.09, "bark", 6, true)
	var wx := _piece(0.9, 0.4, 0.0)
	_wedge(wx, Vector3(0, 0.07, 0), 0.4, 1.45)
	_wedge(wx, Vector3(0.2, 0.07, 0.15), 1.2, 1.45)
	return true


## A coil of hemp rope lying on the ground, dark and weathered.
func _coil(lx: float, lz: float) -> void:
	var xf := _piece(lx, lz, 0.0)
	var g := _gy(xf, Vector3.ZERO)
	for i in 4:
		var r := 0.3 - i * 0.012
		_cyl(xf, Vector3(0, g + 0.03 + i * 0.055, 0), Vector3(0, g + 0.075 + i * 0.055, 0), r, "hemp", 10, true)
	_cyl(xf, Vector3(0, g + 0.03, 0), Vector3(0, g + 0.3, 0), 0.12, "dark", 8, true)
	# the loose end trailing off
	_cyl(xf, Vector3(0.28, g + 0.04, 0.0), Vector3(0.8, g + 0.03, 0.25), 0.02, "hemp", 5, true)


## Hideout library pieces that fit the yard.
func _scenes() -> void:
	var items := [
		["Storage_Containers/barrel_water", SITE_A, 3.4, -2.8, 0.0, 1.0],
		["Mining_Equipment/broken_tools", SITE_A, -1.2, -2.7, 0.5, 1.0],
	]
	for it in items:
		var ps := load("res://assets/hideout/%s.scn" % it[0]) as PackedScene
		if ps == null:
			continue
		var n := ps.instantiate() as Node3D
		add_child(n)
		_origin = it[1]
		_start_site(it[1])
		var p := _w(it[2], it[3])
		_check_lane(p)
		n.position = Vector3(p.x, terrain.height_at(p.x, p.y) - 0.02, p.y)
		n.rotation.y = _frame_yaw + float(it[4])
		n.scale = Vector3.ONE * float(it[5] if float(it[5]) > 0.0 else 1.0)
