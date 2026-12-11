extends Node3D
## Tithelands overhaul round 4, item B: small life (owner: life, environment-artist).
## Little brown birds hop by hedges and walls, flit between them and flush when a player comes near; moths circle the night
## lanterns; flies swirl over the camp's burned ground and the troughs; a few rabbits graze at the field edges and bolt into
## the hedge; leaves drift down under the great oak and the green's trees.
## Local-only visuals: each machine reads its own camera and its own players, nothing is synced, no RPCs, no collision, no
## sounds (the sound owner connects to `flushed`), fixed seeds, skipped in headless and in the Gullet (DayNight.cave > 0.5).
## Cost: five MultiMeshInstance3D (birds, rabbits, moths, flies, leaves), shared materials, so at most 5 draw calls. Moths,
## flies and leaves are moved by vertex shaders (no per-frame script work); only the ~16 birds and ~5 rabbits near the
## camera run script, and only every frame when they are within UPDATE_RANGE.
## Plan: docs/tithelands_overhaul/ROUND4_PLAN.md (2, 3.B, 4).

const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const LightsData := preload("res://levels/tithelands/overhaul/lights_data.gd")

@export var terrain: ZoneTerrain
## Tests can switch the "player comes near" scare off to photograph the animals at rest.
@export var flush_enabled := true

## Problems found by KeepOut.check for the placed spots (read by tests/tithe_overhaul_check.gd).
var violations := PackedStringArray()

## A small-bird group lifted off (kind &"small_birds") or a rabbit bolted (&"rabbit"). The sound owner connects.
signal flushed(where: Vector3, kind: StringName)

# counts, for reports
var bird_count := 0
var group_count := 0
var rabbit_count := 0
var moth_count := 0
var fly_count := 0
var leaf_count := 0

const BIRD_FLUSH := 6.0
const RABBIT_FLUSH := 10.0
const UPDATE_RANGE := 90.0
const WATCH_EVERY := 0.15
const GREAT_OAK := Vector2(-10.0, 103.0)
const HEARTH := Vector2(40.0, 128.0)
## Where the flies swirl (thinly): [x, z, height above ground, radius]. Only the camp hearth and the scorched edge of the camp.
const FLY_SPOTS := [[44.0, 130.5, 0.9, 0.8], [54.0, 136.0, 0.8, 0.7]]
## Corridors nothing is placed in (first-view corridor and the road fly-through).
const CORRIDORS := [Rect2(-6.0, -42.0, 12.0, 128.0), Rect2(-6.0, 96.0, 12.0, 30.0)]

enum { GROUND, FLIGHT }
enum { GRAZE, SIT, BOLT, HIDDEN, RETURN }

class Bird:
	var pos := Vector3.ZERO
	var yaw := 0.0
	var mode := GROUND
	var hopping := false
	var t := 0.0
	var dur := 1.0
	var next := 1.0
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var arc := 0.0
	var peck := 0.0
	var phase := 0.0
	var delay := 0.0
	var tint := 1.0
	var idx := 0
	var scale := 1.35

class Group:
	var spots: Array[Vector2] = []
	var cur := 0
	var birds: Array[Bird] = []
	var center := Vector2.ZERO
	var flit_in := 30.0
	var cool := 0.0
	var vis := 0.0
	var rng := RandomNumberGenerator.new()

class Rabbit:
	var home := Vector2.ZERO
	var cover := Vector2.ZERO  # chosen when it bolts
	var pos := Vector3.ZERO
	var yaw := 0.0
	var state := GRAZE
	var t := 0.0
	var next := 3.0
	var hop_from := Vector2.ZERO
	var hop_to := Vector2.ZERO
	var hopping := false
	var hp := 0.0
	var pitch := 0.0
	var idx := 0
	var calm := false  # leaving without a scare (night, rain): walk off, no signal
	var rng := RandomNumberGenerator.new()

var _groups: Array[Group] = []
var _rabbits: Array[Rabbit] = []
var _hedge_pts := PackedVector2Array()  # cover for rabbits (hedge lines only)
var _built := false
var _clock := 0.0
var _watch_t := 0.0
var _watch: Array[Vector3] = []
var _dn: Node
var _day_ok := 0.0  # 1 by day and dry, for the birds
var _rabbit_ok := true
var _rain := 0.0
var _cave_off := false

var _bird_mm: MultiMesh
var _bird_mi: MultiMeshInstance3D
var _rabbit_mm: MultiMesh
var _rabbit_mi: MultiMeshInstance3D
var _moth_mi: MultiMeshInstance3D
var _fly_mi: MultiMeshInstance3D
var _leaf_mi: MultiMeshInstance3D
var _moth_mat: ShaderMaterial
var _fly_mat: ShaderMaterial
var _leaf_mat: ShaderMaterial
var _leaf_mm: MultiMesh
var _hidden_t := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0))


func _ready() -> void:
	add_to_group(&"ambient_life")
	set_process(false)
	if terrain == null or DisplayServer.get_name() == "headless":
		return
	assert(position == Vector3.ZERO, "OverhaulLife must sit at the zone origin")
	terrain.height_at(0, 0)
	_dn = get_parent().get_node_or_null("DayNight")
	_build.call_deferred()


func _ground(x: float, z: float) -> float:
	return terrain.height_at(x, z)


# ---- building ------------------------------------------------------------------------------------

func _build() -> void:
	# the tree scatters finish over a few frames: give them a moment
	for i in 10:
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	var rng := RandomNumberGenerator.new()
	rng.seed = 40404
	var lines := _hedge_lines()  # [PackedVector2Array resampled 2 m, is_hedge]
	_build_birds(rng, lines)
	_build_rabbits(rng)
	_build_moths(rng)
	_build_flies(rng)
	_build_leaves(rng)
	_built = true
	set_process(true)
	print("OverhaulLife: %d birds in %d groups, %d rabbits, %d moths, %d flies, %d leaves, %d keep-out problems, %d ms" % [bird_count, group_count, rabbit_count, moth_count, fly_count, leaf_count, violations.size(), Time.get_ticks_msec() - t0])


func _new_mmi(mesh: Mesh, mat: Material, count: int, custom: bool, colors := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = count
	mm.custom_aabb = AABB(Vector3(-220, -30, -120), Vector3(440, 80, 330))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)
	return mi


## Hedge lines H1-H7 as r2_fields.gd defines them, plus the field walls, resampled every 2 m.
func _hedge_lines() -> Array:
	var raw: Array = []  # [pts, is_hedge]
	var land: Object = terrain.land
	raw.append([_road_side(2, 24.0, 52.0, Vector2(0, -1), 6.0), true])
	raw.append([_road_side(1, -43.0, -34.0, Vector2(0, -1), 4.8), true])
	raw.append([_road_side(1, -46.0, -37.0, Vector2(0, 1), 4.8), true])
	raw.append([_road_side(1, -70.0, -58.0, Vector2(1, 0), 4.9), true])
	raw.append([_road_side(1, -70.0, -58.0, Vector2(-1, 0), 4.9), true])
	for d in [[0, 1, 0.0, 1.0, 1.5], [2, 3, 0.0, 1.0, 1.5], [0, 2, 0.0, 1.0, 1.6], [1, 2, 0.0, 1.0, 1.6], [1, 1, 0.5, 1.0, 1.6], [3, 1, 0.0, 1.0, 1.7], [3, 2, 0.0, 1.0, 1.7]]:
		raw.append([_field_edge(d[0], d[1], d[2], d[3], d[4]), true])
	if land.get("walls") != null:
		for w in land.walls:
			raw.append([w.points as PackedVector2Array, false])
	var out: Array = []
	for r in raw:
		var pts: PackedVector2Array = r[0]
		if pts.size() < 2:
			continue
		var rs := _resample(pts, 2.0)
		if rs.size() < 3:
			continue
		out.append([rs, r[1]])
		if r[1]:
			_hedge_pts.append_array(rs)
	return out


func _road_side(road: int, x0: float, x1: float, hint: Vector2, off: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if terrain.roads.size() <= road:
		return out
	var line: PackedVector2Array = terrain.roads[road]
	var lo := minf(x0, x1)
	var hi := maxf(x0, x1)
	for i in line.size():
		var p := line[i]
		if p.x < lo or p.x > hi:
			continue
		var a := line[maxi(i - 1, 0)]
		var b := line[mini(i + 1, line.size() - 1)]
		var n := (b - a).normalized().orthogonal()
		if n.dot(hint) < 0.0:
			n = -n
		out.append(p + n * off)
	if out.size() > 1 and out[0].x > out[out.size() - 1].x:
		out.reverse()
	return out


func _field_edge(f: int, e: int, t0: float, t1: float, off: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var fields: Array = terrain.land.fields
	if fields.size() <= f:
		return out
	var poly: PackedVector2Array = fields[f].poly
	var a := poly[e % poly.size()]
	var b := poly[(e + 1) % poly.size()]
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	var n := (b - a).normalized().orthogonal()
	if n.dot((a + b) * 0.5 - c) < 0.0:
		n = -n
	var steps := maxi(2, int(a.distance_to(b) * absf(t1 - t0)))
	for i in steps + 1:
		out.append(a.lerp(b, lerpf(t0, t1, float(i) / steps)) + n * off)
	return out


func _resample(pts: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	var carry := 0.0
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var seg := a.distance_to(b)
		var s := step - carry
		while s <= seg:
			out.append(a.lerp(b, s / maxf(seg, 0.0001)))
			s += step
		carry = seg - (s - step)
	return out


## Open ground that is fine for an animal: off the roads and lanes, out of the intro corridors, away from the camp and the
## enemy posts, outside buildings and shrines (KeepOut).
func _ground_ok(p: Vector2, enemy_gap: float, camp_gap: float) -> bool:
	for r in CORRIDORS:
		if (r as Rect2).has_point(p):
			return false
	var rd := KeepOut.road_distances(terrain, Rect2(p.x - 0.5, p.y - 0.5, 1.0, 1.0))
	if rd.x < 5.5 or rd.y < 3.5 or rd.z < 2.5:
		return false
	if p.distance_to(HEARTH) < camp_gap:
		return false
	var c := KeepOut.context(get_parent(), terrain)
	for e in c.enemies:
		if p.distance_to(e) < enemy_gap:
			return false
	for g in c.gates:
		if p.distance_to(g) < 3.0:
			return false
	var pos := Vector3(p.x, _ground(p.x, p.y), p.y)
	var v := KeepOut.check(get_parent() as Node3D, terrain, pos, AABB(pos + Vector3(-0.2, 0.0, -0.2), Vector3(0.4, 0.2, 0.4)), false, "")
	return v.is_empty()


# ---- meshes ----------------------------------------------------------------------------------------

## A chunky flat-shaded ellipsoid (6 segments, 4 rings) added to `st` as separate triangles.
func _blob(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, segs := 6, rings := 4) -> void:
	var grid: Array = []
	for i in rings + 1:
		var lat := PI * float(i) / rings
		var row: Array = []
		for j in segs:
			var lon := TAU * float(j) / segs
			row.append(c + Vector3(sin(lat) * cos(lon) * r.x, cos(lat) * r.y, sin(lat) * sin(lon) * r.z))
		grid.append(row)
	for i in rings:
		for j in segs:
			var j2 := (j + 1) % segs
			var p00: Vector3 = grid[i][j]
			var p01: Vector3 = grid[i][j2]
			var p10: Vector3 = grid[i + 1][j]
			var p11: Vector3 = grid[i + 1][j2]
			var shade := 0.8 + 0.2 * clampf(float(rings - i) / rings, 0.0, 1.0)  # a little lighter on top
			var cc := Color(col.r * shade, col.g * shade, col.b * shade, 0.0)
			if i > 0:
				_tri(st, p00, p10, p01, cc)
			if i < rings - 1:
				_tri(st, p01, p10, p11, cc)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)


## A sparrow-sized bird, brown, pointing to -Z. Wings are the vertices with colour alpha 1 (the shader folds and flaps them).
func _bird_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var back := Color(0.26, 0.17, 0.09)
	var belly := Color(0.52, 0.42, 0.28)
	_blob(st, Vector3(0, 0.075, 0.0), Vector3(0.06, 0.055, 0.1), back)
	_blob(st, Vector3(0, 0.062, -0.01), Vector3(0.05, 0.04, 0.085), belly, 5, 3)
	_blob(st, Vector3(0, 0.12, -0.085), Vector3(0.042, 0.04, 0.045), Color(0.45, 0.34, 0.24))
	# beak, tail
	_tri(st, Vector3(-0.012, 0.118, -0.12), Vector3(0.012, 0.118, -0.12), Vector3(0, 0.112, -0.17), Color(0.5, 0.42, 0.2))
	_tri(st, Vector3(-0.025, 0.085, 0.07), Vector3(0.025, 0.085, 0.07), Vector3(0, 0.07, 0.2), Color(0.3, 0.23, 0.16))
	var wing := Color(0.3, 0.23, 0.16, 1.0)
	for s in [-1.0, 1.0]:
		_tri(st, Vector3(s * 0.04, 0.1, -0.04), Vector3(s * 0.05, 0.1, 0.07), Vector3(s * 0.16, 0.1, 0.04), wing)
		_tri(st, Vector3(s * 0.04, 0.1, -0.04), Vector3(s * 0.16, 0.1, 0.04), Vector3(s * 0.15, 0.1, -0.03), Color(0.34, 0.26, 0.18, 1.0))
	st.generate_normals()
	return st.commit()


## A brown hare (the "rabbit" nodes and signal kind keep their names), long ears with dark tips, long legs, pointing to -Z.
func _rabbit_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fur := Color(0.5, 0.3, 0.14)
	var dark := Color(0.36, 0.2, 0.09)
	_blob(st, Vector3(0, 0.13, 0.0), Vector3(0.09, 0.1, 0.21), Color(0.55, 0.33, 0.15))
	_blob(st, Vector3(0, 0.14, 0.1), Vector3(0.115, 0.115, 0.13), dark)
	_blob(st, Vector3(0, 0.2, -0.16), Vector3(0.065, 0.065, 0.085), Color(0.56, 0.36, 0.18))
	_blob(st, Vector3(0, 0.185, -0.235), Vector3(0.03, 0.028, 0.03), Color(0.5, 0.42, 0.32), 5, 3)
	for s in [-1.0, 1.0]:
		_blob(st, Vector3(s * 0.04, 0.36, -0.12), Vector3(0.02, 0.12, 0.013), dark, 5, 3)
		_blob(st, Vector3(s * 0.045, 0.47, -0.11), Vector3(0.018, 0.04, 0.011), Color(0.12, 0.1, 0.08), 5, 3)
		_blob(st, Vector3(s * 0.09, 0.04, -0.1), Vector3(0.03, 0.04, 0.07), dark, 5, 3)  # forefeet
	_blob(st, Vector3(0, 0.17, 0.235), Vector3(0.045, 0.045, 0.04), Color(0.82, 0.78, 0.7), 5, 3)
	st.generate_normals()
	return st.commit()


func _animal_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 col;
void vertex() {
	float open = INSTANCE_CUSTOM.x;
	float ph = INSTANCE_CUSTOM.y;
	col = COLOR.rgb * INSTANCE_CUSTOM.z;
	if (COLOR.a > 0.5) {
		float side = sign(VERTEX.x);
		VERTEX.x *= mix(0.25, 1.0, open);
		VERTEX.y += abs(VERTEX.x) * sin(TIME * 40.0 + ph) * open * 1.1 - (1.0 - open) * abs(VERTEX.x) * 0.2;
	}
}
void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


# ---- small birds -------------------------------------------------------------------------------------

func _build_birds(rng: RandomNumberGenerator, lines: Array) -> void:
	# candidate clusters: 4 spots 8 m apart along one side of a hedge or wall, 1.2 m off its line
	var clusters: Array = []
	var focus := Vector2(-5.0, 105.0)
	for li in lines.size():
		var pts: PackedVector2Array = lines[li][0]
		for side in [-1.0, 1.0]:
			var run: Array[Vector2] = []
			var s := 0
			while s < pts.size() - 1:
				var tan := (pts[mini(s + 1, pts.size() - 1)] - pts[maxi(s - 1, 0)]).normalized()
				var p: Vector2 = pts[s] + tan.orthogonal() * side * 1.25
				if _ground_ok(p, 8.0, 14.0):
					run.append(p)
				else:
					run.clear()
				if run.size() == 3:
					clusters.append({"spots": run.duplicate(), "key": run[1].distance_to(focus) + rng.randf() * 25.0})
					run.clear()
				s += 3
	clusters.sort_custom(func(a, b): return a.key < b.key)
	var picked: Array = []
	for c in clusters:
		var ctr: Vector2 = c.spots[1]
		var near := false
		for q in picked:
			if q.center.distance_to(ctr) < 22.0:
				near = true
				break
		if near:
			continue
		c["center"] = ctr
		picked.append(c)
		if picked.size() >= 5:
			break
	var total := 0
	for c in picked:
		var g := Group.new()
		g.rng.seed = 7000 + _groups.size() * 31
		g.center = c.center
		for sp in c.spots:
			g.spots.append(sp)
			var pos := Vector3(sp.x, _ground(sp.x, sp.y), sp.y)
			violations.append_array(KeepOut.check(get_parent() as Node3D, terrain, pos, AABB(pos + Vector3(-0.2, 0.0, -0.2), Vector3(0.4, 0.2, 0.4)), false, ""))
		g.cur = g.rng.randi() % g.spots.size()
		g.flit_in = g.rng.randf_range(12.0, 40.0)
		var n := g.rng.randi_range(2, 4)
		for i in n:
			var b := Bird.new()
			b.idx = total
			total += 1
			b.phase = g.rng.randf() * 20.0
			b.tint = g.rng.randf_range(0.85, 1.12)
			b.yaw = g.rng.randf() * TAU
			var off := Vector2(g.rng.randf_range(-1.0, 1.0), g.rng.randf_range(-1.0, 1.0)) * 0.9
			var sp: Vector2 = g.spots[g.cur] + off
			b.pos = Vector3(sp.x, _ground(sp.x, sp.y), sp.y)
			b.next = g.rng.randf_range(0.2, 2.5)
			g.birds.append(b)
		_groups.append(g)
	group_count = _groups.size()
	bird_count = total
	_bird_mi = _new_mmi(_bird_mesh(), _animal_material(), maxi(total, 1), true)
	_bird_mm = _bird_mi.multimesh
	for i in _bird_mm.instance_count:
		_bird_mm.set_instance_transform(i, _hidden_t)
		_bird_mm.set_instance_custom_data(i, Color(0, 0, 1, 0))
	_bird_mi.visible = total > 0


func _write_bird(b: Bird, vis: float) -> void:
	if vis <= 0.001:
		_bird_mm.set_instance_transform(b.idx, _hidden_t)
		return
	var basis := Basis(Vector3.UP, b.yaw)
	var open := 0.0
	if b.mode == FLIGHT and b.delay <= 0.0:
		var u := clampf(b.t / b.dur, 0.0, 1.0)
		basis = basis * Basis(Vector3.RIGHT, 0.35 * cos(PI * u))
		open = 1.0
	elif b.peck > 0.0:
		basis = basis * Basis(Vector3.RIGHT, -0.6 * b.peck)
	basis = basis.scaled(Vector3.ONE * vis * b.scale)
	_bird_mm.set_instance_transform(b.idx, Transform3D(basis, b.pos))
	_bird_mm.set_instance_custom_data(b.idx, Color(open, b.phase, b.tint, 0.0))


func _fly_group(g: Group, dest: int, flush: bool, from: Vector3) -> void:
	g.cur = dest
	var sp: Vector2 = g.spots[dest]
	var first := true
	for b in g.birds:
		var off := Vector2(g.rng.randf_range(-1.0, 1.0), g.rng.randf_range(-1.0, 1.0)) * 0.9
		var e := sp + off
		b.a = b.pos
		b.b = Vector3(e.x, _ground(e.x, e.y), e.y)
		var dist := Vector2(b.a.x, b.a.z).distance_to(e)
		b.mode = FLIGHT
		b.hopping = false
		b.peck = 0.0
		b.t = 0.0
		b.dur = maxf(1.0, dist / (6.5 if flush else 5.0)) * g.rng.randf_range(0.9, 1.15)
		b.arc = (2.6 if flush else 1.1) * g.rng.randf_range(0.8, 1.2)
		b.delay = (0.0 if first else g.rng.randf_range(0.03, 0.35)) if flush else g.rng.randf_range(0.0, 0.4)
		first = false
		var d := e - Vector2(b.a.x, b.a.z)
		if d.length() > 0.05:
			b.yaw = atan2(-d.x, -d.y)
	if flush:
		g.cool = 6.0
		var mid := Vector3(g.center.x, _ground(g.center.x, g.center.y) + 0.5, g.center.y)
		if g.birds.size() > 0:
			mid = g.birds[0].pos
		flushed.emit(mid, &"small_birds")
	g.flit_in = g.rng.randf_range(20.0, 50.0)


func _update_group(g: Group, delta: float, cpos: Vector3) -> void:
	var want := _day_ok
	g.vis = move_toward(g.vis, want, delta / 1.5)
	if g.vis <= 0.001:
		for b in g.birds:
			_bird_mm.set_instance_transform(b.idx, _hidden_t)
		return
	g.cool = maxf(g.cool - delta, 0.0)
	var grounded := true
	for b in g.birds:
		if b.mode == FLIGHT:
			grounded = false
	# flush: a watcher close to any bird on the ground
	if grounded and flush_enabled and g.cool <= 0.0 and want > 0.5:
		for w in _watch:
			var hit := false
			for b in g.birds:
				if Vector2(b.pos.x - w.x, b.pos.z - w.z).length() < BIRD_FLUSH and absf(b.pos.y - w.y) < 6.0:
					hit = true
					break
			if hit:
				var best := g.cur
				var far := -1.0
				for k in g.spots.size():
					var d: float = 1000.0
					for w2 in _watch:
						d = minf(d, g.spots[k].distance_to(Vector2(w2.x, w2.z)))
					if k != g.cur and d > far:
						far = d
						best = k
				_fly_group(g, best, true, w)
				grounded = false
				break
	# a short flit to the next spot now and then
	if grounded and want > 0.5:
		g.flit_in -= delta
		if g.flit_in <= 0.0:
			var dest := (g.cur + (1 if g.rng.randf() < 0.5 else g.spots.size() - 1)) % g.spots.size()
			var clear := true
			for w in _watch:
				if g.spots[dest].distance_to(Vector2(w.x, w.z)) < 9.0:
					clear = false
			if clear:
				_fly_group(g, dest, false, cpos)
			else:
				g.flit_in = 8.0
	for b in g.birds:
		if b.mode == FLIGHT:
			if b.delay > 0.0:
				b.delay -= delta
			else:
				b.t += delta
				var u := clampf(b.t / b.dur, 0.0, 1.0)
				var e := u * u * (3.0 - 2.0 * u)
				b.pos = b.a.lerp(b.b, e) + Vector3.UP * (sin(PI * u) * b.arc)
				if u >= 1.0:
					b.mode = GROUND
					b.pos = b.b
					b.next = g.rng.randf_range(0.3, 1.5)
					b.hopping = false
		else:
			b.next -= delta
			if b.hopping:
				b.t += delta
				var u2 := clampf(b.t / b.dur, 0.0, 1.0)
				b.pos = b.a.lerp(b.b, u2) + Vector3.UP * (sin(PI * u2) * 0.07)
				if u2 >= 1.0:
					b.hopping = false
					b.pos = b.b
					b.next = g.rng.randf_range(0.3, 2.2)
			elif b.next <= 0.0:
				if g.rng.randf() < 0.55:
					var sp: Vector2 = g.spots[g.cur] + Vector2(g.rng.randf_range(-1.0, 1.0), g.rng.randf_range(-1.0, 1.0)) * 1.0
					b.a = b.pos
					b.b = Vector3(sp.x, _ground(sp.x, sp.y), sp.y)
					b.hopping = true
					b.t = 0.0
					b.dur = 0.2
					var d := Vector2(b.b.x - b.a.x, b.b.z - b.a.z)
					if d.length() > 0.05:
						b.yaw = atan2(-d.x, -d.y)
				else:
					b.peck = 1.0
					b.next = g.rng.randf_range(0.5, 1.6)
					if g.rng.randf() < 0.3:
						b.yaw += g.rng.randf_range(-1.2, 1.2)
			if b.peck > 0.0:
				b.peck = maxf(b.peck - delta * 2.2, 0.0)
				if b.peck <= 0.0 and g.rng.randf() < 0.5:
					b.peck = 0.9
		_write_bird(b, g.vis)


# ---- rabbits -----------------------------------------------------------------------------------------

func _build_rabbits(rng: RandomNumberGenerator) -> void:
	var fields: Array = terrain.land.fields
	var cands: Array = []
	for f in [1, 2, 3]:
		if fields.size() <= f:
			continue
		var poly: PackedVector2Array = fields[f].poly
		var c := Vector2.ZERO
		for q in poly:
			c += q
		c /= poly.size()
		var found: Array[Vector2] = []
		for e in poly.size():
			var a := poly[e]
			var b := poly[(e + 1) % poly.size()]
			for tt in [0.3, 0.5, 0.7]:
				var edge: Vector2 = a.lerp(b, tt)
				var p: Vector2 = edge + (c - edge).normalized() * 3.0
				if Geometry2D.is_point_in_polygon(p, poly) and _ground_ok(p, 18.0, 28.0):
					found.append(p)
		# two per field, well apart
		var chosen: Array[Vector2] = []
		while found.size() > 0 and chosen.size() < 2:
			var p2: Vector2 = found.pop_at(rng.randi() % found.size())
			var ok := true
			for q in chosen:
				if q.distance_to(p2) < 14.0:
					ok = false
			if ok:
				chosen.append(p2)
		cands.append_array(chosen)
	var k := 0
	for p in cands:
		var r := Rabbit.new()
		r.idx = k
		k += 1
		r.rng.seed = 9100 + k * 17
		r.home = p
		r.pos = Vector3(p.x, _ground(p.x, p.y), p.y)
		r.yaw = r.rng.randf() * TAU
		r.next = r.rng.randf_range(1.0, 5.0)
		var pos := r.pos
		violations.append_array(KeepOut.check(get_parent() as Node3D, terrain, pos, AABB(pos + Vector3(-0.2, 0.0, -0.2), Vector3(0.4, 0.2, 0.4)), false, ""))
		_rabbits.append(r)
	rabbit_count = _rabbits.size()
	_rabbit_mi = _new_mmi(_rabbit_mesh(), _animal_material(), maxi(rabbit_count, 1), true)
	_rabbit_mm = _rabbit_mi.multimesh
	for i in _rabbit_mm.instance_count:
		_rabbit_mm.set_instance_transform(i, _hidden_t)
		_rabbit_mm.set_instance_custom_data(i, Color(0, 0, 1, 0))


func _write_rabbit(r: Rabbit) -> void:
	if r.state == HIDDEN:
		_rabbit_mm.set_instance_transform(r.idx, _hidden_t)
		return
	var basis := Basis(Vector3.UP, r.yaw) * Basis(Vector3.RIGHT, r.pitch)
	basis = basis.scaled(Vector3.ONE * 1.75)
	_rabbit_mm.set_instance_transform(r.idx, Transform3D(basis, r.pos))
	_rabbit_mm.set_instance_custom_data(r.idx, Color(0, 0, 1.0 - 0.06 * float(r.idx % 3), 0))


func _start_bolt(r: Rabbit, from: Vector3, calm: bool) -> void:
	var rp := Vector2(r.pos.x, r.pos.z)
	var away := (rp - Vector2(from.x, from.z)).normalized()
	if away.length() < 0.1:
		away = Vector2.RIGHT.rotated(r.rng.randf() * TAU)
	# cover: the nearest hedge point that is not toward the watcher
	var best := Vector2.ZERO
	var bd := 1.0e9
	var wp := Vector2(from.x, from.z)
	for hp in _hedge_pts:
		var d := rp.distance_to(hp)
		if d < 3.0 or d > 34.0:
			continue
		if hp.distance_to(wp) < rp.distance_to(wp) + 1.0:
			continue
		if d < bd:
			bd = d
			best = hp
	if bd > 1.0e8:
		best = rp + away * 14.0
	else:
		best += (best - rp).normalized() * 0.5  # a little into the hedge
	r.cover = best
	r.state = BOLT
	r.calm = calm
	r.hopping = false
	r.hp = 0.0
	if not calm:
		flushed.emit(r.pos, &"rabbit")


func _update_rabbit(r: Rabbit, delta: float) -> void:
	var present := _rabbit_ok
	var rp := Vector2(r.pos.x, r.pos.z)
	# scare
	if flush_enabled and (r.state == GRAZE or r.state == SIT or r.state == RETURN):
		for w in _watch:
			if rp.distance_to(Vector2(w.x, w.z)) < RABBIT_FLUSH and absf(r.pos.y - w.y) < 6.0:
				_start_bolt(r, w, false)
				break
	if not present and (r.state == GRAZE or r.state == SIT or r.state == RETURN):
		_start_bolt(r, r.pos + Vector3(r.rng.randf_range(-1, 1), 0, r.rng.randf_range(-1, 1)), true)
	rp = Vector2(r.pos.x, r.pos.z)
	match r.state:
		GRAZE, SIT:
			r.next -= delta
			if r.hopping:
				r.hp += delta / 0.22
				var u := clampf(r.hp, 0.0, 1.0)
				var p := r.hop_from.lerp(r.hop_to, u)
				r.pos = Vector3(p.x, _ground(p.x, p.y) + sin(PI * u) * 0.12, p.y)
				r.pitch = 0.2 * cos(PI * u)
				if u >= 1.0:
					r.hopping = false
					r.next = r.rng.randf_range(2.0, 6.0)
			else:
				if r.state == GRAZE:
					r.pitch = lerpf(r.pitch, -0.22 + 0.06 * sin(_clock * 6.0 + r.idx), minf(delta * 8.0, 1.0))  # head down, nibbling
				else:
					r.pitch = lerpf(r.pitch, 0.28, minf(delta * 6.0, 1.0))  # sat up, ears high
				if r.next <= 0.0:
					var roll := r.rng.randf()
					if roll < 0.3:
						r.state = SIT if r.state == GRAZE else GRAZE
						r.next = r.rng.randf_range(1.2, 3.0) if r.state == SIT else r.rng.randf_range(3.0, 7.0)
					else:
						var to: Vector2 = r.home + Vector2(r.rng.randf_range(-1.8, 1.8), r.rng.randf_range(-1.8, 1.8))
						if rp.distance_to(to) > 0.3:
							r.hop_from = rp
							r.hop_to = rp + (to - rp).limit_length(0.55)
							r.hopping = true
							r.hp = 0.0
							r.yaw = atan2(-(r.hop_to.x - rp.x), -(r.hop_to.y - rp.y))
							r.state = GRAZE
						else:
							r.next = 1.5
		BOLT:
			var to := r.cover
			var d := to - rp
			var speed := 2.4 if r.calm else 6.5
			var hop_len := 0.8 if r.calm else 1.6
			var step := minf(speed * delta, d.length())
			if d.length() > 0.01:
				var dir := d.normalized()
				var np := rp + dir * step
				r.yaw = atan2(-dir.x, -dir.y)
				r.hp += step / hop_len
				var u := fposmod(r.hp, 1.0)
				r.pos = Vector3(np.x, _ground(np.x, np.y) + sin(PI * u) * (0.12 if r.calm else 0.3), np.y)
				r.pitch = 0.3 * cos(PI * u)
			if d.length() <= 0.5:
				r.state = HIDDEN
				r.t = r.rng.randf_range(35.0, 80.0)
				r.pos = Vector3(r.cover.x, _ground(r.cover.x, r.cover.y), r.cover.y)
		HIDDEN:
			r.t -= delta
			if r.t <= 0.0 and present:
				var clear := true
				for w in _watch:
					if Vector2(w.x, w.z).distance_to(r.cover) < 14.0:
						clear = false
				if clear:
					r.state = RETURN
					r.hp = 0.0
					r.pos = Vector3(r.cover.x, _ground(r.cover.x, r.cover.y), r.cover.y)
					r.hop_from = r.cover
		RETURN:
			var d2 := r.home - rp
			var step2 := minf(1.6 * delta, d2.length())
			if d2.length() > 0.2:
				var dir2 := d2.normalized()
				var np2 := rp + dir2 * step2
				r.yaw = atan2(-dir2.x, -dir2.y)
				r.hp += step2 / 0.5
				var u3 := fposmod(r.hp, 1.0)
				r.pos = Vector3(np2.x, _ground(np2.x, np2.y) + sin(PI * u3) * 0.1, np2.y)
				r.pitch = 0.2 * cos(PI * u3)
			else:
				r.state = GRAZE
				r.next = r.rng.randf_range(2.0, 5.0)
	_write_rabbit(r)


# ---- moths, flies, leaves (vertex-shader animated) ---------------------------------------------------

func _speck_mesh(wing: float, col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		_tri(st, Vector3(0, 0, 0.0), Vector3(s * wing, 0, -wing * 0.7), Vector3(s * wing, 0, wing * 0.6), col)
	st.generate_normals()
	return st.commit()


func _build_moths(rng: RandomNumberGenerator) -> void:
	var spots: Array = []  # Vector3
	for e in LightsData.LIGHTS:
		var opts: Dictionary = e[5]
		if not opts.get("night", false) or not String(e[0]).to_lower().contains("lantern"):
			continue
		var lift: float = e[4] if float(e[4]) > 0.0 else 2.45
		var px: float = e[1]
		var pz: float = e[2]
		if String(e[0]).contains("LT04"):
			# the lantern hangs 0.85 m out along the arm (local +X, turned by the entry's yaw), 2.1 m up
			var yaw := deg_to_rad(float(e[3]))
			px += 0.85 * cos(yaw)
			pz -= 0.85 * sin(yaw)
			lift = 2.1
		spots.append(Vector3(px, _ground(e[1], e[2]) + lift, pz))
	# the camp lean-to lantern (a ground pool entry in the lights data, 46, 125.4)
	for pl in LightsData.POOLS:
		if pl[0] == "ground" and pl[4] == "lamp":
			var p := Vector2(pl[1], pl[2])
			var dup := false
			for s in spots:
				if Vector2(s.x, s.z).distance_to(p) < 3.0:
					dup = true
			if not dup:
				spots.append(Vector3(p.x, _ground(p.x, p.y) + 2.0, p.y))
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float fade = 0.0;
varying vec3 col;
void vertex() {
	float ph = INSTANCE_CUSTOM.x;
	float R = INSTANCE_CUSTOM.y;
	float sp = INSTANCE_CUSTOM.z;
	float a = TIME * sp + ph * 40.0;
	vec3 off = vec3(sin(a) * R + sin(a * 2.3 + ph * 9.0) * R * 0.4, sin(a * 1.7 + ph * 5.0) * R * 0.5 + sin(a * 0.6) * R * 0.3, cos(a * 0.83 + ph * 3.0) * R);
	float flap = cos(TIME * 26.0 + ph * 50.0);
	vec3 v = VERTEX;
	v.y += abs(v.x) * flap * 0.9;
	v.x *= 0.55 + 0.45 * abs(flap);
	VERTEX = v * fade + off;
	col = COLOR.rgb;
}
void fragment() {
	ALBEDO = col;
}
"""
	_moth_mat = ShaderMaterial.new()
	_moth_mat.shader = sh
	var per := 5
	var total := spots.size() * per
	_moth_mi = _new_mmi(_speck_mesh(0.05, Color(0.95, 0.9, 0.72)), _moth_mat, maxi(total, 1), true)
	var mm := _moth_mi.multimesh
	var k := 0
	for s in spots:
		for i in per:
			mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, s))
			mm.set_instance_custom_data(k, Color(rng.randf(), rng.randf_range(0.35, 0.8), rng.randf_range(2.2, 3.6), 0.0))
			k += 1
	moth_count = total
	_moth_mi.visible = false


func _build_flies(rng: RandomNumberGenerator) -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float fade = 0.0;
void vertex() {
	float ph = INSTANCE_CUSTOM.x;
	float R = INSTANCE_CUSTOM.y;
	float sp = INSTANCE_CUSTOM.z;
	float a = TIME * sp + ph * 60.0;
	// quick loops that change direction often
	vec3 off = vec3(sin(a) + sin(a * 2.7 + ph * 11.0) * 0.5, 0.45 * sin(a * 1.9 + ph * 7.0) + 0.2 * sin(a * 4.1), cos(a * 1.3 + ph * 5.0) + cos(a * 3.1) * 0.4) * R * 0.6;
	VERTEX = VERTEX * fade + off;
}
void fragment() {
	ALBEDO = vec3(0.14, 0.11, 0.08);
}
"""
	_fly_mat = ShaderMaterial.new()
	_fly_mat.shader = sh
	var per := 6
	var total := FLY_SPOTS.size() * per
	_fly_mi = _new_mmi(_speck_mesh(0.05, Color(0.1, 0.09, 0.08)), _fly_mat, total, true)
	var mm := _fly_mi.multimesh
	var k := 0
	for f in FLY_SPOTS:
		var c := Vector3(f[0], _ground(f[0], f[1]) + f[2], f[1])
		for i in per:
			mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, c))
			mm.set_instance_custom_data(k, Color(rng.randf(), f[3] * rng.randf_range(0.6, 1.2), rng.randf_range(3.0, 6.0), 0.0))
			k += 1
	fly_count = total
	_fly_mi.visible = false


## Trees that shed: the great oak and the broadleaves around the green and the road, read like r3_verges.gd does.
func _read_trees() -> Array:
	var out: Array = []
	var seen := {}
	for nn in ["Woods", "Oaks"]:
		var node := get_parent().get_node_or_null(nn)
		if node == null:
			continue
		for c in node.find_children("*", "CollisionShape3D", true, false):
			var cs := c as CollisionShape3D
			if cs == null or not (cs.shape is CapsuleShape3D):
				continue
			var gp := cs.global_position
			var rr := (cs.shape as CapsuleShape3D).radius
			var k := Vector2i(roundi(gp.x), roundi(gp.z))
			if seen.has(k):
				continue
			seen[k] = true
			if rr >= 0.3:
				out.append([Vector2(gp.x, gp.z), rr])
	return out


func _build_leaves(rng: RandomNumberGenerator) -> void:
	var picks: Array = [[GREAT_OAK, 7.5, 3.6, 6]]  # position, fall height, spread radius, leaves
	var focus := Vector2(-3.0, 100.0)
	var trees := _read_trees()
	trees.sort_custom(func(a, b): return a[0].distance_to(focus) < b[0].distance_to(focus))
	for t in trees:
		var p: Vector2 = t[0]
		if p.distance_to(GREAT_OAK) < 6.0 or p.distance_to(focus) > 70.0 or p.distance_to(HEARTH) < 22.0:
			continue
		var close := false
		for q in picks:
			if (q[0] as Vector2).distance_to(p) < 10.0:
				close = true
		var blocked := false
		for r in CORRIDORS:
			if (r as Rect2).grow(1.5).has_point(p):
				blocked = true
		if close or blocked:
			continue
		var rr: float = t[1]
		picks.append([p, clampf(4.5 + rr * 4.0, 5.0, 8.5), clampf(1.8 + rr * 2.2, 2.0, 3.4), 3])
		if picks.size() >= 6:
			break
	var total := 0
	for q in picks:
		total += int(q[3])
	var mesh := _leaf_mesh()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform float fade = 0.0;
uniform float wind = 0.3;
varying vec3 col;
void vertex() {
	float ph = INSTANCE_CUSTOM.x;
	float spd = INSTANCE_CUSTOM.y;
	float H = INSTANCE_CUSTOM.z;
	float R = INSTANCE_CUSTOM.w;
	float t = fract(TIME * spd + ph);
	float ang = ph * 43.98;
	vec2 base = vec2(cos(ang), sin(ang)) * R * (0.3 + 0.7 * fract(ph * 13.7));
	vec3 off = vec3(base.x + sin(TIME * 1.1 + ph * 40.0) * (0.35 + wind * 0.6) + wind * t * H * 0.4, 0.05 + H * (1.0 - t), base.y + cos(TIME * 0.9 + ph * 31.0) * 0.4);
	vec3 v = VERTEX;
	float tx = 0.9 * sin(TIME * 2.2 + ph * 50.0);
	v = vec3(v.x, v.y * cos(tx) - v.z * sin(tx), v.y * sin(tx) + v.z * cos(tx));
	float tz = 0.7 * cos(TIME * 1.9 + ph * 37.0);
	v = vec3(v.x * cos(tz) - v.y * sin(tz), v.x * sin(tz) + v.y * cos(tz), v.z);
	float a1 = TIME * (1.2 + ph * 2.0) + ph * 20.0;
	v = vec3(v.x * cos(a1) - v.z * sin(a1), v.y, v.x * sin(a1) + v.z * cos(a1));
	float vis = smoothstep(0.0, 0.04, t) * (1.0 - smoothstep(0.9, 1.0, t)) * fade;
	VERTEX = v * vis + off;
	col = COLOR.rgb;
}
void fragment() {
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
"""
	_leaf_mat = ShaderMaterial.new()
	_leaf_mat.shader = sh
	_leaf_mi = _new_mmi(mesh, _leaf_mat, total, true, true)
	_leaf_mm = _leaf_mi.multimesh
	var pal := [Color(0.5, 0.4, 0.1), Color(0.55, 0.3, 0.08), Color(0.4, 0.33, 0.1), Color(0.5, 0.25, 0.07)]
	# interleave the trees so a reduced instance count still keeps every tree leafy
	var order: Array = []
	for q in picks:
		for i in int(q[3]):
			order.append([q, i])
	order.sort_custom(func(a, b): return a[1] < b[1])
	var k := 0
	for o in order:
		var q: Array = o[0]
		var p: Vector2 = q[0]
		var spd := 0.45 / float(q[1]) * rng.randf_range(0.8, 1.25)
		_leaf_mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(p.x, _ground(p.x, p.y), p.y)))
		_leaf_mm.set_instance_custom_data(k, Color(rng.randf(), spd, q[1], q[2]))
		_leaf_mm.set_instance_color(k, pal[rng.randi() % pal.size()])
		k += 1
	leaf_count = total
	_leaf_mi.visible = false


func _leaf_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color(1, 1, 1)
	var top := Vector3(0, 0, -0.18)
	var bot := Vector3(0, 0, 0.18)
	var l := Vector3(-0.12, 0, 0.0)
	var r := Vector3(0.12, 0, 0.0)
	_tri(st, top, l, bot, c)
	_tri(st, top, bot, r, c)
	st.generate_normals()
	return st.commit()


# ---- every frame ---------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _built:
		return
	_clock += delta
	var cave := DayNight.cave > 0.5
	if cave != _cave_off:
		_cave_off = cave
		visible = not cave
	if cave:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cpos := cam.global_position
	var night := DayNight.night
	# weather: the zone's DayNight node, and the ground wetness (it dries after the rain)
	var rain := 0.0
	if _dn != null:
		rain = float(_dn.get("rain_amount"))
	if _dn != null and _dn.get("wet_ground") != null:
		rain = maxf(rain, float(_dn.get("wet_ground")) * 0.9)
	_rain = rain
	_day_ok = 1.0 if (night < 0.35 and rain < 0.3) else 0.0
	_rabbit_ok = night < 0.55
	_watch_t += delta
	if _watch_t >= WATCH_EVERY:
		_watch_t = 0.0
		_watch.clear()
		_watch.append(cpos)
		for p in get_tree().get_nodes_in_group(&"player"):
			var pn := p as Node3D
			if pn and pn.is_multiplayer_authority():
				_watch.append(pn.global_position)
	for g in _groups:
		if Vector2(g.center.x - cpos.x, g.center.y - cpos.z).length() > UPDATE_RANGE:
			continue
		_update_group(g, delta, cpos)
	for r in _rabbits:
		if Vector2(r.pos.x - cpos.x, r.pos.z - cpos.z).length() > UPDATE_RANGE and r.state != BOLT:
			continue
		_update_rabbit(r, delta)
	# shader-driven layers
	var moth_fade := smoothstep(0.45, 0.7, night)
	_moth_mat.set_shader_parameter(&"fade", moth_fade)
	_moth_mi.visible = moth_fade > 0.01
	var fly_fade := (1.0 - smoothstep(0.15, 0.4, night)) * (1.0 - clampf(rain * 3.0, 0.0, 1.0))
	_fly_mat.set_shader_parameter(&"fade", fly_fade)
	_fly_mi.visible = fly_fade > 0.01
	var leaf_fade := 1.0 - smoothstep(0.5, 0.75, night)
	var gust := 0.5 + 0.5 * sin(_clock * 0.19) * sin(_clock * 0.31 + 1.3)
	var wind := clampf(0.2 + 0.55 * gust + rain * 0.3, 0.0, 1.0)
	_leaf_mat.set_shader_parameter(&"fade", leaf_fade)
	_leaf_mat.set_shader_parameter(&"wind", wind)
	_leaf_mm.visible_instance_count = int(ceil(float(leaf_count) * (0.45 + 0.55 * wind)))
	_leaf_mi.visible = leaf_fade > 0.01
