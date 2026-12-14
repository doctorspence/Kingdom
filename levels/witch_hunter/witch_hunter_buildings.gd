extends RefCounted
## The buildings of the witch-hunter zone (plan: BUILDINGS_PLAN.md). witch_hunter_nature.gd
## owns this: `build()` runs before the dressing and the random scatter, so `blocks(x, y)`
## can keep props, trees and plants out of the footprints.
##
## Each area lives in its own script (PARTS) with `static func build(k) -> void`; inside it,
## every building is `var b: BLD = k.begin(...)`, drawn in local metres with the helpers in
## witch_hunter_bld.gd, then `b.finish()`. finish() merges the building into one mesh per
## material for the big masses (seen far) and one for the small detail (near only), and adds
## its collision boxes to one static body.

const BLD := preload("res://levels/witch_hunter/witch_hunter_bld.gd")
const KIT := preload("res://levels/witch_hunter/witch_hunter_kit.gd")
const ZONE := preload("res://levels/witch_hunter/witch_hunter_zone.gd")
const PARTS := [
	"res://levels/witch_hunter/buildings_abbey.gd",
	"res://levels/witch_hunter/buildings_gothic.gd",
	"res://levels/witch_hunter/buildings_settlement.gd",
	"res://levels/witch_hunter/buildings_frontier.gd",
]
const WARM := Color(1.0, 0.60, 0.24)

var nature: Node3D
var root: Node3D
var body: StaticBody3D
var built: Array[String] = []
var sites := []            # [name, map x, map y, yaw, w, dd] for every building (tests, shots)
var doorways := []         # [building, world centre at the sill, world outward normal, width]
var hole_overlaps := []    # walls whose holes overlap along the wall (the cutter cannot do that)
var _keep := []            # [Transform3D world->local, half x, half z]
var _mats := {}
var _textures := {}


func _init(owner_: Node3D) -> void:
	nature = owner_


func zone() -> Node3D:
	return nature._zone


func build() -> void:
	ZONE.no_grass.clear()
	root = Node3D.new()
	root.name = "Buildings"
	nature.add_child(root)
	body = StaticBody3D.new()
	body.name = "BuildingWalls"
	root.add_child(body)
	# Testing one area alone: set the environment variable WH_PARTS=buildings_abbey (comma list).
	var only := OS.get_environment("WH_PARTS")
	for path: String in PARTS:
		if not ResourceLoader.exists(path):
			continue
		if only != "" and not path.get_file().get_basename() in only.split(","):
			continue
		var part: Script = load(path)
		var start := Time.get_ticks_msec()
		part.build(self)
		print_verbose("witch-hunter buildings: %s %d ms" % [path.get_file(), Time.get_ticks_msec() - start])
	_door_ramps.call_deferred()


## The player has no step-up, so a sill or floor edge more than ~0.1 m high stops it.
## Once the colliders are live, every walk-through doorway gets a gentle invisible ramp
## on each side whose floor is 0.06-0.6 m lower than the threshold.
func _door_ramps() -> void:
	if not body.is_inside_tree():
		return
	for i in 2:
		await body.get_tree().physics_frame
	var space := body.get_world_3d().direct_space_state
	var height := func(p: Vector3, top: float) -> float:
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, top, p.z), Vector3(p.x, top - 6.0, p.z))
		var hit := space.intersect_ray(q)
		return hit.position.y if hit else -INF
	var ramps := []
	for d: Array in doorways:
		var c: Vector3 = d[1]
		var n: Vector3 = d[2]
		var width: float = d[3]
		var top := c.y + 2.2
		var door: float = height.call(c, top)
		if door == -INF:
			continue
		for side: float in [1.0, -1.0]:
			# heights every 0.2 m from the threshold out to 3 m; each lip 0.06-0.6 m high gets
			# a 22 deg ramp starting on its high side and running down toward the low side
			var hs := []
			for k in 16:
				hs.append(height.call(c + n * side * 0.2 * k, top))
			for k in 15:
				var h0: float = hs[k]
				var h1: float = hs[k + 1]
				if h0 == -INF or h1 == -INF:
					continue
				var rise := absf(h0 - h1)
				if rise < 0.06 or rise > 0.6:
					continue
				# a lip, not a slope: the drop is much bigger than on the neighbouring 0.2 m
				var around := 0.0
				for m: int in [k - 1, k + 1]:
					if m >= 0 and m + 1 < hs.size() and hs[m] != -INF and hs[m + 1] != -INF:
						around = maxf(around, absf(float(hs[m]) - float(hs[m + 1])))
				if rise < around * 2.5 + 0.04:
					continue
				var hi_k := k if h0 > h1 else k + 1
				var dir := n * side * (1.0 if h0 > h1 else -1.0)
				var run := maxf(rise / tan(deg_to_rad(22.0)), 0.5)
				var high := maxf(h0, h1)
				var start := c + n * side * 0.2 * hi_k
				var mid := start + dir * run * 0.5
				mid.y = high - rise * 0.5 - 0.1
				var fwd := dir.normalized()
				var right := Vector3.UP.cross(fwd).normalized()
				var up := fwd.cross(right).normalized()
				var basis := Basis(right, up, fwd).rotated(right, atan2(rise, run))
				ramps.append([Transform3D(basis, mid), Vector3(width * 0.95, 0.2, sqrt(run * run + rise * rise))])
				if OS.get_environment("DOOR_RAMPS") != "":
					print("RAMP %s map (%.1f, %.1f) rise %.2f run %.2f top %.2f" % [d[0], start.x + 180.0, 180.0 - start.z, rise, run, high])
	for r: Array in ramps:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = r[1]
		shape.shape = box
		body.add_child(shape)
		shape.global_transform = r[0]
	print_verbose("witch-hunter buildings: %d door ramps" % ramps.size())


## Start a building. x, y: map metres of the footprint centre; yaw: degrees clockwise on
## the map, 0 = front faces south; w, dd: footprint width (local x) and depth (local z).
## The local origin sits at the lowest ground under the footprint.
func begin(name_: String, x: float, y: float, yaw: float, w: float, dd: float) -> BLD:
	var b := BLD.new()
	b.name = name_
	sites.append([name_, x, y, yaw, w, dd])
	b.kit = self
	b.w = w
	b.depth = dd
	b.rng.seed = hash(name_)
	var basis := Basis(Vector3.UP, -deg_to_rad(yaw))
	b.at = Transform3D(basis, Vector3(x - 180.0, 0.0, 180.0 - y))
	var lowest := INF
	var highest := -INF
	for i in 5:
		for j in 5:
			var p := b.at * Vector3(w * (i / 4.0 - 0.5), 0, dd * (j / 4.0 - 0.5))
			var h: float = zone().height_at(p.x, p.z)
			lowest = minf(lowest, h)
			highest = maxf(highest, h)
	b.at.origin.y = lowest
	b.hi = highest - lowest
	return b


func finish(b: BLD) -> void:
	var node := Node3D.new()
	node.name = b.name.validate_node_name()
	node.transform = b.at
	root.add_child(node)
	for pair: Array in [[b.m, 0.0, b.far, true], [b.d, 0.0, b.near, false]]:
		var mb: KIT.MB = pair[0]
		if mb.tools.is_empty():
			continue
		var inst := MeshInstance3D.new()
		inst.mesh = mb.commit()
		inst.visibility_range_end = pair[2]
		inst.visibility_range_end_margin = 10.0
		inst.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if pair[3] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(inst)
	for s: Array in b.shapes():
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = s[1]
		shape.shape = box
		shape.transform = b.at * (s[0] as Transform3D)
		body.add_child(shape)
	built.append(b.name)


# --- Keeping the dressing and scatter out ---------------------------------------------

func add_keep_out(centre: Transform3D, hx: float, hz: float) -> void:
	_keep.append([centre.affine_inverse(), hx, hz])
	ZONE.no_grass.append([centre.affine_inverse(), hx, hz])


## Is this map spot inside a building footprint?
func blocks(x: float, y: float) -> bool:
	var p := Vector3(x - 180.0, 0.0, 180.0 - y)
	for k: Array in _keep:
		var l: Vector3 = (k[0] as Transform3D) * p
		if absf(l.x) < k[1] and absf(l.z) < k[2]:
			return true
	return false


# --- Lights ------------------------------------------------------------------------

func add_light(p: Vector3, energy: float, range_: float, color: Color) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = range_
	light.shadow_enabled = false
	light.position = p
	root.add_child(light)
	nature._lamps.append(light)
	return light


# --- Materials ---------------------------------------------------------------------

func material(id: String) -> Material:
	if _mats.has(id):
		return _mats[id]
	var m: StandardMaterial3D
	match id:
		"stone": m = _painted(KIT.STONE, Color(0.60, 0.64, 0.80))
		"dark": m = _painted(KIT.DARK, Color(0.55, 0.58, 0.75))
		"ashlar": m = _painted(KIT.STONE, Color(0.78, 0.80, 0.92), 0.6)
		"rock": m = _painted(KIT.ROCK, Color(0.55, 0.60, 0.74))
		"iron": m = _painted(KIT.IRON, Color(0.7, 0.7, 0.8))
		"wood": m = _painted(KIT.WOOD, Color(0.42, 0.38, 0.46))
		"plank": m = _painted(KIT.PLANK, Color(0.62, 0.58, 0.66))
		# Door leaves: weathered grey-blue boards. The brown plank went pure black under the
		# blue moonlight (brown x blue = nothing), so closed doors read as black slabs.
		"door": m = _painted(KIT.PLANK, Color(0.95, 1.05, 1.5))
		"plaster": m = _painted(load("res://levels/common/materials/plaster.tres"), Color(0.50, 0.47, 0.52))
		"lime": m = _painted(load("res://levels/common/materials/plaster.tres"), Color(0.60, 0.63, 0.74))
		"thatch": m = _painted(load("res://levels/common/materials/thatch.tres"), Color(0.62, 0.60, 0.66))
		"canvas": m = _painted(KIT.CANVAS, Color(0.6, 0.62, 0.72))
		"shingle": m = _pattern("shingle", Color(0.24, 0.20, 0.22), Color(0.12, 0.10, 0.12), 6, 5, 0.9)
		"slate": m = _pattern("slate", Color(0.20, 0.22, 0.30), Color(0.10, 0.11, 0.16), 8, 4, 1.1)
		"tile": m = _pattern("tile", Color(0.36, 0.17, 0.15), Color(0.18, 0.08, 0.08), 8, 4, 1.4)
		"lead":
			m = _flat(Color(0.20, 0.22, 0.28), 0.6)
		"moss":
			# Textured (thatch fibres tinted moss-green) instead of a flat colour, which read as
			# untextured dark-teal slabs on turf roofs, wall tops and ruin floors.
			m = _painted(load("res://levels/common/materials/thatch.tres"), Color(0.20, 0.34, 0.24))
		"void":
			m = StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(0.012, 0.01, 0.022)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		# Warm amber that stays under the tonemapper's white point (it blew out to a flat
		# white-yellow square before), so the leaded quarries still read.
		"glow": m = _glow(Color(0.72, 0.30, 0.07), 0.85, true)
		"glow_dim": m = _glow(Color(0.62, 0.25, 0.06), 0.55, true)
		"fire": m = _glow(Color(1.0, 0.50, 0.14), 3.4)
		"glass_red": m = _glow(Color(0.58, 0.05, 0.09), 1.6, true)
		"glass_violet": m = _glow(Color(0.34, 0.12, 0.62), 1.6, true)
		"glass_amber": m = _glow(Color(0.80, 0.36, 0.08), 1.1, true)
		"glass_blue": m = _glow(Color(0.11, 0.22, 0.72), 1.6, true)
		"glass_dark": m = _flat(Color(0.05, 0.06, 0.10), 0.2)
		"witch": m = _glow(Color(0.42, 0.90, 0.62), 2.2)
		"cloth_red": m = _flat(Color(0.32, 0.05, 0.06))
		"cloth_dark": m = _flat(Color(0.08, 0.07, 0.12))
		_:
			push_warning("witch-hunter buildings: unknown material " + id)
			m = _flat(Color.MAGENTA)
	_mats[id] = m
	return m


## A shared painted material, darkened toward the zone's cool palette, chunky pixels.
func _painted(source: Material, tint: Color, rough := 1.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = (source as StandardMaterial3D).duplicate()
	m.albedo_color = m.albedo_color * tint
	m.albedo_texture = nature._pixelate(m.albedo_texture)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.normal_enabled = false
	if rough < 1.0:
		m.uv1_scale *= rough
	return m


func _flat(color: Color, rough := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


func _glow(color: Color, energy: float, leaded := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color * (0.35 if leaded else 1.0)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 1.0
	if leaded:
		# Small diamond quarries in dark lead, each pane a little different, so a lit window
		# reads as old glass with light behind it instead of a flat glowing card.
		var tex := _leaded()
		m.albedo_texture = tex
		m.emission_texture = tex
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 2.6
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	return m


func _leaded() -> Texture2D:
	if _textures.has("leaded"):
		return _textures["leaded"]
	var size := 16
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var tone := {}
	for y in size:
		for x in size:
			# Diamond grid: lead lines where x+y or x-y hits a multiple of 8.
			var a := posmod(x + y, 8)
			var c := posmod(x - y, 8)
			if a == 0 or c == 0:
				img.set_pixel(x, y, Color(0.08, 0.07, 0.07))
				continue
			var cell := Vector2i(int(floor((x + y) / 8.0)), int(floor((x - y + 16) / 8.0)))
			if not tone.has(cell):
				tone[cell] = rng.randf_range(0.5, 1.0)
			var v: float = tone[cell]
			# a little darker toward the lead, brighter in the middle of each pane
			if a == 1 or a == 7 or c == 1 or c == 7:
				v *= 0.8
			img.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_textures["leaded"] = tex
	return tex


## Roof coverings: a tiny generated texture of overlapping rows (triplanar, so it follows
## any roof slope), nearest-filtered for the chunky pixel look.
func _pattern(id: String, light: Color, dark: Color, cols: int, rows: int, scale_: float) -> StandardMaterial3D:
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var row_h := size / rows
	var col_w := size / cols
	for r in rows:
		var shift := (col_w / 2) if r % 2 else 0
		for c in cols + 1:
			var tone := light.lerp(dark, rng.randf_range(0.0, 0.45))
			for y in row_h:
				for x in col_w:
					var px := (c * col_w + x + shift) % size
					var py := r * row_h + y
					var shade := tone
					if y >= row_h - 1 or x == 0:
						shade = dark
					elif y < 1:
						shade = tone.lightened(0.12)
					img.set_pixel(px, py, shade)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * scale_
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.95
	return m
