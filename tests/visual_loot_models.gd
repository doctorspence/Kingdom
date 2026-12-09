extends Node
## Every item lying on the ground as loot, in rows (not a pass/fail check). Run through
## tests/run.gd WITHOUT --headless:
##   Godot_console.exe --path . --resolution 1600x900 --script res://tests/run.gd -- visual_loot_models
## Pictures go to user://shots/loot_models_<n>.png.

const PER_ROW := 6
const PER_SHOT := 18

var player: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(40)
	player = get_tree().get_first_node_in_group(&"player") as Player
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node3D).global_position = Vector3(60, 0, 60)
	for n in get_tree().root.find_children("*", "Hud", true, false):
		(n as CanvasLayer).visible = false
	player.global_position = Vector3(30, 0.05, 30)
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.fov = 42.0
	var lamp := DirectionalLight3D.new()
	cam.add_child(lamp)
	var ids: Array = []
	for folder in ["weapons", "armor", "consumables", "jewelry"]:
		for f in DirAccess.get_files_at("res://data/items/" + folder):
			if f.ends_with(".tres"):
				ids.append(StringName(f.get_basename()))
	var missing := 0
	var shot := 0
	var origin := Vector3(0, 0, 10)
	for start in range(0, ids.size(), PER_SHOT):
		var batch: Array = ids.slice(start, start + PER_SHOT)
		for i in batch.size():
			var base: ItemData = ItemDB.get_item(batch[i])
			if base == null or preload("res://game/items/loot_model.gd").build(base) == null:
				print("no model: ", batch[i])
				missing += 1
				continue
			var item := ItemDB.make_item(base, 3, 0)
			var at := origin + Vector3((i % PER_ROW - (PER_ROW - 1) * 0.5) * 1.7, 0.0, (i / PER_ROW) * 1.9 - 1.9)
			Loot._spawn_drop(5000 + start + i, item.to_dict(), at, false)
		cam.global_position = origin + Vector3(0, 6.4, 6.2)
		cam.look_at(origin + Vector3(0, 0, 0.1))
		cam.make_current()
		await _frames(20)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/loot_models_%d.png" % shot)
		for i in batch.size():
			Loot._remove_drop(5000 + start + i)
		await _frames(3)
		shot += 1
	print("items: %d, without a model: %d, pictures: %d" % [ids.size(), missing, shot])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
