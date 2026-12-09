extends Node
## A picture of the buff/debuff icons under the bars (not a pass/fail check). Run WITHOUT --headless:
##   Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_status_icons
## Picture goes to user://shots/status_icons.png.


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 40:
		await get_tree().physics_frame
	var player := get_tree().get_first_node_in_group(&"player") as Player
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node3D).global_position = Vector3(60, 0, 60)
	var fx := player.effects
	fx.add_mod(&"iron_resolve", 12.0, {"damage_taken": 0.6, "label": "Iron Resolve"})
	fx.add_mod(&"battle_fury", 8.0, {"damage_dealt": 1.2, "label": "Battle Fury"})
	fx.add_mod(&"unbroken", 5.0, {"min_health": true, "label": "Unbroken"})
	fx.add_mod(&"rallied", 6.0, {"label": "Rallied"})
	fx.add_mod(&"slow", 4.0, {"move": 0.7})
	fx.add_mod(&"hex", 9.0, {"damage_dealt": 0.75, "label": "Hexed"})
	fx.poison_left = 14.0
	fx.frost_left = 2.0
	fx.buildup[Effects.Status.BLEED] = 60.0
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.get_region(Rect2i(0, 0, 640, 360)).save_png("user://shots/status_icons.png")
	get_tree().quit()
