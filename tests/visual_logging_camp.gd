extends Node
## Close-up shots of the woodcutters' work sites (logging_camp.gd). Windowed.
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_logging_camp [only=a,b] [time=0.35]
## Saves user://shots/lc_<name>.png. Spots: world x, z, camera height above ground, yaw (0 north, 90 west, -90 east), pitch.

const SPOTS := [
	["a_from_road", -121.0, -72.0, 1.8, 105.0, -4.0],
	["a_from_road2", -120.5, -78.5, 1.8, 82.0, -4.0],
	["a_lean_to", -126.0, -73.5, 1.7, 105.0, -3.0],
	["a_back", -138.0, -80.0, 2.2, -75.0, -4.0],
	["a_high", -121.0, -70.0, 5.5, 105.0, -22.0],
	["b_from_road", -112.0, -60.0, 1.8, -90.0, -4.0],
	["b_close", -109.5, -59.0, 1.6, -100.0, -12.0],
	["lane_view", -118.0, -70.0, 2.0, 100.0, -2.0],
]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var only := PackedStringArray()
	var day_time := 0.45
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("only="):
			only = String(a).substr(5).split(",")
		if String(a).begins_with("time="):
			day_time = String(a).substr(5).to_float()
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(90)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var dn := get_tree().get_first_node_in_group(&"day_night")
	if dn and dn.has_method(&"set_time"):
		dn.call(&"set_time", day_time)
	var huds := scene.find_children("Hud", "", true, false)
	var hud := huds[0] as CanvasLayer if not huds.is_empty() else null
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 1500.0
	get_tree().root.add_child(cam)
	for spot in SPOTS:
		var name: String = spot[0]
		if not only.is_empty() and not only.has(name):
			continue
		var at := Vector3(spot[1], 0, spot[2])
		var terrain := ZoneTerrain.at(get_tree(), at)
		var pos := Vector3(at.x, terrain.ground_y(at) + spot[3], at.z)
		if player:
			player.global_position = Vector3(pos.x, pos.y - (spot[3] as float) + 0.3, pos.z)
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			_hide_body(player)
		cam.global_position = pos
		cam.rotation = Vector3(deg_to_rad(float(spot[5])), deg_to_rad(float(spot[4])), 0)
		for i in 50:
			cam.make_current()
			if hud:
				hud.visible = false
			if player:
				_hide_body(player)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/lc_%s%s.png" % [name, "" if is_equal_approx(day_time, 0.45) else "_t%.2f" % day_time])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _hide_body(p: Player) -> void:
	p.visible = true
	for c in p.get_children():
		if c is Node3D and c.name != &"Visual" and not (c is CollisionShape3D):
			(c as Node3D).visible = false
	var v := p.get_node_or_null(^"Visual")
	if v:
		for c in v.get_children():
			if c is Node3D and c.name != &"Lantern":
				(c as Node3D).visible = false
