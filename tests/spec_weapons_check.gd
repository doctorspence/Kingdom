extends Node
## The tier 2 weapons of the Martial's four paths (assets/equipment/eq_spec_weapons.gd): their numbers
## and rules, then a player holding, guarding with and swinging each one.
##   Godot_console --headless --path . --script res://tests/run.gd -- spec_weapons_check
## With a folder and a path id (subclass_knight ...), saves a picture sheet of that path (needs a window).

const PATHS := {
	&"subclass_knight": [&"item_unsworn_longsword", &"item_unsworn_shield", &"item_unsworn_greatsword"],
	&"subclass_warrior": [&"item_reaver_greataxe", &"item_reaver_axe", &"item_reaver_maul"],
	&"subclass_ranger": [&"item_hartshorn_longbow", &"item_hartshorn_shortbow", &"item_hartshorn_spear"],
	&"subclass_rogue": [&"item_sootsteel_dagger", &"item_sootsteel_hooked_knife", &"item_sootsteel_shortsword"],
}
## The tier 1 weapon each one is a step up from.
const BETTER_THAN := {
	&"item_unsworn_longsword": &"item_steel_sword", &"item_unsworn_greatsword": &"item_steel_2h_sword",
	&"item_reaver_greataxe": &"item_steel_2h_sword", &"item_reaver_maul": &"item_steel_2h_sword", &"item_reaver_axe": &"item_steel_mace",
	&"item_hartshorn_longbow": &"item_steel_bow", &"item_hartshorn_spear": &"item_boar_spear",
	&"item_sootsteel_dagger": &"item_steel_dagger",
}
const CELL := Vector2i(400, 420)

var _fails := 0
var _cam: Camera3D
var _cells: Array[Image] = []
var _out := ""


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
	print("spec_weapons_check")
	var args := OS.get_cmdline_user_args()
	_out = args[1] if args.size() > 1 else ""
	var only := StringName(args[2]) if args.size() > 2 else &""
	_rules()
	await _in_hand(only)
	print("spec_weapons_check: ", "PASS" if _fails == 0 else "%d FAILED" % _fails)
	get_tree().quit(1 if _fails else 0)


func _rules() -> void:
	for path: StringName in PATHS:
		for id: StringName in PATHS[path]:
			var it := ItemDB.get_item(id)
			_ok(it != null and (it.weapon != null or it.shield != null), "%s exists" % id)
			if it == null:
				continue
			_ok(it.made_for == path and it.made_for_text() != "" and it.icon != null and it.required_level == 12, "...%s, with a picture, level 12" % it.made_for_text())
			if BETTER_THAN.has(id):
				var old := ItemDB.get_item(BETTER_THAN[id]).weapon
				_ok(it.weapon.damage > old.damage, "...hits harder than %s (%d vs %d)" % [old.display_name, it.weapon.damage, old.damage])
	var axe := ItemDB.get_item(&"item_reaver_greataxe").weapon
	var maul := ItemDB.get_item(&"item_reaver_maul").weapon
	_ok(axe.damage < ItemDB.get_item(&"item_executioners_axe").weapon.damage, "the Executioner's Axe is still the hardest hitter")
	_ok(axe.status == Effects.Status.BLEED and maul.status == Effects.Status.NONE and maul.armor_pierce > 0.0, "the greataxe bleeds, the maul breaks armor")
	_ok(ItemDB.get_item(&"item_sootsteel_hooked_knife").weapon.status == Effects.Status.POISON, "the hooked knife poisons")
	_ok(ItemDB.get_item(&"item_unsworn_shield").shield.stamina_per_damage < ItemDB.get_item(&"item_steel_shield").shield.stamina_per_damage, "the shield is sturdier than steel")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var stray := 0
	for i in 3000:
		for b: ItemData in ItemDB._general_pool(rng):
			if b.made_for != &"":
				stray += 1
		if stray > 0 or i > 60:
			break
	_ok(stray == 0, "none of them turn up in random loot or shop stock")


func _in_hand(only: StringName) -> void:
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _physics(30)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node3D).global_position = Vector3(60, 0, 60)
	for c in get_tree().root.find_children("*", "Hud", true, false):
		(c as CanvasLayer).visible = false
	_cam = Camera3D.new()
	_cam.fov = 46.0
	scene.add_child(_cam)
	var lamp := DirectionalLight3D.new()
	_cam.add_child(lamp)
	if only == &"":
		var menu: Node = load("res://game/player/playtest_menu.gd").new()
		p.add_child(menu)
		for path: StringName in PATHS:
			p.inventory.load_dict({})
			menu.call(&"_give", path)
			var got_all := true
			for id: StringName in PATHS[path]:
				got_all = got_all and p.inventory.backpack.items.values().any(func(i: ItemInstance) -> bool: return i.base.id == id)
			_ok(got_all, "the F12 test menu hands out everything for %s" % path)
		menu.queue_free()
	for path: StringName in PATHS:
		if only != &"" and path != only:
			continue
		for id: StringName in PATHS[path]:
			var item := ItemDB.get_item(id)
			var set_ids: Array[StringName] = [id]
			if item.shield:
				set_ids = [&"item_unsworn_longsword", id]
			p.inventory.load_dict({})
			for one in set_ids:
				var got := ItemInstance.make(ItemDB.get_item(one), 12, ItemInstance.Rarity.COMMON)
				p.inventory.add_item(got)
				_ok(p.inventory.equip(got.uid) == "", "a player can equip %s" % one)
			p._refresh_gear()
			p._apply_look()
			p.global_position = Vector3(0, 0.05, 12)
			p.model.face_instantly(Vector3.FORWARD)
			p.reset_physics_interpolation()
			await _physics(24)
			_ok(p.shield != null if item.shield else p.weapon.id == item.weapon.id, "...and it is in their hand")
			await _shot(p, Vector3(1.5, 1.5, -2.7))
			await _shot(p, Vector3(1.2, 1.9, 3.0))
			p.stamina = p.max_stamina()
			Input.action_press("block")
			await _physics(24)
			_ok(p.is_blocking, "...guard")
			await _shot(p, Vector3(1.2, 1.5, -2.7))
			Input.action_release("block")
			await _physics(14)
			p.stamina = p.max_stamina()
			var before := p.stamina
			p._buffer(&"light")
			var a: AttackData = p.weapon.light_combo[0]
			await _physics(int((a.hit_start + 0.04) / a.anim_speed * 60.0) + 2)
			_ok(p.stamina < before, "...and attack")
			await _shot(p, Vector3(2.6, 1.8, -1.9))
			await _physics(60)
	if _out != "":
		DirAccess.make_dir_recursive_absolute(_out)
		var rows := _cells.size() / 4
		var sheet := Image.create(CELL.x * 4, CELL.y * rows, false, Image.FORMAT_RGB8)
		for i in _cells.size():
			sheet.blit_rect(_cells[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % 4 * CELL.x, i / 4 * CELL.y))
		sheet.save_png(_out.path_join("%s.png" % (only if only != &"" else &"all")))


## Freeze the moment and photograph it from `at` (offset from the player).
func _shot(p: Player, at: Vector3) -> void:
	if _out == "":
		return
	get_tree().paused = true
	_cam.global_position = p.global_position + at
	_cam.look_at(p.global_position + Vector3(0, 1.15, 0))
	_cam.reset_physics_interpolation()
	_cam.make_current()
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var h := img.get_height()
	var w := h * CELL.x / CELL.y
	var cut := img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, h))
	cut.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	_cells.append(cut)
	get_tree().paused = false
