extends Node
## Pictures of enemy name tags, before and after a real blow lands, and the loot drop
## and weapon guard from the game camera (not a pass/fail check). Run through
## tests/run.gd WITHOUT --headless:
##   Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_tags
## Pictures go to user://shots/tags_*.png.

var player: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _physics(40)
	player = get_tree().get_first_node_in_group(&"player") as Player
	var enemies := get_tree().get_nodes_in_group(&"enemies")
	var first := enemies[0] as Enemy
	var second := enemies[1] as Enemy
	for i in range(2, enemies.size()):
		(enemies[i] as Node3D).global_position = Vector3(60 + i * 3, 0, 60)
	var stand := Vector3(0, 0.05, 6)
	for pair in [[first, stand + Vector3(0, 0, -1.7)], [second, stand + Vector3(3.2, 0, -5.0)]]:
		var e: Enemy = pair[0]
		e.process_mode = Node.PROCESS_MODE_DISABLED  # stand still for the picture
		e.global_position = pair[1]
		e.reset_physics_interpolation()
	player.global_position = stand
	player.model.face_instantly(Vector3.FORWARD)
	player.camera_rig.yaw = 0.0
	player.reset_physics_interpolation()
	await _physics(60)
	await _shot("tags_1_before")
	first.process_mode = Node.PROCESS_MODE_INHERIT
	var before := first.health
	_tap("light_attack")
	await _physics(45)
	first.process_mode = Node.PROCESS_MODE_DISABLED
	print("hit: %s %.0f -> %.0f of %.0f, name tag '%s'" % [first.name, before, first.health, first.max_health, first.display_name()])
	await _shot("tags_2_hit")
	Loot._spawn_drop(901, ItemDB.make_item(ItemDB.get_item(&"item_iron_sword"), 3, 2).to_dict(), player.global_position + Vector3(-1.6, 0, -1.2), false)
	Loot._spawn_drop(902, ItemDB.make_item(ItemDB.get_item(&"item_health_potion"), 3, 0).to_dict(), player.global_position + Vector3(-0.8, 0, -2.2), false)
	Input.action_press("block")
	await _physics(50)
	await _shot("tags_3_guard_and_loot")
	Input.action_release("block")
	get_tree().quit()


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % file_name)


func _tap(action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().physics_frame
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
