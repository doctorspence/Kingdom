extends Node
## Leaves between the camera and the hero: stands the hero behind real bushes and low branches of the Tithelands, with the
## near fade as it was before 2026-12-29 and as it is now. Pictures only (user://shots/ln_*.png). Windowed.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(60)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	(scene.get_node("DayNight") as DayNight).set_time(0.3)
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()
	var mats := {}
	var spots := {}  # name -> position of something leafy near head height
	for n: Node in scene.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		var mesh: Mesh = null
		var places: Array[Transform3D] = []
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
			places.append(g.global_transform)
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			var mm := (g as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			for i in mini(mm.instance_count, 12):
				places.append(g.global_transform * mm.get_instance_transform(i))
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var m := g.material_override as BaseMaterial3D if g.material_override else mesh.surface_get_material(s) as BaseMaterial3D
			if m == null or m.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER:
				continue
			mats[m] = [m.distance_fade_min_distance, m.distance_fade_max_distance]
			var kind := "%.1f-%.1f" % mats[m]
			if spots.has(kind) and (spots[kind] as Array).size() >= 6:
				continue
			# A vertex of it 1.2 to 2.2 m above the ground, away from the trunk.
			var arrays := mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for t in places:
				var found := false
				for v in range(0, verts.size(), maxi(1, verts.size() / 200)):
					var w := t * verts[v]
					var up := w.y - terrain.height_at(w.x, w.z)
					if up > 1.3 and up < 2.0 and absf(w.x) < 130.0 and absf(w.z) < 118.0 and Vector2(w.x - t.origin.x, w.z - t.origin.z).length() < 6.0:
						if not spots.has(kind):
							spots[kind] = []
						(spots[kind] as Array).append(w)
						found = true
						break
				if found:
					break
	print("materials %d, kinds %s" % [mats.size(), spots])
	for kind: String in ["1.8-2.3"]:
		var i := 0
		for w: Vector3 in spots.get(kind, []):
			i += 1
			var at := w + Vector3(0, 0, -1.2)   # the leaf hangs between the hero and the camera behind
			player.global_position = Vector3(at.x, terrain.height_at(at.x, at.z) + 0.1, at.z)
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			player.camera_rig.yaw = 0.0
			player.camera_rig.pitch = deg_to_rad(-6.0)
			for which in ["old", "new"]:
				for m: BaseMaterial3D in mats:
					var band: Array = mats[m]
					if which == "old":
						if is_equal_approx(band[0], 1.8):
							band = [0.1, 0.5]
					m.distance_fade_min_distance = band[0]
					m.distance_fade_max_distance = band[1]
				await _frames(25)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("user://shots/ln_%s_%d_%s.png" % [kind, i, which])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
