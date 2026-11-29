extends Node
## The F9 test key (CASTLE_SWAMP_PLAN.md): starts in the Tithelands, presses F9, and reports
## how long the switch to Highcrown takes (and whether it gets there at all).
##   Godot_console --path . --script res://tests/run.gd -- f9_travel_check

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Net.world_scene = Net.ZONES["tithelands"]
	Net.host_game()
	await _until("Tithelands", 120.0)
	await get_tree().create_timer(3.0).timeout
	var t0 := Time.get_ticks_msec()
	var ev := InputEventAction.new()
	ev.action = &"debug_zone"
	ev.pressed = true
	Input.parse_input_event(ev)
	print("F9 pressed")
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/f9_loading.png")
	var ok := await _until("Highcrown", 180.0)
	print("RESULT reached Highcrown: %s after %.1f s" % [ok, (Time.get_ticks_msec() - t0) / 1000.0])
	get_tree().quit()


func _until(scene_name: String, timeout: float) -> bool:
	var t := 0.0
	while t < timeout:
		var cs := get_tree().current_scene
		if cs and cs.name == scene_name and get_tree().get_first_node_in_group(&"local_player"):
			return true
		await get_tree().create_timer(0.25).timeout
		t += 0.25
	return false
