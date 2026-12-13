extends Node
## Screenshots of the mill and its race and the weir crossing (not pass/fail). Windowed. Saves user://shots/mill_*.png
## Also prints the ground height on a grid ("PROBE ...") so the race and the crossing can be checked against the ground.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(90)
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	if OS.get_cmdline_user_args().has("probe"):
		for x in range(-112, -84, 2):
			var row := "PROBE x=%d:" % x
			for z in range(-12, 12, 2):
				row += " %5.2f" % terrain.height_at(x, z)
			print(row)
		print("PROBE cols z=-12..10 step 2")
		for z in range(-20, 6, 2):
			var row := "PROBE lane z=%d:" % z
			for x in range(-100, -82, 2):
				row += " %5.2f" % terrain.height_at(x, z)
			print(row)
		print("PROBE cols x=-100..-84 step 2")
		var wt: Transform3D = scene.get_node("Places/Weir").global_transform
		for lx in [3.5, 4.7, 6.0]:
			var row2 := "PROBE weir-local x=%.1f (local y, z -10..9):" % lx
			for lz in range(-10, 10):
				var w := wt * Vector3(lx, 0, lz)
				row2 += " %5.2f" % (terrain.height_at(w.x, w.z) - wt.origin.y)
			print(row2)
		for n in ["Mill", "Weir"]:
			var nd: Node3D = scene.get_node("Places/" + n)
			print("PROBE ", n, " ", nd.global_transform)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("probe2"):
		var wt2: Transform3D = scene.get_node("Places/Weir").global_transform
		for lx in [-2.0, -1.0, 0.0, 1.0, 2.0, 3.0, 4.0, 5.0]:
			for rng in [range(-16, -4), range(5, 15)]:
				var row3 := "CREST lx=%.0f lz %d..%d:" % [lx, rng[0], rng[-1]]
				for lz in rng:
					var w2 := wt2 * Vector3(lx, 0, lz)
					row3 += " %5.2f" % (terrain.height_at(w2.x, w2.z) - wt2.origin.y)
				print(row3)
		print("CAMP heights x -132..-92 step 4 (cols), z 12..46 step 2 (rows)")
		for z in range(12, 48, 2):
			var row4 := "CAMP z=%d:" % z
			for x in range(-132, -90, 4):
				row4 += " %5.1f" % terrain.height_at(x, z)
			print(row4)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("probe3"):
		print("BANK cols z = -2.6 -2.3 -1.3 -0.5 -0.3 0.0 0.3 0.6 1.0 1.5")
		var x3 := -108.0
		while x3 <= -90.9:
			var row5 := "BANK x=%.1f:" % x3
			for z3 in [-2.6, -2.3, -1.3, -0.5, -0.3, 0.0, 0.3, 0.6, 1.0, 1.5]:
				row5 += " %5.2f" % terrain.height_at(x3, z3)
			print(row5)
			x3 += 0.5
		print("PROBE Mill ", scene.get_node("Places/Mill").global_transform.origin)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("walk"):
		await _walk_test(scene, terrain)
		return
	var cam := Camera3D.new()
	cam.far = 600.0
	cam.fov = 60.0
	scene.add_child(cam)
	cam.current = true
	var tgt := Vector3(-103, 0, -1.5)
	tgt.y = terrain.height_at(tgt.x, tgt.z) + 1.5
	for s in [["a_south", Vector3(-104, 9, 20)], ["b_east", Vector3(-80, 7, -2)], ["c_north", Vector3(-104, 9, -26)], ["d_high", Vector3(-100, 40, 25)], ["e_west", Vector3(-128, 6, -1)], ["f_close", Vector3(-97, 9.0, 8.0)], ["g_pond", Vector3(-106, 8.2, -11.0)]]:
		var p: Vector3 = s[1]
		cam.global_position = Vector3(p.x, maxf(p.y, terrain.height_at(p.x, p.z) + 3.0), p.z)
		cam.look_at(tgt)
		await _frames(25)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/mill_%s.png" % s[0])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Walks the real player (held "move_forward", yaw steered at each waypoint) over the weir crest both ways,
## and over the footbridge, and reports whether each waypoint is reached and the lowest height on the way.
func _walk_test(scene: Node3D, terrain: ZoneTerrain) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node3D).global_position = Vector3(300, 0, 300)
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var wt: Transform3D = scene.get_node("Places/Weir").global_transform
	var L := load("res://game/world/building_landmarks.gd")
	var north: Array = [Vector2(4.7, 9.6)]
	for p: Vector2 in L.S_RAMP:
		north.append(Vector2(p.x, p.y) if p != L.S_RAMP[0] else Vector2(0.05, 7.0))
	north.reverse()
	# route A: south lane -> south ramp -> crest -> north ramp -> north lane
	var route_a: Array = []
	for p in L.S_RAMP.duplicate():
		route_a.append(p)
	route_a.reverse()
	route_a.insert(0, Vector2(4.7, 9.8))
	route_a.append(Vector2(0.05, 3.0))
	route_a.append(Vector2(0.05, -3.0))
	for p in L.N_RAMP:
		route_a.append(p)
	route_a.append(Vector2(3.0, -12.5))
	var fails := 0
	for sprint in [false]:
		for dirn in [1, -1]:
			var r: Array = route_a.duplicate()
			if dirn < 0:
				r.reverse()
			var wps: Array[Vector3] = []
			for q: Vector2 in r:
				wps.append(wt * Vector3(q.x, 0, q.y))
			var res := await _follow(player, terrain, wps, sprint)
			print("WALK crest %s %s: %s (reached %d/%d, lowest y above route %.2f, time %.1f s)" % ["sprint" if sprint else "run", "S->N" if dirn > 0 else "N->S", "PASS" if res[0] else "FAIL", res[1], wps.size(), res[2], res[3]])
			if not res[0]:
				fails += 1
	# footbridge: yard -> over the tailrace -> landing -> back (scene axes of the Mill node)
	var mt: Transform3D = scene.get_node("Places/Mill").global_transform
	var yard := mt * Vector3(4.0, 0, L.BRIDGE_Z)
	var land := mt * Vector3(7.9, 0, L.BRIDGE_Z)
	yard.y = terrain.height_at(yard.x, yard.z)
	for sprint in [false]:
		var res2 := await _follow(player, terrain, [yard, land], sprint)
		var res3 := await _follow(player, terrain, [land, yard], sprint)
		print("WALK bridge %s yard->landing %s, landing->yard %s" % ["sprint" if sprint else "run", "PASS" if res2[0] else "FAIL", "PASS" if res3[0] else "FAIL"])
		if not (res2[0] and res3[0]):
			fails += 1
	# miller's walkway: landing -> along the pond side -> the sluice end (winch at scene x 6.82, z -2) and back
	var ws: Array[Vector3] = []
	for q: Vector2 in [Vector2(7.7, L.BRIDGE_Z), Vector2(7.74, 4.0), Vector2(7.74, 1.0), Vector2(7.74, -1.0), Vector2(7.74, -2.0), Vector2(7.74, -2.9)]:
		var wq := mt * Vector3(q.x, 0, q.y)
		wq.y = mt.origin.y + 0.04
		ws.append(wq)
	var rw := await _follow(player, terrain, ws, false)
	var ws2: Array[Vector3] = ws.duplicate()
	ws2.reverse()
	var rb := await _follow(player, terrain, ws2, false)
	var wy := player.global_position.y - mt.origin.y
	print("WALK walkway landing->sluice %s, back %s (final y over mill floor %.2f, lowest above deck %.2f)" % ["PASS" if rw[0] else "FAIL", "PASS" if rb[0] else "FAIL", wy, minf(rw[2], rb[2])])
	if not (rw[0] and rb[0]) or minf(rw[2], rb[2]) < -0.6:
		fails += 1
	print("WALK_RESULT fails=%d" % fails)
	get_tree().quit(fails)


func _follow(player: Player, terrain: ZoneTerrain, wps: Array[Vector3], sprint: bool) -> Array:
	var start := wps[0]
	player.global_position = Vector3(start.x, terrain.height_at(start.x, start.z) + 1.5, start.z)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	await _physics(30)
	var reached := 1
	var low := 99.0
	var t := 0.0
	Input.action_press("move_forward")
	if sprint:
		Input.action_press("dodge_sprint")
	var i := 1
	while i < wps.size() and t < 60.0:
		var d := wps[i] - player.global_position
		d.y = 0.0
		if d.length() < 0.45:
			reached += 1
			i += 1
			continue
		player.camera_rig.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		low = minf(low, player.global_position.y - wps[mini(i, wps.size() - 1)].y)
	Input.action_release("move_forward")
	Input.action_release("dodge_sprint")
	if reached < wps.size():
		print("WALK stuck at ", player.global_position, " heading to ", wps[mini(i, wps.size() - 1)])
	await _physics(10)
	return [reached >= wps.size(), reached, low, t]


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
