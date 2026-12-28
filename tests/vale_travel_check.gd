extends Node
## Blackthorn Vale (zone 4, levels/witch_hunter/vale.tscn) as part of the open world, playing alone as the host
## (owner, 2026-12-26: the maps touch, no loading screen). Walking in is in realm_check; here:
## - the Mire's east track is walkable by a player-sized body from the cutters' track to the border;
## - the Mire run on its own (as the checks do): its east end loads the open world, on the Vale's west edge;
## - the Vale has its four shrines on the ground and its name on the map;
## - fast travel between a Mire and a Vale shrine never loads;
## - a death pile comes back where it lay, and one from an old save is moved to where its zone lies now.
##   Godot_console --headless --path . --script res://tests/run.gd -- vale_travel_check

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	print("vale_travel_check")
	_ok(Net.REALM_ZONES.has("witch_hunter") and Net.scene_for("witch_hunter") == Net.REALM_SCENE,
			"the Vale is played in the open world")

	# 1. The Mire on its own: walk its east track.
	Net.world_scene = Net.ZONES["sallow_mire"]
	_ok(Net.host_game() == OK, "host started (the Mire on its own)")
	var p := await _wait_player("SallowMire")
	_ok(p != null, "the Mire loaded")
	if p == null:
		return _end()
	await _secs(1.0)
	_clear_enemies()
	await _walk_east_track(get_tree().current_scene)
	_clear_enemies()

	# 2. Through the east exit into the Vale.
	await _stand_in_exit("ToBlackthornVale")
	p = await _wait_player("Realm")
	_ok(p != null, "the Mire's east end loaded the open world")
	if p == null:
		return _end()
	await _secs(1.5)
	var vale := Net.zone_place("witch_hunter")
	var in_vale := vale.affine_inverse() * p.global_position
	var map_at := Vector2(in_vale.x + 180.0, 180.0 - in_vale.z)
	_ok(map_at.x < 16.0 and absf(map_at.y - 132.0) < 6.0, "arrived at the end of the Vale's west track (its own map: %s)" % map_at.round())
	_ok(p.zone() != null and String(p.zone().zone_id) == "witch_hunter" and p.zone().zone_name == "Blackthorn Vale",
			"in Blackthorn Vale")
	_ok(p.is_on_floor() or absf(p.global_position.y - p.zone().ground_y(p.global_position)) < 0.6, "standing on the ground")
	var shrines := get_tree().get_nodes_in_group(&"interactables").filter(func(n: Node) -> bool: return n is Shrine and String(n.get(&"shrine_id")).begins_with("wh_"))
	_ok(shrines.size() == 4, "four shrines (%d)" % shrines.size())
	for s: Shrine in shrines:
		var ground := p.zone().ground_y(s.global_position)
		_ok(absf(s.global_position.y - ground) < 0.3, "%s stands on the ground (%.2f m off)" % [s.shrine_name, s.global_position.y - ground])
		var spawn := s.spawn_transform().origin
		_ok(absf(spawn.y - p.zone().ground_y(spawn)) < 1.0, "%s: resting puts you on the ground" % s.shrine_name)
	var hud := get_tree().current_scene.find_children("Hud", "", true, false)
	var map: MapPanel = (hud[0] as Node).get(&"_map_panel") if not hud.is_empty() else null
	_ok(map != null, "the Vale has a map")
	if map:
		map.open(p, false)
		await _secs(0.2)
		_ok(map.view == "witch_hunter", "the map opens on the Vale (%s)" % map.view)
		map.close()

	# 3. Fast travel: to the Mire's stair, and back to the Vale's Abbey Road shrine.
	var scene := get_tree().current_scene
	for t: Array in [["sallow_mire", &"sm_stairfoot"], ["witch_hunter", &"wh_abbey_road"]]:
		_clear_enemies()
		p.exploration.discover_shrine("%s/%s" % [Net.world_name, t[0]], t[1])
		await _secs(0.3)
		if map:
			map.open(p, true)
			await _secs(0.2)
			map.choose(t[0], String(t[1]))
			for i in 150:  # up to 15 s: the zone may still be on its way in
				await _secs(0.1)
				var there := Shrine.by_id(get_tree(), t[1])
				if there and p.global_position.distance_to(there.spawn_transform().origin) < 3.0:
					print("  arrived after %.1f s" % (i * 0.1))
					break
		var shrine := Shrine.by_id(get_tree(), t[1])
		_ok(shrine != null and p.global_position.distance_to(shrine.spawn_transform().origin) < 3.0 and get_tree().current_scene == scene
				and String(p.zone().zone_id) == t[0], "fast travel to %s, no loading (%s)" % [t[1], p.global_position.round()])

	# 4. Death piles: saved by where they lie in their zone.
	var session := get_tree().get_first_node_in_group(&"game_session")
	var old: Dictionary = session._placed_pile({"zone": "witch_hunter", "where": [10.0, 5.0, -20.0]})
	_ok(Vector3(old.where[0], old.where[1], old.where[2]).is_equal_approx(vale * Vector3(10, 5, -20)), "an old save's pile lies in the Vale's new place")
	var kept: Dictionary = session._placed_pile({"zone": "witch_hunter", "where": [1.0, 1.0, 1.0], "at": [10.0, 5.0, -20.0]})
	_ok(kept.where == old.where, "a new save's pile goes by its place in the zone")
	_ok(session._placed_pile({"zone": "tithelands", "where": [1.0, 2.0, 3.0]}).where == [1.0, 2.0, 3.0], "the Tithelands' piles stay put")
	_end()


## A player-sized body follows the east track (sallow_mire_land.gd ROADS) from the cutters'
## track to the exit; reports where it sticks and the steepest stretch of ground under it.
func _walk_east_track(scene: Node) -> void:
	var terrain := scene.get_node(^"Terrain") as ZoneTerrain
	var land: Script = load("res://levels/sallow_mire/sallow_mire_land.gd")
	var line: PackedVector2Array
	for r: Dictionary in land.ROADS:
		var pts: PackedVector2Array = r.points
		if pts[pts.size() - 1].x > 190.0:
			line = pts
	_ok(line.size() > 0, "the Mire has an east track")
	if line.is_empty():
		return
	var pl := get_tree().get_first_node_in_group(&"local_player")
	if pl:
		pl.queue_free()
	var body := CharacterBody3D.new()
	body.floor_snap_length = 0.5
	body.floor_max_angle = deg_to_rad(46.0)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	body.add_child(shape)
	scene.add_child(body)
	var exit_at := (scene.find_child("ToBlackthornVale", true, false) as Node3D).global_position
	var pts: Array[Vector3] = []
	var steep := 0.0
	var prev := Vector3.INF
	for i in line.size():
		var a := Vector2(line[i])
		if a.x > exit_at.x:
			a = Vector2(exit_at.x, exit_at.z)
		var v := Vector3(a.x, terrain.height_at(a.x, a.y), a.y)
		pts.append(v)
		if a.x >= exit_at.x:
			break
	# steepest metre-to-metre grade along the track
	for i in range(1, pts.size()):
		var seg := pts[i] - pts[i - 1]
		var n := int(Vector2(seg.x, seg.z).length())
		for k in n:
			var q := pts[i - 1] + seg * (float(k) / n)
			var r := pts[i - 1] + seg * (float(k + 1) / n)
			var g := rad_to_deg(atan2(absf(terrain.height_at(r.x, r.z) - terrain.height_at(q.x, q.z)), Vector2(r.x - q.x, r.z - q.z).length()))
			steep = maxf(steep, g)
	_ok(steep < 30.0, "the track is never steeper than 30 degrees (steepest %.0f)" % steep)
	body.global_position = pts[0] + Vector3.UP * 0.3
	var stuck := 0
	var i := 1
	var best := INF
	var since := 0.0
	var t := 0.0
	while i < pts.size() and t < 120.0:
		await get_tree().physics_frame
		var delta := 1.0 / 60.0
		t += delta
		var to := pts[i] - body.global_position
		to.y = 0.0
		if to.length() < 0.8:
			i += 1
			best = INF
			since = 0.0
			continue
		var flat := to.normalized() * 4.5
		body.velocity = Vector3(flat.x, 0.0 if body.is_on_floor() else body.velocity.y - 20.0 * delta, flat.z)
		body.move_and_slide()
		if to.length() < best - 0.05:
			best = to.length()
			since = 0.0
		else:
			since += delta
		if since > 2.0:
			print("  STUCK on the east track at %s" % body.global_position.round())
			stuck += 1
			body.global_position = pts[i] + Vector3.UP * 0.3
			i += 1
			best = INF
			since = 0.0
	var end := body.global_position
	_ok(stuck == 0 and Vector2(end.x, end.z).distance_to(Vector2(exit_at.x, exit_at.z)) < 2.0,
			"walked the east track to the exit (%d stuck, ended %s)" % [stuck, end.round()])
	body.queue_free()
	# The real player again (the exit counts players).
	var session := scene.find_child("GameSession", true, false)
	session.call(&"_spawn_player", 1)
	await _secs(0.5)


func _end() -> void:
	print("PASS: 0 problem(s)" if _fails == 0 else "FAIL: %d problem(s)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)


func _clear_enemies() -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()


func _stand_in_exit(exit_name: String) -> void:
	var ex := get_tree().current_scene.find_child(exit_name, true, false) as Node3D
	_ok(ex != null, "exit %s exists" % exit_name)
	if ex == null:
		return
	var before := get_tree().current_scene
	for i in 80:  # keep putting the player there until the zone changes
		var p := get_tree().get_first_node_in_group(&"local_player") as Node3D
		if get_tree().current_scene != before or not is_instance_valid(ex):
			return
		if p:
			p.global_position = ex.global_position + Vector3.UP * 0.6
			p.set(&"velocity", Vector3.ZERO)
		await _secs(0.1)


func _wait_player(scene_name: String) -> Player:
	for i in 3600:
		await get_tree().process_frame
		var cs := get_tree().current_scene
		if cs and cs.name == scene_name:
			var p := get_tree().get_first_node_in_group(&"local_player") as Player
			if p and p.is_inside_tree() and not p.is_queued_for_deletion():
				return p
	return null


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout
