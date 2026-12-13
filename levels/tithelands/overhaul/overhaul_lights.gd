class_name TitheOverhaulLights
extends Node3D
## Tithelands overhaul lights: lantern posts on the lane mouths and candles at the shrine.
## Data lives in lights_data.gd. No shadows; lamps marked `night` follow the WindowLights rule
## (smoothstep(0.2, 0.9, DayNight.night) * (1 - DayNight.cave)); fires and candles burn always.

const DATA := preload("res://levels/tithelands/overhaul/lights_data.gd")
const POOLS := preload("res://levels/tithelands/overhaul/materials/light_pools.gd")
const LIFE := preload("res://levels/tithelands/overhaul/materials/distant_life.gd")
const GLOW := "res://assets/buildings/materials/glow.tres"

@export var terrain: ZoneTerrain
## Off = no light pools (for A/B shots: set:OverhaulLights.pools_on=false).
@export var pools_on := true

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
	for c: Array in DATA.CORRIDORS:
		_add_corridor(c)
	if DisplayServer.get_name() != "headless" and pools_on:
		for e: Array in DATA.POOLS:
			_add_pool(e)
		# The buildings stand on the ground after the first frames; WindowLights waits 0.5 s too.
		get_tree().create_timer(0.8).timeout.connect(_add_window_pools)
		get_tree().create_timer(1.0).timeout.connect(_add_distant_life)
		get_tree().create_timer(1.0).timeout.connect(_darken_farm1)
		get_tree().create_timer(1.2).timeout.connect(_find_day_lamps)
	process_priority = 100  # after WindowLights, so the day window glow below wins over its "off by day"
	_add_day_fill()
	set_process(true)


var _fill: OmniLight3D
var _day_lamps: Array[OmniLight3D] = []


## Round 4: the one weak warm fill over the green and the alehouse yard (no shadow).
func _add_day_fill() -> void:
	var f: Array = DATA.DAY_FILL
	_fill = OmniLight3D.new()
	_fill.light_color = f[3]
	_fill.light_energy = f[4]
	_fill.omni_range = f[5]
	_fill.omni_attenuation = 0.9
	_fill.shadow_enabled = false
	_fill.light_volumetric_fog_energy = 0.0
	_fill.light_specular = 0.0
	add_child(_fill)
	_fill.position = Vector3(f[0], _ground(f[0], f[2]) + float(f[1]), f[2])


## The WindowLights lamps of the occupied cottages (never freed: WindowLights loops over them).
func _find_day_lamps() -> void:
	var wl := get_parent().get_node_or_null("DayNight/WindowLights")
	if wl == null:
		return
	var best := {}
	for l in wl.get_children():
		if not (l is OmniLight3D):
			continue
		var p := (l as Node3D).global_position
		for i in DATA.WINDOW_HOUSES.size():
			var h: Array = DATA.WINDOW_HOUSES[i]
			if Vector2(p.x, p.z).distance_to(Vector2(h[0], h[1])) < 9.0:
				# At most one lamp per cottage by day (perf): the one nearest the road (smallest |x|).
				if not best.has(i) or absf(p.x) < absf((best[i] as Node3D).global_position.x):
					best[i] = l
				break
	for i: int in best:
		_day_lamps.append(best[i])


## Night pools: [Decal, kind, flicker_phase, flickers]
var _pools: Array = []


func _make_pool(kind: String, size: Vector3) -> Decal:
	var d := Decal.new()
	POOLS.apply(d, kind)
	d.size = size
	d.visible = false
	add_child(d)
	_pools.append([d, kind, float(_pools.size()) * 1.7, kind == "fire"])
	return d


func _add_pool(e: Array) -> void:
	if e[0] == "ground":
		var d := _make_pool(e[4], Vector3(e[3], 2.6, e[3]))
		d.position = Vector3(e[1], _ground(e[1], e[2]) + 0.7, e[2])
	else:
		# Wall splash: the decal's Y axis points out of the wall, so it projects into the wall.
		var d := _make_pool(e[7], Vector3(e[5], 1.4, e[6]))
		var n := Vector3(cos(deg_to_rad(e[4])), 0.0, sin(deg_to_rad(e[4])))
		var xa := Vector3.UP.cross(n).normalized()
		d.basis = Basis(xa, n, xa.cross(n))
		d.position = Vector3(e[1], _ground(e[1], e[3]) + float(e[2]), e[3])


## One pool in front of each lit window pane group (same grouping as WindowLights), nearest
## the road first, at most WINDOW_MAX per cottage.
func _add_window_pools() -> void:
	if not ResourceLoader.exists(GLOW):
		return
	var glow: Material = load(GLOW)
	var found := {}  # house index -> [[dist_to_road, Vector3 at, Vector3 out]]
	var root := get_parent()
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := mi.global_transform
		var hi := -1
		for i in DATA.WINDOW_HOUSES.size():
			var h: Array = DATA.WINDOW_HOUSES[i]
			if Vector2(xf.origin.x, xf.origin.z).distance_to(Vector2(h[0], h[1])) < 9.0:
				hi = i
				break
		if hi < 0:
			continue
		for s in mi.mesh.get_surface_count():
			if mi.get_active_material(s) != glow:
				continue
			var middle: Vector3 = xf * mi.get_aabb().get_center()
			var groups: Array = []
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var p: Vector3 = xf * v
				var hit := false
				for g: Array in groups:
					if p.distance_to((g[0] as Vector3) / float(g[1])) < 1.8:
						g[0] += p
						g[1] += 1
						hit = true
						break
				if not hit:
					groups.append([p, 1])
			for g: Array in groups:
				var at: Vector3 = (g[0] as Vector3) / float(g[1])
				var out := Vector3(at.x - middle.x, 0.0, at.z - middle.z).normalized()
				if not found.has(hi):
					found[hi] = []
				found[hi].append([absf(at.x), at, out])
	for hi: int in found:
		var list: Array = found[hi]
		list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for k in mini(list.size(), DATA.WINDOW_MAX):
			var at: Vector3 = list[k][1]
			var out: Vector3 = list[k][2]
			var c := at + out * 1.6
			var d := _make_pool("window", Vector3(4.6, 2.6, 4.6))
			d.position = Vector3(c.x, _ground(c.x, c.z) + 0.7, c.z)
			if _on_last > 0.01:
				d.visible = true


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


## A long thin box of negative-density fog from (x0, z0) to (x1, z1): a sightline kept a little clearer.
func _add_corridor(c: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var a := Vector2(c[0], c[1])
	var b := Vector2(c[2], c[3])
	var mid := (a + b) * 0.5
	var fv := FogVolume.new()
	fv.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	fv.size = Vector3(c[4], c[5], a.distance_to(b))
	var fm := FogMaterial.new()
	fm.density = c[6]
	fm.edge_fade = 0.6
	fm.height_falloff = 0.0
	fv.material = fm
	add_child(fv)
	var gy := minf(_ground(a.x, a.y), _ground(b.x, b.y))
	fv.position = Vector3(mid.x, gy + c[5] * 0.5 - 1.0, mid.y)
	fv.rotation.y = atan2(b.x - a.x, b.y - a.y)  # local +Z along the corridor
	_clearings.append([fm, float(c[6])])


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
	var entry := {"night": opts.get("night", false), "dusk": opts.get("dusk", false), "lights": [], "fx": []}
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
	var dusk_on := smoothstep(0.04, 0.4, DayNight.night) * (1.0 - DayNight.cave)
	var day := (1.0 - smoothstep(0.1, 0.6, DayNight.night)) * (1.0 - DayNight.cave)
	if _fill != null:
		_fill.visible = day > 0.01
		_fill.light_energy = float(DATA.DAY_FILL[4]) * day
	for l in _day_lamps:
		var want: float = 2.6 * DATA.WINDOW_DAY * day
		if want > l.light_energy:
			l.visible = true
			l.light_energy = want
	if _cards != null:
		(_cards.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("night", on)
		_cards.visible = on > 0.01
	for sp in _smokes:
		sp.emitting = DayNight.cave < 0.5
	if not _smokes.is_empty():
		LIFE.tint_smoke(DayNight.night)
	if _wisp != null:
		var camp := get_tree().get_first_node_in_group(&"camp") as Camp
		_wisp.emitting = DayNight.cave < 0.5 and (camp == null or not camp.is_active())
	if on > 0.01:
		var t := Time.get_ticks_msec() * 0.001
		for p: Array in _pools:
			var f := 1.0
			if p[3]:
				f = 0.86 + 0.14 * sin(t * 9.0 + p[2]) * sin(t * 5.3 + p[2] * 2.0)
			(p[0] as Decal).emission_energy = POOLS.energy(p[1]) * on * f
	_dusk_lamps(dusk_on)
	if is_equal_approx(on, _on_last):
		return
	_on_last = on
	for p: Array in _pools:
		(p[0] as Decal).visible = on > 0.01
	for entry: Dictionary in _lamps:
		if not entry["night"] or entry["dusk"]:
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


var _dusk_last := -1.0


## Lamps marked `dusk` (the alehouse lantern, the camp embers) come on early, from the first dusk.
func _dusk_lamps(d: float) -> void:
	if is_equal_approx(d, _dusk_last):
		return
	_dusk_last = d
	for entry: Dictionary in _lamps:
		if not entry["dusk"]:
			continue
		for pair: Array in entry["lights"]:
			var l := pair[0] as Light3D
			l.visible = d > 0.01
			var e: float = pair[1] * d
			l.light_energy = e
			if l.get("base_energy") != null:
				l.set("base_energy", e)
		for p in entry["fx"]:
			p.emitting = d > 0.01


# ---- distant smoke and lights (round 2 item 4) ------------------------------

var _smokes: Array[GPUParticles3D] = []
var _cards: MeshInstance3D
var _wisp: GPUParticles3D


## Finds a building by name: ["outpost", scene] under Outpost, ["place", node] under Places.
func _find_building(src: Array) -> Node3D:
	var root := get_parent()
	if src[0] == "place":
		return root.get_node_or_null("Places/%s" % src[1]) as Node3D
	var outpost := root.get_node_or_null("Outpost")
	if outpost == null:
		return null
	for g in outpost.get_children():
		for n in g.get_children():
			if n is Node3D and n.scene_file_path.ends_with("/%s.scn" % src[1]):
				return n as Node3D
	return null


## World-space box around every mesh under `n`.
func _world_box(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		box = AABB(n.global_position - Vector3(3, 0, 3), Vector3(6, 4, 6))
	return box


## Round 3: the baked chimney smoke on the lived-in cottages is round balls; hide it and put a thin,
## stretched, leaning thread on the same chimney top. Farm1 is cold and has none.
func _add_chimney_smoke() -> void:
	for nm: String in DATA.CHIMNEY_HOUSES:
		var h := get_parent().get_node_or_null("Places/%s" % nm) as Node3D
		if h == null:
			continue
		for s in h.find_children("Smoke", "", true, false):
			var old := s as Node3D
			if old == null or old.get_meta(&"r3_replaced", false):
				continue
			old.set_meta(&"r3_replaced", true)
			if old is GPUParticles3D:
				(old as GPUParticles3D).emitting = false
			old.visible = false
			var p := LIFE.chimney_smoke()
			add_child(p)
			p.global_position = old.global_position
			_smokes.append(p)
	# The cold hearth: one faint wisp, no flame.
	_wisp = LIFE.wisp()
	add_child(_wisp)
	_wisp.position = Vector3(DATA.CAMP_WISP.x, _ground(DATA.CAMP_WISP.x, DATA.CAMP_WISP.y) + 0.7, DATA.CAMP_WISP.y)


func _add_distant_life() -> void:
	_add_chimney_smoke()
	for src: Array in DATA.DISTANT_SMOKE:
		var b := _find_building(src)
		if b == null:
			continue
		var at: Vector3
		var old := b.find_child("Smoke", true, false) as Node3D
		if old != null:
			at = old.global_position
		else:
			var box := _world_box(b)
			at = Vector3(box.get_center().x + box.size.x * 0.3, box.end.y, box.get_center().z)
		var p := LIFE.smoke_column()
		add_child(p)
		p.global_position = at
		_smokes.append(p)
	var cards: Array = []
	for e: Array in DATA.DISTANT_LIGHTS:
		var b := _find_building(e)
		if b == null:
			continue
		var box := _world_box(b)
		var c := box.get_center()
		var pos: Vector3
		var col: Color
		var fire: bool = e[2] == "fire"
		if fire:
			# Doorway firelight, low, on the face toward the spawn (the barn: west, the mill: east).
			var x := box.position.x + 0.3 if e[1] == "TitheBarn" else box.end.x - 0.3
			pos = Vector3(x, box.position.y + 1.0, c.z)
			col = DATA.DISTANT_FIRE_COLOR
		else:
			pos = Vector3(c.x - box.size.x * 0.2, box.position.y + 1.7, box.end.z + 0.2)
			col = DATA.DISTANT_WINDOW_COLOR
		cards.append([pos, col, float(e[3]), fire, float(cards.size()) * 0.137])
	if cards.size() > 0:
		_cards = MeshInstance3D.new()
		_cards.mesh = LIFE.card_mesh(cards)
		_cards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cards.visibility_range_end = 900.0  # keeps DistanceCull from giving it a short range
		_cards.extra_cull_margin = 16384.0
		add_child(_cards)
		_cards.global_transform = Transform3D.IDENTITY
	print("OverhaulLights: %d distant smoke columns, %d distant light cards" % [_smokes.size(), cards.size()])


## Farm1 is fled (QA round 2): its window panes go dark and WindowLights' lamps near it go out.
func _darken_farm1() -> void:
	var farm := get_parent().get_node_or_null("Places/Farm1") as Node3D
	if farm == null or not ResourceLoader.exists(GLOW):
		return
	var glow: Material = load(GLOW)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.03, 0.03, 0.035)
	dark.roughness = 0.4
	for n in farm.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			if mi.get_active_material(i) == glow:
				mi.set_surface_override_material(i, dark)
	var wl := get_parent().get_node_or_null("DayNight/WindowLights")
	if wl != null:
		for l in wl.get_children():
			# Don't free them: WindowLights loops over its lamps every frame and sets
			# visible/energy, so an empty cull mask is what keeps them dark (QA round 2).
			if l is OmniLight3D and (l as Node3D).global_position.distance_to(farm.global_position) < 8.0:
				(l as OmniLight3D).light_cull_mask = 0
