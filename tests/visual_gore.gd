extends Node
## Run with --fixed-fps 60 so the times under each picture are right.
## Pictures of blood and dismemberment in real fights, not a pass/fail check. Windowed:
##   Godot --path . --fixed-fps 60 --resolution 1280x720 --script res://tests/run.gd -- visual_gore OUT_DIR [case...]
## Each case: the player kills an enemy with a real swing, filmed as a sheet of frames.

## name: [enemy, weapon, move ("light1".."light3", "heavy", "jump"), camera side (deg), look at height]
const CASES := {
	"sword_light1": ["marauder", "iron_sword", 0, 60.0],
	"sword_light2": ["zealot", "iron_sword", 1, 60.0],
	"sword_light3": ["bandit_sword", "iron_sword", 2, -60.0],
	"sword_heavy": ["wk_templar", "iron_sword", "heavy", 60.0],
	"great_light": ["wk_recruit", "steel_2h_sword", 0, 60.0],
	"great_heavy": ["da_raider", "steel_2h_sword", "heavy", -60.0],
	"mace_light": ["bandit_sword", "iron_mace", 0, 60.0],
	"hound": ["hound", "iron_sword", 0, 60.0],
	"templar_bones": ["hc_vigil_knight", "steel_2h_sword", 0, 60.0],
}
const TIMES := [0.05, 0.12, 0.17, 0.22, 0.28, 0.36, 0.5, 0.8, 1.4, 2.4, 6.0, 16.0]
const BIG := [2, 3, 5, 6]  # these also go in a larger sheet

var player: Player
var _arena: Node
var cam: Camera3D
var out := ""
var spot := Vector3(0, 0.05, 0)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[1] if args.size() > 1 else "user://shots"
	if out == "time":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	else:
		DirAccess.make_dir_recursive_absolute(out)
	var place := ""
	for a in args:
		if a.begins_with("place="):
			place = a.substr(6)
			args.remove_at(args.find(a))
			break
	_arena = load("res://levels/tithelands/tithelands.tscn" if place else "res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(_arena)
	get_tree().current_scene = _arena
	for i in 30:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group(&"player") as Player
	if place:  # "lane" = Mill Lane at noon, "gullet" = the long hall under the quarry
		for i in 570:
			await get_tree().physics_frame
		get_tree().get_first_node_in_group(&"day_night").call(&"set_time", 12.0)
		spot = Vector3(-100, 0, -34)
		spot.y = ZoneTerrain.at(get_tree(), spot).ground_y(spot) + 0.1
		if place == "gullet":
			spot = (_arena.get_node("Gullet") as Node3D).global_position + Vector3(-27, 0.1, 22)
	for n in _arena.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	CombatFx.show_damage_numbers = false
	CombatFx.gore = 2
	cam = Camera3D.new()
	cam.fov = 42.0
	_arena.add_child(cam)
	var wanted: Array = Array(args.slice(2)) if args.size() > 2 else CASES.keys()
	for c in wanted:
		await _film(c)
	get_tree().quit()


func _film(name_: String) -> void:
	var spec: Array = CASES[name_]
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.remove_from_group(&"enemies")
		e.queue_free()
	for n in get_tree().root.find_children("*", "RigidBody3D", true, false):
		n.queue_free()
	CombatFx.gore_fx.clear()
	seed(hash(name_))
	player.global_position = spot
	player.velocity = Vector3.ZERO
	player.weapon = load("res://data/weapons/weapon_%s.tres" % spec[1])
	player.model.clear_hands()
	player.model.attach_to_hand(player.weapon.visual_scene.instantiate(), "r")
	player.model.face_instantly(Vector3(0, 0, -1))
	var e := (load("res://game/enemies/%s.tscn" % spec[0]) as PackedScene).instantiate() as Enemy
	e.position = spot + Vector3(0, -0.03, -1.75)
	e.rotation_degrees.y = 180.0
	_arena.add_child(e, true)
	player.reset_physics_interpolation()
	for i in 20:
		await get_tree().physics_frame
	e.health = 1.0
	e.data = e.data.duplicate()
	e.data.loot_table = LootTable.new()
	e.data.id = &"enemy_test"
	e.data.xp = 0
	e.data.block_chance = 0.0
	e.data.reflex_block_chance = 0.0
	e.data.dodge_roll_chance = 0.0
	e.target = player
	e.model.sheathe(false)
	e._set_state(Enemy.State.CHASE)
	e._cooldown = 99.0
	var a := deg_to_rad(spec[3])
	var at := spot + Vector3(0, 0.8, -1.6)
	cam.global_position = at + Vector3(sin(a) * 3.2, 0.6, cos(a) * 3.2)
	cam.look_at(at)
	cam.make_current()
	var attack: AttackData = player.weapon.heavy if spec[2] is String else player.weapon.light_combo[spec[2]]
	var usual: Array[float] = []
	if out == "time":
		usual = await _frame_times(60)
	player._start_attack(attack, Vector3(0, 0, -1))
	for i in 240:
		await get_tree().process_frame
		if e.state == Enemy.State.DEAD:
			break
	var t0 := Engine.get_process_frames()
	for k in 3 if out != "time" else 0:
		await get_tree().process_frame
	for l in get_tree().root.find_children("*", "Label3D", true, false):
		if l.get_parent() is Node3D and not l.get_parent() is Enemy:
			(l.get_parent() as Node3D).visible = false
	if out == "time":
		await _time(name_, usual)
		return
	print("%s: %s" % [name_, "killed" if e.state == Enemy.State.DEAD else "NOT KILLED"])
	var shots: Array[Image] = []
	for t in TIMES:
		while Engine.get_process_frames() - t0 < t * 60.0:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		shots.append(get_viewport().get_texture().get_image())
	var big := Image.create(1920, 1080, false, Image.FORMAT_RGB8)
	for i in BIG.size():
		var im := shots[BIG[i]].duplicate() as Image
		im.convert(Image.FORMAT_RGB8)
		im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		big.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i((i % 2) * 960, (i / 2) * 540))
	big.save_png("%s/gore_%s_big.png" % [out, name_])
	var w := 640
	var h := 360
	var sheet := Image.create(w * 3, h * 4, false, Image.FORMAT_RGB8)
	for i in shots.size():
		var im := shots[i]
		im.convert(Image.FORMAT_RGB8)
		im.resize(w, h, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % 3) * w, (i / 3) * h))
	sheet.save_png("%s/gore_%s.png" % [out, name_])
	await _close_ups(name_, e)


## The stump and whatever came off, near to.
func _close_ups(name_: String, e: Enemy) -> void:
	var looks: Array[Array] = []
	for n in e.model._skeleton.find_children("*", "Node3D", true, false):
		if n.get_script() == preload("res://game/combat/gore/stump.gd"):
			looks.append([(n as Node3D).global_position, -(n as Node3D).global_basis.z])
	for n in CombatFx.world().get_children():
		if n is RigidBody3D and n.get("bleeds"):
			looks.append([n.to_global(n.cut_at), n.global_basis * n.cut_out])
	if looks.is_empty():
		return
	var lamp := OmniLight3D.new()
	lamp.light_energy = 1.2
	lamp.omni_range = 4.0
	_arena.add_child(lamp)
	var sheet := Image.create(960 * looks.size(), 540, false, Image.FORMAT_RGB8)
	for i in looks.size():
		var at: Vector3 = looks[i][0]
		var out_: Vector3 = looks[i][1]
		var from := at + (out_ + Vector3.UP * 0.55).normalized() * 0.75
		from.y = maxf(from.y, 0.25)
		cam.global_position = from
		cam.look_at(at)
		lamp.global_position = from + Vector3.UP * 0.6
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i(i * 960, 0))
	sheet.save_png("%s/gore_%s_close.png" % [out, name_])
	lamp.queue_free()


## "time" instead of a folder: how long frames take right after the blow (no --fixed-fps then).
func _time(name_: String, usual: Array[float]) -> void:
	var after := await _frame_times(150)
	var calm := usual.duplicate()
	calm.sort()
	var worst := after.duplicate()
	worst.sort()
	print("%s: usual frame %.1f ms; after the blow middle %.1f, slowest three %.1f %.1f %.1f" % [
			name_, calm[calm.size() / 2], worst[worst.size() / 2], worst[-1], worst[-2], worst[-3]])


func _frame_times(n: int) -> Array[float]:
	var took: Array[float] = []
	var was := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		took.append((now - was) / 1000.0)
		was = now
	return took
