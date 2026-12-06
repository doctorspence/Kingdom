extends Node
## Faction fights (game/enemies/enemy_rivals.gd): White Knights and the Dark Ages fight
## each other when they meet with a player in watching range, at reduced damage so the
## fight lasts; a player who comes close takes over; a patrol can wait for a player.
##   ... --headless --script res://tests/run.gd -- rival_check

const C := Vector3(0, 0, -150)
const FAR := Vector3(0, 0.05, -330)

var player: Player
var failures := 0
var _arena: Node
var _floor: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_arena = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(_arena)
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	_clear()
	_floor = _box(C + Vector3(0, -0.5, -40), Vector3(400, 1, 400))
	await _go_to(FAR)

	_check("a zealot is a White Knight", EnemyRivals.faction_of(load("res://data/enemies/enemy_zealot.tres")) == &"white_knights")
	_check("a marauder is Dark Ages", EnemyRivals.faction_of(load("res://data/enemies/enemy_marauder.tres")) == &"dark_ages")
	_check("a hound is nobody's", EnemyRivals.faction_of(load("res://data/enemies/enemy_hound.tres")) == &"")

	await _no_fight_unwatched()
	await _they_fight()
	await _player_takes_over()
	await _patrol_waits()
	await _rival_kill_xp()

	print("\n%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _no_fight_unwatched() -> void:
	var z := await _add("zealot", C, Vector3.FORWARD)
	var m := await _add("marauder", C + Vector3(0, 0, -6), Vector3.BACK)
	await _seconds(2.0)
	_check("no fight with no player within watching range", z.rival == null and m.rival == null)
	await _reset_area()


func _they_fight() -> void:
	var z := await _add("zealot", C, Vector3.FORWARD)
	var m := await _add("marauder", C + Vector3(0, 0, -6), Vector3.BACK)
	await _go_to(C + Vector3(40, 0.05, 30))  # watching from 50 m, behind them
	var started := await _wait_for(func() -> bool: return z.rival == m and m.rival == z, 3.0)
	_check("a zealot and a marauder that see each other fight", started)
	await _seconds(10.0)
	var z_lost := 1.0 - z.health / z.max_health
	var m_lost := 1.0 - m.health / m.max_health
	print("     after 10 s: zealot lost %.0f%%, marauder lost %.0f%%" % [z_lost * 100.0, m_lost * 100.0])
	_check("...blows land on both sides", z_lost > 0.0 and m_lost > 0.0)
	_check("...and both are still up after 10 s (reduced damage)", z.state != Enemy.State.DEAD and m.state != Enemy.State.DEAD)
	_check("...neither turned on the far-off player", z.target == null and m.target == null)
	await _reset_area()


func _player_takes_over() -> void:
	var z := await _add("zealot", C, Vector3.FORWARD)
	var m := await _add("marauder", C + Vector3(0, 0, -6), Vector3.BACK)
	await _go_to(C + Vector3(40, 0.05, 30))
	await _wait_for(func() -> bool: return z.rival != null, 3.0)
	await _go_to(z.global_position + Vector3(2.5, 0.05, 0))
	var took := await _wait_for(func() -> bool: return z.target == player, 3.0)
	_check("a player stepping up to a fighting zealot takes it on", took and z.rival == null)
	await _reset_area()


func _patrol_waits() -> void:
	var z := await _add("zealot", C, Vector3.FORWARD, true)
	await _seconds(2.0)
	_check("a waiting patrol stays put with no player near", z.global_position.distance_to(C) < 1.0)
	await _go_to(C + Vector3(0, 0.05, 40))
	await _seconds(3.0)
	print("     patrol: state %d, waiting %s, moved %.2f m, post %s" % [z.state, z.has_meta(&"wait_for_player"), z.global_position.distance_to(C), z.post.enabled])
	_check("...and sets off once a player is within range", z.global_position.distance_to(C) > 2.0)
	await _reset_area()


## A bandit the Knights kill: no XP for a player who only watched, XP for one who hurt it.
func _rival_kill_xp() -> void:
	for hurt in [false, true]:
		var z := await _add("zealot", C, Vector3.FORWARD)
		var m := await _add("marauder", C + Vector3(0, 0, -3), Vector3.BACK)
		await _go_to(C + Vector3(25, 0.05, 15))
		await _wait_for(func() -> bool: return z.rival == m, 3.0)
		if hurt:
			var h := HitInfo.new()
			h.attacker = player
			h.origin = m.global_position + Vector3(1, 0, 0)
			h.damage = 1.0
			m.receive_hit(h)
			await _seconds(0.5)
		m.health = 1.0
		var before := _xp()
		var died := await _wait_for(func() -> bool: return m.state == Enemy.State.DEAD, 15.0)
		await _frames(5)
		var got := _xp() != before
		if hurt:
			_check("a bandit the Knights kill after you hurt it gives you XP", died and got)
		else:
			_check("a bandit the Knights kill gives no XP to a player who only watched", died and not got)
		await _reset_area()


func _xp() -> Vector2i:
	return Vector2i(player.stats.level, player.stats.xp)


func _add(kind: String, at: Vector3, facing: Vector3, waiting_patrol := false) -> Enemy:
	var e := (load("res://game/enemies/%s.tscn" % kind) as PackedScene).instantiate() as Enemy
	e.position = at
	e.basis = Basis.looking_at(facing, Vector3.UP)
	if waiting_patrol:
		e.patrol_points = PackedVector3Array([at, at + Vector3(0, 0, -20)])
		e.set_meta(&"wait_for_player", 45.0)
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
	return body


func _reset_area() -> void:
	_clear()
	await _go_to(FAR)


func _wait_for(cond: Callable, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		if cond.call():
			return true
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return cond.call()


func _clear() -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.remove_from_group(&"enemies")
		e.queue_free()


func _go_to(where: Vector3) -> void:
	player.global_position = where
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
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
