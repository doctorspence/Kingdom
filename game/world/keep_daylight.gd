extends Node3D
## The keep's faked daylight: the cool window fills, the pale window panes, the K4 stained glass and the Throne Hall's
## light shafts fade with DayNight (full by day, a faint moonlight at night, thinner in rain). Built by CastleDressing._k_daylight.
## Children are cool window SpotLight3Ds (narrow patches through windows) with meta "e" (their daytime energy); metas
## "shaft"/"glass" hold the shared materials, "stained" the K4 stained-glass materials (Array) and "outside" the materials
## of the outside windows (Array: the K3 two-lights, the K4 tall lights and the halls' windows, leaded_glass.gdshader).

var _t := 0.0
var _shaft: StandardMaterial3D
var _glass: StandardMaterial3D
var _shaft_a := 0.2
var _glass_e := 1.4
var _stained: Array = []
var _stained_e := PackedFloat32Array()
var _outside: Array = []
var _inside: Array = []


func _ready() -> void:
	_shaft = get_meta("shaft", null) as StandardMaterial3D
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
		if l:
			l.light_energy = float(l.get_meta("e", 1.0)) * lk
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
