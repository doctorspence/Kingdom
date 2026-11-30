extends Node
## Automated check of pack tactics (STEALTH_PLAN.md, "Packs, walls and alarms"):
## walls block sight, a crossbowman only shoots with a clear line, a horn pulls the
## packs that can hear it (not through a wall, not 60 m off, never a chain), a bell
## carries round a corner on the same level, and enemies go home when you break
## line of sight or leash them.
##   ... --headless --script res://tests/run.gd -- aggro_check
##
## Everything happens on a floor of its own south of the sandbox (z around -150),
## away from the sandbox's walls and dummies.

const C := Vector3(0, 0, -150)
const FAR := Vector3(0, 0.05, -330)  # out of everyone's sight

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
	_box(C + Vector3(0, -0.5, -40), Vector3(400, 1, 400))  # our own floor
	await _go_to(FAR)

	await _wall_blocks_sight()
	await _crossbow_needs_a_line()
	await _horn_reach()
	await _bell_reach()
	await _walks_round_things()
	await _gives_up_on_a_safe_spot()
	await _home_after_losing_sight()
	await _home_after_leash()

	print("\n%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


## Chasing, a zealot walks round a table and round the end of a long wall to reach
## you, rather than pushing into them (you stand still on the far side).
func _walks_round_things() -> void:
	for obstacle in [["a table", Vector3(3.5, 1.0, 1.2)], ["a long wall", Vector3(9.0, 3.0, 1.0)]]:
		var z := await _add("zealot", C)
		_box(C + Vector3(0, obstacle[1].y * 0.5, -3.0), obstacle[1])
		await _go_to(C + Vector3(0, 0.05, -5.5))
		z._aggro(player)
		var reached := await _wait_for(func() -> bool: return Vector2(z.global_position.x - player.global_position.x, z.global_position.z - player.global_position.z).length() <= z.data.attack_range + 0.3, 8.0)
		_check("a chasing zealot gets round %s to you" % obstacle[0], reached)
		await _reset_area()


## You stand in the middle of a block it can't climb, out of its reach, and keep
## it hurt: after a while it gives up, walks home and heals, and doesn't come
## straight back.
func _gives_up_on_a_safe_spot() -> void:
	var z := await _add("zealot", C)
	_box(C + Vector3(0, 1.25, -6.0), Vector3(7.0, 2.5, 7.0))
	await _go_to(C + Vector3(0, 2.55, -6.0))
	z._aggro(player)
	z.health = z.max_health * 0.5
	var gave_up := await _wait_for(func() -> bool: return z.state == Enemy.State.RETURN, Enemy.UNREACHABLE_TIME + 6.0)
	_check("a zealot that can't reach you (on a block) gives up and walks home", gave_up)
	await _seconds(2.0)
	_check("...healing on the way (%.0f%%)" % (z.health / z.max_health * 100.0), z.health > z.max_health * 0.8)
	_check("...and isn't drawn straight back while you stay up there", z.state == Enemy.State.RETURN or z.state == Enemy.State.IDLE)
	await _reset_area()

## A zealot looking at a standing player 8 m off, with a wall between: never noticed.
## The same player off to the side of the wall is.
func _wall_blocks_sight() -> void:
	var z := await _add("zealot", C)
	var wall := _box(C + Vector3(0, 2, -4), Vector3(12, 4, 1))
	await _go_to(C + Vector3(0, 0.05, -8))
	await _seconds(4.0)
	_check("no detection through a wall (awareness %.2f)" % z.awareness_of(player), z.awareness_of(player) == 0.0 and z.state == Enemy.State.IDLE)
	await _go_to(C + Vector3(0, 0.05, -14))
	wall.queue_free()
	_walls.erase(wall)
	await _seconds(4.0)
	_check("...the same player in clear view is noticed", z.awareness_of(player) > 0.0 or z.state != Enemy.State.IDLE)
	await _reset_area()


## A crossbowman on a perch (it can't walk round), chasing a player behind a wall:
## no shots. In the open: it shoots. Then, with the player out of sight for good,
## it gives up and settles back on its post.
func _crossbow_needs_a_line() -> void:
	var xb := await _add("wk_crossbowman", C, true)
	_box(C + Vector3(0, 2, -7), Vector3(14, 4, 1))
	await _go_to(C + Vector3(0, 0.05, -15))
	xb._called = true
	xb.target = player
	xb._set_state(Enemy.State.CHASE)
	var shot := false
	for i in 240:  # 4 s
		await get_tree().physics_frame
		shot = shot or xb.state == Enemy.State.ATTACK
	_check("a crossbowman doesn't shoot without a line of sight", not shot)
	_check("...it gives up after losing sight a while and settles on its post", await _wait_for(func() -> bool: return xb.state == Enemy.State.IDLE, 5.0))
	await _go_to(C + Vector3(20, 0.05, -15))  # past the end of the wall, in plain view
	xb._called = true
	xb.target = player
	xb._set_state(Enemy.State.CHASE)
	_check("...in clear view it shoots", await _wait_for(func() -> bool: return xb.state == Enemy.State.ATTACK, 5.0))
	await _reset_area()


## Zealots blow a horn (call_range 14, outpost pass 2026-11-28). Pack A is pulled into a
## fight by hand: pack B 11 m off in clear view joins; pack W 12-13 m off behind a wall
## doesn't; pack F 60 m off doesn't; pack C 22 m from A (but 11 m from B, in view)
## doesn't: B was pulled by a horn and never calls on.
func _horn_reach() -> void:
	var a := await _add("zealot", C)
	var b1 := await _add("zealot", C + Vector3(11, 0, 0))
	var b2 := await _add("zealot", C + Vector3(12.5, 0, 1))
	var w1 := await _add("zealot", C + Vector3(-12, 0, 0))
	var w2 := await _add("zealot", C + Vector3(-13.2, 0, 1))
	var f1 := await _add("zealot", C + Vector3(0, 0, 60))
	var c1 := await _add("zealot", C + Vector3(22, 0, 0))
	var c2 := await _add("zealot", C + Vector3(23.5, 0, 1))
	_box(C + Vector3(-10, 2.5, 0), Vector3(2, 5, 24))
	await _seconds(1.0)
	a._aggro(player)  # player is far away: only the horn can wake the others
	await _seconds(data_call_time(a) + 0.4)
	_check("a horn pulls a pack nearby in clear view", b1.state == Enemy.State.CHASE and b2.state == Enemy.State.CHASE)
	_check("...not a pack behind a wall", w1.state == Enemy.State.IDLE and w2.state == Enemy.State.IDLE)
	_check("...not a pack 60 m away", f1.state == Enemy.State.IDLE)
	await _seconds(2.5)
	_check("...and an ally pulled by the horn doesn't call further (no chain)", c1.state == Enemy.State.IDLE and c2.state == Enemy.State.IDLE)
	await _reset_area()


func data_call_time(e: Enemy) -> float:
	return e.data.call_time


## A bell-ringer (call_range 45) is heard round a corner on its own level (12 m,
## behind a wall) but not 25 m behind a wall, nor 12 m off but 8 m up on a stone
## floor; a pack 30 m off in clear view comes too.
func _bell_reach() -> void:
	var c := C + Vector3(0, 0, -100)
	var bell := await _add("wk_bellringer", c)
	var near := await _add("zealot", c + Vector3(-12, 0, 0))
	var deep := await _add("zealot", c + Vector3(-25, 0, 6))
	var seen := await _add("zealot", c + Vector3(30, 0, 0))
	_box(c + Vector3(-6, 2.5, 0), Vector3(1, 5, 30))  # a wall between the bell and the west packs
	_box(c + Vector3(0, 7.5, 12), Vector3(30, 1, 10))  # a stone floor 8 m up, south of the bell
	_box(c + Vector3(0, 4, 6.5), Vector3(30, 8, 1))  # ...with a wall under its edge
	var up := await _add("zealot", c + Vector3(0, 8.05, 12))
	await _seconds(1.0)
	bell._aggro(player)
	await _seconds(bell.data.call_time + 0.4)
	_check("a bell is heard round a corner on its own level", near.state == Enemy.State.CHASE)
	_check("...not 25 m behind a wall", deep.state == Enemy.State.IDLE)
	_check("...not through a stone floor above", up.state == Enemy.State.IDLE)
	_check("...and by a pack in clear view 30 m off", seen.state == Enemy.State.CHASE)
	await _reset_area()


## A zealot chasing a player who slipped behind a wall loses track after a while and
## walks back to its post.
func _home_after_losing_sight() -> void:
	var z := await _add("zealot", C)
	var home := z.global_position
	_box(C + Vector3(0, 2, -6), Vector3(16, 4, 1))
	await _go_to(C + Vector3(0, 0.05, -14))
	z._called = true  # no horn
	z._aggro(player)
	await _seconds(1.0)
	_check("a zealot chases a player behind a wall at first", z.state == Enemy.State.CHASE)
	_check("...loses track and goes home after the player breaks line of sight",
			await _wait_for(func() -> bool: return z.state == Enemy.State.IDLE and z.global_position.distance_to(home) < 1.0, 14.0))
	await _reset_area()


## Leashed: dragged past its leash range, it walks back to its post.
func _home_after_leash() -> void:
	var z := await _add("zealot", C)
	var home := z.global_position
	await _go_to(C + Vector3(0, 0.05, -60))
	z._called = true
	z._aggro(player)
	await _frames(2)
	z.global_position = home + Vector3(0, 0.05, -(z.data.leash_range + 1.0))
	await _frames(3)
	_check("past its leash it turns for home", z.state == Enemy.State.RETURN)
	await _go_to(FAR)
	_check("...and is back on its post", await _wait_for(func() -> bool: return z.state == Enemy.State.IDLE and z.global_position.distance_to(home) < 1.0, 25.0))
	await _reset_area()


func _add(kind: String, at: Vector3, perched := false) -> Enemy:
	var e := (load("res://game/enemies/%s.tscn" % kind) as PackedScene).instantiate() as Enemy
	e.position = at
	if perched:
		e.set_meta(&"perched", true)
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
	for w in _walls.slice(1):  # keep the floor
		w.queue_free()
	_walls.resize(1)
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
