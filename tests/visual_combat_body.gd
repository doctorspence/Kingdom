extends Node
## Pictures of the player's combat body (combat_body.gd): the dodge roll, the guard
## walk, a blow landing on the shield, a clean hit, and the light / heavy attack
## variants. Not a pass/fail check. Run WITHOUT --headless:
##   Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_combat_body [tag] [sheets]
## `tag` names the files (e.g. "before" / "after"); `sheets` is a comma list of
## roll, guard, block, hit, light, heavy, enemy (default: all).
## Pictures go to user://shots/combat_<sheet>_<tag>.png: one row per case, one column per moment.

const CELL := Vector2i(260, 340)
const COLS := 7

var player: Player
var cam: Camera3D
var anim: AnimationPlayer
var tag := "now"
var sheet: Image
var _row := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		tag = args[1]
	var wanted := ["roll", "guard", "block", "hit", "light", "heavy", "enemy"]
	if args.size() > 2:
		wanted = Array(args[2].split(","))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _physics(40)
	player = get_tree().get_first_node_in_group(&"player") as Player
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node3D).global_position = Vector3(60, 0, 60)
	for n in get_tree().root.find_children("*", "Hud", true, false):
		(n as CanvasLayer).visible = false
	cam = Camera3D.new()
	scene.add_child(cam)
	cam.fov = 40.0
	var lamp := DirectionalLight3D.new()
	cam.add_child(lamp)
	lamp.light_energy = 1.1
	anim = player.model._anim
	await _equip([&"item_rusty_sword", &"item_round_shield"])
	player.set_physics_process(false)  # the test drives the model itself
	for s in wanted:
		match s:
			"roll": await _roll_sheet()
			"guard": await _guard_sheet()
			"block": await _block_sheet()
			"hit": await _hit_sheet()
			"light": await _attack_sheet("light", [&"ual2/Sword_Regular_A", &"ual2/Sword_Regular_B", &"ual2/Sword_Regular_C"])
			"heavy": await _attack_sheet("heavy", [&"ual2/Sword_Heavy_Combo"])
			"enemy": await _enemy_sheet()
	get_tree().quit()


# --- Sheets -------------------------------------------------------------------

func _roll_sheet() -> void:
	_begin(2)
	var clip := CharacterModel.ANIM_ROLL
	var span := player.model.anim_length(clip) * player.model.roll_anim_portion
	for view in [Vector3(3.2, 1.0, 0.0), Vector3(1.8, 1.4, 2.6)]:
		_place()
		player.model.play_roll(0.6)
		anim.stop()
		anim.play(clip, 0.0)
		for c in COLS:
			var t := span * float(c) / float(COLS - 1)
			await _still_at(clip, t, 2)
			# the roll travels 3.5 m: follow it as the game does
			var along := 3.5 * (1.0 - pow(1.0 - float(c) / float(COLS - 1), 2.0))
			player.global_position = Vector3(0, 0.05, 12 + along)
			await _shot(c, view, Vector3(0, 0.6, 0))
		_row += 1
	print("roll clip %.2f s, shown %.2f s" % [player.model.anim_length(clip), span])
	_save("roll")


func _guard_sheet() -> void:
	_begin(3)
	# [name, velocity (character faces +z)]
	for spec in [["strafe", Vector3(-0.53, 0, 0)], ["forward", Vector3(0, 0, 0.98)], ["back", Vector3(0, 0, -0.68)]]:
		_place()
		player.model.play(CharacterModel.ANIM_BLOCK, 0.0)
		var v: Vector3 = spec[1]
		for i in 70:  # settle into the walk
			await _move(v)
		for c in COLS:
			for i in 9:
				await _move(v)
			await _shot(c, Vector3(2.4, 1.3, 2.0), Vector3(0, 1.0, 0))
		_row += 1
	_save("guard")


func _block_sheet() -> void:
	_begin(2)
	for strength in [0.6, 1.0]:
		_place()
		player.model.play(CharacterModel.ANIM_BLOCK, 0.0)
		await _physics(30)
		_react(Vector3.FORWARD, strength, &"block")  # the blow pushes toward -z (the character's back)
		var times := [0.0, 0.04, 0.08, 0.14, 0.22, 0.34, 0.55]
		var waited := 0.0
		for c in COLS:
			while waited < times[c] - 0.001:
				await get_tree().physics_frame
				waited += 1.0 / Engine.physics_ticks_per_second
			await _shot(c, Vector3(2.2, 1.3, 2.4), Vector3(0, 1.1, 0), false)
			var sk: Skeleton3D = player.model._skeleton
			var hl := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_l")).origin
			var hd := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin
			var cb: Object = player.model._combat_body
			print("block s=%.1f t=%.2f arm %s pitch %s head %s" % [strength, times[c], cb.get(&"_arm"), cb.get(&"_pitch"), cb.get(&"_head")])
			waited += 1.0 / Engine.physics_ticks_per_second  # _shot waits one frame
		_row += 1
	_save("block")


func _hit_sheet() -> void:
	_begin(3)
	# [blow pushes toward (character space: +z forward, +x the character's left), strength]
	for spec in [[Vector3(0, 0, -1), 1.0], [Vector3(1, 0, -0.3), 1.0], [Vector3(-1, 0, -0.3), 0.6]]:
		_place()
		player.model.play(player.model.idle_anim, 0.0)
		await _physics(20)
		_react(spec[0], spec[1], &"flesh")
		var times := [0.0, 0.04, 0.08, 0.14, 0.22, 0.34, 0.55]
		var waited := 0.0
		for c in COLS:
			while waited < times[c] - 0.001:
				await get_tree().physics_frame
				waited += 1.0 / Engine.physics_ticks_per_second
			await _shot(c, Vector3(1.6, 1.4, 2.6), Vector3(0, 1.1, 0), false)
			waited += 1.0 / Engine.physics_ticks_per_second
		_row += 1
	_save("hit")


func _attack_sheet(sheet_name: String, clips: Array) -> void:
	var variants := 3
	_begin(clips.size() * variants)
	for clip: StringName in clips:
		var length := minf(player.model.anim_length(clip), 1.1)  # the heavy only plays its first second
		for v in variants:
			_place()
			player.model._combat_body.set(&"force_variant", v)
			player.model.play(clip, 0.0, 1.0, true)
			anim.stop()
			anim.play(clip, 0.0)
			for c in COLS:
				var t := length * (0.04 + 0.9 * float(c) / float(COLS - 1))
				await _still_at(clip, t, 2)
				await _shot(c, Vector3(1.9, 1.5, 2.7), Vector3(0, 1.0, 0.3))
			_row += 1
		print("%s %.2f s" % [clip, length])
	player.model._combat_body.set(&"force_variant", -1)
	_save(sheet_name)


# --- Helpers ------------------------------------------------------------------

func _equip(ids: Array) -> void:
	player.inventory.load_dict({})
	for id in ids:
		var it := ItemInstance.make(ItemDB.get_item(id), 1, ItemInstance.Rarity.COMMON)
		player.inventory.backpack.add(it)
		player.inventory.equip(it.uid)
	player._refresh_gear()
	player._apply_look()
	await _physics(10)


func _place() -> void:
	player.global_position = Vector3(0, 0.05, 12)
	player.model.face_instantly(Vector3.BACK)  # +z
	player.reset_physics_interpolation()


func _react(dir_local: Vector3, strength: float, kind: StringName) -> void:
	if player.model.has_method(&"react"):
		var world := player.model.global_basis * dir_local
		player.model.call(&"react", world, strength, kind)


## Move the body by `v` (world, m/s) for one physics frame, as the game would.
func _move(v: Vector3) -> void:
	player.global_position += v / Engine.physics_ticks_per_second
	await get_tree().physics_frame


## Hold `clip` still at `t` (seconds) for a few frames.
func _still_at(clip: StringName, t: float, frames: int) -> void:
	if anim.current_animation != clip:
		anim.play(clip, 0.0)
	anim.seek(t, true)
	anim.speed_scale = 0.0
	await _physics(frames)


func _begin(rows: int) -> void:
	_row = 0
	sheet = Image.create(CELL.x * COLS, CELL.y * rows, false, Image.FORMAT_RGB8)


func _shot(col: int, view: Vector3, look: Vector3, wait := true) -> void:
	var at := player.global_position
	cam.global_position = at + view
	cam.look_at(at + look)
	cam.make_current()
	if wait:
		await _physics(1)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var w := img.get_width()
	var h := img.get_height()
	var cw := h * CELL.x / CELL.y
	var crop := img.get_region(Rect2i((w - cw) / 2, 0, cw, h))
	crop.resize(CELL.x, CELL.y)
	sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, CELL), Vector2i(col * CELL.x, _row * CELL.y))


func _save(sheet_name: String) -> void:
	var path := "user://shots/combat_%s_%s.png" % [sheet_name, tag]
	sheet.save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))
	anim.speed_scale = 1.0


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## An enemy struck from the front, its left and its right (as _show_hit does it on every screen).
func _enemy_sheet() -> void:
	var enemies := get_tree().get_nodes_in_group(&"enemies")
	if enemies.is_empty():
		return
	var enemy := enemies[0] as Enemy
	enemy.set_physics_process(false)
	enemy.set_process(false)
	_begin(3)
	# where the blow comes from, in the enemy's space (+z its front, +x its left)
	for from in [Vector3(0, 0, 1.5), Vector3(1.5, 0, 0.4), Vector3(-1.5, 0, 0.4)]:
		enemy.global_position = Vector3(0, 0.05, 12)
		enemy.model.face_instantly(Vector3.BACK)
		enemy.reset_physics_interpolation()
		enemy.model.play(enemy.model.idle_anim, 0.0)
		await _physics(20)
		enemy._show_hit(22.0, false, enemy.global_position + enemy.model.global_basis * from)
		var times := [0.0, 0.04, 0.08, 0.14, 0.22, 0.34, 0.55]
		var waited := 0.0
		for c in COLS:
			while waited < times[c] - 0.001:
				await get_tree().physics_frame
				waited += 1.0 / Engine.physics_ticks_per_second
			await _shot_of(enemy, c, Vector3(1.6, 1.4, 2.6), Vector3(0, 1.1, 0))
			waited += 1.0 / Engine.physics_ticks_per_second
		_row += 1
	enemy.global_position = Vector3(60, 0, 60)
	_save("enemy")


func _shot_of(who: Node3D, col: int, view: Vector3, look: Vector3) -> void:
	var at := who.global_position
	cam.global_position = at + view
	cam.look_at(at + look)
	cam.make_current()
	if col == 0:
		await RenderingServer.frame_post_draw  # the camera has only just moved
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var cw := img.get_height() * CELL.x / CELL.y
	var crop := img.get_region(Rect2i((img.get_width() - cw) / 2, 0, cw, img.get_height()))
	crop.resize(CELL.x, CELL.y)
	sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, CELL), Vector2i(col * CELL.x, _row * CELL.y))
