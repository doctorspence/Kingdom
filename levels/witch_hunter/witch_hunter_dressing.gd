extends RefCounted
## Puts the composed environment (dressing_layout.gd: sets, single pieces, runs,
## natural patches, fog banks, waterfalls) into the zone. witch_hunter_nature.gd
## owns it: `reserve()` before the random scatter so trees and plants keep out of
## the compositions, then `place()`. Assets come from witch_hunter_kit.gd.

const LAYOUT := preload("res://levels/witch_hunter/dressing_layout.gd")
const KIT := preload("res://levels/witch_hunter/witch_hunter_kit.gd")
const FALL_SHADER := preload("res://levels/witch_hunter/witch_hunter_falls.gdshader")
const WATER_Y := 1.25
const TREES := {"oak": "oak", "oak_ancient": "oak_ancient", "oak_dead": "oak_dead",
	"birch": "birch", "yew": "yew", "pine": "pine", "dead_tree": "gallows"}
const PLANTS := {"bramble": "bramble", "bracken": "bracken", "tussock": "tussock", "mushrooms": "fungi"}
## Lie along the ground's slope instead of standing upright.
const HUGGING := ["moss_patch", "roots", "rubble_stone", "bones", "branches", "log_fallen", "grave_slab", "mud_bank", "rocks_small"]
## Room kept clear of random scatter round a piece, in metres (anything else: 1.2).
const ROOM := {"oak_ancient": 5.0, "oak": 3.0, "willow": 3.5, "scots_pine": 2.0, "crypt": 3.5, "market_stall": 2.5,
	"tent_leanto": 3.5, "tent_ridge": 2.5, "cave_mouth": 5.0, "arch_ruin": 3.0, "campfire": 3.0, "cliff_big": 3.5,
	"outcrop": 3.0, "statue_mourner": 2.0, "statue_knight": 2.0, "iron_gate": 2.5, "boardwalk": 1.6}
## Length of one piece in a run.
const RUN := {"iron_fence": 2.5, "fence_wood": 2.45, "fence_rail": 3.1, "wall_ruin": 4.1, "boardwalk": 2.45,
	"barricade": 2.8, "spike_barricade": 3.1, "reeds": 1.3, "dead_post": 2.0}
const COOL := Color(0.60, 0.68, 0.80)
const ROCKY := Color(0.52, 0.58, 0.74)
## Plant textures are yellow-green; a tint with blue above 1 pulls them into the blue-teal palette.
const LEAFY := Color(0.36, 0.48, 1.0)
const GOTHIC := Color(0.42, 0.52, 0.84)
const SCAN := Color(0.46, 0.55, 1.5)
## Pieces whose own texture is too bright or too warm for the night (near-white stone trough, yellow hay).
const DIM := {"trough": Color(0.30, 0.34, 0.44), "hay": Color(0.42, 0.42, 0.52)}
## Kit pieces shown as another piece. The old one's random draw is still taken so nothing else moves.
## (The banner pole scene is a bare pole with no banner; a lantern post reads as meant.)
const SWAP := {"banner_pole": "lantern_post"}
## Cemetery Hill yard, where the dark bramble reads as a black hole between the graves.
const YARD := [170.0, 221.0, 19.0, 17.0]
const STONEWORK := ["arch_ruin", "arch_broken", "column", "column_broken", "wall_ruin", "gate_pillar", "statue_mourner",
	"statue_knight", "grave_round", "grave_gothic", "grave_cross", "grave_slab", "tomb_chest", "crypt", "obelisk", "well", "rubble_stone"]
const SCANS := ["fern", "shrub", "shrub_small", "nettle"]
const ROCKS := ["boulder_big", "boulder", "rocks_small", "outcrop", "cave_mouth", "cliff_big", "cliff_small"]
const LEAVES := ["fern", "shrub", "shrub_small", "nettle", "branches", "bramble", "bracken", "tussock"]

var nature: Node3D
var kit := KIT.new()
var rng := RandomNumberGenerator.new()
var used := {}              # asset id -> how many were placed
var _taken := {}            # 8 m cell -> [Vector3(x, y, radius)]
## Optional: func(x, y) -> bool, true inside a building footprint. Pieces there are skipped.
var keep_out := Callable()


func _init(owner_: Node3D) -> void:
	nature = owner_
	rng.seed = 4242


# --- Keeping room -------------------------------------------------------------

func reserve() -> void:
	for entry: Array in _pieces():
		_take(Vector2(entry[1], entry[2]), float(ROOM.get(entry[0], 1.2)) * float(entry[4]))
	for line: Array in LAYOUT.LINES:
		var points: Array = line[1]
		for i in range(1, points.size()):
			var a := Vector2(points[i - 1][0], points[i - 1][1])
			var b := Vector2(points[i][0], points[i][1])
			for k in int(a.distance_to(b) / 2.0) + 1:
				_take(a.move_toward(b, k * 2.0), 1.2)


func _take(at: Vector2, radius: float) -> void:
	var reach := ceili(radius / 8.0)
	var home := Vector2i(floori(at.x / 8.0), floori(at.y / 8.0))
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var cell := home + Vector2i(dx, dy)
			if not _taken.has(cell):
				_taken[cell] = []
			_taken[cell].append(Vector3(at.x, at.y, radius))


## Is this map spot inside a building footprint or under a composed piece?
func occupied(x: float, y: float) -> bool:
	for c: Array in LAYOUT.CLEARINGS:
		if Vector2((x - c[0]) / c[2], (y - c[1]) / c[3]).length() < 1.0:
			return true
	for t: Vector3 in _taken.get(Vector2i(floori(x / 8.0), floori(y / 8.0)), []):
		if Vector2(x - t.x, y - t.y).length() < t.z:
			return true
	return false


## Every single piece: the one-offs plus each set turned and moved into place.
func _pieces() -> Array:
	var all: Array = LAYOUT.ITEMS.duplicate()
	for place_: Array in LAYOUT.PLACE:
		var turn := deg_to_rad(float(place_[3]))
		for e: Array in LAYOUT.SETS[place_[0]]:
			# Clockwise on the map, like the yaw of a single piece.
			var offset := Vector2(e[1], e[2]).rotated(-turn)
			all.append([e[0], place_[1] + offset.x, place_[2] + offset.y, float(e[3]) + float(place_[3]), e[4], e[5]])
	return all


# --- Placing ------------------------------------------------------------------

func place() -> void:
	for e: Array in _pieces():
		_put(e[0], float(e[1]), float(e[2]), float(e[3]), float(e[4]), float(e[5]))
	for line: Array in LAYOUT.LINES:
		_run(line[0], line[1], float(line[2]))
	for patch: Array in LAYOUT.PATCHES:
		_patch(patch)
	_moon_gaps()
	for fog: Array in LAYOUT.FOG:
		_fog(fog)
	for fall: Array in LAYOUT.FALLS:
		_fall(fall)


func _ground_basis(p: Vector3, yaw: float) -> Basis:
	var zone: Node3D = nature._zone
	var normal := Vector3(zone.height_at(p.x - 0.8, p.z) - zone.height_at(p.x + 0.8, p.z), 1.6,
		zone.height_at(p.x, p.z - 0.8) - zone.height_at(p.x, p.z + 0.8)).normalized()
	var turn := Basis(Vector3.UP, yaw)
	if normal.angle_to(Vector3.UP) < 0.02:
		return turn
	return Basis(Vector3.UP.cross(normal).normalized(), Vector3.UP.angle_to(normal)) * turn


## One piece. yaw: degrees clockwise on the map, 0 = front faces south.
func _put(id: String, x: float, y: float, yaw: float, scale_: float, lift: float) -> void:
	if keep_out.is_valid() and keep_out.call(x, y):
		return
	var p: Vector3 = nature._at(x, y)
	var angle := -deg_to_rad(yaw)
	used[id] = int(used.get(id, 0)) + 1
	if id == "boardwalk":
		p.y = maxf(p.y + 0.05, WATER_Y + 0.1)
		lift = 0.0
		angle += PI / 2.0  # its planks run east-west at yaw 0
	elif id == "lily_pads":
		p.y = WATER_Y + 0.015
		lift = 0.0
	p.y += lift
	if TREES.has(id):
		nature._tree(TREES[id], p, scale_)
		return
	if id == "willow" or id == "scots_pine":
		_tree(id, p, scale_)
		return
	if SWAP.has(id):
		rng.randi()  # the draw kit.asset would have taken
		id = SWAP[id]
	if id == "bramble" and Vector2((x - YARD[0]) / YARD[2], (y - YARD[1]) / YARD[3]).length() < 1.0:
		id = "tussock"
	if PLANTS.has(id):
		var tint := LEAFY if id != "mushrooms" else Color(0.50, 0.72, 0.78)
		# Bracken fronds on their thin stalks read as cards floating at chest height: keep them low.
		var squash := Vector3(1.0, 0.6 if id == "bracken" else 1.0, 1.0)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(squash * scale_), p - Vector3(0, 0.04, 0))
		nature._add(nature._styled(PlantKit.mesh(PLANTS[id], rng.randi() % 4), tint), t, 0.0, 48.0, false)
		return
	if id == "campfire" or KIT.LIT.has(id):
		_lit(id, p, angle, scale_)
		return
	var asset: Dictionary = kit.asset(id, rng.randi() % 3)
	var basis := _ground_basis(p, angle) if id in HUGGING else Basis(Vector3.UP, angle)
	var t := Transform3D(basis.scaled_local(Vector3.ONE * scale_), p)
	var tint: Color = DIM[id] if DIM.has(id) else (ROCKY if id in ROCKS else (GOTHIC if id in STONEWORK else (SCAN if id in SCANS else (LEAFY if id in LEAVES else COOL))))
	for part: Array in asset.parts:
		nature._add(nature._styled(part[0], tint), t * (part[1] as Transform3D), 0.0, asset.far, asset.shadow)
	for box: Array in asset.solid:
		_solid(t, box[0], box[1])


func _solid(t: Transform3D, centre: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var scale_ := t.basis.get_scale().x
	box.size = size * scale_
	shape.shape = box
	shape.transform = Transform3D(t.basis.orthonormalized(), t * centre)
	nature._trunks.add_child(shape)


func _tree(id: String, p: Vector3, scale_: float) -> void:
	var built: Dictionary = kit.willow(rng.randi() % 3) if id == "willow" else kit.scots_pine(rng.randi() % 4)
	var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3.ONE * scale_), p - Vector3(0, 0.12, 0))
	var tint := Color(0.56, 0.52, 0.62)
	nature._add(nature._styled(built.wood, tint), t, 0.0, 200.0, true)
	nature._add(nature._styled(built.leaves, Color(0.46, 0.62, 0.64) if id == "scots_pine" else Color(0.62, 0.76, 0.82)), t, 0.0, 160.0, id == "willow")
	_solid(t, Vector3(0, 1.8, 0), Vector3(built.radius * 1.6, 3.6, built.radius * 1.6))
	nature.counts.trees += 1


## Fires, lanterns and candles: whole scenes, with their light under the zone's budget.
func _lit(id: String, p: Vector3, angle: float, scale_: float) -> void:
	var node: Node3D
	if id == "campfire":
		node = Campfire.new()
	else:
		node = (load(KIT.LIT[id]) as PackedScene).instantiate()
	node.position = p
	node.rotation.y = angle
	node.scale = Vector3.ONE * scale_
	nature.add_child(node)
	var lights := node.find_children("*", "OmniLight3D", true, false)
	if lights.is_empty():
		var light := OmniLight3D.new()
		light.light_color = nature.WARM
		light.light_energy = 1.8
		light.omni_range = 7.0
		light.position.y = 1.9 if id == "torch" else 0.8
		node.add_child(light)
		lights = [light]
		if id == "torch":
			var flame := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.14, 0.24, 0.14)
			flame.mesh = mesh
			flame.material_override = nature._flat(Color(1.0, 0.62, 0.24), 4.0)
			flame.position.y = 1.95
			node.add_child(flame)
	if id == "campfire":
		# The game's campfire smoke is a few big unshaded soft discs, which read as glowing orbs
		# at night. Swap it for thin, lit, stretched wisps that drift with the wind.
		# Its flames are big round additive puffs too: make them short, narrow tongues that die
		# within a metre, so nothing round floats above the fire.
		var smoke := node.find_children("*", "GPUParticles3D", true, false)
		if smoke.size() > 1:
			(smoke[1] as GPUParticles3D).queue_free()
		if smoke.size() > 0:
			var flames := smoke[0] as GPUParticles3D
			flames.amount = 34
			flames.lifetime = 0.55
			var fm := (flames.process_material as ParticleProcessMaterial).duplicate() as ParticleProcessMaterial
			fm.emission_sphere_radius = 0.2
			fm.initial_velocity_min = 0.9
			fm.initial_velocity_max = 1.5
			fm.scale_min = 0.22
			fm.scale_max = 0.42
			var shrink := Curve.new()
			shrink.add_point(Vector2(0.0, 1.0))
			shrink.add_point(Vector2(1.0, 0.25))
			var shrink_tex := CurveTexture.new()
			shrink_tex.curve = shrink
			fm.scale_curve = shrink_tex
			flames.process_material = fm
			var quad := (flames.draw_pass_1 as QuadMesh).duplicate() as QuadMesh
			quad.size = Vector2(0.55, 1.1)
			flames.draw_pass_1 = quad
		# The sparks are tiny bright points; the camera's depth-of-field blur turns each one into
		# a big soft orb drifting up. Drop them: the flames and wisps carry the fire.
		if smoke.size() > 2:
			(smoke[2] as GPUParticles3D).queue_free()
		node.add_child(_wisps())
	for light: OmniLight3D in lights:
		light.shadow_enabled = false
		nature._lamps.append(light)
	for mesh: GeometryInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 140.0
	if id in ["brazier", "cauldron", "lantern_post"]:
		_solid(Transform3D(Basis(Vector3.UP, angle), p), Vector3(0, 0.7, 0), Vector3(0.5, 1.4, 0.5))


## Thin campfire smoke: many faint, tall, streaky cards, lit by the scene (so the fire tints
## the bottom and the night swallows the top), growing and drifting off with the wind.
func _wisps() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Wisps"
	p.amount = 22
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 10, 8))
	p.position.y = 0.6
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.12
	pm.direction = Vector3.UP
	pm.spread = 6.0
	pm.initial_velocity_min = 0.45
	pm.initial_velocity_max = 0.7
	pm.gravity = Vector3(0.12, 0.05, 0.05)
	pm.damping_min = 0.02
	pm.damping_max = 0.06
	pm.angle_min = -12.0
	pm.angle_max = 12.0
	pm.scale_min = 0.35
	pm.scale_max = 0.55
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(1.0, 1.0))
	var grow_tex := CurveTexture.new()
	grow_tex.curve = grow
	pm.scale_curve = grow_tex
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.12, 0.55, 1.0])
	ramp.colors = PackedColorArray([Color(0.46, 0.44, 0.44, 0.0), Color(0.44, 0.43, 0.44, 0.30),
		Color(0.36, 0.36, 0.40, 0.16), Color(0.30, 0.30, 0.34, 0.0)])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	pm.color_ramp = ramp_tex
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 1.8)
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _wisp_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	mat.disable_receive_shadows = true
	quad.material = mat
	p.draw_pass_1 = quad
	return p


var _wisp_tex: Texture2D


## A soft streaky smoke card: noise stretched upward, fading out to every edge.
func _wisp_texture() -> Texture2D:
	if _wisp_tex:
		return _wisp_tex
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.09
	noise.fractal_octaves = 3
	var w := 32
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u := (x + 0.5) / w * 2.0 - 1.0
			var v := (y + 0.5) / h
			# a narrow plume that sways a little as it rises
			var sway := sin(v * 5.0) * 0.18
			var across := clampf(1.0 - absf(u - sway) * 1.6, 0.0, 1.0)
			var along := sin(v * PI)
			var n := noise.get_noise_2d(x * 2.2, y * 0.55) * 0.5 + 0.5
			var a := pow(across, 1.5) * along * smoothstep(0.35, 0.75, n)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_wisp_tex = ImageTexture.create_from_image(img)
	return _wisp_tex


## Repeated pieces along a line, following the ground, with the odd one missing.
func _run(id: String, points: Array, gaps: float) -> void:
	var length: float = RUN.get(id, 2.5)
	var carry := 0.0
	for i in range(1, points.size()):
		var a := Vector2(points[i - 1][0], points[i - 1][1])
		var b := Vector2(points[i][0], points[i][1])
		var span := a.distance_to(b)
		var dir := (b - a) / maxf(span, 0.001)
		var along := carry + length * 0.5
		while along < span + length * 0.25:
			var mid := a + dir * along
			along += length
			if rng.randf() < gaps or nature._road_distance(mid.x, mid.y) < 2.0:
				continue
			if keep_out.is_valid() and keep_out.call(mid.x, mid.y):
				continue
			var from: Vector3 = nature._at(mid.x - dir.x * length * 0.5, mid.y - dir.y * length * 0.5)
			var to: Vector3 = nature._at(mid.x + dir.x * length * 0.5, mid.y + dir.y * length * 0.5)
			var yaw := rad_to_deg(atan2(dir.y, dir.x)) * -1.0
			if id == "reeds" or id == "dead_post":
				_put(id, mid.x, mid.y, rng.randf() * 360.0, rng.randf_range(0.8, 1.2), 0.0)
				continue
			if id == "boardwalk":
				_put(id, mid.x, mid.y, yaw, 1.0, 0.0)
				continue
			var forward := (to - from).normalized()
			var side := forward.cross(Vector3.UP).normalized()
			var basis := Basis(forward, side.cross(forward), side)
			var asset: Dictionary = kit.asset(id, rng.randi() % 3)
			var t := Transform3D(basis, (from + to) * 0.5)
			used[id] = int(used.get(id, 0)) + 1
			for part: Array in asset.parts:
				nature._add(nature._styled(part[0], GOTHIC if id in STONEWORK else COOL), t * (part[1] as Transform3D), 0.0, asset.far, asset.shadow)
			for box: Array in asset.solid:
				_solid(t, box[0], box[1])
		carry = along - length * 0.5 - span


func _patch(patch: Array) -> void:
	var mix: Array = patch[0]
	var placed := 0
	for attempt in int(patch[5]) * 5:
		if placed >= int(patch[5]):
			return
		var angle := rng.randf() * TAU
		# Denser in the middle, ragged at the edge.
		var reach := pow(rng.randf(), 0.65)
		var x: float = patch[1] + cos(angle) * reach * patch[3]
		var y: float = patch[2] + sin(angle) * reach * patch[4]
		var id: String = mix[rng.randi() % mix.size()]
		if x < 3.0 or y < 3.0 or x > 357.0 or y > 357.0 or nature._road_distance(x, y) < 3.0:
			continue
		if (TREES.has(id) or id == "willow" or id == "scots_pine") and nature._slope(nature._at(x, y)) > 0.75:
			continue
		_put(id, x, y, rng.randf() * 360.0, rng.randf_range(patch[6], patch[7]), 0.0)
		placed += 1


# --- Fog and falling water -----------------------------------------------------

## Pale moonlight falling through breaks in Blackwood's canopy, along its paths,
## so the dense wood reads as trunks and leaves instead of a black wall.
func _moon_gaps() -> void:
	var spots: Array[Vector2] = []
	for road in nature._layout.roads:
		for point: Array in road.points:
			var at := Vector2(point[0], point[1])
			if Vector2((at.x - 320.0) / 80.0, (at.y - 215.0) / 95.0).length() > 1.0:
				continue
			if spots.any(func(other: Vector2) -> bool: return other.distance_to(at) < 20.0):
				continue
			spots.append(at)
	for at in spots:
		var light := OmniLight3D.new()
		light.light_color = Color(0.48, 0.64, 1.0)
		light.light_energy = 4.0
		light.omni_range = 17.0
		light.omni_attenuation = 0.7
		light.distance_fade_enabled = true
		light.distance_fade_begin = 55.0
		light.distance_fade_length = 20.0
		light.position = nature._at(at.x, at.y) + Vector3(0, 6.5, 0)
		nature.add_child(light)

func _fog(spot: Array) -> void:
	var p: Vector3 = nature._at(spot[0], spot[1])
	var material := FogMaterial.new()
	material.density = spot[4]
	material.albedo = Color(0.36, 0.46, 0.66)
	material.emission = Color(0.04, 0.058, 0.12)
	material.edge_fade = 0.35
	var volume := FogVolume.new()
	volume.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	volume.size = Vector3(spot[2] * 2.0, spot[3] * 2.0, spot[2] * 2.0)
	volume.material = material
	volume.position = Vector3(p.x, maxf(p.y, WATER_Y) + spot[3] * 0.35, p.z)
	nature.add_child(volume)


## A ribbon of water from the top of a face to its foot, hugging the rock.
func _fall(fall: Array) -> void:
	var top := Vector2(fall[0], fall[1])
	var foot := Vector2(fall[2], fall[3])
	var side := (foot - top).normalized().orthogonal() * float(fall[4]) * 0.5
	var steps := 24
	var rows := []
	var level := INF
	for i in steps + 1:
		var m := top.lerp(foot, float(i) / steps)
		var a: Vector3 = nature._at(m.x + side.x, m.y + side.y)
		var b: Vector3 = nature._at(m.x - side.x, m.y - side.y)
		var c: Vector3 = nature._at(m.x, m.y)
		level = minf(level, maxf(c.y, maxf(a.y, b.y)) + 0.35)
		rows.append([Vector3(a.x, level, a.z), Vector3(b.x, level, b.z), float(i) / steps])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps:
		for v: Array in [[rows[i][0], 0.0, rows[i][2]], [rows[i][1], 1.0, rows[i][2]], [rows[i + 1][1], 1.0, rows[i + 1][2]],
				[rows[i][0], 0.0, rows[i][2]], [rows[i + 1][1], 1.0, rows[i + 1][2]], [rows[i + 1][0], 0.0, rows[i + 1][2]]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v[1], v[2]))
			st.add_vertex(v[0])
	var noise := NoiseTexture2D.new()
	noise.seamless = true
	noise.noise = FastNoiseLite.new()
	(noise.noise as FastNoiseLite).frequency = 0.04
	var material := ShaderMaterial.new()
	material.shader = FALL_SHADER
	material.set_shader_parameter("noise_tex", noise)
	material.set_shader_parameter("tint", Color(0.34, 0.44, 0.72))
	material.set_shader_parameter("foam", Color(0.5, 0.57, 0.7))
	material.set_shader_parameter("alpha_scale", 0.85)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nature.add_child(node)
	_fog([foot.x, foot.y, float(fall[4]) * 1.8, 2.2, 0.09])
	for k: float in [-1.0, 1.0]:
		var rock := foot + side * k * 1.4
		_put("boulder", rock.x, rock.y, rng.randf() * 360.0, rng.randf_range(0.9, 1.5), -0.2)
