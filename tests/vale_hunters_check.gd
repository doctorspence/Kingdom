extends Node
## The witch hunters and the coven of Blackthorn Vale (vale.gd POSTS): everyone is at his post, on
## his feet, at zone level; nobody sees the arrival or a shrine from his post; perched crossbowmen
## stay up and shoot; hunters fight and die; resting brings them back.
##   Godot_console --headless --path . --script res://tests/run.gd -- vale_hunters_check

var _fails := 0
var _vale := Transform3D.IDENTITY  # where the zone stands in the open world, and which way round


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	print("vale_hunters_check")
	Net.world_scene = Net.REALM_SCENE
	Net.start_zone = "witch_hunter"
	Net.arrival = "from_sallow_mire"
	_ok(Net.host_game() == OK, "host started in the Vale")
	var p := await _wait_player()
	_ok(p != null, "the Vale loaded")
	if p == null:
		return _end()
	await _secs(2.0)
	var scene: Node3D = get_tree().current_scene.get(&"zones")["witch_hunter"]
	_vale = scene.global_transform
	var z := p.zone()
	var posts: Array = scene.POSTS
	var points := {}
	for sp: SpawnPoint in scene.get_node(^"EnemyPosts").get_children():
		points[String(sp.name)] = sp
	_ok(points.size() == posts.size(), "%d posts" % points.size())
	var kinds := {}
	for d: Dictionary in posts:
		var sp: SpawnPoint = points[d.node]
		var count: Vector2 = d.get("count", Vector2(1, 1))
		var here := sp.spawned.filter(func(e) -> bool: return is_instance_valid(e))
		if d.has("chance"):
			count.x = 0  # a rare: not always there
		_ok(here.size() >= count.x and here.size() <= count.y, "%s: %d on duty" % [d.node, here.size()])
		for e: Enemy in here:
			kinds[e.data.id] = kinds.get(e.data.id, 0) + 1
			var want := z.ground_y(e.global_position) + float(d.get("up", 0.0))
			_ok(absf(e.global_position.y - want) < 0.35, "%s stands at his height (%.2f m off)" % [e.name, e.global_position.y - want])
			_ok(_room(e), "%s isn't inside a wall or a prop" % e.name)
			_ok(e.data.level >= 15 and e.data.level <= 20, "%s is level %d" % [e.name, e.data.level])
	print("  info  ", kinds, "  ", kinds.values().reduce(func(a, b): return a + b), " in all")
	_seen_from_posts(p)

	# Walk the player through a perched crossbowman's view: he shoots and stays up there.
	for name_: String in ["MarshBowTrack", "GateWallBow", "TownStairBow"]:
		await _bow_test(p, points[name_], posts.filter(func(d) -> bool: return d.node == name_)[0])
	if "mother" in OS.get_cmdline_user_args():
		for i in 3:
			await _mother_test(p, points["CovenMother"])
			await _fight_test(p, points["MarshRoad"], scene)
		return _end()
	if "lore" in OS.get_cmdline_user_args():
		await _lore_test(p, scene)
		await _night_test(p, points["LastBrother"], scene)
		return _end()
	if "finder" in OS.get_cmdline_user_args():
		await _finder_test(p, points["Witchfinder"], scene)
		return _end()
	if "coven" in OS.get_cmdline_user_args():
		await _cast_test(p, points["WoodCircle"])
		await _cast_test(p, points["WoodClearing"])
		await _cast_test(p, points["MireCoven"])
		return _end()
	await _drowned_test(p, points["MireBoardwalk"])
	await _cast_test(p, points["WoodCircle"])
	# A fight with a hunter on the ground, then a rest.
	await _fight_test(p, points["MarshRoad"], scene)
	# The patrol moves along its road (the player close enough to keep it awake, but hidden).
	await _patrol_test(p, points["TownPatrol"])
	await _mother_test(p, points["CovenMother"])
	await _finder_test(p, points["Witchfinder"], scene)
	await _lore_test(p, scene)
	await _night_test(p, points["LastBrother"], scene)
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
	var spot := _vale * Vector3(at.x - 180.0, 0, 180.0 - at.y)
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


## The Drowned lie still until someone comes within 7 m.
func _drowned_test(p: Player, sp: SpawnPoint) -> void:
	var e: Enemy = sp.spawned[0]
	_put(p, e.global_position + Vector3(11.0, 0, 0))
	await _secs(2.0)
	_ok(e.state == Enemy.State.IDLE, "a Drowned lies still with a player 11 m off")
	_put(p, e.global_position + Vector3(5.0, 0, 0))
	var woke := false
	var until := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < until and not woke:
		await get_tree().physics_frame
		_heal(p)
		woke = e.is_fighting()
	_ok(woke, "...and rises at 5 m")
	await _go_away(p)


func _cast_test(p: Player, sp: SpawnPoint) -> void:
	var e: Enemy = sp.spawned[0]
	# In front of her (the way she watches), at the first spot with no tree in between.
	for deg: float in [0.0, 12.0, -12.0, 24.0, -24.0, 36.0, -36.0]:
		_put(p, e.global_position - sp.global_basis.z.rotated(Vector3.UP, deg_to_rad(deg)) * 11.0)
		await get_tree().physics_frame
		var ray := PhysicsRayQueryParameters3D.create(e.global_position + Vector3(0, 1.6, 0), p.global_position + Vector3(0, 1.4, 0), 1)
		if e.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			break
	var cast := false
	var until := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < until and not cast:
		await get_tree().physics_frame
		_heal(p)
		cast = e.state == Enemy.State.ATTACK
	if not cast:
		var eye := e.global_position + Vector3(0, 1.6, 0)
		var hit := e.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, p.global_position + Vector3(0, 1.4, 0), 1))
		print("  info  state ", e.state, ", ", e.global_position.distance_to(p.global_position), " m, in the way: ", hit.get("collider"))
	_ok(cast, "a Mire Witch sees a player 11 m off and casts")
	await _go_away(p)


## The Coven Mother: at half health two of her hounds come.
func _mother_test(p: Player, sp: SpawnPoint) -> void:
	var e: Enemy = sp.spawned[0]
	_put(p, e.global_position - sp.global_basis.z * 8.0)
	var until := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < until and not e.is_fighting():
		await get_tree().physics_frame
		_heal(p)
	_ok(e.is_fighting(), "the Coven Mother fights a player 8 m off")
	var hounds := func() -> int: return get_tree().get_nodes_in_group(&"enemies").filter(func(x: Enemy) -> bool:
		return x.data.id == &"enemy_vale_hound" and x.global_position.distance_to(e.global_position) < 12.0).size()
	var before: int = hounds.call()
	e.health = e.max_health * 0.45
	var hit := HitInfo.new()
	hit.attacker = p
	hit.damage = 5.0
	hit.origin = p.global_position
	e.receive_hit(hit)
	until = Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < until and hounds.call() < before + 2:
		await get_tree().physics_frame
		_heal(p)
	_ok(hounds.call() >= before + 2, "...and calls two hounds at half health")
	await _go_away(p)
	await _secs(4.0)


## The Witchfinder: he waits until you are in the church, the mist shuts all four doorways, he throws
## stakes from afar, calls two hunters at half health, and his death opens the way down for good.
func _finder_test(p: Player, sp: SpawnPoint, scene: Node) -> void:
	var e: Enemy = sp.spawned[0]
	var mist := scene.get_children().filter(func(n: Node) -> bool: return n is FogGate)
	var way_down := scene.get_node(^"SealedUndercroft")
	var room := scene.get_node(^"AbbeyArena") as BossRoom
	_ok(mist.size() == 4, "4 mist gates")
	_ok(room.contains(e.global_position), "the Witchfinder stands in his arena")
	_ok(not way_down.is_open(), "the way down is sealed")
	var floor_y := e.global_position.y + 0.1
	_stand(p, _nave(3.0, floor_y))  # outside the west door
	await _secs(2.5)
	_ok(not e.is_fighting() and not room.contains(p.global_position), "he leaves a player outside the west door alone")
	_ok(not room.contains(room.pile_point()), "a death pile waits outside the door")
	# In through the west door by hand.
	var west: FogGate = mist[0]
	west.interact(p)
	_ok(room.contains(p.global_position), "the mist lets you in")
	_stand(p, _nave(31.0, floor_y))
	var stake := false
	var sealed := false
	var until := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < until and not (stake and sealed):
		await get_tree().physics_frame
		_heal(p)
		if e.global_position.distance_to(p.global_position) < 7.0:
			_stand(p, _nave(12.0 if (_vale.affine_inverse() * p.global_position).x > 28.0 else 40.0, floor_y))
		stake = stake or (e.state == Enemy.State.ATTACK and e._attack.attack != null and e._attack.attack.projectile_speed > 0.0)
		sealed = sealed or mist.all(func(g: FogGate) -> bool: return g.is_sealed())
	_ok(e.is_fighting() or stake, "he fights a player in the nave")
	_ok(sealed, "the mist shuts all four ways")
	_ok(stake, "he throws a stake at a player who keeps away")
	var before := _near(e, &"enemy_wh_hunter")
	e.health = e.max_health * 0.45
	var hit := HitInfo.new()
	hit.attacker = p
	hit.damage = 5.0
	hit.origin = p.global_position
	e.receive_hit(hit)
	until = Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < until and _near(e, &"enemy_wh_hunter") < before + 2:
		await get_tree().physics_frame
		_heal(p)
	_ok(_near(e, &"enemy_wh_hunter") >= before + 2, "he calls two hunters at half health")
	e._die()
	await _secs(2.5)
	_ok(way_down.is_open() and WorldState.get_flag(&"vale_witchfinder_killed", false), "his death opens the way down")
	_ok(Loot._host_drops.values().any(func(d: Dictionary) -> bool: return String(d.item.get("id", d.item.get("base", ""))) == "item_witchfinders_hat"), "his hat falls the first time")
	_ok(mist.all(func(g: FogGate) -> bool: return not g.is_sealed()), "the mist opens again")
	for x: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if x.is_fighting():
			x._die()
	await _go_away(p)
	scene.get_node(^"SpawnDirector").on_rest()
	await _secs(1.5)
	_ok(sp.spawned.filter(func(x) -> bool: return is_instance_valid(x)).size() == 1 and way_down.is_open(), "he is back after a rest; the way down stays open")


## Every found thing can be reached on foot, reads when you press interact, and closes when you walk off.
func _lore_test(p: Player, scene: Node) -> void:
	var lore := scene.get_node(^"Lore")
	_ok(lore.notes.size() == 6, "6 things to find")
	for n: Node3D in lore.notes.values():
		var stood := false
		for i in 16:
			var a := TAU * i / 16.0
			var at: Vector3 = n.global_position + Vector3(cos(a), 0, sin(a)) * 1.5
			var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0), at - Vector3(0, 3.5, 0), 1)
			var hit: Dictionary = n.get_world_3d().direct_space_state.intersect_ray(q)
			if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
				continue
			var c := CapsuleShape3D.new()
			c.radius = 0.3
			c.height = 1.4
			var sq := PhysicsShapeQueryParameters3D.new()
			sq.shape = c
			sq.transform = Transform3D(Basis.IDENTITY, hit.position + Vector3(0, 1.1, 0))
			sq.collision_mask = 1
			if not n.get_world_3d().direct_space_state.intersect_shape(sq, 1).is_empty():
				continue
			_stand(p, hit.position + Vector3(0, 0.05, 0))
			await _secs(0.4)
			if p.nearest_interactable() == n:
				stood = true
				break
		_ok(stood, "%s: you can stand by it and it is what you'd use" % n.name)
		n.interact(p)
		_ok(n.is_open() and n.text.length() > 40, "%s opens" % n.name)
		_stand(p, p.global_position + Vector3(0, 6.0, 0))
		await _secs(0.2)
		_ok(not n.is_open(), "%s closes when you leave" % n.name)
	await _go_away(p)


## Night: torches, the ridge camp asleep, the Last Brother and his bell. By day he is gone.
func _night_test(p: Player, sp: SpawnPoint, scene: Node) -> void:
	var sky := scene.get_node(^"Weather")
	var lore := scene.get_node(^"Lore")
	sky.set_time("night")
	await _secs(1.5)
	_ok(DayNight.night_at(p.global_position) > 0.9, "the valley's night counts as night")
	_ok(is_equal_approx(sp.spawned[0].night_sight(), 1.0), "the hunters see as far as before in the dark")
	_ok(sp.spawned.size() == 1 and lore.bell_should_ring(), "the Last Brother walks and the bell rings")
	var witch: Enemy = null
	for e: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if e.data.id == &"enemy_vale_witch":
			witch = e
	var dark := witch.make_hit(0).damage
	sky.set_time("sunrise")
	await _secs(1.0)
	_ok(absf(DayNight.night_at(p.global_position) - 0.25) < 0.05, "a dim sunrise comes (night %.2f)" % DayNight.night_at(p.global_position))
	_ok(not sp.spawned.any(func(x) -> bool: return is_instance_valid(x)) and not lore.bell_should_ring(), "by day he is gone and the bell is still")
	_ok(is_equal_approx(dark, witch.make_hit(0).damage * 1.15 / lerpf(1.0, 1.15, DayNight.night_at(witch.global_position))), "the coven hits 15% harder at night")
	scene.get_node(^"SpawnDirector").on_rest()
	await _secs(1.0)
	_ok(sp.spawned.is_empty(), "a rest by day doesn't bring him")
	# The clock: a third of it sunrise and sunset, the rest night, never bright, and saved with the world.
	var dark_share := 0.0
	var brightest := 0.0
	for i in 200:
		sky.load_dict({"time": i / 200.0, "raining": true})
		dark_share += 1.0 / 200.0 if sky.night_amount > 0.95 else 0.0
		brightest = maxf(brightest, sky._base.ambient * sky._base.exposure + sky._base.moon)
	_ok(dark_share > 0.65 and dark_share < 0.75, "it is night %d%% of the time" % roundi(dark_share * 100.0))
	_ok(brightest < 2.5, "it never gets light (at most %.2f; night is 2.09)" % brightest)
	sky.load_dict({"time": 0.42, "raining": true})
	var session := get_tree().get_first_node_in_group(&"game_session")
	var saved: Dictionary = session.world_data().time
	_ok(absf(float(saved.time) - 0.42) < 0.01 and saved.raining, "the time goes into the save, with the other zones' rain")
	sky.set_time("night")
	await _secs(1.0)
	_ok(sp.spawned.size() == 1, "he is back when night falls")
	await _fight_named(p, sp.spawned[0])


## A named enemy notices the player in front of him and swings.
func _fight_named(p: Player, e: Enemy) -> void:
	_stand(p, e.global_position + e.model.forward() * 5.0 + Vector3(0, 0.3, 0))
	var swung := false
	var until := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < until and not swung:
		await get_tree().physics_frame
		_heal(p)
		swung = e.state == Enemy.State.ATTACK
	if not swung:
		print("    state %s, %.1f m off, %.1f m up, player health %.0f" % [Enemy.State.keys()[e.state], e.global_position.distance_to(p.global_position), p.global_position.y - e.global_position.y, p.health])
	_ok(swung, "%s fights" % e.data.display_name)
	await _go_away(p)


## A spot along the middle of the church, x in the zone's metres.
func _nave(x: float, floor_y: float) -> Vector3:
	var at := _vale * Vector3(x, 0, -93.0)
	return Vector3(at.x, floor_y + 0.1, at.z)


func _stand(p: Player, at: Vector3) -> void:
	_heal(p)
	p.global_position = at
	p.velocity = Vector3.ZERO


func _near(e: Enemy, id: StringName) -> int:
	return get_tree().get_nodes_in_group(&"enemies").filter(func(x: Enemy) -> bool:
		return x.data.id == id and x.global_position.distance_to(e.global_position) < 14.0).size()


func _put(p: Player, at: Vector3) -> void:
	_heal(p)
	at.y = p.zone().ground_y(at) + 0.1
	p.global_position = at
	p.velocity = Vector3.ZERO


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
	if not swung:
		print("  info  state ", e.state, ", ", e.global_position.distance_to(p.global_position), " m, target ", e.target, ", player hp ", p.health, ", down ", p.is_out_of_fight())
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
	p.global_position = _vale * Vector3(125.0 - 180.0, 0, 180.0 - 112.0)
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
	p.global_position = _vale * Vector3(8 - 180, 0, 180 - 132)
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
		if cs and cs.name == "Realm" and cs.call(&"is_loaded", "witch_hunter"):
			var p := get_tree().get_first_node_in_group(&"local_player") as Player
			if p and p.is_inside_tree():
				return p
	return null


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout
