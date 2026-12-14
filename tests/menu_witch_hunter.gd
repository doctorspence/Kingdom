extends SceneTree
## Start menu -> the Witch-Hunter test map -> "Leave game" -> start menu again,
## and your saved characters and settings must be untouched.
## Run (opens a window):  godot --path . -s tests/menu_witch_hunter.gd -- <output folder>


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var before := _stamps()
	change_scene_to_file("res://game/ui/main_menu.tscn")
	for i in 90:
		await process_frame
	await _shot(out, "menu")
	var button: Button = current_scene.get("_dressed_button")
	if button == null:
		print("MENU FAIL: no test button")
		quit(1)
		return
	button.pressed.emit()
	for i in 900:
		await process_frame
		if get_first_node_in_group(&"local_player"):
			break
	for i in 120:
		await process_frame
	var net: Node = root.get_node("Net")
	var player := get_first_node_in_group(&"local_player") as Node3D
	print("MENU in map: scene=%s player=%s at %s saving=%s" % [current_scene.name, player != null,
		player.global_position if player else Vector3.ZERO, net.get("save_settings_enabled")])
	await _shot(out, "menu_in_map")
	net.call("leave")
	for i in 90:
		await process_frame
	print("MENU back: scene=%s saving=%s world_scene=%s" % [current_scene.name, net.get("save_settings_enabled"), net.get("world_scene")])
	print("MENU saves untouched: %s" % [before == _stamps()])
	quit()


func _shot(out: String, name_: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name_ + ".png"))


## Every save file and when it was last written.
func _stamps(dir := "user://") -> Dictionary:
	var found := {}
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["json", "cfg", "save", "dat", "tres"]:
			found[dir + f] = FileAccess.get_modified_time(dir + f)
	for d in DirAccess.get_directories_at(dir):
		if d not in ["logs", "shader_cache", "vulkan"]:
			found.merge(_stamps(dir + d + "/"))
	return found
