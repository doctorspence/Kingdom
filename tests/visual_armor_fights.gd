extends Node
## The Martial in given armor, really fighting: every kind of weapon against real enemies, pressing the player's own buttons
## (combo, heavy, charged, guard, roll, sprint and jump attacks, taking blows). Not a pass/fail check.
## Run WITHOUT --headless:
##   Godot_console.exe --path . --resolution 960x720 --script res://tests/run.gd -- visual_armor_fights <tag> <armor+armor+...> <weapon[+shield]:enemy> ...
## "none" for the armor = the class's own clothes. KINGDOM_CLASS = another class than the Martial (class_lamplighter, class_bulwark).
## Pictures: user://shots/fight_<tag>_<n>.png. The bones of every drawn frame: user://shots/fight_<tag>_<n>.bin (65 x 12 floats a frame),
## for tools/martial/plate/stretch.py, which looks for torn or stretched armor in all of them.

const CELL := Vector2i(300, 380)

var player: Player
var cam: Camera3D
var enemy: Enemy
var _arena: Node
var _cells: Array[Image] = []
var _bones := PackedFloat32Array()
var _side := 1.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var args := OS.get_cmdline_user_args()
	var tag := args[1]
	var id_ := OS.get_environment("KINGDOM_CLASS") if OS.get_environment("KINGDOM_CLASS") != "" else "class_headsman"
	get_tree().root.get_node("Net").set(&"character", {"class": id_, "class_id": id_})
	_arena = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(_arena)
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	if player.stats.class_data.id != StringName(id_):
		player._set_class(load("res://data/classes/%s.tres" % id_))
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.remove_from_group(&"enemies")
		e.queue_free()
	player.stats.set_level(12)
	for id in (args[2].split("+") if args[2] != "none" else PackedStringArray()):
		_wear("item_" + id)
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_arena.add_child(cam)
	cam.make_current()
	for l in [[Vector3(-25, 40, 0), 0.9], [Vector3(-20, -120, 0), 0.7]]:   # the arena is dim: light from both sides
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = l[0]
		lamp.light_energy = l[1]
		_arena.add_child(lamp)
	for hud in get_tree().root.find_children("*", "Hud", true, false):
		hud.visible = false
	var sk: Skeleton3D = player.model._skeleton
	sk.skeleton_updated.connect(_note_bones.bind(sk))
	for n in range(3, args.size()):
		var parts := args[n].split(":")
		player.inventory.unequip("off1")
		for id in parts[0].split("+"):
			_wear("item_" + id)
		await _fight(parts[1])
		_save("user://shots/fight_%s_%d" % [tag, n - 3])
		print("fought %s | in hand: %s | state ok" % [args[n], player.weapon.id])
	get_tree().quit()


func _wear(id: String) -> void:
	var base := ItemDB.get_item(StringName(id))
	if base == null:
		print("NO ITEM ", id)
		return
	var it := ItemDB.make_item(base, 10, 0)
	player.inventory.backpack.add(it)
	var slot := ""
	if it.base.slot in [ItemData.Slot.MAIN_HAND, ItemData.Slot.TWO_HAND]:
		slot = "main1"
	elif it.base.slot == ItemData.Slot.OFF_HAND:
		slot = "off1"
	var err := player.inventory.equip(it.uid, slot)
	if err != "":
		print("NOT WORN %s: %s" % [id, err])


func _note_bones(sk: Skeleton3D) -> void:
	for i in sk.get_bone_count():
		var p := sk.get_bone_global_pose(i)
		_bones.append_array([p.basis.x.x, p.basis.y.x, p.basis.z.x, p.origin.x, p.basis.x.y, p.basis.y.y, p.basis.z.y, p.origin.y, p.basis.x.z, p.basis.y.z, p.basis.z.z, p.origin.z])


func _fight(kind: String) -> void:
	player.global_position = Vector3(0, 0.05, 0)
	player.reset_physics_interpolation()
	enemy = (load("res://game/enemies/%s.tscn" % kind) as PackedScene).instantiate() as Enemy
	enemy.position = Vector3(0, 0, -2.2)
	_arena.add_child(enemy, true)
	await _frames(25)
	enemy._aggro(player, false)
	_bones.clear()
	# three light blows, one after another
	_face()
	for i in 3:
		await _tap("light_attack")
		await _film(26, 9)
	await _film(24, 24)
	# a heavy and a charged heavy
	_side = -1.0
	_face()
	await _tap("heavy_attack")
	await _film(72, 18)
	_face()
	_send("heavy_attack", true)
	await _film(60, 30)
	_send("heavy_attack", false)
	await _film(36, 18)
	# behind the guard while it strikes, then taking blows
	_side = 1.0
	_face()
	_send("block", true)
	await _film(100, 50)
	_send("block", false)
	await _film(70, 35, false)
	# a roll, a run into a blow, a leap into a blow
	_side = -1.0
	Input.action_press("move_right")
	await _tap("dodge_sprint")
	await _film(40, 10)
	Input.action_release("move_right")
	Input.action_press("move_forward")
	_send("dodge_sprint", true)
	await _film(40, 20)
	await _tap("light_attack")
	await _film(30, 15)
	_send("dodge_sprint", false)
	await _tap("jump")
	await _film(12, 12)
	await _tap("light_attack")
	await _film(36, 12)
	Input.action_release("move_forward")
	await _film(30, 30)
	enemy.remove_from_group(&"enemies")
	enemy.queue_free()
	await _frames(5)


## Fights on for so many steps and takes a picture every few.
func _film(steps: int, every: int, safe := true) -> void:
	for i in range(1, steps + 1):
		await get_tree().physics_frame
		player.health = player.max_health()
		player.stamina = player.max_stamina()
		if is_instance_valid(enemy):
			enemy.health = enemy.max_health
			if safe and i % 20 == 0 and player.global_position.distance_to(enemy.global_position) > 6.0:
				enemy.global_position = player.global_position + Vector3(0, 0, -2.2)
		if i % every == 0:
			await _shot()


func _shot() -> void:
	var to := Vector3.FORWARD
	if is_instance_valid(enemy):
		to = enemy.global_position - player.global_position
	to.y = 0.0
	to = to.normalized() if to.length() > 0.1 else Vector3.FORWARD
	var from := to.rotated(Vector3.UP, _side * deg_to_rad(62.0 if _cells.size() % 3 else 150.0))
	var at := player.model.global_position + Vector3.UP * 0.95
	cam.look_at_from_position(at + from * 3.5 + Vector3.UP * 0.40, at)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var w := img.get_height() * CELL.x / CELL.y
	img = img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, img.get_height()))
	img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	_cells.append(img)


func _face() -> void:
	var to := enemy.global_position - player.global_position
	to.y = 0.0
	if to.length() < 0.1:
		return
	player.model.face_instantly(to)
	player.camera_rig.yaw = atan2(-to.x, -to.z)


func _save(path: String) -> void:
	var cols := 9
	var rows := ceili(_cells.size() / float(cols))
	var out := Image.create(CELL.x * cols, CELL.y * rows, false, Image.FORMAT_RGB8)
	for i in _cells.size():
		out.blit_rect(_cells[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % cols * CELL.x, i / cols * CELL.y))
	out.save_png(path + ".png")
	_cells.clear()
	var f := FileAccess.open(path + ".bin", FileAccess.WRITE)
	f.store_buffer(_bones.to_byte_array())
	f.close()
	_bones.clear()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _send(action: StringName, pressed: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = pressed
	Input.parse_input_event(e)


func _tap(action: StringName) -> void:
	_send(action, true)
	await get_tree().physics_frame
	_send(action, false)
