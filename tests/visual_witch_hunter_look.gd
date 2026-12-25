extends Node
## Pictures of the witch hunters' look (the hat and the helm) in plain light, from near and far.
##   Godot_console --path . --script res://tests/run.gd -- visual_witch_hunter_look <folder> [enemy scene ...]
## With names (wh_pyre_keeper wh_handler ...): each of those from the front and the back instead.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[1] if args.size() > 1 else "user://wh_look"
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(1600, 900)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.46, 0.5)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.6
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 30
	cam.look_at_from_position(Vector3(0, 1.35, 7.2), Vector3(0, 1.1, 0))
	cam.current = true
	var named := args.slice(2)
	if not named.is_empty():
		for k in named.size():
			for back: float in [0.0, 1.0]:
				_stand(named[k], Vector3(k * 2.6 + back * 1.3, 0, 0), 0.3 if back == 0.0 else PI + 0.4, &"Sword_Idle")
		await get_tree().create_timer(1.3).timeout
		for k in named.size():
			cam.look_at_from_position(Vector3(k * 2.6 + 0.65, 1.35, 4.6), Vector3(k * 2.6 + 0.65, 1.0, 0))
			await _shot(out.path_join("%s.png" % named[k]))
		get_tree().quit()
		return
	var anims := [&"Sword_Idle", &"Sword_Idle", &"Sprint", &"Sword_Idle", &"Idle"]
	for i in 5:
		var vis := _stand("wh_crossbowman" if i >= 3 else "wh_hunter", Vector3(-2.6 + i * 1.3, 0, 0), [0.35, PI, PI * 0.5, 0.0, PI * 0.8][i], anims[i])
		if i == 4:
			vis.sheathe(true)
	await get_tree().create_timer(1.3).timeout
	await _shot(out.path_join("look_full.png"))
	for v in [["hat_near", -2.6, 1.25, 3.4], ["helm_near", 1.3, 1.25, 3.4], ["hat_head", -2.6, 1.6, 1.5], ["helm_head", 1.3, 1.6, 1.5], ["hat_back", -1.3, 1.25, 3.4], ["helm_back", 2.6, 1.25, 3.4]]:
		cam.look_at_from_position(Vector3(v[1] + 0.25, v[2] + 0.1, v[3]), Vector3(v[1], v[2] - (0.25 if v[3] > 2.0 else 0.0), 0))
		await _shot(out.path_join("look_%s.png" % v[0]))
	get_tree().quit()


func _stand(scene: String, at: Vector3, yaw: float, anim: StringName) -> CharacterModel:
	var e: Node = load("res://game/enemies/%s.tscn" % scene).instantiate()
	var data: EnemyData = e.get(&"data")
	var vis: CharacterModel = e.get_node(^"Visual")
	vis.owner = null
	e.remove_child(vis)
	e.free()
	add_child(vis)
	vis.position = at
	vis.rotation.y = yaw
	vis.attach_to_hand(data.weapon_scene.instantiate(), "r")
	if data.offhand_scene:
		vis.attach_to_hand(data.offhand_scene.instantiate(), "l")
	vis.play(anim)
	return vis


func _shot(path: String) -> void:
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("shot ", path)
