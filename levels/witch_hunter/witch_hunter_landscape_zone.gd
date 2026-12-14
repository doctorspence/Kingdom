extends ZoneTerrain
## A new Witch-Hunter heightfield authored from the 360 m reference map.
## Map coordinates use x=east and y=north; this class converts them to game x/z.

const GROUND := preload("res://levels/common/materials/terrain_pbr.tres")
const WATER := preload("res://levels/common/materials/water.tres")
var build_geometry := true
var land: RefCounted = null
var _route_grades: Array[PackedVector3Array] = []

func _init() -> void:
	zone_id = &"witch_hunter"
	zone_name = "Witch-Hunter Zone"
	size = 360.0
	cell = 2.5
	hill_height = 5.0
	noise_seed = 1731
	edge_rise = 0.0
	material = GROUND
	water_material = WATER
	road_width = 5.0
	track_width = 2.5
	roads = [
		_map_line([[180, 0], [181, 24], [157, 38], [128, 35], [104, 39], [75, 51], [49, 69], [35, 100], [48, 126], [75, 146], [105, 175]]),
		_map_line([[105, 175], [132, 190], [153, 209], [170, 220], [190, 222], [207, 229], [216, 241], [220, 254], [215, 270]]),
		_map_line([[105, 175], [82, 204], [66, 241], [55, 280], [74, 303], [85, 325]]),
		_map_line([[215, 270], [246, 284], [274, 303], [295, 322], [310, 320]]),
		_map_line([[105, 175], [141, 163], [177, 152], [207, 157], [239, 180], [270, 205], [305, 225]]),
		_map_line([[180, 0], [193, 30], [211, 51], [239, 67], [267, 79], [295, 95]])
	]
	tracks = [
		_map_line([[25, 190], [42, 216], [67, 231], [82, 250], [105, 263], [145, 266], [180, 274], [215, 270]]),
		_map_line([[305, 225], [318, 252], [330, 279], [310, 320]]),
		_map_line([[295, 95], [270, 116], [241, 123], [220, 146], [207, 157]])
	]
	river = _map_line([[178, 4], [193, 24], [188, 43], [201, 58], [196, 75], [207, 93], [199, 108], [181, 119], [169, 138], [151, 151], [128, 157], [105, 175]])
	river_width = 5.5
	river_depth = 0.8
	clearings = PackedVector3Array([
		Vector3(-75, 5, 5), Vector3(-10, -40, 35), Vector3(35, 20, 24),
		Vector3(0, -45, 16), Vector3(125, 85, 18), Vector3(-145, -10, 20)
	])

func _map_line(points: Array) -> PackedVector2Array:
	var line := PackedVector2Array()
	for point in points:
		line.append(Vector2(float(point[0]) - 180.0, 180.0 - float(point[1])))
	return line

func _ready() -> void:
	_build_route_grades()
	super._ready()

func _rebuild() -> void:
	_rebuild_queued = false
	if not build_geometry or not is_inside_tree():
		return
	_noise.seed = noise_seed
	_noise.frequency = 0.006
	_noise.fractal_octaves = 3
	if _built:
		_built.queue_free()
	var n := int(size / cell) + 1
	var half := size * 0.5
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		for ix in n:
			heights[iz * n + ix] = height_at(-half + ix * cell, -half + iz * cell)
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var normals := PackedVector3Array()
	vertices.resize(n * n)
	colors.resize(n * n)
	normals.resize(n * n)
	for iz in n:
		for ix in n:
			var i := iz * n + ix
			var x := -half + ix * cell
			var z := -half + iz * cell
			var h := heights[i]
			vertices[i] = Vector3(x, h, z)
			var dx := height_at(x + cell, z) - height_at(x - cell, z)
			var dz := height_at(x, z + cell) - height_at(x, z - cell)
			normals[i] = Vector3(-dx, cell * 2.0, -dz).normalized()
			colors[i] = _ground_weights(vertices[i], Vector2(dx, dz).length() / (cell * 2.0))
	var indices := PackedInt32Array()
	var faces := PackedVector3Array()
	for iz in n - 1:
		for ix in n - 1:
			var a := iz * n + ix
			var b := a + 1
			var c := a + n
			var d := c + 1
			# Rows run southward (+z), so this winding faces upward.
			for index in [a, d, b, a, c, d]:
				indices.append(index)
				faces.append(vertices[index])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_built = Node3D.new()
	_built.name = "Built"
	var ground := MeshInstance3D.new()
	ground.name = "WalkableGround"
	ground.mesh = mesh
	ground.material_override = material
	_built.add_child(ground)
	var body := StaticBody3D.new()
	body.name = "WalkableTerrainCollision"
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	_built.add_child(body)
	_add_water(_built)
	add_child(_built)

func _add_water(parent: Node3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_width := river_width * 0.85
	for i in range(river.size() - 1):
		var a := river[i]
		var b := river[i + 1]
		var steps := maxi(1, int(a.distance_to(b) / 2.5))
		for step in steps:
			var p0 := a.lerp(b, float(step) / steps)
			var p1 := a.lerp(b, float(step + 1) / steps)
			var side := (p1 - p0).normalized().orthogonal() * half_width
			var v0 := Vector3(p0.x - side.x, water_level(), p0.y - side.y)
			var v1 := Vector3(p0.x + side.x, water_level(), p0.y + side.y)
			var v2 := Vector3(p1.x - side.x, water_level(), p1.y - side.y)
			var v3 := Vector3(p1.x + side.x, water_level(), p1.y + side.y)
			for v in [v0, v2, v1, v1, v2, v3]:
				tool.set_normal(Vector3.UP)
				tool.add_vertex(v)
	var stream := MeshInstance3D.new()
	stream.name = "HollowStream"
	stream.mesh = tool.commit()
	stream.material_override = water_material
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(stream)

func _g(x: float, y: float, cx: float, cy: float, sx: float, sy: float) -> float:
	var dx := (x - cx) / sx
	var dy := (y - cy) / sy
	return exp(-0.5 * (dx * dx + dy * dy))

func _plateau(x: float, y: float, cx: float, cy: float, rx: float, ry: float) -> float:
	var dx := absf((x - cx) / rx)
	var dy := absf((y - cy) / ry)
	var d := pow(pow(dx, 3.4) + pow(dy, 3.4), 1.0 / 3.4)
	return 1.0 - smoothstep(0.78, 1.18, d)

func _build_route_grades() -> void:
	for line in roads:
		_append_route_grade(line, 0.28)
	for line in tracks:
		_append_route_grade(line, 0.38)

func _append_route_grade(line: PackedVector2Array, max_grade: float) -> void:
	var grade := PackedVector3Array()
	for point in line:
		grade.append(Vector3(point.x, point.y, _base_height_at(point.x, point.y)))
	for i in range(1, grade.size()):
		var previous := grade[i - 1]
		var current := grade[i]
		var limit := Vector2(previous.x, previous.y).distance_to(Vector2(current.x, current.y)) * max_grade
		current.z = clampf(current.z, previous.z - limit, previous.z + limit)
		grade[i] = current
	for i in range(grade.size() - 2, -1, -1):
		var following := grade[i + 1]
		var current := grade[i]
		var limit := Vector2(following.x, following.y).distance_to(Vector2(current.x, current.y)) * max_grade
		current.z = clampf(current.z, following.z - limit, following.z + limit)
		grade[i] = current
	_route_grades.append(grade)

func height_at(x: float, z: float) -> float:
	var base := _base_height_at(x, z)
	var point := Vector2(x, z)
	var closest_distance := INF
	var route_height := base
	for grade in _route_grades:
		for i in range(grade.size() - 1):
			var a := grade[i]
			var b := grade[i + 1]
			var qa := Vector2(a.x, a.y)
			var qb := Vector2(b.x, b.y)
			var closest := Geometry2D.get_closest_point_to_segment(point, qa, qb)
			var distance := point.distance_to(closest)
			if distance < closest_distance:
				closest_distance = distance
				var t := qa.distance_to(closest) / maxf(qa.distance_to(qb), 0.001)
				route_height = lerpf(a.z, b.z, t)
	var blend := 1.0 - smoothstep(road_width * 0.45, road_width * 2.2, closest_distance)
	return lerpf(base, route_height, blend)
func _base_height_at(x: float, z: float) -> float:
	var mx := x + 180.0
	var my := 180.0 - z
	var h := 1.5 + 5.0 * my / 360.0
	h += 1.1 * sin(mx * 0.061 + my * 0.027) + 0.75 * sin(my * 0.083 - mx * 0.044)
	h += 0.65 * cos(mx * 0.12 + my * 0.093)
	# Northwest ridge chain and the high saddle above Ridge Camp.
	h += 31.0 * _g(mx, my, 78.0, 325.0, 28.0, 38.0)
	h += 19.0 * _g(mx, my, 45.0, 305.0, 27.0, 42.0)
	h += 16.0 * _g(mx, my, 108.0, 318.0, 25.0, 34.0)
	h += 19.0 * _g(mx, my, 55.0, 280.0, 28.0, 24.0)
	# Abbey's broad-topped escarpment rises from the central highlands.
	var abbey := _plateau(mx, my, 215.0, 270.0, 51.0, 45.0)
	h = lerpf(h, 27.2 + 0.8 * sin(mx * 0.12) * cos(my * 0.1), abbey)
	h += 5.0 * _g(mx, my, 215.0, 270.0, 78.0, 61.0) * (1.0 - abbey)
	# Cemetery Hill and the settlement's naturally stepped terraces.
	h += 15.0 * _g(mx, my, 170.0, 220.0, 31.0, 31.0)
	var terraces := _plateau(mx, my, 105.0, 175.0, 53.0, 45.0)
	h = lerpf(h, 11.7 + 1.3 * sin(mx * 0.11 + my * 0.06), terraces)
	h += 3.3 * _g(mx, my, 101.0, 165.0, 78.0, 63.0) * (1.0 - terraces)
	# West: low drowned mire with a firmer marsh rim and watch ridge.
	var mire := _g(mx, my, 25.0, 190.0, 43.0, 55.0)
	h = lerpf(h, 1.5 + 0.5 * sin(mx * 0.16 + my * 0.09), mire)
	h += 4.0 * _g(mx, my, 35.0, 100.0, 34.0, 30.0)
	h += 3.5 * _g(mx, my, 53.0, 135.0, 35.0, 31.0)
	# Blackwood's ridged eastern upland, broken by several shallow bowls.
	h += 10.5 * _g(mx, my, 305.0, 225.0, 67.0, 74.0)
	h += 4.0 * _g(mx, my, 273.0, 252.0, 32.0, 42.0)
	h += 3.2 * _g(mx, my, 332.0, 194.0, 31.0, 43.0)
	h -= 3.0 * _g(mx, my, 303.0, 225.0, 21.0, 31.0)
	# Old Keep and the monastery sit above the woods and southern basin.
	h += 27.5 * _g(mx, my, 310.0, 320.0, 32.0, 28.0)
	h += 15.0 * _g(mx, my, 295.0, 95.0, 33.0, 29.0)
	# The Hollow: sunken stream basin with a broken ring of steep ground.
	var hollow_d := Vector2((mx - 200.0) / 1.15, my - 105.0).length()
	h -= 4.8 * _g(mx, my, 200.0, 105.0, 61.0, 48.0)
	h += 5.5 * exp(-pow((hollow_d - 65.0) / 18.0, 2.0) * 0.5)
	# A raised southern saddle where the exit leaves the valley.
	h += 5.4 * _g(mx, my, 180.0, 7.0, 34.0, 23.0)
	# Stream cuts through the Hollow floor and joins the southern exit.
	var stream_d := _line_distance(Vector2(x, z), river)
	if stream_d < 12.0:
		h = lerpf(h, 0.45, 1.0 - smoothstep(2.0, 12.0, stream_d))
	return clampf(h, 0.0, 44.7)

func _line_distance(p: Vector2, line: PackedVector2Array) -> float:
	var best := INF
	for i in range(line.size() - 1):
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return best

func water_level() -> float:
	return 1.25

func water_level_at(_x: float, _z: float) -> float:
	return water_level()

func _ground_weights(v: Vector3, slope: float) -> Color:
	var weights := super._ground_weights(v, slope)
	var mx := v.x + 180.0
	var my := 180.0 - v.z
	if weights.b > 0.62:
		return Color(0.02, 0.04, 0.91, 0.03)
	if v.y < 4.0 and _g(mx, my, 25.0, 190.0, 45.0, 55.0) > 0.3:
		return Color(0.03, 0.93, 0.02, 0.02)
	if v.y < 7.0 and _g(mx, my, 200.0, 105.0, 70.0, 54.0) > 0.35:
		return Color(0.06, 0.88, 0.03, 0.03)
	if v.y > 33.0 or slope > 0.9:
		return Color(0.03, 0.03, 0.02, 0.92)
	if v.y > 24.0:
		return Color(0.88, 0.03, 0.02, 0.07)
	var road := weights.b * 0.92
	var mud := weights.g * 0.24
	var rock := weights.a * 0.82
	var grass := maxf(0.08, 1.0 - road - mud - rock)
	return Color(grass * 0.96, mud * 0.65, road, rock)

func _ground_color(v: Vector3, slope: float) -> Color:
	if v.y < 4.0:
		return Color(0.15, 0.24, 0.23).lerp(Color(0.24, 0.31, 0.16), clampf(v.y / 4.0, 0.0, 1.0))
	if v.y < 15.0:
		return Color(0.20, 0.32, 0.17).lerp(Color(0.39, 0.42, 0.19), (v.y - 4.0) / 11.0)
	if v.y < 27.0:
		return Color(0.39, 0.42, 0.19).lerp(Color(0.66, 0.49, 0.20), (v.y - 15.0) / 12.0)
	if v.y < 35.0:
		return Color(0.66, 0.49, 0.20).lerp(Color(0.64, 0.29, 0.17), (v.y - 27.0) / 8.0)
	return Color(0.59, 0.30, 0.22).lerp(Color(0.43, 0.40, 0.34), clampf((v.y - 35.0) / 10.0, 0.0, 1.0))
