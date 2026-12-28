extends RefCounted
## The crown of lights: a city wall of gilt copper, 7 m across, twelve towers and twelve walls between them, 72 candles, hung by twelve rods
## from a gilt ball on one great chain. Sculpted pieces: tools/keep/pieces/k4_crown.py; hoops, rods, ball and chain are made here.

const M := preload("res://game/world/keep/k4_make.gd")
const Y := 10.35      # the foot of the wall over the floor
const R := 3.5
const K4 := "res://assets/castle/keep/k4/"
const BALL := 14.15
const LOW := 0.0


static func gilt(name: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(K4 + "k4_gilt.gdshader")
	m.resource_name = name
	m.set_shader_parameter(&"carve", load(K4 + name + "_n.png"))
	m.set_shader_parameter(&"marks", load(K4 + name + "_m.png"))
	m.set_shader_parameter(&"mirror", 0.5)   # (the reflection probe does the rest)
	m.set_shader_parameter(&"macro", load("res://assets/castle/stone/castle_macro.png"))
	return m


## A candle on its spike and pan; the pan at the origin, the wick 0.31 m up.
static func candle() -> ArrayMesh:
	var m := M.new()
	m.paint = M.GOLD
	m.turn(M.Line2.new(0.0, -0.10).to(0.016, -0.09).to(0.016, -0.01).to(0.075, 0.02).to(0.08, 0.035).to(0.04, 0.03).to(0.03, 0.05).to(0.0, 0.05), Vector3.ZERO, 8)
	m.paint = Color(0.70, 0.60, 0.42, 0.5)
	m.turn(M.Line2.new(0.034, 0.03).to(0.036, 0.09).to(0.030, 0.10).to(0.030, 0.30).to(0.022, 0.31).to(0.0, 0.305), Vector3.ZERO, 8)
	return m.mesh()


static func hang(room: RefCounted) -> void:
	var o := Vector3(0, room.fy + Y, -84.5)
	var towers := []
	var walls := []
	var candles := []
	for k in 12:
		var a := TAU * k / 12.0
		var n := Vector3(sin(a), 0, cos(a))
		towers.append(Transform3D(Basis(Vector3.UP, a), o + n * R))
		var b := a + PI / 12.0
		var nb := Vector3(sin(b), 0, cos(b))
		var w := Transform3D(Basis(Vector3.UP, b), o + nb * R * cos(PI / 12.0))
		walls.append(w)
		for x: float in [-0.60, -0.40, -0.20, 0.20, 0.40, 0.60]:
			candles.append(w * Transform3D(Basis(Vector3.UP, x * 9.0 + k), Vector3(x, 0.80, 0.0)))
	room.many(load(K4 + "crown_tower.obj"), towers, gilt("crown_tower"), 0.0, false)
	room.many(load(K4 + "crown_wall.obj"), walls, gilt("crown_wall"), 0.0, false)
	room.many(candle(), candles, room.stone(), 40.0, false)
	for c: Transform3D in candles:
		var p: Vector3 = c.origin + Vector3(0, 0.31, 0)
		room.d._k_flame(p - Vector3(0, 0.02, 0), 0.235, 0.115)
	for k in 24:
		var a := TAU * k / 24.0
		room.d._k_halo(o + Vector3(sin(a) * R, 1.24, cos(a) * R), 1.25)
	# hoops inside the wall, rods, ball, chain
	var m := M.new()
	m.at = Transform3D(Basis.IDENTITY, o)
	m.paint = M.GOLD
	for h: Array in [[0.03, 0.07], [0.60, 0.05]]:
		m.turn(M.Line2.new(R - 0.13, h[0] - h[1]).to(R - 0.07, h[0] - h[1] * 1.3).to(R - 0.07, h[0] + h[1] * 1.3).to(R - 0.13, h[0] + h[1]).to(R - 0.15, h[0]).to(R - 0.13, h[0] - h[1]), Vector3.ZERO, 72)
	var up := BALL - Y
	for k in 12:
		var a := TAU * k / 12.0
		var n := Vector3(sin(a), 0, cos(a))
		var p0 := n * R + Vector3(0, 1.36, 0)
		var p1 := n * 0.30 + Vector3(0, up - 0.12, 0)
		var pts := []
		var ups := []
		for i in 9:
			var t := i / 8.0
			pts.append(p0.lerp(p1, t) - Vector3(0, sin(PI * t) * 0.16, 0))
			ups.append(Vector3(n.z, 0, -n.x))
		m.cord(pts, ups, 0.017, 3, true)
		for i: int in [2, 4, 6]:
			m.turn(M.Line2.new(0.0, -0.085).to(0.035, -0.07).to(0.062, -0.03).to(0.066, 0.0).to(0.062, 0.03).to(0.035, 0.07).to(0.0, 0.085), pts[i], 10)
	var r := 0.34
	var l := M.Line2.new(0.0, up - r - 0.22).to(0.05, up - r - 0.17).to(0.03, up - r - 0.10)
	l.roll(0.0, up, r, -78, -12, 6).to(r + 0.05, up - 0.05).to(r + 0.05, up + 0.05).roll(0.0, up, r, 12, 78, 6).to(0.05, up + r + 0.06).to(0.0, up + r + 0.08)
	m.turn(l, Vector3.ZERO, 28)
	room.put(m.mesh(), Transform3D.IDENTITY, room.stone(), 0.0, false)
	var link := M.new()
	link.paint = M.GOLD
	var ring := []
	var side := []
	for i in 17:
		var a := TAU * i / 16.0
		ring.append(Vector3(cos(a) * 0.062, sin(a) * 0.105, 0))
		side.append(Vector3.BACK)
	link.cord(ring, side, 0.019, 3, true)
	var links := []
	var y: float = o.y + up + r + 0.12
	var k := 0
	while y < room.fy + 17.3:
		links.append(Transform3D(Basis(Vector3.UP, PI * 0.5 * (k % 2) + 0.4), Vector3(0, y, -84.5)))
		y += 0.165
		k += 1
	room.many(link.mesh(), links, room.stone(), 0.0, false)
