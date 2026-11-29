extends Node
## Pictures of Odo Vane with the Gatebar (not a pass/fail check). Windowed:
##   Godot_console --path . --resolution 1200x900 --script res://tests/run.gd -- visual_gatebar [out dir]

func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[1] if args.size() > 1 else "user://shots/gatebar"
	DirAccess.make_dir_recursive_absolute(out)
	var world := Node3D.new()
	get_tree().root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.45, 0.5)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	world.add_child(sun)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	floor_.mesh = pm
	world.add_child(floor_)
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(20, 1, 20)
	cs.shape = bx
	cs.position.y = -0.5
	ground.add_child(cs)
	world.add_child(ground)
	var odo: Node3D = (load("res://game/enemies/hc_odo_vane.tscn") as PackedScene).instantiate()
	world.add_child(odo)
	await _frames(30)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	var shots := {
		"odo_front": [Vector3(1.5, 1.6, 4.2), Vector3(0, 1.4, 0)],
		"odo_side": [Vector3(4.2, 1.6, 0.8), Vector3(0, 1.5, 0)],
		"odo_hand": [Vector3(1.2, 1.9, 2.4), Vector3(0.2, 1.7, 0)],
	}
	for k: String in shots:
		cam.global_position = shots[k][0]
		cam.look_at(shots[k][1])
		await _frames(6)
		get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, k])
		print("saved ", k)
	get_tree().quit()
