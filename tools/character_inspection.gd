extends Node3D
## Character inspection: one Martial before a plain grey wall, with the same cameras and lights every time.
## By hand: open tools/character_inspection.tscn and press F6. Drag = turn, wheel = nearer, up / down = height,
##   1-6 = light (studio, day, overcast, torch, indoor, moon), H = headgear on and off, G = armor on and off, Space = next pose.
## Pictures (windowed): Godot_console --path . --resolution 1080x1350 res://tools/character_inspection.tscn -- shots <tag> [view...]
##   -> user://shots/inspect_<tag>_<view>.png. Views: see VIEWS. KINGDOM_FACE = a face code.

const MARTIAL := preload("res://data/classes/class_headsman.tres")
const Outcast := preload("res://assets/equipment/eq_outcast.gd")
const SLOTS := {1: "head", 2: "shoulders", 3: "chest", 4: "hands", 5: "legs", 6: "feet", 7: "cloak"}
const MAIL: Array[String] = ["kettle_hat", "chainmail_body", "chainmail_legs"]
const LEATHER: Array[String] = ["leather_hood", "leather_body", "leather_breeches", "leather_gloves"]
const LIGHTS: Array[String] = ["studio", "day", "overcast", "torch", "indoor", "moon"]
const POSES: Array[StringName] = [&"Idle", &"Sword_Idle", &"Walk", &"Jog_Fwd", &"Sword_Attack"]
## view -> [turn, distance, height, field of view, light, what he wears, pose]. Height 0 = level with the eyes; "hand" looks at the left hand.
const VIEWS := {
	"full_front": [0.0, 5.6, 0.93, 22.0, "studio", [], &"Idle"],
	"full_side": [90.0, 5.6, 0.93, 22.0, "studio", [], &"Idle"],
	"full_rear": [180.0, 5.6, 0.93, 22.0, "studio", [], &"Idle"],
	"face_front": [0.0, 1.5, 0.0, 14.0, "studio", [], &"Idle"],
	"face_three_quarter": [40.0, 1.5, 0.0, 14.0, "studio", [], &"Idle"],
	"face_profile": [90.0, 1.5, 0.0, 14.0, "studio", [], &"Idle"],
	"hair_side": [115.0, 1.4, 0.0, 14.0, "day", [], &"Idle"],
	"hair_rear": [180.0, 1.4, 0.0, 14.0, "studio", [], &"Idle"],
	"hand_back": ["hand", 0.62, 0.0, 20.0, "studio", [], &"Idle"],
	"hand_day": ["hand_front", 0.62, 0.0, 20.0, "day", [], &"Idle"],
	"eyes": [22.0, 0.55, 0.018, 12.0, "day", [], &"Idle"],
	"face_day": [20.0, 1.5, 0.0, 14.0, "day", [], &"Idle"],
	"face_overcast": [20.0, 1.5, 0.0, 14.0, "overcast", [], &"Idle"],
	"face_torch": [20.0, 1.5, 0.0, 14.0, "torch", [], &"Idle"],
	"face_indoor": [20.0, 1.5, 0.0, 14.0, "indoor", [], &"Idle"],
	"mail_full": [25.0, 5.6, 0.93, 22.0, "day", MAIL, &"Idle"],
	"mail_face": [25.0, 1.6, 0.0, 16.0, "day", MAIL, &"Idle"],
	"mail_side": [80.0, 1.6, 0.0, 16.0, "day", MAIL, &"Idle"],
	"mail_no_helmet": [25.0, 1.6, 0.0, 16.0, "day", ["chainmail_body", "chainmail_legs"], &"Idle"],
	"leather_face": [25.0, 1.6, 0.0, 16.0, "day", LEATHER, &"Idle"],
	"leather_full": [25.0, 5.6, 0.93, 22.0, "overcast", LEATHER, &"Idle"],
	"great_helm": [25.0, 1.6, 0.0, 16.0, "day", ["knight_great_helm", "knight_breastplate"], &"Idle"],
	"gameplay": [160.0, 4.0, 1.25, 40.0, "day", [], &"Jog_Fwd"],
	"gameplay_mail": [200.0, 4.0, 1.25, 40.0, "overcast", MAIL, &"Sword_Idle"],
}

var model: CharacterModel
var cam := Camera3D.new()
var _lamps := Node3D.new()
var _env := Environment.new()
var _turn := 20.0
var _far := 1.6
var _high := 0.0
var _pose := 0
var _head := true
var _armor := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.2, 0.2, 0.2))
	var we := WorldEnvironment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.ssao_enabled = true
	we.environment = _env
	add_child(we)
	add_child(_lamps)
	add_child(cam)
	cam.current = true
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(14, 14)
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.22, 0.22, 0.225)
	grey.roughness = 0.95
	floor_.material_override = grey
	add_child(floor_)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] == "cost":
		_cost()
		return
	if args.size() > 1 and args[0] == "shots":
		_shoot(args[1], args.slice(2))
		return
	_dress([])
	light("studio")


func _dress(armor: Array, armed := false) -> void:
	if model and OS.get_cmdline_user_args().find("cost") < 0:
		model.queue_free()
	model = CharacterModel.new()
	model.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	add_child(model)
	model.set_body(false)
	model.set_face(OS.get_environment("KINGDOM_FACE"))
	model.set_style("")
	model.set_outfit(true, false, Outcast.look_for(MARTIAL.id))
	for id: String in armor:
		var item: ItemData = load("res://data/items/armor/item_%s.tres" % id)
		model.set_armor(SLOTS[item.slot], item.model_scene)
	if armed:
		model.attach_to_hand(MARTIAL.weapon.visual_scene.instantiate(), "r")
	model.play(POSES[_pose], 0.0)


## One of LIGHTS.
func light(kind: String) -> void:
	for c in _lamps.get_children():
		c.queue_free()
	var back := Color(0.24, 0.245, 0.25)
	var fill := Color(0.75, 0.80, 0.90)
	var amount := 0.45
	match kind:
		"studio":
			_sun(Vector3(-32, 38, 0), 1.45, Color(1.0, 0.97, 0.93), true)
			_sun(Vector3(-12, -50, 0), 0.45, Color(0.85, 0.92, 1.0), false)
			_sun(Vector3(-35, 200, 0), 0.8, Color(0.95, 0.97, 1.0), false)
		"day":
			_sun(Vector3(-46, 32, 0), 2.3, Color(1.0, 0.94, 0.84), true)
			back = Color(0.36, 0.42, 0.50)
			fill = Color(0.62, 0.74, 0.95)
			amount = 0.60
		"overcast":
			_sun(Vector3(-70, 20, 0), 0.75, Color(0.90, 0.95, 1.0), true)
			back = Color(0.40, 0.42, 0.44)
			amount = 1.0
		"torch":
			_lamp(Vector3(0.9, 1.95, 1.0), 2.4, Color(1.0, 0.56, 0.22))
			back = Color(0.02, 0.02, 0.025)
			fill = Color(0.40, 0.48, 0.70)
			amount = 0.12
		"indoor":
			_lamp(Vector3(-1.4, 2.3, 1.6), 2.6, Color(1.0, 0.80, 0.58))
			_sun(Vector3(-15, 115, 0), 0.5, Color(0.75, 0.86, 1.0), true)
			back = Color(0.06, 0.055, 0.05)
			amount = 0.28
		"moon":
			_sun(Vector3(-40, -40, 0), 0.6, Color(0.55, 0.68, 1.0), true)
			back = Color(0.015, 0.02, 0.03)
			fill = Color(0.35, 0.45, 0.70)
			amount = 0.22
	_env.background_color = back
	_env.ambient_light_color = fill
	_env.ambient_light_energy = amount


func _sun(turn: Vector3, energy: float, color: Color, shadow: bool) -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = turn
	l.light_energy = energy
	l.light_color = color
	l.shadow_enabled = shadow
	l.directional_shadow_max_distance = 9.0
	_lamps.add_child(l)


func _lamp(at: Vector3, energy: float, color: Color) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_energy = energy
	l.light_color = color
	l.omni_range = 7.0
	l.shadow_enabled = true
	_lamps.add_child(l)


func _bone(bone: String) -> Vector3:
	return model._skeleton.global_transform * model._skeleton.get_bone_global_pose(model._skeleton.find_bone(bone)).origin


func _look(turn: float, far: float, high: float, fov: float) -> void:
	var at := Vector3(0, high, 0) if high > 0.5 else _bone("Head") + Vector3(0, 0.075 + high, 0.02)
	var a := deg_to_rad(turn)
	cam.fov = fov
	cam.look_at_from_position(at + Vector3(sin(a), 0.03, cos(a)) * far, at)


func _shoot(tag: String, only: Array) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	for v: String in VIEWS:
		if not only.is_empty() and not v in only:
			continue
		var how: Array = VIEWS[v]
		_dress(how[5], v.begins_with("gameplay") or v.ends_with("full"))
		light(how[4])
		model.play(how[6], 0.0)
		for i in 30:
			await get_tree().process_frame
		if how[0] is String:
			var at := (_bone("hand_l") + _bone("middle_02_l")) * 0.5
			cam.fov = how[3]
			var from := Vector3(1.0, 0.25, 0.15) if how[0] == "hand" else Vector3(0.55, 0.15, 0.85)
			cam.look_at_from_position(at + from.normalized() * how[1], at)
		else:
			_look(how[0], how[1], how[2], how[3])
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_png("user://shots/inspect_%s_%s.png" % [tag, v])
	get_tree().quit()


## How long the graphics card needs for the men alone: near, at playing distance, and eight of them. "-- cost"
func _cost() -> void:
	light("day")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	for men: int in [0, 1, 8]:
		if men > 0:
			_dress([], true)
		for i in range(1, men):
			var first := model
			_dress([], true)
			first.position = Vector3(((i + 1) / 2) * 0.8 * (1 if i % 2 else -1), 0, -0.3)
		for how: Array in [["near", 20.0, 1.5, 0.0, 20.0], ["playing distance", 160.0, 4.0, 1.25, 50.0]]:
			if men == 0:
				cam.look_at_from_position(Vector3(0, 1.4, 4), Vector3(0, 1.2, 0))
			else:
				_look(how[1], how[2], how[3], how[4])
			var sum := 0.0
			for i in 90:
				await get_tree().process_frame
				if i >= 30:
					sum += RenderingServer.viewport_get_measured_render_time_gpu(view)
			print("COST %d men, %s: %.2f ms, %d triangles" % [men, how[0], sum / 60.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()


func _process(_delta: float) -> void:
	if model and OS.get_cmdline_user_args().is_empty():
		_look(_turn, _far, _high, 26.0)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn -= e.relative.x * 0.4
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_far = maxf(_far * 0.9, 0.5)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_far = minf(_far * 1.1, 7.0)
	elif e is InputEventKey and e.pressed:
		var n: int = e.keycode - KEY_1
		if n >= 0 and n < LIGHTS.size():
			light(LIGHTS[n])
		match e.keycode:
			KEY_UP: _high = minf(_high + 0.05, 0.3)
			KEY_DOWN: _high = maxf(_high - 0.05, -1.5)
			KEY_SPACE:
				_pose = (_pose + 1) % POSES.size()
				model.play(POSES[_pose], 0.2)
			KEY_H, KEY_G:
				if e.keycode == KEY_H:
					_head = not _head
				else:
					_armor = not _armor
				_dress(MAIL.slice(0 if _head else 1) if _armor else (MAIL.slice(0, 1) if not _head else []))
