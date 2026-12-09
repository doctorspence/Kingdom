extends Node
## Extra viewpoints for the quarry floor and the Entrance Yard (Gullet art overhaul, areas 1-2).
## Windowed. Saves user://shots/qy_<name>.png. Args: only=a,b  heights=1 (prints a terrain height grid) 
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_quarry_yard
## kinds: w = world x, z, camera h above the terrain; g = Gullet-local x, z, camera y = h. yaw 0 = north, 90 = west.

const SPOTS := [
	["q1_floor_south", "w", -150.0, -92.0, 2.0, 180.0, -6.0],
	["q2_floor_north_west", "w", -140.0, -104.0, 2.0, 110.0, -4.0],
	["q3_mouth_close", "w", -162.0, -96.0, 1.8, 75.0, -2.0],
	["q4_floor_from_mouth", "w", -166.0, -99.0, 1.8, -90.0, -3.0],
	["y1_nw_corner", "g", -45.0, 30.0, 1.8, 130.0, -8.0],
	["y2_south_wall", "g", -50.0, 24.0, 1.8, 180.0, -6.0],
	["y3_north_wall", "g", -50.0, 26.0, 1.8, 0.0, -6.0],
	["y4_east_side", "g", -56.0, 30.0, 1.8, -60.0, -6.0],
]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var only := PackedStringArray()
	var heights := false
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("only="):
			only = String(a).substr(5).split(",")
		if String(a) == "heights=1":
			heights = true
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(90)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var g: Node3D = scene.get_node("Gullet")
	var o := g.global_position
	var dn := get_tree().get_first_node_in_group(&"day_night")
	if dn and dn.has_method(&"set_time"):
		dn.call(&"set_time", 0.45)
	var huds := scene.find_children("Hud", "", true, false)
	var hud := huds[0] as CanvasLayer if not huds.is_empty() else null
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 1500.0
	get_tree().root.add_child(cam)
	if heights:
		var t := ZoneTerrain.at(get_tree(), Vector3(-150, 0, -98))
		for z in range(-116, -80, 3):
			var row := "z %4d:" % z
			for x in range(-176, -126, 3):
				row += " %5.1f" % t.ground_y(Vector3(x, 0, z))
			print(row)
	for spot in SPOTS:
		var name: String = spot[0]
		if not only.is_empty() and not only.has(name):
			continue
		var pos := Vector3.ZERO
		if spot[1] == "w":
			var at := Vector3(spot[2], 0, spot[3])
			var terrain := ZoneTerrain.at(get_tree(), at)
			pos = Vector3(at.x, terrain.ground_y(at) + spot[4], at.z)
		else:
			pos = o + Vector3(spot[2], spot[4], spot[3])
		if player:
			player.global_position = Vector3(pos.x, pos.y - (spot[4] as float) + 0.3, pos.z)
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			_hide_body(player)
		cam.global_position = pos
		cam.rotation = Vector3(deg_to_rad(float(spot[6])), deg_to_rad(float(spot[5])), 0)
		for i in 50:
			cam.make_current()
			if hud:
				hud.visible = false
			if player:
				_hide_body(player)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/qy_%s.png" % name)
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
