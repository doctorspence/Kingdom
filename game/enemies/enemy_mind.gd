class_name EnemyMind
extends RefCounted
## What an enemy makes of the people around it (ENEMY_LIFE_PLAN.md, "Living with each other").
## Host only; friends' machines see the results (movement, animation, state, voice).
##
## CALM      talks with friends, strolls over to one for a chat, grumbles alone, and finds
##           the bodies of friends killed out of its sight.
## FIGHTING  somebody calls the next move and the others answer and DO it: one goes for your
##           back, all rush at once, or they back off and make you come. A hurt one cries out,
##           a friend steps in between. Seeing friends die eats a bandit's nerve: when it goes
##           he runs for help and brings it back, or, caught, begs. Knights never run.
## AFTER     lose them and they search together, calling to each other, before going home.
##
## Every call is made first and acted on after, so listening to them tells you what's coming.

## Friends within this distance count as being in it together.
const NEAR := 15.0
## Calm life only runs with a player this close (nobody else would see it).
const SHOW_RANGE := 32.0

## Seconds between two called moves on the same player.
const PLAN_EVERY := Vector2(4.0, 7.0)
## Seconds from a call to the move, so you can hear it coming.
const CALL_LEAD := 0.55
const FLANK_TIME := 5.0
const HOLD_TIME := 2.2
const HOLD_AT := 4.2         # metres they keep off while holding

## Cover: a friend stands between you and a hurt one for this long.
const HURT_AT := 0.38
const COVER_TIME := 4.5

## Nerve, 0 to 1 (bandits only). What takes it away, and where it goes.
const NERVE_START := Vector2(0.72, 1.0)
const LOST_FRIEND := 0.27
const LOST_LEADER := 0.42
const FRIEND_RAN := 0.12
const BADLY_HURT := 0.22
const ALL_ALONE := 0.2
const BREAK_AT := 0.22
## Even broken, some stand and fight it out.
const STANDS_ANYWAY := 0.25

const FLEE_SPEED := 1.45     # of its run speed
const FLEE_TIME := 11.0
const HELP_RANGE := 60.0
const CAUGHT := 2.3          # metres: you are on it
const BEG_TIME := 4.5

const SEARCH_TIME := 13.0
const SEARCH_LOOK := 1.4

enum Act { NONE, VISIT, VISITING, GO_BACK, BODY, KNEEL }

var enemy: Enemy
## Talks and has company in it (bandits, Dark Ages, Knights; not beasts or bosses).
var enabled := false
## Loses its nerve (bandits who aren't named). Checks can turn it off.
var can_break := false
var nerve := 1.0
var talk: EnemyTalk
var act := Act.NONE

var _later: Array[Array] = []        # [time left, Callable]
var _talk_wait := 0.0
var _visit_wait := 0.0
var _mutter_wait := 0.0
var _body_wait := 0.0
var _friend: Enemy                   # the one it is visiting, or found dead
var _act_time := 0.0
var _edge_left := 0.0                # on edge: sees and hears keener

var _flank_until := 0.0
var _hold_until := 0.0
var _protects: Enemy                 # standing in front of this hurt friend ...
var _protect_until := 0.0
var _behind: Enemy                   # hurt, keeping behind this friend
var _behind_until := 0.0
var _cried := false                  # already called for help this fight
var _alone_counted := false
var _leader_said_bleeding := false
var last_seen := Vector3.INF         # where it last saw the player it is fighting

var _run_from: Player
var _run_to := Vector3.INF
var _helper: Enemy
var _begging := false
var _begged := false
var _beg_left := 0.0
var _caught := 0.0
var _brings := false                 # coming back with friends

var _points: Array[Vector3] = []
var _look_left := 0.0
var _look_dir := Vector3.ZERO

static var _next_plan := {}          # player instance id -> time


func _init(e: Enemy) -> void:
	enemy = e
	enabled = e.voice != null and e.voice.style != "" and not e.data.boss
	can_break = enabled and e.voice.style == "loose" and not e.data.named and not e._perched
	nerve = randf_range(NERVE_START.x, NERVE_START.y)
	_talk_wait = randf_range(2.0, 9.0)
	_visit_wait = randf_range(15.0, 45.0)
	_mutter_wait = randf_range(10.0, 40.0)
	_body_wait = randf()


func reset() -> void:
	nerve = randf_range(NERVE_START.x, NERVE_START.y)
	_later.clear()
	_end_talk()
	act = Act.NONE
	_friend = null
	if enemy.state != Enemy.State.RETURN:
		_edge_left = 0.0  # (walking home doesn't calm it: it stays on edge)
	_flank_until = 0.0
	_hold_until = 0.0
	_protects = null
	_behind = null
	_cried = false
	_alone_counted = false
	_leader_said_bleeding = false
	last_seen = Vector3.INF
	_run_from = null
	_helper = null
	_begging = false
	_begged = false
	_brings = false
	_points.clear()


static func now() -> float:
	return EnemyTactics.now()


## Do this in `wait` seconds, unless it dies or goes home first.
func later(wait: float, what: Callable) -> void:
	_later.append([wait, what])


## Host, every frame, whatever it is doing.
func tick(delta: float) -> void:
	if not enabled or enemy.state == Enemy.State.DEAD:
		return
	_edge_left -= delta
	for i in range(_later.size() - 1, -1, -1):
		_later[i][0] -= delta
		if _later[i][0] <= 0.0:
			var what: Callable = _later[i][1]
			_later.remove_at(i)
			what.call()
			if i > _later.size():
				break  # (what it did cleared the list)


## Same side, alive, within `reach` metres and not this one. `fighting`: only those in the fight.
func friends(reach := NEAR, fighting := false) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for n in enemy.get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null or e == enemy or e.state == Enemy.State.DEAD or e.mind == null or not e.mind.enabled:
			continue
		if e.voice.style != enemy.voice.style or e.global_position.distance_to(enemy.global_position) > reach:
			continue
		if fighting and not e.is_fighting():
			continue
		out.append(e)
	out.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return a.global_position.distance_squared_to(enemy.global_position) < b.global_position.distance_squared_to(enemy.global_position))
	return out


# --- Calm -----------------------------------------------------------------------------

func is_calm() -> bool:
	return enabled and enemy.state == Enemy.State.IDLE and enemy._alarm_time < 0.0 and enemy.target == null \
			and enemy.rival == null and enemy.post.enabled and not enemy.post.resting


## Can a shout bring it? Calm, or asleep by the fire.
func can_rouse() -> bool:
	return enabled and enemy.state == Enemy.State.IDLE and enemy._alarm_time < 0.0 and enemy.target == null \
			and enemy.rival == null and enemy.post.enabled and not enemy._perched


## Walking over to somebody or seeing to a body: not free to talk.
func is_busy() -> bool:
	return act != Act.NONE and act != Act.VISITING


func perception() -> float:
	return 1.5 if _edge_left > 0.0 else 1.0


## Host, calm on its post, before the post does its own thing. True: this has it (it moved itself).
func calm_tick(delta: float) -> bool:
	if not is_calm() or not enemy._player_within(SHOW_RANGE):
		if talk:
			_end_talk()
		return act != Act.NONE and is_calm() and _do_act(delta)
	if act != Act.NONE:
		_run_talk(delta)
		return _do_act(delta)
	_body_wait -= delta
	if _body_wait <= 0.0:
		_body_wait = 0.6
		if _look_for_bodies():
			return true
	if enemy.post.sneaking:
		return false  # creeping up on somebody: not a word
	if talk:
		_run_talk(delta)
		return false
	_talk_wait -= delta
	if _talk_wait <= 0.0:
		_talk_wait = randf_range(3.0, 6.0)
		var who: Array[Enemy] = [enemy]
		for e in friends(EnemyTalk.RANGE):
			if e.mind.is_calm() and not e.mind.is_busy() and e.mind.talk == null and not e.post.sneaking \
					and who.size() < 3 and enemy.post._clear_between(e):
				who.append(e)
		if who.size() >= 2 and enemy.voice._has_floor(EnemyVoice.Loud.TALK):
			if _edge_left > 0.0:
				enemy.voice.say("on_edge")
			else:
				talk = EnemyTalk.begin(who)
			return false
	_visit_wait -= delta
	if _visit_wait <= 0.0:
		_visit_wait = randf_range(25.0, 60.0)
		if _go_visiting():
			return true
	_mutter_wait -= delta
	if _mutter_wait <= 0.0:
		_mutter_wait = randf_range(25.0, 60.0)
		if friends(EnemyTalk.RANGE).is_empty() and enemy._player_within(18.0):
			enemy.voice.say("mutter")
	return false


func _run_talk(delta: float) -> void:
	if talk and talk.cast.get("a") == enemy:
		talk.tick(delta)


func rest_from_talk() -> void:
	_talk_wait = randf_range(6.0, 16.0)


func _end_talk() -> void:
	if talk:
		talk.stop()
	talk = null


## Up and over to a friend standing by himself or in another group, for a word.
func _go_visiting() -> bool:
	var p := enemy.post
	if p.spot_kind != EnemyPost.Spot.NONE or p.is_patrolling() or p.watching or enemy._perched:
		return false
	for e in friends(14.0):
		var d := e.global_position.distance_to(enemy.global_position)
		if d < 4.0 or not e.mind.is_calm() or e.mind.is_busy() or e.mind.talk != null or e.post.is_patrolling():
			continue
		if absf(e.global_position.y - enemy.global_position.y) > 1.5 or not enemy._line_clear(enemy.global_position, e.global_position):
			continue
		_friend = e
		_start_act(Act.VISIT)
		return true
	return false


func _start_act(a: Act) -> void:
	act = a
	_act_time = 0.0


func _do_act(delta: float) -> bool:
	_act_time += delta
	match act:
		Act.VISIT:
			if not _friend_ok() or _act_time > 18.0:
				_start_act(Act.GO_BACK)
			elif _walk_to(_friend.global_position, 1.7, delta):
				_start_act(Act.VISITING)
				var took := enemy.voice.say("greet", _friend)
				enemy.post.speak(_friend, took)
				_friend.post.listen(enemy, took + 1.5)
				var host := _friend
				later(took + 0.4, func() -> void:
					if is_instance_valid(host) and host.mind.is_calm():
						host.post.speak(enemy, host.voice.say("greet_back")))
				later(took + 2.6, func() -> void:
					if act == Act.VISITING and _friend_ok() and _friend.mind.talk == null:
						talk = EnemyTalk.begin([enemy, _friend] as Array[Enemy]))
			return true
		Act.VISITING:
			if not _friend_ok() or _act_time > 30.0 or (_act_time > 6.0 and talk == null):
				_start_act(Act.GO_BACK)
				return true
			enemy._move(Vector3.ZERO, delta)
			enemy.model.turn_toward(_friend.global_position - enemy.global_position, 3.0 * delta)
			enemy.post.hold_pose(delta)
			return true
		Act.GO_BACK:
			var back := _walk_to(enemy._spawn.origin, 0.4, delta)
			if back or _act_time > 25.0:
				act = Act.NONE
				_friend = null
				if back or not enemy.patrol_points.is_empty():
					enemy.post.resume()
				else:
					enemy._set_state(Enemy.State.RETURN)  # (finds its way, or is put back unseen)
			return true
		Act.BODY:
			if _friend == null or not is_instance_valid(_friend) or _friend.state != Enemy.State.DEAD:
				_start_act(Act.GO_BACK)
			elif _act_time > 14.0:
				act = Act.NONE  # can't get to him, but it sees well enough
				_raise_murder()
			elif _walk_to(_friend.global_position, 1.25, delta):
				_start_act(Act.KNEEL)
				enemy.voice.say("found", _friend, true)
				enemy.model.play(&"Fixing_Kneeling", 0.35, 0.6, true)
			return true
		Act.KNEEL:
			enemy._move(Vector3.ZERO, delta)
			if _act_time > 3.0:
				act = Act.NONE
				_raise_murder()
			return true
	return false


func _friend_ok() -> bool:
	return _friend != null and is_instance_valid(_friend) and _friend.mind.is_calm()


## Walk (at ease) to within `near` of a place. True once there.
func _walk_to(at: Vector3, near: float, delta: float) -> bool:
	var to := at - enemy.global_position
	to.y = 0.0
	if to.length() <= near:
		enemy._move(Vector3.ZERO, delta)
		return true
	var heading := enemy._steer_round(to.normalized(), to, enemy.data.walk_speed, delta)
	if not enemy._ground_ahead(heading, 1.0):
		enemy._move(Vector3.ZERO, delta)
		_act_time += delta * 6.0  # an edge: it soon thinks better of it
		return false
	enemy.model.turn_toward(heading, deg_to_rad(enemy.data.turn_speed) * 0.5 * delta)
	enemy._move(heading * enemy.data.walk_speed, delta)
	enemy.post.walk(Vector3(enemy.velocity.x, 0, enemy.velocity.z).length())
	return false


# --- Finding a friend dead --------------------------------------------------------------

## A body of its own side that nobody has found yet, in front of it and in plain view.
func _look_for_bodies() -> bool:
	if enemy._perched:
		return false
	for n in enemy.get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null or e.state != Enemy.State.DEAD or e.voice == null or e.voice.style != enemy.voice.style or e.has_meta(&"found"):
			continue
		var to := e.global_position - enemy.global_position
		if to.length() > 13.0 or absf(to.y) > 2.0 or e._state_time < 1.0 or enemy._facing_error(to) > 75.0:
			continue
		if not enemy.post._clear_between(e):
			continue
		e.set_meta(&"found", true)
		_end_talk()
		enemy.post.get_up()
		_friend = e
		_start_act(Act.BODY)
		enemy.voice.say("huh")
		return true
	return false


## "He's dead!" Everybody near drops what they are doing and looks for whoever did it.
func _raise_murder() -> void:
	var at := _friend.global_position if _friend and is_instance_valid(_friend) else enemy.global_position
	var took := enemy.voice.say("found_shout", null, true)
	enemy._alert_word("!", Color(0.95, 0.6, 0.15))
	var out := friends(20.0)
	for e in out:
		if e.mind.can_rouse():
			e.mind._edge_left = 75.0
			var delay := e.post.get_up_time() + randf_range(0.4, 1.1)
			e.post.get_up()
			var i := out.find(e)
			e.mind.later(delay, func() -> void:
				if e.mind.is_calm():
					e.mind.start_search(at, i + 1, false))
	_edge_left = 75.0
	later(took + 0.8, func() -> void: enemy.voice.say("warm"))
	start_search(at, 0, false)


# --- Noticing ------------------------------------------------------------------------------

## Half heard something: says so; a friend answers and looks round too.
func heard_something() -> void:
	if not enabled:
		return
	_drop_calm()
	var took := enemy.voice.say("huh")
	if took <= 0.0:
		return
	for e in friends(9.0):
		if e.mind.is_calm():
			e.mind._end_talk()
			e.post.listen(enemy, 3.0)
			e.mind.later(took + 0.4, func() -> void:
				if e.mind.is_calm():
					e.voice.say("go_look"))
			return


func shrugged_it_off() -> void:
	if not enabled:
		return
	var took := enemy.voice.say("nothing")
	for e in friends(12.0):
		if took > 0.0 and e.mind.is_calm():
			e.mind.later(took + 0.4, func() -> void:
				if e.mind.is_calm():
					e.voice.say("told_you"))
			return


## It has seen `p`: shouts, and the first friend to be ready answers.
func saw_player(p: Player) -> void:
	if not enabled:
		return
	_drop_calm()
	last_seen = p.global_position
	enemy.voice.hush()
	var topic := "came_back" if _brings else "spot"
	_brings = false
	var took := enemy.voice.say(topic)
	if took <= 0.0:
		return
	for e in friends(EnemyPost.ALERT_RANGE + 4.0):
		if e.state != Enemy.State.FLEE:
			e.mind.later(took + 0.15, func() -> void: e.voice.say("answer_spot"))
			return


func _drop_calm() -> void:
	_end_talk()
	act = Act.NONE
	_friend = null


# --- The fight: calling the next move ---------------------------------------------------------

## Chasing: true while a called move or a friend in trouble decides where it stands.
func fight_tick(delta: float, to: Vector3, dist: float) -> bool:
	if not enabled or enemy.target == null:
		return false
	if enemy._can_see_cached(enemy.target):
		last_seen = enemy.target.global_position
	if _wants_to_run():
		return true
	_plan(dist)
	# Hurt: keeps a friend between itself and you.
	if _behind:
		if now() > _behind_until or not is_instance_valid(_behind) or not _behind.is_fighting():
			_behind = null
		else:
			var away := _behind.global_position - enemy.target.global_position
			away.y = 0.0
			return _go_stand(_behind.global_position + away.normalized() * 2.6, to, delta, true)
	# Covering: stands between you and the hurt one (and still swings if you come close).
	if _protects:
		if now() > _protect_until or not is_instance_valid(_protects) or not _protects.is_fighting():
			_protects = null
		elif dist > enemy.data.attack_range * 0.9:
			var line := _protects.global_position - enemy.target.global_position
			line.y = 0.0
			if line.length() > 2.0:
				return _go_stand(enemy.target.global_position + line.normalized() * minf(enemy.data.attack_range * 0.8, line.length() * 0.6), to, delta, false)
	# Sent round behind you: keeps going until it is there, then goes in.
	if sent_round():
		var from := -to
		var angle := rad_to_deg(enemy.target.model.forward().angle_to(from))
		if angle > 135.0 or dist > 7.0:
			_flank_until = 0.0
			if angle > 135.0:
				enemy.tactics.press()
		else:
			enemy.tactics.circle_behind(delta, 1.9)
			enemy.model.update_locomotion(Vector3(enemy.velocity.x, 0, enemy.velocity.z).length(), false, true)
			return true
	# Holding: off you, weapon up, waiting for you to come.
	if now() < _hold_until and enemy._pressure == 0:
		if dist < enemy.data.attack_range * 0.7:
			_hold_until = 0.0  # you came: the wait is over
			enemy._cooldown = minf(enemy._cooldown, 0.1)
			return false
		# Fan out: each to its own place in the ring round you, further off, then stand ready.
		var out := enemy._slot_point() - enemy.target.global_position
		out.y = 0.0
		var step := enemy.target.global_position + out.normalized() * HOLD_AT - enemy.global_position
		step.y = 0.0
		if step.length() > 0.6 and enemy._way_clear(step, minf(step.length(), 1.0)):
			enemy._move(step.normalized() * enemy.data.walk_speed * 1.3, delta)
			enemy.model.update_locomotion(Vector3(enemy.velocity.x, 0, enemy.velocity.z).length(), false, true)
		elif not enemy.fight.wait(delta, to):
			enemy._move(Vector3.ZERO, delta)
			enemy.model.play(enemy.model.idle_anim, 0.2)
		return true
	return false


## Move to a spot, facing the player. True (it moved itself), false once there and free to fight.
func _go_stand(at: Vector3, to: Vector3, delta: float, stay: bool) -> bool:
	var step := at - enemy.global_position
	step.y = 0.0
	if step.length() < 0.5 or not enemy._way_clear(step, minf(step.length(), 1.2)):
		if stay:
			enemy._move(Vector3.ZERO, delta)
			enemy.model.play(enemy.model.idle_anim, 0.2)
		return stay
	enemy.model.turn_toward(to, deg_to_rad(enemy.data.turn_speed) * delta)
	enemy._move(step.normalized() * enemy.data.run_speed * 1.15, delta)
	enemy.model.update_locomotion(Vector3(enemy.velocity.x, 0, enemy.velocity.z).length(), false, false)
	return true


## Is it the one told to go round behind you?
func sent_round() -> bool:
	return now() < _flank_until


## Every few seconds one of them calls what they do next. One plan at a time per player.
func _plan(dist: float) -> void:
	var p := enemy.target
	var key := p.get_instance_id()
	var t := now()
	var next: float = _next_plan.get(key, -1.0)
	if next < 0.0 or next - t > PLAN_EVERY.y + 1.0:
		_next_plan[key] = t + randf_range(1.5, 3.5)  # a fight just starting: a moment to settle
		return
	if t < next or dist > 9.0 or enemy.voice.is_speaking():
		return
	_next_plan[key] = t + randf_range(PLAN_EVERY.x, PLAN_EVERY.y)
	var team: Array[Enemy] = []
	for e in friends(NEAR, true):
		if e.target == p and e.state == Enemy.State.CHASE and e.mind._behind == null:
			team.append(e)
	if p.health < p.max_health() * 0.35 and not _leader_said_bleeding and enemy.voice.say("bleeding") > 0.0:
		_leader_said_bleeding = true
		_rush(team, 0.4)
		return
	var melee := team.filter(func(e: Enemy) -> bool: return e.data.keep_distance <= 0.0)
	var before := enemy.voice.said.size()
	if melee.is_empty():
		if randf() < 0.6:
			enemy.voice.say("last" if _alone_counted else "taunt")
		return
	var r := randf()
	if r < 0.4:
		_call_flank(melee)
	elif r < 0.65:
		if enemy.voice.say("together") > 0.0:
			_answer(melee[0], "aye", 0.35)
			_rush(team, CALL_LEAD)
	elif r < 0.85:
		if enemy.voice.say("hold") > 0.0:
			for e: Enemy in melee + [enemy]:
				e.mind._hold_until = t + CALL_LEAD + HOLD_TIME * randf_range(0.8, 1.2)
				e._cooldown = maxf(e._cooldown, HOLD_TIME * 0.8)
				e.fight._next = minf(e.fight._next, randf_range(0.2, 0.8))  # a guard pose while it waits
	else:
		enemy.voice.say("taunt")
	if not enemy.voice.is_speaking() and enemy.voice.said.size() == before:
		_next_plan[key] = t + 1.0  # couldn't get a word in: somebody tries again shortly


## "Wat! Get behind them!" "Going round!" and round he goes: whoever is already furthest round.
func _call_flank(team: Array) -> void:
	var p := enemy.target
	var best: Enemy = null
	var best_angle := -1.0
	for e: Enemy in team:
		var from := e.global_position - p.global_position
		from.y = 0.0
		var angle: float = p.model.forward().angle_to(from)
		if angle > best_angle:
			best_angle = angle
			best = e
	var took := enemy.voice.say("flank", best)
	if took <= 0.0:
		return
	best.mind.later(minf(took, 1.0), func() -> void:
		best.mind._flank_until = now() + FLANK_TIME
		best._cooldown = maxf(best._cooldown, 1.4)
		best.mind._answer(best, "going_round", 0.1))


func _answer(who: Enemy, topic: String, wait: float) -> void:
	# (forced: an answer overlaps the end of the shout it answers, as it does in life)
	who.mind.later(wait, func() -> void: who.voice.say(topic, null, true))


## Everybody goes in (their blows still take turns: EnemyTactics.STRIKE_GAP).
func _rush(team: Array, wait: float) -> void:
	for e: Enemy in team + [enemy]:
		e.mind.later(wait + randf() * 0.25, func() -> void:
			if e.state == Enemy.State.CHASE:
				e.mind._hold_until = 0.0
				e.tactics.press())


## It saw you drink (or your guard break) and is going for it: the others who hear go too.
func calls_opening(drinking: bool) -> void:
	if not enabled or not drinking or enemy.voice.say("drinking") <= 0.0:
		return
	for e in friends(10.0, true):
		if e.target == enemy.target:
			e.mind.later(0.35 + randf() * 0.3, func() -> void:
				if e.state == Enemy.State.CHASE and randf() < 0.7:
					e.tactics.press())


# --- Hurt, and friends in trouble ------------------------------------------------------------------

## A blow landed on it (and it lived).
func was_hurt() -> void:
	if not enabled:
		return
	_drop_calm()
	if enemy.voice.is_speaking() and enemy.voice._loud == EnemyVoice.Loud.TALK:
		enemy.voice.hush()
	if _begging:
		_begging = false
		_begged = true
		enemy.voice.say("help", null, true)
		return
	if enemy.health > enemy.max_health * HURT_AT or _cried or enemy.state == Enemy.State.FLEE:
		return
	_cried = true
	if can_break:
		nerve -= BADLY_HURT
	var took := enemy.voice.say("hurt", null, true)
	for e in friends(10.0, true):
		if e.state == Enemy.State.CHASE and e.data.keep_distance <= 0.0 and e.mind._behind == null and e.health > e.max_health * HURT_AT:
			var hurt := enemy
			_behind = e
			_behind_until = now() + COVER_TIME
			enemy._retreat_used = true
			e.mind._protects = hurt
			e.mind._protect_until = now() + COVER_TIME
			e.mind._hold_until = 0.0
			e.mind.later(took * 0.7, func() -> void:
				if is_instance_valid(hurt):
					e.voice.say("cover", hurt, true))
			return


## Knocked off balance, wide open: a friend shouts and goes for you.
func was_opened_up() -> void:
	if not enabled:
		return
	for e in friends(8.0, true):
		if e.state == Enemy.State.CHASE:
			if e.voice.say("protect") > 0.0:
				e.mind.later(0.5, func() -> void:
					if e.state == Enemy.State.CHASE:
						e.tactics.press())
			return


## Its own blow just landed, was blocked, or missed you: it says so at times, and a friend eggs it on.
func swung(result: HitInfo.Result) -> void:
	if not enabled or not enemy.is_fighting():
		return
	var took := 0.0
	match result:
		HitInfo.Result.HIT:
			if randf() < 0.55:
				took = enemy.voice.say("landed")
			if randf() < 0.6:
				_egg_on(took + 0.2)
		HitInfo.Result.BLOCKED:
			if randf() < 0.35:
				enemy.voice.say("blocked")
		HitInfo.Result.DODGED:
			if randf() < 0.45:
				enemy.voice.say("missed")


func _egg_on(wait: float) -> void:
	for e in friends(10.0, true):
		if e.target == enemy.target and e.state == Enemy.State.CHASE:
			e.mind.later(wait, func() -> void:
				if e.is_fighting():
					e.voice.say("egg_on"))
			return


## Shoved into by a friend somebody just hit.
func was_bumped() -> void:
	if enabled and randf() < 0.45:
		enemy.voice.say("watch_it")


## It just died. Whoever saw it says so; the rest find the body later.
static func died(fallen: Enemy) -> void:
	if fallen.mind == null or not fallen.mind.enabled:
		return
	fallen.mind._later.clear()
	fallen.mind._end_talk()
	fallen.voice.hush()
	var saw: Array[Enemy] = []
	for e in fallen.mind.friends(18.0):
		if e.is_fighting() and e.post._clear_between(fallen):
			saw.append(e)
	if saw.is_empty():
		return
	fallen.set_meta(&"found", true)
	for i in saw.size():
		saw[i].mind._saw_friend_die(fallen, i == 0)
	for e in saw:
		var left := e.mind.friends(NEAR, true).filter(func(o: Enemy) -> bool: return o.state != Enemy.State.FLEE)
		if left.is_empty() and not e.mind._alone_counted:
			e.mind._alone_counted = true
			e.mind.nerve -= ALL_ALONE


func _saw_friend_die(fallen: Enemy, first: bool) -> void:
	if can_break:
		nerve -= LOST_LEADER if (fallen.data.named or fallen.data.caller) else LOST_FRIEND
	if _protects == fallen:
		_protects = null
	if not first:
		return
	var took := enemy.voice.say("death", fallen, true)
	# Grief turns one way or the other: into you, or away.
	later(took + 0.3, func() -> void:
		if nerve > BREAK_AT or not can_break:
			if enemy.voice.say("rage") > 0.0 and enemy.state == Enemy.State.CHASE:
				enemy.tactics.press()
		else:
			enemy.voice.say("fear"))


# --- Nerve gone: running, fetching help, begging ------------------------------------------------------

func _wants_to_run() -> bool:
	if not can_break or nerve > BREAK_AT or enemy._taunt_time > 0.0 or enemy.state != Enemy.State.CHASE \
			or enemy.is_in_group(&"raiders"):  # (a raid ends when its raiders are dead: none slip away)
		return false
	if randf() < STANDS_ANYWAY:
		can_break = false  # this one fights it out
		nerve = 1.0
		enemy.voice.say("last")
		return false
	run_away(enemy.target)
	return true


## Turns and runs: to the nearest friends who don't know yet, or just away.
func run_away(from: Player) -> void:
	_run_from = from
	_helper = null
	_begging = false
	_caught = 0.0
	_behind = null
	_protects = null
	enemy.fight._hesitate = -1.0
	for e in friends(HELP_RANGE):
		if e.global_position.distance_to(enemy.global_position) > 9.0 and e.mind.can_rouse() \
				and absf(e.global_position.y - enemy.global_position.y) < 8.0 \
				and _is_away(e.global_position):
			_helper = e
			break
	_run_to = _helper.global_position if _helper else _away_point()
	enemy.target = null
	enemy._set_state(Enemy.State.FLEE)
	enemy.voice.say("help" if _helper else "fear", null, true)
	for e in friends(NEAR, true):
		if e.mind.can_break:
			e.mind.nerve -= FRIEND_RAN


## Not straight through you.
func _is_away(at: Vector3) -> bool:
	if _run_from == null:
		return true
	var mine := at - enemy.global_position
	var yours := _run_from.global_position - enemy.global_position
	mine.y = 0.0
	yours.y = 0.0
	return mine.angle_to(yours) > deg_to_rad(55.0)


func _away_point() -> Vector3:
	var away := enemy.global_position - _run_from.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else -enemy.model.forward()
	for deg: float in [0.0, 35.0, -35.0, 70.0, -70.0, 110.0, -110.0]:
		var dir := away.rotated(Vector3.UP, deg_to_rad(deg))
		if enemy._way_clear(dir, 6.0) and enemy._ground_ahead(dir, 2.0):
			return enemy.global_position + dir * 22.0
	return enemy.global_position + away * 22.0


## Host: State.FLEE, every frame.
func flee(delta: float) -> void:
	var p := _run_from
	if p == null or not is_instance_valid(p) or p.is_out_of_fight():
		_go_home()
		return
	var from_you := p.global_position - enemy.global_position
	from_you.y = 0.0
	var gap := from_you.length()
	if _begging:
		_beg(delta, p, from_you, gap)
		return
	if _helper and (not is_instance_valid(_helper) or not (_helper.mind.can_rouse() or _helper.state == Enemy.State.SEARCH)):
		_helper = null
		_run_to = _away_point()
	var to := (_helper.global_position if _helper else _run_to) - enemy.global_position
	to.y = 0.0
	if _helper and to.length() < 5.0:
		_fetch_help(p)
		return
	if not _helper and (to.length() < 1.5 or enemy._state_time > FLEE_TIME or gap > 24.0):
		_go_home()
		return
	if enemy._state_time > FLEE_TIME * 1.6:
		_go_home()
		return
	# You're right on it: it can't get away.
	_caught = _caught + delta if gap < CAUGHT else maxf(0.0, _caught - delta)
	if _caught > 0.7 and not _begged:
		_begging = true
		_beg_left = BEG_TIME
		enemy.voice.say("beg", null, true)
		enemy.model.play(&"Crouch_Idle", 0.3)
		return
	var speed := enemy.data.run_speed * FLEE_SPEED
	var heading := enemy._steer_round(to.normalized(), to, speed, delta)
	if not enemy._ground_ahead(heading, 1.2):
		_helper = null
		_run_to = _away_point()  # an edge: another way
		enemy._move(Vector3.ZERO, delta)
		return
	enemy.model.turn_toward(heading, deg_to_rad(enemy.data.turn_speed) * 1.4 * delta)
	enemy._move(heading * speed, delta)
	enemy.model.update_locomotion(Vector3(enemy.velocity.x, 0, enemy.velocity.z).length(), false, false)
	if fmod(enemy._state_time, 3.5) < delta and enemy._state_time > 1.0:
		enemy.voice.say("help")


## Down on its haunches, weapon low. Leave it and it runs; stand over it too long and it may go for you.
func _beg(delta: float, p: Player, to: Vector3, gap: float) -> void:
	_beg_left -= delta
	enemy._move(Vector3.ZERO, delta)
	enemy.model.turn_toward(to, 4.0 * delta)
	enemy.model.play(&"Crouch_Idle", 0.3)
	if gap > 6.0:
		_begging = false
		_begged = true
		_run_to = _away_point()
		enemy._state_time = 0.0
	elif _beg_left <= 0.0:
		_begging = false
		_begged = true
		if randf() < 0.5:
			can_break = false
			nerve = 1.0
			enemy.voice.say("broke_free", null, true)
			enemy._aggro(p, false)
		else:
			_run_to = _away_point()
			enemy._state_time = 0.0


func is_begging() -> bool:
	return _begging


## Reached friends: out of breath, tells them, and leads them back.
func _fetch_help(p: Player) -> void:
	enemy.voice.say("help", null, true)
	var at := p.global_position
	nerve = 0.7
	_begged = false
	_brings = true
	var i := 1
	for e in friends(12.0):
		if not e.mind.can_rouse():
			continue
		var n := i
		i += 1
		var delay := e.post.get_up_time() + randf_range(0.6, 1.2)
		e.post.get_up()
		e.mind.later(delay, func() -> void:
			if e.mind.is_calm():
				if n == 1:
					e.voice.say("answer_spot")
				e.mind._edge_left = 60.0
				e.mind.start_search(at, n, false))
	start_search(at, 0, false)


func _go_home() -> void:
	_run_from = null
	nerve = 0.5
	enemy._set_state(Enemy.State.RETURN)


# --- Searching ------------------------------------------------------------------------------------------

## Lost you, or found a body: walks to `at`, then to a couple of places round it, looking about.
## `number`: which of the searchers this is, so they spread out.
func start_search(at: Vector3, number: int, lost := true) -> void:
	_drop_calm()
	_points.clear()
	var home := enemy._spawn.origin
	var reach := enemy.data.leash_range * 0.85
	var turn := number * 2.4
	if number == 0:
		_points.append(at)
	for k in 2:
		_points.append(at + Vector3(cos(turn + k * 1.3), 0.0, sin(turn + k * 1.3)) * (4.5 + 2.5 * k))
	for i in _points.size():
		var off := _points[i] - home
		off.y = 0.0
		if off.length() > reach:
			_points[i] = home + off.normalized() * reach
	_look_left = 0.0
	enemy.target = null
	# It doesn't know where you are any more: it has to see or hear you afresh.
	enemy._awareness.clear()
	enemy._quiet.clear()
	enemy._set_state(Enemy.State.SEARCH)
	if not lost:
		return
	var took := enemy.voice.say("lost")
	if took <= 0.0:
		return
	var others := friends(NEAR).filter(func(e: Enemy) -> bool: return e.is_fighting() or e.state == Enemy.State.SEARCH)
	if not others.is_empty():
		_answer(others[0], "search", took + 0.4)


## Which searcher it is among friends already looking (0 = the first).
func search_number() -> int:
	return friends(20.0).filter(func(e: Enemy) -> bool: return e.state == Enemy.State.SEARCH).size()


## Host: State.SEARCH, every frame.
func search(delta: float) -> void:
	var seen := enemy._sense(delta)
	if seen:
		enemy._alert_word("!", Color(0.9, 0.18, 0.12))
		saw_player(seen)
		enemy._aggro(seen)
		return
	if _points.is_empty() or enemy._state_time > SEARCH_TIME:
		_stop_search()
		return
	var to := _points[0] - enemy.global_position
	to.y = 0.0
	if _look_left > 0.0:
		_look_left -= delta
		enemy._move(Vector3.ZERO, delta)
		enemy.model.play(enemy.model.idle_anim, 0.25)
		enemy.model.turn_toward(_look_dir.rotated(Vector3.UP, sin(_look_left * 3.0) * 1.2), 3.5 * delta)
		if _look_left <= 0.0:
			_points.remove_at(0)
		return
	if to.length() < 1.0 or enemy._blocked >= Enemy.BLOCKED_TIME * 0.9 and to.length() < 4.0:
		_look_left = SEARCH_LOOK * randf_range(0.8, 1.3)
		_look_dir = enemy.model.forward()
		return
	var speed := enemy.data.walk_speed * 1.7
	var heading := enemy._steer_round(to.normalized(), to, speed, delta)
	if not enemy._ground_ahead(heading, 1.0):
		enemy._move(Vector3.ZERO, delta)
		_points.remove_at(0)  # an edge: looks somewhere else
		return
	enemy.model.turn_toward(heading, deg_to_rad(enemy.data.turn_speed) * 0.6 * delta)
	enemy._move(heading * speed, delta)
	enemy.model.update_locomotion(Vector3(enemy.velocity.x, 0, enemy.velocity.z).length(), false, true)


func _stop_search() -> void:
	if friends(20.0).filter(func(e: Enemy) -> bool: return e.state == Enemy.State.SEARCH).is_empty():
		enemy.voice.say("gone")  # the last one looking calls it off
	_edge_left = maxf(_edge_left, 30.0)
	enemy._set_state(Enemy.State.RETURN)


## The player it was fighting went down.
func player_down() -> void:
	if enabled:
		enemy.voice.say("won")
