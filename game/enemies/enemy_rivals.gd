class_name EnemyRivals
extends RefCounted
## Faction fights: White Knights and the Dark Ages (bandits, marauders, the war band)
## hate each other. When one sees the other close by, they fight, and the player can
## stand back and watch. Their blows on each other do only a share of the usual
## damage (RIVAL_DAMAGE), so a fight lasts long enough to see.
##
## Host only, like the rest of the enemy brain. A rival fight runs while the enemy is
## otherwise calm (IDLE): it reuses the normal attacks (State.ATTACK), and the moment a
## player comes close or lands a blow it drops the rival and fights the player as usual.
## Fights only start with a player within WATCH_RANGE, so far-off camps don't wipe each
## other out unseen.

## Blows between rival factions deal this share of their damage and balance damage.
const RIVAL_DAMAGE := 0.11
const RIVAL_STATUS := 0.25
const RIVAL_POISE := 0.35
## Spots a rival this far away (metres), if it can see it.
const SPOT_RANGE := 16.0
## Fights only start with a player this close to the enemy.
const WATCH_RANGE := 70.0
## A player this close pulls it out of the rival fight at once.
const PLAYER_CLOSE := 4.0
## Gives up on a rival that gets this far away.
const GIVE_UP_RANGE := 26.0
## Seconds between looks for a rival while calm.
const SCAN_EVERY := 0.5
## Friends of the same side this close join the fight.
const JOIN_RANGE := 12.0

var enemy: Enemy
var _scan := 0.0
var _strafe := 1.0


func _init(e: Enemy) -> void:
	enemy = e
	_scan = randf() * SCAN_EVERY  # not everyone looks on the same frame


## Which side it fights for: the data's `faction`, else worked out from its id.
## "" = nobody's side (beasts, the Gullet, bosses): never in a faction fight.
static func faction_of(d: EnemyData) -> StringName:
	if d == null:
		return &""
	if d.faction != &"":
		return &"" if d.faction == &"none" else d.faction
	var id := String(d.id)
	if "white_knight" in id or id.begins_with("enemy_wk_") or id.begins_with("enemy_hc_"):
		return &"white_knights"
	if "dark_ages" in id or id.begins_with("enemy_da_") or id.begins_with("enemy_bandit_"):
		return &"dark_ages"
	return &""


static func hostile(a: Enemy, b: Enemy) -> bool:
	if a == null or b == null or a == b:
		return false
	if a.march != null and a.march == b.march:
		return false  # one night raid, whatever side each comes from: they came for the camp
	var fa := faction_of(a.data)
	var fb := faction_of(b.data)
	return fa != &"" and fb != &"" and fa != fb


## Can this enemy take part at all? Melee fighters on the ground only: no bosses, no
## archers or casters that keep their distance, nobody stuck on a wall top.
func can_fight() -> bool:
	return not enemy.data.boss and enemy.data.keep_distance <= 0.0 and not enemy._perched \
			and faction_of(enemy.data) != &""


## Is the rival still worth fighting? It keeps after one that has turned on a player
## (and can finish it: the XP then goes to the players who hurt it).
func rival_ok(r: Enemy) -> bool:
	return r != null and is_instance_valid(r) and r.state != Enemy.State.DEAD


## Calm (IDLE): every SCAN_EVERY seconds, look for a rival to fight.
func scan(delta: float) -> void:
	_scan -= delta
	if _scan > 0.0:
		return
	_scan = SCAN_EVERY
	if not can_fight() or not _player_within(WATCH_RANGE):
		return
	var r := _pick_rival(SPOT_RANGE, true)
	if r:
		start(r, true)


## Begin fighting `r`. `spread`: bring nearby friends of the same side in too.
func start(r: Enemy, spread: bool) -> void:
	if not can_fight() or enemy.target != null:
		return
	var first := enemy.rival == null
	enemy.rival = r
	if first:
		enemy._alert_word("!", Color(0.95, 0.6, 0.15))
		enemy.mind._drop_calm()
		enemy.voice.say("spot")
		if enemy.post:
			enemy.post.get_up()
	# The one it spotted fights back.
	if r.rival == null and r.target == null and r.state in [Enemy.State.IDLE, Enemy.State.SUSPICIOUS, Enemy.State.RETURN, Enemy.State.SEARCH] \
			and r.rivals.can_fight():
		if r.state != Enemy.State.IDLE:
			r._set_state(Enemy.State.IDLE)
		r.rivals.start(enemy, true)
	if not spread:
		return
	for n in enemy.get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null or e == enemy or e.rival != null or e.target != null or e.state != Enemy.State.IDLE:
			continue
		if faction_of(e.data) != faction_of(enemy.data) or not e.rivals.can_fight():
			continue
		if e.global_position.distance_to(enemy.global_position) > JOIN_RANGE:
			continue
		var theirs := e.rivals._pick_rival(SPOT_RANGE + 4.0, false)
		if theirs:
			e.rivals.start(theirs, false)


## Leave the rival fight (it won, the rival ran off, or a player turned up).
func stop() -> void:
	enemy.rival = null
	if enemy.state != Enemy.State.IDLE:
		return
	if enemy.patrol_points.size() < 2 and enemy.global_position.distance_to(enemy._spawn.origin) > 2.5:
		enemy._set_state(Enemy.State.RETURN)  # walks home (and heals on the way)
	elif enemy.post:
		enemy.post.resume()


## IDLE with a rival: close in, circle, swing. Returns false when the fight is over.
func tick(delta: float) -> bool:
	var r := enemy.rival
	if not rival_ok(r):
		# That one is down (or busy with a player): the next one near, if any.
		var next := _pick_rival(SPOT_RANGE, false)
		if next and _player_within(WATCH_RANGE):
			enemy.rival = next
			r = next
		else:
			stop()
			return false
	var to := r.global_position - enemy.global_position
	to.y = 0.0
	var dist := to.length()
	if dist > GIVE_UP_RANGE or enemy.global_position.distance_to(enemy._spawn.origin) > enemy.data.leash_range \
			and enemy.patrol_points.size() < 2:
		stop()
		return false
	enemy.model.turn_toward(to, deg_to_rad(enemy.data.turn_speed) * delta)
	var reach := enemy.data.attack_range
	if dist <= reach and enemy._cooldown <= 0.0 and enemy._facing_error(to) < 30.0:
		enemy._start_attack(dist)
		if enemy.state == Enemy.State.ATTACK:
			return true
	if dist > reach * 0.9:
		var speed := (enemy.data.run_speed if dist > 5.0 else enemy.data.walk_speed * 1.4) * lerpf(1.3, 1.75, enemy._skill())
		enemy._move(to.normalized() * speed, delta)
		enemy.model.update_locomotion(Vector3(enemy.velocity.x, 0, enemy.velocity.z).length(), false, speed < 3.0)
	else:
		# In reach, waiting for its next swing: circle slowly.
		if randf() < delta * 0.5:
			_strafe = -_strafe
		enemy._move(to.normalized().cross(Vector3.UP) * _strafe * enemy.data.walk_speed * 0.4, delta)
		enemy.model.update_locomotion(Vector3(enemy.velocity.x, 0, enemy.velocity.z).length(), false, true)
	return true


## Our swing is in its hit window: strike the rival if the blade reaches it.
func strike(index: int) -> void:
	for n in enemy._attack.find_new_targets(enemy, enemy.model.forward(), &"enemies"):
		var e := n as Enemy
		if e == null or not hostile(enemy, e) or e.state == Enemy.State.DEAD:
			continue
		if e.target != null and e != enemy.rival:
			continue  # fighting a player: only the one it was already fighting gets hit
		var hit := enemy.make_hit(index, false)
		hit.damage *= RIVAL_DAMAGE
		hit.poise_damage *= RIVAL_POISE
		hit.status_amount *= RIVAL_STATUS
		hit.slow = 0.0
		hit.trace(enemy.model, hit.attack, enemy._attack.t, e.model)
		e.receive_hit(hit)
		# Struck by a rival it wasn't fighting: it turns on this one.
		if e.rival == null and e.state == Enemy.State.SEARCH:
			e._set_state(Enemy.State.IDLE)
		if e.state != Enemy.State.DEAD and e.rival == null and e.state == Enemy.State.IDLE:
			e.rivals.start(enemy, true)


## A player came close: drop the rival and take on the player.
func player_close() -> Player:
	var best: Player
	var best_d := PLAYER_CLOSE
	for n in enemy.get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p == null or p.is_out_of_fight() or (p.is_hidden() and not enemy.data.boss):
			continue
		var d := p.global_position.distance_to(enemy.global_position)
		if d <= best_d:
			best = p
			best_d = d
	return best


## The nearest hostile enemy within `within` metres that it can see, preferring ones fewer
## friends are already on (so a group spreads over the other group).
func _pick_rival(within: float, need_sight: bool) -> Enemy:
	var best: Enemy
	var best_score := INF
	for n in enemy.get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null or not hostile(enemy, e) or e.state == Enemy.State.DEAD or e.target != null:
			continue
		if e._perched or absf(e.global_position.y - enemy.global_position.y) > 3.0:
			continue
		var d := e.global_position.distance_to(enemy.global_position)
		if d > within:
			continue
		var score := d + 4.0 * _on(e)
		if score >= best_score:
			continue
		if need_sight and not enemy._can_see_cached(e):
			continue
		best = e
		best_score = score
	return best


## How many of its own side are already fighting `e`.
func _on(e: Enemy) -> int:
	var count := 0
	for n in enemy.get_tree().get_nodes_in_group(&"enemies"):
		var o := n as Enemy
		if o and o != enemy and o.rival == e:
			count += 1
	return count


func _player_within(d: float) -> bool:
	for n in enemy.get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p and not p.is_out_of_fight() and p.global_position.distance_to(enemy.global_position) <= d:
			return true
	return false
