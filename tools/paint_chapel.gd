extends "res://tools/paint_great_hall.gd"
## The Chapel's painted surfaces, by the same painters as the Great Hall's (owner, 2026-12-27):
##   chapel_field    a 2 m square for the wall behind the stone arches: dull red, powdered with small flowers and crosses
##   chapel_vault    a 2 m square of the vault: old blue with ochre stars, the lime showing through
##   chapel_frieze   a 2 m square whose lower meter is a painted band: a ribbon folded to and fro between two borders
##   chapel_roundel  a 2 m picture for a painted disc: the Order's cross in a ring of leaves
##   Godot_console.exe --headless --path . --script res://tools/paint_chapel.gd [-- field vault frieze roundel materials]
## then --import (once more with "materials" after the first run, so the materials find the pictures).

const CHAPEL := "res://assets/castle/chapel/"
const LEAF := Color(0.33, 0.36, 0.26)
const DARK := Color(0.26, 0.15, 0.11)
const BLUE := Color(0.175, 0.235, 0.32)


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	_dst = CHAPEL
	if args != PackedStringArray(["materials"]):
		_prepare()
		for t: Array in [["field", _field_px, 2.0], ["vault", _vault_px, 2.0], ["frieze", _frieze_px, 2.0], ["roundel", _roundel_px, 2.0]]:
			if args.is_empty() or t[0] in args:
				_paint("chapel_" + str(t[0]), 1024, t[1], float(t[2]) / 1024.0)
	_chapel_materials()
	print("chapel painted in %d ms" % (Time.get_ticks_msec() - t0))
	quit()


func _field_px(x: int, y: int) -> Array:
	var o := _old_wash(x, y)
	var p := Vector2(x, y) / 1024.0 + Vector2(_n("mid", x, y) - 0.5, _n("mid", x + 300, y) - 0.5) * 0.008
	var c := _paint_on(o[0], Color(0.43, 0.185, 0.135), 0.93, x, y, o[2])
	# Rows of flowers and crosses by turns, every other row half a step along.
	var row := floori(p.y / 0.25)
	var q := Vector2(fposmod(p.x + (0.125 if posmod(row, 2) == 1 else 0.0), 0.25) - 0.125, p.y - (row + 0.5) * 0.25)
	var r := q.length()
	if posmod(row, 2) == 0:
		var pet := 0.036 + 0.014 * cos(q.angle() * 6.0)
		c = _paint_on(c, OCHRE, _in(r - pet, 0.003) * 0.9, x, y, o[2])
		c = _paint_on(c, DARK, _in(r - 0.011, 0.003) * 0.9, x, y, o[2])
	else:
		c = _paint_on(c, OCHRE, _in(_cross(q.x / 0.05, q.y / 0.05, 0.75) * 0.05, 0.003) * 0.85, x, y, o[2])
	return [c, o[1] * 0.4]


func _vault_px(x: int, y: int) -> Array:
	var o := _old_wash(x, y)
	var p := Vector2(x, y) * 2.0 / 1024.0
	var c := _paint_on(o[0], BLUE, 0.94, x, y, o[2])
	c = c * lerpf(0.82, 1.14, _n("blotch", x + 610, y + 330))
	var g := Vector2i(floori(p.x / 0.4), floori(p.y / 0.4))
	var id := posmod(g.y, 5) * 5 + posmod(g.x, 5)
	var q := p - (Vector2(g) + Vector2(0.5, 0.5)) * 0.4 - Vector2(_hash(id, 81) - 0.5, _hash(id, 82) - 0.5) * 0.13
	var r := q.length()
	var rays := 6.0 if _hash(id, 83) < 0.6 else 8.0
	var tip := absf(cos((q.angle() + _hash(id, 84) * TAU) * rays * 0.5))
	var star := 0.016 + 0.052 * pow(tip, 3.0) * (0.75 + 0.5 * _hash(id, 85))
	c = _paint_on(c, Color(0.70, 0.57, 0.31), _in(r - star, 0.003) * 0.95, x, y, o[2])
	return [c, o[1] * 0.5]


func _frieze_px(x: int, y: int) -> Array:
	var o := _old_wash(x, y)
	var fl: float = o[2]
	var p := Vector2(x, y) * 2.0 / 1024.0 + Vector2(_n("mid", x, y) - 0.5, _n("mid", x + 300, y) - 0.5) * 0.012
	var up := 2.0 - p.y
	var c: Color = o[0]
	if up > 1.0:
		return [c, o[1]]
	for b: float in [0.10, 0.80]:
		c = _paint_on(c, RED, _in(absf(up - b) - 0.030, 0.003) * 0.92, x, y, fl)
		c = _paint_on(c, OCHRE, _in(absf(up - b - (0.052 if b < 0.5 else -0.052)) - 0.012, 0.003) * 0.9, x, y, fl)
		c = _paint_on(c, WASH, _in(Vector2(fposmod(p.x, 0.0625) - 0.03125, up - b).length() - 0.011, 0.003) * 0.9, x, y, fl)
	if up > 0.165 and up < 0.735:
		c = _paint_on(c, BLUE, 0.85, x, y, fl)
		# The ribbon runs up and down in slanting lengths, one side in the light and the next in shade.
		var step := 0.25
		var k := floori(p.x / step)
		var f := fposmod(p.x, step) / step
		var up_way := posmod(k, 2) == 0
		var mid := lerpf(0.29, 0.61, f if up_way else 1.0 - f)
		var d := absf(up - mid)
		var light := OCHRE if up_way else RED
		var body := light.lerp(WASH, 0.55 * smoothstep(0.03, 0.09, up - mid)) if up_way else light.lerp(DARK, 0.5 * smoothstep(-0.02, 0.09, mid - up))
		c = _paint_on(c, DARK, _in(d - 0.112, 0.003) * 0.95, x, y, fl)
		c = _paint_on(c, body, _in(d - 0.098, 0.003) * 0.97, x, y, fl)
		c = _paint_on(c, DARK, _in(minf(f, 1.0 - f) * step - 0.004, 0.002) * _in(d - 0.105, 0.003), x, y, fl)
		# A white flower in each hollow.
		for h: Array in [[0.0, 0.62], [0.25, 0.28]]:
			var q := Vector2(fposmod(p.x - float(h[0]) + 0.25, 0.5) - 0.25, up - float(h[1]))
			c = _paint_on(c, WASH, _in(q.length() - 0.030 - 0.012 * cos(q.angle() * 5.0), 0.003) * 0.9, x, y, fl)
			c = _paint_on(c, RED, _in(q.length() - 0.010, 0.003), x, y, fl)
	return [c, o[1] * 0.6]


func _roundel_px(x: int, y: int) -> Array:
	var o := _old_wash(x, y)
	var fl: float = o[2]
	var q := Vector2(x - 512, y - 512) / 512.0 + Vector2(_n("mid", x, y) - 0.5, _n("mid", x + 300, y) - 0.5) * 0.012
	var r := q.length()
	var a := q.angle()
	var c: Color = o[0]
	c = _paint_on(c, RED, _in(0.93 - r, 0.004) * 0.95, x, y, fl)
	c = _paint_on(c, WASH, _in(Vector2(fposmod(a, TAU / 48.0) - TAU / 96.0, 0).length() * 0.965 - 0.020, 0.004) * _in(absf(r - 0.965) - 0.018, 0.004), x, y, fl)
	if r < 0.93 and r > 0.58:   # leaves on a waving stem
		c = _paint_on(c, LEAF, 0.85, x, y, fl)
		var w := a * 8.0
		c = _paint_on(c, OCHRE, _in(absf(r - 0.755 - 0.07 * sin(w)) - 0.016, 0.004) * 0.95, x, y, fl)
		var s := fposmod(a, TAU / 8.0) / (TAU / 8.0)
		var inner := s < 0.5
		var l := Vector2((s - (0.25 if inner else 0.75)) * TAU / 8.0 * 0.755, r - (0.715 if inner else 0.795))
		var pet := 0.062 + 0.030 * cos(l.angle() * 3.0 + (PI * 0.5 if inner else -PI * 0.5))
		c = _paint_on(c, WASH if inner else OCHRE, _in(l.length() - pet, 0.004) * 0.9, x, y, fl)
		c = _paint_on(c, LEAF * 0.7, _in(l.length() - 0.018, 0.004) * 0.9, x, y, fl)
	c = _paint_on(c, OCHRE, _in(absf(r - 0.58) - 0.022, 0.004) * 0.95, x, y, fl)
	c = _paint_on(c, OCHRE, _in(absf(r - 0.92) - 0.014, 0.004) * 0.95, x, y, fl)
	c = _paint_on(c, DARK, _in(absf(r - 0.553) - 0.007, 0.003), x, y, fl)
	if r < 0.55:
		c = _paint_on(c, RED * 0.95, _in(_cross(q.x / 0.5, q.y / 0.5, 0.92) * 0.5, 0.004), x, y, fl)
		var cr := _cross(q.x / 0.5, q.y / 0.5, 0.92) * 0.5
		c = _paint_on(c, DARK, _in(absf(cr - 0.012) - 0.005, 0.003) * 0.9, x, y, fl)
	return [c, o[1] * 0.4]


func _chapel_materials() -> void:
	var sh := load("res://game/world/castle_stone.gdshader")
	for d: Array in [["field", 2.0], ["vault", 2.6], ["frieze", 2.0]]:
		var m := ShaderMaterial.new()
		m.resource_name = d[0]
		m.shader = sh
		var f := CHAPEL + "chapel_" + str(d[0])
		if ResourceLoader.exists(f + ".png"):
			m.set_shader_parameter(&"stone", load(f + ".png"))
			m.set_shader_parameter(&"stone_n", load(f + "_n.png"))
			m.set_shader_parameter(&"macro", load(DST + "castle_macro.png"))
		m.set_shader_parameter(&"tile", d[1])
		m.set_shader_parameter(&"tint", Color(1.45, 1.42, 1.35) if d[0] == "vault" else Color(1, 1, 1))
		m.set_shader_parameter(&"moss", 0.0)
		m.set_shader_parameter(&"rain", 0.0 if d[0] == "vault" else 0.3)
		m.set_shader_parameter(&"flat_from", 0.02 if d[0] == "vault" else 0.75)   # the vault is laid out from below
		ResourceSaver.save(m, CHAPEL + str(d[0]) + ".tres")
	var r := StandardMaterial3D.new()
	r.resource_name = "roundel"
	if ResourceLoader.exists(CHAPEL + "chapel_roundel.png"):
		r.albedo_texture = load(CHAPEL + "chapel_roundel.png")
	r.roughness = 0.95
	r.metallic_specular = 0.15
	r.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ResourceSaver.save(r, CHAPEL + "roundel.tres")
	# Coloured glass, laid by UV (0 to 1 across a window, meters up it): keep_daylight.gd turns `hour` down at night.
	var g := ShaderMaterial.new()
	g.resource_name = "stained"
	g.shader = load("res://game/world/stained_glass.gdshader")
	ResourceSaver.save(g, CHAPEL + "stained.tres")
