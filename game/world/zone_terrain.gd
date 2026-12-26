@tool
class_name ZoneTerrain
extends Node3D
## The ground of a zone, built from a few shapes you can edit in the Inspector:
## gentle noise hills, raised edges, round hills and pits (quarry), a river
## channel, and flat strips for roads. Colors the ground by type (grass, mud,
## road, rock) and builds the collision so you can walk on it.
##
## Coordinates are meters, x = east, z = south (north is -z).

## Permanent ID of this zone (saves remember what you explored here). Never change it.
@export var zone_id := &"zone"
## Shown at the top of the map.
@export var zone_name := "Unknown lands"
@export var size := 520.0:
	set(v):
		size = v
		_queue_rebuild()
## Metres left off each side of the square (multiples of 4): the land there isn't part of the zone, so the next
## zone starts close to where this one's places end (owner, 2026-12-26: "they need to be touching"). See rect().
@export var trim_north := 0.0
@export var trim_south := 0.0
@export var trim_east := 0.0
@export var trim_west := 0.0
@export var cell := 2.5:
	set(v):
		cell = maxf(v, 0.5)
		_queue_rebuild()
@export var hill_height := 5.0
@export var noise_seed := 7
## The ground rises this much at the zone's edges (a natural bowl).
@export var edge_rise := 26.0
@export var edge_width := 40.0
## River centerline (x, z points) and its width and depth.
@export var river := PackedVector2Array([Vector2(-260, -30), Vector2(-150, -15), Vector2(-60, -8), Vector2(0, -5), Vector2(80, 5), Vector2(170, -10), Vector2(260, 15)])
@export var river_width := 9.0
@export var river_depth := 1.6
## Road centerlines: each road is a list of points; roads are flattened.
@export var roads: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(0, 230), Vector2(0, 120), Vector2(2, 0), Vector2(0, -120), Vector2(0, -255)]),
	PackedVector2Array([Vector2(0, 160), Vector2(-60, 130), Vector2(-100, 60), Vector2(-115, -20)]),
	PackedVector2Array([Vector2(-115, -20), Vector2(-150, -90), Vector2(-165, -115)]),
	PackedVector2Array([Vector2(10, 180), Vector2(60, 160), Vector2(110, 100), Vector2(140, 55)]),
]
@export var road_width := 6.0
## Round hills (x, z, radius, height). Negative height = a pit.
@export var mounds := PackedVector4Array([Vector4(150, 40, 45, 11), Vector4(-190, -165, 55, -14), Vector4(80, -170, 50, 5)])
## Steepness of pit walls (higher = sheer cliffs).
@export var pit_sharpness := 3.0
## Narrow dirt tracks (camp trails). Walkable, painted like a thin road, not flattened.
@export var tracks: Array[PackedVector2Array] = []
@export var track_width := 2.6
## Trampled ground around buildings and camps: (x, z, radius). Bare dirt there.
@export var clearings := PackedVector3Array()
## Water look (a ShaderMaterial); empty = a plain dark glass.
@export var water_material: Material
@export var material: Material:
	set(v):
		material = v
		_queue_rebuild()

var _noise := FastNoiseLite.new()
var _built: Node3D
var _rebuild_queued := false


func _ready() -> void:
	add_to_group(&"zone_terrain")
	_rebuild()


func _queue_rebuild() -> void:
	if is_inside_tree() and not _rebuild_queued:
		_rebuild_queued = true
		_rebuild.call_deferred()


## The playable ground, in the zone's own metres: the square less what is trimmed off its sides.
func rect() -> Rect2:
	var h := size * 0.5
	return Rect2(-h + trim_west, -h + trim_north, size - trim_west - trim_east, size - trim_north - trim_south)


## How far a point (zone metres) lies outside the playable ground (negative: inside, that far from the edge).
func outside(x: float, z: float) -> float:
	var r := rect()
	return maxf(maxf(r.position.x - x, x - r.end.x), maxf(r.position.y - z, z - r.end.y))


## The zone whose playable square holds a world position (zones sit side by side in the
## open world, Net.ZONE_ORIGINS); outside every square, the nearest. Null without zones.
static func at(tree: SceneTree, world: Vector3) -> ZoneTerrain:
	var best: ZoneTerrain = null
	var best_out := INF
	for n in tree.get_nodes_in_group(&"zone_terrain"):
		var t := n as ZoneTerrain
		if t == null or not t.is_inside_tree():
			continue
		var l := t.to_local(world)
		var out := t.outside(l.x, l.z)
		if out < best_out:
			best_out = out
			best = t
	return best


## A world position in this zone's own metres (what height_at, the land script, the map
## and exploration use).
func to_zone(world: Vector3) -> Vector3:
	return to_local(world)


## The ground under a world position, as a world height.
func ground_y(world: Vector3) -> float:
	var l := to_local(world)
	return to_global(Vector3(l.x, height_at(l.x, l.z), l.z)).y


## Ground height (meters) at x, z in the zone's own metres (the world's, when the zone sits at
## the world's origin). Also used to place things on the ground; see ground_y for world positions.
func height_at(x: float, z: float) -> float:
	var h := _noise.get_noise_2d(x, z) * hill_height + hill_height * 1.3
	h += _noise.get_noise_2d(x * 3.1 + 500.0, z * 3.1) * hill_height * 0.25
	# Edges rise into a bowl.
	var half := size * 0.5
	var d_edge := minf(half - absf(x), half - absf(z))
	if d_edge < edge_width:
		var t := 1.0 - clampf(d_edge / edge_width, 0.0, 1.0)
		h += edge_rise * t * t
	# Hills and pits.
	for m in mounds:
		var d := Vector2(x - m.x, z - m.y).length() / m.z
		if m.w >= 0.0:
			h += m.w * exp(-d * d * 2.0)
		else:
			var inside := 1.0 - smoothstep(0.8 - 0.25 / pit_sharpness, 0.8 + 0.25 / pit_sharpness, d)
			h += m.w * inside
	# Roads: flatten toward a smooth version of the ground.
	var road_d := _distance_to_lines(roads, Vector2(x, z))
	if road_d < road_width * 1.6:
		var smooth := _noise.get_noise_2d(x * 0.3, z * 0.3) * hill_height * 0.3 + hill_height * 1.3
		var t2 := smoothstep(road_width * 0.5, road_width * 1.6, road_d)
		h = lerpf(smooth, h, t2)
	# River channel.
	var river_d := _distance_to_line(river, Vector2(x, z))
	if river_d < river_width * 1.5:
		var t3 := 1.0 - smoothstep(river_width * 0.35, river_width * 1.5, river_d)
		h = lerpf(h, water_level() - river_depth, t3)
	return h


## The river's water surface height.
func water_level() -> float:
	return hill_height * 1.3 - 0.9


## The water surface near a point (constant here; sculpted zones vary it).
func water_level_at(_x: float, _z: float) -> float:
	return water_level()


## How far a point is from the river centerline (for wading).
func river_distance(x: float, z: float) -> float:
	return _distance_to_line(river, Vector2(x, z))


func _rebuild() -> void:
	_rebuild_queued = false
	if not is_inside_tree():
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
	# One vertex per grid point (colored once), triangles share them.
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	verts.resize(n * n)
	colors.resize(n * n)
	for iz in n:
		for ix in n:
			var i := iz * n + ix
			var v := Vector3(-half + ix * cell, heights[i], -half + iz * cell)
			verts[i] = v
			var hx := heights[i + 1] if ix < n - 1 else heights[i]
			var hz := heights[i + n] if iz < n - 1 else heights[i]
			var slope := (absf(hx - v.y) + absf(hz - v.y)) / cell
			colors[i] = _ground_weights(v, slope)
	var indices := PackedInt32Array()
	var faces := PackedVector3Array()
	for iz in n - 1:
		for ix in n - 1:
			var a := iz * n + ix
			var b := a + 1
			var c := a + n
			var d := c + 1
			for idx in [a, b, d, a, d, c]:
				indices.append(idx)
				faces.append(verts[idx])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	st.generate_normals()
	var mesh := st.commit()
	_built = Node3D.new()
	_built.name = "Built"
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	_built.add_child(mi)
	var body := StaticBody3D.new()
	var shape := ConcavePolygonShape3D.new()
	# The mesh winds clockwise from above; collision wants the same faces.
	shape.set_faces(faces)
	shape.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	_built.add_child(body)
	# Water: a ribbon that follows the river only.
	var wst := SurfaceTool.new()
	wst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := river_width * 0.95
	for i in river.size() - 1:
		var a := river[i]
		var b := river[i + 1]
		var steps := maxi(1, int(a.distance_to(b) / 3.0))
		for s in steps:
			var p0 := a.lerp(b, float(s) / steps)
			var p1 := a.lerp(b, float(s + 1) / steps)
			var nrm := (p1 - p0).normalized().orthogonal() * w
			var y := water_level()
			var v0 := Vector3(p0.x - nrm.x, y, p0.y - nrm.y)
			var v1 := Vector3(p0.x + nrm.x, y, p0.y + nrm.y)
			var v2 := Vector3(p1.x - nrm.x, y, p1.y - nrm.y)
			var v3 := Vector3(p1.x + nrm.x, y, p1.y + nrm.y)
			for v in [v0, v2, v1, v1, v2, v3]:
				wst.set_normal(Vector3.UP)
				wst.add_vertex(v)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.1, 0.14, 0.16, 0.8)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wmat.roughness = 0.08
	wmat.metallic = 0.3
	var water := MeshInstance3D.new()
	water.mesh = wst.commit()
	water.material_override = water_material if water_material else wmat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_built.add_child(water)
	add_child(_built)


## How much of each ground type a point is, for the ground shader:
## R grass, G mud, B road, A rock (they are blended and normalized in the shader).
func _ground_weights(v: Vector3, slope: float) -> Color:
	var p := Vector2(v.x, v.z)
	# Muddy patches among the grass.
	var mud := clampf(_noise.get_noise_2d(v.x * 4.0, v.z * 4.0) * 0.8 + 0.25, 0.0, 1.0) * 0.5
	# Roads fade into the verge instead of ending in a line.
	var road := 1.0 - smoothstep(road_width * 0.3, road_width * 0.62, _distance_to_lines(roads, p))
	if not tracks.is_empty():
		road = maxf(road, (1.0 - smoothstep(track_width * 0.3, track_width * 0.65, _distance_to_lines(tracks, p))) * 0.9)
	# Riverbanks are mud.
	var bank := 1.0 - smoothstep(river_width * 0.6, river_width * 1.5, _distance_to_line(river, p))
	mud = maxf(mud, bank)
	# Trampled dirt around villages and camps.
	for c in clearings:
		var d := Vector2(c.x, c.y).distance_to(p)
		mud = maxf(mud, (1.0 - smoothstep(c.z * 0.55, c.z, d)) * 0.95)
	var rock := smoothstep(0.55, 0.9, slope)
	if v.y < -6.0:
		rock = 1.0
	var grass := maxf(0.0, 1.0 - mud - road)
	return Color(grass * (1.0 - rock), mud * (1.0 - rock), road * (1.0 - rock), rock)


func _ground_color(v: Vector3, slope: float) -> Color:
	var p := Vector2(v.x, v.z)
	var grass := Color(0.24, 0.25, 0.16)
	var mud := Color(0.22, 0.18, 0.13)
	var road := Color(0.27, 0.23, 0.18)
	var rock := Color(0.33, 0.32, 0.3)
	var c := grass.lerp(mud, clampf(_noise.get_noise_2d(v.x * 4.0, v.z * 4.0) * 0.8 + 0.3, 0.0, 1.0))
	for cl in clearings:
		if Vector2(cl.x, cl.y).distance_to(p) < cl.z * 0.8:
			c = mud
	if _distance_to_lines(roads, p) < road_width * 0.55 or (not tracks.is_empty() and _distance_to_lines(tracks, p) < track_width * 0.5):
		c = road
	if _distance_to_line(river, p) < river_width * 0.9:
		c = mud.darkened(0.2)
	# Steep ground and pits are rock.
	if slope > 0.75 or v.y < -6.0:
		c = rock
	return c


func _distance_to_lines(lines: Array[PackedVector2Array], p: Vector2) -> float:
	var best := INF
	for line in lines:
		best = minf(best, _distance_to_line(line, p))
	return best


func _distance_to_line(line: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in line.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return best


## A top-down picture of the ground for the map screen (one pixel = size / px meters).
## Hills are shaded so the shape of the land reads; the river is drawn in.
func map_image(px := 256) -> Image:
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var step := size / px
	var half := size * 0.5
	for j in px:
		for i in px:
			var x := -half + (i + 0.5) * step
			var z := -half + (j + 0.5) * step
			var h := height_at(x, z)
			var dx := height_at(x + step, z) - h
			var dz := height_at(x, z + step) - h
			var slope := Vector2(dx, dz).length() / step
			var c := _ground_color(Vector3(x, h, z), slope)
			if _distance_to_line(river, Vector2(x, z)) < river_width * 0.5:
				c = Color(0.2, 0.26, 0.3)
			# Light from the north-west.
			var shade := clampf(1.0 + (-dx - dz) * 0.35, 0.55, 1.45)
			c = Color(c.r * shade, c.g * shade, c.b * shade).lightened(0.12)
			img.set_pixel(i, j, c)
	return img
