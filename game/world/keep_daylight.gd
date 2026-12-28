extends Node3D
## The keep's faked daylight: the cool window fills, the pale window panes, the K4 stained glass and the Throne Hall's
## light shafts fade with DayNight (full by day, a faint moonlight at night, thinner in rain). Built by CastleDressing._k_daylight.
## Children are cool window SpotLight3Ds (narrow patches through windows) with meta "e" (their daytime energy); metas
## "shaft"/"glass" hold the shared materials, "stained" the K4 stained-glass materials (Array) and "outside" the materials
## of the outside windows (Array: the K3 two-lights, the K4 tall lights and the halls' windows, leaded_glass.gdshader).
## The Throne Hall's painted windows: "panes" (their eight materials: 0..3 east, 4..7 west), "air" (the beams' and the dust's materials), lights with
## the meta "win" (each throws its window's picture on the floor) and "sky" (the soft light of a whole wall of windows). The sun comes in from the
## east in the morning and the west after noon; it stands lower in here than outside, so its beams always reach far into the hall.

var _t := 0.0
var _shaft: StandardMaterial3D
var _glass: StandardMaterial3D
var _shaft_a := 0.2
var _glass_e := 1.4
var _stained: Array = []
var _stained_e := PackedFloat32Array()
var _outside: Array = []
var _inside: Array = []
var _panes: Array = []
var _air: Array = []
var _k4: Array = []
var _clock: Node
var _floor: ShaderMaterial

const PICTURE := 58.0   # how strong the coloured pictures on the floor are
const SKY := 1.5
const Air := preload("res://game/world/keep/air.gd")


func _ready() -> void:
	_shaft = get_meta("shaft") as StandardMaterial3D if has_meta("shaft") else null
	_glass = get_meta("glass", null) as StandardMaterial3D
	if _shaft:
		_shaft_a = (BakeScene.own_value(_shaft, &"albedo_color") as Color).a
	if _glass:
		_glass_e = BakeScene.own_value(_glass, &"emission_energy_multiplier")
	_stained = get_meta("stained", [])
	for m in _stained:
		_stained_e.append(BakeScene.own_value(m, &"emission_energy_multiplier"))
	_outside = get_meta("outside", [])
	_inside = get_meta("inside", [])
	_panes = get_meta("panes", [])
	_air = get_meta("air", [])
	for c in get_children():
		if c.has_meta("k4") or c.has_meta("win") or c.has_meta("sky"):
			_k4.append(c)
	_t = 1.0


func _process(dt: float) -> void:
	_t += dt
	if _t < 0.3:
		return
	_t = 0.0
	var day := 1.0 - smoothstep(0.15, 0.7, DayNight.night)
	if DayNight.raining:
		day *= 0.6
	var lk := lerpf(0.25, 1.0, day)
	for c in get_children():
		var l := c as Light3D
		if l and not l.has_meta("win") and not l.has_meta("sky"):
			l.light_energy = float(l.get_meta("e", 1.0)) * lk
	_great_windows()
	if _shaft:
		var a := _shaft_a * day
		_shaft.albedo_color.a = a
		for c in get_children():
			var m := c as MeshInstance3D
			if m:
				m.visible = a > 0.004
	if _glass:
		# Pale by day; at night the pane is only a dark blue sheet with a trace of moon.
		_glass.emission_energy_multiplier = _glass_e * lerpf(0.08, 1.0, day)
	for i in _stained.size():
		# The stained glass: jewel colours by day, nearly black at night (the moon barely lights it).
		(_stained[i] as StandardMaterial3D).emission_energy_multiplier = _stained_e[i] * lerpf(0.07, 1.0, day)
	for i in _outside.size():
		# Seen from outside: pale and flat by day, a warm glow at night (the fires inside).
		(_outside[i] as ShaderMaterial).set_shader_parameter(&"hour", lerpf(1.8, 0.6, day))
	for m: ShaderMaterial in _inside:   # the same windows from the hall: the sky by day, almost nothing at night
		m.set_shader_parameter(&"hour", lerpf(0.06, 1.5, day))


func _great_windows() -> void:
	if _panes.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	var here := cam != null and Air.floor_of(to_local(cam.global_position)) == 3
	for c: Node3D in _k4:
		c.visible = here
	if not here:
		return
	_cast()
	if _floor == null:
		var f := get_parent().find_child("K4Floor", true, false) as MeshInstance3D
		_floor = f.material_override as ShaderMaterial if f else null
	if _floor:
		_floor.set_shader_parameter(&"hour", lerpf(0.06, 1.5, 1.0 - DayNight.night) * (0.5 if DayNight.raining else 1.0))
	if _clock == null:
		_clock = get_tree().get_first_node_in_group(&"day_night")
	var share: float = _clock.day_share() if _clock else 0.667
	var arc := clampf((_clock.time if _clock else 0.3) / share, 0.0, 1.0)
	var day := 1.0 - DayNight.night
	var clear := day * (0.18 if DayNight.raining else 1.0)
	var gold := 1.0 - smoothstep(0.04, 0.30, minf(arc, 1.0 - arc))
	var sun := Color(1.0, 0.93, 0.80).lerp(Color(1.0, 0.62, 0.33), gold)
	var high := deg_to_rad(26.0 + 18.0 * sin(arc * PI))
	var parts: Array = []   # for each side: the way its light goes, and how much of the sun it has
	for side: float in [1.0, -1.0]:
		var turn := deg_to_rad(lerpf(-34.0, -10.0, clampf(arc / 0.55, 0.0, 1.0)) if side > 0.0 else lerpf(10.0, 34.0, clampf((arc - 0.5) / 0.5, 0.0, 1.0)))
		var way := Vector3(-side * cos(high) * cos(turn), -sin(high), cos(high) * sin(turn))
		parts.append([way, clear * (1.0 - smoothstep(0.50, 0.60, arc) if side > 0.0 else smoothstep(0.54, 0.64, arc))])
	for m: ShaderMaterial in _air:
		m.set_shader_parameter(&"east_ray", parts[0][0])
		m.set_shader_parameter(&"west_ray", parts[1][0])
		m.set_shader_parameter(&"east", _v(sun) * float(parts[0][1]))
		m.set_shader_parameter(&"west", _v(sun) * float(parts[1][1]))
	var sky := _v(Color(0.66, 0.80, 1.0).lerp(Color(0.85, 0.62, 0.55), gold * 0.6)) * (1.15 * day * (0.55 if DayNight.raining else 1.0)) + Vector3(0.030, 0.045, 0.085)
	for i in _panes.size():
		var q: Array = parts[0 if i < 4 else 1]
		var m: ShaderMaterial = _panes[i]
		m.set_shader_parameter(&"light", sky)
		m.set_shader_parameter(&"sun", _v(sun) * float(q[1]) * 1.25)
		m.set_shader_parameter(&"ray", q[0])
	for n: Node3D in _k4:   # TEST
		var off := OS.get_environment("KEEP_OFF")   # TEST
		if (n.name == "K4Beams" and "beams" in off) or (n.name == "K4Motes" and "motes" in off) or (n.has_meta("win") and "spots" in off) or (n.has_meta("sky") and "area" in off):   # TEST
			n.visible = false   # TEST
			continue   # TEST
		var l := n as Light3D
		if l == null:
			continue
		var east: bool = int(l.get_meta("win", 0)) < 4 if l.has_meta("win") else float(l.get_meta("sky")) > 0.0
		var q: Array = parts[0 if east else 1]
		if l.has_meta("win"):
			var k := int(l.get_meta("win"))
			l.light_color = sun
			l.light_energy = PICTURE * float(q[1])
			l.visible = float(q[1]) > 0.01
			var mid := Vector3(11.14 if east else -11.14, 57.0 + 10.0, -90.5 + 4.0 * (k % 4))
			l.transform = Transform3D(Basis.looking_at(q[0], Vector3.UP), mid - (q[0] as Vector3) * 45.0)
		else:
			l.light_color = Color(0.46, 0.62, 1.0).lerp(sun, 0.20 * float(q[1]))
			l.light_energy = SKY * day * (0.55 if DayNight.raining else 1.0) * (1.0 + 0.8 * float(q[1]))
			l.visible = l.light_energy > 0.01
	if get_parent().has_node("KeepAir"):
		get_parent().get_node("KeepAir").set_meta(&"sun", float(parts[0][1]) - float(parts[1][1]) + arc)


## The people in the hall throw shadows in the coloured light: their meshes join the one layer those lights look at.
func _cast() -> void:
	for g: StringName in [&"players", &"player", &"enemies", &"npcs", &"keep_figure"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is Node3D and not n.has_meta(&"k4_cast") and Air.floor_of(to_local((n as Node3D).global_position)) == 3:
				n.set_meta(&"k4_cast", true)
				for m in n.find_children("*", "GeometryInstance3D", true, false):
					(m as VisualInstance3D).layers |= 1 << 17


static func _v(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)
