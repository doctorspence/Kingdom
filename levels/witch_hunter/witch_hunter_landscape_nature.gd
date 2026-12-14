extends Node3D
## Trees, plants, lanterns and the other small things of the witch-hunter zone
## (look: ART_DIRECTION.md). Everything is placed when the scene loads, from a
## fixed seed, so it is the same every time. Roads, building ground, water and
## the landmarks are kept clear.

const ZONE_SCRIPT := preload("res://levels/witch_hunter/witch_hunter_landscape_zone.gd")
const DRESSING := preload("res://levels/witch_hunter/witch_hunter_dressing.gd")
const SIZE := 360.0
const PATCH := 48.0
const SEED := 1717
const WARM := Color(1.0, 0.60, 0.24)
const MAX_LIGHTS := 8

var _zone: Node3D          # only asked about heights; never added to the tree
var _dressing: RefCounted  # the composed set pieces (dressing_layout.gd)
var _layout: Dictionary
var _rng := RandomNumberGenerator.new()
var _roads := {}           # 4 m cell -> distance-to-road samples
var _batches := {}         # [mesh, patch x, patch z, range from, range to, shadow] -> transforms
var _trunks: StaticBody3D
var _shapes := {}
var _lamps: Array[OmniLight3D] = []
var _wisps: Array[Node3D] = []
var _pixel_cache := {}
var _timer := 0.0
var counts := {"trees": 0, "plants": 0, "lanterns": 0}


func _ready() -> void:
	_zone = ZONE_SCRIPT.new()
	_layout = JSON.parse_string(FileAccess.get_file_as_string("res://levels/witch_hunter/source/layout.json"))
	_rng.seed = SEED
	_index_roads()
	_trunks = StaticBody3D.new()
	_trunks.name = "Trunks"
	add_child(_trunks)
	_dressing = DRESSING.new(self)
	_dressing.reserve()
	_plant_trees()
	_plant_ground()
	_dressing.place()
	_flush()
	_place_lanterns()
	_add_wisps()
	_add_far_hills()


func _exit_tree() -> void:
	if is_instance_valid(_zone):
		_zone.free()


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for i in _wisps.size():
		var wisp := _wisps[i]
		wisp.position.y = float(wisp.get_meta(&"base")) + sin(now * 0.7 + i * 1.9) * 0.35
		wisp.position.x = float(wisp.get_meta(&"x")) + sin(now * 0.23 + i) * 1.2
	_timer -= delta
	var camera := get_viewport().get_camera_3d()
	if camera == null or _timer > 0.0:
		return
	_timer = 0.4
	# Only the nearest lanterns cast real light; the rest just glow.
	var here := camera.global_position
	_lamps.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool:
		return a.global_position.distance_squared_to(here) < b.global_position.distance_squared_to(here))
	for i in _lamps.size():
		_lamps[i].visible = i < MAX_LIGHTS


# --- Where things may stand --------------------------------------------------

## Map metres (x east, y north) -> world position on the ground.
func _at(x: float, y: float) -> Vector3:
	var p := Vector3(x - SIZE / 2.0, 0.0, SIZE / 2.0 - y)
	p.y = _zone.height_at(p.x, p.z)
	return p


func _index_roads() -> void:
	for road in _layout.roads:
		for point in road.points:
			var cell := Vector2i(int(point[0] / 8.0), int(point[1] / 8.0))
			if not _roads.has(cell):
				_roads[cell] = PackedVector2Array()
			_roads[cell].append(Vector2(point[0], point[1]))


func _road_distance(x: float, y: float) -> float:
	var best := 20.0
	var cell := Vector2i(int(x / 8.0), int(y / 8.0))
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for p: Vector2 in _roads.get(cell + Vector2i(dx, dy), PackedVector2Array()):
				best = minf(best, p.distance_to(Vector2(x, y)))
	return best


## Normalised distance from an ellipse's middle (< 1 is inside).
func _in(x: float, y: float, cx: float, cy: float, rx: float, ry: float) -> float:
	return Vector2((x - cx) / rx, (y - cy) / ry).length()


func _on_pad(x: float, y: float, margin: float) -> bool:
	for pad in _layout.pads:
		if _in(x, y, pad[0], pad[1], pad[2] + margin, pad[3] + margin) < 1.0:
			return true
	return false


func _slope(p: Vector3) -> float:
	return Vector2(_zone.height_at(p.x + 1.0, p.z) - _zone.height_at(p.x - 1.0, p.z),
		_zone.height_at(p.x, p.z + 1.0) - _zone.height_at(p.x, p.z - 1.0)).length() * 0.5


func _clear(x: float, y: float, road: float, pad: float) -> bool:
	if x < 3.0 or y < 3.0 or x > SIZE - 3.0 or y > SIZE - 3.0:
		return false
	if absf(x - 180.0) < 9.0 and y < 40.0:
		return false  # the way in
	if Vector2(x - 150.0, y - 55.0).length() < 14.0:
		return false  # the bridge
	return _road_distance(x, y) > road and not _on_pad(x, y, pad) and not _dressing.occupied(x, y)


# --- Trees -------------------------------------------------------------------

func _plant_trees() -> void:
	var step := 5.5
	var rows := int(SIZE / step)
	for j in rows:
		for i in rows:
			var x := (i + _rng.randf_range(0.1, 0.9)) * step
			var y := (j + _rng.randf_range(0.1, 0.9)) * step
			var roll := _rng.randf()
			var pick := _rng.randf()
			if not _clear(x, y, 4.0, 3.0):
				continue
			var p := _at(x, y)
			if p.y < 1.7 or _slope(p) > 0.75:
				continue
			var kind := ""
			var area := step * step  # square metres per grid spot
			var edge := minf(minf(x, SIZE - x), minf(y, SIZE - y))
			var wood := _in(x, y, 320.0, 195.0, 90.0, 115.0)
			if wood < 1.0:
				if roll < area / (45.0 if wood < 0.65 else 110.0):
					kind = "oak" if pick < 0.5 else ("oak_dead" if pick < 0.72 else "pine")
			elif edge < 22.0:
				if roll < area / 70.0:
					kind = "pine" if pick < 0.85 else "gallows"
			elif _in(x, y, 70.0, 305.0, 75.0, 55.0) < 1.0 or _in(x, y, 310.0, 320.0, 45.0, 40.0) < 1.0:
				if roll < area / 120.0:
					kind = "pine" if pick < 0.65 else ("cypress" if pick < 0.85 else "gallows")
			elif _in(x, y, 170.0, 220.0, 34.0, 30.0) < 1.0:
				if roll < area / 140.0:
					kind = "gallows" if pick < 0.8 else "yew"
			elif _in(x, y, 30.0, 180.0, 55.0, 75.0) < 1.0:
				if roll < area / 150.0:
					kind = "gallows" if pick < 0.65 else "birch"
			elif _in(x, y, 195.0, 100.0, 85.0, 55.0) < 1.0:
				if roll < area / 220.0:
					kind = "birch" if pick < 0.5 else "gallows"
			elif roll < area / 330.0:
				kind = "gallows" if pick < 0.5 else ("pine" if pick < 0.8 else "oak_dead")
			if kind != "":
				_tree(kind, p, _rng.randf_range(0.8, 1.25))
	_plant_avenues()


## Cypress pairs along the main road and crooked trees leaning over the paths.
func _plant_avenues() -> void:
	for road in _layout.roads:
		var run := 0.0
		var side := 1.0
		var gap := 16.0 if road.kind == "main" else 31.0
		for k in range(1, road.points.size()):
			var a := Vector2(road.points[k - 1][0], road.points[k - 1][1])
			var b := Vector2(road.points[k][0], road.points[k][1])
			run += a.distance_to(b)
			if run < gap:
				continue
			run = 0.0
			side = -side
			var out := (b - a).normalized().orthogonal()
			var sides := [-1.0, 1.0] if road.kind == "main" else [side]
			for s: float in sides:
				var spot := b + out * s * _rng.randf_range(5.0, 6.5)
				if not _clear(spot.x, spot.y, 4.0, 2.0):
					continue
				var p := _at(spot.x, spot.y)
				if p.y > 1.7 and _slope(p) < 0.6:
					_tree("cypress" if road.kind == "main" else "gallows", p, _rng.randf_range(0.8, 1.1))


func _tree(kind: String, p: Vector3, scale_: float) -> void:
	var index := _rng.randi()
	var turn := Basis(Vector3.UP, _rng.randf() * TAU)
	var radius := 0.35
	if kind == "pine" or kind == "gallows" or kind == "cypress":
		var source := "dead" if kind == "gallows" else "pine"
		var parts: Array = GeneratedTree._variant(source, index % 5)
		var shape := Vector3.ONE * scale_
		if kind == "cypress":
			shape = Vector3(0.42, 0.78, 0.42) * scale_
		elif kind == "gallows":
			shape *= 1.15
		var t := Transform3D(turn.scaled_local(shape), p - Vector3(0, 0.15, 0))
		for i in parts.size():
			_add(_styled(parts[i], _bark_tint(kind) if i == 0 else Color(0.42, 0.62, 0.66)), t, 0.0, 190.0, i == 0 and kind != "gallows")
	else:
		var built: Dictionary = TreeSpecies.build(kind, index % int(TreeSpecies.KINDS[kind]))
		var t := Transform3D(turn.scaled_local(Vector3.ONE * scale_), p - Vector3(0, 0.15, 0))
		var tint := Color(0.50, 0.68, 0.72) if kind != "birch" else Color(0.34, 0.42, 0.50)
		for part: Mesh in built.near:
			if part:
				_add(_styled(part, tint), t, 0.0, 45.0, true)
		_add(_styled(built.far, tint), t, 45.0, 200.0, false)
		radius = built.radius
	var key := snappedf(radius * scale_, 0.1)
	if not _shapes.has(key):
		var capsule := CapsuleShape3D.new()
		capsule.radius = clampf(key, 0.2, 0.9)
		capsule.height = 5.0
		_shapes[key] = capsule
	var body := CollisionShape3D.new()
	body.shape = _shapes[key]
	body.position = p + Vector3(0, 2.4, 0)
	_trunks.add_child(body)
	counts.trees += 1


func _bark_tint(kind: String) -> Color:
	return Color(0.30, 0.27, 0.36) if kind == "gallows" else Color(0.50, 0.46, 0.56)


## A darker, chunky-pixel copy of a mesh. The shared originals stay untouched.
func _styled(mesh: Mesh, tint: Color) -> Mesh:
	var key := [mesh, tint]
	if not _pixel_cache.has(key):
		var copy: Mesh = mesh.duplicate()
		for s in copy.get_surface_count():
			var source := copy.surface_get_material(s) as BaseMaterial3D
			if source == null:
				continue
			var mat: BaseMaterial3D = source.duplicate()
			mat.albedo_color = source.albedo_color * tint
			mat.albedo_texture = _pixelate(source.albedo_texture)
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			mat.normal_enabled = false
			copy.surface_set_material(s, mat)
		_pixel_cache[key] = copy
	return _pixel_cache[key]


func _pixelate(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	if not _pixel_cache.has(texture):
		var img := texture.get_image()
		var small: Texture2D = texture
		if img:
			if img.is_compressed():
				img.decompress()
			var k := 96.0 / maxi(img.get_width(), img.get_height())
			if k < 1.0:
				img.resize(maxi(1, int(img.get_width() * k)), maxi(1, int(img.get_height() * k)), Image.INTERPOLATE_NEAREST)
				img.generate_mipmaps()
				small = ImageTexture.create_from_image(img)
		_pixel_cache[texture] = small
	return _pixel_cache[texture]


# --- Ground plants -----------------------------------------------------------

func _plant_ground() -> void:
	var step := 2.4
	var rows := int(SIZE / step)
	for j in rows:
		for i in rows:
			var x := (i + _rng.randf()) * step
			var y := (j + _rng.randf()) * step
			var roll := _rng.randf()
			var pick := _rng.randf()
			var road := _road_distance(x, y)
			if not _clear(x, y, 2.6, 0.5):
				continue
			var p := _at(x, y)
			if p.y < 1.0 or _slope(p) > 0.55:
				continue
			var name_ := ""
			var wood := _in(x, y, 320.0, 195.0, 90.0, 115.0)
			var wet := p.y < 2.5
			if wet:
				if roll < 0.55:
					name_ = "rush" if pick < 0.6 else "tussock"
			elif road < 4.5:
				if roll < 0.32:
					name_ = "tussock" if pick < 0.7 else ("bramble" if pick < 0.88 else "thistle")
			elif wood < 1.0:
				if roll < 0.48:
					name_ = "bracken" if pick < 0.82 else ("fungi" if pick < 0.9 else "bramble")
			elif (_in(x, y, 128.0, 190.0, 32.0, 30.0) < 1.0 or _in(x, y, 215.0, 240.0, 55.0, 30.0) < 1.0) and roll < 0.07:
				name_ = "foxglove"
			elif roll < 0.10:
				name_ = "tussock" if pick < 0.5 else ("thistle" if pick < 0.68 else ("bracken" if pick < 0.9 else "bramble"))
			if name_ == "":
				continue
			var tint := Color(0.46, 0.62, 0.64)
			if name_ == "foxglove":
				tint = Color(0.78, 0.55, 0.95)
			elif name_ == "fungi":
				tint = Color(0.65, 0.95, 0.85)
			var t := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.7, 1.3)), p - Vector3(0, 0.04, 0))
			_add(_styled(PlantKit.mesh(name_, _rng.randi() % 4), tint), t, 0.0, 48.0, false)
			counts.plants += 1


# --- Batching ----------------------------------------------------------------

func _add(mesh: Mesh, t: Transform3D, from: float, to: float, shadow: bool) -> void:
	var cell := Vector2i(floori(t.origin.x / PATCH), floori(t.origin.z / PATCH))
	var key := [mesh, cell, from, to, shadow]
	if not _batches.has(key):
		_batches[key] = []
	_batches[key].append(t)


func _flush() -> void:
	for key: Array in _batches:
		var cell: Vector2i = key[1]
		var middle := Vector3((cell.x + 0.5) * PATCH, 0.0, (cell.y + 0.5) * PATCH)
		var list: Array = _batches[key]
		middle.y = (list[0] as Transform3D).origin.y
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = key[0]
		multi.instance_count = list.size()
		for i in list.size():
			var t: Transform3D = list[i]
			t.origin -= middle
			multi.set_instance_transform(i, t)
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.position = middle
		node.visibility_range_begin = key[2]
		node.visibility_range_end = key[3]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if key[4] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_batches.clear()


# --- Lanterns, graves, wisps, far hills --------------------------------------

func _flat(color: Color, glow := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	return mat


func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.visibility_range_end = 220.0
	parent.add_child(node)
	return node


func _place_lanterns() -> void:
	var iron := _flat(Color(0.05, 0.045, 0.06))
	var flame := _flat(Color(1.0, 0.68, 0.30), 4.0)
	var spots: Array[Vector2] = []
	var facing: Array[Vector2] = []
	for road in _layout.roads:
		if road.kind != "main":
			continue
		var run := 20.0
		var side := 1.0
		for k in range(1, road.points.size()):
			var a := Vector2(road.points[k - 1][0], road.points[k - 1][1])
			var b := Vector2(road.points[k][0], road.points[k][1])
			run += a.distance_to(b)
			if run < 28.0:
				continue
			run = 0.0
			side = -side
			var out := (b - a).normalized().orthogonal() * side
			spots.append(b + out * 3.4)
			facing.append(-out)
	for extra: Vector2 in [Vector2(63, 272), Vector2(46, 288), Vector2(30, 94), Vector2(42, 108), Vector2(173, 20), Vector2(187, 20)]:
		spots.append(extra)
		facing.append(Vector2.RIGHT if extra.x < 180.0 else Vector2.LEFT)
	for i in spots.size():
		var p := _at(spots[i].x, spots[i].y)
		if p.y < 1.5:
			continue
		var post := Node3D.new()
		post.position = p
		post.rotation.y = atan2(facing[i].x, -facing[i].y)
		add_child(post)
		_box(post, Vector3(0.14, 2.9, 0.14), Vector3(0, 1.4, 0), iron)
		_box(post, Vector3(0.08, 0.08, 0.7), Vector3(0, 2.8, 0.3), iron)
		_box(post, Vector3(0.26, 0.34, 0.26), Vector3(0, 2.48, 0.6), flame)
		_box(post, Vector3(0.36, 0.1, 0.36), Vector3(0, 2.7, 0.6), iron)
		var light := OmniLight3D.new()
		light.light_color = WARM
		light.light_energy = 2.2
		light.omni_range = 8.0
		light.position = Vector3(0, 2.45, 0.6)
		post.add_child(light)
		_lamps.append(light)
		counts.lanterns += 1


func _add_wisps() -> void:
	var glow := _flat(Color(0.49, 1.0, 0.69), 3.0)
	for spot: Vector2 in [Vector2(18, 205), Vector2(32, 190), Vector2(14, 172), Vector2(40, 212), Vector2(26, 155), Vector2(38, 176)]:
		var p := _at(spot.x, spot.y)
		var wisp := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.12
		mesh.height = 0.24
		mesh.radial_segments = 6
		mesh.rings = 3
		wisp.mesh = mesh
		wisp.material_override = glow
		wisp.position = Vector3(p.x, maxf(p.y, 1.25) + 1.3, p.z)
		wisp.set_meta(&"base", wisp.position.y)
		wisp.set_meta(&"x", wisp.position.x)
		add_child(wisp)
		_wisps.append(wisp)


## Three flat, jagged mountain silhouettes beyond the edge of the map.
func _add_far_hills() -> void:
	var colors := [Color(0.082, 0.102, 0.20), Color(0.118, 0.145, 0.275), Color(0.165, 0.20, 0.345)]
	var noise := FastNoiseLite.new()
	noise.seed = SEED
	noise.frequency = 0.9
	for layer in 3:
		var radius := 290.0 + layer * 90.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var parts := 150
		for i in parts:
			var a := TAU * i / parts
			var b := TAU * (i + 1) / parts
			var tops := []
			for angle: float in [a, b]:
				var ring := Vector2(cos(angle), sin(angle)) * 3.0
				var n := absf(noise.get_noise_2d(ring.x * 3.0 + layer * 40.0, ring.y * 3.0))
				tops.append(34.0 + layer * 17.0 + n * 75.0)
			var low_a := Vector3(cos(a) * radius, -30.0, sin(a) * radius)
			var low_b := Vector3(cos(b) * radius, -30.0, sin(b) * radius)
			var high_a := Vector3(low_a.x, tops[0], low_a.z)
			var high_b := Vector3(low_b.x, tops[1], low_b.z)
			for v: Vector3 in [low_a, high_a, high_b, low_a, high_b, low_b]:
				st.add_vertex(v)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = colors[layer]
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.disable_fog = true
		var node := MeshInstance3D.new()
		node.mesh = st.commit()
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
