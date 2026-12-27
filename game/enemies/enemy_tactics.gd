class_name EnemyTactics
extends RefCounted
## How enemies fight together, "dangerous but fair" (ENEMY_LIFE_PLAN.md). Host only.
##
##   * Blows from different enemies on one player never land together (STRIKE_GAP).
##   * No swing lands without time to read it (MIN_LEAD, longer from behind).
##   * One of a group works round to your back while it waits.
##   * Drinking a flask or a broken guard brings them in.
##   * Friends who can see a fight close by join it after a moment.
##   * Archers move to find a clear shot.

## Blows from two different enemies on the same player land at least this far apart (seconds).
const STRIKE_GAP := 0.45
## A swing's first blow never lands sooner than this after it starts (seconds) ...
const MIN_LEAD := 0.4
## ... or this, when it starts from behind you (outside REAR_ARC degrees of where you face).
const REAR_LEAD := 0.65
const REAR_ARC := 100.0
## A swing held back for another's blow is remembered this long (so waiting doesn't
## re-roll which attack it is, and whether it is a delayed one, every frame).
const PLAN_TIME := 0.8

## Punishing an opening (drinking, guard broken): seconds to react (Tithelands, Sallow Mire),
## how likely, how long it presses, and from how far.
const REACT_TIME := Vector2(0.45, 0.25)
const PRESS_CHANCE := Vector2(0.6, 0.95)
const PRESS_TIME := 1.6
const PRESS_RANGE := 12.0

## A calm friend this close to a fight it can see joins it, after JOIN_DELAY seconds.
const JOIN_RANGE := 7.0
const JOIN_DELAY := Vector2(0.5, 0.9)
const JOIN_EVERY := 0.5

## With at least this many melee enemies on you, one of the waiting ones goes for your back.
const FLANK_GROUP := 3

## Archers look for a clear shot this often (seconds), this far to either side.
const SHOT_SEARCH_EVERY := 0.4
const SHOT_STEPS := [2.0, 4.0, 6.0, 8.0]

var enemy: Enemy
## It was pulled in by a friend's fight: it pulls nobody else (one hop, like a horn).
var rallied := false

var _plan: AttackData
var _plan_hold := 1.0
var _plan_until := 0.0
var _shot_at: Player     # an arrow or bolt of ours is in the air toward them ...
var _shot_lands := 0.0   # ... and arrives about now
var _opening_was := false
var _react := -1.0
var _press_left := 0.0
var _rally_wait := 0.0
var _spot := Vector3.INF  # archer: where it is going for a clear shot
var _search_wait := 0.0
var _side := 1.0

static var _flank_frame := -1
static var _flankers := {}  # player -> Enemy


func _init(e: Enemy) -> void:
	enemy = e
	_side = 1.0 if randf() < 0.5 else -1.0


func reset() -> void:
	rallied = false
	_plan = null
	_shot_at = null
	_opening_was = false
	_react = -1.0
	_press_left = 0.0
	_spot = Vector3.INF


static func now() -> float:
	return Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)


# --- Timing blows -------------------------------------------------------------------

## Real seconds for attack `a` to run from animation time `from_t` to `to_t`, played at
## `speed`, its wind-up held by `hold` and the part before the blow slowed by `lead`.
static func seconds_to(a: AttackData, from_t: float, to_t: float, speed: float, hold: float, lead: float) -> float:
	var t := from_t
	var total := 0.0
	var marks := [a.windup_until, a.hit_start, to_t]
	marks.sort()
	for m: float in marks:
		var end := minf(m, to_t)
		if end <= t:
			continue
		var rate := a.anim_speed * speed
		if t < a.windup_until:
			rate *= a.windup_speed_mult * hold
		if t < a.hit_start:
			rate *= lead
		total += (end - t) / maxf(rate, 0.01)
		t = end
	return total


## Seconds from now until each blow of `a` (at animation time `t`) lands.
static func impacts(a: AttackData, t: float, speed: float, hold: float, lead: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if t <= a.hit_end:
		out.append(seconds_to(a, t, maxf(a.hit_start, t), speed, hold, lead))
	for w in a.extra_hits:
		if t <= w.y:
			out.append(seconds_to(a, t, maxf(w.x, t), speed, hold, lead))
	return out


## Is this enemy behind `p` (where they can't guard or see it)?
func is_behind(p: Player) -> bool:
	var to := enemy.global_position - p.global_position
	to.y = 0.0
	if to.length() < 0.05:
		return false
	return rad_to_deg(p.model.forward().angle_to(to)) > REAR_ARC


## How much to slow the start of swing `a` at `p` so its first blow can be read (1 = as it is).
func lead_mult(p: Player, a: AttackData, hold: float) -> float:
	var need := REAR_LEAD if is_behind(p) else MIN_LEAD
	var lead := seconds_to(a, 0.0, a.hit_start, enemy.swing_speed(), hold, 1.0)
	return clampf(lead / need, 0.1, 1.0)


## Seconds until each blow this enemy already has coming at `p` lands.
func pending_on(p: Player) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var runner := enemy._attack
	if enemy.state == Enemy.State.ATTACK and enemy.target == p and runner.attack:
		var a := runner.attack
		if a.projectile_speed > 0.0:
			if not enemy._shot:
				out.append(seconds_to(a, runner.t, maxf(a.hit_start, runner.t), enemy.swing_speed(), runner.windup_scale, enemy._lead_mult)
						+ _flight(p, a))
		elif not a.grip:
			out = impacts(a, runner.t, enemy.swing_speed(), runner.windup_scale, enemy._lead_mult)
	if _shot_at == p and _shot_lands > now():
		out.append(_shot_lands - now())
	return out


func _flight(p: Player, a: AttackData) -> float:
	return enemy.global_position.distance_to(p.global_position) / maxf(a.projectile_speed, 1.0)


## Would swing `a`, started now, land together with somebody else's blow on `p`?
func would_clash(p: Player, a: AttackData, hold: float) -> bool:
	if a.grip:
		return false
	var mine := PackedFloat32Array()
	var lead := lead_mult(p, a, hold)
	if a.projectile_speed > 0.0:
		mine.append(seconds_to(a, 0.0, a.hit_start, enemy.swing_speed(), hold, lead) + _flight(p, a))
	else:
		mine = impacts(a, 0.0, enemy.swing_speed(), hold, lead)
	for n in enemy.get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null or e == enemy or e.tactics == null or e.state == Enemy.State.DEAD \
				or (e.target != p and e.tactics._shot_at != p):
			continue  # nothing of theirs is coming at this player
		for theirs in e.tactics.pending_on(p):
			for m in mine:
				if absf(m - theirs) < STRIKE_GAP:
					return true
	return false


## The swing it was waiting to make, if it can still make it ([attack, hold] or []).
func planned(choices: Array[AttackData]) -> Array:
	if _plan and now() < _plan_until and choices.has(_plan):
		return [_plan, _plan_hold]
	return []


func keep_plan(a: AttackData, hold: float) -> void:
	if _plan != a or now() >= _plan_until:
		_plan_until = now() + PLAN_TIME
	_plan = a
	_plan_hold = hold


func drop_plan() -> void:
	_plan = null


## Our arrow is away: it counts as a blow on its way until it arrives.
func loosed(p: Player, a: AttackData) -> void:
	_shot_at = p
	_shot_lands = now() + _flight(p, a)


# --- Openings -----------------------------------------------------------------------

## Chasing, every frame: a flask raised or a guard broken, and after a moment it goes for you.
func watch_opening(delta: float, dist: float) -> void:
	var p := enemy.target
	var open := p != null and (p.state == Player.State.DRINK or p.state == Player.State.GUARD_BREAK)
	if open and not _opening_was and dist <= PRESS_RANGE and enemy._can_see_cached(p) \
			and randf() < lerpf(PRESS_CHANCE.x, PRESS_CHANCE.y, enemy._skill()):
		_react = lerpf(REACT_TIME.x, REACT_TIME.y, enemy._skill())
		enemy.mind.calls_opening(p.state == Player.State.DRINK)
	_opening_was = open
	_press_left -= delta
	if _react >= 0.0:
		_react -= delta
		if _react < 0.0:
			press()


## Go for them now (an opening, or a friend called it).
func press() -> void:
	_press_left = PRESS_TIME
	enemy._cooldown = minf(enemy._cooldown, 0.0)


func is_pressing() -> bool:
	return _press_left > 0.0


# --- Friends join ---------------------------------------------------------------------

## While it fights: calm friends close by who can see it get ready and join.
func rally(delta: float) -> void:
	if rallied or enemy.data.boss:
		return
	_rally_wait -= delta
	if _rally_wait > 0.0:
		return
	_rally_wait = JOIN_EVERY
	var p := enemy.target
	if p == null or p.global_position.distance_to(enemy.global_position) > PRESS_RANGE:
		return
	for n in enemy.get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null or e == enemy or e.state not in [Enemy.State.IDLE, Enemy.State.SEARCH] or e.target != null or e._alarm_time >= 0.0:
			continue
		if e.data.boss or e.data.ambush_range > 0.0 or EnemyRivals.hostile(enemy, e):
			continue
		if e.global_position.distance_to(enemy.global_position) > JOIN_RANGE \
				or absf(e.global_position.y - enemy.global_position.y) > Enemy.SAME_LEVEL \
				or not enemy.post._clear_between(e):
			continue
		e.tactics.rallied = true
		e._alert_word("!", Color(0.9, 0.18, 0.12))
		var getting_up := e.post.get_up_time() if e.post else 0.0  # off a seat, or asleep
		e.raise_alarm(p, getting_up + randf_range(JOIN_DELAY.x, JOIN_DELAY.y), false)
		if e.post:
			e.post.get_up()


# --- Surrounding you --------------------------------------------------------------------

## With a group on you, is this the one that goes for your back? (The waiting one
## already furthest round.)
func is_flanker() -> bool:
	if enemy.mind.sent_round():
		return true  # a friend told it to
	var p := enemy.target
	var frame := Engine.get_physics_frames()
	if frame != _flank_frame:
		_flank_frame = frame
		_flankers.clear()
	if not _flankers.has(p):
		var group := 0
		var best: Enemy
		var best_angle := -1.0
		for n in enemy.get_tree().get_nodes_in_group(&"enemies"):
			var e := n as Enemy
			if e == null or e.target != p or e.data.keep_distance > 0.0 or e.data.boss or not e.is_fighting():
				continue
			group += 1
			if e.state != Enemy.State.CHASE:
				continue
			var to := e.global_position - p.global_position
			to.y = 0.0
			var angle: float = p.model.forward().angle_to(to)
			if angle > best_angle:
				best_angle = angle
				best = e
		_flankers[p] = best if group >= FLANK_GROUP else null
	return _flankers[p] == enemy


## Edge round the player toward their back, at a little under swinging distance.
func circle_behind(delta: float, pace := 1.3) -> void:
	var p := enemy.target
	var from := enemy.global_position - p.global_position
	from.y = 0.0
	var forward := p.model.forward()
	forward.y = 0.0
	if from.length() < 0.05:
		enemy._move(Vector3.ZERO, delta)
		return
	var angle := forward.signed_angle_to(from, Vector3.UP)
	if absf(angle) > deg_to_rad(150.0):
		enemy._move(Vector3.ZERO, delta)  # there: hold it
		return
	var turn := signf(angle) if absf(angle) > 0.15 else _side
	var radius := maxf(enemy.data.attack_range * 0.8, 1.5)
	var goal := p.global_position + from.normalized().rotated(Vector3.UP, turn * deg_to_rad(30.0)) * radius
	var step := goal - enemy.global_position
	step.y = 0.0
	if not enemy._way_clear(step, 1.0):
		_side = -_side  # a wall that way
		enemy._move(Vector3.ZERO, delta)
		return
	enemy._move(step.normalized() * enemy.data.walk_speed * pace, delta)


# --- Archers --------------------------------------------------------------------------

## A clear line for an arrow from `at`: no wall, and no friend just in front.
func _clear_shot(at: Vector3) -> bool:
	var p := enemy.target
	var from := at + Vector3.UP * 1.45 * enemy.data.scale
	var to := p.global_position + Vector3.UP * 1.1
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = Enemy.see_through(enemy.get_tree())
	if not enemy.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return false
	var line := p.global_position - at
	line.y = 0.0
	var length := line.length()
	for n in enemy.get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null or e == enemy or e.state == Enemy.State.DEAD:
			continue
		var rel := e.global_position - at
		rel.y = 0.0
		var along := rel.dot(line / maxf(length, 0.01))
		if along > 0.3 and along < length - 1.5 and (rel - line / maxf(length, 0.01) * along).length() < 0.5 * e.data.scale:
			return false
	return true


## An archer between shots: stand where it can see you, or move to where it can
## (to one side, else closer). It plays its own walk or stance.
func archer_move(delta: float, to: Vector3) -> void:
	var data := enemy.data
	if enemy._perched:
		enemy._move(Vector3.ZERO, delta)
		enemy.model.play(enemy.model.idle_anim, 0.25)
		return
	var dist := to.length()
	_search_wait -= delta
	if _search_wait <= 0.0:
		_search_wait = SHOT_SEARCH_EVERY
		_spot = Vector3.INF
		if not _clear_shot(enemy.global_position):
			var lateral := to.normalized().cross(Vector3.UP)
			for k: float in SHOT_STEPS:
				for side in [_side, -_side]:
					var at: Vector3 = enemy.global_position + lateral * side * k
					if _spot == Vector3.INF and enemy._way_clear(lateral * side, k) and _clear_shot(at):
						_spot = at
						_side = side
		elif dist <= data.attack_range * 0.95:
			_spot = enemy.global_position  # it has its shot: stay put
	var heading := Vector3.ZERO
	if _spot != Vector3.INF:
		var step := _spot - enemy.global_position
		step.y = 0.0
		if step.length() > 0.4:
			heading = step.normalized()
	elif dist > data.keep_distance + 1.0:
		# Nowhere to the side: come closer, round what's in the way.
		heading = enemy._steer_round(to.normalized(), to, data.run_speed, delta)
	enemy._move(heading * data.run_speed * 0.8, delta)
	if heading == Vector3.ZERO:
		enemy.model.play(enemy.model.idle_anim, 0.25)
	else:
		enemy.model.update_locomotion(Vector3(enemy.velocity.x, 0, enemy.velocity.z).length(), false, false)
