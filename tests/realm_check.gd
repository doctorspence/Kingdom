extends Node
## The open world (levels/realm/realm.gd, docs/approach/approach_plan.png), playing alone as the
## host. Zones are streamed: only the zone you start in is loaded at first, with one player,
## session, HUD and sky; Highcrown loads as you come near the village's north gate (the painted
## castle on the skyline gives way to it); nothing walls the road where they meet and the ground
## meets without a step; you walk out of the gate into the war camp with no loading, and the map
## and exploration switch to Highcrown as you cross. The Mire loads as you come out of the North
## Postern, and you walk down the Postern Stair into it (the stretch by Highcrown's gorge stays
## walled); far behind you, the Tithelands is let go. Fast travel back to the Crossroads loads it
## again and puts you there; Highcrown's underground is drawn where you can see it.
##   Godot_console --headless --path . --script res://tests/run.gd -- realm_check

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	print("realm_check")
	Net.world_scene = Net.REALM_SCENE
	_ok(Net.host_game() == OK, "host started")
	var p := await _wait_player()
	_ok(p != null, "the open world loaded with a player")
	if p == null:
		return _end()
	await _secs(2.0)
	var realm := get_tree().current_scene
	_ok(realm.call(&"is_loaded", "tithelands") and not realm.call(&"is_loaded", "highcrown") and not realm.call(&"is_loaded", "sallow_mire"),
			"only the zone you start in is loaded at first (%s)" % [realm.get(&"zones").keys()])
	for g in [&"game_session", &"day_night", &"player"]:
		_ok(get_tree().get_nodes_in_group(g).size() == 1, "one %s (%d)" % [g, get_tree().get_nodes_in_group(g).size()])
	_ok(realm.find_children("Hud", "", true, false).size() == 1, "one HUD")
	var tl: Node3D = realm.get(&"zones")["tithelands"]
	var stand_in := tl.get_node_or_null(^"Highcrown") as Node3D
	_ok(stand_in != null and stand_in.visible, "the painted castle stands on the skyline while Highcrown isn't loaded")

	# Come to the village's north gate: Highcrown loads (you stay on your feet meanwhile).
	var tt := tl.get_node(^"Terrain") as ZoneTerrain
	_clear_enemies()
	p.global_position = Vector3(0, tt.ground_y(Vector3(0, 0, -165)) + 0.3, -165)
	p.velocity = Vector3.ZERO
	var waited := await _until_loaded(realm, "highcrown", 60.0)
	_ok(waited >= 0.0, "Highcrown loads as you come to the gate (%.1f s)" % waited)
	if waited < 0.0:
		return _end()
	var hc: Node3D = realm.get(&"zones")["highcrown"]
	_ok(hc.global_position.is_equal_approx(Net.ZONE_ORIGINS["highcrown"]), "Highcrown stands at its place in the world %s" % hc.global_position)
	_ok(not stand_in.visible, "the painted castle gives way to the real one")
	_ok(absf(p.global_position.y - tt.ground_y(p.global_position)) < 1.0, "you stayed on your feet while it loaded")
	var pad_low := 1.0
	for c: Node3D in hc.get_node(^"Places").get_children():
		if c.has_meta(&"pad"):
			pad_low = minf(pad_low, float(hc.get_node(^"Terrain").call(&"in_pad", c.position.x, c.position.z)))
	_ok(pad_low > 0.9, "the ground is levelled under its shrines, as when it loads whole (%.2f)" % pad_low)

	# The border on the road: no wall, and the ground meets without a step.
	var space := p.get_world_3d().direct_space_state
	var road_y := tt.ground_y(Vector3(0, 0, -176))
	var q := PhysicsRayQueryParameters3D.create(Vector3(0, road_y + 1.2, -170), Vector3(0, road_y + 1.2, -200), 1)
	q.exclude = [p.get_rid()]
	var hit := space.intersect_ray(q)
	_ok(hit.is_empty(), "nothing walls the road at the border %s" % str([(hit.collider as Node).get_path(), (hit.position as Vector3).round()] if not hit.is_empty() else []))
	var worst := 0.0
	var worst_x := 0.0
	var x := -170.0
	while x <= 170.0:
		var a := tt.ground_y(Vector3(x, 0, -181.9))
		var b := (hc.get_node(^"Terrain") as ZoneTerrain).ground_y(Vector3(x, 0, -182.1))
		if absf(a - b) > worst:
			worst = absf(a - b)
			worst_x = x
		x += 5.0
	_ok(worst < 0.5, "the ground meets at the border without a step (worst %.2f m at x %.0f)" % [worst, worst_x])
	# They come one spawn point a frame, so a busy PC needs longer.
	var hc_enemies := []
	for i in 40:
		await _secs(0.5)
		hc_enemies = get_tree().get_nodes_in_group(&"enemies").filter(func(e: Node3D) -> bool: return hc.is_ancestor_of(e))
		if hc_enemies.size() > 20:
			break
	_ok(hc_enemies.size() > 20, "Highcrown's enemies are there (%d)" % hc_enemies.size())

	# Walk north out of the gate, over the border, into the camp.
	_clear_enemies()
	p.global_position = Vector3(0, tt.ground_y(Vector3(0, 0, -165)) + 0.3, -165)
	p.velocity = Vector3.ZERO
	(p.camera_rig as PlayerCamera).yaw = 0.0
	var scene_before := get_tree().current_scene
	var zones_seen := []
	Input.action_press("move_forward")
	var fell := false
	for i in 900:  # up to 15 s
		await get_tree().physics_frame
		(p.camera_rig as PlayerCamera).yaw = 0.0
		var z := p.zone()
		if z and not zones_seen.has(String(z.zone_id)):
			zones_seen.append(String(z.zone_id))
		var zz := ZoneTerrain.at(get_tree(), p.global_position)
		if zz and p.global_position.y < zz.ground_y(p.global_position) - 1.0:
			fell = true
		if p.global_position.z < -205.0:
			break
	Input.action_release("move_forward")
	print("  walked to %s, zones %s" % [p.global_position.round(), zones_seen])
	_ok(get_tree().current_scene == scene_before, "no loading: the same scene all the way")
	_ok(p.global_position.z < -200.0, "walked out of the village into the war camp (z %.0f)" % p.global_position.z)
	_ok(not fell, "never fell through the ground")
	_ok(zones_seen == ["tithelands", "highcrown"], "the zone you're in changed as you crossed (%s)" % [zones_seen])
	_ok(p.world_key().ends_with("/highcrown"), "exploration is filed under Highcrown now")
	await _secs(1.0)
	_ok(p.exploration.revealed_fraction(p.world_key()) > 0.0, "the map uncovers Highcrown as you walk in")

	# Out of the North Postern: the Mire loads; down the Postern Stair into it.
	var ht := hc.get_node(^"Terrain") as ZoneTerrain
	_clear_enemies()
	var start := hc.to_global(Vector3(36, 0, -108))
	p.global_position = Vector3(start.x, ht.ground_y(start) + 0.3, start.z)
	p.velocity = Vector3.ZERO
	waited = await _until_loaded(realm, "sallow_mire", 60.0)
	_ok(waited >= 0.0, "the Sallow Mire loads as you come out of the North Postern (%.1f s)" % waited)
	if waited < 0.0:
		return _end()
	var mire: Node3D = realm.get(&"zones")["sallow_mire"]
	_ok(mire.global_position.is_equal_approx(Net.ZONE_ORIGINS["sallow_mire"]), "the Mire lies at its place under the castle's north side %s" % mire.global_position)
	var mt := mire.get_node(^"Terrain") as ZoneTerrain
	var worst_m := 0.0
	var worst_mx := 0.0
	var xm := -150.0
	while xm <= 90.0:   # Highcrown's metres; east of 95 the gorge stretch stays walled
		var w := hc.to_global(Vector3(xm, 0, -117.9))
		var a2 := ht.ground_y(w)
		var b2 := mt.ground_y(w + Vector3(0, 0, -0.2))
		if absf(a2 - b2) > worst_m:
			worst_m = absf(a2 - b2)
			worst_mx = xm
		xm += 5.0
	_ok(worst_m < 0.5, "Highcrown's north side meets the Mire's cliff top without a step (worst %.2f m at x %.0f)" % [worst_m, worst_mx])
	var gq := PhysicsRayQueryParameters3D.create(hc.to_global(Vector3(130, 26, -108)), hc.to_global(Vector3(130, 26, -128)), 1)
	gq.exclude = [p.get_rid()]
	_ok(not space.intersect_ray(gq).is_empty(), "the border by Highcrown's gorge stays walled (no way round the castle)")
	var stuck := await _walk_back_stair(hc)
	_ok(stuck == "", "the Reliquary's back stair, which turns under the border, can be walked up and down%s" % stuck)
	_clear_enemies()
	p.global_position = Vector3(start.x, ht.ground_y(start) + 0.3, start.z)
	p.velocity = Vector3.ZERO
	var foot := mire.to_global(Vector3(0, 0, 134))
	var zones_m := []
	fell = false
	Input.action_press("move_forward")
	for i in 9000:  # up to 150 s
		await get_tree().physics_frame
		(p.camera_rig as PlayerCamera).yaw = 0.0
		var z := p.zone()
		if z and not zones_m.has(String(z.zone_id)):
			zones_m.append(String(z.zone_id))
		var zz := ZoneTerrain.at(get_tree(), p.global_position)
		if zz and p.global_position.y < zz.ground_y(p.global_position) - 1.0:
			fell = true
		if p.global_position.z < foot.z:
			break
	Input.action_release("move_forward")
	print("  walked to %s, zones %s" % [p.global_position.round(), zones_m])
	_ok(get_tree().current_scene == scene_before, "no loading on the way into the Mire")
	_ok(p.global_position.z < foot.z + 3.0, "walked down the back slope into the Mire (z %.0f)" % p.global_position.z)
	_ok(not fell, "never fell through the ground on the way")
	_ok(zones_m == ["highcrown", "sallow_mire"], "the zone you're in changed as you went down (%s)" % [zones_m])
	_ok(p.world_key().ends_with("/sallow_mire"), "exploration is filed under the Sallow Mire now")
	await _secs(1.5)
	_ok(not realm.call(&"is_loaded", "tithelands"), "the Tithelands, far behind you, is let go (%s)" % [realm.get(&"zones").keys()])
	_clear_enemies()

	# East along the Mire's track, over the border and into Blackthorn Vale: walked, no loading screen.
	waited = await _until_loaded(realm, "witch_hunter", 60.0)
	_ok(waited >= 0.0, "Blackthorn Vale loads while you are in the Mire (%.1f s)" % waited)
	if waited < 0.0:
		return _end()
	await _secs(3.0)
	var vale: Node3D = realm.get(&"zones")["witch_hunter"]
	var vt := vale.get_node(^"Terrain") as ZoneTerrain
	var edge_x := mire.global_position.x + mt.rect().end.x
	_ok(absf(vale.global_position.x + vt.rect().position.x - edge_x) < 0.01, "the Vale's west edge lies on the Mire's east edge (x %.0f)" % edge_x)
	var worst_v := 0.0
	var worst_vz := 0.0
	var ground_off := 0.0
	var zv := -90.0
	while zv <= 130.0:   # the Mire's metres; farther north the Vale's ridge stands over it as cliffs
		var a3 := mt.ground_y(mire.to_global(Vector3(131.9, 0, zv)))
		var b3 := vt.ground_y(mire.to_global(Vector3(132.1, 0, zv)))
		if absf(a3 - b3) > worst_v:
			worst_v = absf(a3 - b3)
			worst_vz = zv
		zv += 5.0
	_ok(absf(vale.to_global(Vector3(0, 0, 180)).x - edge_x) < 0.01, "the Vale's own south side, with its gatehouse, faces the Mire")
	for at in [Vector3(-150, 0, 58), Vector3(-75, 0, 5), Vector3(100, 0, -100), Vector3(60, 0, 90)]:
		var w3 := vale.to_global(at)
		ground_off = maxf(ground_off, absf(_terrain_hit(space, w3) - vt.ground_y(w3)))
	_ok(worst_v < 0.6, "the Mire's ground meets the Vale's without a step (worst %.2f m at z %.0f)" % [worst_v, worst_vz])
	_ok(ground_off < 0.3, "the Vale's ground stands where the game thinks it does (%.2f m off)" % ground_off)
	var wq := PhysicsRayQueryParameters3D.create(mire.to_global(Vector3(123, 0, 80)) + Vector3.UP * 45.0, mire.to_global(Vector3(143, 0, 80)) + Vector3.UP * 45.0, 1)
	_ok(not space.intersect_ray(wq).is_empty(), "south of the track the border stays walled")
	(vale.get_node(^"SpawnDirector") as SpawnDirector).populate(true)  # (cleared above, on the way down into the Mire)
	var vale_enemies := get_tree().get_nodes_in_group(&"enemies").filter(func(e: Node3D) -> bool: return vale.is_ancestor_of(e))
	_ok(vale_enemies.size() > 55, "the Vale's enemies are there (%d)" % vale_enemies.size())
	_clear_enemies()
	var from := mire.to_global(Vector3(113, 0, 10))
	p.global_position = Vector3(from.x, mt.ground_y(from) + 0.3, from.z)
	p.velocity = Vector3.ZERO
	var night_out := DayNight.away
	var zones_v := []
	fell = false
	var goals := [mire.to_global(Vector3(118, 0, -18)), mire.to_global(Vector3(120, 0, -32)), mire.to_global(Vector3(126, 0, -40)),
			mire.to_global(Vector3(134, 0, -41)), vale.to_global(Vector3(0, 0, 150))]  # up the bank and in through the gatehouse
	Input.action_press("move_forward")
	for i in 1800:  # up to 30 s
		await get_tree().physics_frame
		var to: Vector3 = goals[0] - p.global_position
		if Vector2(to.x, to.z).length() < 1.5:
			goals.pop_front()
			if goals.is_empty():
				break
		(p.camera_rig as PlayerCamera).yaw = atan2(-to.x, -to.z)
		var z := p.zone()
		if z and not zones_v.has(String(z.zone_id)):
			zones_v.append(String(z.zone_id))
		if z and p.global_position.y < z.ground_y(p.global_position) - 1.0:
			fell = true
	Input.action_release("move_forward")
	_ok(goals.is_empty() and not fell and zones_v == ["sallow_mire", "witch_hunter"] and get_tree().current_scene == scene_before,
			"walked out of the Mire into Blackthorn Vale with no loading (%s, %s)" % [p.global_position.round(), zones_v])
	await _secs(1.0)
	_ok(night_out < 0.5 and DayNight.away > 0.95, "its own dark sky closes in as you walk (%.2f, then %.2f)" % [night_out, DayNight.away])
	_ok(p.world_key().ends_with("/witch_hunter"), "exploration is filed under Blackthorn Vale now")
	_clear_enemies()

	# Fast travel to the Crossroads (the Tithelands isn't loaded): it loads, then you're there.
	for s: Array in [["tithelands", &"crossroads"], ["highcrown", &"hc_siege"]]:
		p.exploration.discover_shrine("%s/%s" % [Net.world_name, s[0]], s[1])
	var why := p.travel_to_zone_shrine("tithelands", "crossroads")
	var t_shrine: Shrine = null
	for i in 600:
		await _secs(0.1)
		t_shrine = Shrine.by_id(get_tree(), &"crossroads")
		if t_shrine and p.global_position.distance_to(t_shrine.spawn_transform().origin) < 2.0:
			break
	_ok(why == "" and t_shrine != null and p.global_position.distance_to(t_shrine.spawn_transform().origin) < 2.0 and get_tree().current_scene == scene_before,
			"fast travel from the Mire to the Crossroads loads the Tithelands and puts you there (%s)" % (why if why != "" else str(p.global_position.round())))

	# Highcrown's underground is drawn where you can see it, with the zone away from the origin.
	_clear_enemies()
	if not realm.call(&"is_loaded", "highcrown"):
		realm.call(&"ensure", "highcrown")
		await _until_loaded(realm, "highcrown", 60.0)
	hc = realm.get(&"zones")["highcrown"]
	for spot: Array in [["by the Midden drain", Vector3(-125.0, 8.3, -27.0)], ["in the Crypt Hall", Vector3(-68.4, -5.7, -16.0)]]:
		p.global_position = hc.to_global(spot[1])
		p.velocity = Vector3.ZERO
		await _secs(0.8)
		var meshes := get_tree().get_nodes_in_group(CastleWorks.UG_GROUP)
		var hidden := meshes.filter(func(n: Node3D) -> bool: return not n.visible).size()
		_ok(not meshes.is_empty() and hidden == 0, "the underground walls are drawn %s (%d of %d hidden)" % [spot[0], hidden, meshes.size()])
	# The Great Keep draws only the floor you are on: here too, far from the world's middle.
	var keep := hc.find_child("KeepFloors", true, false) as Node3D
	_ok(keep != null, "the Great Keep's floors are there")
	if keep:
		for i in 4:
			p.global_position = hc.to_global(Vector3(0.0, [24.0, 35.0, 46.0, 57.0][i] + 0.3, -84.5))   # away from the stair wells, where two floors show
			p.velocity = Vector3.ZERO
			await _secs(0.8)
			var drawn := range(4).filter(func(k: int) -> bool: return (keep.get_child(k) as Node3D).visible)
			_ok(drawn == [i], "on the Great Keep's floor %d that floor is drawn, and only that one %s" % [i + 1, drawn])
		p.global_position = hc.to_global(Vector3(-68.4, -5.7, -16.0))
		p.velocity = Vector3.ZERO
		await _secs(0.8)
	var cam := get_viewport().get_camera_3d()
	_ok(DayNight.indoor_boxes.any(func(b: Array) -> bool: return (b[0] as AABB).has_point(cam.global_position)),
			"the Crypt Hall counts as indoors for the light")
	_end()


## Seconds until the open world has that zone loaded, or -1 after `limit`.
func _until_loaded(realm: Node, id: String, limit: float) -> float:
	var t := 0.0
	while t < limit:
		if realm.call(&"is_loaded", id):
			return t
		await _secs(0.1)
		t += 0.1
	return -1.0


## A body the player's size walks the Reliquary's back stair to its top and down again: "" or where it stuck.
func _walk_back_stair(hc: Node3D) -> String:
	var way: Array = []
	for t: Array in load("res://levels/highcrown/highcrown_layout.gd").TUNNELS:
		if t[0] == "ReliquaryStair":
			way = (t[1] as Array).slice(1)   # from behind the Reliquary's back door, which opens as a shortcut
	if way.is_empty():
		return ": no such stair"
	var body := CharacterBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 5
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	body.add_child(cs)
	body.floor_snap_length = 0.5
	hc.add_child(body)
	body.position = (way[0] as Vector3) + Vector3(0, 0.2, 0)
	var back := way.duplicate()
	back.reverse()
	var stuck := ""
	for goal: Vector3 in way + back:
		var best := INF
		var still := 0
		while still < 60:
			var to := goal - body.position
			var flat := Vector2(to.x, to.z)
			if flat.length() < 0.3:
				break
			if flat.length() < best - 0.01:
				best = flat.length()
				still = 0
			still += 1
			var v := flat.normalized() * 5.0
			body.velocity = Vector3(v.x, 0.0 if body.is_on_floor() else body.velocity.y - 0.4, v.y)
			body.move_and_slide()
			if Engine.get_physics_frames() % 2 == 0 and still % 6 == 0:
				await get_tree().physics_frame
		if still >= 60 or absf(body.position.y - goal.y) > 1.2:
			var hit := body.get_last_slide_collision()
			stuck = ": stuck at %s on the way to %s (%s)" % [body.position.snappedf(0.1), goal, (hit.get_collider() as Node).name if hit and hit.get_collider() else "nothing"]
			break
	body.queue_free()
	return stuck


## The ground itself at a spot (Terrain3D), under whatever stands there.
func _terrain_hit(space: PhysicsDirectSpaceState3D, at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, 200, at.z), Vector3(at.x, -100, at.z), 1)
	for i in 12:
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return -INF
		if (hit.collider as Object).is_class("Terrain3D"):
			return (hit.position as Vector3).y
		q.exclude = q.exclude + [hit.rid]
	return -INF


func _ground(space: PhysicsDirectSpaceState3D, at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, 200, at.z), Vector3(at.x, -100, at.z), 1)
	var hit := space.intersect_ray(q)
	return (hit.position as Vector3).y if not hit.is_empty() else -INF


func _clear_enemies() -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()


func _wait_player() -> Player:
	for i in 1800:
		await get_tree().process_frame
		var cs := get_tree().current_scene
		if cs and cs.name == "Realm":
			var p := get_tree().get_first_node_in_group(&"local_player") as Player
			if p and p.is_inside_tree():
				return p
	return null


func _end() -> void:
	print("PASS: 0 problem(s)" if _fails == 0 else "FAIL: %d problem(s)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout
