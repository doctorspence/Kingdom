extends Node
## Checks sheathing (Z), the armed pace and the second weapon set (X), with real key presses.
## With a window it also saves pictures of each stowed weapon: user://shots/sheathe_*.png
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- sheathe_check

var player: Player
var failures := 0
var _windowed := DisplayServer.get_name() != "headless"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().root.add_child(load("res://levels/sandbox/movement_test.tscn").instantiate())
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	var t := player.tuning
	player.global_position = Vector3(30, 0.05, 30)
	player.reset_physics_interpolation()
	var inv := player.inventory
	inv.load_dict({})
	_wear("item_iron_sword", "main1")
	_wear("item_round_shield", "off1")
	await _frames(5)
	var m := player.model

	_check("starts with the weapon in hand", player.is_armed() and not m.is_sheathed())
	_check("armed pace (%.2f)" % await _pace(), absf(await _pace() - t.armed_speed) < 0.15)
	Input.action_press("move_forward")
	Input.action_press("dodge_sprint")
	await _seconds(1.6)
	_check("shift still sprints with the weapon out (%.2f)" % _speed(), absf(_speed() - t.sprint_speed) < 0.2)
	Input.action_release("dodge_sprint")
	await _seconds(0.8)
	_check("...then back to the armed pace (%.2f)" % _speed(), absf(_speed() - t.armed_speed) < 0.15)
	Input.action_release("move_forward")
	await _seconds(0.4)

	await _press(KEY_Z)
	await _frames(4)
	_check("Z starts putting it away", not player.weapons_out and m.is_putting_away())
	await _seconds(t.sheathe_time + 0.2)
	_check("...sheathed", m.is_sheathed() and not m.is_drawing())
	_check("...sword and shield both out of the hands", not m.is_gripping("r") and not m.is_gripping("l"))
	_check("...standing at ease", m.current_anim() == &"Idle")
	_check("sheathed you run", absf(await _pace() - t.run_speed) < 0.15)
	await _press(KEY_Z)
	await _seconds(t.draw_time + 0.2)
	_check("Z again draws", player.weapons_out and not m.is_sheathed() and m.is_gripping("r") and m.is_gripping("l"))

	# Changing your mind halfway
	await _press(KEY_Z)
	await _frames(8)
	await _press(KEY_Z)
	await _seconds(1.0)
	_check("Z twice quickly ends in hand", player.weapons_out and not m.is_sheathed())

	# An attack and a guard draw at once, also in the middle of sheathing
	for wait in [1.0, 0.1, 0.4]:
		await _press(KEY_Z)
		await _seconds(wait)
		player._buffer(&"light")
		await _frames(3)
		_check("attack %.1f s after sheathing: in hand and swinging" % wait, player.state == Player.State.ATTACK and not m.is_sheathed() and player.weapons_out)
		await _seconds(1.8)
		_check("...and it stays in hand", not m.is_sheathed() and m.is_gripping("r"))
	await _press(KEY_Z)
	await _seconds(1.0)
	Input.action_press("block")
	await _frames(4)
	_check("guarding draws at once", player.is_blocking and not m.is_sheathed())
	await _press(KEY_Z)
	await _frames(4)
	_check("Z does nothing while guarding", player.weapons_out)
	Input.action_release("block")
	await _seconds(0.4)

	# The other weapon set
	await _press(KEY_X)
	await _frames(4)
	_check("X with an empty second set keeps your weapon", inv.active_set == 1 and player.weapon.id != &"weapon_fists")
	_wear("item_hunting_bow", "main2")
	await _press(KEY_X)
	await _frames(4)
	_check("X takes the bow", inv.active_set == 2 and player.weapon.is_bow() and player.shield == null)
	await _seconds(t.draw_time + 0.3)
	_check("...in the left hand", m.bow_in_left() and not m.is_sheathed())
	await _press(KEY_Z)
	await _seconds(1.0)
	await _press(KEY_X)
	await _seconds(t.draw_time + 0.3)
	_check("X from sheathed: sword and shield, drawn", inv.active_set == 1 and player.shield != null and player.weapons_out and not m.is_sheathed())
	player._buffer(&"light")
	await _frames(4)
	await _press(KEY_X)
	await _seconds(0.1)
	_check("X does not cut a swing short", inv.active_set == 1 and player.state == Player.State.ATTACK)
	await _seconds(2.0)

	# Changing gear while sheathed keeps it sheathed; bare hands have nothing to sheathe and run
	await _press(KEY_Z)
	await _seconds(1.0)
	inv.unequip("main1")
	_wear("item_steel_2h_sword", "main1")
	await _frames(4)
	_check("a new weapon goes straight to its place", m.is_sheathed() and m.stow_places["r"] == "back_sword")
	inv.unequip("main1")
	await _press(KEY_Z)
	await _frames(4)
	_check("bare hands: nothing to draw", not player.weapons_out)
	player.weapons_out = true
	_check("bare hands run", absf(await _pace() - t.run_speed) < 0.15)

	if _windowed:
		await _pictures()
	print("sheathe_check: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(mini(failures, 1))


## Every kind of weapon put away, from behind and the side; then the draw and the armed walk in steps.
func _pictures() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var cam := Camera3D.new()
	get_tree().root.add_child(cam)
	cam.fov = 30.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.current = true
	var shots: Array[Image] = []
	for kit in [["iron_sword", "round_shield"], ["iron_sword", "kite_shield"], ["iron_dagger"], ["iron_mace"], ["steel_2h_sword"], ["reaver_greataxe"],
			["knotted_staff"], ["hunting_bow"], ["hartshorn_spear"], ["hartshorn_spear", "iron_shield"], ["iron_sword", "iron_shield"], ["iron_sword", "bronze_shield"], ["iron_sword", "steel_shield"], ["unsworn_longsword", "unsworn_shield"], ["iron_sword", "iron_buckler"]]:
		_kit(kit)
		player.weapons_out = false
		await _seconds(1.0)
		for yaw in [150.0, 250.0]:
			shots.append(await _shot(cam, yaw))
	_sheet(shots, "stowed", 6)
	for kit in [["iron_sword", "round_shield"], ["steel_2h_sword"]]:
		shots = []
		_kit(kit)
		for out in [false, true]:
			player.weapons_out = out
			for i in 6:
				await _frames(5)
				shots.append(await _shot(cam, 40.0))
			await _seconds(0.5)
		_sheet(shots, "draw_" + kit[0], 6)
	_kit(["iron_sword", "round_shield"])
	player.weapons_out = true
	shots = []
	Input.action_press("move_forward")
	await _seconds(1.0)
	for i in 12:
		await _frames(3)
		shots.append(await _shot(cam, 90.0))
	Input.action_release("move_forward")
	_sheet(shots, "walk", 6)


func _kit(ids: Array) -> void:
	player.inventory.load_dict({})
	player.weapons_out = true
	_wear("item_" + ids[0], "main1")
	if ids.size() > 1:
		_wear("item_" + ids[1], "off1")


func _shot(cam: Camera3D, yaw: float) -> Image:
	var a := deg_to_rad(yaw) + player.model.global_rotation.y
	var at := player.get_global_transform_interpolated().origin
	cam.look_at_from_position(at + Vector3(sin(a) * 4.4, 1.3, cos(a) * 4.4), at + Vector3.UP * 1.0)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var w := mini(img.get_width(), int(img.get_height() * 0.75))
	img = img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, img.get_height()))
	img.resize(300, 400)
	return img


func _sheet(shots: Array[Image], n: String, columns: int) -> void:
	var out := Image.create(300 * columns, 400 * ceili(shots.size() / float(columns)), false, Image.FORMAT_RGB8)
	for i in shots.size():
		out.blit_rect(shots[i], Rect2i(0, 0, 300, 400), Vector2i(i % columns * 300, i / columns * 400))
	out.save_png("user://shots/sheathe_%s.png" % n)


func _wear(id: String, slot: String) -> void:
	var it := ItemInstance.make(ItemDB.get_item(StringName(id)), 1, ItemInstance.Rarity.COMMON)
	player.inventory.backpack.add(it)
	var why := player.inventory.equip(it.uid, slot)
	_check("equip %s" % id, why == "")


func _pace() -> float:
	Input.action_press("move_forward")
	await _seconds(1.2)
	var v := _speed()
	Input.action_release("move_forward")
	await _seconds(0.5)
	return v


func _press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(1)


func _speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


func _check(what: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print("ok    " if ok else "FAIL  ", what)


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
