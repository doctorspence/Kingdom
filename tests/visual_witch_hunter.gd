extends SceneTree
## Screenshots of the witch-hunter terrain, plus a check that it has ground and collision.
## Run (opens a window):  godot --path . -s tests/visual_witch_hunter.gd -- <output folder>

# name, camera map position (x, y, height), look-at map position (x, y, height)
const SHOTS := [
	["overview", [180, -150, 250], [180, 175, 0]],
	["from_south_gate", [180, 4, 17], [200, 200, 20]],
	["hollow_and_bridge", [118, 24, 22], [185, 120, 3]],
	["settlement_to_abbey", [100, 160, 20], [215, 270, 26]],
	["abbey_ramp", [185, 190, 24], [225, 260, 24]],
]


func _init() -> void:
	_run.call_deferred()


func _at(p: Array) -> Vector3:
	return Vector3(p[0] - 180.0, p[2], 180.0 - p[1])


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var zone: Node3D = load("res://levels/witch_hunter/witch_hunter.tscn").instantiate()
	var camera := Camera3D.new()
	camera.far = 2000.0
	camera.fov = 65.0
	root.add_child(camera)
	camera.make_current()
	root.add_child(zone)
	var terrain: Node3D = zone.get_node("Terrain")
	terrain.set_camera(camera)
	for i in 20:
		await physics_frame

	var space := camera.get_world_3d().direct_space_state
	for marker in zone.get_children():
		if marker is Marker3D:
			var query := PhysicsRayQueryParameters3D.create(
				marker.position + Vector3.UP * 60.0, marker.position + Vector3.DOWN * 20.0)
			var hit := space.intersect_ray(query)
			print("%-22s marker %6.2f  collision %s" % [marker.name, marker.position.y,
				"%6.2f" % hit.position.y if hit else "MISSING"])

	for shot in SHOTS:
		camera.look_at_from_position(_at(shot[1]), _at(shot[2]))
		for i in 30:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(shot[0] + ".png"))
		print("shot ", shot[0])
	quit()
