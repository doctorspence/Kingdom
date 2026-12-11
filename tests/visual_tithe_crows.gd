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
	var perch := false
	var kinds: Array = ["fence", "wall", "tree", "cart", "ground"]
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
		elif s == "perch":
			perch = true
		elif s.begins_with("kinds:"):
			kinds = Array(s.substr(6).split(","))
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
	if perch:
		await _perch_run(kinds, tod)
		get_tree().quit()
		return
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


## Round 4: the perched crows (OverhaulPerchCrows). `perch [kinds:fence,wall,tree,cart,ground] [time:0.4]`
## Per kind: a close perched shot (the node is paused so the camera does not scare it), then the scare at 6 m
## (lift 0.8 s, 2 s), time sped up until every bird is down, and a shot of where the group landed.
## Also prints took_off / landed signals and the draw calls.
func _perch_run(kinds: Array, tod: float) -> void:
	var pc := scene.get_node("OverhaulPerchCrows")
	pc.took_off.connect(func(where, n): print("SIGNAL took_off ", where, " birds ", n))
	pc.landed.connect(func(where): print("SIGNAL landed ", where))
	print("perch crows: birds ", pc.birds.size(), " sites ", pc.sites.size(), " slots ", pc.slots.size(), " violations ", pc.violations.size(), " rejected ", pc.rejected)
	for kind in kinds:
		var bird = null
		for b in pc.birds:
			if pc.slots[b.slot].kind == kind and not pc.sites[pc.slots[b.slot].site].corridor:
				bird = b
				break
		if bird == null:
			# no bird starts here: move one onto the first free slot of that kind (test only)
			for sl in pc.slots:
				if sl.kind == kind and sl.owner == -1:
					bird = pc.birds[0]
					pc.slots[bird.slot].owner = -1
					bird.slot = pc.slots.find(sl)
					sl.owner = bird.id
					bird.pos = sl.pos
					bird.dirty = true
					pc._write(bird, 0.0, 0.0, 0.0)
					break
		if bird == null:
			print("no bird of kind ", kind)
			continue
		var c: Vector3 = bird.pos
		var side := Vector3(0.7, 0.0, 0.7).normalized()
		pc.set_process(false)
		await _place(c, side, 3.2, 0.05)
		await _frames(3)
		await _shot("P" + kind, 0, "perched")
		pc.set_process(true)
		pc._check = 1.0
		await _place(c, side, 6.0, 0.8)
		await _frames(20)
		await _shot("P" + kind, 1, "lift1")
		await _frames(50)
		await _shot("P" + kind, 2, "lift2")
		await _place(c, side, 24.0, 6.0)
		await _frames(30)
		await _shot("P" + kind, 3, "away")
		Engine.time_scale = 8.0
		var guard := 0
		while guard < 4000:
			var up := false
			for b in pc.birds:
				if b.state != 0:
					up = true
			if not up:
				break
			await get_tree().process_frame
			guard += 1
		Engine.time_scale = 1.0
		print(kind, " all down after ", guard, " frames, bird now at ", bird.pos)
		await _place(bird.pos, side, 5.0, 0.1)
		pc.set_process(false)
		await _frames(3)
		await _shot("P" + kind, 4, "landed")
		pc.set_process(true)
		pc._check = 0.0
		# step away so the next kind starts clean
		await _place(Vector3(40, 0, 100), side, 3.0, 0.0)
		await _frames(10)
