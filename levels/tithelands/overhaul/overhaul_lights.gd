class_name TitheOverhaulLights
extends Node3D
## Tithelands overhaul lights: lantern posts on the lane mouths and candles at the shrine.
## Data lives in lights_data.gd. No shadows; lamps marked `night` follow the WindowLights rule
## (smoothstep(0.2, 0.9, DayNight.night) * (1 - DayNight.cave)); fires and candles burn always.

const DATA := preload("res://levels/tithelands/overhaul/lights_data.gd")

@export var terrain: ZoneTerrain

## Each: {night: bool, lights: Array[[Light3D, base_energy]], fx: Array[GPUParticles3D]}
var _lamps: Array = []
var _on_last := -1.0


func _ready() -> void:
	for e: Array in DATA.LIGHTS:
		_add_prop(e)
	for e: Array in DATA.OMNIS:
		_add_omni(e)
	for c: Array in DATA.CLEARINGS:
		_add_clearing(c)
	set_process(true)


var _clearings: Array = []  # [FogMaterial, density]


## A box of negative-density fog: thins the world's volumetric fog inside it.
func _add_clearing(c: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var fv := FogVolume.new()
	fv.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	fv.size = Vector3(c[2], c[3], c[4])
	var fm := FogMaterial.new()
	fm.density = c[5]
	fm.edge_fade = 0.5
	fm.height_falloff = 0.0
	fv.material = fm
	add_child(fv)
	fv.position = Vector3(c[0], _ground(c[0], c[1]) + c[3] * 0.5 - 0.5, c[1])
	_clearings.append([fm, float(c[5])])


func _ground(x: float, z: float) -> float:
	return terrain.height_at(x, z) if terrain != null else 0.0


func _load(asset: String) -> PackedScene:
	var path := asset
	if asset.begins_with("outpost:"):
		path = "res://assets/outpost/%s.scn" % asset.substr(8)
	elif asset.begins_with("props:"):
		path = "res://assets/props/%s.scn" % asset.substr(6)
	elif asset.begins_with("hideout:"):
		path = "res://assets/hideout/%s.scn" % asset.substr(8)
	if not ResourceLoader.exists(path):
		push_warning("OverhaulLights: missing asset %s" % path)
		return null
	return load(path)


func _add_prop(e: Array) -> void:
	var ps := _load(e[0])
	if ps == null:
		return
	var opts: Dictionary = e[5] if e.size() > 5 else {}
	var inst: Node3D = ps.instantiate()
	inst.name = "%s_%d" % [(e[0] as String).get_file(), get_child_count()]
	add_child(inst)
	inst.position = Vector3(e[1], _ground(e[1], e[2]) + float(e[4]), e[2])
	inst.rotation_degrees.y = e[3]
	if opts.has("scale"):
		inst.scale = Vector3.ONE * float(opts["scale"])
	if not opts.get("solid", false):
		for n in inst.find_children("*", "CollisionShape3D", true, false):
			n.queue_free()
		for n in inst.find_children("*", "StaticBody3D", true, false):
			n.queue_free()
	_register(inst, opts)


func _add_omni(e: Array) -> void:
	var opts: Dictionary = e[7] if e.size() > 7 else {}
	var l := OmniLight3D.new()
	l.light_color = e[4]
	l.light_energy = e[5]
	l.omni_range = e[6]
	l.omni_attenuation = 1.4
	add_child(l)
	l.position = Vector3(e[1], _ground(e[1], e[3]) + float(e[2]), e[3])
	if opts.get("flicker", false):
		l.set_script(load("res://assets/hideout/Materials/flicker.gd"))
		l.set("base_energy", float(e[5]))
	_register(l, opts)


## Tame every light under `root` (no shadows, capped, fading with distance) and remember it.
func _register(root: Node, opts: Dictionary) -> void:
	var entry := {"night": opts.get("night", false), "lights": [], "fx": []}
	var lights: Array = root.find_children("*", "Light3D", true, false)
	if root is Light3D:
		lights.append(root)
	for n in lights:
		var l := n as Light3D
		l.shadow_enabled = opts.get("shadow", false)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 35.0
		l.distance_fade_length = 15.0
		l.light_volumetric_fog_energy = minf(l.light_volumetric_fog_energy, 0.5)
		if opts.has("energy"):
			l.light_energy = minf(l.light_energy, float(opts["energy"]))
		if l is OmniLight3D and opts.has("range"):
			(l as OmniLight3D).omni_range = minf((l as OmniLight3D).omni_range, float(opts["range"]))
		var base := l.light_energy
		if l.get("base_energy") != null:
			l.set("base_energy", base)
		entry["lights"].append([l, base])
	if entry["night"]:
		for n in root.find_children("*", "GPUParticles3D", true, false):
			entry["fx"].append(n)
		for n in root.find_children("*", "CPUParticles3D", true, false):
			entry["fx"].append(n)
	_lamps.append(entry)


func _process(_delta: float) -> void:
	# Other systems (the intro cinematic) scale fog densities per frame; set ours again each frame.
	var open := 1.0 - DayNight.cave
	for c: Array in _clearings:
		(c[0] as FogMaterial).density = c[1] * open
	var on := smoothstep(0.2, 0.9, DayNight.night) * (1.0 - DayNight.cave)
	if is_equal_approx(on, _on_last):
		return
	_on_last = on
	for entry: Dictionary in _lamps:
		if not entry["night"]:
			continue
		for pair: Array in entry["lights"]:
			var l := pair[0] as Light3D
			l.visible = on > 0.01
			var e: float = pair[1] * on
			l.light_energy = e
			if l.get("base_energy") != null:
				l.set("base_energy", e)
		for p in entry["fx"]:
			p.emitting = on > 0.01
