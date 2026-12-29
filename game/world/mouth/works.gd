extends "res://game/world/mouth/mouth_part.gd"
## Everything people made in the quarry outside the mouth's own yard (art pass 2026-12-29): the dressed-block stacks and the
## blocks half cut from the face, the shear-legs, winch and gallows on the benches, the plank barrow run, sledge and spoil,
## the workers' camp, the masons' lean-to and the stake barrier. Laid out in world x, z (floor y 12); turned into the mouth's
## metres at the end. Timber, iron, rope and canvas: works_build.gd; stone: tools/gullet_mouth/works_stone.py.

const Build := preload("res://game/world/mouth/works_build.gd")
const Yard := preload("res://game/world/mouth/yard.gd")
const DIR := "res://assets/quarry_mouth/works/"
const GRAIN := "res://assets/quarry_mouth/polyhaven/rock_face_03/rock_face_03_diff.jpg"
const SIZE := {"block_a": Vector3(1.35, 0.62, 0.78), "block_b": Vector3(0.95, 0.6, 0.7), "block_c": Vector3(1.75, 0.5, 0.64), "block_r": Vector3(1.2, 0.76, 0.92)}

var b := Build.new()
var hand: Node3D                      # the yard script, lent for its tools and wheels
var _stones := {}                     # mesh name -> world transforms
var _rng := RandomNumberGenerator.new()
var _to_local := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(-98.0, -12.0, 169.0))


func build() -> void:
	if terrain == null:
		return
	_rng.seed = 6021
	b.rng.seed = 6022
	hand = Yard.new()
	hand.b = b
	_stacks()
	_half_cut()
	_crane(-158.0, -113.6, 18.0)
	_winch(-154.0, -112.0, 18.0)
	_gallows(-150.0, -108.7, 15.0)
	_bench_rails()
	_traces()
	_camp()
	_lean_to()
	_barrier()
	hand.free()
	b.for_oak()
	var made := b.meshes()
	for name: StringName in made:
		var reach := 55.0 if name in [&"rope", &"iron", &"hewn"] else 130.0
		put(made[name], _to_local, Build.mat(name), reach, name in [&"wood", &"canvas"]).name = "works_" + name
	for n: String in _stones:
		var list: Array = []
		for xf: Transform3D in _stones[n]:
			list.append(_to_local * xf)
		var m := ShaderMaterial.new()
		m.shader = load("res://game/world/mouth/works_stone.gdshader")
		m.set_shader_parameter(&"carve", load(DIR + n + "_n.png"))
		m.set_shader_parameter(&"marks", load(DIR + n + "_m.png"))
		m.set_shader_parameter(&"grain", load(GRAIN))
		m.set_shader_parameter(&"tint", Color(1.18, 1.13, 1.03) if n != "heap" else Color(0.74, 0.69, 0.6))
		many(load(DIR + n + ".obj"), list, m, 35.0 if n == "chip" else 110.0, false)
	_block_shadows()


# ---- small helpers, all in world metres ----------------------------------------------------------

## The stones throw their shadows through one mesh of plain boxes: a fraction of the draws of each shape casting its own.
func _block_shadows() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cube := BoxMesh.new()
	for n: String in _stones:
		if not SIZE.has(n):
			continue
		var s: Vector3 = SIZE[n]
		for xf: Transform3D in _stones[n]:
			cube.size = s * 0.86
			st.append_from(cube, 0, _to_local * xf * Transform3D(Basis.IDENTITY, Vector3(0, s.y * 0.46, 0)))
	var mi := put(st.commit(), Transform3D.IDENTITY, null, 90.0, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.name = "works_shadows"

## On the floor in front of a face (the terrain climbs under the face itself).
func _foot(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(x, terrain.height_at(x, z + 1.3) + y, z)


func _at(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(x, terrain.height_at(x, z) + y, z)


func _box(xf: Transform3D, size: Vector3) -> void:
	solid(_to_local * xf, size)


## A box along a pole from a to c, `t` thick.
func _bar_solid(a: Vector3, c: Vector3, t: float) -> void:
	var d := c - a
	_box(Transform3D(Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT), (a + c) * 0.5), Vector3(t, t, d.length()))


func _pole(a: Vector3, c: Vector3, r: float, col := Color(0, 0, 0), m := &"wood") -> void:
	if col.r == 0.0:
		col = b.tone(0.55, 0.85)
	var l := a.distance_to(c)
	b.turned(m, a, c - a, [Vector2(r * 0.9, 0.0), Vector2(r * 1.04, 0.05), Vector2(r * 0.93, l * 0.35), Vector2(r * 0.98, l * 0.62), Vector2(r * 0.84, l - 0.04), Vector2(r * 0.72, l)], 8, col)


## A carved stone: `bottom` its bottom middle, turned by `basis`.
func _stone(n: String, bottom: Vector3, basis := Basis.IDENTITY, hard := true) -> void:
	if n == "block_c":   # the long one is the first block drawn out
		n = "block_a"
		basis = basis * Basis.from_scale(Vector3(1.3, 0.81, 0.82))
	if not _stones.has(n):
		_stones[n] = []
	var xf := Transform3D(basis, bottom)
	_stones[n].append(xf)
	if hard and SIZE.has(n):
		var s: Vector3 = SIZE[n]
		_box(xf * Transform3D(Basis.IDENTITY, Vector3(0, s.y * 0.5, 0)), s * basis.get_scale() * 0.97)


func _yaw(a: float) -> Basis:
	return Basis(Vector3.UP, a)


func _chips(x: float, z: float, r: float, count: int) -> void:
	for i in int(count * 0.7):
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * r
		var s := _rng.randf_range(0.3, 1.0) * (1.6 if _rng.randf() < 0.08 else 1.0)
		var p := _at(x + cos(a) * d, z + sin(a) * d, -0.02 * s)
		_stone("chip", p, Basis.from_euler(Vector3(_rng.randf_range(-0.25, 0.25), _rng.randf() * TAU, _rng.randf_range(-0.25, 0.25))).scaled(Vector3.ONE * s), false)


func _heap(x: float, z: float, s: float, a: float) -> void:
	var base := _at(x, z, -0.05)
	_stone("heap", base, _yaw(a).scaled(Vector3.ONE * s), false)
	var sh := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for k in 10:
		var t := TAU * k / 10.0
		pts.append(_to_local * (base + _yaw(a) * Vector3(cos(t) * 1.35 * s, 0.0, sin(t) * 1.05 * s)))
		if k % 2 == 0:
			pts.append(_to_local * (base + _yaw(a) * Vector3(cos(t) * 0.45 * s, 0.72 * s, sin(t) * 0.36 * s)))
	sh.points = pts
	_shape(sh, Transform3D.IDENTITY)
	_chips(x, z, 2.2 * s, int(34 * s))


## A wooden mallet lying, its head at p, the haft running along `dir`.
func _mallet(p: Vector3, dir: Vector3) -> void:
	dir = dir.normalized()
	var side := dir.cross(Vector3.UP).normalized()
	b.turned(&"wood", p - side * 0.14, side, [Vector2(0.08, 0.0), Vector2(0.098, 0.04), Vector2(0.1, 0.24), Vector2(0.084, 0.28)], 10, b.tone(0.6, 0.85))
	_pole(p, p + dir * 0.55 - Vector3(0, 0.06, 0), 0.025)


func _wedges(p: Vector3, count: int) -> void:
	for i in count:
		var d := Vector3(cos(i * 2.2), 0.0, sin(i * 2.2))
		var at := p + d * (0.1 + 0.09 * i)
		b.board(at - d * 0.09, at + d * 0.03, 0.07, 0.05, Vector3.UP, 0.0, 0.0, &"iron", Color(0.7, 0.7, 0.72))
		b.board(at + d * 0.02, at + d * 0.12, 0.066, 0.02, Vector3.UP, 0.0, 0.0, &"iron", Color(0.8, 0.8, 0.82))


func _coil(c: Vector3, r: float) -> void:
	var pts := []
	for i in 61:
		var a := TAU * i / 15.0
		var rr := r * (1.0 - 0.12 * (i / 60.0)) + 0.015 * sin(a * 3.0 + i)
		pts.append(c + Vector3(cos(a) * rr, 0.025 + i * 0.0014, sin(a) * rr))
	b.rope(pts, 0.022)


# ---- stacked and half-cut blocks -----------------------------------------------------------------

## rows: per course, [mesh, along] pairs.
func _stack(x: float, z: float, a: float, rows: Array) -> void:
	var base := _at(x, z)
	var t := Transform3D(_yaw(a), base)
	var half := 0.0
	for e: Array in rows[0]:
		half = maxf(half, absf(e[1]) + SIZE[e[0]].x * 0.5)
	for s: float in [-0.24, 0.24]:
		b.board(t * Vector3(-half - 0.2, 0.065, s), t * Vector3(half + 0.15, 0.065, s + 0.02), 0.16, 0.13, Vector3.UP, 0.008, 0.05)
	var y := 0.13
	for row: Array in rows:
		var high := 0.0
		for e: Array in row:
			var lift: float = SIZE[e[0]].y
			high = maxf(high, lift)
			var k := Vector3(_rng.randf_range(0.88, 1.08), 1.0, _rng.randf_range(0.85, 1.1))
			var turned := _yaw(a + _rng.randf_range(-0.2, 0.2) + (PI if _rng.randf() < 0.5 else 0.0))
			_stone(e[0], t * Vector3(e[1] + _rng.randf_range(-0.1, 0.1) * signf(e[1]), y, _rng.randf_range(-0.13, 0.13)), turned * Basis.from_scale(k))
		y += high - 0.005
	_chips(x, z, half + 1.0, 40)


func _stacks() -> void:
	_stack(-137.0, -107.2, 0.0, [[["block_c", -0.72], ["block_a", 0.88]], [["block_a", -0.66], ["block_b", 0.62]], [["block_b", -0.5]]])
	_stone("block_b", _at(-134.3, -106.0, 0.22), Basis.from_euler(Vector3(0.0, 0.7, 1.22)))
	_stack(-155.0, -105.8, deg_to_rad(-6.0), [[["block_a", -1.5], ["block_c", 0.1], ["block_a", 1.72]], [["block_c", -0.9], ["block_a", 0.82]], [["block_a", -0.35]]])
	_stone("block_c", _at(-153.3, -104.55, 0.3), Basis.from_euler(Vector3(-0.62, -0.25, 0.04)))
	_stone("block_b", _at(-152.1, -104.3), _yaw(0.9))
	_mallet(_at(-155.9, -104.6, 0.1), Vector3(1, 0, 0.3))
	_wedges(_at(-156.5, -104.4, 0.03), 4)
	_stack(-133.5, -92.5, deg_to_rad(70.0), [[["block_a", -0.72], ["block_a", 0.72]], [["block_c", 0.1]]])
	_stone("block_r", _at(-134.9, -90.9, -0.03), _yaw(0.4))
	_stone("block_b", _at(-135.0, -93.9, 0.18), Basis.from_euler(Vector3(0.28, 2.2, 0.1)))


func _half_cut() -> void:
	# still half in the face: a lower one freed on three sides, one above it, a split one with its wedges standing in the line
	_stone("block_c", _foot(-151.7, -107.0, -0.04), _yaw(0.03))
	_stone("block_a", _foot(-151.9, -107.15, 0.45), _yaw(PI - 0.04))
	_stone("block_r", _foot(-150.5, -107.05, -0.08), _yaw(-0.1))
	_stone("block_a", _foot(-147.6, -106.95, -0.05), _yaw(-0.03))
	_stone("block_b", _foot(-146.35, -106.85, -0.04), _yaw(0.12))
	_stone("block_c", _foot(-147.3, -107.2, 0.56), _yaw(0.02))
	for i in 5:   # iron wedges driven along the split line
		var p := _foot(-147.85 + i * 0.2, -106.8, 0.58)
		b.board(p - Vector3(0, 0.05, 0), p + Vector3(0, 0.09, 0), 0.075, 0.035, Vector3.BACK, 0.0, 0.0, &"iron", Color(0.75, 0.75, 0.78))
	_mallet(_at(-149.2, -106.4, 0.1), Vector3(-0.5, 0, 1))
	_wedges(_at(-149.6, -106.1, 0.03), 3)
	_pole(_at(-148.9, -106.0, 0.03), _at(-147.8, -105.7, 0.03), 0.024, Color(0.55, 0.55, 0.57), &"iron")
	hand._pick(_at(-145.6, -105.9, 0.05), _at(-145.45, -107.0, 0.85), Vector3(0.1, 0.4, 1.0))
	_chips(-151.3, -106.6, 1.5, 45)
	_chips(-147.0, -106.5, 1.5, 45)


# ---- the engines on the benches --------------------------------------------------------------------

## The shear-legs: two heavy oak legs lashed at the head, footed on sills, guyed back and forward, with a windlass,
## a wooden block and fall, and a dressed stone hanging in its sling out over the floor.
func _crane(x: float, z: float, y: float) -> void:
	var apex := Vector3(x, y + 7.0, z + 3.1)
	for s: float in [-1.0, 1.0]:
		var foot := Vector3(x + s * 1.9, y + 0.1, z)
		var head := apex + Vector3(-s * 0.28, 0.6, 0.27)
		_pole(foot, head, 0.25, b.tone(0.85, 1.0))
		_bar_solid(foot, head, 0.42)
		b.board(foot + Vector3(-0.55, -0.02, 0.05), foot + Vector3(0.55, -0.02, 0.0), 0.42, 0.18, Vector3.UP, 0.005, 0.06)
		for k: float in [-0.34, 0.34]:
			b.stake(foot + Vector3(k, 0.28, 0.34), foot + Vector3(k, -0.25, 0.3), 0.055, 0.2, 6, &"wood")
		# forward guys, to stakes at the lip
		var peg := Vector3(x + s * 4.0, y, z + 2.4)
		b.slack(apex, peg + Vector3(0, 0.2, 0), 0.25, 0.024)
		b.stake(peg + Vector3(s * 0.1, 0.5, -0.06), peg + Vector3(0, -0.2, 0), 0.07, 0.2, 7, &"wood")
		# back guys to the face behind
		b.slack(apex, Vector3(x + s * 1.6, y + 3.6, z - 1.7), 0.18, 0.026)
		b.stake(Vector3(x + s * 1.6, y + 3.7, z - 1.5), Vector3(x + s * 1.6, y + 3.4, z - 2.1), 0.07, 0.2, 7, &"wood")
	b.lash(apex, Vector3(0.2, 1, 0.45), 0.27, 9)
	for f: float in [0.3, 0.62]:
		var w := lerpf(1.9, 0.0, f) + 0.2
		var c := Vector3(x, y + 0.1, z).lerp(apex, f)
		_pole(c - Vector3(w, 0, 0), c + Vector3(w, 0, 0), 0.1, b.tone(0.8, 1.0))
		for s: float in [-1.0, 1.0]:
			b.lash(c + Vector3(s * (w - 0.2), 0, 0), Vector3.RIGHT, 0.12, 4)
	# windlass
	var wc := Vector3(x, y + 0.1, z).lerp(apex, 0.155)
	var w2 := 1.9 * 0.845 + 0.3
	_pole(wc - Vector3(w2, 0, 0), wc + Vector3(w2, 0, 0), 0.18, b.tone(0.8, 1.0))
	for i in 16:
		b.lash(wc + Vector3(-0.42 + i * 0.056, 0, 0), Vector3.RIGHT, 0.155 + 0.012 * (i % 2), 1)
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var a := k * PI * 0.5 + s * 0.35
			var d := Vector3(0, cos(a), sin(a))
			_pole(wc + Vector3(s * (w2 - 0.12), 0, 0), wc + Vector3(s * (w2 - 0.12), 0, 0) + d * 0.62, 0.032)
	# the block and fall
	var head := apex - Vector3(0, 0.62, 0)
	for s: float in [-0.085, 0.085]:
		b.board(apex + Vector3(s, -0.28, 0), apex + Vector3(s, -0.95, 0), 0.3, 0.06, Vector3.RIGHT, 0.0, 0.015)
	b.band(&"wood", head, Vector3.RIGHT, 0.03, 0.14, 0.09, 0.0, TAU, 14, b.tone(0.4, 0.6), 0.015)
	_pole(head - Vector3(0.16, 0, 0), head + Vector3(0.16, 0, 0), 0.03, Color(0.6, 0.6, 0.62), &"iron")
	b.rope([wc + Vector3(0, 0.15, 0), head + Vector3(0, 0.1, -0.15), head + Vector3(0, 0.15, 0), head + Vector3(0, 0.0, 0.15)], 0.03)
	var hook := Vector3(x, y + 3.55, apex.z + 0.15)
	b.rope([head + Vector3(0, 0, 0.15), hook + Vector3(0, 0.2, 0), hook], 0.03)
	b.band(&"iron", hook, Vector3.BACK, 0.07, 0.11, 0.045, -0.6, TAU - 1.6, 12, Color(0.8, 0.8, 0.8), 0.006)
	var low := hook - Vector3(0, 1.3, 0)
	_stone("block_a", low, _yaw(0.3))
	var t := Transform3D(_yaw(0.3), low)
	for s: float in [-0.42, 0.42]:   # two slings round the stone, up to the hook
		b.rope([hook, t * Vector3(s, 0.66, 0.41), t * Vector3(s, -0.02, 0.41), t * Vector3(s, -0.02, -0.41), t * Vector3(s, 0.66, -0.41), hook], 0.028)
	_coil(Vector3(x + 1.0, y, z + 0.9), 0.32)


## A small winch: two trestles, a drum with handspikes, its rope over the lip.
func _winch(x: float, z: float, y: float) -> void:
	for s: float in [-1.0, 1.0]:
		var cx := x + s * 0.62
		for k: float in [-1.0, 1.0]:
			b.board(Vector3(cx, y, z + k * 0.5), Vector3(cx, y + 1.05, z - k * 0.07), 0.12, 0.1, Vector3.RIGHT, 0.006, 0.04)
		b.board(Vector3(cx, y + 0.09, z - 0.65), Vector3(cx, y + 0.09, z + 0.65), 0.16, 0.14, Vector3.UP, 0.004, 0.05)
		for k in 4:
			var d := Vector3(0, cos(k * PI * 0.5 + s), sin(k * PI * 0.5 + s))
			_pole(Vector3(cx + s * 0.14, y + 0.9, z), Vector3(cx + s * 0.14, y + 0.9, z) + d * 0.45, 0.028)
	_pole(Vector3(x - 0.86, y + 0.9, z), Vector3(x + 0.86, y + 0.9, z), 0.11)
	for i in 14:
		b.lash(Vector3(x - 0.36 + i * 0.056, y + 0.9, z), Vector3.RIGHT, 0.125 + 0.012 * (i % 2), 1)
	b.rope([Vector3(x, y + 1.02, z), Vector3(x, y + 0.45, z + 1.1), Vector3(x, y + 0.06, z + 1.55), Vector3(x + 0.05, y - 1.4, z + 1.8)], 0.025)
	_box(Transform3D(Basis.IDENTITY, Vector3(x, y + 0.55, z)), Vector3(1.6, 1.1, 0.9))


## A gallows hoist at the lip: post, jib and brace, a block at its end, a stone slung below.
func _gallows(x: float, z: float, y: float) -> void:
	var top := Vector3(x, y + 2.9, z)
	var end := Vector3(x, y + 2.95, z + 2.15)
	_pole(Vector3(x, y - 0.05, z), top + Vector3(0, 0.3, 0), 0.19, b.tone(0.85, 1.0))
	_bar_solid(Vector3(x, y, z), top, 0.28)
	_pole(top - Vector3(0, 0, 0.45), end + Vector3(0, 0, 0.2), 0.14, b.tone(0.8, 1.0))
	_pole(Vector3(x, y + 1.55, z), top + Vector3(0, -0.02, 1.35), 0.08)
	b.lash(top, Vector3.UP, 0.19, 7)
	b.lash(top + Vector3(0, -0.04, 1.33), Vector3.BACK, 0.13, 4)
	for k: float in [-1.0, 1.0]:
		b.board(Vector3(x + k * 0.6, y, z - 0.25 * k), Vector3(x + k * 0.08, y + 0.85, z), 0.11, 0.1, Vector3.BACK, 0.004, 0.04)
		b.slack(top + Vector3(0, 0.15, 0), Vector3(x + k * 2.2, y + 0.05, z - 0.4), 0.14)
	var pulley := end - Vector3(0, 0.26, 0)
	b.band(&"wood", pulley, Vector3.RIGHT, 0.025, 0.11, 0.08, 0.0, TAU, 12, b.tone(0.4, 0.6), 0.012)
	var hook := pulley - Vector3(0, 0.55, 0.11)
	var low := hook - Vector3(0, 0.75, 0)
	b.rope([Vector3(x, y + 0.9, z + 0.18), top + Vector3(0, 0.16, 0.1), pulley + Vector3(0, 0.12, 0), pulley + Vector3(0, 0.0, 0.12), Vector3(x, hook.y, end.z + 0.11), low + Vector3(0, 0.78, 0)], 0.022)
	var t := Transform3D(_yaw(-0.25), low)
	_stone("block_b", low, _yaw(-0.25).scaled(Vector3.ONE * 0.72))
	for s: float in [-0.22, 0.22]:
		b.rope([low + Vector3(0, 0.78, 0), t * Vector3(s, 0.45, 0.26), t * Vector3(s, -0.02, 0.26), t * Vector3(s, -0.02, -0.26), t * Vector3(s, 0.45, -0.26), low + Vector3(0, 0.78, 0)], 0.018)
	_pole(Vector3(x - 0.35, y + 0.9, z + 0.18), Vector3(x + 0.35, y + 0.9, z + 0.18), 0.045)


## Posts and rope rails along the lips of the benches: some leaning, some stretches gone.
func _bench_rails() -> void:
	for run: Array in [[15.0, -108.05, [-163.2, -161.0, -158.8, -156.5]], [15.0, -108.05, [-148.0, -145.9, -143.9]], [18.0, -111.25, [-164.0, -161.8, -159.7]], [18.0, -111.25, [-152.2, -149.8, -147.3, -145.0, -142.8]]]:
		var last := Vector3.INF
		for x: float in run[2]:
			var foot := Vector3(x, run[0] - 0.12, run[1] + _rng.randf_range(-0.06, 0.06))
			var head := foot + Vector3(_rng.randf_range(-0.14, 0.14), 1.15, _rng.randf_range(-0.05, 0.14))
			_pole(foot, head, 0.08, b.tone(0.75, 1.0))
			_bar_solid(foot, head, 0.12)
			b.lash(head - Vector3(0, 0.14, 0), head - foot, 0.075, 3)
			if last != Vector3.INF:
				b.slack(last, head - Vector3(0, 0.13, 0), _rng.randf_range(0.06, 0.2))
			last = head - Vector3(0, 0.13, 0)
	# a short ladder up to the first bench
	var a := _at(-144.55, -106.25)
	var top := Vector3(-144.55, 15.7, -107.75)
	for s: float in [-0.27, 0.27]:
		_pole(a + Vector3(s, -0.05, 0), top + Vector3(s * 0.85, 0, 0), 0.055)
	for i in range(1, 11):
		var p := a.lerp(top, i / 11.0)
		b.board(p - Vector3(0.33, 0, 0), p + Vector3(0.33, 0, 0), 0.055, 0.045, Vector3.BACK, 0.003, 0.012)
	_bar_solid(a, top, 0.5)


# ---- working traces on the floor -------------------------------------------------------------------

func _traces() -> void:
	# the barrow run: planks laid end to end, lapped, from the face to the stacks and the heap
	for run: Array in [[Vector2(-146.6, -104.7), Vector2(-142.0, -103.6), Vector2(-138.6, -104.6), Vector2(-135.6, -103.9)], [Vector2(-149.2, -104.9), Vector2(-152.0, -103.4)]]:
		for k in run.size() - 1:
			var from: Vector2 = run[k]
			var to: Vector2 = run[k + 1]
			var n := maxi(1, roundi(from.distance_to(to) / 1.7))
			for i in n:
				var p := from.lerp(to, float(i) / n)
				var q := from.lerp(to, (i + 1.08) / n)
				var off := (to - from).orthogonal().normalized() * _rng.randf_range(-0.07, 0.07)
				b.board(_at(p.x + off.x, p.y + off.y, 0.028 + 0.012 * (i % 2)), _at(q.x + off.x, q.y + off.y, 0.028), 0.36, 0.045, Vector3.UP, 0.004, 0.05)
	_sledge(Transform3D(_yaw(0.22), _at(-141.4, -105.9)))
	_heap(-133.8, -103.4, 1.15, 0.5)
	_heap(-130.9, -88.7, 0.95, 2.1)
	_heap(-138.3, -90.2, 0.42, 1.0)
	_chips(-133.0, -98.0, 1.6, 20)
	hand._barrow(Transform3D(_yaw(2.4) * Basis(Vector3.RIGHT, 1.3), _at(-134.0, -101.2, 0.3)))
	_box(Transform3D(_yaw(2.4), _at(-134.0, -101.2, 0.3)), Vector3(1.5, 0.6, 0.8))
	hand._barrow(Transform3D(_yaw(-0.3), _at(-139.7, -103.4, 0.37)))
	_box(Transform3D(_yaw(-0.3), _at(-139.7, -103.4, 0.3)), Vector3(1.6, 0.55, 0.75))
	_stone("heap", _at(-139.7, -103.4, 0.4), _yaw(0.6).scaled(Vector3(0.3, 0.25, 0.24)), false)
	# the tool rack against the low step, and fresh props leaning beside it
	_rack(Transform3D(Basis.IDENTITY, _at(-143.6, -110.3)))
	for i in 3:
		var a := _at(-141.3 + i * 0.36, -109.9 - i * 0.05)
		var c := a + Vector3(0.08, 2.7 + 0.15 * i, -0.85)
		_pole(a, c, 0.09, b.tone(0.75, 0.95))
		_bar_solid(a, c, 0.16)
	_coil(_at(-145.4, -109.9), 0.3)


func _sledge(t: Transform3D) -> void:
	for s: float in [-0.42, 0.42]:
		b.board(t * Vector3(-1.0, 0.1, s), t * Vector3(0.95, 0.1, s), 0.15, 0.16, Vector3.UP, 0.006, 0.02)
		b.board(t * Vector3(0.9, 0.11, s), t * Vector3(1.28, 0.34, s), 0.15, 0.13, Vector3.UP, 0.0, 0.03)
	for x: float in [-0.72, 0.0, 0.7]:
		b.board(t * Vector3(x, 0.22, -0.56), t * Vector3(x, 0.22, 0.56), 0.17, 0.09, Vector3.UP, 0.006, 0.04)
	for x: float in [1.6, 2.35, -1.45]:
		_pole(t * Vector3(x, 0.09, -0.65), t * Vector3(x, 0.09, 0.65), 0.09)
	_stone("block_a", t * Vector3(-0.1, 0.27, 0), t.basis)
	for x: float in [-0.5, 0.3]:
		b.rope([t * Vector3(x, 0.2, -0.52), t * Vector3(x, 0.93, -0.4), t * Vector3(x, 0.93, 0.4), t * Vector3(x, 0.2, 0.52)], 0.025)
	for s: float in [-0.42, 0.42]:
		var pts := []   # the drag rope, dropped in loose bends
		for i in 17:
			var f := i / 16.0
			pts.append(t * Vector3(1.24 + f * 2.1, maxf(0.32 - f * 1.4, 0.03), s * (1.0 - 0.5 * f) + 0.17 * sin(f * 11.0 + s * 4.0) * f))
		b.rope(pts, 0.021)


## A tool rack; its back is at -z.
func _rack(t: Transform3D) -> void:
	for s: float in [-1.0, 1.0]:
		_pole(t * Vector3(s, -0.05, 0), t * Vector3(s * 0.99, 1.75, 0), 0.065)
	for h: float in [0.55, 1.45]:
		b.board(t * Vector3(-1.15, h, 0.07), t * Vector3(1.15, h + 0.02, 0.07), 0.1, 0.06, Vector3.BACK, 0.008, 0.04)
	for x: float in [-0.75, -0.2]:
		hand._pick(t * Vector3(x + 0.05, 0.05, 0.5), t * Vector3(x, 1.5, 0.15), Vector3(0.05, 0.3, 1.0))
	for x: float in [0.3, 0.65]:
		hand._spade(t * Vector3(x, 1.55, 0.15), t * Vector3(x + 0.04, 0.03, 0.42), Vector3(0, 0.3, 1.0))
	_coil_on(t * Vector3(0.98, 1.2, 0.17))
	_box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.85, 0.2)), Vector3(2.2, 1.7, 0.5))


func _coil_on(c: Vector3) -> void:
	var pts := []
	for i in 46:
		var a := TAU * i / 15.0
		pts.append(c + Vector3(cos(a) * 0.17, sin(a) * 0.22 - 0.1, i * 0.0022))
	b.rope(pts, 0.022)


# ---- the workers' camp ------------------------------------------------------------------------------

func _roll(c: Vector3, a: float, col: Color) -> void:
	var x := Vector3(cos(a), 0, sin(a))
	var z := x.cross(Vector3.UP)
	var rings := []
	for e: Array in [[-0.4, 0.1], [-0.35, 0.15], [0.0, 0.135], [0.35, 0.15], [0.4, 0.1]]:
		var ring := PackedVector3Array()
		for i in 12:
			var t := TAU * i / 12.0
			var r: float = e[1] * (1.0 + 0.07 * sin(t * 3.0 + e[0] * 9.0))
			ring.append(c + x * e[0] + z * cos(t) * r * 1.1 + Vector3.UP * (maxf(sin(t) * r, -0.09) + 0.09))
		rings.append(ring)
	b.skin(&"canvas", rings, [col], true)
	b.cap(&"canvas", rings[0], -x, col.darkened(0.3), 0.02)
	b.cap(&"canvas", rings[-1], x, col.darkened(0.3), 0.02)
	for s: float in [-0.2, 0.2]:
		b.lash(c + x * s + Vector3.UP * 0.1, x, 0.152, 2)


func _bed(x: float, z: float, a: float) -> void:
	var t := Transform3D(_yaw(a), _at(x, z, 0.03))
	var rows := []
	for j in 7:
		var row := PackedVector3Array()
		for i in 5:
			row.append(t * Vector3(-0.4 + i * 0.2 + 0.03 * sin(j * 2.0 + i), 0.012 + 0.035 * sin(i * 1.9 + j * 2.7) * float(i % 4 != 0) + 0.02, -0.85 + j * 0.28))
		rows.append(row)
	b.sheet(rows, Color(0.46, 0.36, 0.27))
	_roll(t * Vector3(0, 0.0, -0.85), a, Color(0.55, 0.47, 0.36))


func _log(c: Vector3, along: Vector3, r: float, l: float) -> void:
	along = along.normalized()
	b.stake(c - along * l * 0.5, c + along * l * 0.5, r, 0.03, 9, &"wood", b.tone(0.4, 0.6))


func _sag(g: float, f: float) -> float:
	return sin(g * PI) * sin(f * PI) * 0.26 + sin(g * PI) * 0.15 * (1.0 - f * 0.4)


## The patched ridge tent: ridge along x, mouth toward -x (the fire).
func _tent(x: float, z: float) -> void:
	var base := _at(x, z)
	var l := 1.45
	var w := 1.4
	var h := 1.85
	for s: float in [-1.0, 1.0]:
		var rows := []
		for j in 7:
			var f := j / 6.0
			var row := PackedVector3Array()
			for i in 9:
				var g := i / 8.0
				var sag := _sag(g, f) + 0.06 * sin(g * PI * 5.0 + j * 0.8) * sin(f * PI)
				var scallop := (1.0 - 0.6 * float(i % 2)) * 0.07 if j == 6 else 0.0
				row.append(base + Vector3(-l + g * l * 2.0, h * (1.0 - f) + 0.02 + scallop - sag * (1.0 - f * 0.5), s * (w * f + 0.02 - sag * 0.35)))
			rows.append(row)
		b.sheet(rows, Color(0.6, 0.6, 0.56))
		var nrm := Vector3(0, w, s * h).normalized()
		for p: Array in [[0.3 if s < 0.0 else 0.62, 0.45, 0.42, 0.5, Color(0.36, 0.33, 0.28)], [0.72 if s < 0.0 else 0.18, 0.7, 0.34, 0.3, Color(0.82, 0.8, 0.72)]]:
			var patch := []
			for j in 5:
				var row := PackedVector3Array()
				for i in 5:
					var f: float = p[1] + (j - 2) * p[3] * 0.125
					var g: float = p[0] + (i - 2) * p[2] / (l * 8.0) + 0.006 * sin(j * 3.0 + i)
					var sag := _sag(g, f) + 0.06 * sin(g * PI * 5.0 + f * 4.8) * sin(f * PI)
					row.append(base + Vector3(-l + g * l * 2.0, h * (1.0 - f) + 0.02 - sag * (1.0 - f * 0.5), s * (w * f + 0.02 - sag * 0.35)) + nrm * 0.04)
				patch.append(row)
			b.sheet(patch, p[4])
		for i in 4:
			var px := -l + i * l * 2.0 / 3.0
			b.stake(base + Vector3(px, 0.16, s * (w + 0.15)), base + Vector3(px, -0.1, s * (w + 0.06)), 0.03, 0.1, 5, &"wood")
		# guys off both ends
		for e: float in [-1.0, 1.0]:
			var peg := base + Vector3(e * (l + 0.7), 0.02, s * 0.75)
			b.slack(base + Vector3(e * l, h + 0.02, 0), peg + Vector3(0, 0.12, 0), 0.03, 0.012)
			b.stake(peg + Vector3(e * 0.08, 0.24, 0), peg - Vector3(0, 0.08, 0), 0.032, 0.1, 5, &"wood")
		_box(Transform3D(Basis(Vector3.RIGHT, -s * atan2(w, h)), base + Vector3(0, h * 0.5, s * w * 0.5)), Vector3(l * 2.0, Vector2(w, h).length(), 0.06))
	var back := []
	for j in 5:
		var f := j / 4.0
		var row := PackedVector3Array()
		for i in 5:
			row.append(base + Vector3(l - 0.03 - 0.09 * sin(f * PI) * sin(i / 4.0 * PI), h * (1.0 - f) + 0.02, (i / 4.0 - 0.5) * 2.0 * (w * f + 0.01)))
		back.append(row)
	b.sheet(back, Color(0.48, 0.48, 0.45))
	_box(Transform3D(Basis.IDENTITY, base + Vector3(l, h * 0.35, 0)), Vector3(0.08, h * 0.7, w * 1.4))
	for s: float in [-1.0, 1.0]:   # the front flaps, drawn back and tied
		var flap := []
		for j in 5:
			var f := j / 4.0
			var pinch := 1.0 - 0.6 * sin(f * PI)
			flap.append(PackedVector3Array([base + Vector3(-l, h * (1.0 - f) + 0.02, s * w * f), base + Vector3(-l - 0.09, h * (1.0 - f) * 0.98, s * (w * f - 0.18 * pinch * f)), base + Vector3(-l - 0.02, h * (1.0 - f) * 0.94, s * (w * f - 0.42 * pinch * f))]))
		b.sheet(flap, Color(0.52, 0.52, 0.48))
		_pole(base + Vector3(-l + 0.04, -0.03, s * w * 0.92), base + Vector3(-l + 0.04, h + 0.22, -s * 0.13), 0.04)
		_pole(base + Vector3(l - 0.07, -0.03, s * w * 0.92), base + Vector3(l - 0.07, h + 0.22, -s * 0.13), 0.04)
	_pole(base + Vector3(-l - 0.2, h + 0.02, 0), base + Vector3(0, h - 0.14, 0), 0.045)
	_pole(base + Vector3(0, h - 0.14, 0), base + Vector3(l + 0.2, h + 0.02, 0), 0.045)
	_bed(x + 0.1, z - 0.5, PI * 0.5)
	_bed(x + 0.3, z + 0.45, PI * 0.5 + 0.08)


func _water_barrel(at: Vector3, r: float, h: float) -> void:
	var n := 16
	for i in n:
		var col := b.tone(0.5, 0.8)
		var rings := []
		for j in 5:
			var f := j / 4.0
			var o := r * (0.86 + 0.14 * sin(f * PI))
			var ring := PackedVector3Array()
			for q: Array in [[0.02, o - 0.008], [0.3, o], [0.7, o], [0.98, o - 0.008], [0.98, o - 0.035], [0.02, o - 0.035]]:
				var a: float = TAU * (i + q[0]) / n
				ring.append(at + Vector3(cos(a) * q[1], f * h, sin(a) * q[1]))
			rings.append(ring)
		b.skin(&"wood", rings, [col.lightened(0.2), col, col.lightened(0.2), col, col.darkened(0.3), col])
		b.cap(&"wood", rings[4], Vector3.UP, col)
	var water := PackedVector3Array()
	for i in n:
		water.append(at + Vector3(cos(TAU * i / n) * (r * 0.86 - 0.02), h * 0.86, sin(TAU * i / n) * (r * 0.86 - 0.02)))
	b.cap(&"iron", water, Vector3.UP, Color(0.18, 0.2, 0.2))
	for f: float in [0.08, 0.3, 0.72, 0.93]:
		var o := r * (0.86 + 0.14 * sin(f * PI))
		b.band(&"iron", at + Vector3(0, f * h, 0), Vector3.UP, o - 0.008, o + 0.01, 0.042, 0.0, TAU, 20, Color(0.85, 0.82, 0.8), 0.004)
	_box(Transform3D(Basis.IDENTITY, at + Vector3(0, h * 0.5, 0)), Vector3(r * 1.8, h, r * 1.8))


func _camp() -> void:
	# the pot over the fire (the fire itself is the zone's)
	var fire := _at(-155.0, -87.6)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		_pole(fire + Vector3(cos(a) * 0.72, -0.03, sin(a) * 0.72), fire + Vector3(-cos(a) * 0.09, 1.62, -sin(a) * 0.09), 0.033)
	b.lash(fire + Vector3(0, 1.48, 0), Vector3.UP, 0.075, 4)
	b.rope([fire + Vector3(0, 1.45, 0), fire + Vector3(0, 0.93, 0)], 0.012)
	var pot := fire + Vector3(0, 0.46, 0)
	b.turned(&"iron", pot, Vector3.UP, [Vector2(0.09, 0.0), Vector2(0.2, 0.05), Vector2(0.235, 0.16), Vector2(0.19, 0.3), Vector2(0.2, 0.34)], 14, Color(0.5, 0.48, 0.46))
	b.band(&"iron", pot + Vector3(0, 0.32, 0), Vector3.BACK, 0.185, 0.2, 0.018, -PI, 0.0, 10, Color(0.6, 0.6, 0.6), 0.003)
	for s: Array in [[-156.85, -88.1, 1.2], [-153.5, -86.9, -0.75]]:   # log seats
		var along := Vector3(cos(s[2]), 0, sin(s[2]))
		_log(_at(s[0], s[1], 0.19), along, 0.2, 1.25)
		_box(Transform3D(Basis(Vector3.UP, -s[2]), _at(s[0], s[1], 0.19)), Vector3(1.25, 0.38, 0.38))
	_bed(-157.6, -86.6, 1.75)
	_roll(_at(-156.7, -85.9, 0.0), 0.3, Color(0.5, 0.36, 0.3))
	_roll(_at(-152.4, -85.3, 0.0), 2.8, Color(0.42, 0.42, 0.34))
	# firewood, split and stacked between two stakes
	for row in 4:
		for i in 6 - row:
			var p := _at(-153.6 + i * 0.19 + row * 0.095, -85.5, 0.09 + row * 0.165)
			_log(p, Vector3(0.05, 0, 1), _rng.randf_range(0.072, 0.098), _rng.randf_range(0.55, 0.72))
	for x: float in [-153.75, -152.45]:
		b.stake(_at(x, -85.5, 0.75), _at(x, -85.5, -0.15), 0.04, 0.12, 5, &"wood")
	_box(Transform3D(Basis.IDENTITY, _at(-153.1, -85.5, 0.35)), Vector3(1.3, 0.7, 0.7))
	var block := _at(-154.3, -85.75)   # the chopping block and its hatchet
	b.turned(&"wood", block, Vector3.UP, [Vector2(0.24, -0.05), Vector2(0.22, 0.42)], 12, b.tone(0.6, 0.8))
	_pole(block + Vector3(0.02, 0.45, 0), block + Vector3(0.42, 0.75, 0.1), 0.022)
	b.board(block + Vector3(-0.05, 0.36, 0), block + Vector3(0.05, 0.52, 0), 0.11, 0.025, Vector3.BACK, 0.0, 0.0, &"iron", Color(0.85, 0.85, 0.88))
	_box(Transform3D(Basis.IDENTITY, block + Vector3(0, 0.2, 0)), Vector3(0.44, 0.45, 0.44))
	_water_barrel(_at(-151.9, -85.5), 0.34, 0.92)
	_tent(-142.0, -87.6)
	# the camp's own tool rack, and poles stacked on bearers
	_rack(Transform3D(_yaw(PI), _at(-146.3, -85.7)))
	var c := _at(-145.6, -88.3)
	for x: float in [-0.95, 0.95]:
		b.board(c + Vector3(x, 0.07, -0.55), c + Vector3(x, 0.07, 0.55), 0.15, 0.14, Vector3.UP, 0.004, 0.04)
	for row in 3:
		for i in 3 - row:
			_log(c + Vector3(_rng.randf_range(-0.1, 0.1), 0.26 + row * 0.215, (i - (2 - row) * 0.5) * 0.27), Vector3.RIGHT, 0.125, 2.7)
	_box(Transform3D(Basis.IDENTITY, c + Vector3(0, 0.4, 0)), Vector3(2.7, 0.8, 0.85))
	# a chest of small tools and a coil where the barrow men sit
	var box := Transform3D(_yaw(0.35), _at(-150.6, -90.6))
	hand._crate(box, 0.85, 0.4, 0.46, true)
	_box(box * Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)), Vector3(0.85, 0.4, 0.46))
	for i in 3:
		hand._rod(box * Vector3(-0.25 + i * 0.2, 0.1, -0.1), box * Vector3(-0.1 + i * 0.2, 0.62, 0.22), 0.022, b.tone(0.6, 0.85))
	_wedges(box * Vector3(0.0, 0.06, 0.02), 3)
	_coil(_at(-151.6, -90.2), 0.3)
	_handcart(Transform3D(_yaw(PI + 0.25), _at(-137.8, -86.4)))


## A two-wheeled quarry cart standing on its shafts, half full of spalls.
func _handcart(t: Transform3D) -> void:
	for s: float in [-1.0, 1.0]:
		hand._wheel(t * Vector3(0, 0.65, s * 0.72), t.basis.z * s, 0.3 * s)
		b.board(t * Vector3(-0.85, 0.74, s * 0.5), t * Vector3(2.15, 0.1, s * 0.4), 0.11, 0.11, t.basis.y, 0.008, 0.03)
		for i in 2:
			b.board(t * Vector3(-0.85, 0.93 + i * 0.17 - 0.0, s * 0.55), t * Vector3(0.82, 0.77 + i * 0.17, s * 0.55), 0.155, 0.035, t.basis.z * s, 0.008, 0.04)
		for x: float in [-0.8, 0.0, 0.75]:
			b.board(t * Vector3(x, 0.72, s * 0.585), t * Vector3(x, 1.2 - x * 0.09, s * 0.585), 0.07, 0.04, t.basis.z * s, 0.0, 0.02)
	for i in 5:
		var z := -0.42 + i * 0.21
		b.board(t * Vector3(-0.85, 0.86, z), t * Vector3(0.82, 0.7, z), 0.2, 0.04, t.basis.y, 0.006, 0.05)
	b.board(t * Vector3(0, 0.65, -0.72), t * Vector3(0, 0.65, 0.72), 0.11, 0.11, t.basis.y, 0.0, 0.0)
	_stone("heap", t * Vector3(-0.1, 0.77, 0), t.basis.scaled(Vector3(0.45, 0.35, 0.36)), false)
	_box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.7, 0)), Vector3(1.8, 1.4, 1.55))


## A barrier of crossed, sharpened stakes through a squared log (the way it stood: 60 degrees).
func _barrier() -> void:
	var c := _at(-135.0, -86.0)
	var d := Vector3(0.5, 0, -0.866)
	var side := d.cross(Vector3.UP)
	b.stake(c - d * 2.8 + Vector3(0, 0.55, 0), c + d * 2.8 + Vector3(0, 0.6, 0), 0.19, 0.04, 9, &"wood", b.tone(0.4, 0.6))
	for i in 9:
		var p := c + d * (-2.45 + i * 0.6) + Vector3(0, 0.57, 0)
		for s: float in [-1.0, 1.0]:
			var dir := (side * s + Vector3.UP * _rng.randf_range(0.8, 1.05) + d * _rng.randf_range(-0.12, 0.12)).normalized()
			var off := d * s * 0.09
			b.stake(p + off - dir * 0.75, p + off + dir * _rng.randf_range(1.15, 1.45), _rng.randf_range(0.06, 0.078), 0.4, 7, &"wood", b.tone(0.6, 0.9))
		b.lash(p, d, 0.21, 3)
	_box(Transform3D(Basis.looking_at(d, Vector3.UP), c + Vector3(0, 0.65, 0)), Vector3(1.2, 1.3, 5.6))


# ---- the masons' lean-to ------------------------------------------------------------------------------

func _lean_to() -> void:
	var t := Transform3D(Basis.IDENTITY, _at(-138.0, -110.2))
	for x: float in [-1.7, 1.7]:
		for e: Array in [[0.95, 2.35], [-0.85, 1.75]]:
			var foot := t * Vector3(x, -0.05, e[0])
			var head := t * Vector3(x + signf(x) * 0.03, e[1], e[0])
			_pole(foot, head, 0.085)
			_bar_solid(foot, head, 0.17)
		b.board(t * Vector3(x, 1.72, -1.05), t * Vector3(x, 2.4, 1.2), 0.11, 0.1, Vector3.UP, 0.01, 0.05)
		b.board(t * Vector3(x, 1.75, 0.95), t * Vector3(x * 0.55, 2.3, 0.98), 0.09, 0.07, Vector3.BACK, 0.0, 0.02)
	for k: Array in [[2.34, 0.95], [1.78, -0.85]]:
		_pole(t * Vector3(-1.95, k[0], k[1]), t * Vector3(1.95, k[0], k[1]), 0.075)
	var rows := []
	for j in 6:
		var f := j / 5.0
		var row := PackedVector3Array()
		for i in 11:
			var g := i / 10.0
			row.append(t * Vector3(-1.85 + g * 3.7, 1.86 + f * 0.63 - 0.08 * sin(g * PI * 3.0) * float(i % 3 != 0) - 0.04 * sin(f * PI), -1.05 + f * 2.3 + (0.1 * float(i % 2) if j == 5 else 0.0)))
		rows.append(row)
	b.sheet(rows, Color(0.5, 0.49, 0.44))
	# the banker: a stone set up on two stumps to be dressed, others waiting and done
	for x: float in [-0.55, 0.25]:
		b.turned(&"wood", t * Vector3(x, -0.04, 0.15), Vector3.UP, [Vector2(0.26, 0.0), Vector2(0.23, 0.45)], 12, b.tone(0.6, 0.8))
	_stone("block_r", t * Vector3(-0.15, 0.4, 0.15), _yaw(0.12))
	_stone("block_a", t * Vector3(1.0, -0.04, -0.45), _yaw(1.45))
	_stone("block_b", t * Vector3(-1.2, -0.02, -0.4), _yaw(0.25))
	_stone("block_b", t * Vector3(-1.2, 0.56, -0.42), _yaw(3.3).scaled(Vector3(0.8, 0.7, 0.85)))
	_mallet(t * Vector3(0.1, 1.26, 0.25), Vector3(-1, 0, 0.3))
	for i in 3:   # chisels on the stone
		var p := t * Vector3(-0.45 + i * 0.09, 1.175, 0.05 + i * 0.09)
		_pole(p, p + Vector3(0.24, 0, -0.06 + 0.05 * i), 0.014, Color(0.7, 0.7, 0.72), &"iron")
	_mallet(t * Vector3(0.75, 0.1, 0.75), Vector3(0.4, 0, 1))
	_wedges(t * Vector3(-0.9, 0.03, 0.8), 3)
	_chips(-138.0, -109.7, 1.7, 55)
