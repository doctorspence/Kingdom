extends Node
## Pictures of the Vigil Knight (assets/characters/white_knight/wk_skeleton.gd): front, back, side,
## the upper body and the head, in the idle stance. Not a pass/fail check. Run windowed:
##   Godot_console.exe --path . --resolution 1200x900 --script res://tests/run.gd -- visual_skeleton [anim]
## Pictures go to user://shots/skeleton_<view>.png.


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var world := Node3D.new()
	get_tree().root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = load("res://levels/common/overcast_env.tres")
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.2
	world.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, 200, 0)
	fill.light_energy = 0.7
	world.add_child(fill)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	floor_.mesh = pm
	world.add_child(floor_)
	var m := CharacterModel.new()
	m.set_script(load("res://assets/characters/white_knight/wk_skeleton_model.gd"))
	m.idle_anim = &"Sword_Idle"
	m.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	world.add_child(m)
	var args: Array = OS.get_cmdline_user_args().slice(1)
	var anim: StringName = StringName(args[0]) if args.size() > 0 else &"Sword_Idle"
	await _frames(4)
	m.play(anim, 0.0)
	await _frames(3)
	m.seek(0.3)
	m.set_speed(0.0)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	for shot in [["front", Vector3(0, 1.0, 3.6), 0.95, 38.0], ["back", Vector3(0, 1.0, -3.6), 0.95, 38.0],
			["side", Vector3(3.6, 1.0, 0), 0.95, 38.0], ["torso", Vector3(0.8, 1.45, 1.6), 1.4, 36.0], ["head", Vector3(0.5, 1.8, 1.0), 1.74, 30.0]]:
		cam.fov = shot[3]
		cam.look_at_from_position(shot[1], Vector3(0, shot[2], 0))
		await _frames(5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/skeleton_%s.png" % shot[0])
		print("saved ", shot[0])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
