extends Node
## Timed pictures of the round 2 crows (not pass/fail). Windowed.
##   Godot --path . --resolution 1600x900 --script res://tests/run.gd -- visual_tithe_crows [flock:K1,K2] [far:14] [near:4]
## For each flock: a shot from far (perched), a shot from near right after the scare (lift, 1 s and 2.5 s),
## a shot while circling (9 s), then time is sped up until they land, and a last shot back on the perch.
## Saves user://shots/crows_<flock>_<n>_<what>.png

var scene: Node
var cam: Camera3D
var terrain: ZoneTerrain


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var only: Array = []
	var far_d := 14.0
	var near_d := 4.5
	var tod := 0.40
	for a in OS.get_cmdline_user_args().slice(1):
		var s := String(a)
		if s.begins_with("flock:"):
			only = Array(s.substr(6).split(","))
		elif s.begins_with("far:"):
			far_d = float(s.substr(4))
		elif s.begins_with("time:"):
			tod = float(s.substr(5))
		elif s.begins_with("near:"):
			near_d = float(s.substr(5))
	scene = load("res://levels/tithelands/tithelands.tscn").instantiate()
	var dn := scene.get_node_or_null("DayNight")
	if dn:
		dn.set("rain_chance", 0.0)
	get_tree().root.add_child(scene)
	await _frames(90)
	terrain = scene.get_node("Terrain")
	for n in ["Hud"]:
		var node := scene.get_node_or_null(n)
		if node:
			node.set("visible", false)
	if dn:
		dn.call("set_time", tod)
		DayNight.raining = false
	var player := get_tree().get_first_node_in_group(&"player") as Player
	player.global_position = Vector3(40.0, terrain.height_at(40.0, 100.0) + 0.2, 100.0)
	for m in player.find_children("*", "VisualInstance3D", true, false):
		(m as VisualInstance3D).visible = false
	cam = Camera3D.new()
	cam.far = 400.0
	cam.fov = 60.0
	scene.add_child(cam)
	cam.make_current()
	var crows := scene.get_node("OverhaulCrows")
	for fl in crows._flocks:
		var nm := String(fl.info["name"])
		if only.size() > 0 and not (nm in only):
			continue
		var c: Vector3 = fl.center
		var away := Vector2(fl.circ.x - c.x, fl.circ.z - c.z).normalized()
		# the camera stands on the side opposite the circling direction, so the birds fly toward the view
		var side := Vector3(-away.x, 0.0, -away.y)
		await _place(c, side, far_d)
		await _shot(nm, 0, "perched")
		await _place(c, side, near_d, 3.5)
		await _frames(4)
		for st in [[50, "lift1"], [60, "lift2"]]:
			await _frames(int(st[0]) - 0)
			await _shot(nm, 1, st[1])
		await _place(c, side, 20.0, 9.0)
		await _frames(420)
		await _shot(nm, 2, "circling")
		print("%s state %d, birds %d" % [nm, fl.state, fl.birds.size()])
		await _place(c, side, 60.0)
		Engine.time_scale = 8.0
		var guard := 0
		while fl.state != 0 and guard < 3000:
			await get_tree().process_frame
			guard += 1
		Engine.time_scale = 1.0
		print("%s landed after %d frames (state %d)" % [nm, guard, fl.state])
		await _place(c, side, far_d)
		await _frames(30)
		await _shot(nm, 3, "landed")
	get_tree().quit()


func _place(c: Vector3, side: Vector3, d: float, up := 0.3) -> void:
	var p := c + side * d + Vector3.UP * 2.0
	p.y = maxf(p.y, terrain.height_at(p.x, p.z) + 2.8)
	cam.global_position = p
	cam.look_at(c + Vector3.UP * up)
	print("cam ", cam.global_position, " -> ", c, " d ", d)
	await get_tree().process_frame


func _shot(nm: String, n: int, what: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/crows_%s_%d_%s.png" % [nm, n, what])
	print("shot ", nm, " ", what, " draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
