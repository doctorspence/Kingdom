extends SceneTree
## Page Up / Page Down landmark jumps and the M map of the witch-hunter test walk.
## Run: godot --path . -s tests/landmarks_witch_hunter.gd -- [out folder for map.png]
## Jumps through every landmark, lets the player settle, and reports where it ended up.

func _init() -> void:
	_run.call_deferred()


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	root.push_input(ev)
	var up := ev.duplicate()
	up.pressed = false
	root.push_input(up)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var scene: Node3D = load("res://levels/witch_hunter/witch_hunter_walk.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 120:
		await physics_frame
	var player := get_first_node_in_group(&"local_player") as CharacterBody3D
	var zone: Node3D = scene.get_node("Zone")
	var marks: Array = scene.get("_marks")
	print("landmarks: %d, player %s" % [marks.size(), player != null])
	var bad := 0
	for i in marks.size():
		_key(KEY_PAGEUP)
		for f in 90:
			await physics_frame
		var p := player.global_position
		var target: Vector3 = (marks[i] as Node3D).global_position
		var ground: float = zone.height_at(p.x, p.z)
		var ok := p.distance_to(target) < 4.0 and p.y > ground - 1.0
		if not ok:
			bad += 1
		print("LANDMARK %-28s map (%.1f, %.1f) moved %.1f m from mark, %.1f m above ground %s" % [
			marks[i].name, p.x + 180.0, 180.0 - p.z, p.distance_to(target), p.y - ground, "ok" if ok else "BAD"])
	_key(KEY_PAGEDOWN)
	for f in 30:
		await physics_frame
	var back: Node3D = marks[marks.size() - 2]
	print("page down back to %s" % back.name if player.global_position.distance_to(back.global_position) < 4.0 else "page down: BAD")
	_key(KEY_M)
	for f in 30:
		await process_frame
	var map: Control = scene.get_node("Hud").get("_map_panel")
	print("map open: %s, view %s" % [map.is_visible_in_tree(), map.get("view")])
	if args.size() > 0:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0].path_join("map.png"))
	print("landmark check: %d landmarks, %d bad" % [marks.size(), bad])
	scene.queue_free()
	await process_frame
	quit()
