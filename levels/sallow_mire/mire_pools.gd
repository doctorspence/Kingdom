extends MeshInstance3D
## One water surface throughout the basin. The terrain still owns the channel,
## its depth and the two stretches of river that run out into the backdrop.


func _ready() -> void:
	var terrain := get_node("../Terrain") as SculptedTerrain
	if not terrain.is_node_ready():
		await terrain.ready
	var ribbon := terrain.get_node("Built/Water") as MeshInstance3D
	_trim_river(ribbon, (mesh as PlaneMesh).size.x * 0.5)
	if DisplayServer.get_name() != "headless":
		_reed_beds(terrain)


## SculptedTerrain builds a triangle list. Clip it at the west and east shores
## of the sheet, matching its level at each cut. Never edit a cached mesh.
func _trim_river(ribbon: MeshInstance3D, edge: float) -> void:
	var points: PackedVector3Array = ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in range(0, points.size(), 3):
		var side := signf(points[i].x)
		var polygon := PackedVector3Array()
		for j in 3:
			var a := points[i + j]
			var b := points[i + (j + 1) % 3]
			var outside := a.x * side > edge
			if outside:
				polygon.append(a)
			if outside != (b.x * side > edge):
				var cut := a.lerp(b, (edge * side - a.x) / (b.x - a.x))
				cut.y = position.y
				polygon.append(cut)
		for k in range(2, polygon.size()):
			st.add_vertex(polygon[0])
			st.add_vertex(polygon[k - 1])
			st.add_vertex(polygon[k])
	ribbon.mesh = st.commit()


## Irregular sweeps of tall rushes in the shallows, coarse grass and pale
## umbels higher up. Leave holes between beds and keep the ford open.
func _reed_beds(terrain: SculptedTerrain) -> void:
	var line: PackedVector2Array = terrain._river_line.pts
	var widths: PackedFloat32Array = terrain._river_line.hw
	var rng := RandomNumberGenerator.new()
	rng.seed = 41627
	var kinds := ["rush", "tussock", "cow_parsley"]
	var batches := {}
	for i in range(1, line.size() - 1):
		if absf(line[i].x) > 186.0:
			continue
		var along := (line[i + 1] - line[i - 1]).normalized()
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.58:
				continue
			var across := along.orthogonal() * float(side)
			var centre := line[i] + across * (widths[i] + rng.randf_range(-0.3, 1.6))
			var height := rng.randf_range(1.05, 1.85)
			for j in rng.randi_range(9, 19):
				var p := centre + along * rng.randfn(0.0, 1.6) + across * rng.randfn(0.0, 0.65)
				var y := terrain.height_at(p.x, p.y) - position.y
				if y < -0.55 or y > 0.66 or terrain.in_pad(p.x, p.y) > 0.1:
					continue
				if terrain._distance_to_lines(terrain.roads, p) < 3.3 or terrain._distance_to_lines(terrain.tracks, p) < 2.0:
					continue
				var kind := 0 if y < 0.12 else (1 if rng.randf() < 0.8 else 2)
				var key := Vector2i(floori(p.x / 48.0), kind)
				if not batches.has(key):
					batches[key] = []
				var size := height * rng.randf_range(0.75, 1.22)
				var basis_ := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.2, size, 1.2))
				batches[key].append(Transform3D(basis_, Vector3(p.x, y - 0.09, p.y)))
	for key: Vector2i in batches:
		var cluster := MultiMesh.new()
		cluster.transform_format = MultiMesh.TRANSFORM_3D
		cluster.mesh = PlantKit.mesh(kinds[key.y], posmod(key.x, 4))
		cluster.instance_count = batches[key].size()
		for i in cluster.instance_count:
			cluster.set_instance_transform(i, batches[key][i])
		var bed := MultiMeshInstance3D.new()
		bed.multimesh = cluster
		bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bed.visibility_range_end = 84.0
		add_child(bed)
