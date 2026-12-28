extends Node
## Pictures of the way between the Sallow Mire and Blackthorn Vale (windowed):
## the Mire's east track and the cut in its rim, the Vale's west arrival, and its shrines.
##   Godot_console --path . --script res://tests/run.gd -- visual_vale_way_in <folder>

var _out := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[1] if args.size() > 1 else "user://vale_shots"
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = Vector2i(1600, 900)
	Net.world_scene = Net.REALM_SCENE
	Net.start_zone = "witch_hunter"
	Net.arrival = "from_sallow_mire"
	Net.host_game()
	var p := await _wait_player("Realm")
	await _secs(4.0)
	await _view(p, _w(7, 132.5), _w(40, 118), "vale_arrival")
	_clear()
	await _view(p, _w(180, 26), _w(180, 0), "vale_gate_from_inside")
	await _view(p, _w(180, 10), _w(178, 60), "vale_gate_in")
	# The map: north at the top, though the valley stands turned.
	var map: MapPanel = (get_tree().current_scene.find_children("Hud", "", true, false)[0] as Node).get(&"_map_panel")
	for r in 12:
		p.exploration.reveal("%s/witch_hunter" % Net.world_name, Vector3(-150 + 25 * r, 0, 150 - 20 * r), 70.0, 360.0)
	map.open(p, false)
	await _secs(0.5)
	await _shot("vale_map")
	map.call(&"_show_zone", MapPanel.REALM_VIEW)
	await _secs(0.5)
	await _shot("vale_map_realm")
	map.close()
	for s: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://levels/witch_hunter/source/layout.json")).shrines:
		var face := Vector2(s.face[0], s.face[1])
		var from := face + (face - Vector2(s.x, s.y)).normalized() * 3.0
		await _view(p, _w(from.x, from.y), _w(s.x, s.y), "vale_" + String(s.node))
	# Back west over the border.
	Net.travel("sallow_mire", "from_witch_hunter")
	await _secs(5.0)
	_clear()
	var o: Vector3 = Net.ZONE_ORIGINS["sallow_mire"]
	await _view(p, o + Vector3(112, 0, 14), o + Vector3(118, 0, -18), "mire_east_track")
	await _view(p, o + Vector3(119, 0, -32), o + Vector3(140, 0, -41), "mire_east_gate")
	await _view(p, o + Vector3(131, 0, -41), o + Vector3(112, 0, -20), "mire_looking_back")
	# The way down from Highcrown: out of the North Postern, the border, and back up from the swamp.
	var h: Vector3 = Net.ZONE_ORIGINS["highcrown"]
	await _view(p, h + Vector3(36, 0, -105), h + Vector3(36, 0, -140), "postern_down")
	await _view(p, h + Vector3(36, 0, -114), h + Vector3(37, 0, -150), "postern_border")
	await _view(p, h + Vector3(38, 0, -138), h + Vector3(36, 0, -110), "postern_back_up")
	get_tree().quit()


func _w(x: float, y: float) -> Vector3:
	return Net.zone_place("witch_hunter") * Vector3(x - 180.0, 0, 180.0 - y)


## Put the player at `at` facing `look`, let the camera settle, save a picture.
func _view(p: Player, at: Vector3, look: Vector3, name_: String) -> void:
	var z := ZoneTerrain.at(get_tree(), at)
	at.y = z.ground_y(at) + 0.1
	p.global_position = at
	p.velocity = Vector3.ZERO
	var d := look - at
	d.y = 0.0
	p.model.face_instantly(d.normalized())
	p.camera_rig.yaw = atan2(-d.x, -d.z)
	await _secs(2.0)
	await _shot(name_)


func _shot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _out.path_join(name_ + ".png")
	get_viewport().get_texture().get_image().save_png(path)
	print("shot ", path, "  fps ", Engine.get_frames_per_second())


func _clear() -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()


func _wait_player(scene_name: String) -> Player:
	var until := Time.get_ticks_msec() + 180000
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		var cs := get_tree().current_scene
		if cs and cs.name == scene_name:
			var p := get_tree().get_first_node_in_group(&"local_player") as Player
			if p and p.is_inside_tree():
				return p
	return null


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout
