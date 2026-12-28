extends Node
## Pictures of the rolling ground fog in Blackthorn Vale and over its border, in the open world (windowed).
## visual_vale_fog  -> user://shots/vfog_*.png

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Net.world_scene = Net.REALM_SCENE
	Net.start_zone = "witch_hunter"
	Net.arrival = "from_sallow_mire"
	Net.host_game()
	var p: Player = null
	while p == null:
		await get_tree().process_frame
		p = get_tree().get_first_node_in_group(&"player") as Player
	var t := Time.get_ticks_msec()
	var fogs := []
	while Time.get_ticks_msec() - t < 40000:
		await get_tree().process_frame
		fogs = get_tree().root.find_children("*", "GroundFog", true, false)
		if fogs.any(func(f: GroundFog) -> bool: return f.terrain.zone_name == "Blackthorn Vale" and f._texture != null):
			break
	print("the Vale's fog came after %.1f s; %d zones have fog" % [(Time.get_ticks_msec() - t) / 1000.0, fogs.size()])
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()
	var vale: Vector3 = Net.ZONE_ORIGINS["witch_hunter"]
	var mire: Vector3 = Net.ZONE_ORIGINS["sallow_mire"]
	var views := [["track", vale + Vector3(7 - 180, 0, 180 - 132.5), vale + Vector3(40 - 180, 0, 180 - 118)],
		["moor", vale + Vector3(60 - 180, 0, 180 - 150), vale + Vector3(90 - 180, 0, 180 - 170)],
		["wood", vale + Vector3(290 - 180, 0, 180 - 200), vale + Vector3(300 - 180, 0, 180 - 215)],
		["border", mire + Vector3(134, 0, 8), mire + Vector3(160, 0, 7)]]
	for v: Array in views:
		var at: Vector3 = v[1]
		at.y = ZoneTerrain.at(get_tree(), at).ground_y(at) + 0.1
		p.global_position = at
		p.velocity = Vector3.ZERO
		var d: Vector3 = v[2] - at
		p.camera_rig.yaw = atan2(-d.x, -d.z)
		await get_tree().create_timer(2.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/vfog_%s.png" % v[0])
	get_tree().quit()
