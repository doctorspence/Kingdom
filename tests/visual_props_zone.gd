extends Node
## Free-camera screenshots of placed props in the Tithelands (not pass/fail). Windowed. Saves user://shots/pz_*.png.
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_props_zone  tx,tz,side_deg,dist,name[,height] ...
## With a sixth number the camera hangs that many metres above the ground at the target's side, looking down at it.
## The camera sits `dist` m from (tx, tz) on the side `side_deg` (0 = south of it, 90 = west of it), looking at it.


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(60)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	var cam := Camera3D.new()
	cam.fov = 60
	cam.far = 400
	get_tree().root.add_child(cam)
	var lamp := OmniLight3D.new()  # a work light, so dark corners can be judged
	lamp.omni_range = 25.0
	lamp.light_energy = 2.5
	lamp.position = Vector3(0, 0.5, 0)
	cam.add_child(lamp)
	for a in OS.get_cmdline_user_args().slice(1):
		var b := String(a).split(",")
		if b.size() < 5:
			continue
		var tx := float(b[0])
		var tz := float(b[1])
		var side := deg_to_rad(float(b[2]))
		var dist := float(b[3])
		var gy := terrain.height_at(tx, tz)
		var cx := tx + sin(side) * dist
		var cz := tz + cos(side) * dist
		# Park the player beside the camera (so the zone streams in) but out of the picture.
		player.global_position = Vector3(cx, terrain.height_at(cx, cz) + 0.2, cz) + Vector3(sin(side + 1.5), 0, cos(side + 1.5)) * 6.0
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		player.visible = false
		var cam_h := 1.7 + dist * 0.12
		if b.size() > 5:
			cam_h = float(b[5])
		cam.global_position = Vector3(cx, maxf(gy, terrain.height_at(cx, cz)) + cam_h, cz)
		lamp.omni_range = maxf(25.0, cam_h * 2.2)
		lamp.light_energy = 2.5 + (cam_h * 0.35 if b.size() > 5 else 0.0)
		cam.look_at(Vector3(tx, gy + 0.7, tz))
		cam.current = true
		await _frames(50)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/pz_%s.png" % b[4])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
