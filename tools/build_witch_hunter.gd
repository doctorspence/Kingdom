extends SceneTree
## Builds the witch-hunter zone terrain with Terrain3D from the files in
## levels/witch_hunter/source/ (made by F:/game assets/map/witch_hunter/make_heightmap.py).
## Run:  godot --headless --path . -s tools/build_witch_hunter.gd
## Rerun it after changing the heightmap; it overwrites the generated scene and data.
## Add "-- ground" to rebuild only the ground data (heights and paint, levels/witch_hunter/terrain3d)
## and switch on the material's steep-slope projection, leaving the scene and textures as they are.

const DIR := "res://levels/witch_hunter"
const RES := 505
const SIZE := 360.0
const STEP := SIZE / (RES - 1)
const FULL_COLLISION := 3
# Terrain3D regions are 256 vertices (182.9 m) square, so the four regions round the map reach
# 4 vertices past its low edges and 3 past its high edges. Those strips used to stay at height 0,
# a cliff "skirt" under every map edge with the road paint stretched down it. Fill them with the
# edge heights instead: the import image is the map plus this border.
const PAD_LO := 4
const PAD_HI := 3
const N := RES + PAD_LO + PAD_HI  # 512 = two regions
# Roads are not painted on banks steeper than this (fading out from ROAD_STEEP - 8 degrees),
# nor below the water line: they used to drape down the gorge walls at the bridge and over rocks.
const ROAD_STEEP := 34.0

# id, name, texture folder, tint, uv scale
const LAYERS := [
	["Moor grass", "grass", Color(0.34, 0.40, 0.40), 0.35],
	["Mud", "mud", Color(0.30, 0.34, 0.46), 0.30],
	["Forest litter", "leaf_litter", Color(0.17, 0.25, 0.36), 0.35],
	["Rock", "cliff", Color(0.55, 0.54, 0.62), 0.16],
	["Scree", "scree", Color(0.58, 0.56, 0.64), 0.28],
	["Heather", "moss", Color(0.20, 0.27, 0.46), 0.30],
	["Cobbled road", "cobble", Color(0.86, 0.84, 0.98), 0.45],
	["Trodden dirt", "path", Color(0.34, 0.40, 0.56), 0.40],
]

var heights: PackedFloat32Array
var layout: Dictionary


func _init() -> void:
	_build.call_deferred()


func _build() -> void:
	var bytes := FileAccess.get_file_as_bytes(DIR + "/source/witch_hunter_height_m.f32")
	assert(bytes.size() == RES * RES * 4, "heightmap missing or wrong size")
	heights = bytes.to_float32_array()
	layout = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/source/layout.json"))
	var ground_only := "ground" in OS.get_cmdline_user_args()
	for sub in ["terrain3d", "textures"]:
		DirAccess.make_dir_recursive_absolute(DIR + "/" + sub)

	var assets: Resource
	var material: Resource
	if ground_only:
		assets = load(DIR + "/terrain_assets.tres")
		material = load(DIR + "/terrain_material.tres")
	else:
		assets = ClassDB.instantiate("Terrain3DAssets")
		for id in LAYERS.size():
			assets.set_texture_asset(id, _texture_asset(id))
		ResourceSaver.save(assets, DIR + "/terrain_assets.tres")
		assets.take_over_path(DIR + "/terrain_assets.tres")
		material = ClassDB.instantiate("Terrain3DMaterial")
		material.set("world_background", 0)
		material.set("auto_shader_enabled", false)
		material.set("show_checkered", false)
		material.set("texture_filtering", 1)  # nearest: chunky pixels
	# Faces steeper than 45 degrees take their texture from the side instead of from above,
	# so cliffs no longer show long stretched streaks.
	material.set("projection_enabled", true)
	ResourceSaver.save(material, DIR + "/terrain_material.tres")
	material.take_over_path(DIR + "/terrain_material.tres")

	var zone := Node3D.new()
	zone.name = "WitchHunter"
	root.add_child(zone)

	var terrain: Node3D = ClassDB.instantiate("Terrain3D")
	terrain.name = "Terrain"
	terrain.set("region_size", 256)
	terrain.set("vertex_spacing", STEP)
	terrain.set("material", material)
	terrain.set("assets", assets)
	terrain.set("collision_mode", FULL_COLLISION)  # co-op: enemies far from the camera need ground
	zone.add_child(terrain)
	await process_frame

	var data: Object = terrain.get("data")
	var padded := PackedFloat32Array()
	padded.resize(N * N)
	for r in N:
		for c in N:
			padded[r * N + c] = _h(r, c)
	var image := Image.create_from_data(N, N, false, Image.FORMAT_RF, padded.to_byte_array())
	data.import_images([image, null, null] as Array[Image], Vector3(-PAD_LO * STEP - 180.0, 0, -PAD_LO * STEP - 180.0), 0.0, 1.0)
	print("regions: ", data.get_region_count())
	_paint(data)
	data.update_maps(3, true, false)
	data.save_directory(DIR + "/terrain3d")
	if ground_only:
		print("ground data saved")
		quit()
		return

	for mark in layout.landmarks:
		var marker := Marker3D.new()
		marker.name = String(mark.name).to_pascal_case()
		var at := _world(mark.x, mark.y)
		var ground: float = data.get_height(at)
		marker.position = Vector3(at.x, ground, at.z)
		zone.add_child(marker)
		print("%-26s ground %6.2f  (heightmap %6.2f)" % [mark.name, ground, mark.height])

	_add_water(zone)
	_add_bridge(zone, data)
	_add_light(zone)
	var nature := Node3D.new()
	nature.name = "Nature"
	nature.set_script(load(DIR + "/witch_hunter_nature.gd"))
	zone.add_child(nature)

	# Save a fresh node that only points at the data. Pointing the live one at
	# its own saved files crashes Terrain3D, so swap it out while off the tree.
	root.remove_child(zone)
	zone.remove_child(terrain)
	terrain.free()
	var saved: Node3D = ClassDB.instantiate("Terrain3D")
	saved.name = "Terrain"
	saved.set("region_size", 256)
	saved.set("vertex_spacing", STEP)
	saved.set("material", material)
	saved.set("assets", assets)
	saved.set("collision_mode", FULL_COLLISION)
	saved.set("data_directory", DIR + "/terrain3d")
	zone.add_child(saved)
	zone.move_child(saved, 0)
	_own(zone, zone)
	var packed := PackedScene.new()
	packed.pack(zone)
	var error := ResourceSaver.save(packed, DIR + "/witch_hunter.tscn")
	print("scene saved: ", error_string(error))
	quit()


func _own(node: Node, owner_node: Node) -> void:
	for child in node.get_children():
		child.owner = owner_node
		# Nature builds its trees and props every time the scene loads; saving them too
		# would load a second, stale copy on top.
		if child.name != "Nature":
			_own(child, owner_node)


## Terrain3D wants colour+height and normal+roughness packed into two textures.
func _texture_asset(id: int) -> Resource:
	var folder := "res://assets/textures/" + String(LAYERS[id][1]) + "/"
	var color := _load_square(folder + "color.jpg")
	var normal := _load_square(folder + "normal.jpg")
	var rough := _load_square(folder + "rough.jpg")
	for y in color.get_height():
		for x in color.get_width():
			var c := color.get_pixel(x, y)
			c.a = c.get_luminance()
			color.set_pixel(x, y, c)
			var n := normal.get_pixel(x, y)
			n.a = rough.get_pixel(x, y).r
			normal.set_pixel(x, y, n)
	var paths := []
	for pair in [[color, "albedo"], [normal, "normal"]]:
		var img: Image = pair[0]
		img.generate_mipmaps()
		img.compress(Image.COMPRESS_S3TC)
		var texture := ImageTexture.create_from_image(img)
		var path := "%s/textures/%s_%s.res" % [DIR, LAYERS[id][1], pair[1]]
		ResourceSaver.save(texture, path, ResourceSaver.FLAG_COMPRESS)
		paths.append(path)
	var asset: Resource = ClassDB.instantiate("Terrain3DTextureAsset")
	asset.set("name", LAYERS[id][0])
	asset.set("id", id)
	asset.set("albedo_texture", load(paths[0]))
	asset.set("normal_texture", load(paths[1]))
	asset.set("albedo_color", LAYERS[id][2])
	asset.set("uv_scale", LAYERS[id][3])
	return asset


func _load_square(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.convert(Image.FORMAT_RGBA8)
	img.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	return img


## Height at padded grid row r, column c (row = +z, column = +x); outside the map, the nearest
## edge height, sinking 0.25 m per step so the ground rolls off instead of ending flat.
func _h(r: int, c: int) -> float:
	var mr := r - PAD_LO
	var mc := c - PAD_LO
	var cr := clampi(mr, 0, RES - 1)
	var cc := clampi(mc, 0, RES - 1)
	return heights[cr * RES + cc] - 0.25 * (absi(mr - cr) + absi(mc - cc))


func _world(x: float, y: float) -> Vector3:
	return Vector3(x - SIZE / 2.0, 0.0, SIZE / 2.0 - y)


## 0..1 per padded grid point: how much a road of one of these kinds covers it.
## A road that reaches the map edge carries on straight out over the border.
func _road_mask(kinds: Array, half_width: float) -> PackedFloat32Array:
	var mask := PackedFloat32Array()
	mask.resize(N * N)
	var reach := half_width + 1.2
	for road in layout.roads:
		if not road.kind in kinds:
			continue
		var points: Array = road.points.duplicate()
		for end in [0, -1]:
			var p: Array = points[end]
			if p[0] <= 0.5 or p[1] <= 0.5 or p[0] >= SIZE - 0.5 or p[1] >= SIZE - 0.5:
				var q: Array = points[1 if end == 0 else -2]
				var out := (Vector2(p[0], p[1]) - Vector2(q[0], q[1])).normalized()
				for k in range(1, 5):
					var e := Vector2(p[0], p[1]) + out * k
					points.append([e.x, e.y])
		for point in points:
			var px: float = point[0]
			var py: float = point[1]
			for r in range(maxi(0, int((SIZE - py - reach) / STEP) + PAD_LO), mini(N, int((SIZE - py + reach) / STEP) + 2 + PAD_LO)):
				for c in range(maxi(0, int((px - reach) / STEP) + PAD_LO), mini(N, int((px + reach) / STEP) + 2 + PAD_LO)):
					var d := Vector2((c - PAD_LO) * STEP - px, SIZE - (r - PAD_LO) * STEP - py).length()
					var w := clampf((reach - d) / 1.2, 0.0, 1.0)
					mask[r * N + c] = maxf(mask[r * N + c], w)
	return mask


func _paint(data: Object) -> void:
	var cobble := _road_mask(["main"], 2.2)
	var dirt := _road_mask(["path", "trail"], 1.1)
	var noise := FastNoiseLite.new()
	noise.seed = 1717
	noise.frequency = 0.06
	var water: float = layout.water_level_m
	for r in N:
		for c in N:
			var i := r * N + c
			var x := (c - PAD_LO) * STEP
			var y := SIZE - (r - PAD_LO) * STEP
			var h := _h(r, c)
			var dx := (_h(r, mini(c + 1, N - 1)) - _h(r, maxi(c - 1, 0))) / (2.0 * STEP)
			var dz := (_h(mini(r + 1, N - 1), c) - _h(maxi(r - 1, 0), c)) / (2.0 * STEP)
			var slope := rad_to_deg(atan(sqrt(dx * dx + dz * dz)))
			# The border's roll-off is not a real bank: judge it by the edge it copies.
			if r < PAD_LO or c < PAD_LO or r >= PAD_LO + RES or c >= PAD_LO + RES:
				var er := clampi(r, PAD_LO + 1, PAD_LO + RES - 2)
				var ec := clampi(c, PAD_LO + 1, PAD_LO + RES - 2)
				dx = (_h(er, ec + 1) - _h(er, ec - 1)) / (2.0 * STEP)
				dz = (_h(er + 1, ec) - _h(er - 1, ec)) / (2.0 * STEP)
				slope = rad_to_deg(atan(sqrt(dx * dx + dz * dz)))
				h = _h(er, ec)
			var n := noise.get_noise_2d(x, y)

			# Ground by area, then wet, steep and trodden ground laid over it.
			var base := 0
			var forest := Vector2((x - 320.0) / 95.0, (y - 195.0) / 120.0).length()
			if forest + n * 0.3 < 1.0 or minf(minf(x, SIZE - x), minf(y, SIZE - y)) < 22.0 + n * 10.0:
				base = 2
			if h + n * 3.0 > 24.0 and x < 150.0 and y > 240.0 or h + n * 3.0 > 32.0:
				base = 5
			var over := 0
			var blend := 0.0
			var pad_w := 0.0
			for pad in layout.pads:
				var d := Vector2((x - pad[0]) / pad[2], (y - pad[1]) / pad[3]).length()
				pad_w = maxf(pad_w, clampf((1.0 - d + n * 0.4) * 2.5, 0.0, 0.8))
			if pad_w > 0.02:
				over = 7
				blend = pad_w
			var wet := clampf((water + 1.6 + n - h) / 1.2, 0.0, 1.0)
			if wet > blend:
				over = 1
				blend = wet
			if slope > 24.0:
				over = 4
				blend = clampf((slope - 24.0 + n * 6.0) / 8.0, 0.0, 1.0)
			if slope > 33.0:
				base = 4
				over = 3
				blend = clampf((slope - 33.0 + n * 6.0) / 8.0, 0.0, 1.0)
			# Roads stay on walkable ground above the water.
			var keep := clampf((ROAD_STEEP - slope) / 8.0, 0.0, 1.0) * clampf((h - water - 0.4) / 0.8, 0.0, 1.0)
			if dirt[i] * keep > 0.05:
				over = 7
				blend = dirt[i] * keep
			if cobble[i] * keep > 0.05:
				over = 6
				blend = cobble[i] * keep

			# A quarter step inside the cell, so rounding never lands on the neighbour.
			var at := Vector3((c - PAD_LO - 252 + 0.25) * STEP, 0.0, (r - PAD_LO - 252 + 0.25) * STEP)
			data.set_control_base_id(at, base)
			data.set_control_overlay_id(at, over)
			data.set_control_blend(at, blend)
			data.set_control_auto(at, false)


func _add_water(zone: Node3D) -> void:
	var material: Material = load(DIR + "/witch_hunter_water.tres")
	var water := MeshInstance3D.new()
	water.name = "Water"
	var plane := PlaneMesh.new()
	plane.size = Vector2(SIZE, SIZE)
	plane.subdivide_width = 128
	plane.subdivide_depth = 128
	water.mesh = plane
	water.material_override = material
	water.position.y = layout.water_level_m
	zone.add_child(water)
	# The stream above the waterfall sits higher than the rest of the water.
	var feeder: Dictionary = layout.streams[0]
	for k in feeder.points.size() - 1:
		var a := _world(feeder.points[k][0], feeder.points[k][1])
		var b := _world(feeder.points[k + 1][0], feeder.points[k + 1][1])
		var strip := MeshInstance3D.new()
		strip.name = "FallsStream%d" % k
		var quad := PlaneMesh.new()
		quad.size = Vector2(feeder.half_width * 2.0, a.distance_to(b) + 1.0)
		strip.mesh = quad
		strip.material_override = material
		strip.position = (a + b) / 2.0 + Vector3.UP * (float(feeder.bed[1]) + 0.45)
		strip.rotation.y = atan2(b.x - a.x, b.z - a.z)
		zone.add_child(strip)


func _add_bridge(zone: Node3D, data: Object) -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_texture = load("res://assets/textures/planks/color.jpg")
	wood.albedo_color = Color(0.6, 0.55, 0.48)
	wood.uv1_triplanar = true
	wood.uv1_scale = Vector3.ONE * 0.5
	for spec in layout.bridges:
		var centre := Vector2(spec[0], spec[1])
		var span: Array[Vector2] = []
		for road in layout.roads:
			if road.kind != "main":
				continue
			for p in road.points:
				if Vector2(p[0], p[1]).distance_to(centre) <= spec[2] + 4.5:
					span.append(Vector2(p[0], p[1]))
			if span.size() > 1:
				break
		var a := _world(span[0].x, span[0].y)
		var b := _world(span[-1].x, span[-1].y)
		var bridge := StaticBody3D.new()
		bridge.name = "HollowBridge"
		var deck: float = spec[3]
		# Each end rests on the road there, so there is no lip to catch on.
		a.y = data.get_height(a)
		b.y = data.get_height(b)
		print("bridge ends ", a, " ", b)
		bridge.transform = Transform3D(Basis.looking_at(b - a), (a + b) / 2.0)
		zone.add_child(bridge)
		var length := a.distance_to(b)
		var parts := [[Vector3(5.2, 0.4, length), Vector3(0, -0.17, 0), "Deck"]]
		for side in [-1.0, 1.0]:
			parts.append([Vector3(0.2, 0.2, length), Vector3(side * 2.5, 1.05, 0), "Rail%d" % int(side)])
			for k in 6:
				var z := -length / 2.0 + 0.4 + k * (length - 0.8) / 5.0
				parts.append([Vector3(0.25, 1.2, 0.25), Vector3(side * 2.5, 0.55, z), "Post%d_%d" % [int(side), k]])
				if k % 2 == 1:
					parts.append([Vector3(0.45, deck, 0.45), Vector3(side * 2.2, -deck / 2.0 - 0.3, z), "Pile%d_%d" % [int(side), k]])
		for part in parts:
			var mesh := MeshInstance3D.new()
			mesh.name = part[2]
			var box := BoxMesh.new()
			box.size = part[0]
			mesh.mesh = box
			mesh.material_override = wood
			mesh.position = part[1]
			bridge.add_child(mesh)
			if part[2] == "Deck" or String(part[2]).begins_with("Rail"):
				var shape := CollisionShape3D.new()
				shape.name = String(part[2]) + "Shape"
				var solid := BoxShape3D.new()
				solid.size = part[0] if part[2] == "Deck" else Vector3(0.2, 1.3, length)
				shape.shape = solid
				shape.position = part[1] if part[2] == "Deck" else part[1] - Vector3(0, 0.5, 0)
				bridge.add_child(shape)


func _add_light(zone: Node3D) -> void:
	var moon := DirectionalLight3D.new()
	moon.name = "Sun"
	moon.rotation_degrees = Vector3(-28, 40, 0)  # from the north-east side of the sky
	moon.light_color = Color(0.725, 0.784, 1.0)
	moon.light_energy = 1.1
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 65.0
	zone.add_child(moon)
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load(DIR + "/witch_hunter_sky.gdshader")
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.34, 0.36, 0.62)
	env.ambient_light_energy = 1.55
	# Volumetric fog only where the dressing puts a bank of it.
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_ambient_inject = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.25
	env.tonemap_white = 4.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.06
	env.fog_enabled = true
	env.fog_light_color = Color(0.227, 0.247, 0.40)
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.15
	env.fog_height = 4.0
	env.fog_height_density = 0.09
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = env
	zone.add_child(world)