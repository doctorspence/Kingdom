extends Node
## The open world (levels/realm/realm.gd, docs/approach/approach_plan.png), playing alone as the
## host: the Tithelands, Highcrown and the Sallow Mire load side by side, with one player,
## session, HUD and sky; you also walk out of the North Postern down the Postern Stair into the
## Mire (no loading; the stretch by Highcrown's gorge stays walled so the castle can't be gone
## round);
## nothing walls the road where they meet and the ground meets without a step; you walk out of
## the village's north gate over the border into the war camp with no loading (the same scene
## all the way), and the map and exploration switch to Highcrown as you cross; Highcrown's
## enemies are there; fast travel between the two zones' shrines doesn't load either.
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
	var tl := realm.get_node_or_null(^"Tithelands") as Node3D
	var hc := realm.get_node_or_null(^"Highcrown") as Node3D
	var mire := realm.get_node_or_null(^"SallowMire") as Node3D
	_ok(tl != null and hc != null and mire != null, "the Tithelands, Highcrown and the Sallow Mire are all loaded")
	if tl == null or hc == null or mire == null:
		return _end()
	_ok(mire.global_position.is_equal_approx(Net.ZONE_ORIGINS["sallow_mire"]), "the Mire lies at its place under the castle's north side %s" % mire.global_position)
	_ok(hc.global_position.is_equal_approx(Net.ZONE_ORIGINS["highcrown"]), "Highcrown stands at its place in the world %s" % hc.global_position)
	for g in [&"game_session", &"day_night", &"player"]:
		_ok(get_tree().get_nodes_in_group(g).size() == 1, "one %s (%d)" % [g, get_tree().get_nodes_in_group(g).size()])
	_ok(realm.find_children("Hud", "", true, false).size() == 1, "one HUD")
	_ok(tl.get_node_or_null(^"Highcrown") == null, "the stand-in castle on the Tithelands' skyline is gone (the real one is there)")

	# The border on the road: no wall, and the ground meets without a step.
	var space := p.get_world_3d().direct_space_state
	var tt := tl.get_node(^"Terrain") as ZoneTerrain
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

	var hc_enemies := get_tree().get_nodes_in_group(&"enemies").filter(func(e: Node3D) -> bool: return hc.is_ancestor_of(e))
	_ok(hc_enemies.size() > 20, "Highcrown's enemies are there (%d)" % hc_enemies.size())
	# Walk north from inside the village, out of the gate, over the border, into the camp.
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
		if p.global_position.z < -225.0:
			break
	Input.action_release("move_forward")
	print("  walked to %s, zones %s" % [p.global_position.round(), zones_seen])
	_ok(get_tree().current_scene == scene_before, "no loading: the same scene all the way")
	_ok(p.global_position.z < -215.0, "walked out of the village into the war camp (z %.0f)" % p.global_position.z)
	_ok(not fell, "never fell through the ground")
	_ok(zones_seen == ["tithelands", "highcrown"], "the zone you're in changed as you crossed (%s)" % [zones_seen])
	_ok(p.world_key().ends_with("/highcrown"), "exploration is filed under Highcrown now")
	await _secs(1.0)
	var hc_key := p.world_key()
	_ok(p.exploration.revealed_fraction(hc_key) > 0.0, "the map uncovers Highcrown as you walk in")

	# Out of the North Postern, down the Postern Stair, into the Mire.
	var ht := hc.get_node(^"Terrain") as ZoneTerrain
	var mt := mire.get_node(^"Terrain") as ZoneTerrain
	var worst_m := 0.0
	var worst_mx := 0.0
	var xm := -150.0
	while xm <= 90.0:   # Highcrown's metres; east of 95 the gorge stretch stays walled
		var w := hc.to_global(Vector3(xm, 0, -229.9))
		var a2 := ht.ground_y(w)
		var b2 := mt.ground_y(w + Vector3(0, 0, -0.2))
		if absf(a2 - b2) > worst_m:
			worst_m = absf(a2 - b2)
			worst_mx = xm
		xm += 5.0
	_ok(worst_m < 0.5, "Highcrown's north side meets the Mire's cliff top without a step (worst %.2f m at x %.0f)" % [worst_m, worst_mx])
	var gq := PhysicsRayQueryParameters3D.create(hc.to_global(Vector3(130, 15, -215)), hc.to_global(Vector3(130, 15, -245)), 1)
	gq.exclude = [p.get_rid()]
	_ok(not space.intersect_ray(gq).is_empty(), "the border by Highcrown's gorge stays walled (no way round the castle)")
	_clear_enemies()
	var start := hc.to_global(Vector3(36, 0, -125))
	p.global_position = Vector3(start.x, ht.ground_y(start) + 0.3, start.z)
	p.velocity = Vector3.ZERO
	var foot := mire.to_global(Vector3(0, 0, 112))
	var zones_m := []
	fell = false
	Input.action_press("move_forward")
	for i in 3600:  # up to 60 s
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
	_ok(p.global_position.z < foot.z + 3.0, "walked down the Postern Stair to its foot in the Mire (z %.0f)" % p.global_position.z)
	_ok(not fell, "never fell through the ground on the way")
	_ok(zones_m == ["highcrown", "sallow_mire"], "the zone you're in changed as you went down (%s)" % [zones_m])
	_ok(p.world_key().ends_with("/sallow_mire"), "exploration is filed under the Sallow Mire now")
	_clear_enemies()

	# Fast travel between the two zones' shrines: no loading either.
	var t_shrine := Shrine.by_id(get_tree(), &"crossroads")
	var h_shrine := Shrine.by_id(get_tree(), &"hc_siege")
	_ok(t_shrine != null and h_shrine != null, "both zones' shrines are loaded")
	if t_shrine and h_shrine:
		for s: Shrine in [t_shrine, h_shrine]:
			var sz := ZoneTerrain.at(get_tree(), s.global_position)
			p.exploration.discover_shrine("%s/%s" % [Net.world_name, sz.zone_id], s.shrine_id)
		_clear_enemies()
		await _secs(0.3)
		var why := p.travel_to_zone_shrine("tithelands", "crossroads")
		await _secs(0.5)
		_ok(why == "" and p.global_position.distance_to(t_shrine.spawn_transform().origin) < 2.0 and get_tree().current_scene == scene_before,
				"fast travel from Highcrown to the Crossroads, no loading (%s)" % (why if why != "" else "ok"))

	# Highcrown's underground is drawn where you can see it, with the zone away from the origin.
	_clear_enemies()
	for spot: Array in [["by the Midden drain", Vector3(-125.0, 8.3, -27.0)], ["in the Crypt Hall", Vector3(-68.4, -5.7, -16.0)]]:
		p.global_position = hc.to_global(spot[1])
		p.velocity = Vector3.ZERO
		await _secs(0.8)
		var meshes := get_tree().get_nodes_in_group(CastleWorks.UG_GROUP)
		var hidden := meshes.filter(func(n: Node3D) -> bool: return not n.visible).size()
		_ok(not meshes.is_empty() and hidden == 0, "the underground walls are drawn %s (%d of %d hidden)" % [spot[0], hidden, meshes.size()])
	var cam := get_viewport().get_camera_3d()
	_ok(DayNight.indoor_boxes.any(func(b: Array) -> bool: return (b[0] as AABB).has_point(cam.global_position)),
			"the Crypt Hall counts as indoors for the light")
	_end()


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
