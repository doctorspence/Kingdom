extends Node
## The Executioner's Axe: the item, its numbers, its 2% drop from the Executioner in the Vale, and
## a player guarding and swinging with it. With a folder, saves a picture sheet (needs a window).
##   Godot_console --path . --script res://tests/run.gd -- executioners_axe_check [folder]

const VIEWS := [Vector3(1.5, 1.7, -3.0), Vector3(3.4, 1.6, -0.6), Vector3(0.9, 2.2, 3.4)]
const CELL := Vector2i(420, 420)

var _fails := 0
var _cam: Camera3D
var _rows: Array[Image] = []
var _hold: Object
var _ticks := 0
var _held_ticks := 0
var _worst := 0.0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	print("executioners_axe_check")
	var args := OS.get_cmdline_user_args()
	var out := args[1] if args.size() > 1 else ""
	var item := ItemDB.get_item(&"item_executioners_axe")
	_ok(item != null and item.weapon != null, "the item exists")
	if item == null or item.weapon == null:
		return _end()
	var w := item.weapon
	var steel := ItemDB.get_item(&"item_steel_2h_sword").weapon
	_ok(w.two_handed and item.slot == ItemData.Slot.TWO_HAND, "two-handed")
	_ok(item.icon != null, "it has an inventory picture")
	_ok(item.min_rarity == ItemInstance.Rarity.LEGENDARY, "a unique: Legendary, never in the general loot")
	_ok(w.damage > steel.damage, "hits harder than the steel two-hander (%d vs %d)" % [int(w.damage), int(steel.damage)])
	_ok(w.status == Effects.Status.BLEED and w.status_amount > 0.0, "it makes them bleed")
	_ok(w.visual_scene == load("res://assets/characters/bandit/BD_headsman_axe.scn"), "it is the very axe he carries")

	var loot := ItemDB.enemy_loot(&"enemy_headsman")
	var rng := RandomNumberGenerator.new()
	rng.seed = 61226
	var n := 20000
	var axes := 0
	var swords := 0
	var legendary := true
	for i in n:
		for it: ItemInstance in ItemDB.roll_enemy(loot, rng).items:
			if it.base.id == &"item_executioners_axe":
				axes += 1
				legendary = legendary and it.rarity == ItemInstance.Rarity.LEGENDARY
			elif it.base.weapon != null:
				swords += 1
	_ok(absf(axes / float(n) - 0.02) < 0.004, "he drops it about 2%% of the time (%.2f%%)" % (100.0 * axes / n))
	_ok(legendary, "...always Legendary")
	_ok(swords == 0, "...and no weapon he doesn't carry (%d)" % swords)

	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _physics(40)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node3D).global_position = Vector3(60, 0, 60)
	for c in get_tree().root.find_children("*", "Hud", true, false):
		(c as CanvasLayer).visible = false
	_cam = Camera3D.new()
	_cam.fov = 48.0
	scene.add_child(_cam)
	var lamp := DirectionalLight3D.new()
	_cam.add_child(lamp)
	p.inventory.load_dict({})
	var got := ItemInstance.make(item, 14, ItemInstance.Rarity.LEGENDARY)
	p.inventory.backpack.add(got)
	p.inventory.equip(got.uid)
	p._refresh_gear()
	p._apply_look()
	p.global_position = Vector3(0, 0.05, 12)
	p.model.face_instantly(Vector3.FORWARD)
	p.reset_physics_interpolation()
	await _physics(30)
	_ok(p.weapon == w, "a player can equip it")
	_ok(w.both_hands_always, "it is held in both hands all the time")
	_hold = p.model.get(&"_two_hand_hold")
	get_tree().physics_frame.connect(_measure)
	await _row(p, out)
	p.stamina = p.max_stamina()
	Input.action_press("block")
	await _physics(30)
	_ok(p.is_blocking, "...and guard with it")
	await _row(p, out)
	Input.action_release("block")
	await _physics(30)
	_report("standing and guarding")
	for move: Array in [["running", "", 0.8], ["sprinting", "dodge_sprint", 0.9], ["rolling", "dodge_sprint", 0.25]]:
		p.stamina = p.max_stamina()
		p.global_position = Vector3(0, 0.05, 12)
		Input.action_press("move_forward")
		if move[1] != "" and InputMap.has_action(move[1]):
			Input.action_press(move[1])
			if move[0] == "rolling":
				await _physics(3)
				Input.action_release("dodge_sprint")
		await _physics(int(float(move[2]) * 60.0))
		print("  (%s: clip %s)" % [move[0], p.model.current_anim()])
		await _row(p, out, true)
		Input.action_release("move_forward")
		if move[1] != "" and InputMap.has_action(move[1]):
			Input.action_release(move[1])
		await _physics(50)
		_report(move[0])
	for kind: StringName in [&"light", &"heavy"]:
		p.stamina = p.max_stamina()
		var before := p.stamina
		p._buffer(kind)
		var a: AttackData = w.heavy if kind == &"heavy" else w.light_combo[0]
		# the time of the blow, a little into the swing
		await _physics(int((a.hit_start + 0.05) / a.anim_speed * 60.0) + 2)
		_ok(p.stamina < before, "...and swing it (%s)" % kind)
		await _row(p, out, true)
		await _physics(100)
		_report("a %s swing" % kind)
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		var sheet := Image.create(CELL.x * VIEWS.size(), CELL.y * _rows.size(), false, Image.FORMAT_RGB8)
		for i in _rows.size():
			sheet.blit_rect(_rows[i], Rect2i(Vector2i.ZERO, _rows[i].get_size()), Vector2i(0, i * CELL.y))
		sheet.save_png(out.path_join("axe_in_hand.png"))
	_end()


## Every tick: is the left hand on the haft?
func _measure() -> void:
	_ticks += 1
	if _hold.get(&"holding"):
		_held_ticks += 1
		_worst = maxf(_worst, _hold.get(&"miss"))


func _report(what: String) -> void:
	_ok(_held_ticks >= _ticks - 14 and _worst < 0.012, "both hands on the haft: %s (%d of %d moments, off by %.3f at worst)" % [what, _held_ticks, _ticks, _worst])
	_ticks = 0
	_held_ticks = 0
	_worst = 0.0


## One row of the sheet: the same moment from each view (the game is held still for a swing).
func _row(p: Player, out: String, hold := false) -> void:
	if out == "":
		return
	var row := Image.create(CELL.x * VIEWS.size(), CELL.y, false, Image.FORMAT_RGB8)
	if hold:
		Engine.time_scale = 0.001
	for i in VIEWS.size():
		_cam.look_at_from_position(p.global_position + VIEWS[i], p.global_position + Vector3(0, 1.2, -0.2))
		_cam.make_current()
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var h := img.get_height()
		img = img.get_region(Rect2i((img.get_width() - h) / 2, 0, h, h))
		img.resize(CELL.x, CELL.y)
		row.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(i * CELL.x, 0))
	Engine.time_scale = 1.0
	_rows.append(row)


func _end() -> void:
	print("executioners_axe_check: %s (%d failures)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails else 0)
