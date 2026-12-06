extends Node
## Pictures of the raised guard with each kind of weapon (not a pass/fail check),
## from the front-side, the side and the game camera. Run through tests/run.gd
## WITHOUT --headless:
##   Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_guard
## Pictures go to user://shots/guard_sheet.png (one row per weapon).

## [row name, main hand item id, off hand item id]
const SETS := [
	["sword", &"item_rusty_sword", &""],
	["greatsword", &"item_executioners_greatsword", &""],
	["mace", &"item_iron_mace", &""],
	["dagger", &"item_iron_dagger", &""],
	["staff", &"item_wooden_staff", &""],
	["bow", &"item_hunting_bow", &""],
	["fists", &"", &""],
	["shield", &"item_rusty_sword", &"item_round_shield"],
]
## Camera offsets from the player (who faces -Z).
const VIEWS := [Vector3(0.9, 1.5, -1.9), Vector3(2.1, 1.4, -0.1), Vector3(0.7, 2.0, 2.2)]
const CELL := Vector2i(360, 420)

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
	for n in get_tree().root.find_children("*", "Hud", true, false):
		(n as CanvasLayer).visible = false
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.fov = 48.0
	var lamp := DirectionalLight3D.new()  # light from the camera, so the pose reads
	cam.add_child(lamp)
	lamp.light_energy = 1.2
	var sheet := Image.create(CELL.x * VIEWS.size(), CELL.y * SETS.size(), false, Image.FORMAT_RGB8)
	for row in SETS.size():
		var spec: Array = SETS[row]
		Input.action_release("block")
		player.inventory.load_dict({})
		for id in [spec[1], spec[2]]:
			if id != &"":
				var it := ItemInstance.make(ItemDB.get_item(id), 1, ItemInstance.Rarity.COMMON)
				player.inventory.backpack.add(it)
				player.inventory.equip(it.uid)
		player._refresh_gear()
		player._apply_look()
		player.global_position = Vector3(0, 0.05, 12)
		player.model.face_instantly(Vector3.FORWARD)
		player.reset_physics_interpolation()
		player.stamina = player.max_stamina()
		await _physics(20)
		Input.action_press("block")
		await _physics(30)
		for col in VIEWS.size():
			player.stamina = player.max_stamina()
			cam.global_position = player.global_position + VIEWS[col]
			cam.look_at(player.global_position + Vector3(0, 1.15, -0.1))
			cam.make_current()
			await _physics(4)
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			var w := img.get_width()
			var h := img.get_height()
			var cw := h * CELL.x / CELL.y
			var crop := img.get_region(Rect2i((w - cw) / 2, 0, cw, h))
			crop.resize(CELL.x, CELL.y)
			sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, CELL), Vector2i(col * CELL.x, row * CELL.y))
		print("guard %s: anim %s, blocking %s" % [spec[0], player.model.current_anim(), player.is_blocking])
	Input.action_release("block")
	sheet.save_png("user://shots/guard_sheet.png")
	get_tree().quit()


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
