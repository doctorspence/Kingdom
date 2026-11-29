extends Node
## Pictures of the Forest Wolf in Godot's renderer (not a pass/fail check). Windowed:
##   Godot_console --path . --resolution 1600x900 --script res://tests/run.gd -- visual_wolf [out dir]
## Saves wolf_<clip>.png for the turntable pose and a few clips.

const SHOTS := [[&"idle", 0.5, 35.0], [&"idle", 0.5, 160.0], [&"trot", 0.15, 80.0], [&"sprint", 0.12, 80.0],
		[&"bite", 0.33, 40.0], [&"claw", 0.42, 30.0], [&"howl", 0.6, 60.0], [&"death", 1.4, 40.0]]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[1] if args.size() > 1 else "user://shots/wolf"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var world := Node3D.new()
	add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.2, 0.22)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	world.add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(8, 8)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.3, 0.33, 0.27)
	plane.material = fm
	floor_mesh.mesh = plane
	world.add_child(floor_mesh)
	var wolf := (load("res://assets/characters/wolf/forest_wolf.tscn") as PackedScene).instantiate() as WolfModel
	world.add_child(wolf)
	var cam := Camera3D.new()
	cam.fov = 35
	world.add_child(cam)
	cam.current = true
	await get_tree().process_frame
	var i := 0
	for s in SHOTS:
		wolf.play(s[0], 0.0, 1.0, true)
		wolf.seek(s[1])
		wolf.set_speed(0.0)
		var yaw := deg_to_rad(s[2])
		cam.position = Vector3(sin(yaw), 0.0, cos(yaw)) * 3.6 + Vector3(0, 1.1, 0)
		cam.look_at(Vector3(0, 0.4, 0))
		for f in 4:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/wolf_%d_%s.png" % [out_dir, i, s[0]])
		i += 1
	print("saved %d shots to %s" % [i, out_dir])
	get_tree().quit()
