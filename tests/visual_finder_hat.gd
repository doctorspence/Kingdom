extends Node
## The Witchfinder's Hat on both player bodies, front, side and back. Run windowed:
##   ... --path . --resolution 1500x600 --script res://tests/run.gd -- visual_finder_hat <file.png>
const RIG := preload("res://assets/characters/mannequin/UAL1_Standard.glb")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var world := Node3D.new()
	get_tree().root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = load("res://levels/common/overcast_env.tres")
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.3
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 20
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.75, 5.2), Vector3(0, 1.55, 0))
	cam.make_current()
	var i := 0
	for slender in [false, true]:
		for yaw in [20.0, 90.0, 180.0]:
			var cm := CharacterModel.new()
			cm.add_child(RIG.instantiate())
			cm.position.x = (i - 2.5) * 0.78
			cm.rotation_degrees.y = yaw
			world.add_child(cm)
			cm.set_body(slender)
			cm.set_outfit(true, slender)
			cm.set_armor("head", (load("res://data/items/armor/item_witchfinders_hat.tres") as ItemData).model_scene)
			cm.play(&"Idle", 0.0)
			i += 1
	for k in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1])
	get_tree().quit()
