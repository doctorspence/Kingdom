extends "res://game/world/mouth/mouth_part.gd"
## Cart and stores at the Gullet's mouth (art pass 2026-12-29): a broken cart loaded with stakes, hewn logs and grain sacks,
## crates, a barrel on its side, a fallen lid and loose timber. Boards: the doorway's scanned oak (Poly Haven rough_wood);
## bark, hewn wood, iron and cloth: tools/gullet_mouth/yard_tex.py; sacks: yard_sacks.py.

const Build := preload("res://game/world/mouth/yard_build.gd")
const O := "res://assets/quarry_mouth/yard/"
const OAK := "res://assets/quarry_mouth/timber/oak.tres"
const WHEEL := 0.66

var b := Build.new()


func build() -> void:
	b.rng.seed = 1229
	_cart(Vector3(-5.0, 0, 7.55), deg_to_rad(-15.0))
	_stores()
	_litter()
	_tools()
	b.for_oak()
	var made := b.meshes()
	for name: StringName in made:
		put(made[name], Transform3D.IDENTITY, _mat(name), 110.0).name = "yard_" + name


func _mat(name: StringName) -> Material:
	if name == &"wood":   # the scanned old timber the doorway wears, greyer out here in the weather
		var oak := (load(OAK) as ShaderMaterial).duplicate() as ShaderMaterial
		oak.set_shader_parameter(&"tint", Color(1.08, 1.07, 1.05))
		return oak
	var m := (load(O + String(name) + ".tres") as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	var lift: float = {&"bark": 1.25, &"hewn": 0.84, &"endgrain": 1.1, &"iron": 0.8}[name]
	m.albedo_color = Color(lift, lift, lift)
	return m


func _on_ground(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(x, ground(x, z) + y, z)


func _box_of(xf: Transform3D, centre: Vector3, size: Vector3) -> void:
	solid(xf * Transform3D(Basis.IDENTITY, centre), size)


func _sack(which: String, xf: Transform3D) -> void:
	var looks := {"grain": O + "cloth_c.png", "tile": 0.3, "tint": Color(0.7, 0.7, 0.68), "paint_a": Color(0.36, 0.27, 0.15),
		"paint_left": 1.0, "dirt": 0.95, "paint_b": Color(0.11, 0.09, 0.07), "rough": 0.97}
	put(CARVED.shape(O + which), xf, CARVED.look(O + which, looks), 90.0)


# ---- the cart -----------------------------------------------------------------------------------

func _wheel(at: Vector3, axis: Vector3, turn: float) -> void:
	axis = axis.normalized()
	var x := axis.cross(Vector3.UP).normalized()
	var y := axis.cross(x)
	var iron := Color(0.8, 0.78, 0.76)
	b.band(&"iron", at, axis, WHEEL - 0.028, WHEEL, 0.1, 0.0, TAU, 30, iron, 0.006)
	for i in 6:   # six felloes, a hair's gap between them
		b.band(&"wood", at, axis, WHEEL - 0.11, WHEEL - 0.028, 0.085, turn + TAU * i / 6.0 + 0.008, turn + TAU * (i + 1) / 6.0 - 0.008, 5, b.tone(0.55, 0.85), 0.012)
	for i in 12:
		var a := turn + TAU * (i + 0.5) / 12.0
		var d := x * cos(a) + y * sin(a)
		b.board(at + d * 0.1, at + d * (WHEEL - 0.095), 0.06, 0.042, axis, 0.0, 0.0)
	b.turned(&"wood", at, axis, [Vector2(0.075, -0.17), Vector2(0.125, -0.12), Vector2(0.14, -0.02), Vector2(0.14, 0.05), Vector2(0.095, 0.15), Vector2(0.07, 0.19)], 12, b.tone(0.5, 0.7))
	for h: float in [-0.1, 0.085]:
		var r := 0.135 if h < 0.0 else 0.123
		b.band(&"iron", at + axis * h, axis, r - 0.008, r + 0.009, 0.035, 0.0, TAU, 14, iron, 0.005)
	b.turned(&"iron", at + axis * 0.18, axis, [Vector2(0.04, 0.0), Vector2(0.038, 0.05)], 8, iron)
	b.board(at + axis * 0.215 - y * 0.06, at + axis * 0.215 + y * 0.06, 0.025, 0.018, axis, 0.0, 0.0, &"iron", iron)


func _cart(where: Vector3, yaw: float) -> void:
	where.y = ground(where.x, where.z)
	var flat := Transform3D(Basis(Vector3.UP, yaw), where)
	# the body rides tail-down and leans a little to the side you see
	var lean := Basis(Vector3.BACK, deg_to_rad(-4.0)) * Basis(Vector3.RIGHT, deg_to_rad(12.0))
	var pivot := Vector3(0, WHEEL, 0)
	var t := flat * Transform3D(lean, pivot - lean * pivot)
	var p := func(x: float, y: float, z: float) -> Vector3: return t * Vector3(x, y, z)
	var up := t.basis.y
	var side := t.basis.x
	var fwd := t.basis.z
	var iron := Color(0.8, 0.76, 0.72)
	var F := 0.93   # the floor's top
	var Z0 := -1.55
	var Z1 := 1.4
	# sills, crossbeams and floor boards
	for s: float in [-1.0, 1.0]:
		b.board(p.call(s * 0.55, F - 0.135, Z0 - 0.08), p.call(s * 0.55, F - 0.135, Z1 + 0.03), 0.12, 0.17, up, 0.008, 0.03)
	for z: float in [Z0 + 0.1, -0.75, 0.25, Z1 - 0.1]:
		b.board(p.call(-0.78, F - 0.085, z), p.call(0.78, F - 0.085, z), 0.11, 0.085, up, 0.006, 0.04)
	var x := -0.69
	for i in 6:
		var w: float = [0.22, 0.245, 0.2, 0.25, 0.215, 0.23][i]
		b.board(p.call(x + w * 0.5, F - 0.022 + b.rng.randf_range(-0.006, 0.006), Z0), p.call(x + w * 0.5, F - 0.022, Z1 + b.rng.randf_range(-0.05, 0.04)), w - 0.012, 0.042, up, 0.008, 0.05)
		x += w
	# the slatted sides, flaring outwards
	for s: float in [-1.0, 1.0]:
		var foot := func(z: float) -> Vector3: return p.call(s * 0.71, F - 0.09, z)
		var head := func(z: float, h: float) -> Vector3: return p.call(s * (0.71 + 0.2 * h / 0.74), F - 0.09 + h, z)
		var out := (side * s - up * 0.27).normalized()
		b.board(foot.call(Z0 - 0.05), foot.call(Z1 + 0.02), 0.09, 0.1, up, 0.008, 0.03)
		var z := Z0 + 0.14
		var i := 0
		while z < Z1 - 0.12:
			if not (s > 0.0 and i == 9):   # one slat gone
				var h := 0.74 if not (s > 0.0 and i == 10) else 0.43
				b.board(head.call(z, 0.02) + out * 0.012, head.call(z + b.rng.randf_range(-0.025, 0.025), h) + out * 0.012, b.rng.randf_range(0.085, 0.12), 0.032, out, 0.008, 0.02 if h > 0.6 else 0.09)
			z += 0.205
			i += 1
		b.board(head.call(Z0 - 0.12, 0.775), head.call(Z1 + 0.1, 0.775), 0.115, 0.085, up, 0.014, 0.035)
		for ze: float in [Z0 + 0.01, Z1 - 0.03]:   # corner posts
			b.board(head.call(ze, -0.1), head.call(ze, 0.92), 0.105, 0.1, out, 0.006, 0.03)
			b.board(head.call(ze, 0.7) + out * 0.056, head.call(ze, 0.83) + out * 0.056, 0.115, 0.012, out, 0.0, 0.0, &"iron", iron)
		b.board(head.call(-0.18, 0.0) + out * 0.04, head.call(0.02, 0.8) + out * 0.052, 0.07, 0.014, out, 0.0, 0.0, &"iron", iron)
	# the front board
	for k in 4:
		var h := F + 0.085 + k * 0.165
		b.board(p.call(-0.74 - k * 0.05, h, Z0 + 0.075), p.call(0.74 + k * 0.05, h + b.rng.randf_range(-0.012, 0.012), Z0 + 0.075), 0.152, 0.036, fwd, 0.01, 0.045)
	# broken shafts
	b.board(p.call(-0.55, F - 0.14, Z0 - 0.02), p.call(-0.5, F - 0.15, Z0 - 0.75), 0.11, 0.1, up, 0.01, 0.16)
	b.board(p.call(0.55, F - 0.14, Z0 - 0.02), p.call(0.53, F - 0.14, Z0 - 0.36), 0.11, 0.1, up, 0.008, 0.18)
	# the tail-board, let down on two chains
	var hinge: Vector3 = p.call(0, F - 0.05, Z1 + 0.05)
	var drop := (flat.basis.z * 0.985 - flat.basis.y * 0.17).normalized()
	var tn := drop.cross(flat.basis.x).normalized()
	if tn.y < 0.0:
		tn = -tn
	for k in 5:
		var d := 0.09 + k * 0.175
		b.board(hinge + drop * d - flat.basis.x * (0.92 + b.rng.randf_range(-0.03, 0.02)), hinge + drop * d + flat.basis.x * (0.8 + b.rng.randf_range(-0.03, 0.02)), 0.165, 0.042, tn, 0.008, 0.04)
	for s: float in [-0.56, 0.56]:
		b.board(hinge + drop * 0.02 + flat.basis.x * s + tn * 0.03, hinge + drop * 0.86 + flat.basis.x * s + tn * 0.03, 0.07, 0.016, tn, 0.0, 0.0, &"iron", iron)
		var from: Vector3 = p.call(s * 1.34, F + 0.44, Z1)
		var to := hinge + drop * 0.62 + flat.basis.x * s * 1.3
		for k in 9:   # chain links, each turned to the last
			var a := from.lerp(to, k / 9.0) - Vector3.UP * sin(k / 9.0 * PI) * 0.06
			var c := from.lerp(to, (k + 1.25) / 9.0) - Vector3.UP * sin((k + 1) / 9.0 * PI) * 0.06
			b.board(a, c, 0.028, 0.012, flat.basis.x if k % 2 == 0 else flat.basis.y, 0.0, 0.0, &"iron", iron)
		b.board(hinge + drop * 0.6 + flat.basis.x * s * 1.3 - flat.basis.x * signf(s) * 0.14, hinge + drop * 0.6 + flat.basis.x * s * 1.34, 0.04, 0.03, tn, 0.0, 0.0, &"iron", iron)
	# axle and wheels: the wheels stand on the ground, leaning with the load
	b.board(flat * Vector3(-0.93, WHEEL - 0.02, 0), flat * Vector3(0.93, WHEEL - 0.06, 0), 0.13, 0.13, flat.basis.y, 0.0, 0.0)
	for s: float in [-1.0, 1.0]:
		b.board(p.call(s * 0.55, F - 0.2, 0), flat * Vector3(s * 0.55, WHEEL, 0), 0.2, 0.14, fwd, 0.0, 0.02)
		var axis := flat.basis.x * s + Vector3.UP * (0.06 if s > 0.0 else -0.02)
		_wheel(flat * Vector3(s * 0.99, WHEEL - 0.035, 0.0), axis, 0.35 * s)
	# ---- the load
	for k in 18:   # sharpened stakes, standing at all angles against the front
		var from: Vector3 = p.call(b.rng.randf_range(-0.55, 0.55), F + 0.02, b.rng.randf_range(-1.05, -0.35))
		var dir: Vector3 = (up + side * b.rng.randf_range(-0.62, 0.34) - fwd * b.rng.randf_range(-0.05, 0.55)).normalized()
		b.stake(from, from + dir * b.rng.randf_range(1.65, 2.45), b.rng.randf_range(0.032, 0.048), 0.36, 6, &"wood", b.tone(0.5, 0.95))
	# three thick logs sliding out over the tail to the ground
	for log_: Array in [[Vector3(0.24, 1.22, 0.1), Vector2(0.38, 3.6), 0.155], [Vector3(0.55, 1.2, 0.3), Vector2(1.05, 3.25), 0.145], [Vector3(0.36, 1.48, 0.0), Vector2(0.72, 3.15), 0.14]]:
		var from: Vector3 = p.call(log_[0].x, log_[0].y, log_[0].z)
		var tip: Vector3 = flat * Vector3(log_[1].x, 0.0, log_[1].y)
		tip.y = ground(tip.x, tip.z) + (0.07 if log_[0].y < 1.4 else 0.33)
		b.stake(from, tip, log_[2], 0.62, 11)
		var mid := (from + tip) * 0.5
		var z := (tip - from).normalized()
		solid(Transform3D(Basis.looking_at(z, Vector3.UP), mid), Vector3(log_[2] * 1.9, log_[2] * 1.9, from.distance_to(tip) - 0.3))
	_sack("sack_b", t * Transform3D(Basis(Vector3.UP, 0.35).scaled(Vector3.ONE * 1.28), Vector3(-0.36, F - 0.02, 0.45)))
	_sack("sack_a", t * Transform3D(Basis(Vector3.UP, -0.5).scaled(Vector3.ONE * 1.2), Vector3(-0.28, F - 0.02, -0.22)))
	_sack("sack_c", t * Transform3D(Basis(Vector3.UP, -1.9).scaled(Vector3.ONE * 1.12), Vector3(-0.3, F - 0.02, 0.78)))
	_box_of(flat, Vector3(0, 0.86, -0.1), Vector3(2.02, 1.72, 2.95))
	_box_of(flat, Vector3(-0.08, 0.36, 1.85), Vector3(1.75, 0.72, 0.95))


# ---- crates, barrel, fallen lid -------------------------------------------------------------------

## A crate of nailed boards, its bottom middle at xf. `open`: no top boards of its own.
func _crate(xf: Transform3D, w: float, h: float, d: float, open: bool) -> void:
	var at := func(x: float, y: float, z: float) -> Vector3: return xf * Vector3(x, y, z)
	var ex := xf.basis.x
	var ey := xf.basis.y
	var ez := xf.basis.z
	var rows := 3 if h < 0.7 else 4
	var bh := h / rows
	for s: float in [-1.0, 1.0]:
		for i in rows:
			var y := bh * (i + 0.5)
			b.board(at.call(-w * 0.5, y, s * (d * 0.5 - 0.016)), at.call(w * 0.5, y, s * (d * 0.5 - 0.016)), bh - 0.018, 0.03, ez * s, 0.008, 0.025)
			b.board(at.call(s * (w * 0.5 - 0.016), y, -d * 0.5 + 0.02), at.call(s * (w * 0.5 - 0.016), y, d * 0.5 - 0.02), bh - 0.018, 0.03, ex * s, 0.008, 0.012)
		for s2: float in [-1.0, 1.0]:   # corner battens
			b.board(at.call(s * (w * 0.5 - 0.05), 0.0, s2 * (d * 0.5 + 0.012)), at.call(s * (w * 0.5 - 0.05), h + 0.012, s2 * (d * 0.5 + 0.012)), 0.085, 0.028, ez * s2, 0.004, 0.02)
		b.board(at.call(-w * 0.42, h * 0.1 if s > 0.0 else h * 0.9, s * (d * 0.5 + 0.01)), at.call(w * 0.42, h * 0.9 if s > 0.0 else h * 0.1, s * (d * 0.5 + 0.01)), 0.09, 0.024, ez * s, 0.004, 0.02)
		b.board(at.call(-w * 0.5 - 0.005, h - 0.02, s * (d * 0.5 - 0.03)), at.call(w * 0.5 + 0.005, h - 0.02, s * (d * 0.5 - 0.03)), 0.08, 0.045, ey, 0.005, 0.02)
		b.board(at.call(s * (w * 0.5 - 0.03), h - 0.02, -d * 0.5), at.call(s * (w * 0.5 - 0.03), h - 0.02, d * 0.5), 0.08, 0.045, ey, 0.005, 0.02)
	var n := 5
	for i in n:
		var x := -w * 0.5 + w * (i + 0.5) / n
		b.board(at.call(x, 0.02, -d * 0.5), at.call(x, 0.02, d * 0.5), w / n - 0.015, 0.03, ey, 0.004, 0.02)
		if not open:
			b.board(at.call(x, h + 0.012, -d * 0.52), at.call(x + b.rng.randf_range(-0.015, 0.015), h + 0.012, d * 0.52), w / n - 0.012, 0.028, ey, 0.006, 0.03)
	_box_of(xf, Vector3(0, h * 0.5, 0), Vector3(w, h, d))


func _stores() -> void:
	# the big crate, fallen on one edge and propped, its lid broken
	var w := 1.84
	var h := 1.29
	var tilt := Basis(Vector3.UP, 0.12) * Basis(Vector3.BACK, deg_to_rad(-33.0))
	var edge := _on_ground(-3.32, 4.65, 0.2)
	b.board(_on_ground(-3.43, 4.0, 0.1), _on_ground(-3.38, 5.15, 0.1), 0.26, 0.2, Vector3.UP, 0.0, 0.06)
	var big := Transform3D(tilt, edge - tilt * Vector3(w * 0.5, 0, 0))
	_crate(big, w, h, 0.98, true)
	for l: Array in [[-0.42, -0.62, -0.3, 0.5, 0.075], [-0.14, -0.5, -0.2, 0.62, 0.05], [0.16, -0.56, 0.04, 0.3, 0.06], [0.44, -0.45, 0.52, 0.55, 0.048]]:
		b.board(big * Vector3(l[0], h + l[4] * 0.4, l[1]), big * Vector3(l[2], h + l[4], l[3]), 0.2, 0.032, big.basis.y, 0.012, 0.07)
	b.board(big * Vector3(-0.62, h + 0.085, 0.1), big * Vector3(0.55, h + 0.095, 0.16), 0.09, 0.028, big.basis.y, 0.006, 0.05)
	var prop := big * Vector3(-w * 0.34, 0, 0)
	var lift := prop.y - ground(prop.x, prop.z)
	for k in 2:
		b.board(_on_ground(prop.x - 0.08, prop.z - 0.45, lift * (0.25 + 0.5 * k)), _on_ground(prop.x + 0.08, prop.z + 0.45, lift * (0.25 + 0.5 * k)), 0.2, lift * 0.5, Vector3.UP, 0.0, 0.05)
	# a small crate with a tied sack on it
	var small := Transform3D(Basis(Vector3.UP, 0.55), _on_ground(-3.12, 6.95))
	_crate(small, 0.64, 0.7, 0.6, false)
	_sack("sack_a", small * Transform3D(Basis(Vector3.UP, 0.9).scaled(Vector3(0.7, 0.86, 0.7)), Vector3(0.0, 0.72, 0.0)))
	# a broken lid fallen into a peak
	var tent := Transform3D(Basis(Vector3.UP, 0.75), _on_ground(-3.4, 8.2))
	var t := func(x: float, y: float, z: float) -> Vector3: return tent * Vector3(x, y, z)
	for s: float in [-1.0, 1.0]:
		var foot := Vector3(s * 0.4, 0.02, 0.0)
		var top := Vector3(-s * 0.02, 0.46 + (0.02 if s > 0.0 else 0.0), 0.0)
		var n := (tent.basis * Vector3(s * 0.75, 0.66, 0)).normalized()
		for k in 3:
			var z := -0.2 + k * 0.2
			if s > 0.0 and k == 2:
				top = foot.lerp(top, 0.62)
			b.board(t.call(foot.x, foot.y, z), t.call(top.x, top.y, z), 0.185, 0.032, n, 0.008, 0.06)
		b.board(t.call(s * 0.28 + s * 0.022, 0.15, -0.34), t.call(s * 0.28 + s * 0.022, 0.15, 0.3), 0.075, 0.028, n, 0.004, 0.03)
	_box_of(tent, Vector3(0, 0.23, 0), Vector3(0.78, 0.46, 0.6))
	_barrel(Vector3(-4.05, 0, 8.8), 0.45, 0.33, 0.9)


## A barrel on its side: staves that swell in the middle, iron hoops, sunk heads.
func _barrel(at: Vector3, yaw: float, r: float, length: float) -> void:
	var axis := Basis(Vector3.UP, yaw) * Vector3.RIGHT
	at.y = ground(at.x, at.z) + r - 0.02
	var x := axis.cross(Vector3.UP).normalized()
	var y := axis.cross(x)
	var rad := func(f: float) -> float: return r * (0.82 + 0.18 * sin(f * PI))
	var n := 18
	for i in n:
		var col := b.tone(0.5, 0.85)
		var a0 := TAU * i / n + 0.012
		var a1 := TAU * (i + 1) / n - 0.012
		var rings := []
		var reach := b.rng.randf_range(-0.012, 0.012)
		for j in 7:
			var f := j / 6.0
			var o: float = rad.call(f)
			var c := at + axis * ((f - 0.5) * (length + reach))
			var ring := PackedVector3Array()
			for q: Array in [[a0, o - 0.008], [a0 + 0.04, o], [a1 - 0.04, o], [a1, o - 0.008], [a1, o - 0.035], [a0, o - 0.035]]:
				ring.append(c + (x * cos(q[0]) + y * sin(q[0])) * q[1])
			rings.append(ring)
		var e := col.lightened(0.25)
		b.skin(&"wood", rings, [e, col, e, col, col.darkened(0.3), col], false, Vector2(b.rng.randf() * 2.0, b.rng.randf()))
		b.cap(&"endgrain", rings[0], -axis, col)
		b.cap(&"endgrain", rings[6], axis, col)
	for s: float in [-1.0, 1.0]:
		var head := PackedVector3Array()
		for i in n:
			var a := TAU * i / n
			head.append(at + axis * s * (length * 0.5 - 0.055) + (x * cos(a) + y * sin(a)) * (r * 0.82 - 0.02))
		b.cap(&"wood", head, axis * s, b.tone(0.45, 0.65))
		for f: float in [0.07, 0.27]:
			var o: float = rad.call(f)
			b.band(&"iron", at + axis * s * (0.5 - f) * length, axis, o - 0.008, o + 0.011, 0.042, 0.0, TAU, 22, Color(0.85, 0.8, 0.75), 0.004)
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = length
	_shape(cyl, Transform3D(Basis(x, axis, -y), at))


# ---- loose timber on the ground --------------------------------------------------------------------

func _litter() -> void:
	for l: Array in [[-3.2, 8.4, -3.05, 9.7], [-4.0, 10.3, -5.1, 11.0], [-3.1, 6.1, -3.9, 5.75], [-7.4, 10.0, -6.9, 11.4], [-4.6, 11.6, -3.3, 11.3], [-7.6, 7.0, -7.0, 8.9]]:
		b.stake(_on_ground(l[0], l[1], 0.045), _on_ground(l[2], l[3], 0.04), 0.042, 0.3, 6, &"wood", b.tone(0.6, 0.9))
	for l: Array in [[-3.0, 7.0, -3.5, 7.45, 0.13], [-4.9, 10.5, -3.9, 10.05, 0.17], [-3.3, 9.9, -3.0, 10.8, 0.1], [-6.6, 10.9, -5.8, 11.9, 0.15], [-4.7, 4.3, -3.4, 4.2, 0.16]]:
		b.board(_on_ground(l[0], l[1], 0.022), _on_ground(l[2], l[3], 0.028), l[4], 0.034, Vector3.UP, 0.006, 0.09)
	# a board leaning on the big crate's far side
	b.board(_on_ground(-5.3, 5.3), _on_ground(-4.85, 4.75, 1.3), 0.17, 0.035, Vector3(1, 0.4, 0.6), 0.02, 0.07)


# ---- tools and broken gear, dropped where the work stopped ------------------------------------------

func _rod(a: Vector3, c: Vector3, r: float, col: Color) -> void:
	b.turned(&"wood", a, c - a, [Vector2(r * 0.8, 0.0), Vector2(r, 0.04), Vector2(r * 0.88, a.distance_to(c) * 0.6), Vector2(r, a.distance_to(c))], 7, col)


## A pick: ash haft from its butt to the head, a curved iron head drawn to two points.
func _pick(butt: Vector3, head: Vector3, face: Vector3) -> void:
	var z := (head - butt).normalized()
	face = (face - z * z.dot(face)).normalized()   # the flat of the pick looks this way
	_rod(butt, head + z * 0.05, 0.027, b.tone(0.6, 0.85))
	var rad := 0.5
	var centre := head - z * (rad - 0.02)
	var x := face.cross(Vector3.UP if absf(face.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := face.cross(x)
	var mid := atan2(z.dot(y), z.dot(x))
	var iron := Color(0.85, 0.82, 0.8)
	for k: Array in [[-0.62, -0.42, 0.012], [-0.42, -0.2, 0.028], [-0.2, 0.2, 0.046], [0.2, 0.42, 0.028], [0.42, 0.62, 0.012]]:
		b.band(&"iron", centre, face, rad - k[2] * 0.5, rad + k[2] * 0.5, k[2], mid + k[0], mid + k[1], 2, iron, 0.004)


## A wooden spade shod with iron, as they dug then.
func _spade(top: Vector3, foot: Vector3, face: Vector3) -> void:
	var z := (foot - top).normalized()
	var neck := foot - z * 0.36
	face = (face - z * z.dot(face)).normalized()
	var x := face.cross(z)
	_rod(top, neck + z * 0.04, 0.025, b.tone(0.6, 0.85))
	_rod(top - x * 0.07, top + x * 0.07, 0.022, b.tone(0.55, 0.75))
	b.board(neck, foot - z * 0.07, 0.21, 0.032, face, 0.004, 0.012)
	b.board(foot - z * 0.085, foot, 0.222, 0.044, face, 0.0, 0.006, &"iron", Color(0.85, 0.82, 0.8))


func _tools() -> void:
	var iron := Color(0.5, 0.52, 0.55)
	# pick and spade propped against the small crate, on the side toward the way
	_pick(_on_ground(-2.82, 7.72, 0.03), _on_ground(-3.08, 7.33, 0.74), Vector3(0.35, 0.45, 1.0))
	_spade(_on_ground(-2.78, 6.72, 0.98), _on_ground(-2.66, 6.5, 0.02), Vector3(1, 0.3, 0.3))
	_box_of(Transform3D(Basis.IDENTITY, _on_ground(-2.75, 6.95)), Vector3(0, 0.45, 0), Vector3(0.22, 0.9, 0.8))
	# mallet, iron wedges and a half-split billet, left where they were being used
	var head := _on_ground(-3.05, 10.05, 0.1)
	var ax := Vector3(0.8, 0.0, 0.6).normalized()
	b.turned(&"wood", head - ax * 0.16, ax, [Vector2(0.085, 0.0), Vector2(0.102, 0.04), Vector2(0.105, 0.28), Vector2(0.09, 0.32)], 12, b.tone(0.55, 0.75))
	_rod(head, _on_ground(-2.75, 9.55, 0.03), 0.024, b.tone(0.6, 0.85))
	for w: Array in [[-3.22, 10.2, 0.7], [-3.08, 10.34, 2.3], [-3.5, 10.62, 4.0]]:
		var d := Vector3(cos(w[2]), 0.0, sin(w[2]))
		var at := _on_ground(w[0], w[1], 0.03)
		b.board(at - d * 0.1, at + d * 0.03, 0.075, 0.055, Vector3.UP, 0.0, 0.0, &"iron", iron)
		b.board(at + d * 0.02, at + d * 0.13, 0.072, 0.022, Vector3.UP, 0.0, 0.0, &"iron", iron)
	b.stake(_on_ground(-3.65, 10.6, 0.06), _on_ground(-3.05, 10.9, 0.055), 0.075, 0.06, 7, &"bark", b.tone(0.5, 0.65))
	# the broken wheel's own pieces
	var c := _on_ground(-4.15, 10.55, 0.04)
	b.band(&"wood", c, Vector3(0.12, 1.0, 0.05), WHEEL - 0.11, WHEEL - 0.028, 0.08, -0.3, 1.0, 7, b.tone(0.55, 0.8), 0.012)
	b.band(&"iron", c + Vector3(0.1, 0.0, 0.12), Vector3(-0.06, 1.0, 0.04), WHEEL - 0.028, WHEEL, 0.07, 0.5, 2.3, 10, iron, 0.006)
	for sp: Array in [[-3.6, 10.0, -3.95, 10.3], [-4.6, 10.7, -4.3, 11.05]]:
		_rod(_on_ground(sp[0], sp[1], 0.028), _on_ground(sp[2], sp[3], 0.028), 0.026, b.tone(0.55, 0.8))
	_barrow(Transform3D(Basis(Vector3.UP, -0.65) * Basis(Vector3.RIGHT, 1.25), _on_ground(-6.95, 10.95, 0.3)))
	_barrel(Vector3(-7.45, 0, 10.0), 2.1, 0.17, 0.34)   # a bucket kicked over


## A hand barrow thrown on its side, one slat gone and a handle snapped.
func _barrow(t: Transform3D) -> void:
	for s: float in [-1.0, 1.0]:
		b.board(t * Vector3(-0.85 if s > 0.0 else -0.5, 0, s * 0.3), t * Vector3(0.85, 0, s * 0.3), 0.065, 0.07, t.basis.y, 0.01, 0.02 if s > 0.0 else 0.12)
		for x: float in [-0.35, 0.42]:
			b.board(t * Vector3(x, 0, s * 0.3), t * Vector3(x, -0.36, s * 0.31), 0.06, 0.06, t.basis.x, 0.0, 0.03)
		b.board(t * Vector3(-0.45, 0.13, s * 0.33), t * Vector3(0.52, 0.13, s * 0.33), 0.15, 0.028, t.basis.z * s, 0.01, 0.05)
	for i in 6:
		if i != 2:
			b.board(t * Vector3(-0.42 + i * 0.18, 0.045, -0.34), t * Vector3(-0.42 + i * 0.18, 0.045, 0.34), 0.16, 0.028, t.basis.y, 0.006, 0.03)
	_box_of(t, Vector3(0, -0.08, 0), Vector3(1.4, 0.5, 0.7))
