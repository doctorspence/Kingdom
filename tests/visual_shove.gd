extends Node
## Pictures of Shield Bash's shove (guard_shove.gd), not a pass/fail check. Run WITHOUT --headless:
##   Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_shove
## Pictures go to user://shots/shove_sheet.png: one row per loadout, one column per
## moment of the clip (guard, gather, shove, held, returning), seen from the side.

## [row name, main hand item id, off hand item id]
const SETS := [
	["shield", &"item_rusty_sword", &"item_round_shield"],
	["sword", &"item_rusty_sword", &""],
	["greatsword", &"item_executioners_greatsword", &""],
]
const TIMES := [0.0, 0.07, 0.16, 0.28, 0.5]
const VIEWS := [Vector3(2.3, 1.4, -0.6), Vector3(1.2, 1.6, -2.2)]
const CELL := Vector2i(300, 380)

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
	cam.fov = 46.0
	var lamp := DirectionalLight3D.new()
	cam.add_child(lamp)
	lamp.light_energy = 1.2
	var rows := SETS.size() * VIEWS.size()
	var sheet := Image.create(CELL.x * TIMES.size(), CELL.y * rows, false, Image.FORMAT_RGB8)
	var anim: AnimationPlayer = player.model._anim
	for si in SETS.size():
		var spec: Array = SETS[si]
		player.set_physics_process(true)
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
		await _physics(20)
		player.set_physics_process(false)  # nothing else changes the clip
		player.model.play(&"cut/Guard_Shove", 0.0, 1.0, true)
		for vi in VIEWS.size():
			for ti in TIMES.size():
				anim.seek(TIMES[ti], true)
				anim.speed_scale = 0.0
				cam.global_position = player.global_position + VIEWS[vi]
				cam.look_at(player.global_position + Vector3(0, 1.1, -0.4))
				cam.make_current()
				await _physics(3)
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				var w := img.get_width()
				var h := img.get_height()
				var cw := h * CELL.x / CELL.y
				var crop := img.get_region(Rect2i((w - cw) / 2, 0, cw, h))
				crop.resize(CELL.x, CELL.y)
				sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, CELL), Vector2i(ti * CELL.x, (si * VIEWS.size() + vi) * CELL.y))
		print("shove %s: anim %s, style %s" % [spec[0], anim.current_animation, player.model.guard_style])
		anim.speed_scale = 1.0
	sheet.save_png("user://shots/shove_sheet.png")
	get_tree().quit()


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
