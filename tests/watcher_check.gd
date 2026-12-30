extends Node
## Automated check of the Watcher (game/enemies/watcher.gd): he watches from afar, picks his moment, the boss bar comes up with
## the first blow or arrow, long wind-ups, blocks and rolls (while his wind lasts), space, the bow, and both flights.
##   ... --headless --script res://tests/run.gd -- watcher_check [part 1..3, or all]

var player: Player
var him: Watcher
var scene: Node
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(7)
	var args := OS.get_cmdline_user_args()
	var part := int(args[1]) if args.size() > 1 else 0
	scene = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	for n in get_tree().get_nodes_in_group(&"enemies"):
		n.queue_free()
	# a big flat floor under everything, so there is room to run
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	shape.shape = box
	ground.add_child(shape)
	ground.position = Vector3(1000, -0.5, 0)
	scene.add_child(ground)
	him = load("res://game/enemies/watcher.tscn").instantiate()
	him.position = Vector3(1060, 0.1, 0)
	scene.get_node("Enemies").add_child(him)
	await _frames(5)
	if part == 0 or part == 1:
		await _watching()
		await _windups()
	if part == 0 or part == 2:
		await _answers()
	if part == 0 or part == 3:
		await _space_and_flight()
	print("watcher_check: %s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(failures)


func _put(gap: float) -> void:
	player.global_position = Vector3(1000, 0.1, 0)
	player.velocity = Vector3.ZERO
	player.health = player.max_health()
	him.global_position = Vector3(1000 + gap, 0.1, 0)
	him.model.face_instantly(Vector3.LEFT)
	player.model.face_instantly(Vector3.RIGHT)


func _gap() -> float:
	return player.global_position.distance_to(him.global_position)


func _watching() -> void:
	_put(75.0)
	him._reset()
	him._patience = 1000.0
	await _seconds(14.0)
	_check("he comes to watching distance by himself (%.0f m)" % _gap(), _gap() > 26.0 and _gap() < 52.0)
	_check("he is only watching: no target, sword away, no boss bar", him.state == Enemy.State.IDLE and him.target == null and not him.net_engaged and him.model.is_sheathed())
	var at := him.global_position
	await _seconds(2.0)
	_check("he stands quite still", at.distance_to(him.global_position) < 0.05)
	player.global_position = him.global_position + Vector3(-18, 0, 0)
	await _seconds(6.0)
	_check("walk toward him and he slips back (%.0f m)" % _gap(), _gap() > 23.0 and not him.net_engaged)
	player.health = player.max_health() * 0.3
	him._watched = 60.0
	him._spot = Vector3.INF
	var bar_early := false
	var began := false
	for i in 60 * 8:
		await get_tree().physics_frame
		player.health = maxf(player.health, 25.0)
		began = began or him.target == player
		if him.net_engaged:
			break
		bar_early = bar_early or (him.net_engaged and him.state != Enemy.State.ATTACK)
	_check("you are hurt: he picks that moment", began)
	_check("the boss bar comes up with his first arrow (%.0f m off, bow in hand: %s)" % [_gap(), him.net_bow], him.net_engaged and him.state == Enemy.State.ATTACK and him.net_bow and not bar_early)


func _windups() -> void:
	for i in him.data.attacks.size():
		_put(9.0 if him.data.attacks[i].projectile_speed > 0.0 else 3.0)
		him.target = player
		him._mind = Watcher.Mind.FIGHT
		him._wield(him.data.attacks[i].projectile_speed > 0.0)
		him.start_attack(i, 1.0)
		var t := 0.0
		while t < 5.0 and him.state == Enemy.State.ATTACK and not him._attack.past(him._attack.attack.hit_start):
			await get_tree().physics_frame
			t += 1.0 / Engine.physics_ticks_per_second
			player.health = player.max_health()
		var a: AttackData = him.data.attacks[i]
		var long := a.display_name.contains("warning")
		_check("%-46s %.2f s before it lands" % [a.display_name, t], (t >= 0.9 if long else t >= 0.28) and t < 2.6)
		him._set_state(Enemy.State.CHASE)
		him._cooldown = 100.0
		await _seconds(0.2)


func _answers() -> void:
	him.target = player
	him._met = true
	var got := {"block": 0, "roll": 0, "nothing": 0}
	for i in 60:
		_put(2.6)
		him._wind = Watcher.WIND
		him._dodge_left = 0.0
		him.health = him.max_health
		him._mind = Watcher.Mind.FIGHT
		him._set_state(Enemy.State.CHASE)
		him._cooldown = 100.0
		him._react = -1.0
		him._was_swinging = false
		player.state = Player.State.MOVE
		player.stamina = 100.0
		player._start_attack(player.weapon.light_combo[0], Vector3.RIGHT)
		var what := "nothing"
		for f in 16:
			await get_tree().physics_frame
			if him.state == Enemy.State.GUARD:
				what = "block"
				break
			if him._dodge_left > 0.0:
				what = "roll"
				break
		got[what] += 1
	_check("60 swings at him: %d blocked, %d rolled, %d too slow" % [got.block, got.roll, got.nothing], got.block >= 14 and got.roll >= 12 and got.nothing >= 5)
	# a guard really stops a blow, a roll makes him untouchable
	_put(2.0)
	him._dodge_left = 0.0
	him.health = him.max_health
	him._set_state(Enemy.State.CHASE)
	him._start_guard()
	_hit(100.0)
	_check("a blow on his guard only chips him (%.0f of 100)" % (him.max_health - him.health), him.max_health - him.health < 15.0)
	him._set_state(Enemy.State.CHASE)
	him._dodge_left = 0.3
	var h := him.health
	_hit(100.0)
	_check("a blow during his roll misses", him.health == h)
	him._dodge_left = 0.0
	him._wind = 0.0
	var answered := 0
	for i in 12:
		_put(2.6)
		him._wind = 0.0
		him._react = 0.0
		him._cooldown = 100.0
		if him._answer_swing(0.02, Vector3.LEFT * 2.6, 2.6):
			answered += 1
	_check("out of wind he can neither block nor roll", answered == 0)


func _space_and_flight() -> void:
	# an idle player: how he spends half a minute
	him.target = player
	him._met = true
	him._mind = Watcher.Mind.FIGHT
	him._set_state(Enemy.State.CHASE)
	_put(4.0)
	var n := 0
	var bow := 0
	var far := 0
	var near := 0
	var used := {}
	Engine.time_scale = 3.0
	Engine.max_physics_steps_per_frame = 32
	for i in 60 * 45:
		await get_tree().physics_frame
		player.health = player.max_health()
		if player.state == Player.State.DEAD or player.state == Player.State.DOWNED:
			break
		n += 1
		bow += int(him.net_bow)
		far += int(_gap() > 8.0)
		near += int(_gap() <= 3.0)
		if him.state == Enemy.State.ATTACK:
			used[him._attack.attack.display_name.split(" (")[0]] = true
	Engine.time_scale = 1.0
	_check("45 s against you: %d%% with the bow, %d%% beyond 8 m, %d%% within 3 m" % [bow * 100 / n, far * 100 / n, near * 100 / n], bow > n / 8 and bow < n * 7 / 10 and near < n / 2 and near > n / 12)
	_check("he used %d different attacks: %s" % [used.size(), ", ".join(used.keys())], used.size() >= 5)
	# first flight
	_put(3.0)
	him._fled = 0
	him._dodge_left = 0.0
	him._mind = Watcher.Mind.FIGHT
	him._set_state(Enemy.State.CHASE)
	him.health = him.max_health * 0.3
	await _seconds(0.3)
	_check("badly hurt, he runs", him._mind == Watcher.Mind.FLEE)
	for i in 60 * 9:
		await get_tree().physics_frame
		if him._mind == Watcher.Mind.HEAL:
			break
	_check("...gets away (%.0f m) and binds his wounds" % _gap(), him._mind == Watcher.Mind.HEAL and _gap() > 14.0)
	var h := him.health
	await _seconds(Watcher.HEAL_TIME + 0.3)
	_check("...which heals him some (%.0f -> %.0f of %.0f)" % [h, him.health, him.max_health], him.health > h + 50.0 and him.health < him.max_health * 0.6)
	_check("...and he comes back with the bow", him._mind == Watcher.Mind.SHOOT or him.net_bow)
	him._mind = Watcher.Mind.HEAL
	him._hurt_mark = him.health
	him._set_state(Enemy.State.CHASE)
	await _frames(20)
	h = him.health
	_hit(20.0)
	await _seconds(0.3)
	_check("a blow while he binds them spoils it", him._mind != Watcher.Mind.HEAL and him.health < h)
	# last flight
	_put(3.0)
	him._dodge_left = 0.0
	him._mind = Watcher.Mind.FIGHT
	him._set_state(Enemy.State.CHASE)
	him.health = him.max_health * 0.1
	for i in 60 * 14:
		await get_tree().physics_frame
		if him.state == Enemy.State.IDLE:
			break
	_check("nearly dead he runs for good, and the boss bar goes (%.0f m)" % _gap(), him.state == Enemy.State.IDLE and not him.net_engaged)
	# and he can be killed
	him.health = 5.0
	_hit(50.0)
	_check("he can be killed", him.state == Enemy.State.DEAD)
	await _seconds(0.5)


func _hit(damage: float) -> void:
	var h := HitInfo.new()
	h.damage = damage
	h.origin = player.global_position
	h.attacker = player
	him.receive_hit(h)


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	failures += int(not ok)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await _frames(roundi(s * Engine.physics_ticks_per_second))
