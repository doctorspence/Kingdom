extends Node
## Screenshots and FPS of Highcrown's underground rooms (not pass/fail). Windowed.
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_hc_depths [name,x,y,z,yaw,pitch ...]
## With no list it takes the default views below. Saves user://shots/hcd_<name>.png.

const DEFAULTS := [
	["crypt_a", -68.4, -6.0, -16.0, 0.0, 6.0],
	["crypt_b", -68.4, -6.0, -38.5, 180.0, 6.0],
	["vault_a", -11.6, -6.0, -27.0, 90.0, 6.0],
	["vault_b", -18.0, -6.0, -32.5, 180.0, 6.0],
	["exp_a", 13.2, -6.0, -27.0, -90.0, 6.0],
	["exp_b", 23.4, -6.0, -29.0, 0.0, 6.0],
	["reliq_a", 0.0, -6.0, -61.0, 0.0, 6.0],
	["reliq_b", 9.0, -6.0, -80.0, 90.0, 6.0],
	["proc_a", 22.0, -6.0, -54.0, 90.0, 4.0],
	["proc_gate", 0.0, -6.0, -53.4, 0.0, 4.0],
	["ritual", 18.8, -6.0, -57.3, 0.0, -4.0],
	["ritual_b", 22.5, -6.0, -57.6, 40.0, -22.0],
	["head", 80.0, -1.0, 17.0, 90.0, 6.0],
	["gaol_a", 44.4, -6.0, -12.0, -90.0, 6.0],
	["gaol_b", 52.0, -6.0, -12.0, 0.0, 10.0],
	["gaol_c", 52.0, -6.0, -12.0, 180.0, 10.0],
	["gaolers", 52.0, -6.0, -20.7, 0.0, 6.0],
	["ossuary", -43.0, -6.0, -32.8, 0.0, 8.0],
	["cistern_a", 87.0, -1.0, 22.0, 90.0, 6.0],
	["cistern_b", 80.0, -1.0, 16.0, 180.0, 6.0],
	["undercroft", 80.0, -1.0, 13.0, 0.0, 8.0],
	["culvertsC", 104.0, -1.0, 38.0, 0.0, 6.0],
]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	Net.world_scene = "res://levels/highcrown/highcrown.tscn"
	var scene: Node = load("res://levels/highcrown/highcrown.tscn").instantiate()
	var sd := scene.get_node_or_null(^"SpawnDirector")
	if sd:
		sd.free()
	get_tree().root.add_child(scene)
	await _frames(60)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var player := get_tree().get_first_node_in_group(&"player") as Player
	player.visible = false
	for cl in scene.get_tree().root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	var spots: Array = []
	for a in OS.get_cmdline_user_args().slice(1):
		var bits := String(a).split(",")
		if bits.size() == 6:
			spots.append([bits[0], float(bits[1]), float(bits[2]), float(bits[3]), float(bits[4]), float(bits[5])])
	if spots.is_empty():
		spots = DEFAULTS
	for s: Array in spots:
		player.global_position = Vector3(s[1], s[2] + 0.2, s[3])
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		player.camera_rig.yaw = deg_to_rad(s[4])
		player.camera_rig.pitch = deg_to_rad(s[5])
		player.camera_rig.global_position = player.global_position + Vector3.UP * 1.55
		await _frames(50)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/hcd_%s.png" % s[0])
		var t0 := Time.get_ticks_usec()
		await _frames(60)
		var fps := 60.0 / ((Time.get_ticks_usec() - t0) / 1e6)
		print("FPS %s: %.0f (%d draws, %dk prims)" % [s[0], fps, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
