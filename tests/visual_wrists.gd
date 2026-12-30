extends "res://tests/wrist_check.gd"
## Pictures of hands and weapons in motion, for looking at wrists and clipping by eye. Not a pass/fail check.
##   Godot_console.exe --fixed-fps 60 --position 4000,4000 --resolution 900x900 --path . --script res://tests/run.gd -- visual_wrists <tag> <yaw> <ids...>
## ids: a weapon, shield_<id>, or enemy_<scene>. One row each: the clips in SHOTS. Pictures: user://shots/wrists_<tag>_<yaw>.png

## [clip, seconds into it]
const SHOTS := [["Idle", 0.6], ["Jog_Fwd", 0.25], ["Sprint", 0.45], ["ual2/Idle_Shield", 0.5], ["ual2/Sword_Regular_A", 0.12], ["ual2/Sword_Regular_A", 0.30], ["ual2/Sword_Regular_B", 0.10],
	["ual2/Sword_Regular_B", 0.25], ["ual2/Sword_Regular_C", 0.45], ["ual2/Sword_Regular_C", 0.62], ["ual2/Sword_Heavy_Combo", 0.35], ["Sword_Attack", 0.25], ["Sword_Attack", 0.45], ["cut/Jump_Chop", 0.17], ["cut/Jump_Chop", 0.28]]
const BOW_SHOTS := [["Idle", 0.6], ["Jog_Fwd", 0.25], ["Sprint", 0.45], ["ual2/Idle_Shield", 0.5], ["Spell_Simple_Shoot", 0.10], ["Spell_Simple_Shoot", 0.20], ["Spell_Simple_Shoot", 0.5], ["Punch_Jab", 0.2], ["Punch_Cross", 0.3],
	["Crouch_Idle", 0.4], ["Crouch_Fwd", 0.4], ["Jump", 0.4]]
const CELL := Vector2i(250, 330)

var cam: Camera3D
var world: Node3D
var _cells: Array[Image] = []
var _close := false   # "close_..." as the tag: near the chest and hands instead of the whole body


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	world = Node3D.new()
	add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.52, 0.55, 0.58)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.85, 0.9)
	env.environment.ambient_light_energy = 0.8
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 35, 0)
	sun.light_energy = 1.5
	world.add_child(sun)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.current = true
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var args := OS.get_cmdline_user_args()
	var tag := args[1]
	_close = tag.begins_with("close")
	var yaws := Array(args[2].split(",")).map(func(s): return float(s))
	var columns := 0
	for id in args.slice(3):
		if id.begins_with("enemy_"):
			await _enemy(id.trim_prefix("enemy_"))
		else:
			_player(id.trim_prefix("shield_"), id.begins_with("shield_"))
			cm.set_body(false)
			var look := "class_lamplighter" if id.ends_with("staff") else ("class_bulwark" if id.begins_with("shield_") else "class_headsman")
			cm.set_outfit(true, false, preload("res://assets/equipment/eq_outcast.gd").look_for(StringName(look)))
			cm._combat_body.force_variant = 0
		var shots := BOW_SHOTS if "bow" in id or "spear" in id or "archer" in id else SHOTS
		columns = shots.size()
		for yaw: float in yaws:
			var last := ""
			var t := 0.0
			for shot: Array in shots:
				if shot[0] != last or t > shot[1]:
					cm.play(&"Idle", 0.0)
					await _wait(0.25)
					cm.play(StringName(shot[0]), 0.08)
					last = shot[0]
					t = 0.0
				var more: float = shot[1] - t
				await _wait(more)
				t = shot[1]
				await _shot(yaw)
				t += 1.0 / 60.0
		cm.free()
	var rows := ceili(_cells.size() / float(columns))
	var sheet := Image.create(CELL.x * columns, CELL.y * rows, false, Image.FORMAT_RGB8)
	for i in _cells.size():
		sheet.blit_rect(_cells[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % columns, i / columns) * CELL)
	var path := "user://shots/wrists_%s.png" % tag
	sheet.save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))
	get_tree().quit()


func _shot(yaw: float) -> void:
	var a := deg_to_rad(yaw)
	var k := cm.scale.y
	cam.fov = 34.0
	cam.look_at_from_position(Vector3(sin(a) * 4.1, 1.35, cos(a) * 4.1) * k, Vector3(0, 1.12, 0) * k)
	if _close:
		var hand := sk.global_transform * _hand
		cam.fov = 13.0
		cam.look_at_from_position(hand + Vector3(sin(a) * 4.1, 0.6, cos(a) * 4.1) * k, hand)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var w := int(img.get_height() * CELL.x / float(CELL.y))
	img = img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, img.get_height()))
	img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	_cells.append(img)


var _hand := Vector3.ZERO   # the right one, after every layer on the pose


func _measure() -> void:
	_hand = sk.get_bone_global_pose(_b.hand_r).origin
