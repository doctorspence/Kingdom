extends Node
## The witch hunters of Blackthorn Vale (witch_hunter_play.gd POSTS): everyone is at his post, on
## his feet, at zone level; nobody sees the arrival or a shrine from his post; perched crossbowmen
## stay up and shoot; hunters fight and die; resting brings them back.
##   Godot_console --headless --path . --script res://tests/run.gd -- vale_hunters_check

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	print("vale_hunters_check")
	Net.world_scene = Net.ZONES["witch_hunter"]
	Net.arrival = "from_sallow_mire"
	_ok(Net.host_game() == OK, "host started in the Vale")
	var p := await _wait_player()
	_ok(p != null, "the Vale loaded")
	if p == null:
		return _end()
	await _secs(2.0)
	var scene := get_tree().current_scene
	var z := p.zone()
	var posts: Array = scene.POSTS
	var points := {}
	for sp: SpawnPoint in scene.get_node(^"EnemyPosts").get_children():
		points[String(sp.name)] = sp
	_ok(points.size() == posts.size(), "%d posts" % points.size())
	var hunters := 0
	var bows := 0
	for d: Dictionary in posts:
		var sp: SpawnPoint = points[d.node]
		var count: Vector2 = d.get("count", Vector2(1, 1))
		var here := sp.spawned.filter(func(e) -> bool: return is_instance_valid(e))
		_ok(here.size() >= count.x and here.size() <= count.y, "%s: %d on duty" % [d.node, here.size()])
		for e: Enemy in here:
			if e.data.id == &"enemy_wh_hunter":
				hunters += 1
			else:
				bows += 1
			var want := z.ground_y(e.global_position) + float(d.get("up", 0.0))
			_ok(absf(e.global_position.y - want) < 0.35, "%s stands at his height (%.2f m off)" % [e.name, e.global_position.y - want])
			_ok(_room(e), "%s isn't inside a wall or a prop" % e.name)
			_ok(e.data.level >= 15 and e.data.level <= 20, "%s is level %d" % [e.name, e.data.level])
	print("  info  %d hunters, %d crossbowmen" % [hunters, bows])
	_seen_from_posts(p)

	# Walk the player through a perched crossbowman's view: he shoots and stays up there.
	for name_: String in ["MarshBowTrack", "GateWallBow", "TownStairBow"]:
		await _bow_test(p, points[name_], posts.filter(func(d) -> bool: return d.node == name_)[0])
	# A fight with a hunter on the ground, then a rest.
	await _fight_test(p, points["MarshRoad"], scene)
	# The patrol moves along its road (the player close enough to keep it awake, but hidden).
	await _patrol_test(p, points["TownPatrol"])
	_end()


## Room for a body where he stands (feet lifted off the floor a little).
func _room(e: Enemy) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.3
	c.height = 1.3
	q.shape = c
	q.transform = Transform3D(Basis.IDENTITY, e.global_position + Vector3(0, 1.05, 0))
	q.collision_mask = 1
	return e.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## From his post, looking the way he looks, nobody has the arrival or a shrine's resting place in view.
func _seen_from_posts(p: Player) -> void:
	var safe := {"the arrival": p.global_position}
	for n in get_tree().get_nodes_in_group(&"interactables"):
		if n is Shrine:
			safe[(n as Shrine).shrine_name] = (n as Shrine).spawn_transform().origin
	var space := p.get_world_3d().direct_space_state
	for place: String in safe:
		var at: Vector3 = safe[place] + Vector3(0, 1.4, 0)
		var who := ""
		var nearest := INF
		for e: Enemy in get_tree().get_nodes_in_group(&"enemies"):
			var eye := e.global_position + Vector3(0, 1.6, 0)
			var to := at - eye
			nearest = minf(nearest, to.length())
			if to.length() > e.data.sight_range:
				continue
			if rad_to_deg(e.model.forward().angle_to(Vector3(to.x, 0, to.z))) > e.data.sight_angle * 0.5:
				continue
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at, 1)).is_empty():
				who += String(e.name) + " "
		_ok(who == "" and nearest > 15.0, "%s is out of sight (nearest enemy %.0f m) %s" % [place, nearest, who])


func _bow_test(p: Player, sp: SpawnPoint, d: Dictionary) -> void:
	var e: Enemy = sp.spawned[0]
	var up := e.global_position.y
	var from := Vector2(d.at)
	var at: Vector2 = from + (Vector2(d.look) - from).normalized() * 17.0
	var spot := Vector3(at.x - 180.0, 0, 180.0 - at.y)
	spot.y = p.zone().ground_y(spot) + 0.1
	_heal(p)
	p.global_position = spot
	p.velocity = Vector3.ZERO
	var shot := false
	var fighting := false
	var until := Time.get_ticks_msec() + 9000
	while Time.get_ticks_msec() < until and not shot:
		await get_tree().physics_frame
		_heal(p)
		fighting = fighting or e.is_fighting()
		shot = e.state == Enemy.State.ATTACK
	_ok(fighting and shot, "%s sees a player 17 m out and shoots" % e.name)
	_ok(absf(e.global_position.y - up) < 0.4, "%s stays on his perch" % e.name)
	await _go_away(p)


func _fight_test(p: Player, sp: SpawnPoint, scene: Node) -> void:
	var e: Enemy = sp.spawned[0]
	_heal(p)
	p.global_position = e.global_position + e.model.forward() * 6.0 + Vector3(0, 0.3, 0)
	var swung := false
	var hurt := false
	var until := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < until and not (swung and hurt):
		await get_tree().physics_frame
		swung = swung or e.state == Enemy.State.ATTACK
		hurt = hurt or p.health < p.max_health()
	_ok(swung, "a hunter comes and swings")
	_ok(hurt, "...and it hurts (%d of %d left)" % [p.health, p.max_health()])
	for x: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if x.is_fighting():
			x._die()
	await _secs(0.5)
	_ok(not is_instance_valid(e) or e.state == Enemy.State.DEAD, "he dies")
	await _go_away(p)
	scene.get_node(^"SpawnDirector").on_rest()
	await _secs(1.0)
	var back := sp.spawned.filter(func(x) -> bool: return is_instance_valid(x))
	_ok(back.size() == 1, "resting brings him back")


func _patrol_test(p: Player, sp: SpawnPoint) -> void:
	var e: Enemy = sp.spawned.filter(func(x) -> bool: return is_instance_valid(x))[0]
	# Out of sight south of the town, but within the 70 m that keeps the whole route awake.
	p.global_position = Vector3(125.0 - 180.0, 0, 180.0 - 112.0)
	p.global_position.y = p.zone().ground_y(p.global_position) + 0.1
	# All the way to the far end of the route, however long the pauses.
	var last := sp.global_transform * sp.patrol[sp.patrol.size() - 1]
	var nearest := INF
	var ticks := 0
	while ticks < 60 * 60 and nearest > 3.0 and is_instance_valid(e):
		await get_tree().physics_frame
		_heal(p)
		nearest = minf(nearest, Vector2(e.global_position.x - last.x, e.global_position.z - last.z).length())
		ticks += 1
	_ok(nearest <= 3.0, "the town patrol walks its road to the far end (%.1f m short, %.0f s)" % [nearest, ticks / 60.0])


func _go_away(p: Player) -> void:
	p.global_position = Vector3(8 - 180, 0, 180 - 132)
	p.global_position.y = p.zone().ground_y(p.global_position) + 0.1
	_heal(p)
	await _secs(1.5)


func _heal(p: Player) -> void:
	p.health = p.max_health()


func _end() -> void:
	print("vale_hunters_check: %s (%d failures)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _wait_player() -> Player:
	var until := Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		var cs := get_tree().current_scene
		if cs and cs.name == "BlackthornVale":
			var p := get_tree().get_first_node_in_group(&"local_player") as Player
			if p and p.is_inside_tree():
				return p
	return null


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout
