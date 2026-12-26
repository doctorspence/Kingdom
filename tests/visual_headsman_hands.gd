extends Node
## Each of the Executioner's fists on the haft, close up from four sides, and cut through across the
## haft (so you can see whether the fingers go all the way round it).
##   Godot_console --path . --script res://tests/run.gd -- visual_headsman_hands <folder>

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(500, 500)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.48, 0.52)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.84, 0.9)
	env.environment.ambient_light_energy = 0.9
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.3
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.34
	cam.current = true
	var e: Node = load("res://game/enemies/headsman.tscn").instantiate()
	var data: EnemyData = e.get(&"data")
	var vis: CharacterModel = e.get_node(^"Visual")
	vis.owner = null
	e.remove_child(vis)
	e.free()
	add_child(vis)
	vis.attach_to_hand(data.weapon_scene.instantiate(), "r")
	var sk: Skeleton3D = vis.find_children("*", "Skeleton3D", true, false)[0]
	# (the final pose can only be read as the skeleton finishes: afterwards the raw clip is back)
	var seen := {}
	sk.skeleton_updated.connect(func() -> void:
		for b in ["hand_l", "hand_r"]:
			seen[b] = sk.get_bone_global_pose(sk.find_bone(b)))
	var a: AttackData = data.attacks[1]
	for pose in ["rest", "swing"]:
		if pose == "rest":
			vis.play(&"Idle", 0.0)
		else:
			vis.play(a.anim, 0.0)
			vis.seek(a.hit_start)
			vis.set_speed(0.0)
		await get_tree().create_timer(0.6).timeout
		for side in ["r", "l"]:
			var hand: Transform3D = sk.global_transform * (seen["hand_" + side] as Transform3D)
			var b := hand.basis.orthonormalized()
			var palm := b.x * (1.0 if side == "l" else -1.0)
			var grip := hand * Vector3(GripPose.GRIP.x * (1.0 if side == "l" else -1.0), GripPose.GRIP.y, 0.0)
			# [name, looking from, up, how far off (0 = cut through the fist)]
			for v in [["cut", b.z, b.y, 0.0], ["palm", palm, b.y, 0.35], ["tips", b.y, b.z, 0.35], ["back", -palm, b.y, 0.35]]:
				cam.near = 0.001 if v[3] == 0.0 else 0.05
				cam.look_at_from_position(grip + v[1] * maxf(v[3], 0.0015), grip, v[2])
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s_%s.png" % [pose, side, v[0]]))
	get_tree().quit()
