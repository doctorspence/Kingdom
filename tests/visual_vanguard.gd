extends Node
## Pictures of the Vanguard's base look (assets/characters/hero/hero_vanguard.gd). Not a pass/fail check.
## Run windowed: Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_vanguard [sheet...]
## Sheets: stand (all sides, close-ups), move (running and fighting), armor (armor worn over the look),
## shield (each shield held, from the front, from behind and above).
## Pictures: user://shots/vanguard_<sheet>.png

const CELL := Vector2i(440, 720)
const ARMORS := [
	["item_chainmail_body"], ["item_chainmail_legs"], ["item_platebody", "item_plate_legs"],
	["item_leather_body", "item_leather_gloves"], ["item_leather_breeches", "item_leather_boots"],
	["item_leather_body", "item_leather_breeches", "item_leather_gloves", "item_leather_boots"],
]
const SLOT := {1: "head", 3: "chest", 5: "legs", 4: "hands", 6: "feet", 7: "cloak"}
const CLASS := preload("res://data/classes/class_bulwark.tres")

var world: Node3D
var cam: Camera3D
var _cells: Array[Image] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	world = Node3D.new()
	get_tree().root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = load("res://levels/common/overcast_env.tres")
	world.add_child(env)
	for l in [[Vector3(-40, 30, 0), 1.3], [Vector3(-30, 200, 0), 0.6]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		sun.shadow_enabled = l[1] > 1.0
		world.add_child(sun)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	floor_.mesh = pm
	world.add_child(floor_)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.current = true
	var sheets: Array = OS.get_cmdline_user_args().slice(1)
	if sheets.is_empty():
		sheets = ["stand", "move", "armor", "shield"]
	if "stand" in sheets:
		var cm := _hero([], true)
		await _pose(cm, &"Idle", 0.5)
		for yaw in [10.0, 65.0, 180.0]:
			await _shot(yaw, 4.6, 0.95, 26.0)
		await _shot(15.0, 2.6, 1.50, 18.0)
		await _shot(-35.0, 2.6, 0.95, 18.0)
		cm.queue_free()
		_save("stand", 5)
	if "move" in sheets:
		var cm := _hero([], true)
		for a in ["Jog_Fwd", "Sprint", "Sword_Attack", "Crouch_Fwd", "Walk", "Sitting_Idle"]:
			var length := cm.anim_length(StringName(a))
			for k in [[0.1, 40.0], [0.35, -140.0], [0.6, 90.0], [0.85, 0.0]]:
				await _pose(cm, StringName(a), length * k[0])
				await _shot(k[1], 5.2, 0.95, 26.0)
		cm.queue_free()
		_save("move", 6)
	if "armor" in sheets:
		for set_ in ARMORS:
			var cm := _hero(set_, false)
			for k in [[&"Idle", 0.5, 20.0], [&"Jog_Fwd", 0.2, -140.0]]:
				await _pose(cm, k[0], k[1])
				await _shot(k[2], 5.0, 0.95, 26.0)
			cm.queue_free()
			await _frames(2)
		_save("armor", 6)
	if "shield" in sheets:
		for id in ["round_wood", "buckler", "kite", "iron", "bronze", "steel"]:
			var cm := _hero([], false)
			cm.attach_to_hand(CLASS.weapon.visual_scene.instantiate(), "r")
			cm.attach_to_hand(load("res://data/shields/shield_%s.tres" % id).visual_scene.instantiate(), "l")
			for k in [[&"Sword_Idle", 0.5, 40.0], [&"ual2/Idle_Shield", 0.5, 0.0], [&"ual2/Idle_Shield", 0.5, 120.0], [&"Jog_Fwd", 0.2, 60.0], [&"Jog_Fwd", 0.2, 200.0], [&"Idle", 0.5, 170.0]]:
				await _pose(cm, k[0], k[1])
				await _shot(k[2], 3.6, 1.0, 26.0)
			cm.queue_free()
			await _frames(2)
		_save("shield", 6)
	get_tree().quit()


func _hero(armor: Array, armed: bool) -> CharacterModel:
	var cm := CharacterModel.new()
	cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	world.add_child(cm)
	cm.set_body(false)
	cm.set_outfit(true, false, preload("res://assets/equipment/eq_outcast.gd").look_for(CLASS.id))
	for id in armor:
		var item: ItemData = load("res://data/items/armor/%s.tres" % id)
		cm.set_armor(SLOT[item.slot], item.model_scene)
	if armed:
		cm.attach_to_hand(CLASS.weapon.visual_scene.instantiate(), "r")
		cm.attach_to_hand(CLASS.shield.visual_scene.instantiate(), "l")
	return cm


func _pose(cm: CharacterModel, anim: StringName, t: float) -> void:
	cm.hold(false)
	cm.play(anim, 0.0)
	await _frames(3)
	cm.hold(true)
	cm.seek(t)
	await _frames(3)


func _shot(yaw: float, dist: float, height: float, fov: float) -> void:
	var a := deg_to_rad(yaw)
	cam.fov = fov
	cam.look_at_from_position(Vector3(sin(a) * dist, height + 0.3, cos(a) * dist), Vector3(0, height, 0))
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(CELL.y * img.get_width() / img.get_height(), CELL.y)
	_cells.append(img.get_region(Rect2i((img.get_width() - CELL.x) / 2, 0, CELL.x, CELL.y)))


func _save(sheet: String, columns: int) -> void:
	var out := Image.create(CELL.x * columns, CELL.y * ceili(_cells.size() / float(columns)), false, Image.FORMAT_RGB8)
	for i in _cells.size():
		out.blit_rect(_cells[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % columns * CELL.x, i / columns * CELL.y))
	_cells.clear()
	out.save_png("user://shots/vanguard_%s.png" % sheet)
	print("saved ", sheet)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
