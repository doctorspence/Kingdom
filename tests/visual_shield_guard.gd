extends Node
## Pictures of a blow landing on a raised shield, frame by frame (not a pass/fail
## check): before it, through the blow, and back to the guard, for the player and two
## shield carrying enemies. Run through tests/run.gd WITHOUT --headless:
##   Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_shield_guard
## Pictures go to user://shots/shield_guard.png (one row each; time runs left to right).

## Physics frames after the blow for each column (-1 = before it).
const AT := [-1, 2, 7, 12, 20, 40]
const CELL := Vector2i(280, 360)

var player: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _physics(40)
	player = get_tree().get_first_node_in_group(&"player") as Player
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node3D).global_position = Vector3(60, 0, 60)
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	for n in get_tree().root.find_children("*", "Hud", true, false):
		(n as CanvasLayer).visible = false
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.fov = 48.0
	var lamp := DirectionalLight3D.new()
	cam.add_child(lamp)
	lamp.light_energy = 1.2

	var rows := ["player", "zealot", "bandit_sword"]
	var sheet := Image.create(CELL.x * AT.size(), CELL.y * rows.size(), false, Image.FORMAT_RGB8)
	player.inventory.load_dict({})
	for id in [&"item_rusty_sword", &"item_round_shield"]:
		var it := ItemInstance.make(ItemDB.get_item(id), 1, ItemInstance.Rarity.COMMON)
		player.inventory.backpack.add(it)
		player.inventory.equip(it.uid)
	player._refresh_gear()
	player._apply_look()
	for row in rows.size():
		var body: Node3D = player
		var model: CharacterModel = player.model
		if rows[row] != "player":
			player.global_position = Vector3(60, 0.05, -60)
			var e := (load("res://game/enemies/%s.tscn" % rows[row]) as PackedScene).instantiate() as Enemy
			e.position = Vector3(0, 0.05, 12)
			scene.add_child(e)
			e.process_mode = Node.PROCESS_MODE_DISABLED
			e.model.process_mode = Node.PROCESS_MODE_ALWAYS
			body = e
			model = e.model
		else:
			player.global_position = Vector3(0, 0.05, 12)
		player.reset_physics_interpolation()
		await _physics(3)
		model.face_instantly(Vector3.FORWARD)
		model.sheathe(false)
		# the player's own game drives its model, so it is held still for the picture
		body.set_physics_process(false)
		model.play(CharacterModel.ANIM_BLOCK, 0.08)
		await _physics(30)
		cam.global_position = body.global_position + Vector3(2.5, 1.5, -1.0)
		cam.look_at(body.global_position + Vector3(0, 1.15, -0.15))
		cam.make_current()
		await _physics(4)
		var frame := 0
		for col in AT.size():
			if AT[col] >= 0:
				if frame == 0:
					model.play(CharacterModel.ANIM_BLOCK_HIT, 0.04, 1.6, true)
				# the player and enemies return to the guard after the blow
				while frame < AT[col]:
					await get_tree().physics_frame
					frame += 1
					if frame == 24:
						model.play(CharacterModel.ANIM_BLOCK, 0.1)
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			var cw := img.get_height() * CELL.x / CELL.y
			var crop := img.get_region(Rect2i((img.get_width() - cw) / 2, 0, cw, img.get_height()))
			crop.resize(CELL.x, CELL.y)
			sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, CELL), Vector2i(col * CELL.x, row * CELL.y))
		print("%s: guard '%s', gripping shield %s" % [rows[row], model.guard_style, model.is_gripping("l")])
		if body != player:
			body.queue_free()
			await _physics(2)
	sheet.save_png("user://shots/shield_guard.png")
	get_tree().quit()


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
