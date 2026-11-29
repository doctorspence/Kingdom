extends Node
## A picture of the new enemies of Highcrown and the Sallow Mire side by side
## (CASTLE_SWAMP_PLAN.md), in the combat test arena. Not a pass/fail check. Windowed.
##   Godot --path . --resolution 1600x700 --script res://tests/run.gd -- visual_new_enemies
## Saves user://shots/new_enemies_castle.png and new_enemies_mire.png.

const CASTLE := ["wk_recruit", "zealot", "wk_crossbowman", "wk_acolyte", "wk_sergeant", "wk_executioner", "wk_inquisitor", "wk_templar"]
const MIRE := ["bandit_sword", "da_raider", "bandit_archer", "da_shaman", "da_blackguard", "da_berserker", "da_blood_cultist", "da_plague_brute"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	Net.host_game()
	for i in 90:
		await get_tree().process_frame
	var world := get_tree().current_scene
	var p := get_tree().get_first_node_in_group(&"local_player") as Node3D
	p.global_position = Vector3(0, 0.2, 80)  # far away, so nobody starts a fight
	var cam := Camera3D.new()
	world.add_child(cam)
	for row: Array in [["castle", CASTLE], ["mire", MIRE]]:
		var made: Array[Node] = []
		var names: Array = row[1]
		for i in names.size():
			var e: Node3D = (load("res://game/enemies/%s.tscn" % names[i]) as PackedScene).instantiate()
			e.name = "Show%d" % i
			e.position = Vector3((i - (names.size() - 1) * 0.5) * 2.3, 0.1, -30)
			e.rotation.y = PI
			world.add_child(e)
			made.append(e)
		cam.global_position = Vector3(0, 2.1, -30 + 10.5)
		cam.look_at(Vector3(0, 1.1, -30))
		cam.make_current()
		for k in 60:
			await get_tree().process_frame
		for e in made:
			(e as Node3D).rotation.y = PI  # face the camera
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var w := img.get_width()
		var h := img.get_height()
		var crop := img.get_region(Rect2i(int(w * 0.27), int(h * 0.38), int(w * 0.46), int(h * 0.24)))
		crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_LANCZOS)
		crop.save_png("user://shots/new_enemies_%s.png" % row[0])
		for e in made:
			e.queue_free()
		await get_tree().process_frame
	get_tree().quit()
