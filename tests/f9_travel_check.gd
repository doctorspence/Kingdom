extends Node
## The F9 test key (CASTLE_SWAMP_PLAN.md): starts in the open world (the Tithelands and Highcrown
## side by side), presses F9 and reports how long the step to Highcrown takes (no loading: the
## same scene, you're just moved), then presses F9 again and reports how long the Sallow Mire
## (still its own map) takes to load.
##   Godot_console --path . --script res://tests/run.gd -- f9_travel_check

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Net.world_scene = Net.REALM_SCENE
	Net.host_game()
	await _until("Realm", 180.0)
	await get_tree().create_timer(3.0).timeout
	var scene := get_tree().current_scene
	var t0 := Time.get_ticks_msec()
	_press_f9()
	var in_hc := false
	for i in 120:
		await get_tree().process_frame
		var p := get_tree().get_first_node_in_group(&"local_player") as Player
		if p and p.zone() and String(p.zone().zone_id) == "highcrown":
			in_hc = true
			break
	print("RESULT moved to Highcrown: %s after %.2f s, same scene (no loading): %s" % [in_hc, (Time.get_ticks_msec() - t0) / 1000.0, get_tree().current_scene == scene])
	await get_tree().create_timer(2.0).timeout
	t0 = Time.get_ticks_msec()
	_press_f9()
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/f9_loading.png")
	var ok := false   # (the Mire is part of the open world: the same scene, another zone)
	while not ok and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
		var q := get_tree().get_first_node_in_group(&"local_player") as Player
		ok = q != null and q.zone() != null and String(q.zone().zone_id) == "sallow_mire"
	await get_tree().create_timer(1.0).timeout
	print("RESULT the travel screen is gone: %s" % (Net.loading_share() == 0.0))
	print("RESULT reached the Sallow Mire: %s after %.1f s" % [ok, (Time.get_ticks_msec() - t0) / 1000.0])
	get_tree().quit()


func _press_f9() -> void:
	var ev := InputEventAction.new()
	ev.action = &"debug_zone"
	ev.pressed = true
	Input.parse_input_event(ev)
	print("F9 pressed")


func _until(scene_name: String, timeout: float) -> bool:
	var t := 0.0
	while t < timeout:
		var cs := get_tree().current_scene
		if cs and cs.name == scene_name and get_tree().get_first_node_in_group(&"local_player"):
			return true
		await get_tree().create_timer(0.25).timeout
		t += 0.25
	return false
