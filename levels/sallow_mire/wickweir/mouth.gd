extends Node3D
## The Wickweir's flared eel pot. Local +Z faces the causeway.
## All the bent strips share a mesh. Only the burning wicks need a second surface.

const BARK := Color("574238")
const WILLOW := Color("976b43")
const ROPE := Color("b79564")
const BONE := Color("dfd1a2")
const IRON := Color("392f27")
const SEDGE := Color("777d42")
const STAVES := 36

var _rng := RandomNumberGenerator.new()
var _wood := SurfaceTool.new()
var _fire := SurfaceTool.new()
var _vertex_counts := [0, 0]


func _ready() -> void:
	_rng.seed = 731604
	_wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	_fire.begin(Mesh.PRIMITIVE_TRIANGLES)
	_basket()
	for side in [-1, 1]:
		_banks(side)
		_crown(side)
	_lamp(_rib(18, 1.0), 5.48, 1.55, true)
	var timber := StandardMaterial3D.new()
	timber.vertex_color_use_as_albedo = true
	timber.vertex_color_is_srgb = true
	timber.roughness = 0.76
	_wood.set_material(timber)
	var flame := StandardMaterial3D.new()
	flame.albedo_color = Color("ffe8af")
	flame.emission_enabled = true
	flame.emission = Color("ff9a37")
	flame.emission_energy_multiplier = 5.5
	_fire.set_material(flame)
	var shell := MeshInstance3D.new()
	shell.name = "BentWillow"
	shell.mesh = _fire.commit(_wood.commit())
	add_child(shell)
	_wood.clear()
	_fire.clear()


func _shade(paint: Color) -> Color:
	return paint * Color.WHITE.darkened(_rng.randf_range(0, 0.32))


# A continuous tapered pole with a transport frame so the bark doesn't spin
# around a bend. Each facet has its own longitudinal streak of colour.
func _pole(path: PackedVector3Array, radius: float, paint: Color, tip := 1.0,
		faces := 5, surface := _wood) -> void:
	var last := path.size() - 1
	var axis := (path[1] - path[0]).normalized()
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var streaks := PackedColorArray()
	for j in faces:
		streaks.append(_shade(paint))
	var slot := 0 if surface == _wood else 1
	var base: int = _vertex_counts[slot]
	var ring := PackedVector3Array()
	for i in path.size():
		axis = (path[mini(last, i + 1)] - path[maxi(i - 1, 0)]).normalized()
		var v := axis.cross(u).normalized()
		u = v.cross(axis)
		var r := radius * lerpf(1, tip, float(i) / last)
		for j in faces:
			var a := TAU * j / faces
			var n := u * cos(a) + v * sin(a)
			var point := path[i] + r * n
			surface.set_color(streaks[j])
			surface.set_normal(n)
			surface.add_vertex(point)
			if i == last:
				ring.append(point)
			if i:
				var curr := base + j
				var next := base + (j + 1) % faces
				surface.add_index(curr - faces)
				surface.add_index(curr)
				surface.add_index(next)
				surface.add_index(next)
				surface.add_index(next - faces)
				surface.add_index(curr - faces)
		base += faces
	# Cap exposed branch ends and the cut tops of the pilings.
	surface.set_color(paint)
	surface.set_normal(axis)
	for point in ring:
		surface.add_vertex(point)
	for j in range(1, faces - 1):
		surface.add_index(base)
		surface.add_index(base + j + 1)
		surface.add_index(base + j)
	_vertex_counts[slot] = base + faces


func _band(p: Vector3, width: float, height: float, color: Color) -> void:
	_pole([p - Vector3.UP * height * 0.5, p + Vector3.UP * height * 0.5],
		width, color, 1.0, 9)


# s travels up one jamb, over the arch and down again. t is depth.
# Straight legs give the follow camera room right up to the lintel.
func _rib(s: float, t: float, offset := 0.0) -> Vector3:
	var a := PI * clampf((s - 8) / 20, 0, 1)
	var leg := maxf(absf(s - 18) - 10, 0) / 8.0
	var flare := t * t
	var w := 3.04 + flare * 2.36 + offset
	var h := 2.14 + flare * 2.55 + offset
	var x := -cos(a) * w + 0.09 * sin(7 * t + s) * t
	var y := 3.05 + h * sin(a) - leg * 5.2 + 0.09 * sin(s * 1.7 + t)
	var z := 0.23 + t * (4.05 + 0.7 * sin(a) + 0.42 * leg)
	return Vector3(x, y, z)


func _basket() -> void:
	for i in STAVES + 1:
		var beam := PackedVector3Array()
		for step in 10:
			beam.append(_rib(i, step / 9.0))
		beam.append(_rib(i, _rng.randf_range(1.025, 1.105)))
		_pole(beam, 0.116 if i % 3 == 0 else 0.07, _shade(BARK), 0.85, 7)
	# Alternate over and under each stave. Occasional missing courses let
	# shafts of sky show through the canopy.
	for row in 33:
		if row in [8, 16, 17, 26]:
			continue
		var heavy := row in [0, 9, 21, 31, 32]
		var hoop := PackedVector3Array()
		for j in (STAVES * 2 + 1):
			var s := j * 0.5
			var weave := 0.11 * cos(PI * (s + row))
			var t := row / 32.0 + 0.005 * sin(s * 2 + row)
			hoop.append(_rib(s, t, -0.115 if heavy else weave))
		_pole(hoop, 0.136 if heavy else _rng.randf_range(0.043, 0.07),
			_shade(BARK if heavy else WILLOW), 1, 8 if heavy else 4)
	for i in range(1, STAVES, 2):
		for k in 3:
			var tie := PackedVector3Array()
			for j in 13:
				var a := TAU * j / 12
				tie.append(_rib(i + 0.25 * cos(a), 0.951 + k * 0.011 + sin(a) * 0.016,
					0.255 * cos(a) - 0.05))
			_pole(tie, 0.032, ROPE, 1, 4)


func _banks(side: int) -> void:
	# Driven piles, dark water line, and braces fanning out into the marsh.
	for i in 19:
		var p := Vector3(side * (3.08 + 0.28 * i), -2.2, _rng.randf_range(0.3, 0.66))
		var top := Vector3(p.x + side * _rng.randf_range(-0.17, 0.9),
			6.35 + 0.55 * sin(i * 0.61) + _rng.randf_range(-0.52, 0.68), p.z + 0.3)
		_pole([p, p.lerp(top, 0.54), top], 0.25, _shade(BARK), 0.62, 7)
		if i % 3 == 1:
			_pole([top, top + Vector3(side * 0.05, _rng.randf_range(0.28, 1.36), 0)],
				0.145, WILLOW, 0.03)
	for i in 5:
		var foot := Vector3(side * (5.57 + i * 0.58), -2.28, 4.92 - i * 0.32)
		var end := Vector3(side * (3.35 + i * 0.79), 7.42 - 0.34 * i, 1.16)
		_pole([foot, foot.lerp(end, 0.53) + Vector3.UP * 0.29, end], 0.259, BARK, 0.4, 8)
		_pole([foot, foot.lerp(end, 0.24)], 0.267, Color("343931"), 0.88, 8)
	for i in 2:
		var stake := Vector3(side * (4.95 + i * 2.26), -2.15, 5.01 - i * 0.59)
		var tip := stake + Vector3(side * (0.51 + i * 0.51), 7.42 - i * 1.72, 0.2)
		_pole([stake, tip], 0.235, BARK, 0.73, 9)
		for j in 6:
			_band(tip - Vector3.UP * (0.17 + j * 0.082), 0.238, 0.077, _shade(ROPE))
		var arm := tip + Vector3(-side * 1.13, -0.55, 0.4)
		_pole([tip + Vector3(side * 0.44, -0.44, -0.23), arm], 0.109, BARK)
		_lamp(arm, arm.y - 1.39 - 0.24 * side, 1.14 - i * 0.38, i == 0)
	# The fraying edge of a fishing seine, hung from its cork floats.
	var edge := PackedVector3Array()
	for i in 11:
		var s := i / 10.0
		var cork := Vector3(side * (5.35 + 2.72 * s), 4.61 - 1.63 * s - sin(PI * s), 5.18 - 0.61 * s)
		edge.append(cork)
		if i % 2 == 0:
			_band(cork, 0.094, 0.176, _shade(WILLOW))
		for dir in [-1, 1]:
			var mesh_line := PackedVector3Array([cork])
			for j in range(1, _rng.randi_range(5, 11)):
				var knot: int = i + dir * j
				if knot < 0 or knot > 10:
					break
				var t := knot / 10.0
				mesh_line.append(Vector3(side * (5.35 + 2.72 * t),
					4.61 - 1.63 * t - sin(PI * t) - j * 0.47, 5.18 - 0.61 * t - 0.09 * j))
			if mesh_line.size() > 1:
				_pole(mesh_line, 0.022, _shade(ROPE), 0.74, 3)
	_pole(edge, 0.043, ROPE)
	for i in 15:
		var start := Vector3(side * _rng.randf_range(4.26, 8.38), -1.96,
			_rng.randf_range(3.58, 6.24))
		for j in 11:
			var lean := Vector3(_rng.randf_range(-0.82, 0.82), 0, _rng.randf_range(-0.74, 0.74))
			var height := Vector3.UP * _rng.randf_range(1.76, 3.29)
			var top := start + height + lean
			_pole([start, start + height * 0.68 + lean * 0.26, top], 0.057, _shade(SEDGE), 0.04, 3)
			if j == 0:
				_pole([top - 0.36 * (Vector3.UP + lean), top], 0.064, WILLOW, 0.6)


func _crown(side: int) -> void:
	# The witches have lashed pairs of bleached fish ribs to the outer lip.
	for i in 7:
		var anchor := _rib(18 + side * (1 + i * 1.25), 1.0)
		var span := Vector3(side * (1.1 + i * 0.095), 2.13 - 0.21 * i, 0.9)
		var curve := PackedVector3Array()
		for j in 8:
			var t := j / 7.0
			curve.append(anchor + span * t + Vector3(side * 0.39, -0.16, -0.38) * sin(PI * t))
		_pole(curve, 0.151, _shade(BONE), 0.018, 7)
		var line := anchor + Vector3.BACK * 0.065
		var knot := line - Vector3.UP * _rng.randf_range(0.27, 0.87)
		_pole([line, knot], 0.024, ROPE)
		_band(knot, 0.082, 0.095, IRON)
		for j in 4:
			var end := knot + Vector3(_rng.randf_range(-0.17, 0.17), -_rng.randf_range(0.19, 0.54),
				_rng.randf_range(-0.14, 0.14))
			_pole([knot, end], 0.041, BONE if j == 0 else SEDGE, 0.06)


func _lamp(anchor: Vector3, y: float, size: float, lit: bool) -> void:
	var p := Vector3(anchor.x, y, anchor.z)
	var up := Vector3.UP * size
	_pole([anchor, p + up * 0.34], 0.034, ROPE)
	_band(p - up * 0.31, size * 0.18, 0.12 * size, IRON)
	_band(p + up * 0.33, size * 0.12, 0.11 * size, IRON)
	_band(p - up * 0.41, size * 0.069, 0.14 * size, ROPE)
	for i in 8:
		var d := Vector3(cos(i * PI / 4), 0, sin(i * PI / 4)) * size
		_pole([p - up * 0.3 + d * 0.14, p - up * 0.08 + d * 0.23,
			p + up * 0.15 + d * 0.205, p + up * 0.34 + d * 0.08], size * 0.022, WILLOW)
	_pole([p - up * 0.26, p, p + up * 0.26], 0.134 * size, Color.WHITE, 0.42, 8, _fire)
	if lit:
		var glow := OmniLight3D.new()
		glow.position = p
		glow.light_color = Color("ff9b49")
		glow.light_energy = 2.3
		glow.omni_range = 3.6 * size
		glow.distance_fade_enabled = true
		glow.distance_fade_begin = 30
		add_child(glow)
