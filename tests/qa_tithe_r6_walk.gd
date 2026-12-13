extends Node
## QA (round 6 of the Tithelands overhaul): real-player walks. Headless:
##   Godot --headless --path . --script res://tests/run.gd -- qa_tithe_r6_walk [only:<part>,<part>]
## Parts: crest (the weir crest both ways, run and sprint), bridge (the tailrace footbridge and the miller's walkway),
## kerb (from the mill yard toward the tailrace: does the new kerb keep you out of the trench?), doors (into and out
## of every standing 1.3x cottage), tower (up and down the watchtower ladder, a step onto the floor), lookout (the same
## at Hobb's lookout), trench (in the tailrace trench: can you get out east; can you get in by jumping the kerb or
## off the footbridge), ramp (up the Tithe Road into the Knights' yard and back down).
## Waypoints are fixed world/local numbers, so the same file runs on the round-5 worktree for a before/after
## (parts that need round-6 code skip themselves there).
## Exit code = number of failed walks (the kerb part only reports).

var scene: Node3D
var terrain: ZoneTerrain
var player: Player
var fails := 0
var only: PackedStringArray = []


func _ready() -> void:
	_run.call_deferred()


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _want(part: String) -> bool:
	return only.is_empty() or only.has(part)


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only:"):
			only = a.substr(5).split(",")
	scene = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _physics(200)
	terrain = scene.get_node("Terrain")
	player = get_tree().get_first_node_in_group(&"player") as Player
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node3D).global_position = Vector3(300, 0, 300)
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var L: GDScript = load("res://game/world/building_landmarks.gd")
	var has_r6: bool = L.get_script_constant_map().has("N_RAMP")
	if _want("crest"):
		if has_r6:
			await _crest(L)
		else:
			print("SKIP crest (no round-6 crest in this build)")
	if _want("bridge"):
		if has_r6:
			await _bridge(L)
		else:
			print("SKIP bridge (no round-6 footbridge in this build)")
	if _want("kerb"):
		await _kerb()
	if _want("trench"):
		await _trench()
	if _want("pond"):
		await _pond()
	if _want("doors"):
		await _doors()
	if _want("tower"):
		await _ladder("Places/Watchtower/Ladder", Vector3(0, 0, 1.0))
	if _want("lookout"):
		await _ladder("Places/HobbLookout/Ladder", Vector3(0, 0, -0.8))
	if _want("ramp"):
		await _ramp()
	print("QA_R6_WALK %s: %d failed walk(s)" % ["PASS" if fails == 0 else "FAIL", fails])
	get_tree().quit(fails)


func _place(p: Vector3) -> void:
	if player.state != Player.State.MOVE:
		player.call("_set_state", Player.State.MOVE)   # a failed part must not leave the next one on a ladder
	player.global_position = Vector3(p.x, terrain.height_at(p.x, p.z) + 0.6, p.z) if is_nan(p.y) else p
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	await _physics(30)


## Hold forward along world waypoints (y of each = the height the route should be at, or NAN = ground).
## Returns [all reached, reached count, lowest (player y - route y) after the start, seconds, end position].
func _follow(wps: Array, sprint: bool, limit := 40.0) -> Array:
	await _place(wps[0])
	var reached := 1
	var low := 99.0
	var t := 0.0
	Input.action_press("move_forward")
	if sprint:
		Input.action_press("dodge_sprint")
	var i := 1
	while i < wps.size() and t < limit:
		var w: Vector3 = wps[i]
		var d := w - player.global_position
		d.y = 0.0
		if d.length() < 0.5:
			reached += 1
			i += 1
			continue
		player.camera_rig.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var ry := w.y if not is_nan(w.y) else terrain.height_at(player.global_position.x, player.global_position.z)
		low = minf(low, player.global_position.y - ry)
	Input.action_release("move_forward")
	Input.action_release("dodge_sprint")
	await _physics(10)
	if reached < wps.size():
		var tgt: Vector3 = wps[mini(i, wps.size() - 1)]
		var why := ""
		var dir := Vector3(tgt.x - player.global_position.x, 0, tgt.z - player.global_position.z).normalized()
		for hy: float in [0.15, 0.4, 1.0, 1.7]:
			var a := player.global_position + Vector3(0, hy, 0)
			var q := PhysicsRayQueryParameters3D.create(a, a + dir * 1.2)
			q.exclude = [player.get_rid()]
			var h := scene.get_world_3d().direct_space_state.intersect_ray(q)
			why += " | %.2f m up: %s" % [hy, "clear" if h.is_empty() else "%s at %.2f m" % [String(h.collider.get_path()).replace("/root/Tithelands/", ""), a.distance_to(h.position)]]
		print("  stuck at %s heading to %s (state %d)%s" % [player.global_position, tgt, player.state, why])
	return [reached >= wps.size(), reached, low, t, player.global_position]


# ------------------------------------------------------------------ crest

func _crest(L: GDScript) -> void:
	var wt: Transform3D = scene.get_node("Places/Weir").global_transform
	var deck_y := wt.origin.y + float(L.CREST_TOP)
	var nr: Array = L.N_RAMP
	var sr: Array = L.S_RAMP
	# lane south of the river -> south ramp -> deck -> north ramp -> lane north (independent of visual_mill's route)
	var loc: Array = [Vector2(6.5, 10.0)]
	for k in range(sr.size() - 1, 0, -1):
		loc.append(sr[k])
	loc.append_array([Vector2(0.05, 6.5), Vector2(0.05, 2.0), Vector2(0.05, -2.0), Vector2(0.05, -6.5)])
	for k in range(1, nr.size()):
		loc.append(nr[k])
	loc.append(Vector2(4.5, -12.5))
	for sprint: bool in [false, true]:
		for dirn: int in [1, -1]:
			var pts := loc.duplicate()
			if dirn < 0:
				pts.reverse()
			var wps: Array = []
			for q: Vector2 in pts:
				var w := wt * Vector3(q.x, 0, q.y)
				w.y = deck_y if absf(q.y) < 6.9 and absf(q.x) < 0.2 else NAN
				wps.append(w)
			var r := await _follow(wps, sprint)
			# fell in = below the deck by more than 0.5 m while between the deck ends
			var ok: bool = r[0] and r[2] > -0.5
			print("WALK crest %-6s %s: %s (reached %d/%d, lowest vs route %.2f m, %.1f s)" % ["sprint" if sprint else "run", "S->N" if dirn > 0 else "N->S", "PASS" if ok else "FAIL", r[1], wps.size(), r[2], r[3]])
			if not ok:
				fails += 1


# ------------------------------------------------------------------ footbridge and walkway

func _bridge(L: GDScript) -> void:
	var mt: Transform3D = scene.get_node("Places/Mill").global_transform
	var bz: float = L.BRIDGE_Z
	var deck := mt.origin.y + 0.04
	var yard := mt * Vector3(3.6, 0, bz)
	yard.y = NAN
	var mid := mt * Vector3(6.0, 0, bz)
	mid.y = deck
	var landing := mt * Vector3(7.8, 0, bz)
	landing.y = deck
	for pair: Array in [[[yard, mid, landing], "yard->landing"], [[landing, mid, yard], "landing->yard"]]:
		var r := await _follow(pair[0], false, 15.0)
		var ok: bool = r[0] and r[2] > -0.5
		print("WALK footbridge %s: %s (lowest vs route %.2f m, %.1f s)" % [pair[1], "PASS" if ok else "FAIL", r[2], r[3]])
		if not ok:
			fails += 1
	var ws: Array = []
	for q: Vector2 in [Vector2(7.8, bz), Vector2(7.75, 4.0), Vector2(7.75, 1.0), Vector2(7.75, -1.0), Vector2(7.75, -2.8)]:
		var w := mt * Vector3(q.x, 0, q.y)
		w.y = deck
		ws.append(w)
	var r1 := await _follow(ws, false, 20.0)
	var back := ws.duplicate()
	back.reverse()
	var r2 := await _follow(back, false, 20.0)
	for rr: Array in [[r1, "landing->sluice"], [r2, "sluice->landing"]]:
		var res: Array = rr[0]
		var ok: bool = res[0] and res[2] > -0.5
		print("WALK walkway %s: %s (lowest vs deck %.2f m, %.1f s)" % [rr[1], "PASS" if ok else "FAIL", res[2], res[3]])
		if not ok:
			fails += 1
	# Sideways off the walkway toward the pond: the rail must stop you.
	var side := mt * Vector3(7.75, 0, 1.0)
	side.y = deck + 0.3
	var off := mt * Vector3(11.0, 0, 1.0)
	off.y = deck
	var r3 := await _follow([side, off], true, 3.0)
	var pos: Vector3 = r3[4]
	var held := (pos.y - deck) > -0.5
	print("WALK walkway sprint into the pond-side rail: %s (end y vs deck %.2f m)" % ["held" if held else "went over into the pond", pos.y - deck])
	if not held:
		fails += 1


# ------------------------------------------------------------------ kerb

func _kerb() -> void:
	# From the yard south of the tailrace (world z +2.5) run north (yaw 0 = -z) toward the trench (z -0.3 .. -2.3).
	for x: float in [-99.6, -97.0, -96.2, -95.0, -94.2]:
		var start := Vector3(x, NAN, 1.6)
		await _place(start)
		var y0 := player.global_position.y
		Input.action_press("move_forward")
		for i in 150:
			player.camera_rig.yaw = 0.0
			await get_tree().physics_frame
		Input.action_release("move_forward")
		await _physics(20)
		var p := player.global_position
		var fell := p.y < y0 - 1.0
		var what := ""
		for hy: float in [0.2, 0.5, 1.0]:
			var a := p + Vector3(0, hy, 0)
			var q := PhysicsRayQueryParameters3D.create(a, a + Vector3(0, 0, -1.0))
			q.exclude = [player.get_rid()]
			var h := scene.get_world_3d().direct_space_state.intersect_ray(q)
			what += " | %.1f m up: %s" % [hy, "clear" if h.is_empty() else "%s at z %.2f (shape at %s size %s)" % [String(h.collider.get_path()).replace("/root/Tithelands/", ""), h.position.z, _shape_info(h)[0], _shape_info(h)[1]]]
		var g2 := ""
		for zz: float in [0.5, 0.0, -0.3, -0.6, -1.0, -1.5]:
			g2 += " %.1f:%.2f" % [zz, terrain.height_at(p.x, zz)]
		print("KERB   north of the stop%s; ground z:y%s" % [what, g2])
		print("KERB from (%.1f, 1.6) north for 2.5 s -> (%.1f, %.2f, %.1f): %s" % [x, p.x, p.y, p.z, "dropped into the trench (%.1f m down)" % (y0 - p.y) if fell else "kept out (%.1f m down)" % (y0 - p.y)])


func _shape_info(h: Dictionary) -> Array:
	var co := h.collider as CollisionObject3D
	if co == null:
		return ["?", "?"]
	var cs := co.shape_owner_get_owner(co.shape_find_owner(h.shape)) as CollisionShape3D
	if cs == null:
		return ["?", "?"]
	var sz: Variant = (cs.shape as BoxShape3D).size if cs.shape is BoxShape3D else cs.shape.get_class()
	return [cs.global_position.snappedf(0.01), sz]


# ------------------------------------------------------------------ trench

func _ray_name(a: Vector3, b: Vector3) -> String:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	q.exclude = [player.get_rid()]
	var h := scene.get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty():
		return "clear"
	var si := _shape_info(h)
	return "%s at %s (shape at %s size %s)" % [String(h.collider.get_path()).replace("/root/Tithelands/", ""), h.position.snappedf(0.01), si[0], si[1]]


func _trench() -> void:
	# 1. In the trench at x -97 (z -1.3), run east (yaw -90): where do you stop, and what stops you?
	var fy := terrain.height_at(-97.0, -1.3)
	await _place(Vector3(-97.0, fy + 0.3, -1.3))
	Input.action_press("move_forward")
	for i in 300:
		player.camera_rig.yaw = deg_to_rad(-90.0)
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _physics(10)
	var p := player.global_position
	print("TRENCH from (-97, -1.3) east 5 s -> %s %s" % [p.snappedf(0.01), "OUT" if p.x > -92.0 or p.y > fy + 0.8 else "still in the trench"])
	for hy: float in [0.3, 1.0, 1.6]:
		print("TRENCH   east of the stop, %.1f m up: %s" % [hy, _ray_name(p + Vector3(0, hy, 0), p + Vector3(1.5, hy, 0))])
	print("TRENCH   straight up from the stop: %s" % _ray_name(p + Vector3(0, 0.3, 0), p + Vector3(0, 3.0, 0)))
	# 2. Ways in: run at the kerb from the yard and jump; sprint off the footbridge's log side and jump.
	for x: float in [-99.6, -97.0, -96.4, -95.6]:
		await _place(Vector3(x, NAN, 2.0))
		var y0 := player.global_position.y
		Input.action_press("move_forward")
		Input.action_press("dodge_sprint")
		for i in 120:
			player.camera_rig.yaw = 0.0
			if player.global_position.z < 0.5 and i % 20 == 0:
				Input.action_press("jump")
			elif i % 20 == 3:
				Input.action_release("jump")
			await get_tree().physics_frame
		Input.action_release("move_forward")
		Input.action_release("dodge_sprint")
		Input.action_release("jump")
		await _physics(40)
		var q := player.global_position
		print("TRENCH jump the kerb at x %.1f: -> %s %s" % [x, q.snappedf(0.01), "IN THE TRENCH (%.1f m down)" % (y0 - q.y) if q.y < y0 - 1.0 else "kept out"])
	var mt: Transform3D = scene.get_node("Places/Mill").global_transform
	var L: GDScript = load("res://game/world/building_landmarks.gd")
	if L.get_script_constant_map().has("BRIDGE_Z"):
		var on_deck := mt * Vector3(6.0, 0.04, float(L.BRIDGE_Z))
		var off_log := mt * Vector3(6.0, 0.04, float(L.BRIDGE_Z) - 3.0)   # the log side (-z scene = world -x)
		for jump: bool in [false, true]:
			await _place(on_deck + Vector3(0, 0.1, 0))
			var y0 := player.global_position.y
			Input.action_press("move_forward")
			Input.action_press("dodge_sprint")
			for i in 90:
				var d := off_log - player.global_position
				player.camera_rig.yaw = atan2(-d.x, -d.z)
				if jump and i == 8:
					Input.action_press("jump")
				if i == 12:
					Input.action_release("jump")
				await get_tree().physics_frame
			Input.action_release("move_forward")
			Input.action_release("dodge_sprint")
			await _physics(40)
			var q := player.global_position
			print("TRENCH sprint%s off the footbridge's log side -> %s %s" % [" + jump" if jump else "", q.snappedf(0.01), "IN THE TRENCH (%.1f m down)" % (y0 - q.y) if q.y < y0 - 1.0 else "stayed up"])


# ------------------------------------------------------------------ pond (round 6 fix: the gap at the trimmed race wall)

func _in_trench(p: Vector3) -> bool:
	return p.x > -101.0 and p.x < -94.4 and p.z > -2.35 and p.z < -0.25 and p.y < 7.0


func _pond() -> void:
	# Starts: where a walker ends after slipping through the gap; the pond bank further in; in the pond by the crest.
	var wt: Transform3D = scene.get_node("Places/Weir").global_transform
	var by_crest := wt * Vector3(-1.6, 0, 0.0)
	var starts := [Vector3(-95.3, NAN, -2.8), Vector3(-96.5, NAN, -3.6), Vector3(by_crest.x, NAN, by_crest.z)]
	for st: Vector3 in starts:
		var row := "POND from (%.1f, %.1f) ground %.2f:" % [st.x, st.z, terrain.height_at(st.x, st.z)]
		var outs := 0
		for k in 8:
			var yaw := deg_to_rad(45.0 * k)
			await _place(st)
			Input.action_press("move_forward")
			for i in 360:
				player.camera_rig.yaw = yaw
				await get_tree().physics_frame
			Input.action_release("move_forward")
			await _physics(10)
			var p := player.global_position
			var g := terrain.height_at(p.x, p.z)
			var where := "trench" if _in_trench(p) else ("dry" if p.y > 7.2 else "water/bank")
			if where == "dry":
				outs += 1
			row += " [%d deg -> (%.1f, %.2f, %.1f) %s]" % [45 * k, p.x, p.y, p.z, where]
		print(row)
		print("POND   %d of 8 headings reach dry ground (y > 7.2) in 6 s; %s" % [outs, "OK" if outs > 0 else "TRAPPED"])
		if outs == 0:
			fails += 1
	# Can a player walking along the yard edge at the gap slip into the trench or the pond?
	for x: float in [-95.2, -94.9, -94.6]:
		await _place(Vector3(x, NAN, 1.0))
		var y0 := player.global_position.y
		Input.action_press("move_forward")
		for i in 240:
			player.camera_rig.yaw = 0.0
			await get_tree().physics_frame
		Input.action_release("move_forward")
		await _physics(20)
		var p := player.global_position
		print("GAP walk north from (%.1f, 1.0) -> (%.1f, %.2f, %.1f) %s" % [x, p.x, p.y, p.z, "TRENCH" if _in_trench(p) else ("pond/bank, %.1f m down" % (y0 - p.y) if p.y < y0 - 1.0 else "stayed up")])


# ------------------------------------------------------------------ cottage doors

func _doors() -> void:
	var space := scene.get_world_3d().direct_space_state
	for nm: String in ["Farm1", "Farm2", "HamletCottage", "VillageW", "VillageE", "VillageS"]:
		var n := scene.get_node("Places/" + nm) as Node3D
		var model := n.get_node("Model") as Node3D
		var mt := model.global_transform
		var hz := 0.0
		for cs in model.find_children("*", "CollisionShape3D", true, false):
			var s := cs as CollisionShape3D
			if s.shape is BoxShape3D and absf((s.shape as BoxShape3D).size.y - 0.6) < 0.01 and absf(s.transform.origin.y + 0.2) < 0.02:
				hz = (s.shape as BoxShape3D).size.z * 0.5 + 0.21
		# find the door: rays at 1.2 m (local) from outside the +z face inward
		var open: Array = []
		var x := -2.0
		while x <= 2.0:
			var a := mt * Vector3(x, 1.2, hz + 1.5)
			var b := mt * Vector3(x, 1.2, hz - 0.8)
			var q := PhysicsRayQueryParameters3D.create(a, b)
			if space.intersect_ray(q).is_empty():
				open.append(x)
			x += 0.1
		if open.is_empty():
			print("WALK door %s: FAIL no open doorway found on the +z face" % nm)
			fails += 1
			continue
		# the longest run of open rays
		var best := [open[0], open[0]]
		var cur := [open[0], open[0]]
		for i in range(1, open.size()):
			if float(open[i]) - float(cur[1]) < 0.15:
				cur[1] = open[i]
			else:
				cur = [open[i], open[i]]
			if float(cur[1]) - float(cur[0]) > float(best[1]) - float(best[0]):
				best = cur.duplicate()
		var dx := (float(best[0]) + float(best[1])) * 0.5
		var width := (float(best[1]) - float(best[0]) + 0.1) * mt.basis.get_scale().x
		var outside := mt * Vector3(dx, 0, hz + 2.5)
		outside.y = NAN
		var sill := mt * Vector3(dx, 0, hz + 0.3)
		sill.y = NAN
		var inside := mt * Vector3(dx * 0.5, 0, -0.3)
		inside.y = NAN
		# the step at the door: first solid surface straight down just outside and just inside the wall
		var ys: Array = []
		for lz: float in [hz + 0.35, hz - 0.6]:
			var p := mt * Vector3(dx, 0, lz)
			var hq := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.0, 0), p + Vector3(0, -2.0, 0))
			hq.exclude = [player.get_rid()]
			var hh := space.intersect_ray(hq)
			ys.append(hh.position.y if not hh.is_empty() else NAN)
		print("STEP door %-13s outside %.3f inside %.3f: step %.3f m" % [nm, ys[0], ys[1], float(ys[1]) - float(ys[0])])
		var r_in := await _follow([outside, sill, inside], false, 12.0)
		var in_y: float = r_in[4].y - n.global_position.y
		var r_out := await _follow([inside, sill, outside], false, 12.0)
		var ok: bool = r_in[0] and r_out[0]
		print("WALK door %-13s doorway %.2f m wide (open rays at local x %.1f..%.1f): in %s (%.1f s, floor %.2f m over the node), out %s (%.1f s)" % [nm, width, best[0], best[1], "PASS" if r_in[0] else "FAIL", r_in[3], in_y, "PASS" if r_out[0] else "FAIL", r_out[3]])
		if not ok:
			fails += 1


# ------------------------------------------------------------------ ladders

func _ladder(path: String, walk_off: Vector3) -> void:
	var l := scene.get_node_or_null(path) as Ladder
	if l == null:
		print("SKIP %s (no Ladder node in this build)" % path)
		return
	var front := l.global_transform * Vector3(0, 0, 0.7)
	await _place(Vector3(front.x, NAN, front.z))
	l.interact(player)
	await _physics(2)
	if player.state != Player.State.CLIMB:
		print("WALK ladder %s: FAIL could not grab the ladder (state %d)" % [path, player.state])
		fails += 1
		return
	Input.action_press("move_forward")
	var t := 0
	while t < 1500 and not (player.state == Player.State.MOVE and t > 30):
		await get_tree().physics_frame
		t += 1
	Input.action_release("move_forward")
	await _physics(60)
	var top := l.top_exit_point()
	var at_top := player.global_position
	var up_ok := player.state == Player.State.MOVE and absf(at_top.y - top.y) < 0.35
	# a step further onto the floor (away from the ladder), then stand a second
	var away := l.global_transform * (l.top_exit + walk_off)
	var r := await _follow([at_top, Vector3(away.x, top.y, away.z)], false, 4.0)
	await _physics(60)
	var stood := player.global_position
	var floor_ok: bool = absf(stood.y - top.y) < 0.35
	print("WALK ladder %s up: %s (%.1f s, top exit y %.2f, stood at %.2f; a step onto the floor %s, then y %.2f)" % [path, "PASS" if up_ok else "FAIL", t / 60.0, top.y, at_top.y, "reached" if r[0] else "not reached", stood.y])
	if not (up_ok and floor_ok):
		fails += 1
	# and down again from the top
	await _place(top + Vector3(0, 0.3, 0))
	l.interact(player)
	await _physics(2)
	Input.action_press("move_back")
	t = 0
	while t < 1500 and not (player.state == Player.State.MOVE and t > 30):
		await get_tree().physics_frame
		t += 1
	Input.action_release("move_back")
	await _physics(60)
	var g := terrain.height_at(player.global_position.x, player.global_position.z)
	var down_ok := player.state == Player.State.MOVE and absf(player.global_position.y - g) < 0.8
	print("WALK ladder %s down: %s (%.1f s, ended %.2f m over the ground)" % [path, "PASS" if down_ok else "FAIL", t / 60.0, player.global_position.y - g])
	if not down_ok:
		fails += 1


# ------------------------------------------------------------------ gap ramp

func _ramp() -> void:
	var up := [Vector3(6.5, NAN, -48.0), Vector3(5.6, NAN, -56.0), Vector3(3.0, NAN, -72.0), Vector3(0.5, NAN, -82.0), Vector3(-2.0, NAN, -92.0), Vector3(-1.0, NAN, -100.0)]
	var prof := "RAMP ground along the road (z: y):"
	for zz in range(-50, -104, -6):
		var xx := 5.6 if zz > -56 else lerpf(5.6, -2.0, clampf((-56.0 - zz) / 36.0, 0.0, 1.0))
		prof += " %d:%.1f" % [zz, terrain.height_at(xx, zz)]
	print(prof)
	var steep := 0.0
	var zq := -52.0
	while zq > -100.0:
		var xa := lerpf(5.6, -2.0, clampf((-56.0 - zq) / 36.0, 0.0, 1.0))
		var xb := lerpf(5.6, -2.0, clampf((-56.0 - (zq - 1.0)) / 36.0, 0.0, 1.0))
		var s := absf(terrain.height_at(xb, zq - 1.0) - terrain.height_at(xa, zq)) / Vector2(xb - xa, 1.0).length()
		steep = maxf(steep, rad_to_deg(atan(s)))
		zq -= 1.0
	print("RAMP steepest 1 m step on the road line: %.1f degrees" % steep)
	for sprint: bool in [false, true]:
		var r := await _follow(up, sprint, 40.0)
		var dn := up.duplicate()
		dn.reverse()
		var r2 := await _follow(dn, sprint, 40.0)
		print("WALK gap ramp %-6s up: %s (%.1f s, reached %d/%d)  down: %s (%.1f s)" % ["sprint" if sprint else "run", "PASS" if r[0] else "FAIL", r[3], r[1], up.size(), "PASS" if r2[0] else "FAIL", r2[3]])
		if not (r[0] and r2[0]):
			fails += 1
