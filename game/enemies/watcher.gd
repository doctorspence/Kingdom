class_name Watcher
extends Enemy
## The Watcher: a hunter who plays like another player (owner, 2026-12-29: "advanced ai and be difficult to fight, make them
## block, dodge roll, but make some of the attacks longer wind up and predictable like an Elden Ring boss ... flee and also
## keep space in general and range you from far away").
##
## He follows you at the edge of sight (IDLE) and picks his moment: you are hurt, busy with somebody else, or he has simply
## watched long enough. Then (CHASE) he shoots from far off, keeps his distance, steps in for a blow and out again, answers
## your swings with a roll or his guard, and runs when it goes badly: once to bind his wounds and come back, and once for good.
##
## He plays fair. Rolls and guards cost him wind (`_wind`), as they cost you stamina: out of wind he can only take it. He
## answers a swing only after a human's delay, and his heavy blows have long wind-ups.
##
## The boss bar (hud.gd) comes up with the first blow or arrow between you, not while he only watches.

## Watching: how far off he stands. Any further and the Tithelands' fog hides him.
const WATCH := Vector2(30.0, 48.0)
const WATCH_BEST := 38.0
const TOO_CLOSE := 22.0          # he slips back ...
const FOUND := 13.0              # ... unless you got this close: then he fights
const PATIENCE := Vector2(55.0, 110.0)
const SETTLE := 12.0             # he always watches at least this long
const LOST_AT := 105.0           # you travelled: he turns up again, out of sight
## Wind: a roll, a raised guard, and how fast it comes back.
const WIND := 100.0
const ROLL_COST := 34.0
const GUARD_COST := 16.0
const WIND_BACK := 13.0
## Seconds before he answers your swing (a person's reaction).
const REACT := Vector2(0.10, 0.22)
const ROLL_TIME := 0.45
const ROLL_SPEED := 8.5
## Fighting: the space he keeps between blows, and where he likes to shoot from.
const SPACE := 5.0
const SHOOT_FROM := Vector2(13.0, 24.0)
const DRAW_SWORD_AT := 6.5
const BREAK_OFF := 2.6           # seconds he will run for room to shoot
## Fleeing: below this share of health he runs, and binds his wounds once he is this far off.
const FLEE_AT := 0.38
const FLEE_LAST := 0.14
const FLEE_SPEED := 7.4          # faster than you run, slower than you sprint
const SAFE_GAP := 27.0
const GONE_GAP := 42.0
const HEAL := 0.22
const HEAL_TIME := 2.6

const BOW := preload("res://assets/equipment/Weapons/Bows/hunting_bow.scn")

## In his other hand beside the shortsword: all three are the Assassin's tier 2 "Sootsteel" (owner, 2026-12-29).
const KNIFE := preload("res://assets/equipment/Weapons/Daggers/sootsteel_hooked_knife.scn")

enum Mind { FIGHT, SHOOT, FLEE, HEAL }

## Shared: he has the bow in his hands (watcher_model.gd shows it, on every machine).
var net_bow := false:
	set(v):
		if v != net_bow:
			net_bow = v
			if is_node_ready():
				_take_up()
## Shared: tougher in harder zones (set by the host).
var _mind := Mind.FIGHT
var _wind := WIND
var _met := false                # blows have been traded: the boss bar is up
var _watched := 0.0
var _patience := 80.0
var _spot := Vector3.INF         # where he wants to stand and watch from
var _look_round := 0.0
var _unseen_for := 0.0
var _react := -1.0               # seconds until he answers your swing (< 0: none to answer)
var _was_swinging := false
var _shots := 0
var _break_off := 0.0
var _come_in := 0.0              # seconds he keeps closing in after his arrows
var _aim_wait := 0.0
var _press := 0.0                # seconds spent trying to get in reach for this blow
var _fled := 0
var _run_dir := Vector3.ZERO
var _run_think := 0.0
var _cornered := 0.0
var _last_pick: AttackData
var _damage := 1.0
var _taken := &""                # the item id on his back


func _ready() -> void:
	super._ready()
	add_to_group(&"hunters")
	_patience = randf_range(PATIENCE.x, PATIENCE.y)
	# the Tithelands get him gentler: a fight you can win there with what you own there
	var k := _skill()
	data = data.duplicate()
	data.max_health = lerpf(620.0, 1250.0, k)
	data.level = roundi(lerpf(6.0, 17.0, k))
	_damage = lerpf(0.72, 1.1, k)
	max_health = data.max_health
	health = max_health
	var look_ := Timer.new()
	look_.wait_time = 0.5
	look_.autostart = true
	look_.timeout.connect(_wear_the_taken)
	add_child(look_)


## Every machine: the weapon he took from somebody hangs on his back until they get it back (each player's game says what
## he has of theirs: Player.net_stolen). Not while its owner still lies there.
func _wear_the_taken() -> void:
	var has := &""
	for n in get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p and p.net_stolen != &"" and not p.is_out_of_fight():
			has = p.net_stolen
			break
	if has == _taken:
		return
	_taken = has
	var item := ItemDB.get_item(has) if has != &"" else null
	(model as WatcherModel).show_taken(item.weapon.visual_scene if item and item.weapon else null)


## He falls: everybody has their weapon back.
func _die() -> void:
	super._die()
	for n in get_tree().get_nodes_in_group(&"player"):
		if n is Player and (n as Player).net_stolen != &"":
			(n as Player).give_back_stolen()


## Only while blows are being traded (super would raise the bar as soon as he picks you).
func _set_engaged(on: bool) -> void:
	super._set_engaged(on and _met)


func _meet() -> void:
	_met = true


func _reset() -> void:
	_met = false
	_mind = Mind.FIGHT
	_wind = WIND
	_watched = 0.0
	_patience = randf_range(PATIENCE.x, PATIENCE.y)
	_spot = Vector3.INF
	_react = -1.0
	_fled = 0
	_shots = 0
	super._reset()


func swing_speed() -> float:
	return lerpf(1.35, 1.55, _skill())


func make_hit(attack_index: int, against_player := true) -> HitInfo:
	var hit := super.make_hit(attack_index, against_player)
	hit.damage *= _damage
	return hit


# --- Watching --------------------------------------------------------------------------------

func _prey() -> Player:
	var best: Player
	var best_d := 400.0
	for n in get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p == null or p.is_out_of_fight() or p.is_hidden():
			continue
		var d := p.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = p
	return best


func _state_idle(delta: float) -> void:
	_wind = minf(WIND, _wind + WIND_BACK * delta)
	_wield(false)
	model.sheathe(true)
	if not _met:
		health = minf(max_health, health + max_health * 0.02 * delta)
	if target:
		_begin(target)   # struck while he watched
		return
	var prey := _prey()
	if prey == null:
		_stand(delta, Vector3.ZERO)
		return
	_watched += delta
	var to := prey.global_position - global_position
	to.y = 0.0
	var gap := to.length()
	if gap > LOST_AT:
		_turn_up_near(prey)
		return
	if gap < FOUND or _is_the_moment(prey, gap):
		_begin(prey)
		return
	var sees := _can_see_cached(prey)
	_unseen_for = 0.0 if sees else _unseen_for + delta
	_look_round -= delta
	if _look_round <= 0.0 and _spot == Vector3.INF and (gap < TOO_CLOSE or gap > WATCH.y or _unseen_for > 3.0):
		_look_round = 2.5
		_spot = _watching_place(prey)
	if _spot != Vector3.INF:
		var way := _spot - global_position
		way.y = 0.0
		if way.length() < 1.2 or _look_round < -12.0:
			_spot = Vector3.INF
			_look_round = 1.0
			_unseen_for = 0.0
		else:
			_go(way, 5.6 if gap < TOO_CLOSE or way.length() > 14.0 else 2.4, delta)
			return
	_stand(delta, to)


## Quite still: only the cloak moves.
func _stand(delta: float, to: Vector3) -> void:
	_move(Vector3.ZERO, delta)
	if to.length() > 0.5:
		model.turn_toward(to, deg_to_rad(120.0) * delta)
	model.play(model.idle_anim, 0.3)


func _go(way: Vector3, speed: float, delta: float) -> void:
	var heading := _steer_round(way.normalized(), way, speed, delta)
	model.turn_toward(heading, deg_to_rad(data.turn_speed) * delta)
	_move(heading * speed, delta)
	model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, speed < 3.0)


## Now? You are hurt, or have your hands full, or he has seen enough.
func _is_the_moment(prey: Player, gap: float) -> bool:
	if _watched < SETTLE or gap > WATCH.y + 6.0 or not _can_see_cached(prey) or _near_camp(prey):
		return false
	if prey.health < prey.max_health() * 0.5 or _watched > _patience:
		return true
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e and e != self and e.target == prey and e.state == State.ATTACK and _watched > SETTLE * 1.5:
			return true
	return false


## Your own camp is left alone.
func _near_camp(p: Player) -> bool:
	for n in get_tree().get_nodes_in_group(&"camp"):
		if (n as Node3D).global_position.distance_to(p.global_position) < 40.0:
			return true
	return false


## High, open ground with a view of you, not too far to walk to.
func _watching_place(prey: Player) -> Vector3:
	var best := Vector3.INF
	var best_score := -INF
	var turn := randf() * TAU
	for i in 14:
		var a := turn + TAU * i / 14.0
		for r: float in [WATCH_BEST - 5.0, WATCH_BEST + 5.0]:
			var at := _floor_at(prey.global_position + Vector3(cos(a), 0.0, sin(a)) * r)
			if at == Vector3.INF or not _open_view(at, prey):
				continue
			var way := at - global_position
			var score := (at.y - prey.global_position.y) * 1.6 - way.length() * 0.35
			var past := Geometry3D.get_closest_point_to_segment(prey.global_position, global_position, at)
			if past.distance_to(prey.global_position) < TOO_CLOSE:
				score -= 40.0   # not straight past you
			if score > best_score:
				best_score = score
				best = at
	return best


func _open_view(at: Vector3, prey: Player) -> bool:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.6, prey.global_position + Vector3.UP * 1.3, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _floor_at(at: Vector3) -> Vector3:
	var zone := ZoneTerrain.at(get_tree(), at)
	if zone:
		var local := zone.to_zone(at)
		if zone.outside(local.x, local.z) > -4.0:
			return Vector3.INF
		if zone.height_at(local.x, local.z) < zone.water_level_at(local.x, local.z) + 0.1 and zone.river_distance(local.x, local.z) < 14.0:
			return Vector3.INF
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 40.0, at + Vector3.DOWN * 60.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if hit and (hit.normal as Vector3).y > 0.75 else Vector3.INF


## You travelled, or outran him: he is about again, but never where you can see him arrive.
func _turn_up_near(prey: Player) -> void:
	_look_round -= get_physics_process_delta_time()
	if _look_round > 0.0:
		return
	_look_round = 1.5
	arrive(prey)


## Puts him 50 to 72 m from `prey`, where they can't see him: behind something, or in open country far behind their back.
## False: no such place just now.
func arrive(prey: Player) -> bool:
	var looking := -prey.camera_rig.camera.global_basis.z if prey.is_multiplayer_authority() else prey.model.forward()
	looking.y = 0.0
	for i in 60:
		var a := randf() * TAU
		var out := Vector3(cos(a), 0.0, sin(a))
		var behind := i >= 36
		if behind and looking.angle_to(out) < deg_to_rad(115.0):
			continue
		var at := _floor_at(prey.global_position + out * (randf_range(60.0, 72.0) if behind else randf_range(50.0, 70.0)))
		if at == Vector3.INF or (not behind and _open_view(at, prey)):
			continue
		global_position = at + Vector3.UP * 0.1
		velocity = Vector3.ZERO
		reset_physics_interpolation()
		_spot = Vector3.INF
		_look_round = 0.0
		_unseen_for = 4.0
		_spawn = global_transform
		net_pos = global_position
		return true
	return false


func _begin(p: Player) -> void:
	target = p
	model.sheathe(false)
	_spot = Vector3.INF
	_reset_reach()
	_set_state(State.CHASE)
	var gap := p.global_position.distance_to(global_position)
	if gap > DRAW_SWORD_AT + 2.0:
		_go_shoot(randi_range(2, 3))
		_cooldown = 0.6
	else:
		_mind = Mind.FIGHT
		_cooldown = 0.4


## He has had enough and nobody can see him: he goes back to watching.
func _slip_away() -> void:
	target = null
	threat.clear()
	_met = false
	_mind = Mind.FIGHT
	_fled = 0
	_watched = 0.0
	_patience = randf_range(PATIENCE.y, PATIENCE.y * 1.8)
	health = maxf(health, max_health * 0.6)
	_reset_reach()
	_set_state(State.IDLE)


func _state_return(_delta: float) -> void:
	_set_state(State.IDLE)   # he has no post to go home to


# --- The fight -------------------------------------------------------------------------------

func _state_chase(delta: float) -> void:
	_wind = minf(WIND, _wind + WIND_BACK * delta)
	if _dodge_left > 0.0:
		_dodge_left -= delta
		_move(_dodge_dir * ROLL_SPEED, delta, true)
		if _dodge_left <= 0.0:
			_cooldown = maxf(_cooldown, 0.25)   # getting up: yours to punish
		return
	if target == null or not is_instance_valid(target) or target.is_out_of_fight() or target.is_hidden():
		target = _prey()
		if target == null or target.global_position.distance_to(global_position) > 40.0:
			_slip_away()
			return
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	if dist > 75.0:
		_slip_away()   # you got away
		return
	if _mind == Mind.FLEE:
		_run(delta, to, dist)
		return
	if _mind == Mind.HEAL:
		_bind_wounds(delta, to, dist)
		return
	if health < max_health * (FLEE_AT if _fled == 0 else FLEE_LAST) and _fled < 2:
		_take_flight(to)
		return
	model.turn_toward(to, deg_to_rad(data.turn_speed) * delta)
	if _answer_swing(delta, to, dist):
		return
	if _mind == Mind.SHOOT:
		_shoot_from_afar(delta, to, dist)
	else:
		_duel(delta, to, dist)


## You swing (or loose, or cast) at him: after a moment he rolls, guards, or is simply too slow.
func _answer_swing(delta: float, to: Vector3, dist: float) -> bool:
	var swinging := target.state == Player.State.ATTACK or target.state == Player.State.CAST
	if swinging and not _was_swinging and _react < 0.0:
		var facing := target.model.forward().angle_to(-to) if dist > 0.3 else 0.0
		if facing < deg_to_rad(40.0):
			_react = randf_range(REACT.x, REACT.y)
	_was_swinging = swinging
	if _react < 0.0:
		return false
	_react -= delta
	if _react >= 0.0:
		return false
	var near := dist < 4.5
	var luck := randf()
	if near and luck < 0.45 and _wind >= GUARD_COST:
		_wind -= GUARD_COST
		_wield(false)
		_start_guard()
		return true
	if luck < (0.86 if near else 0.6) and _wind >= ROLL_COST:
		var side := to.normalized().cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
		_roll(side - to.normalized() * (0.5 if near else 0.0), to)
		return true
	return false


## A roll, not into a wall or off an edge.
func _roll(dir: Vector3, to: Vector3) -> void:
	dir = dir.normalized()
	for d: Vector3 in [dir, dir.reflect(to.normalized()), -to.normalized()]:
		if _way_clear(d, 2.6) and _ground_ahead(d, 3.0):
			_wind -= ROLL_COST
			_dodge_left = ROLL_TIME
			_dodge_dir = Vector3(d.x, 0.0, d.z).normalized()
			model.face_instantly(_dodge_dir)
			model.play_roll(ROLL_TIME)
			return


## Sword out: he keeps his space, circles, steps in for one blow (or a string of them) and out again.
func _duel(delta: float, to: Vector3, dist: float) -> void:
	_wield(false)
	_come_in -= delta
	if _come_in > 0.0 and dist > SPACE + 2.5:
		# the arrows were to open you up: now he comes for you
		var in_heading := _steer_round(to.normalized(), to, data.run_speed, delta)
		_move(in_heading * data.run_speed, delta)
		model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, false)
		return
	if dist > SHOOT_FROM.x and _cooldown < 0.6:
		_go_shoot(randi_range(1, 3))
		return
	if _cooldown > 0.0:
		_press = 0.0
		_keep_space(delta, to, dist)
		return
	_press += delta
	if _facing_error(to) < 30.0 and _start_melee(dist):
		return
	if _press > 3.0:
		_press = 0.0
		if dist > DRAW_SWORD_AT:
			_go_shoot(2)    # can't get at you: the bow, then
		else:
			_cooldown = 0.8
		return
	var speed := data.run_speed
	var heading := _steer_round(to.normalized(), to, speed, delta)
	_move(heading * speed, delta)
	model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, false)


func _keep_space(delta: float, to: Vector3, dist: float) -> void:
	var ahead := to.normalized()
	# crowded and out of patience with it: a roll back
	if dist < 2.4 and _wind > ROLL_COST * 2.0 and randf() < delta * 1.1:
		_roll(-ahead, to)
		return
	if dist < SPACE - 0.7:
		if not _ground_ahead(-ahead, 1.3) or not _way_clear(-ahead, 1.2):
			_cooldown = minf(_cooldown, 0.1)   # back to the wall: fight out of it
			return
		_move((-ahead + ahead.cross(Vector3.UP) * _strafe_dir * 0.5).normalized() * 3.4, delta)
		model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, false, true)
		return
	if randf() < delta * 0.45:
		_strafe_dir = -_strafe_dir
	var side := ahead.cross(Vector3.UP) * _strafe_dir
	if not _way_clear(side, 1.0) or not _ground_ahead(side, 1.0):
		_strafe_dir = -_strafe_dir
		side = -side
	var closing := clampf((dist - SPACE - 0.7) * 0.8, 0.0, 2.0)
	_move(side * 1.7 + ahead * closing, delta)
	model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, true)


## The next blow that fits `dist`; rarely the same one twice.
func _start_melee(dist: float) -> bool:
	return _start_one(dist, false)


func _start_one(dist: float, ranged: bool) -> bool:
	var choices: Array[AttackData] = []
	var total := 0.0
	for a in _attacks():
		if (a.projectile_speed > 0.0) == ranged and dist >= a.min_use_distance and dist <= a.max_use_distance:
			choices.append(a)
			total += _weight(a)
	if choices.is_empty():
		return false
	var roll := randf() * total
	var pick := choices[-1]
	for a in choices:
		roll -= _weight(a)
		if roll <= 0.0:
			pick = a
			break
	_last_pick = pick
	_wield(ranged)
	_meet()
	start_attack(_attacks().find(pick))
	return true


func _weight(a: AttackData) -> float:
	var w := a.weight * (0.25 if a == _last_pick else 1.0)
	# you keep blocking: the red one, that no shield stops
	return w * (4.0 if a.unblockable and _blocked_streak >= 2 else 1.0)


## (Enemy calls this to string a second blow on, and to strike back out of its guard.)
func _start_attack(dist: float) -> void:
	_start_one(dist, false)


func _state_attack(delta: float) -> void:
	super._state_attack(delta)
	if state != State.CHASE:
		return
	# the blow is over: what now?
	if _mind == Mind.SHOOT:
		_shots -= 1
		_cooldown = randf_range(0.35, 1.0)
		if _shots <= 0:
			_mind = Mind.FIGHT
			_come_in = randf_range(5.0, 9.0)
	elif randf() < (0.5 if _fled == 1 else 0.36):
		_go_shoot(randi_range(1, 2))   # breaks off to the bow
	else:
		_cooldown = randf_range(data.attack_cooldown_min, data.attack_cooldown_max)


func _state_guard(delta: float) -> void:
	if target == null or not is_instance_valid(target) or target.is_out_of_fight():
		_set_state(State.CHASE)
		return
	super._state_guard(delta)


# --- The bow ---------------------------------------------------------------------------------

func _go_shoot(shots: int) -> void:
	_mind = Mind.SHOOT
	_shots = shots
	_aim_wait = 0.0
	_break_off = BREAK_OFF
	_run_think = 0.0
	_cooldown = maxf(_cooldown, 0.3)


## Turns and runs for room to shoot, a roll first if you are on top of him. Stay on his heels and he fights instead.
func _open_the_gap(delta: float, to: Vector3, dist: float) -> void:
	var ahead := to.normalized()
	if dist < 3.5 and _break_off > BREAK_OFF - 0.1 and _wind >= ROLL_COST:
		_roll(-ahead, to)
		return
	_run_think -= delta
	if _run_think <= 0.0:
		_run_think = 0.4
		_run_dir = _way_out(-ahead)
	if _run_dir == Vector3.ZERO:
		_break_off = 0.0
		return
	model.turn_toward(_run_dir, deg_to_rad(data.turn_speed) * 1.6 * delta)
	_move(_run_dir * (data.run_speed + 0.9), delta)
	model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, false)


func _shoot_from_afar(delta: float, to: Vector3, dist: float) -> void:
	_break_off -= delta
	if _break_off > 0.0 and dist < SHOOT_FROM.x:
		_open_the_gap(delta, to, dist)
		return
	if dist < DRAW_SWORD_AT:
		_mind = Mind.FIGHT     # you got to him
		_cooldown = minf(_cooldown, 0.35)
		return
	_wield(true)
	var ahead := to.normalized()
	var sees := _can_see_cached(target)
	_aim_wait = 0.0 if sees else _aim_wait + delta
	if sees and _cooldown <= 0.0 and _facing_error(to) < 12.0 and _start_one(dist, true):
		return
	if _aim_wait > 1.6 or dist > SHOOT_FROM.y + 10.0:
		var heading := _steer_round(ahead, to, data.run_speed, delta)   # no shot: come closer until there is one
		_move(heading * data.run_speed * 0.8, delta)
		model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, false)
		if _aim_wait > 8.0:
			_mind = Mind.FIGHT
		return
	if dist < SHOOT_FROM.x and _ground_ahead(-ahead, 1.4) and _way_clear(-ahead, 1.3):
		_move(-ahead * 4.6, delta)       # gives ground while he nocks the next
		model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, false, true)
		return
	if randf() < delta * 0.5:
		_strafe_dir = -_strafe_dir
	_move(ahead.cross(Vector3.UP) * _strafe_dir * 1.6, delta)
	model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, true)


## He leads you, but not perfectly: run straight and he hits, turn or roll and he misses.
func _shoot(a: AttackData, index: int) -> void:
	if target == null:
		return
	var from := global_position + Vector3.UP * 1.5 * data.scale + model.forward() * 0.5
	var flight := target.global_position.distance_to(from) / a.projectile_speed
	var run := Vector3(target.velocity.x, 0.0, target.velocity.z)
	var aim := target.global_position + Vector3.UP * 1.1 + run * flight * lerpf(0.55, 0.85, _skill())
	var dir := (aim - from).normalized()
	_spawn_arrow(from, dir, a.projectile_speed, a.projectile_range, true, index)
	_net_arrow.rpc(from, dir, a.projectile_speed, a.projectile_range)


# --- Running ---------------------------------------------------------------------------------

func _take_flight(to: Vector3) -> void:
	_fled += 1
	_mind = Mind.FLEE
	_cornered = 0.0
	_run_think = 0.0
	_run_dir = -to.normalized()
	_state_time = 0.0
	_wield(false)
	if _wind >= ROLL_COST and to.length() < 5.0:
		_roll(-to.normalized(), to)


func _run(delta: float, to: Vector3, dist: float) -> void:
	_run_think -= delta
	if _run_think <= 0.0:
		_run_think = 0.5
		_run_dir = _way_out(-to.normalized())
	if _run_dir == Vector3.ZERO:
		_turn_at_bay()
		return
	model.turn_toward(_run_dir, deg_to_rad(data.turn_speed) * 1.6 * delta)
	_move(_run_dir * FLEE_SPEED, delta)
	model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), true, false)
	# run down: he turns and fights
	_cornered = _cornered + delta if dist < 2.6 else maxf(0.0, _cornered - delta * 0.5)
	if _cornered > 1.0:
		_turn_at_bay()
		return
	var hidden := not _can_see_cached(target)
	if _fled == 1 and (dist > SAFE_GAP or (hidden and dist > 16.0) or _state_time > 9.0):
		if dist > 12.0:
			_mind = Mind.HEAL
			_state_time = 0.0
			_hurt_mark = health
		else:
			_turn_at_bay()
	elif _fled >= 2 and dist > GONE_GAP * (0.65 if hidden else 1.0):
		_slip_away()
	elif _state_time > 16.0:
		_turn_at_bay()


var _hurt_mark := 0.0

## Binding his wounds takes a moment. Hit him and it is spoiled.
func _bind_wounds(delta: float, to: Vector3, dist: float) -> void:
	_move(Vector3.ZERO, delta)
	model.turn_toward(to, deg_to_rad(200.0) * delta)
	if _state_time < delta * 1.5:
		model.play_fitted(CharacterModel.ANIM_DRINK, HEAL_TIME, 0.15)
	if health < _hurt_mark - 1.0 or dist < 5.0:
		_mind = Mind.FIGHT
		_cooldown = 0.2
		return
	if _state_time >= HEAL_TIME:
		health = minf(max_health, health + max_health * HEAL)
		_wind = WIND
		_go_shoot(3)


func _turn_at_bay() -> void:
	_mind = Mind.FIGHT
	_cooldown = 0.0
	if _fled >= 2:
		_wind = WIND


## The openest way, as near as can be to straight away from you.
func _way_out(away: Vector3) -> Vector3:
	for deg: float in [0.0, 25.0, -25.0, 50.0, -50.0, 80.0, -80.0, 110.0, -110.0]:
		var d := away.rotated(Vector3.UP, deg_to_rad(deg * _strafe_dir))
		if _way_clear(d, 5.0) and _ground_ahead(d, 2.0) and _ground_ahead(d, 5.0) and _floor_at(global_position + d * 6.0) != Vector3.INF:
			return d
	return Vector3.ZERO


# --- Being hit -------------------------------------------------------------------------------

func _apply_hit(hit: HitInfo) -> HitInfo.Result:
	var was := state
	var result := super._apply_hit(hit)
	if state == State.DEAD or result == HitInfo.Result.IGNORED:
		return result
	if hit.attacker is Player:
		_meet()
		if was == State.IDLE:
			_begin(hit.attacker)
	# two blows on his guard and he strikes back out of it
	if state == State.GUARD and _guard_hits >= 2:
		_end_guard(randf() < data.counter_chance)
	return result


func _start_phase2() -> void:
	pass


# --- What he holds ---------------------------------------------------------------------------

func _wield(bow: bool) -> void:
	net_bow = bow


func _arm() -> void:
	super._arm()
	model.attach_to_hand(KNIFE.instantiate(), "l")
	if model is WatcherModel:
		(model as WatcherModel).show_bow(true)


func _take_up() -> void:
	model.clear_hands()
	_weapon = (BOW if net_bow else data.weapon_scene).instantiate()
	model.attach_to_hand(_weapon, "r")
	if not net_bow:
		model.attach_to_hand(KNIFE.instantiate(), "l")
	(model as WatcherModel).show_knife(KNIFE if net_bow else null)
	(model as WatcherModel).show_bow(not net_bow)
	(model as WatcherModel).show_sword(data.weapon_scene if net_bow else null)
