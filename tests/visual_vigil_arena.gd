extends Node
## Pictures of the Vigil Knight in his arena (the Crypt Hall's south end, Highcrown). Not pass/fail. Windowed:
##   Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_vigil_arena
## Pictures go to user://shots/vigil_<view>.png.


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	Net.world_scene = "res://levels/highcrown/highcrown.tscn"
	var scene: Node = load("res://levels/highcrown/highcrown.tscn").instantiate()
	var sd := scene.get_node_or_null(^"SpawnDirector")
	if sd:
		sd.free()
	get_tree().root.add_child(scene)
	await _frames(60)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	player.visible = false
	for cl in scene.get_tree().root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	var boss: Node3D = (load("res://game/enemies/hc_vigil_knight.tscn") as PackedScene).instantiate()
	scene.add_child(boss)
	boss.global_position = Vector3(-68.4, -5.9, -15.5)
	boss.rotation.y = 0.0
	await _frames(30)
	for s in [["gate", Vector3(-68.4, -5.0, -24.8), 180.0, 4.0], ["south", Vector3(-68.4, -4.6, -10.2), 0.0, 2.0],
			["close", Vector3(-68.4, -4.6, -20.5), 180.0, 4.0], ["side", Vector3(-72.0, -4.8, -15.5), -90.0, 2.0]]:
		player.global_position = s[1] + Vector3(0, 0.2, 0)
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		player.camera_rig.yaw = deg_to_rad(s[2])
		player.camera_rig.pitch = deg_to_rad(6.0)
		player.camera_rig.global_position = player.global_position + Vector3.UP * 1.55
		await _frames(40)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/vigil_%s.png" % s[0])
		print("saved ", s[0])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
