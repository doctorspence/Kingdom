extends Node
## Screenshots of the walk from the outpost to the keep (docs/approach/approach_plan.png), not a
## pass/fail check: looking north from inside the village's north gate (the castle up the road
## over the war camp), and from where you arrive in Highcrown (the camp, the barbican and the
## gatehouse), and back south from the camp to the village, all in the open world. Saves
## user://shots/approach_*.png. Windowed.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	# The open world (levels/realm/realm.gd): realm metres, Highcrown's at z + 412.
	await _shot("res://levels/realm/realm.tscn", Vector3(0, 0, -150), "user://shots/approach_village.png")
	await _shot("res://levels/realm/realm.tscn", Vector3(0, 0, -180), "user://shots/approach_gate.png")
	await _shot("res://levels/realm/realm.tscn", Vector3(0, 0, -200), "user://shots/approach_camp.png")
	await _shot("res://levels/realm/realm.tscn", Vector3(0, 0, -262), "user://shots/approach_barbican.png")
	await _shot("res://levels/realm/realm.tscn", Vector3(0, 0, -215), "user://shots/approach_back_south.png", PI)
	# Out of the North Postern: the top of the Postern Stair looking down into the Mire, and back up from its foot.
	await _shot("res://levels/realm/realm.tscn", Vector3(36, 0, -625), "user://shots/approach_stair_top.png")
	await _shot("res://levels/realm/realm.tscn", Vector3(36, 0, -742), "user://shots/approach_stair_foot.png", PI)
	get_tree().quit()


func _shot(path: String, at: Vector3, out: String, yaw := 0.0) -> void:
	var scene: Node = load(path).instantiate()
	get_tree().root.add_child(scene)
	await _frames(30)
	await _frames(60)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 1500.0
	scene.add_child(cam)
	var terrain := ZoneTerrain.at(get_tree(), at)
	cam.global_position = Vector3(at.x, terrain.ground_y(at) + 2.2, at.z)
	cam.rotation = Vector3(deg_to_rad(4.0), yaw, 0)  # north (or yaw), a little up
	cam.make_current()
	var dn := get_tree().get_first_node_in_group(&"day_night")
	if dn and dn.has_method(&"set_time"):
		dn.call(&"set_time", 0.3)
	var huds := scene.find_children("Hud", "", true, false)
	var hud := huds[0] as CanvasLayer if not huds.is_empty() else null
	for i in 40:
		cam.make_current()
		if hud:
			hud.visible = false
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	scene.queue_free()
	await _frames(5)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
