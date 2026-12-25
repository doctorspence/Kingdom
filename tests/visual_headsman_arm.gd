extends Node
## The Executioner's arm and shoulder held straight out (T-pose), from the front, above and behind.
##   Godot_console --path . --script res://tests/run.gd -- visual_headsman_arm <folder>

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(1200, 800)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.48, 0.52)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.84, 0.9)
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 25, 0)   # high, so the creases between muscles show
	sun.light_energy = 1.7
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.52
	cam.current = true
	var e: Node = load("res://game/enemies/headsman.tscn").instantiate()
	var vis: CharacterModel = e.get_node(^"Visual")
	vis.owner = null
	e.remove_child(vis)
	e.free()
	add_child(vis)
	await get_tree().create_timer(0.3).timeout
	for n in vis.find_children("*", "SkeletonModifier3D", true, false):
		(n as SkeletonModifier3D).active = false
	(vis.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).stop()
	(vis.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).reset_bone_poses()
	var mid := Vector3(0.38, 1.44, -0.06)
	for v in [["front", Vector3(0, 0, 3), Vector3.UP], ["top", Vector3(0, 3, 0.001), Vector3.FORWARD], ["back", Vector3(0, 0, -3), Vector3.UP]]:
		# (his left arm; from behind it is on the other side of the picture)
		cam.look_at_from_position(mid + v[1], mid, v[2])
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("arm_%s.png" % v[0]))
	get_tree().quit()
