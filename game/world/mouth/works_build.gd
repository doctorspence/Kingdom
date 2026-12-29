extends "res://game/world/mouth/yard_build.gd"
## The yard's timber builder, with rope and canvas, and the materials of the quarry's works and camp.

const O := "res://assets/quarry_mouth/yard/"
const OAK := "res://assets/quarry_mouth/timber/oak.tres"

static var _m := {}


func _surf(m: StringName) -> Array:
	return super(&"wood" if m in [&"endgrain", &"hewn", &"bark"] else m)   # two draws fewer


static func mat(name: StringName) -> Material:
	if _m.has(name):
		return _m[name]
	var out: Material
	match name:
		&"wood":
			var oak := (load(OAK) as ShaderMaterial).duplicate() as ShaderMaterial
			oak.set_shader_parameter(&"tint", Color(1.08, 1.04, 0.98))
			out = oak
		&"canvas", &"rope":
			var m := StandardMaterial3D.new()
			m.albedo_texture = load("res://assets/quarry_mouth/works/canvas.png" if name == &"canvas" else O + "cloth_c.png")
			m.uv1_scale = Vector3.ONE * (0.9 if name == &"canvas" else 5.0)
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.albedo_color = Color(0.95, 0.96, 0.97) if name == &"canvas" else Color(1.15, 1.1, 1.0)
			m.roughness = 0.96
			if name == &"canvas":
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
			out = m
		_:
			var m := (load(O + String(name) + ".tres") as StandardMaterial3D).duplicate() as StandardMaterial3D
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			var lift: float = {&"bark": 1.2, &"hewn": 0.85, &"iron": 0.8}[name]
			m.albedo_color = Color(lift, lift, lift)
			out = m
	_m[name] = out
	return out


## A rope through the points.
func rope(pts: Array, r := 0.022, col := Color(0.62, 0.55, 0.42)) -> void:
	var rings := []
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := d.cross(x)
		var ring := PackedVector3Array()
		for k in 4:
			var a := TAU * k / 4.0
			ring.append(pts[i] + (x * cos(a) + y * sin(a)) * r)
		rings.append(ring)
	skin(&"rope", rings, [col], true)


## A rope hanging slack between two points.
func slack(a: Vector3, b: Vector3, sag: float, r := 0.02) -> void:
	var pts := []
	for i in 7:
		var f := i / 6.0
		pts.append(a.lerp(b, f) - Vector3.UP * sin(f * PI) * sag)
	rope(pts, r)


## Turns of rope wrapped round a pole at `c`, the pole running along `axis`.
func lash(c: Vector3, axis: Vector3, r: float, turns := 4) -> void:
	axis = axis.normalized()
	var x := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := axis.cross(x)
	var pts := []
	for i in turns * 7 + 1:
		var a := TAU * i / 7.0
		pts.append(c + axis * (i / 7.0 - turns * 0.5) * 0.036 + (x * cos(a) + y * sin(a)) * r)
	rope(pts, 0.017)


## Cloth over a grid of points (rows of equal length).
func sheet(rows: Array, col: Color) -> void:
	var s := _surf(&"canvas")
	var base: int = s[0].size()
	var h: int = rows.size()
	var w: int = rows[0].size()
	var v := 0.0
	for j in h:
		if j > 0:
			v += rows[j][0].distance_to(rows[j - 1][0])
		var u := 0.0
		for i in w:
			if i > 0:
				u += rows[j][i].distance_to(rows[j][i - 1])
			var du: Vector3 = rows[j][mini(i + 1, w - 1)] - rows[j][maxi(i - 1, 0)]
			var dv: Vector3 = rows[mini(j + 1, h - 1)][i] - rows[maxi(j - 1, 0)][i]
			var shade := 0.86 + 0.14 * sin(i * 2.3 + j * 1.7) - 0.22 * float(j) / h * float(j % 2)
			_v(s, rows[j][i], du.cross(dv).normalized(), du, dv, Vector2(u, v), Color(col.r * shade, col.g * shade, col.b * shade))
	for j in h - 1:
		for i in w - 1:
			var a := base + j * w + i
			_tri(s, a, a + 1, a + w + 1)
			_tri(s, a, a + w + 1, a + w)
