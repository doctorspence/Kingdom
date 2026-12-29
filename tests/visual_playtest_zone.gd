extends Node
## Pictures of the Tithelands for the playtest fixes of 2026-12-29 (leaves near the camera, landmarks in the rain) and how
## long the map takes to open. Not a pass/fail check. Windowed: ... -- visual_playtest_zone tag=after

var tag := "after"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("tag="):
			tag = a.substr(4)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var t0 := Time.get_ticks_msec()
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	print("zone built in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await _frames(40)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var dn := scene.get_node("DayNight") as DayNight
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()
	# name, rain, x, z, yaw, pitch, camera distance
	for shot: Array in [["clear", false, -70, 110, 40, 6], ["rain", true, -70, 110, 40, 6], ["clear2", false, -9, 105, 0, 4], ["rain2", true, -9, 105, 0, 4],
			["woods1", false, 94, 92, 180, -5], ["woods2", false, 94, 92, 60, -5], ["woods3", false, 100, 70, 270, -8], ["woods4", false, 120, 100, 120, 0]]:
		var x: float = shot[2]
		var z: float = shot[3]
		player.global_position = Vector3(x, terrain.height_at(x, z) + 0.2, z)
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		dn.set_time(0.3)
		player.camera_rig.yaw = deg_to_rad(shot[4])
		player.camera_rig.pitch = deg_to_rad(shot[5])
		dn.set_rain(shot[1])
		dn.rain_amount = 1.0 if shot[1] else 0.0
		dn.wet_ground = 1.0 if shot[1] else 0.0
		await _frames(50)
		await _shot(shot[0])
	var hud := scene.get_node("Hud")
	var map := hud.get(&"_map_panel") as MapPanel
	player.exploration.reveal(player.world_key(), Vector3(-20, 0, 60), 90.0, terrain.size)
	for i in 2:
		t0 = Time.get_ticks_usec()
		map.open(player)
		print("RESULT map open %d: %.1f ms" % [i + 1, (Time.get_ticks_usec() - t0) / 1000.0])
		await _frames(3)
		await _shot("map%d" % (i + 1))
		var worst := 0
		var last := Time.get_ticks_msec()
		var until := last + 4000
		while last < until:
			await get_tree().process_frame
			worst = maxi(worst, Time.get_ticks_msec() - last)
			last = Time.get_ticks_msec()
		print("  longest frame while open: %d ms" % worst)
		if i == 0:
			await _shot("map_later")
		map.close()
	get_tree().quit()


func _shot(what: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/pz_%s_%s.png" % [tag, what])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
