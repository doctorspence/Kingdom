extends Node
## Pictures of the character-select idle flourishes (game/characters/idle_flourishes.gd),
## frozen at chosen moments. Not a pass/fail check. Needs a window:
##   Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_menu_idles [clip] [class]
## Saves user://shots/idle_<clip>_<time>.png (%APPDATA%\Godot\app_userdata\Kingdom\shots).

const MOMENTS := {
	&"Shield_Bang_Roar": [0.5, 0.74, 0.8, 1.0, 2.35, 3.3, 4.2],
	&"Battle_Roar": [0.45, 1.2, 2.0],
	&"Look_Around": [1.2, 2.9],
	&"Neck_Roll": [0.8, 1.5, 2.2, 3.0],
	&"Weapon_Check": [1.0, 1.6, 2.4],
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var args := OS.get_cmdline_user_args()
	var only := StringName(args[1]) if args.size() > 1 else &""
	var class_id := StringName(args[2]) if args.size() > 2 else &"bulwark"
	var hero := CharacterPreview.new()
	hero.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().root.add_child(hero)
	hero.use_hall_framing()
	hero.flourishes = false
	hero.show_look(class_id, 0, 0, {})
	# closer in than the menu, so the hands read
	hero._cam.fov = 26.0
	hero._cam.position = Vector3(0, 1.35, 5.2)
	await _frames(10)
	var ap: AnimationPlayer = hero._model.find_children("*", "AnimationPlayer", true, false)[0]
	for clip: StringName in MOMENTS:
		if only != &"" and clip != only:
			continue
		for view in [["front", deg_to_rad(18.0)], ["side", deg_to_rad(70.0)]]:
			hero._yaw = view[1]
			hero._turntable.rotation.y = view[1]
			if not hero.play_flourish(clip):
				print("could not play ", clip)
				continue
			await _frames(40)
			ap.speed_scale = 0.0
			for at: float in MOMENTS[clip]:
				ap.seek(at, true)
				await _frames(3)
				await _shot("idle_%s_%s_%.2f" % [clip, view[0], at])
			ap.speed_scale = 1.0
	get_tree().quit()


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % shot_name)
	print("shot ", shot_name)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
