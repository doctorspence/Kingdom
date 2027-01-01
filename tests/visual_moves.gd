extends Node
## Films movement steps 4-13 for before / after videos. Not a pass/fail check. The same moves, cameras and timing each time:
##   Godot_console.exe --path . --resolution 1280x720 --write-movie F:/x/after.avi --fixed-fps 60 --script res://tests/run.gd -- visual_moves [old] [shot ...]
## "old" = with all of these switched off.

const SHOTS := ["gear", "lean", "stride", "jump", "land", "dive", "inertia", "chain", "kill_sword", "kill_mace", "kill_axe", "kill_dagger", "kill_stairs", "kill_wall", "kill_group"]
const KILLS := {
	"kill_sword": [&"item_steel_sword", 0, Vector3(60, 0.05, 70), 20.0],
	"kill_mace": [&"item_steel_mace", 1, Vector3(60, 0.05, 70), -60.0],
	"kill_axe": [&"item_reaver_greataxe", 0, Vector3(60, 0.05, 70), 0.0],
	"kill_dagger": [&"item_steel_dagger", 0, Vector3(60, 0.05, 70), 160.0],
	"kill_stairs": [&"item_steel_sword", 1, Vector3(-3.6, 2.1, 16), 0.0],
	"kill_wall": [&"item_reaver_greataxe", 1, Vector3(60, 0.05, 70), 10.0],
}

var player: Player
var cam: Camera3D
var _scene: Node
var _old := false
var _combo := 0
var _beside := Vector3(4, 0, 0)
var _high := 0.95
var _fixed: Variant = null
var _props: Array[Node] = []


func _ready() -> void:
	process_priority = 1000
	_run.call_deferred()


func _run() -> void:
	_old = OS.get_cmdline_user_args().has("old")
	Net.character = {"class": "class_headsman", "body": 0}
	seed(7)
	_scene = load("res://levels/sandbox/movement_test.tscn").instantiate()
	get_tree().root.add_child(_scene)
	get_tree().current_scene = _scene
	player = get_tree().get_first_node_in_group(&"player") as Player
	Enemy.ragdolls = not _old
	if _old:
		for s in ["turn_lean", "run_stride", "soft_landing", "inertia", "kinetic_chain", "loose_gear", "dive"]:
			player.tuning.set(s, false)
			if s in player.model:
				player.model.set(s, false)
		player.tuning.jump_windup = 0.0
		player.tuning.hang_gravity = 1.0
	for n in get_tree().root.find_children("*", "Hud", true, false):
		(n as CanvasLayer).visible = false
	for n in _scene.find_children("*", "Label3D", true, false):
		(n as Node3D).visible = false
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = 34.0
	add_child(cam)
	cam.make_current()
	var lamp := DirectionalLight3D.new()
	lamp.light_energy = 1.3
	cam.add_child(lamp)
	await get_tree().physics_frame
	var wanted := Array(OS.get_cmdline_user_args().slice(1)).filter(func(n: String) -> bool: return SHOTS.has(n))
	for title: String in (wanted if not wanted.is_empty() else SHOTS):
		_fixed = null
		_combo = 0
		if KILLS.has(title):
			await _kill(title, KILLS[title])
		else:
			await call("_shot_" + title)
		_let_go()
		for p in CombatFx.world().get_children():
			if p is RigidBody3D:
				p.queue_free()
		for p in _props:
			if is_instance_valid(p):
				p.queue_free()
		_props.clear()
		await _wait(0.2)
	get_tree().quit()


func _start(title: String, seconds: float) -> void:
	print("SHOT %s frame %d for %d" % [title, Engine.get_process_frames(), int(seconds * 60)])


func _hold(id: StringName) -> void:
	player.inventory.load_dict({})
	var it := ItemInstance.make(ItemDB.get_item(id), 1, ItemInstance.Rarity.COMMON)
	player.inventory.backpack.add(it)
	player.inventory.equip(it.uid)
	player._refresh_gear()
	player._apply_look()


func _put(at: Vector3, way: Vector3, armed: bool) -> void:
	player._set_state(Player.State.MOVE)
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.stamina = player.tuning.max_stamina
	player.health = player.max_health()
	player.weapons_out = armed
	player.model.face_instantly(way)
	player.reset_physics_interpolation()
	player.camera_rig.set(&"yaw", atan2(-way.x, -way.z))


func _tap(action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await _wait(0.05)


## A real swing of what he holds: 0 = the next light one, 1 = the heavy one.
func _swing(heavy: int) -> void:
	var list := player.weapon.light_combo
	var a: AttackData = player.weapon.heavy if heavy == 1 else list[_combo % list.size()]
	_combo += 1
	player._start_attack(a, player.model.forward())


func _let_go() -> void:
	for a in ["move_forward", "move_back", "walk", "dodge_sprint", "jump", "light_attack", "heavy_attack", "block"]:
		Input.action_release(a)


func _shot_gear() -> void:
	_hold(&"item_rusty_sword")
	_put(Vector3(60, 0.05, 70), Vector3.FORWARD, false)
	_beside = Vector3(-3.6, 0.2, -1.4)
	Input.action_press("move_forward")
	await _wait(0.9)
	_start("gear", 3.4)
	await _wait(1.1)
	Input.action_release("move_forward")
	await _wait(1.1)
	Input.action_press("move_back")
	await _wait(0.7)
	Input.action_release("move_back")
	await _wait(0.5)


func _shot_lean() -> void:
	_hold(&"item_rusty_sword")
	_put(Vector3(60, 0.05, 66), Vector3.FORWARD, false)
	_beside = Vector3(0, 0.5, 5.4)
	Input.action_press("move_forward")
	Input.action_press("dodge_sprint")
	await _wait(0.9)
	_start("lean", 3.4)
	var yaw: float = player.camera_rig.get(&"yaw")
	for i in int(3.4 * 60):
		yaw += deg_to_rad(95.0) / 60.0 * (1.0 if i < 100 else -1.0)
		player.camera_rig.set(&"yaw", yaw)
		_beside = Vector3(sin(yaw), 0.1, cos(yaw)) * 5.2
		await get_tree().physics_frame


func _shot_stride() -> void:
	_hold(&"item_rusty_sword")
	_put(Vector3(60, 0.05, 72), Vector3.FORWARD, false)
	_beside = Vector3(4.8, 0.2, 0)
	Input.action_press("move_forward")
	await _wait(1.0)
	_start("stride", 3.0)
	await _wait(1.3)
	Input.action_press("dodge_sprint")
	await _wait(1.7)


func _shot_jump() -> void:
	_hold(&"item_rusty_sword")
	_put(Vector3(60, 0.05, 68), Vector3.FORWARD, false)
	_beside = Vector3(5.6, 0.45, 0)
	_start("jump", 4.0)
	await _wait(0.3)
	_tap("jump")
	await _wait(1.5)
	Input.action_press("move_forward")
	await _wait(0.9)
	_tap("jump")
	await _wait(1.3)


func _shot_land() -> void:
	_hold(&"item_rusty_sword")
	_beside = Vector3(4.6, 0.1, 0)
	_put(Vector3(60, 2.6, 68), Vector3.FORWARD, false)
	_start("land", 3.2)
	await _wait(1.6)
	_put(Vector3(60, 2.6, 68), Vector3.FORWARD, false)
	player.velocity = Vector3(0, 0, -6.0)
	Input.action_press("move_forward")
	await _wait(1.6)


func _shot_dive() -> void:
	_hold(&"item_rusty_sword")
	_box(Vector3(60, 0.4, 56.5), Vector3(3.0, 0.8, 0.25))
	_put(Vector3(60, 0.05, 68), Vector3.FORWARD, false)
	_beside = Vector3(6.4, 0.3, 0.6)
	Input.action_press("move_forward")
	Input.action_press("dodge_sprint")
	await _wait(0.6)
	_start("dive", 2.6)
	while player.global_position.z > 59.9 and player.velocity.length() > 1.0:
		await get_tree().physics_frame
	Input.action_release("dodge_sprint")
	await _wait(0.06)
	_tap("dodge_sprint")
	await _wait(1.5)


func _shot_inertia() -> void:
	_hold(&"item_steel_sword")
	_put(Vector3(60, 0.05, 70), Vector3.FORWARD, true)
	_beside = Vector3(4.4, 0.2, -1.5)
	_start("inertia", 4.2)
	Input.action_press("move_forward")
	await _wait(0.7)
	_swing(0)
	await _wait(0.75)
	_tap("dodge_sprint")
	await _wait(0.8)
	_swing(0)
	await _wait(0.5)
	Input.action_release("move_forward")
	_swing(0)
	await _wait(0.6)
	_tap("jump")
	await _wait(0.8)


func _shot_chain() -> void:
	_hold(&"item_reaver_greataxe")
	_put(Vector3(60, 0.05, 70), Vector3.FORWARD, true)
	_beside = Vector3(3.6, 0.5, -3.0)
	await _wait(0.5)
	_start("chain", 4.0)
	Engine.time_scale = 0.5
	for i in 2:
		_swing(0)
		await _wait(0.9)
	Engine.time_scale = 1.0


func _box(at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	s.shape = BoxShape3D.new()
	(s.shape as BoxShape3D).size = size
	b.add_child(s)
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	(m.mesh as BoxMesh).size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.42, 0.34, 0.25)
	m.material_override = paint
	b.add_child(m)
	_scene.add_child(b)
	b.global_position = at
	_props.append(b)


## No loot and no level-up light in the picture.
func _plain(e: Enemy) -> void:
	e.data = e.data.duplicate()
	e.data.xp = 0
	e.data.loot_table = null
	e.data.id = &"film"  # no list of what he carries


func _kill(title: String, k: Array) -> void:
	_hold(k[0])
	_put(k[2], Vector3.FORWARD if title != "kill_stairs" else Vector3.LEFT, true)
	var ahead := player.model.forward()
	var aside := ahead.cross(Vector3.UP)
	var at: Vector3 = k[2] + ahead * 1.45 + (Vector3.DOWN * 0.55 if title == "kill_stairs" else Vector3.ZERO)
	if title == "kill_wall":
		_box(Vector3(at.x, 1.3, at.z - 1.0), Vector3(5, 2.6, 0.3))
	await _wait(0.5)
	var e := (load("res://game/enemies/bandit_sword.tscn") as PackedScene).instantiate() as Enemy
	_plain(e)
	e.position = at
	_scene.add_child(e, true)
	_props.append(e)
	e.model.face_instantly((-ahead).rotated(Vector3.UP, deg_to_rad(k[3])))
	e.reset_physics_interpolation()
	e.health = 1.0
	_high = 0.75
	_beside = aside * 4.6 + Vector3.UP * 1.2 - ahead * 1.2
	_fixed = at
	if title == "kill_stairs":  # he goes down them
		_fixed = at + ahead * 1.0 + Vector3.DOWN * 0.9
		_beside = aside * 6.0 + Vector3.UP * 1.0
	await get_tree().physics_frame
	_start(title, 4.0)
	await _wait(0.15)
	_swing(k[1])
	await _wait(3.85)
	_high = 0.95


func _shot_kill_group() -> void:
	_put(Vector3(60, 0.05, 76), Vector3.FORWARD, true)
	var men: Array[Enemy] = []
	for i in 4:
		var e := (load("res://game/enemies/%s.tscn" % ["bandit_sword", "bandit_archer", "wk_templar", "bandit_sword"][i]) as PackedScene).instantiate() as Enemy
		_plain(e)
		e.position = Vector3(57.0 + i * 2.0, 0.05, 66)
		_scene.add_child(e, true)
		_props.append(e)
		men.append(e)
		e.model.face_instantly(Vector3.BACK)
		e.reset_physics_interpolation()
	_fixed = Vector3(60, 0, 66)
	_beside = Vector3(0, 2.2, 9.0)
	await _wait(0.2)
	_start("kill_group", 4.0)
	await _wait(0.3)
	for i in 4:
		var hit := HitInfo.new()
		hit.damage = 99999.0
		hit.origin = men[i].global_position + Vector3.BACK.rotated(Vector3.UP, [0.0, 1.5, -1.2, 3.0][i]) * 1.4
		hit.hit_stop = [0.06, 0.09, 0.14, 0.05][i]
		hit.part = [&"trunk", &"head", &"trunk", &"thigh_l"][i]
		hit.dir = (men[i].global_position - hit.origin).normalized()
		hit.is_riposte = true
		men[i].receive_hit(hit)
		await _wait(0.15)
	await _wait(3.1)


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _process(_delta: float) -> void:
	if player == null or cam == null:
		return
	var at: Vector3 = player.get_global_transform_interpolated().origin if _fixed == null else _fixed
	cam.global_position = at + Vector3.UP * _high + _beside
	cam.look_at(at + Vector3.UP * _high, Vector3.UP)
