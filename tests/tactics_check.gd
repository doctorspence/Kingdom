extends Node
## Automated check of "dangerous but fair" group fighting (EnemyTactics, ENEMY_LIFE_PLAN.md):
## blows from different enemies never land together, every swing can be read (longer from
## behind), one of a group goes for your back, drinking brings them in, friends who see a
## fight close by join it, archers move for a clear shot, and hitting one that is walking
## home turns it round.
##   ... --headless --script res://tests/run.gd -- tactics_check

## A floor of its own, south of the sandbox's walls and dummies.
const C := Vector3(0, 0, -150)
const FAR := Vector3(0, 0.05, -330)

var player: Player
var failures := 0
var _arena: Node
var _walls: Array[Node] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_arena = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(_arena)
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	_clear()
	_box(C + Vector3(0, -0.5, -40), Vector3(400, 1, 400))
	await _go_to(FAR)

	await _blows_take_turns(["bandit_sword", "bandit_sword", "bandit_sword", "bandit_sword"], 30.0)
	await _blows_take_turns(["hound", "hound", "hound", "bandit_sword"], 20.0)
	await _blows_take_turns(["bandit_sword", "bandit_sword", "bandit_archer", "bandit_archer"], 30.0)
	await _one_goes_behind()
	await _drinking_brings_them_in()
	await _friends_who_see_it_join()
	await _archer_finds_a_shot()
	await _hit_while_walking_home()

	print("\n%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


## A gang on one player: note when every blow arrives (swings and arrows), how long
## after its swing began, and from which side.
func _blows_take_turns(kinds: Array, seconds: float) -> void:
	await _go_to(C + Vector3(0, 0.05, 0))
	var gang: Array[Enemy] = []
	for i in kinds.size():
		var a := TAU * i / kinds.size() + 0.4
		var far := 11.0 if "archer" in String(kinds[i]) else 4.0
		var e := await _add(kinds[i], C + Vector3(cos(a), 0, sin(a)) * far)
		e.data = e.data.duplicate()
		e.data.leash_range = 80.0
		gang.append(e)
	for e in gang:
		e._called = true
		e._aggro(player, false)
	var blows: Array[Array] = []   # [time the blow arrives, enemy]
	var began := {}                # enemy -> [time, from behind]
	var seen := {}                 # enemy -> attack windows already counted
	var front_lead := INF
	var rear_lead := INF
	var most := 0
	var swings := 0
	var last_state := {}
	var t := 0.0
	while t < seconds:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		player._iframe_timer = 1.0
		player.health = player.max_health()
		var swinging := 0
		for e in gang:
			var attacking := e.state == Enemy.State.ATTACK and e._attack.attack != null
			var fresh: bool = attacking and (last_state.get(e, -1) != Enemy.State.ATTACK or e._attack.t < float(seen.get(e, [0.0, {}])[0]))
			last_state[e] = e.state
			if not attacking:
				continue
			var a := e._attack.attack
			var archer := e.data.keep_distance > 0.0
			if not archer:
				swinging += 1
			if fresh:
				swings += 1
				began[e] = [t, e.tactics.is_behind(player)]
				seen[e] = [0.0, {}]
			seen[e][0] = e._attack.t
			var w := e._attack._window()
			if a.projectile_speed > 0.0:
				w = 0 if e._shot else -1
			if w >= 0 and not seen[e][1].has(w):
				seen[e][1][w] = true
				var flight := 0.0
				if a.projectile_speed > 0.0:
					flight = e.global_position.distance_to(player.global_position) / a.projectile_speed
				blows.append([t + flight, e])
				if w == 0 and a.projectile_speed <= 0.0:
					var lead: float = t - float(began[e][0])
					if began[e][1]:
						rear_lead = minf(rear_lead, lead)
					else:
						front_lead = minf(front_lead, lead)
		most = maxi(most, swinging)
	blows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var closest := INF
	for i in range(1, blows.size()):
		if blows[i][1] != blows[i - 1][1]:
			closest = minf(closest, blows[i][0] - blows[i - 1][0])
	print("     %s: %d swings, %d blows, closest two from different enemies %.2f s, quickest blow %.2f s (front) %.2f s (behind)"
			% [", ".join(kinds), swings, blows.size(), closest, front_lead, rear_lead])
	# (a little under the rule: hit-stop and the 60 Hz steps move a blow by a few frames)
	_check("blows from different enemies never land together (%.2f s apart at least)" % closest, closest >= EnemyTactics.STRIKE_GAP - 0.1)
	_check("...but the pressure stays on (%d blows in %d s)" % [blows.size(), int(seconds)], blows.size() >= seconds * 0.5)
	_check("...still at most two swinging at once (%d)" % most, most <= Enemy.MAX_ATTACKERS)
	_check("...every swing can be read (%.2f s at least)" % front_lead, front_lead >= EnemyTactics.MIN_LEAD - 0.06)
	if rear_lead < INF:
		_check("...and from behind you get longer (%.2f s at least)" % rear_lead, rear_lead >= EnemyTactics.REAR_LEAD - 0.06)
	await _reset_area()


func _one_goes_behind() -> void:
	await _go_to(C + Vector3(0, 0.05, 0))
	var gang: Array[Enemy] = []
	for i in 4:
		var e := await _add("marauder", C + Vector3(-3.0 + 2.0 * i, 0, -8.0))
		e._cooldown = 1.0e9   # they close in and surround, but don't swing
		e._aggro(player, false)
		gang.append(e)
	# (They may still rush in together on a signal, so the player is kept alive and on the spot.)
	var furthest := 0.0
	var downed := 0
	var lowest := player.health
	for i in 60 * 10:
		await get_tree().physics_frame
		lowest = minf(lowest, player.health)
		player._knock = Vector3.ZERO  # (being driven back has its own check: mind_check)
		player.health = player.max_health()
		if player.is_out_of_fight():
			downed += 1
		if i < 60 * 6:
			continue
		for e in gang:
			var to := e.global_position - player.global_position
			to.y = 0.0
			if e.is_fighting() and to.length() < 4.0:
				furthest = maxf(furthest, rad_to_deg(player.model.forward().angle_to(to)))
	print("     lowest health in one frame %.0f of %.0f, down %d frames, player moved %.1f m" % [lowest, player.max_health(), downed, player.global_position.distance_to(C)])
	_check("one of a group of four works round to your back (%.0f degrees from your front)" % furthest, furthest > 130.0)
	await _reset_area()


func _drinking_brings_them_in() -> void:
	await _go_to(C + Vector3(0, 0.05, 0))
	var z := await _add("bandit_sword", C + Vector3(0, 0, -5.0))
	z._aggro(player, false)
	var idle_swings := false
	var punished := 0
	for attempt in 6:
		player._set_state(Player.State.MOVE)
		z._set_state(Enemy.State.CHASE)
		z._cooldown = 1.0e9
		for i in 90:
			await get_tree().physics_frame
			idle_swings = idle_swings or z.state == Enemy.State.ATTACK
		player.health = player.max_health() * 0.5
		player.flasks = 3
		player._start_drink()
		for i in 120:
			await get_tree().physics_frame
			player._iframe_timer = 1.0
			if z.state == Enemy.State.ATTACK:
				punished += 1
				break
	_check("while you just stand, one that is pausing doesn't swing", not idle_swings)
	_check("drinking a flask brings it in (%d of 6 times)" % punished, punished >= 2)
	await _reset_area()


func _friends_who_see_it_join() -> void:
	await _go_to(C + Vector3(0, 0.05, 0))
	var first := await _add("bandit_sword", C + Vector3(0, 0, -5.0))
	var near := await _add("bandit_sword", C + Vector3(5.0, 0, -6.0))
	var behind_wall := await _add("bandit_sword", C + Vector3(-5.0, 0, -6.0))
	var apart := await _add("bandit_sword", C + Vector3(0, 0, -19.0))
	_box(C + Vector3(-2.5, 2.0, -6.0), Vector3(0.5, 4.0, 8.0))
	for e: Enemy in [near, behind_wall, apart]:
		e.data = e.data.duplicate()
		e.data.sight_range = 0.0    # they can't notice you themselves
		e.data.hearing_range = 0.0
	first._cooldown = 1.0e9
	first._aggro(player, false)   # as if it alone had been drawn out
	await _frames(2)
	_check("a friend close by doesn't join in the same instant", near.state == Enemy.State.IDLE and near._alarm_time > 0.2)
	await _seconds(2.0)
	_check("...but does a moment later", near.state != Enemy.State.IDLE and near.target == player)
	_check("...one behind a wall doesn't", behind_wall.state == Enemy.State.IDLE)
	_check("...nor one well apart, so careful play can still draw one out", apart.state == Enemy.State.IDLE)
	_check("...and the one who joined pulls nobody further", near.tactics.rallied)
	await _reset_area()


func _archer_finds_a_shot() -> void:
	await _go_to(C + Vector3(0, 0.05, 0))
	var archer := await _add("bandit_archer", C + Vector3(0, 0, -12.0))
	_box(C + Vector3(0, 2.0, -7.0), Vector3(4.0, 4.0, 0.6))
	var start := archer.global_position
	archer._called = true
	archer._aggro(player, false)
	var shot := false
	for i in 600:
		await get_tree().physics_frame
		player._iframe_timer = 1.0
		if archer.state == Enemy.State.ATTACK:
			shot = true
			break
	_check("an archer with a wall in the way moves for a clear shot (%.1f m) and takes it" % archer.global_position.distance_to(start),
			shot and archer.global_position.distance_to(start) > 1.5)
	await _reset_area()


func _hit_while_walking_home() -> void:
	for share: float in [0.1, 0.7]:   # a light blow, and one that takes most of its health
		await _go_to(FAR)
		var z := await _add("bandit_sword", C)
		z.global_position = C + Vector3(0, 0.05, -18.0)
		z._set_state(Enemy.State.RETURN)
		await _frames(60)   # turned round and well on its way
		await _go_to(z.global_position + Vector3(0, 0, -13.0))   # behind its back
		var walking := z.state == Enemy.State.RETURN   # it hasn't noticed the player by itself
		var hit := HitInfo.new()
		hit.damage = z.max_health * share
		hit.attacker = player
		hit.origin = player.global_position
		z.receive_hit(hit)
		await _frames(3)
		_check("shot in the back while walking home (%d%% of its health), it turns and fights" % roundi(share * 100.0),
				walking and z.state != Enemy.State.RETURN and z.target == player)
		await _reset_area()


func _add(kind: String, at: Vector3) -> Enemy:
	var e := (load("res://game/enemies/%s.tscn" % kind) as PackedScene).instantiate() as Enemy
	e.position = at
	_arena.add_child(e, true)
	await _frames(1)
	return e


func _box(center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = center
	_arena.add_child(body)
	_walls.append(body)
	return body


func _reset_area() -> void:
	_clear()
	for w in _walls.slice(1):
		w.queue_free()
	_walls.resize(1)
	if player:
		player._set_state(Player.State.MOVE)
		player.health = player.max_health()
	await _go_to(FAR)


func _clear() -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.remove_from_group(&"enemies")
		e.queue_free()


func _go_to(where: Vector3) -> void:
	player.global_position = where
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.model.face_instantly(Vector3(0, 0, -1))
	await _frames(5)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout


func _check(label: String, ok: bool) -> void:
	print("%s %s" % ["ok   " if ok else "FAIL ", label])
	if not ok:
		failures += 1
