extends Node3D
## The keep's living fire: one script drives every warm light in the keep (children that are Light3D carry meta
## "e" = base energy, "p" = phase, "a" = flicker depth) and the few shared flame materials (meta "flames": the
## unshaded flame boxes) and the glow sprites' material (meta "glow"). Built by CastleDressing (Keep lighting
## rework); it lives in the baked scene, so everything it needs is stored on this node as meta.
## Cheap: a few sines per light, only for lights near the camera; far ones keep their last value.

const NEAR := 46.0

const Floors := preload("res://game/world/keep/keep_floors.gd")

var _was := Vector3(INF, INF, INF)
var _n := PackedInt32Array()   # the keep floor each lamp belongs to, -1: outside or on the roof
var _lights: Array[Light3D] = []
var _e := PackedFloat32Array()
var _p := PackedFloat32Array()
var _a := PackedFloat32Array()
var _flames: Array = []
var _flame_e := PackedFloat32Array()
var _flame_c: Array[Color] = []   # base albedo: unshaded flames show their albedo, so the pulse scales it too
var _glow: StandardMaterial3D
var _glow_a := 0.3


func _ready() -> void:
	for c in get_children():
		var l := c as Light3D
		if l == null:
			continue
		_lights.append(l)
		var at := -1
		if Floors.ROOM.grow(0.5).has_point(Vector2(l.position.x, l.position.z)) and l.position.y < 75.0:
			for k in 4:
				if l.position.y >= Floors.FLOORS[k] - 0.2:
					at = k
		_n.append(at)
		_e.append(float(l.get_meta("e", l.light_energy)))
		_p.append(float(l.get_meta("p", 0.0)))
		_a.append(float(l.get_meta("a", 0.2)))
	_flames = get_meta("flames", [])
	for m in _flames:
		_flame_e.append(BakeScene.own_value(m, &"emission_energy_multiplier"))
		_flame_c.append(BakeScene.own_value(m, &"albedo_color"))
	_glow = get_meta("glow", null) as StandardMaterial3D
	if _glow:
		_glow_a = (BakeScene.own_value(_glow, &"albedo_color") as Color).a


func _process(_dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var cam := get_viewport().get_camera_3d()
	var cp := cam.global_position if cam else Vector3.ZERO
	var here := to_local(cp)
	var step := cam != null and here.distance_squared_to(_was) > 0.25   # look again only after half a metre
	if step:
		_was = here
	for i in _lights.size():
		var l := _lights[i]
		if step:   # a lamp on a floor that is not drawn would shine up through the stone: off with it
			var on: bool = _n[i] < 0 or Floors.shown(here, _n[i])
			if l.visible != on:
				l.visible = on
			if not on:
				continue
		elif not l.visible:
			continue
		if cam and l.global_position.distance_squared_to(cp) > NEAR * NEAR:
			continue
		var p := _p[i]
		# Two slow swells and a quick shiver, never below about 60% of the light's strength.
		var f := 0.5 * sin(t * 5.3 + p) + 0.3 * sin(t * 11.7 + p * 2.3) + 0.2 * sin(t * 23.0 + p * 4.1)
		l.light_energy = _e[i] * (1.0 + _a[i] * f)
	for i in _flames.size():
		var ph := float(i) * 2.1
		var g := 0.5 * sin(t * 7.1 + ph) + 0.3 * sin(t * 13.3 + ph * 1.9) + 0.2 * sin(t * 27.0 + ph * 3.3)
		var fm := _flames[i] as StandardMaterial3D
		fm.emission_energy_multiplier = _flame_e[i] * (1.0 + 0.22 * g)
		var c0: Color = _flame_c[i]
		var k := 1.0 + 0.16 * g
		fm.albedo_color = Color(minf(c0.r * k, 1.0), minf(c0.g * k, 1.0), minf(c0.b * k, 1.0), c0.a)
	if _glow:
		var a := _glow.albedo_color
		a.a = _glow_a * (1.0 + 0.2 * sin(t * 6.1) * sin(t * 2.7))
		_glow.albedo_color = a
