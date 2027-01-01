class_name Enemy
extends CharacterBody3D
## A melee enemy. Its numbers and attacks come from an EnemyData file.
##
## Behavior, one state at a time:
##   IDLE     standing guard, watching for players
##   CHASE    closing in, circling while waiting to attack
##   ATTACK   a telegraphed attack (white glint = parryable, red glow = unblockable)
##   STAGGER  knocked off balance (poise broken)
##   PARRIED  reeling from a parry: open to a riposte
##   RIPOSTED knocked down by a riposte
##   RETURN   walking home after you ran too far away
##   DEAD     dead until someone rests at a shrine
##   CALL     blowing a horn / howling for help (callers only)
##   GUARD    guard raised after taking a few hits in a row; strikes back out of it
##   SUSPICIOUS  half-noticed you (awareness 0.5 to 1): stops, looks, may walk over
##   SEARCH   lost you, or found a friend dead: looks round with its friends (EnemyMind)
##   FLEE     nerve gone: runs for help, or begs (EnemyMind)
##
## Awareness (STEALTH_PLAN.md): while calm, each player has a 0..1 meter that fills
## while the enemy sees or hears them and drains when it can't. Half way it turns
## suspicious ("?"); full, it notices them ("!") exactly as it always did.
##
## Balance (poise): every hit and every deflect you land drains it, and it only
## refills gradually after a pause (slower when the enemy is hurt). When it runs
## out the enemy is thrown off balance (PARRIED state): open to a critical hit.
## A deflect of the last blow of an attack makes it recoil briefly (STAGGER).
##
## Multiplayer: the host runs every enemy and shares its state. Players report
## their hits to the host; the host sends enemy blows to the player's own game,
## which decides whether it really landed ("favor the dodger").

signal died

enum State { IDLE, CHASE, ATTACK, STAGGER, PARRIED, RIPOSTED, RETURN, DEAD, CALL, GUARD, SUSPICIOUS, SEARCH, FLEE }

const HEALTH_BAR_SHOW_TIME := 6.0
## Group scaling (DESIGN.md 8.4): extra health and poise per extra player.
const HEALTH_PER_EXTRA_PLAYER := 0.6
const POISE_PER_EXTRA_PLAYER := 0.25
## At most this many enemies attack the same player at once; the rest circle.
const MAX_ATTACKERS := 2
## Enemy swings play this much faster than their authored timing (wind-up, hit, recovery, lunge).
## (Now per zone: 1.8 in the Tithelands up to 2.3 in the Sallow Mire. The pause between
## swings, the chase speed and the pursuit during a swing scale the same way; see _skill().)
const SWING_SPEED := 2.1
## Seconds to draw the sword from the hip when it sets off (stage 7).
const DRAW_TIME := 0.5
## A blow that lands while it is winding up a swing does this much more balance damage.
const COUNTER_HIT_BALANCE := 1.5
## Night makes everyone harder to see (set by the day/night cycle).
static var sight_mult := 1.0
## This enemy sees farther or shorter than normal (camp Watchfires level 3
## shorten raiders' sight).
var sight_scale := 1.0

## Awareness meter numbers (STEALTH_PLAN.md section 2).
## Someone this many metres higher or lower stands on another level: not in the way, not touching.
const LEVEL_APART := 3.0
## Seconds to fill the meter from sight: at the edge of its range / at point blank.
const SIGHT_FILL_FAR := 2.5
const SIGHT_FILL_NEAR := 0.2
## Seconds to fill it from a noise, however close.
const HEAR_FILL := 0.6
## Nothing seen or heard for this long, then the meter drains this much per second.
const DRAIN_DELAY := 1.5
const DRAIN_RATE := 0.2
const SUSPICIOUS_AT := 0.5
const GIVE_UP_AT := 0.25
## A visible player this close (in front of it) is noticed at once.
const POINT_BLANK := 1.2
## A suspicious enemy looks this long before it walks over to check.
const LOOK_TIME := 1.0

## Pack tactics (STEALTH_PLAN.md, "Packs, walls and alarms").
## A sight line to one player is re-checked this often (physics frames), so 50+
## enemies in a zone don't each cast a ray every frame.
const LOS_EVERY := 12
## Chasing a player it hasn't seen for this long (and who isn't right beside it),
## it loses track and walks home: break line of sight to get away.
const LOSE_TRACK_TIME := 6.0
const LOSE_TRACK_NEAR := 5.0
## A horn or shout (`caller`) reaches allies within `call_range` that can see the
## caller. A bell (call_range at least BELL_RANGE) is also heard round corners and
## through doors on the same level, within this share of its range.
const BELL_RANGE := 40.0
const BELL_THROUGH := 0.35
const SAME_LEVEL := 3.0
## Walking home longer than this with no player near (stuck on a wall corner):
## it is put back on its post.
const RETURN_STUCK := 20.0
const RETURN_STUCK_CLEAR := 25.0
## Chasing but held up by a table, pillar or wall corner (moving at under this
## share of the speed it wants, for BLOCKED_TIME): it picks a way round, walking
## that way for DETOUR_TIME or until the way to you is clear again.
const BLOCKED_SHARE := 0.35
const BLOCKED_TIME := 0.3
const DETOUR_TIME := 0.9
## No closer to you than its best for this long, while you're out of its reach
## (a safe spot: a ledge, the far side of a table): it gives up and walks home,
## healing as it goes, so damage from somewhere it can't get to doesn't stick.
const UNREACHABLE_TIME := 7.0
const EnemyRoute := preload("res://game/enemies/enemy_route.gd")
const RaidMarch := preload("res://game/world/raid_march.gd")

@export var data: EnemyData
## Optional patrol route (world points). Empty = stand guard.
@export var patrol_points := PackedVector3Array()
## Patrols with friends (set by SpawnDirector): everyone with the same group walks
## the route together, this far to the side of it (meters, + = right of travel).
var patrol_group := &""
var patrol_side := 0.0

var state := State.IDLE
var health := 100.0
var max_health := 100.0
var max_poise := 40.0
var target: Player

## Shared with everyone (see the Sync node in marauder.tscn).
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var net_anim := &""
var net_anim_speed := 1.0
var net_anim_count := 0
var net_state := 0
var net_overlay := ""

var _state_time := 0.0
var _attack := AttackRunner.new()
var _cooldown := 0.0
var _poise := 40.0
var _poise_timer := 0.0
var _hitstop := 0.0
var _spawn: Transform3D
var _strafe_dir := 1.0
var _telegraphed := false
var _bar_timer := 0.0
var _weapon: Node3D
var _party_size := 1
var effects := Effects.new()
## Threat table (host only): player network id -> threat.
var threat := {}
var _taunt_peer := 0
var _taunt_time := 0.0
var _threat_check := 0.0
var _patrol_i := 0
var _called := false
var _shot := false  # this attack already loosed its arrow
var _grip_ready := false   # a Corrupted Grip is charged: the next attack hits harder
var _grip_active := false  # the attack in progress is the charged one
var _fury := false
var _phase := 1
var _fire_dropped := false
var net_phase := 1
var _roaring := false
var _engaged := false
var _adds: Array[Node] = []
## Boss: true while it is fighting (shared so fog gates and bars work for everyone).
var net_engaged := false
## Which of data.looks it wears (-1 = its kind has none, or not told yet). The host picks, so a
## squad isn't copies of one man (pick_look); everyone else is told with the spawn.
var net_look := -1:
	set(v):
		var changed := v != net_look
		net_look = v
		if changed and is_node_ready():
			_wear_look()
			_arm()
var look: EnemyLook
var _base_data: EnemyData  # data as in its file, before a look armed it
## How much balance it has lost (0 = steady, 1 = about to break), shared for the HUD.
var net_balance := 0.0
var _dodge_left := 0.0   # seconds left in a dodge roll (untouchable while > 0)
var _dodge_dir := Vector3.ZERO
var _reflex_wait := 0.0  # pause before it can reflex-block or dodge again
var _skill_cache := -1.0 # how hard this zone makes it fight, 0 (Tithelands) to 1 (Sallow Mire)
var _retreat_left := 0.0 # seconds left breaking off when badly hurt
var _retreat_used := false
var _flanker := false    # goes round to your back instead of taking its place in the ring
var _was_rolling := false # the target was rolling last tick (so we punish the end of it)
var _pressure := 0       # your hits in a row (it raises its guard after a few)
var _pressure_timer := 0.0
var _guard_hits := 0     # blows blocked during this guard
var _chain := 0          # attacks strung together without a pause
var _blocked_streak := 0  # its blows you blocked (not deflected) in a row: it reads a turtle
var _stun_len := 1.0     # how long the current STAGGER lasts
var _glinted := 0        # which follow-up blows of this attack have flashed their warning
var _string_parries := 0  # blows of this attack that were deflected (all of them = Flawless)
## What it does on its post before a fight: calm idles, huddles, sheathed weapons (EnemyPost).
var post: EnemyPost
var fight: EnemyFight  # stance, taunts and hurt look in a fight (enemy_fight.gd)
## Faction fights (enemy_rivals.gd): the enemy of the other side it is fighting, while
## no player has its attention.
var rivals: EnemyRivals
var tactics: EnemyTactics  # fighting together: taking turns, flanking, joining in (enemy_tactics.gd)
var march: RaidMarch  # its night raid's way to the camp (null: not a raider)
var route: EnemyRoute  # the way round a building when one hop to the side isn't enough (enemy_route.gd)
var voice: EnemyVoice  # its name and what it says out loud (enemy_voice.gd)
var mind: EnemyMind    # friends, orders, nerve, searching (enemy_mind.gd)
var _shove := Vector3.ZERO  # still being knocked back by a blow (m/s), fading
var _shoved := Vector3.ZERO # the part of its velocity that is the shove
var _lead_mult := 1.0  # slows the start of this swing so it can be read
var rival: Enemy:
	set(v):
		var was := rival != null
		rival = v
		if was != (v != null) and is_inside_tree() and multiplayer.has_multiplayer_peer() and _is_host():
			_net_rival_armed.rpc(v != null)
var _rival_armed := false  # clients: the host says it is in a rival fight (weapon out)
var _hurt_by := {}  # network ids of players who have damaged it since it last reset
var _last_hitter: Player  # the player whose blow it took last: the kill is theirs (Player.killed_one)
var _rival_blow := false  # the last blow it took came from a rival, not a player
var _alarm_time := -1.0  # noticed a player: seconds left to get ready (< 0 = not alarmed)
var _alarm_horn := true  # when ready, a caller may still blow its horn
## Awareness (host only): player network id -> 0..1, and seconds since it last
## saw or heard that player.
var _awareness := {}
var _quiet := {}
var _last_noticed := Vector3.ZERO  # where it last saw or heard someone
var _los := {}  # player instance id -> [physics frame checked, clear view?] (_can_see_cached)
var _unseen := 0.0  # chasing: seconds since it last saw its target
var _blocked := 0.0  # chasing: seconds held up by something in the way
var _detour := Vector3.ZERO  # the way round it is taking (zero: none)
var _detour_left := 0.0
var _held_up := 0  # times it was held up since it last got closer
var _last_chase_pos := Vector3.ZERO
var _best_reach := INF  # chasing: the closest it has got to its target lately
var _no_progress := 0.0  # ...and seconds since it last got closer than that
var _gave_up_left := 0.0  # gave up reaching you: seconds it won't be lured straight back

## On a tower or wall top (SpawnPoint.perch): never moves, only turns, shoots and fights.
var _perched := false

@onready var model: CharacterModel = $Visual


func _ready() -> void:
	add_to_group(&"hittable")
	add_to_group(&"lock_targets")
	add_to_group(&"enemies")
	add_to_group(&"respawn_on_rest")
	if data.boss:
		add_to_group(&"bosses")
	_spawn = global_transform
	_perched = get_meta(&"perched", false)
	global_basis = Basis.IDENTITY
	model.face_instantly(-_spawn.basis.z)
	model.scale = Vector3.ONE * data.scale
	if model.audio:
		model.audio.voice = &"boss" if data.boss else (&"beast" if "hound" in String(data.id) else &"raider")
	_base_data = data
	if net_look < 0 and not data.looks.is_empty() and _is_host():
		net_look = pick_look(data.looks, global_position, self, get_tree())
	_wear_look()
	_arm()
	_move_like_a_man()
	post = EnemyPost.new(self)
	fight = EnemyFight.new(self)
	rivals = EnemyRivals.new(self)
	tactics = EnemyTactics.new(self)
	route = EnemyRoute.new(self)
	voice = EnemyVoice.new()
	add_child(voice)
	voice.setup(self)
	mind = EnemyMind.new(self)
	if data.keep_distance > 0.0:
		model.stow_places = {"r": "bow", "l": "back"}
	max_health = data.max_health
	max_poise = data.poise
	_reset()
	net_pos = global_position


## Men flow from one movement into the next, swing from the hips up and keep their feet planted, like the player
## (Inertia, KineticChain, FootLock). Looks only: when a blow lands and how long its wind-up is stay as they were.
## Bosses and animals move as before. Every machine does this for itself.
static var lifelike := true

func _move_like_a_man() -> void:
	if not lifelike or data.boss or model._skeleton == null or model._skeleton.find_bone("upperarm_l") < 0:
		return
	model.inertia = true
	model.kinetic_chain = true
	model.foot_lock = true
	for a in data.attacks + data.phase2_attacks:
		model.learn_swing(a)


## Put on the clothes of its look, and take that look's weapon and shield into its data.
func _wear_look() -> void:
	if net_look < 0 or net_look >= _base_data.looks.size():
		return
	look = _base_data.looks[net_look]
	data = look.arm(_base_data)
	model.wear_outfit(look.outfit)
	if data.offhand_scene == null and "2h" in data.weapon_scene.resource_path.get_file():
		model.stow_places = {"r": "back_sword", "l": "back"}   # too long for the hip


## Weapon and shield into its hands.
func _arm() -> void:
	model.clear_hands()
	_weapon = null
	model.hold_for(data.weapon_scene, data.offhand_scene != null)
	if data.weapon_scene:
		_weapon = data.weapon_scene.instantiate()
		model.attach_to_hand(_weapon, "r")
	if data.offhand_scene:
		model.attach_to_hand(data.offhand_scene.instantiate(), "l")
	if data.weapon_scene:
		model.guard_style = _guard_style()
	if fight:
		fight.has_shield = data.offhand_scene != null


## What it is dressed in, to compare with others (pick_look).
func outfit_key() -> String:
	if look:
		return look.outfit.resource_path
	return model.outfit_path()


## What it carries and can drop (null: no loot file, the old loot table is used).
func loot() -> EnemyLoot:
	var carried := ItemDB.enemy_loot(data.id)
	return look.loot(carried) if look and carried else carried


func _is_host() -> bool:
	return multiplayer.is_server()


## How hard this zone makes enemies fight, 0 to 1: the Tithelands are the gentle start,
## Highcrown is harder, the Sallow Mire and Blackthorn Vale (zone 4) hardest. Scales chase speed, swing speed, pause
## between swings, reflex block and dodge odds, and how often it flanks. Worked out once
## from where it spawned (dungeons and anywhere unknown sit in the middle).
func _skill() -> float:
	if _skill_cache >= 0.0:
		return _skill_cache
	var zone := ZoneTerrain.at(get_tree(), _spawn.origin)
	var id := String(zone.zone_id) if zone else ""
	match id:
		"tithelands":
			_skill_cache = 0.0
		"highcrown":
			_skill_cache = 0.55
		"sallow_mire", "witch_hunter":
			_skill_cache = 1.0
		_:
			_skill_cache = 0.45
	return _skill_cache


## How its raised guard looks: with a shield, behind the shield ("", the animation as
## it is); without one, behind the weapon (see game/characters/weapon_guard.gd). Read
## from the model files' names. A torch in the off hand is no shield, and takes the
## hand a two-handed hold would need.
func _guard_style() -> StringName:
	var off := data.offhand_scene.resource_path.get_file().to_lower() if data.offhand_scene else ""
	if "shield" in off:
		return &""
	var held := data.weapon_scene.resource_path.get_file().to_lower()
	if "dagger" in held:
		return &"dagger"
	if off == "":
		if "staff" in held or "spear" in held:
			return &"staff"
		if "2h" in held or "greatsword" in held or "headsman_axe" in held:
			return &"two_hand"
	return &"one_hand"


## The attacks in use right now (bosses change them in phase 2). A friend's game goes by the
## phase the host told it: _phase itself is only kept on the host.
func _attacks() -> Array[AttackData]:
	var phase := _phase if _is_host() else net_phase
	return data.phase2_attacks if phase == 2 and not data.phase2_attacks.is_empty() else data.attacks


func _reset() -> void:
	health = max_health
	_poise = max_poise
	_cooldown = 0.5
	_dodge_left = 0.0
	_reflex_wait = 0.0
	_retreat_left = 0.0
	_retreat_used = false
	_flanker = false
	target = null
	rival = null
	_hurt_by.clear()
	_last_hitter = null
	_rival_blow = false
	effects.clear_all()
	threat.clear()
	_taunt_time = 0.0
	_called = false
	_fury = false
	_grip_ready = false
	_grip_active = false
	_pressure = 0
	_chain = 0
	_phase = 1
	net_engaged = false
	_set_engaged(false)
	_free_adds()
	_patrol_i = 0
	_alarm_time = -1.0
	_awareness.clear()
	_quiet.clear()
	_los.clear()
	_unseen = 0.0
	if tactics:
		tactics.reset()
	if mind:
		mind.reset()
	_shove = Vector3.ZERO
	collision_layer = 4
	_last_blow = {}
	_set_state(State.IDLE)
	CombatFx.make_whole(model)
	model.set_overlay("")
	model.play(model.idle_anim, 0.2)
	if post:
		post.resume()


# --- Used by players, the HUD and shrines --------------------------------------

func get_lock_point() -> Vector3:
	return global_position + Vector3.UP * data.lock_height * data.scale


func can_be_locked() -> bool:
	return state != State.DEAD


func hit_radius() -> float:
	return 0.4 * data.scale


func can_be_riposted() -> bool:
	return state == State.PARRIED


func health_ratio() -> float:
	return health / max_health


## Has it not noticed you yet? Idle or suspicious (also while it is getting ready,
## which is still IDLE). A blow now is a sneak attack. Bosses are never unaware.
func is_unaware() -> bool:
	return (state == State.IDLE or state == State.SUSPICIOUS) and not data.boss


## Named rares only take a smaller sneak attack bonus.
func is_named() -> bool:
	return data.named


## Is `origin` behind it (more than `angle` degrees off the way it faces)?
func is_flanked_by(origin: Vector3, angle: float) -> bool:
	var from := origin - global_position
	from.y = 0.0
	if from.length() < 0.01:
		return false
	return rad_to_deg(model.forward().angle_to(from)) > angle


## Host: how much it has noticed this player (0 to 1), for the HUD eye.
func awareness_of(p: Player) -> float:
	return _awareness.get(p.get_multiplayer_authority(), 0.0)


## Balance lost, 0 (steady) to 1 (about to break). Shown under the health bar.
func balance_ratio() -> float:
	if not _is_host():
		return net_balance
	if state == State.PARRIED or state == State.RIPOSTED:
		return 1.0
	return clampf(1.0 - _poise / maxf(max_poise, 0.001), 0.0, 1.0)


## Is it guarding against a blow from `origin` right now?
func is_guarding_against(origin: Vector3) -> bool:
	if state != State.GUARD:
		return false
	var from := origin - global_position
	from.y = 0.0
	return rad_to_deg(model.forward().angle_to(from)) < 75.0


## Show the health bar above its head? (When hurt recently.)
func wants_health_bar() -> bool:
	return state != State.DEAD and (_bar_timer > 0.0 or health < max_health)


func bar_point() -> Vector3:
	return global_position + Vector3.UP * data.bar_height * data.scale


func display_name() -> String:
	return data.display_name


func armor() -> float:
	return data.armor


func is_bleeding() -> bool:
	return effects.buildup[Effects.Status.BLEED] > 0.0


# --- Threat and taunts ------------------------------------------------------------

## Force this enemy to fight `peer`'s player for a while (Challenge, Rallying Bellow).
func taunt(peer: int, duration: float) -> void:
	if _is_host():
		_taunt(peer, duration)
	else:
		_net_taunt.rpc_id(1, peer, duration)


@rpc("any_peer", "call_remote", "reliable")
func _net_taunt(peer: int, duration: float) -> void:
	if _is_host():
		_taunt(peer, duration)


func _taunt(peer: int, duration: float) -> void:
	if state == State.DEAD:
		return
	var top := 0.0
	for v in threat.values():
		top = maxf(top, v)
	threat[peer] = top + 50.0
	_taunt_peer = peer
	_taunt_time = duration
	var p := _player_of_peer(peer)
	if p:
		target = p
		mind._begging = false
		if state in [State.IDLE, State.RETURN, State.SUSPICIOUS, State.SEARCH, State.FLEE]:
			_set_state(State.CHASE)


## A timed buff or curse on this enemy (Hex). The host keeps it.
func apply_effect(id: StringName, duration: float, values: Dictionary) -> void:
	if _is_host():
		effects.add_mod(id, duration, values)
	else:
		_net_effect.rpc_id(1, id, duration, values)


@rpc("any_peer", "call_remote", "reliable")
func _net_effect(id: StringName, duration: float, values: Dictionary) -> void:
	if _is_host() and state != State.DEAD:
		effects.add_mod(id, duration, values)


## Multiply one player's threat (Flare halves it, Feint drops it).
func scale_threat(peer: int, mult: float) -> void:
	if _is_host():
		threat[peer] = threat.get(peer, 0.0) * mult
	else:
		_net_scale_threat.rpc_id(1, peer, mult)


@rpc("any_peer", "call_remote", "reliable")
func _net_scale_threat(peer: int, mult: float) -> void:
	if _is_host():
		threat[peer] = threat.get(peer, 0.0) * mult


## Host: healing someone this enemy is fighting makes it a little angry at the healer.
func on_ally_healed(healed_peer: int, healer_peer: int, amount: float) -> void:
	if target and is_fighting() and target.get_multiplayer_authority() == healed_peer:
		threat[healer_peer] = threat.get(healer_peer, 0.0) + amount * 0.5


func add_threat(peer: int, amount: float) -> void:
	threat[peer] = threat.get(peer, 0.0) + amount


## Normal enemies switch to whoever has the most threat once they pass the
## current target by 10%. A taunt overrides this while it lasts.
func _update_target(delta: float) -> void:
	_taunt_time -= delta
	if _taunt_time > 0.0:
		var forced := _player_of_peer(_taunt_peer)
		if forced and not forced.is_out_of_fight():
			target = forced
			return
	_threat_check -= delta
	if _threat_check > 0.0:
		return
	# Bosses only switch at the start of an attack (see _boss_retarget).
	if data.boss and target and not target.is_out_of_fight():
		return
	_threat_check = 0.5
	var best: Player
	var best_threat := 0.0
	for n in get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p == null or p.is_out_of_fight() or (p.is_hidden() and not data.boss):
			continue
		var t: float = threat.get(p.get_multiplayer_authority(), 0.0)
		if t > best_threat:
			best_threat = t
			best = p
	if best == null or best == target:
		return
	var current: float = threat.get(target.get_multiplayer_authority(), 0.0) if target else 0.0
	if target == null or target.is_out_of_fight() or best_threat > current * 1.1:
		target = best


## Is it fighting someone right now? (Resting is blocked near angry enemies.)
func is_fighting() -> bool:
	return target != null and state in [State.CHASE, State.ATTACK, State.STAGGER, State.PARRIED, State.RIPOSTED, State.GUARD]


## Tougher with more players (host only; health keeps the same percentage).
func set_party_size(count: int) -> void:
	if data.boss and _engaged:
		return  # the arena's head count was taken when the fight began
	_party_size = count
	var ratio := health / max_health
	var per := data.boss_health_per_player if data.boss else HEALTH_PER_EXTRA_PLAYER
	max_health = data.max_health * (1.0 + per * (count - 1))
	max_poise = data.poise * (1.0 + POISE_PER_EXTRA_PLAYER * (count - 1))
	health = max_health * ratio


## A player is starting a riposte on us: hold still for it.
func begin_riposte(attacker: Node3D) -> void:
	if _is_host():
		_start_riposted(attacker.global_position)
	else:
		_net_begin_riposte.rpc_id(1, attacker.global_position)


@rpc("any_peer", "call_remote", "reliable")
func _net_begin_riposte(attacker_pos: Vector3) -> void:
	if _is_host():
		_start_riposted(attacker_pos)


func _start_riposted(attacker_pos: Vector3) -> void:
	_set_state(State.RIPOSTED)
	model.set_overlay("")
	model.face_instantly(attacker_pos - global_position)
	model.play(CharacterModel.ANIM_STAGGER, 0.1, 0.5, true)


## Someone rested at a shrine: come back to life at the starting spot (host only).
func reset_from_rest() -> void:
	if not _is_host():
		return
	global_position = _spawn.origin
	velocity = Vector3.ZERO
	model.face_instantly(-_spawn.basis.z)
	reset_physics_interpolation()
	_reset()


## A player's weapon reached us. On the host this is applied for real; on a
## friend's machine we show the hit straight away and ask the host to apply it.
func receive_hit(hit: HitInfo) -> HitInfo.Result:
	if state == State.DEAD:
		return HitInfo.Result.IGNORED
	if _is_host():
		_show_hit(hit)
		_net_hit_fx.rpc(_hit_look(hit), multiplayer.get_unique_id())
		return _apply_hit(hit)
	_show_hit(hit)
	_hitstop = maxf(_hitstop, hit.hit_stop)
	_net_hit.rpc_id(1, hit.to_dict())
	return HitInfo.Result.KILLED if health - hit.damage <= 0.0 else HitInfo.Result.HIT


@rpc("any_peer", "call_remote", "reliable")
func _net_hit(hit_data: Dictionary) -> void:
	if not _is_host() or state == State.DEAD:
		return
	var sender := multiplayer.get_remote_sender_id()
	var hit := HitInfo.from_dict(hit_data)
	hit.attacker = _player_of_peer(sender)
	# Show it on the host's screen and everyone else's (the attacker already saw it).
	_show_hit(hit)
	_net_hit_fx.rpc(_hit_look(hit), sender)
	_apply_hit(hit)


@rpc("authority", "call_remote", "unreliable")
func _net_hit_fx(look_: Dictionary, skip_peer: int) -> void:
	if multiplayer.get_unique_id() != skip_peer:
		_show_hit(HitInfo.from_dict(look_))


## The part of a hit other screens need to draw it.
func _hit_look(hit: HitInfo) -> Dictionary:
	return {"d": hit.damage, "c": hit.is_crit, "o": hit.origin, "pt": hit.point, "dr": hit.dir, "bl": hit.blade, "ed": hit.edge, "pa": hit.part, "wa": hit.wait, "hs": hit.hit_stop, "tg": hit.through_guard}


func _show_hit(hit: HitInfo) -> void:
	_last_blow = _hit_look(hit)
	_last_blow["at"] = Time.get_ticks_msec()
	var damage := hit.damage
	var is_crit := hit.is_crit
	var origin := hit.origin
	var chest := global_position + Vector3.UP * 1.3 * data.scale
	var away := global_position - origin
	away.y = 0.0
	if is_guarding_against(origin) and not hit.through_guard:
		# Steel on steel: the blow is caught on its guard.
		CombatFx.sparks(chest + model.forward() * 0.45, -away)
		CombatFx.word(chest + Vector3.UP * 0.7, "Guarded")
		_bar_timer = HEALTH_BAR_SHOW_TIME
		model.react(away, _react_strength(damage, is_crit), &"block")
		return
	if damage > 0.0:  # a shout or a whiff of poison draws no blood
		CombatFx.wound(model, hit, chest, away, not data.dry_bones)
	_bar_timer = HEALTH_BAR_SHOW_TIME
	model.react(away, _react_strength(damage, is_crit), &"flesh")


## How hard a blow rocks its body (the same springs as the player's, combat_body.gd).
## Runs on every machine from _show_hit, so nothing extra is synced. Big ones and
## bosses barely budge.
func _react_strength(damage: float, is_crit: bool) -> float:
	var s := clampf(damage / 18.0, 0.45, 1.8) * (1.3 if is_crit else 1.0)
	s /= maxf(data.scale, 0.5) / 1.12  # the usual bandit size is 1.12
	if data.boss:
		s *= 0.45
	return s


## The damage number: the health it REALLY lost (after shield blocks, a raised guard,
## Hex and the like), worked out by the host and shown on every machine. Every hit
## shows one, guarded chips included.
func _show_number(damage: float, is_crit: bool) -> void:
	if damage <= 0.0:
		return
	var chest := global_position + Vector3.UP * 1.3 * data.scale
	CombatFx.damage_number(chest + Vector3.UP * 0.6, damage,
			CombatFx.NumberKind.CRIT if is_crit else CombatFx.NumberKind.NORMAL)


@rpc("authority", "call_remote", "unreliable")
func _net_number(damage: float, is_crit: bool) -> void:
	_show_number(damage, is_crit)


## Host only: take the damage, poise and state changes.
func _apply_hit(hit: HitInfo) -> HitInfo.Result:
	# Mid-roll: untouchable.
	if _dodge_left > 0.0 and not hit.is_riposte:
		return HitInfo.Result.IGNORED
	# Reflex: caught on its feet (not swinging, not staggered), it may block, or rarely roll away.
	if state == State.CHASE and _reflex_wait <= 0.0 and not hit.is_riposte and not hit.through_guard and not data.boss \
			and data.keep_distance <= 0.0 and data.guard_after_hits > 0 and hit.attacker is Player:
		var from := hit.origin - global_position
		from.y = 0.0
		if rad_to_deg(model.forward().angle_to(from)) < 70.0:
			var r := randf()
			var dodge := data.dodge_roll_chance * lerpf(0.4, 2.0, _skill())
			if r < dodge and model.has_anim(CharacterModel.ANIM_ROLL):
				_start_dodge(from)
				return HitInfo.Result.IGNORED
			elif r < dodge + data.reflex_block_chance * lerpf(0.6, 1.5, _skill()):
				_reflex_wait = 2.5
				_start_guard()
				_status_fx("Blocked", 0.0)
				_net_status_fx.rpc("Blocked", 0.0)
	# Shield-bearers block blows from the front when they aren't swinging.
	if data.block_chance > 0.0 and not hit.is_riposte and not hit.through_guard and state in [State.IDLE, State.CHASE, State.RETURN, State.SUSPICIOUS, State.SEARCH]:
		var from := hit.origin - global_position
		from.y = 0.0
		if rad_to_deg(model.forward().angle_to(from)) < 60.0 and randf() < data.block_chance:
			hit.damage *= 0.15
			hit.poise_damage *= 0.5
			_status_fx("Blocked", 0.0)
			_net_status_fx.rpc("Blocked", 0.0)
			CombatFx.sparks(global_position + Vector3.UP * 1.3 + model.forward() * 0.5, from)
			model.play(&"ual2/Sword_Block", 0.05, 1.5, true)
	# Guard raised (after a few hits in a row): blows from the front only chip it,
	# but still wear down its balance. Two blocked blows and it strikes back.
	var guarded := not hit.is_riposte and not hit.through_guard and is_guarding_against(hit.origin)
	if guarded:
		hit.damage *= 0.1
		hit.poise_damage *= 0.75
		_guard_hits += 1
		model.play(&"ual2/Sword_Block", 0.04, 1.6, true)
	# Counter hit: struck while winding up a swing, its balance takes the blow harder.
	if state == State.ATTACK and _attack.attack and not _attack.past(_attack.attack.hit_start):
		hit.poise_damage *= COUNTER_HIT_BALANCE
	var damage := hit.damage * effects.damage_taken_mult()
	# Arcane Surge: extra on a Hexed enemy (Hex only exists here on the host).
	if hit.hexed_bonus > 0.0 and effects.has_mod(&"hex"):
		damage *= 1.0 + hit.hexed_bonus
	if hit.bleeding_mult != 1.0 and is_bleeding():
		damage *= hit.bleeding_mult
	health = maxf(0.0, health - damage)
	_show_number(damage, hit.is_crit)
	_net_number.rpc(damage, hit.is_crit)
	_bar_timer = HEALTH_BAR_SHOW_TIME
	_hitstop = maxf(_hitstop, hit.hit_stop)
	_rival_blow = hit.attacker is Enemy
	if hit.attacker is Player and damage > 0.0:
		_hurt_by[hit.attacker.get_multiplayer_authority()] = true
	if hit.attacker is Player:
		_last_hitter = hit.attacker
		add_threat(hit.attacker.get_multiplayer_authority(), damage * hit.threat_mult)
		_awareness[hit.attacker.get_multiplayer_authority()] = 1.0  # it knows who hit it
		if hit.attacker == target:
			_unseen = 0.0
		if target == null:
			target = hit.attacker
		if state == State.RETURN and health > 0.0 and _turns_back_for(hit.attacker):
			_aggro(hit.attacker)
	if hit.slow > 0.0:
		# A lighter slow doesn't free something that is held fast (Entangle, then a Cold Arrow).
		if not effects.has_mod(&"slow") or float(effects.mods[&"slow"]["move"]) >= 1.0 - hit.slow:
			effects.add_mod(&"slow", hit.slow_time, {"move": 1.0 - hit.slow})
	if health > 0.0:
		_apply_status(hit.status, hit.status_amount)
	if health > 0.0:
		_apply_status(hit.skill_status, hit.skill_status_amount)
	_take_shove(hit, guarded)
	if health <= 0.0:
		_die()
		_take_limb(hit)
		return HitInfo.Result.KILLED
	mind.was_hurt()
	if state == State.RIPOSTED:
		return HitInfo.Result.HIT  # stays down for the rest of the knockdown
	if data.boss:
		_boss_after_hit(hit)
		return HitInfo.Result.HIT
	if state == State.PARRIED:
		return HitInfo.Result.HIT  # already off balance: the opening stays open
	# Knockdown (Shield Bash): stunned and open to a riposte, whatever its balance.
	if hit.knockdown_chance > 0.0 and randf() < hit.knockdown_chance:
		_break_balance("Knocked down!")
		return HitInfo.Result.HIT
	_poise -= hit.poise_damage
	_poise_timer = data.poise_regen_delay
	if _poise <= 0.0:
		_break_balance()
	elif hit.stun > 0.0 and not guarded:
		_recoil(hit.stun)
	elif guarded:
		if _guard_hits >= 2:
			_end_guard(true)
	elif state != State.ATTACK:
		model.play(CharacterModel.ANIM_HIT, 0.05, 1.0, true)
		# A flinch: its next swing comes a moment later. Keep pressing and it raises its guard.
		_cooldown = maxf(_cooldown, 0.35)
		_pressure += 1
		_pressure_timer = 1.2
		if state == State.IDLE or state == State.SUSPICIOUS or state == State.SEARCH:
			if target:
				_aggro(target)  # any blow means a fight, never a slow notice
	return HitInfo.Result.HIT


## Struck while walking home (its back to you, unable to hear): does it turn and fight?
## Not past its leash, and not for someone it just gave up on reaching.
func _turns_back_for(p: Player) -> bool:
	if data.boss or global_position.distance_to(_spawn.origin) > data.leash_range * 0.9 \
			or p.global_position.distance_to(_spawn.origin) > data.leash_range:
		return false
	return _gave_up_left <= 0.0 or p.global_position.distance_to(global_position) <= data.attack_range + 1.5


## Balance gone: thrown off balance, open to a critical hit (riposte).
func _break_balance(label := "Off balance!") -> void:
	_poise = max_poise
	_pressure = 0
	_chain = 0
	_set_state(State.PARRIED)
	mind.was_opened_up()
	model.set_overlay("")
	model.play_fitted(CharacterModel.ANIM_GUARD_BREAK, data.riposte_window, 0.05)
	_status_fx(label, 0.0)
	_net_status_fx.rpc(label, 0.0)
	_broken_fx()
	_net_broken_fx.rpc()


## The moment balance breaks lands hard: a crack, and the screen of anyone close jolts.
func _broken_fx() -> void:
	Audio.sfx(&"break_balance", global_position + Vector3.UP * 1.3 * data.scale)
	for n in get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p and p.is_multiplayer_authority() and p.global_position.distance_to(global_position) <= 10.0:
			p.camera_rig.add_shake(0.5)
			p.freeze(0.12)


@rpc("authority", "call_remote", "unreliable")
func _net_broken_fx() -> void:
	_broken_fx()


func _danger_sound() -> void:
	Audio.sfx(&"warn_danger", global_position + Vector3.UP * 1.3 * data.scale)


## A short knock (deflect recoil, Shield Bash...) that interrupts whatever it was doing.
func _recoil(seconds: float) -> void:
	_stun_len = seconds
	_chain = 0
	_set_state(State.STAGGER)
	model.set_overlay("")
	model.play_fitted(CharacterModel.ANIM_HIT, seconds, 0.04)


## A player shook our balance without a weapon hit (a Step-in through a red attack).
## Works from any machine: friends' games ask the host.
func shake_balance(amount: float, recoil: float) -> void:
	if _is_host():
		_shake_balance(amount, recoil)
	else:
		_net_shake_balance.rpc_id(1, amount, recoil)


@rpc("any_peer", "call_remote", "reliable")
func _net_shake_balance(amount: float, recoil: float) -> void:
	if _is_host():
		_shake_balance(amount, recoil)


func _shake_balance(amount: float, recoil: float) -> void:
	if state in [State.DEAD, State.PARRIED, State.RIPOSTED, State.CALL]:
		return
	_poise -= amount
	_poise_timer = data.poise_regen_delay
	if _poise <= 0.0:
		if data.boss:
			_poise = max_poise
			_stance_break()
		else:
			_break_balance()
	elif recoil > 0.0 and not data.boss:
		_recoil(recoil)


## Does the attack in progress still have a blow to come after the one at `t`?
func _more_blows_to_come() -> bool:
	var a := _attack.attack
	if a == null:
		return false
	var now := _attack.t
	if a.hit_start > now + 0.02:
		return true
	for w in a.extra_hits:
		if w.x > now + 0.02:
			return true
	return false


## Host: status buildup from a hit; bursts when the meter fills.
func _apply_status(status: Effects.Status, amount: float) -> void:
	var triggered := effects.add_buildup(status, amount)
	if triggered == Effects.Status.NONE:
		return
	var burst := 0.0
	var label := ""
	match triggered:
		Effects.Status.BLEED:
			burst = max_health * Effects.BLEED_BURST
			label = "Bleed!"
		Effects.Status.POISON:
			label = "Poisoned!"
		Effects.Status.FROST:
			burst = max_health * Effects.FROST_BURST
			label = "Frostbite!"
	health = maxf(0.0, health - burst)
	_status_fx(label, burst)
	_net_status_fx.rpc(label, burst)


func _status_fx(label: String, burst: float) -> void:
	var head := global_position + Vector3.UP * 2.4 * data.scale
	CombatFx.word(head, label)
	if burst > 0.0:
		CombatFx.damage_number(head + Vector3.UP * 0.3, burst, CombatFx.NumberKind.CRIT)
		CombatFx.blood(global_position + Vector3.UP * 1.3 * data.scale, Vector3.UP, 2.0)


@rpc("authority", "call_remote", "unreliable")
func _net_status_fx(label: String, burst: float) -> void:
	_status_fx(label, burst)


## How far the dark cuts sight here (DayNight halves it at night; not in Blackthorn Vale: these men hunt in the dark).
func night_sight() -> float:
	return 1.0 if DayNight.in_vale(global_position) else sight_mult


## Build the hit for one of our attacks (used by players' machines too). However boosted, it stops
## at HitInfo.MAX_ENEMY_BLOW; only blows between rival enemies (enemy_rivals.gd) ask for the full number.
func make_hit(attack_index: int, against_player := true) -> HitInfo:
	var a: AttackData = _attacks()[clampi(attack_index, 0, _attacks().size() - 1)]
	var hit := HitInfo.new()
	hit.attacker = self
	hit.attack = a
	hit.origin = global_position
	hit.damage = a.base_damage * (1.3 if _fury else 1.0) * effects.product("damage_dealt") \
			* lerpf(1.0, data.night_damage_mult, DayNight.night_at(global_position))
	if _grip_active:
		hit.damage *= data.grip_damage_mult
	if against_player:
		hit.damage = minf(hit.damage, HitInfo.MAX_ENEMY_BLOW)
	hit.status = a.status
	hit.status_amount = a.status_amount
	hit.poise_damage = a.base_poise_damage
	hit.parryable = a.parryable
	hit.slow = a.slow
	hit.slow_time = a.slow_time
	hit.unblockable = a.unblockable
	hit.hit_stop = a.hit_stop
	hit.attacker_level = data.level
	return hit


## Could this attack reach that player from where we are? (`margin` forgives lag.)
func reaches(p: Node3D, attack_index: int, margin: float) -> bool:
	var a: AttackData = _attacks()[clampi(attack_index, 0, _attacks().size() - 1)]
	var to := p.global_position - global_position
	to.y = 0.0
	return to.length() <= a.reach + hit_radius() + margin


## A player's game tells the host what happened when we swung at them.
@rpc("any_peer", "call_remote", "reliable")
func report_hit_result(result: int) -> void:
	if not _is_host():
		return
	_on_hit_result(result as HitInfo.Result)


func _on_hit_result(result: HitInfo.Result) -> void:
	mind.swung(result)
	match result:
		HitInfo.Result.PARRIED:
			if data.boss and state == State.ATTACK:
				_boss_parried()
			elif state == State.ATTACK:
				# Deflected: its balance takes the blow. Break it and it's open to a critical;
				# deflect the last blow of a string and it recoils (your turn to strike).
				_poise -= data.parry_poise_damage
				_poise_timer = data.poise_regen_delay
				_hitstop = maxf(_hitstop, 0.1)
				_string_parries += 1
				# Flawless: every blow of a string deflected, the last one rocks it twice as hard.
				var blows := 1 + _attack.attack.extra_hits.size()
				if blows >= 2 and _string_parries >= blows and not _more_blows_to_come():
					_poise -= data.parry_poise_damage
					_status_fx("Flawless", 0.0)
					_net_status_fx.rpc("Flawless", 0.0)
				if _poise <= 0.0:
					_break_balance()
				elif not _more_blows_to_come():
					_recoil(data.deflect_recoil_time)
		HitInfo.Result.HIT, HitInfo.Result.BLOCKED, HitInfo.Result.KILLED:
			if state == State.ATTACK:
				_hitstop = maxf(_hitstop, _attack.attack.hit_stop)
	# Keep count of blows simply blocked in a row: a turtle gets a red attack.
	if result == HitInfo.Result.BLOCKED:
		_blocked_streak += 1
	elif result != HitInfo.Result.DODGED and result != HitInfo.Result.IGNORED:
		_blocked_streak = 0


# --- Main loop ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _is_host():
		_mirror(delta)
		return
	_bar_timer -= delta
	if _hitstop > 0.0:
		_hitstop -= delta
		model.hold(true)
		_update_sheath()
		_write_net_state()
		return
	model.hold(false)
	_state_time += delta
	_cooldown -= delta
	_reflex_wait -= delta
	_poise_timer -= delta
	# Balance comes back gradually after a pause, slower the more hurt it is.
	if _poise_timer <= 0.0 and _poise < max_poise and state != State.PARRIED:
		var rate := max_poise * data.balance_regen * (0.35 + 0.65 * health / maxf(max_health, 1.0))
		_poise = minf(max_poise, _poise + rate * delta)
	_pressure_timer -= delta
	if _pressure_timer <= 0.0:
		_pressure = 0
	if state != State.DEAD:
		var dot := effects.tick(delta)
		if dot > 0.0:
			health = maxf(0.0, health - max_health * dot)
		var burn := effects.total("burn") * delta  # Pitch Arrow
		if burn > 0.0:
			health = maxf(0.0, health - burn)
		if dot > 0.0 or burn > 0.0:
			_bar_timer = HEALTH_BAR_SHOW_TIME
			if health <= 0.0:
				_die()
	if state in [State.CHASE, State.ATTACK, State.GUARD]:
		_update_target(delta)
		tactics.rally(delta)
	mind.tick(delta)

	match state:
		State.IDLE:
			_state_idle(delta)
		State.CHASE:
			_state_chase(delta)
		State.ATTACK:
			_state_attack(delta)
		State.STAGGER:
			_state_wait(delta, _stun_len)
		State.GUARD:
			_state_guard(delta)
		State.PARRIED:
			_state_wait(delta, data.stance_time if data.boss else data.riposte_window)
		State.RIPOSTED:
			_state_wait(delta, data.riposted_time)
		State.RETURN:
			_state_return(delta)
		State.CALL:
			_state_call(delta)
		State.SUSPICIOUS:
			_state_suspicious(delta)
		State.SEARCH:
			mind.search(delta)
		State.FLEE:
			mind.flee(delta)
		State.DEAD:
			_move(Vector3.ZERO, delta)
	_update_sheath()
	fight.update_stance()
	_write_net_state()


func _write_net_state() -> void:
	var now := target != null and state in [State.CHASE, State.ATTACK, State.STAGGER, State.PARRIED, State.RIPOSTED, State.CALL, State.GUARD]
	if data.boss and now != _engaged:
		_set_engaged(now)
	net_phase = _phase
	net_balance = snappedf(balance_ratio(), 0.02)  # in steps, so the network isn't flooded
	net_pos = global_position
	net_yaw = model.rotation.y
	net_anim = model.current_anim()
	net_anim_speed = model.get_speed()
	net_anim_count = model.play_count
	net_state = state
	net_overlay = model.overlay_kind()


## On a friend's machine: copy what the host says.
func _mirror(delta: float) -> void:
	_bar_timer -= delta
	if global_position.distance_to(net_pos) > 4.0:
		global_position = net_pos
	else:
		global_position = global_position.lerp(net_pos, 1.0 - exp(-18.0 * delta))
	model.rotation.y = lerp_angle(model.rotation.y, net_yaw, 1.0 - exp(-18.0 * delta))
	model.mirror(net_anim, net_anim_speed, net_anim_count)
	var was := state
	state = net_state as State
	if state == State.DEAD and was != State.DEAD:
		_fall()
		_bleed_out()
	elif was == State.DEAD and state != State.DEAD:
		CombatFx.make_whole(model)
	if net_phase == 2 and not _tinted:
		_tinted = true
		model.set_tint(data.phase2_tint)
	collision_layer = 0 if state == State.DEAD else 4
	_update_sheath()
	fight.update_stance()
	if net_overlay != model.overlay_kind():
		if net_overlay == "danger":
			_danger_sound()
		model.set_overlay(net_overlay, StoneGlow.WASH if net_overlay == "grip" else Color(1.0, 0.1, 0.05, 0.35))


func _set_state(s: State) -> void:
	# A fight starting from rest (not coming back out of an attack or guard): decide its role.
	if s == State.CHASE and (state == State.IDLE or state == State.SUSPICIOUS or state == State.CALL):
		_flanker = randf() < _skill() * 0.45
	if s == State.IDLE or s == State.RETURN:
		_flanker = false
		_retreat_used = false
	state = s
	_state_time = 0.0
	_lead_mult = 1.0
	if s == State.RETURN or s == State.IDLE or s == State.ATTACK:
		_reset_reach()  # an attack means it got to you; home means a fresh start


func _state_idle(delta: float) -> void:
	if _alarm_time >= 0.0:
		_get_ready(delta)
		return
	# Fighting a rival of the other side (EnemyRivals): a player close by, or one it
	# has fully noticed, takes over; otherwise the rival fight goes on.
	if rival:
		var near := rivals.player_close()
		if near:
			rivals.stop()
			_aggro(near)
			return
		if rivals.tick(delta):
			return
	# A patrol that waits for a player to come near before it sets off (SpawnPoint).
	if has_meta(&"wait_for_player") and patrol_points.size() >= 2:
		if _player_within(get_meta(&"wait_for_player")):
			remove_meta(&"wait_for_player")
			if _patrol_i == 0:
				_patrol_i = 1  # it stood at the first point: straight off to the next
		else:
			_move(Vector3.ZERO, delta)
			model.play(model.idle_anim, 0.25)
			var p0 := _find_player()
			if p0:
				_notice(p0)
			return
	# Walk the patrol route, or stand guard.
	if mind.calm_tick(delta):
		pass  # walking over to a friend, or seeing to one it found dead (EnemyMind)
	elif patrol_points.size() >= 2 and post.enabled:
		post.patrol(delta)  # side by side, stopping at corners to look around
	elif march:
		march.walk(self, delta)  # a night raid: on to the camp, round what's in the way
	elif patrol_points.size() >= 2:
		var goal := patrol_points[_patrol_i]
		var to := goal - global_position
		to.y = 0.0
		if to.length() < 1.0:
			_patrol_i = (_patrol_i + 1) % patrol_points.size()
		else:
			model.turn_toward(to, deg_to_rad(data.turn_speed) * 0.5 * delta)
			_move(to.normalized() * data.walk_speed, delta)
			model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, true)
	else:
		_move(Vector3.ZERO, delta)
		if post.enabled:
			post.tick(delta)
		else:
			model.play(model.idle_anim, 0.25)
	# Bosses and ambushers spot you the old instant way; everyone else fills a meter.
	if data.boss or data.ambush_range > 0.0:
		var p := _find_player()
		if p:
			_notice(p)
		return
	if _gave_up_left > 0.0:
		# Just gave up on someone it couldn't reach: ignores them unless they come close.
		_gave_up_left -= delta
		var near := _find_player()
		if near == null or near.global_position.distance_to(global_position) > data.attack_range + 1.5:
			return
		_gave_up_left = 0.0
	var seen := _sense(delta)
	if seen:
		_spotted(seen)
	elif _top_awareness() >= SUSPICIOUS_AT:
		_become_suspicious()
	else:
		rivals.scan(delta)


## The meter is full: a red "!", then the usual notice.
func _spotted(p: Player) -> void:
	_alert_word("!", Color(0.9, 0.18, 0.12))
	_notice(p)


## Spotted a player while calm on its post: get ready (a moment to turn and draw)
## and warn its friends. Callers blow the horn straight away; enemies without a
## post fight at once, as before.
func _notice(p: Player) -> void:
	mind.saw_player(p)
	if not post.enabled or data.caller:
		_aggro(p)
		return
	target = p
	_alarm_time = EnemyPost.READY_TIME
	_alarm_horn = true
	post.alert_friends(p)
	_wake_suspicious_friends(p)


## Half-noticed: stop, look toward it and show a grey "?".
func _become_suspicious() -> void:
	_set_state(State.SUSPICIOUS)
	_alert_word("?", Color(0.75, 0.75, 0.72))
	post.get_up()  # off its seat or away from its job first (EnemyPost)
	mind.heard_something()


## A word over its head on every machine ("?" and "!").
func _alert_word(text: String, color: Color) -> void:
	_alert_fx(text, color)
	_net_alert_fx.rpc(text, color)


func _alert_fx(text: String, color: Color) -> void:
	CombatFx.word(global_position + Vector3.UP * 2.4 * data.scale, text, color)


@rpc("authority", "call_remote", "unreliable")
func _net_alert_fx(text: String, color: Color) -> void:
	_alert_fx(text, color)


## EnemyPost only warns friends that are standing calm (IDLE); suspicious ones that
## are close (and not behind a wall) notice `p` at once instead.
func _wake_suspicious_friends(p: Player) -> void:
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e and e != self and e.state == State.SUSPICIOUS and e.global_position.distance_to(global_position) <= EnemyPost.ALERT_RANGE \
				and post._clear_between(e):
			e._awareness[p.get_multiplayer_authority()] = 1.0


## Awareness steps (host): fill the meters from what it sees and hears. Returns the
## player whose meter just filled (or null). STEALTH_PLAN.md section 2.
func _sense(delta: float) -> Player:
	var found: Player
	var found_level := 0.0
	var nearest := INF
	var present := {}
	for n in get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p == null or p.is_out_of_fight():
			continue
		var peer := p.get_multiplayer_authority()
		present[peer] = true
		var level: float = _awareness.get(peer, 0.0)
		var rate := _fill_rate(p)
		if rate > 0.0:
			level = minf(1.0, level + rate * delta)
			_quiet[peer] = 0.0
			var d := p.global_position.distance_to(global_position)
			if d < nearest:
				nearest = d
				_last_noticed = p.global_position
		else:
			var quiet: float = _quiet.get(peer, 0.0) + delta
			_quiet[peer] = quiet
			if quiet > DRAIN_DELAY:
				level = maxf(0.0, level - DRAIN_RATE * delta)
		_awareness[peer] = level
		if level >= 1.0 and level > found_level:
			found = p
			found_level = level
	# Forget players who left or went down.
	for peer in _awareness.keys():
		if not present.has(peer):
			_awareness.erase(peer)
			_quiet.erase(peer)
	return found


## How fast this player fills the meter right now, per second (0 = not sensed).
func _fill_rate(p: Player) -> float:
	if p.is_hidden():
		return 0.0
	var to := p.global_position - global_position
	var d := to.length()
	var flat := Vector3(to.x, 0, to.z)
	var angle := rad_to_deg(model.forward().angle_to(flat))
	var in_front := angle <= data.sight_angle * 0.5
	var sight_range := data.sight_range * night_sight() * sight_scale * p.seen_mult()
	var hear_range := data.hearing_range * p.heard_mult()
	var sees := in_front and d <= sight_range
	var hears := d <= hear_range
	if not (sees or hears) and not (in_front and d <= POINT_BLANK):
		return 0.0
	if not _can_see_cached(p):
		return 0.0  # seen or heard, it needs a clear line: never through a wall or a floor
	if in_front and d <= POINT_BLANK:
		return 1000.0  # face to face: noticed at once
	var rate := 0.0
	if sees:
		rate += 1.0 / lerpf(SIGHT_FILL_NEAR, SIGHT_FILL_FAR, clampf(d / maxf(sight_range, 0.01), 0.0, 1.0))
	if hears:
		rate += 1.0 / HEAR_FILL
	return rate * data.perception * mind.perception()


## The highest meter toward any player.
func _top_awareness() -> float:
	var top := 0.0
	for v in _awareness.values():
		top = maxf(top, v)
	return top


## Suspicious: stop and look toward where it noticed you, then after a moment walk
## over to check. A full meter is a fight; the meter draining away is a shrug.
func _state_suspicious(delta: float) -> void:
	if _alarm_time >= 0.0:
		_get_ready(delta)  # the meter filled and it is drawing its weapon
		return
	var seen := _sense(delta)
	if seen:
		_spotted(seen)
		return
	if _top_awareness() < GIVE_UP_AT:
		_give_up()
		return
	var to := _last_noticed - global_position
	to.y = 0.0
	model.turn_toward(to, deg_to_rad(data.turn_speed) * 0.7 * delta)
	if post.is_getting_up():
		_move(Vector3.ZERO, delta)  # still standing up from a seat
	elif _state_time >= LOOK_TIME and to.length() > 2.0:
		_move(to.normalized() * data.walk_speed, delta)
		model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, true)
	else:
		_move(Vector3.ZERO, delta)
		model.play(model.idle_anim, 0.25)


## It found nothing: back to what it was doing. A guard that wandered off walks home.
func _give_up() -> void:
	mind.shrugged_it_off()
	_set_state(State.IDLE)
	if patrol_points.size() < 2 and global_position.distance_to(_spawn.origin) > 2.5:
		_set_state(State.RETURN)
	else:
		post.resume()


## A friend saw `p` (EnemyPost.alert_friends): turn toward it and join in after `delay`.
## `horn`: false when the one who saw it is already blowing a horn.
func raise_alarm(p: Player, delay: float, horn := true) -> void:
	if state == State.SEARCH:  # on its feet and looking already: it just comes
		mind.later(delay, func() -> void:
			if state == State.SEARCH and is_instance_valid(p) and not p.is_out_of_fight():
				_called = _called or not horn
				_aggro(p, false))
		return
	if state != State.IDLE or _alarm_time >= 0.0:
		return
	target = p
	_alarm_time = delay
	_alarm_horn = horn


## Alarmed but not ready yet: stand, turn to the threat, then fight.
func _get_ready(delta: float) -> void:
	_move(Vector3.ZERO, delta)
	if target == null or not is_instance_valid(target) or target.is_out_of_fight():
		target = null
		_alarm_time = -1.0
		post.resume()
		return
	model.turn_toward(target.global_position - global_position, deg_to_rad(data.turn_speed) * 0.7 * delta)
	_alarm_time -= delta
	if _alarm_time < 0.0:
		if not _alarm_horn:
			_called = true
		_aggro(target, false)


## Its home spot faces this way (a huddle faces its middle).
func set_home_facing(direction: Vector3) -> void:
	direction.y = 0.0
	if direction.length() > 0.01:
		_spawn.basis = Basis.looking_at(direction.normalized(), Vector3.UP)


## Sheathed on its post, weapon in hand otherwise. Every machine works this out
## from the (shared) state, so nothing extra goes over the network. Setting off
## (charging, or going to look) it draws from the hip on the move (DrawReach);
## anything else (a horn call, an attack, a stagger) has it in hand at once.
func _update_sheath() -> void:
	if post == null or not post.enabled:
		return
	post.update_torch()
	var rival_fight := rival != null or _rival_armed
	if state == State.IDLE and not rival_fight:
		model.sheathe(true)
	elif state == State.CHASE or state == State.SUSPICIOUS or state == State.IDLE:
		model.draw_weapon(DRAW_TIME)
	elif state != State.DEAD:
		model.finish_draw()
		model.sheathe(false)


@rpc("authority", "call_remote", "reliable")
func _net_rival_armed(on: bool) -> void:
	_rival_armed = on


## Noticed a player: callers raise the alarm first. `spread`: warn calm friends
## nearby too (false when it was warned itself).
func _aggro(p: Player, spread := true) -> void:
	target = p
	rival = null
	_alarm_time = -1.0
	_unseen = 0.0
	if spread and post and post.enabled:
		post.alert_friends(p)
		_wake_suspicious_friends(p)
	if data.caller and not _called:
		_called = true
		model.face_instantly(p.global_position - global_position)
		model.play(data.call_anim, 0.15, 1.0, true)
		_set_state(State.CALL)
		return
	_set_state(State.CHASE)


func _state_call(delta: float) -> void:
	_move(Vector3.ZERO, delta)
	if _roaring:
		if _state_time >= data.call_time:
			_finish_roar()
		return
	if _state_time < data.call_time:
		return
	# Everyone of its kind nearby who hears it joins the fight. One hop only: those it
	# pulls are marked `_called` and go straight to the fight, so they never call or
	# warn anyone themselves (no chain of alarms across the zone).
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e and e != self and (e.data.id == data.id or (data.call_family != &"" and e.data.call_family == data.call_family)) and e.state in [State.IDLE, State.RETURN, State.SUSPICIOUS, State.SEARCH] \
				and e.global_position.distance_to(global_position) <= data.call_range and hears_call(e):
			e._called = true  # one horn is enough
			e._alarm_time = -1.0
			e.target = target
			e._unseen = 0.0
			e._set_state(State.CHASE)
	_set_state(State.CHASE)


## Does ally `e` (already within call_range) hear this caller's horn or shout? It must
## see the caller; a bell (a big call_range) also carries round corners and through
## doors on the same level, within a share of its range. Never through the whole
## castle, never up or down through stone. Bosses keep their old arena-wide call, and
## an ambusher lying in wait stays hidden.
func hears_call(e: Enemy) -> bool:
	if data.boss:
		return true
	if e.data.ambush_range > 0.0 and e.state == State.IDLE:
		return false
	if post._clear_between(e):
		return true
	return data.call_range >= BELL_RANGE and absf(e.global_position.y - global_position.y) <= SAME_LEVEL \
			and e.global_position.distance_to(global_position) <= data.call_range * BELL_THROUGH


## How many enemies are swinging at this player right now.
func _attackers_on(p: Player) -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e != self and (e as Enemy).state == State.ATTACK and (e as Enemy).target == p and (e as Enemy).data.keep_distance <= 0.0:
			n += 1
	return n


## A nearby ally died: martyr's fury (faster, harder hits, shorter pauses).
func _enrage() -> void:
	if _fury or state == State.DEAD:
		return
	_fury = true
	effects.add_mod(&"fury", 99999.0, {"move": 1.25})
	_status_fx("Fury!", 0.0)
	_net_status_fx.rpc("Fury!", 0.0)


func _state_chase(delta: float) -> void:
	if target and is_instance_valid(target) and target.is_hidden() and not data.boss:
		_lose_sight(target)
		return
	if target == null or not is_instance_valid(target) or target.is_out_of_fight():
		# Switch to another player if one is close, otherwise go home.
		target = _find_player()
		if target == null:
			mind.player_down()
			_set_state(State.RETURN)
			return
	if global_position.distance_to(_spawn.origin) > data.leash_range:
		target = null
		_set_state(State.RETURN)
		return
	if _lost_track(delta):
		# Out of sight too long: another player it can see, or home.
		_unseen = 0.0
		target = _find_player()
		if target == null and mind.enabled and not _perched and mind.last_seen != Vector3.INF:
			mind.start_search(mind.last_seen, mind.search_number())
			return
		if target == null:
			_set_state(State.RETURN)
			return
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	if _dodge_left > 0.0:
		_dodge_left -= delta
		_move(_dodge_dir * 7.5, delta, true)
		if _dodge_left <= 0.0:
			_cooldown = minf(_cooldown, 0.1)  # up and straight back at you
		return
	if fight.hesitate(delta, to):
		return  # the last of its group: a step back and a look at the fallen
	model.turn_toward(to, deg_to_rad(data.turn_speed) * delta)
	if mind.fight_tick(delta, to, dist):
		return  # a called move, a friend in trouble, or its nerve gone (EnemyMind)
	var archer := data.keep_distance > 0.0
	# Badly hurt, once: it breaks off and backs away a moment (guard up) before coming again.
	if _retreat_left > 0.0:
		_retreat_left -= delta
		_move(-to.normalized() * data.run_speed * 0.9, delta)
		model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, false)
		return
	if not _retreat_used and not archer and not data.boss and _skill() > 0.3 \
			and health < max_health * 0.25 and randf() < delta * 1.5:
		_retreat_used = true
		_retreat_left = 1.3
		_cooldown = maxf(_cooldown, 1.6)  # and then a breath before it swings
		return
	# You rolled and are getting up: it is on you before you can recover.
	var rolling := target is Player and (target as Player).state == Player.State.ROLL
	if _was_rolling and not rolling and dist <= data.attack_range * 2.4 and not archer \
			and randf() < 0.2 + 0.6 * _skill():
		_cooldown = 0.0
	_was_rolling = rolling
	if not data.boss:
		tactics.watch_opening(delta, dist)
	var pressing := tactics.is_pressing()
	# With a group on you, one that is waiting its turn goes round to your back.
	if not archer and not data.boss and _cooldown > 0.25 and dist <= data.attack_range * 1.5 and _pressure == 0 \
			and tactics.is_flanker():
		tactics.circle_behind(delta)
		model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, true)
		return
	# Shield-bearers don't rush in: they circle behind the shield until their pause is over.
	if data.block_chance > 0.0 and not archer and _cooldown > 0.3 and dist <= data.attack_range * 1.6 \
			and dist > data.attack_range * 0.9 and _pressure == 0:
		if randf() < delta * 0.6:
			_strafe_dir = -_strafe_dir
		_move(to.normalized().cross(Vector3.UP) * _strafe_dir * data.walk_speed * 1.2, delta)
		model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, true)
		return
	# Taken a few hits in a row: raise the guard (then strike back out of it).
	if _pressure >= data.guard_after_hits and data.guard_after_hits > 0 and not data.boss and not archer \
			and dist <= data.attack_range * 1.6:
		_start_guard()
		return
	var can_swing := _attackers_on(target) < MAX_ATTACKERS or archer
	if archer and dist < data.keep_distance and dist > 2.6 and _step_back(to, delta):
		return
	if dist <= data.attack_range and _cooldown <= 0.0 and _facing_error(to) < 30.0 and can_swing and not _ally_in_the_way(to) and (not archer or dist <= 2.6 or _can_see_cached(target)):
		_start_attack(dist)
		if state == State.ATTACK:
			return  # (else: another's blow is on its way; keep moving and try again)
	# A gap-closer (an attack meant for further than its normal reach): use it from range.
	if not archer and (not data.boss or data.far_attacks) and _cooldown <= 0.0 and can_swing and _facing_error(to) < 20.0 \
			and _has_charge_for(dist) and not _ally_in_the_way(to) and _can_see_cached(target):
		_start_attack(dist)
		if state == State.ATTACK:
			return
	if archer:
		tactics.archer_move(delta, to)  # hold where it has a shot, or go and find one
		return
	if dist > data.attack_range * 0.9:
		# Close in: run when far, walk when near; near the target, head for our own
		# spot in the ring so the group spreads out around it.
		var speed := (data.run_speed if dist > 5.0 or pressing else data.walk_speed * 1.4) * lerpf(1.3, 1.75, _skill())
		var heading := to.normalized()
		if dist < 7.0:
			var spot := _slot_point() - global_position
			if _flanker and can_swing:
				spot = _flank_point() - global_position  # round to your back
			spot.y = 0.0
			# Its own spot in the ring, unless that is through a wall (a doorway): then
			# straight at you, and it spreads out once it is through.
			if spot.length() > 0.3 and _way_clear(spot, minf(spot.length(), 2.0)):
				heading = spot.normalized()
		heading = _steer_round(heading, to, speed, delta)
		if _detour_left > 0.0 or route.active():
			speed = maxf(speed, data.run_speed * 0.85)  # hurries round what's in the way
		_move(heading * speed, delta)
		model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, speed < 3.0)
		if can_swing and not data.boss and _gave_up_reaching(dist, delta):
			return
	elif not can_swing and not pressing and fight.wait(delta, to):
		return  # a taunt, a guard pose or (hurt) a step back
	else:
		# In range but waiting: slide along the ring toward our own spot (so the group
		# spreads evenly); once there, circle slowly.
		var spot := _slot_point() - global_position
		spot.y = 0.0
		if spot.length() > 0.5:
			_move(spot.normalized() * data.walk_speed * 1.1, delta)
		else:
			if randf() < delta * 0.5:
				_strafe_dir = -_strafe_dir
			var side := to.normalized().cross(Vector3.UP) * _strafe_dir
			_move(side * data.walk_speed * 0.4, delta)
		if fight.enabled and spot.length() <= 0.5:
			model.play(model.idle_anim, 0.2)  # circle in its stance, the feet stepping
		else:
			model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, true)


## Has an attack for further than its normal reach (a gap-closer) that fits `dist`?
func _has_charge_for(dist: float) -> bool:
	if dist <= data.attack_range:
		return false
	for a in _attacks():
		if a.min_use_distance > data.attack_range and dist >= a.min_use_distance and dist <= a.max_use_distance \
				and (a.projectile_speed <= 0.0 or data.far_attacks):
			return true
	return false


## Chasing: if something is in the way (it isn't getting anywhere), it looks to
## either side for the nearest place it can walk to from which the way to you is
## open (the end of a table or wall, a doorway) and goes there first.
## Where one such hop isn't enough (an L-shaped house, a courtyard), it finds the whole way
## round (enemy_route.gd) and walks that.
func _steer_round(heading: Vector3, to: Vector3, speed: float, delta: float) -> Vector3:
	var goal := global_position + to
	var next := route.step(goal, _knows_where(to))
	if next != Vector3.INF:
		_detour_left = 0.0
		if Engine.get_physics_frames() % 6 == 0 and _line_clear(global_position, goal) \
				and route.straight_to(goal - to.normalized() * minf(to.length(), 1.0)):
			route.clear()  # past it: straight at you again
			return heading
		var g := next - global_position
		g.y = 0.0
		if _is_held_up(g.normalized(), speed, delta):
			route.stuck()
			route.search(goal)
		return g.normalized()
	if _detour_left > 0.0:
		_detour_left -= delta
		if _line_clear(global_position, goal):
			_detour_left = 0.0  # past it: straight at you again
			return heading
		var g := _detour - global_position
		g.y = 0.0
		if g.length() > 0.4:
			return g.normalized()
		_detour_left = 0.0
	if not _is_held_up(heading, speed, delta):
		return heading
	# It only plans a way round to you if it knows where you are: it sees you, or you're
	# near enough to hear. Slip out of sight and earshot and it loses you (STEALTH_PLAN.md).
	if not _knows_where(to):
		return heading
	_held_up += 1
	# That hop didn't do it, and it is something solid (not a friend in its way).
	if _held_up > 1 and not route.straight_to(goal - to.normalized() * minf(to.length(), 1.0)):
		route.search(goal)
	# Sideways along what's in the way (and a step back off it), nearest first.
	var ahead := Vector3(to.x, 0, to.z).normalized()
	var lateral := ahead.cross(Vector3.UP)
	# Tested from half a metre back, so rays don't start touching what it's pressed against.
	var from := global_position - ahead * 0.5
	for k in [1.0, 2.0, 3.0, 4.5, 6.0, 8.0, 10.0]:
		for side in [_strafe_dir, -_strafe_dir]:
			for back in [0.5, 1.5]:
				var p: Vector3 = global_position + lateral * side * k - ahead * back
				# From there it can see you, or at least go on forward past the thing (its end).
				var through := _line_clear(from, p) and _line_clear(p, goal)
				if through or (_line_clear(from, p) and _line_clear(p, p + ahead * minf(to.length(), 4.0))):
					if not through:
						route.search(goal)  # no telling what is past its end
					_strafe_dir = side
					_detour = p
					_detour_left = DETOUR_TIME + k / maxf(data.run_speed, 1.0)
					var d := p - global_position
					d.y = 0.0
					return d.normalized()
	# Nowhere in sight: feel along it, keeping to one side, while it looks for a way round.
	route.search(goal)
	for side in [_strafe_dir, -_strafe_dir]:
		for deg in [50.0, 90.0, 130.0]:
			var d := heading.rotated(Vector3.UP, deg_to_rad(deg) * side)
			if _way_clear(d, 1.6):
				_strafe_dir = side
				_detour = global_position + d * 1.6
				_detour_left = DETOUR_TIME
				return d
	return heading


## Held up: getting along at under BLOCKED_SHARE of its speed for BLOCKED_TIME. Goes by how
## far it really got (velocity can say it's moving while a table holds it in place).
func _is_held_up(heading: Vector3, speed: float, delta: float) -> bool:
	var moved := (global_position - _last_chase_pos) / maxf(delta, 0.001)
	moved.y = 0.0
	_last_chase_pos = global_position
	if speed > 0.5 and moved.dot(heading) < speed * BLOCKED_SHARE:
		_blocked += delta
	else:
		_blocked = maxf(_blocked - delta, 0.0)
	if _blocked < BLOCKED_TIME:
		return false
	_blocked = 0.0
	return true


## Chasing: does it know where you are (`to` = from it to you)? It sees you or hears you.
## A boss or a taunted enemy never loses you (STEALTH_PLAN.md), so it always knows.
func _knows_where(to: Vector3) -> bool:
	return target == null or _never_loses_track() or to.length() <= data.hearing_range or _can_see_cached(target)


## Could it walk straight from `a` to `b`: nothing solid at table-top or chest height,
## a body's width either side.
func _line_clear(a: Vector3, b: Vector3) -> bool:
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	if flat.length() < 0.05:
		return true
	var side := flat.normalized().cross(Vector3.UP) * 0.35 * data.scale
	var space := get_world_3d().direct_space_state
	for h in [0.45, 1.2]:
		for off in [Vector3.ZERO, side, -side]:
			var q := PhysicsRayQueryParameters3D.create(a + Vector3.UP * h + off, Vector3(b.x, a.y, b.z) + Vector3.UP * h + off, 1)
			if not space.intersect_ray(q).is_empty():
				return false
	return true


## Nothing solid (walls, tables, rocks) within `dist` that way, at table-top and chest height.
func _way_clear(dir: Vector3, dist: float) -> bool:
	if dir.length_squared() < 0.01:
		return false
	dir = Vector3(dir.x, 0, dir.z).normalized()
	var space := get_world_3d().direct_space_state
	var side := dir.cross(Vector3.UP) * 0.35 * data.scale
	for h in [0.45, 1.2]:
		for off in [Vector3.ZERO, side, -side]:
			var from: Vector3 = global_position + Vector3.UP * h + off
			var q := PhysicsRayQueryParameters3D.create(from, from + dir * dist, 1)
			if not space.intersect_ray(q).is_empty():
				return false
	return true


## Chasing and no closer for UNREACHABLE_TIME: it can't get to you (a safe spot).
## It gives up and walks home, healing (see _state_return), and won't be drawn
## straight back unless you come within its reach.
func _gave_up_reaching(dist: float, delta: float) -> bool:
	if dist < _best_reach - 0.75:
		_best_reach = dist
		_no_progress = 0.0
		_held_up = 0
		return false
	if route.active():
		return false  # on its way round, which can lead away from you at first
	_no_progress += delta
	if _no_progress < UNREACHABLE_TIME:
		return false
	_reset_reach()
	_gave_up_left = UNREACHABLE_TIME
	target = null
	_set_state(State.RETURN)
	return true


func _reset_reach() -> void:
	_best_reach = INF
	_no_progress = 0.0
	_blocked = 0.0
	_detour_left = 0.0
	_held_up = 0
	if route:
		route.clear()


## Where to stand to take you from behind: just behind the target, at our swing range.
func _flank_point() -> Vector3:
	var behind := -target.global_basis.z
	if target is Player:
		behind = -(target as Player).model.forward()
	behind.y = 0.0
	return target.global_position + behind.normalized() * maxf(data.attack_range * 0.9, 1.4)


## A rare dodge roll: sideways and a little back, away from the blow, then straight into a counter.
func _start_dodge(from: Vector3) -> void:
	_reflex_wait = 6.0
	_dodge_left = 0.45
	var side := from.normalized().cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	_dodge_dir = (side - from.normalized() * 0.4).normalized()
	model.play_roll(0.45)
	_status_fx("Dodged", 0.0)
	_net_status_fx.rpc("Dodged", 0.0)


func _start_guard() -> void:
	_pressure = 0
	_guard_hits = 0
	_set_state(State.GUARD)
	model.set_overlay("")
	model.play(CharacterModel.ANIM_BLOCK, 0.08)


## Guard up: face the target and shuffle back a little, then lower it or strike back.
func _state_guard(delta: float) -> void:
	if target == null or not is_instance_valid(target) or target.is_out_of_fight():
		_set_state(State.CHASE)
		return
	var to := target.global_position - global_position
	to.y = 0.0
	model.turn_toward(to, deg_to_rad(data.turn_speed) * 1.5 * delta)
	_move(-to.normalized() * data.walk_speed * 0.35 if to.length() < 1.6 else Vector3.ZERO, delta)
	if model.current_anim() != &"ual2/Sword_Block":
		model.play(CharacterModel.ANIM_BLOCK, 0.1)
	if to.length() > data.attack_range * 2.0:
		_end_guard(false)
	elif _state_time >= data.guard_time:
		_end_guard(randf() < data.counter_chance)


## Lower the guard. `counter`: strike straight back (ignoring the usual pause).
func _end_guard(counter: bool) -> void:
	_set_state(State.CHASE)
	if counter and target:
		var to := target.global_position - global_position
		to.y = 0.0
		if to.length() <= data.attack_range + 0.4:
			model.face_instantly(to)
			_start_attack(to.length())
			if state == State.ATTACK:
				return
	_cooldown = maxf(_cooldown, 0.25)


## Archers: back away from a player who is too close. False when cornered (then they stab).
func _step_back(to: Vector3, delta: float) -> bool:
	var away := -to.normalized()
	var ahead := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.6, global_position + Vector3.UP * 0.6 + away * 1.2, 1)
	if not get_world_3d().direct_space_state.intersect_ray(ahead).is_empty():
		return false  # a wall behind us
	_move(away * data.run_speed * 0.8, delta)
	model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, false)
	return true

## Enemies are solid and don't stand inside each other. Everyone chasing the same
## player is given an evenly spaced spot on a ring around them (kept close to where
## they already are, so they don't swap places).
static var _slot_frame := -1
static var _slot_cache := {}


func _slot_point() -> Vector3:
	var frame := Engine.get_physics_frames()
	if frame != _slot_frame:
		_slot_frame = frame
		_slot_cache.clear()
	if not _slot_cache.has(target):
		_slot_cache[target] = _assign_slots(target)
	var angle: float = _slot_cache[target].get(self, _angle_around(target.global_position, global_position))
	var radius := maxf(data.attack_range * 0.85, 1.4)
	return target.global_position + Vector3(cos(angle), 0.0, sin(angle)) * radius


static func _angle_around(center: Vector3, p: Vector3) -> float:
	return atan2(p.z - center.z, p.x - center.x)


func _assign_slots(on: Player) -> Dictionary:
	var mates: Array = []
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e and e.target == on and e.data.keep_distance <= 0.0 \
				and e.state in [State.CHASE, State.ATTACK, State.STAGGER, State.PARRIED, State.RIPOSTED, State.GUARD]:
			mates.append(e)
	var out := {}
	var count := mates.size()
	if count < 2:
		return out
	var center := on.global_position
	mates.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return _angle_around(center, a.global_position) < _angle_around(center, b.global_position))
	var sx := 0.0
	var sy := 0.0
	for i in count:
		var off := _angle_around(center, (mates[i] as Enemy).global_position) - TAU * i / count
		sx += cos(off)
		sy += sin(off)
	var base := atan2(sy, sx)
	for i in count:
		out[mates[i]] = base + TAU * i / count
	return out


## Is another enemy standing between us and the target (so we couldn't swing at them anyway)?
func _ally_in_the_way(to: Vector3) -> bool:
	var dist := to.length()
	if dist < 0.01:
		return false
	var dir := to / dist
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null or e == self or e.state == State.DEAD:
			continue
		var rel := e.global_position - global_position
		rel.y = 0.0
		var along := rel.dot(dir)
		if along > 0.3 and along < dist and (rel - dir * along).length() < 0.5 * (data.scale + e.data.scale):
			# On another level (the fort under the Mire reaches below the Vale's gate) it is in nobody's way.
			var line := lerpf(global_position.y, target.global_position.y if target else global_position.y, along / dist)
			if absf(e.global_position.y - line) < LEVEL_APART:
				return true
	return false


## A gentle push away from enemies we overlap, so bodies never sit inside each other.
## The living enemies by 4 m grid cell, built once per physics frame (a pair must be
## closer than 0.55 * (scale + scale) <= 1.9 m to push): each enemy then looks at nine
## cells instead of every enemy in the zone (that O(n^2) walk cost 25 ms a tick with
## the Great Hall's pack awake).
static var _sep_frame := -1
static var _sep_cells := {}


func _separation() -> Vector3:
	var frame := Engine.get_physics_frames()
	if _sep_frame != frame:
		_sep_frame = frame
		_sep_cells.clear()
		for n in get_tree().get_nodes_in_group(&"enemies"):
			var o := n as Enemy
			if o == null or o.state == State.DEAD:
				continue
			var p := o.global_position
			var key := Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))
			if _sep_cells.has(key):
				_sep_cells[key].append(o)
			else:
				_sep_cells[key] = [o]
	var push := Vector3.ZERO
	var c := Vector2i(floori(global_position.x / 4.0), floori(global_position.z / 4.0))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var cell: Array = _sep_cells.get(c + Vector2i(dx, dz), [])
			for e: Enemy in cell:
				if e == self or e.state == State.DEAD:
					continue
				var away := global_position - e.global_position
				if absf(away.y) > LEVEL_APART:
					continue  # on another floor
				away.y = 0.0
				var need := 0.55 * (data.scale + e.data.scale)
				var d := away.length()
				if d < need:
					push += (away / maxf(d, 0.05)) * (need - d) / need
	return push


func _start_attack(dist: float) -> void:
	if data.boss:
		_boss_retarget()
	var choices: Array[AttackData] = []
	var weights: Array[float] = []
	var total := 0.0
	for a in _attacks():
		if dist <= a.max_use_distance and dist >= a.min_use_distance and not (a.grip and _grip_ready):
			# A bolt, arrow or spell is only loosed with a clear line to the target.
			if a.projectile_speed > 0.0 and not data.boss and target and not _can_see_cached(target):
				continue
			choices.append(a)
	if choices.is_empty():
		return
	# Blocked a few in a row? It has read your guard: its red attack (or, without one,
	# its heaviest, most guard-draining swing) gets much likelier.
	var reads_guard := not data.boss and data.read_guard_after > 0 and _blocked_streak >= data.read_guard_after
	var punish: AttackData = null
	if reads_guard:
		for a in choices:
			if a.unblockable:
				punish = a
				break
			if a.projectile_speed <= 0.0 and (punish == null or a.base_poise_damage > punish.base_poise_damage):
				punish = a
	for a in choices:
		var w := a.weight * (data.read_guard_mult if a == punish else 1.0)
		weights.append(w)
		total += w
	var roll := randf() * total
	var pick := choices[0]
	for i in choices.size():
		roll -= weights[i]
		if roll <= 0.0:
			pick = choices[i]
			break
	var hold := _roll_hold(pick)
	var waiting := tactics.planned(choices)
	if not waiting.is_empty():
		pick = waiting[0]
		hold = waiting[1]
	# Never two blows at once: if this one would land with somebody else's, wait.
	if target and not data.boss and tactics.would_clash(target, pick, hold):
		tactics.keep_plan(pick, hold)
		return
	tactics.drop_plan()
	if pick == punish:
		_blocked_streak = 0
	start_attack(_attacks().find(pick), hold)


## Now and then it holds the wind-up a beat longer (read the swing, don't guess):
## how much slower this swing's wind-up plays (1 = as usual).
func _roll_hold(a: AttackData) -> float:
	if a.windup_until > 0.05 and a.parryable and randf() < data.delay_chance:
		return data.delay_hold
	return 1.0


## How much faster than authored its swings play in this zone.
func swing_speed() -> float:
	return lerpf(1.8, 2.3, _skill())


## Begin attack number `index` (also used by tests). `hold` below 0: rolled here.
func start_attack(index: int, hold := -1.0) -> void:
	_telegraphed = false
	_shot = false
	_glinted = 0
	_string_parries = 0
	var chosen: AttackData = _attacks()[index]
	_grip_active = _grip_ready and not chosen.grip
	if _grip_active:
		_grip_ready = false
	_fire_dropped = false
	_set_state(State.ATTACK)
	model.swing_weight(clampf(chosen.hit_stop / 0.06, 0.8, 1.5))
	_attack.start(_attacks()[index], model)
	_attack.windup_scale = hold if hold > 0.0 else _roll_hold(chosen)
	if target and not data.boss:
		_lead_mult = tactics.lead_mult(target, chosen, _attack.windup_scale)


func _state_attack(delta: float) -> void:
	var a := _attack.attack
	var lead := _lead_mult if not _attack.past(a.hit_start) else 1.0
	_attack.step(delta, swing_speed() * lead)
	# Track the target during the wind-up, then commit to the swing.
	var aim: Node3D = target if target else (rival if rival and is_instance_valid(rival) else null)
	if aim and not _attack.past(a.track_until):
		var to := aim.global_position - global_position
		model.turn_toward(to, deg_to_rad(data.turn_speed) * delta)
	# Warning: white glint (parryable) or red glow (unblockable).
	if not _telegraphed and _attack.past(a.telegraph_time):
		_telegraphed = true
		if a.burst_radius > 0.0:
			_start_bursts(a)
		if a.unblockable:
			model.set_overlay("danger", Color(1.0, 0.1, 0.05, 0.35))
			_danger_sound()
		elif a.parryable:
			_glint()
			_net_glint.rpc()
	# Each follow-up blow of a parryable string flashes just before it lands, so it
	# can be read and deflected in rhythm.
	if a.parryable and not a.unblockable:
		for i in mini(a.extra_hits.size(), 30):
			if not (_glinted & (1 << i)) and _attack.past(a.extra_hits[i].x - 0.16):
				_glinted |= 1 << i
				_glint()
				_net_glint.rpc()
	if model.overlay_kind() == "danger" and _attack.past(a.hit_end):
		model.set_overlay("")
	var lunge := _attack.lunge_speed() * lead  # a slowed swing still steps the same distance
	# Keep stepping after a target that backs off during the swing (melee only).
	if lunge < 0.5 and target and a.projectile_speed <= 0.0 and data.keep_distance <= 0.0 \
			and not _attack.past(a.hit_end):
		var gap := target.global_position - global_position
		gap.y = 0.0
		if gap.length() > data.attack_range * 0.8 and _facing_error(gap) < 50.0:
			lunge = lerpf(2.4, 3.6, _skill())
	_move(model.forward() * lunge, delta, true)
	if _attack.in_hit_window():
		var index := _attacks().find(a)
		if a.fire_radius > 0.0 and not _fire_dropped:
			_fire_dropped = true
			var at := global_position + model.forward() * a.fire_ahead
			_net_fire.rpc(at, a.fire_radius, a.fire_time)
		if a.projectile_speed > 0.0:
			if not _shot:
				_shot = true
				_shoot(a, index)
		elif rival and target == null:
			rivals.strike(index)
		else:
			for n in _attack.find_new_targets(self, model.forward(), &"player"):
				var p := n as Player
				if p.is_multiplayer_authority():
					_on_hit_result(p.receive_hit(make_hit(index)))
				else:
					p._net_enemy_hit.rpc_id(p.get_multiplayer_authority(), get_path(), index, global_position, effects.product("damage_dealt"))
				if state != State.ATTACK:
					return
	if _attack.done():
		if a.grip:
			_grip_ready = true
			model.set_overlay("grip", StoneGlow.WASH)
		elif _grip_active:
			_grip_active = false
			model.set_overlay("")
		if target == null and rival:
			# A swing at a rival: back to that fight (EnemyRivals), with a longer pause
			# between blows than against a player, so the fight is easy to follow.
			_set_state(State.IDLE)
			_cooldown = randf_range(data.attack_cooldown_min, data.attack_cooldown_max) * (0.6 if _fury else 1.0)
			return
		_set_state(State.CHASE)
		# Sometimes it strings a second attack straight on (a change of tempo to read).
		if not a.grip and _chain < 1 and data.combo_chance > 0.0 and target and randf() < data.combo_chance:
			var to := target.global_position - global_position
			to.y = 0.0
			if to.length() <= data.attack_range and _facing_error(to) < 60.0:
				_chain += 1
				_start_attack(to.length())
				if state == State.ATTACK:
					return
		_chain = 0
		_cooldown = randf_range(data.attack_cooldown_min, data.attack_cooldown_max) * (0.6 if _fury else 1.0) * lerpf(0.55, 0.38, _skill())


## Archers: loose an arrow at where the target is now (it flies, so a roll or a sidestep beats it).
func _shoot(a: AttackData, index: int) -> void:
	if target == null:
		return
	var from := global_position + Vector3.UP * 1.45 * data.scale + model.forward() * 0.5
	var aim := target.global_position + Vector3.UP * 1.1
	var dir := (aim - from).normalized()
	tactics.loosed(target, a)
	_spawn_arrow(from, dir, a.projectile_speed, a.projectile_range, true, index)
	_net_arrow.rpc(from, dir, a.projectile_speed, a.projectile_range)


@rpc("authority", "call_remote", "unreliable")
func _net_arrow(from: Vector3, dir: Vector3, speed: float, reach: float) -> void:
	_spawn_arrow(from, dir, speed, reach, false, 0)


func _spawn_arrow(from: Vector3, dir: Vector3, speed: float, reach: float, damaging: bool, index: int) -> void:
	var arrow := EnemyArrow.new()
	arrow.shooter = self
	arrow.direction = dir
	arrow.speed = speed
	arrow.max_range = reach
	arrow.damaging = damaging
	arrow.attack_index = index
	get_parent().add_child(arrow)
	arrow.global_position = from
	Audio.sfx(&"swing_dash", from)


## Host: our arrow reached a player. Same path as a melee hit (their machine decides, favoring the dodger).
func arrow_hit_player(p: Player, index: int, origin: Vector3) -> void:
	if state == State.DEAD:
		return
	if p.is_multiplayer_authority():
		var hit := make_hit(index)
		hit.origin = origin
		p.receive_hit(hit)
	else:
		p._net_enemy_hit.rpc_id(p.get_multiplayer_authority(), get_path(), index, origin, effects.product("damage_dealt"))


@rpc("authority", "call_remote", "unreliable")
func _net_glint() -> void:
	_glint()


func _glint() -> void:
	# No light flash on the weapon any more; the warning is the "shing" and the wind-up.
	if model._combat_body:
		model._combat_body.call(&"telegraph")
	Audio.sfx(&"warn_glint", global_position + Vector3.UP * 1.5 * data.scale)


func _state_wait(delta: float, duration: float) -> void:
	_move(Vector3.ZERO, delta)
	if _state_time >= duration:
		_cooldown = 0.3
		_set_state(State.CHASE if target else State.IDLE)
		if target == null and rival == null and patrol_points.size() < 2 and global_position.distance_to(_spawn.origin) > 2.5:
			_set_state(State.RETURN)  # caught away from its post (searching, running)


func _state_return(delta: float) -> void:
	if march:
		_set_state(State.IDLE)  # a raider has no post to go home to: on to the camp
		return
	var to := _spawn.origin - global_position
	to.y = 0.0
	var stuck := _state_time > RETURN_STUCK and not data.boss and not _player_within(RETURN_STUCK_CLEAR)
	if to.length() < 0.5 or stuck:
		if stuck:
			# Stuck on the way home (a wall corner), with nobody near to see: put back.
			global_position = _spawn.origin
			velocity = Vector3.ZERO
		_reset()
		model.face_instantly(-_spawn.basis.z)
		return
	var speed := data.walk_speed * 1.6
	var heading := _steer_round(to.normalized(), to, speed, delta)  # round a crate or the fire, not against it
	model.turn_toward(heading, deg_to_rad(data.turn_speed) * delta)
	_move(heading * speed, delta)
	model.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), false, true)
	# Heal up on the way home; jump back in if a player comes close again.
	health = minf(max_health, health + max_health * 0.2 * delta)
	_gave_up_left -= delta
	var p := _find_player()
	# Gave up reaching you from a safe spot: only comes back for you if you come close.
	if p and _gave_up_left > 0.0 and p.global_position.distance_to(global_position) > data.attack_range + 1.5:
		p = null
	if p and global_position.distance_to(_spawn.origin) < data.leash_range * 0.6:
		target = p
		_set_state(State.CHASE)


func _die() -> void:
	_set_state(State.DEAD)
	EnemyMind.died(self)
	collision_layer = 0
	model.set_overlay("")
	model.play_death()
	_fall()
	_bleed_out()
	died.emit()
	if not _rival_blow and is_instance_valid(_last_hitter):
		_last_hitter.killed_one()
	if data.boss:
		_set_engaged(false)
		Net.system_message("%s has fallen." % data.display_name)
		if data.kill_flag != &"":
			WorldState.set_flag(data.kill_flag, true)
	# White Knights nearby fly into a martyr's fury.
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e and e != self and e.data.martyr_fury and e.global_position.distance_to(global_position) < 12.0:
			e._enrage()
	# The last of a group nearby may hesitate (EnemyFight).
	EnemyFight.friend_fell(self)
	# Loot, coins, souls and XP for everyone nearby (DESIGN.md 6.4 and 9).
	# Killed by the other faction: the XP only goes to players who hurt it (loot still drops).
	Loot.enemy_died(self, data.loot_table, data.xp, _hurt_by.keys() if _rival_blow else null)


## The last blow that landed, as every machine saw it (_hit_look, and when).
var _last_blow := {}
## Killed men fall where the blow sends them (Ragdoll). Off: the same death clip every time.
static var ragdolls := true

## Every machine: the body of a man falls by itself, from the same blow. Bosses and animals keep their clip.
func _fall() -> void:
	if not ragdolls or data.boss:
		return
	var push := Vector3.ZERO
	var wait := 0.0
	var struck := &""
	if not _last_blow.is_empty() and Time.get_ticks_msec() - int(_last_blow.at) < 700:
		push = _shove_of(_last_blow.o, _last_blow.dr, _last_blow.hs, _last_blow.c)
		wait = clampf(_last_blow.wa + _last_blow.hs, 0.0, 0.3)
		struck = _last_blow.pa
	var going := Vector3(velocity.x, 0.0, velocity.z) - _shoved if _is_host() else (net_pos - global_position).limit_length(0.3) * 18.0
	model.fall_dead(push, going.limit_length(7.0), struck, wait)


## Every machine: blood gathers under the body once it is down.
func _bleed_out() -> void:
	if not data.dry_bones:
		CombatFx.bleed_out(self, model)


## Host: the killing blow takes off what it landed on (game/combat/gore). Every machine cuts the
## same way, if its player's gore setting is High.
func _take_limb(hit: HitInfo) -> void:
	var cuts := CombatFx.limbs_taken(model, hit)
	if cuts.is_empty():
		return
	var crush := hit.edge == HitInfo.BladeTrace.Edge.BLUNT
	var wait := hit.wait + hit.hit_stop
	_lose_limb(cuts, hit.dir, crush, wait)
	_net_lose_limb.rpc(cuts, hit.dir, crush, wait)


@rpc("authority", "call_remote", "reliable")
func _net_lose_limb(cuts: Array, push: Vector3, crush: bool, wait: float) -> void:
	_lose_limb(cuts, push, crush, wait)


func _lose_limb(cuts: Array, push: Vector3, crush: bool, wait: float) -> void:
	if CombatFx.gore < 2:
		return
	await CombatFx.sever(model, cuts, push, not data.dry_bones, crush, wait)
	if is_instance_valid(model.ragdoll) and model._skeleton.has_meta(&"severed"):
		model.ragdoll.lose(cuts)
	# Nobody stands on a leg that isn't there.
	if state == State.DEAD and cuts.any(func(c: Array) -> bool: return String(c[0]).begins_with("thigh") or String(c[0]).begins_with("shin")):
		model.set_speed(1.9)


# --- Weight: blows move bodies ------------------------------------------------

## A blow shoves the body: this many metres a second for an ordinary one, up to SHOVE_MAX
## for the heaviest, dying away at SHOVE_FADE (so an ordinary blow is a short step back and
## a great one throws it well over a metre).
const SHOVE := 2.6
const SHOVE_MAX := 7.0
const SHOVE_FADE := 17.0
## Still moving faster than this, it knocks into friends and they stagger too.
const BUMP_AT := 1.8


## Which way a blow sends this body, and how fast (m/s), by how heavy the blow was.
func _shove_of(origin: Vector3, dir: Vector3, hit_stop: float, crit: bool) -> Vector3:
	var away := global_position - origin
	away.y = 0.0
	if away.length() < 0.05:
		return Vector3.ZERO
	away = away.normalized()
	if dir.length() > 0.1:  # a sweep also carries it along the swing
		away = (away + Vector3(dir.x, 0, dir.z).normalized() * 0.35).normalized()
	return away * SHOVE * clampf(hit_stop / 0.06, 0.6, 2.4) * (1.25 if crit else 1.0) * pow(1.12 / maxf(data.scale, 0.5), 2.0)


## Host: knocked back by a blow, by how heavy it was. Bosses and big ones barely move,
## a raised guard soaks up half, a killing blow throws it further.
func _take_shove(hit: HitInfo, guarded: bool) -> void:
	if _perched or data.boss or hit.is_riposte:
		return
	var push := _shove_of(hit.origin, hit.dir, hit.hit_stop, hit.is_crit)
	if push == Vector3.ZERO:
		return
	var away := push.normalized()
	var speed := push.length()
	if guarded:
		speed *= 0.5
	elif health <= 0.0:
		speed *= 1.45
	elif state == State.ATTACK:
		speed *= 0.6  # its weight is already coming forward
	speed = minf(speed, SHOVE_MAX)
	# Not off a ledge: only where there is ground to land on.
	var reach := speed * speed / (2.0 * SHOVE_FADE)
	if not _ground_ahead(away, reach + 0.4):
		speed *= 0.15
	if speed > _shove.length():
		_shove = away * speed


## Is there ground to stand on `dist` metres that way (no drop of more than about 1.4 m)?
func _ground_ahead(dir: Vector3, dist: float) -> bool:
	var at := global_position + Vector3(dir.x, 0, dir.z).normalized() * dist + Vector3.UP * 1.6
	var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 3.0, 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Thrown into a friend: he staggers aside, and it stops short.
func _bump_friends() -> void:
	for i in get_slide_collision_count():
		var e := get_slide_collision(i).get_collider() as Enemy
		if e == null or e.state == State.DEAD or e.data.boss or e._perched or e._shove.length() > 0.5:
			continue
		var push := e.global_position - global_position
		push.y = 0.0
		if push.normalized().dot(_shoved.normalized()) < 0.4:
			continue
		e._shove = push.normalized() * _shoved.length() * (0.6 if e._ground_ahead(push, 0.9) else 0.1)
		_shove *= 0.4
		_jostle.rpc(e.get_path(), e._shove)
		_jostle(e.get_path(), e._shove)
		e.mind.was_bumped()
		if e.state == State.CHASE:
			e._cooldown = maxf(e._cooldown, 0.4)


## Every machine: the one bumped into rocks on its feet.
@rpc("authority", "call_remote", "unreliable")
func _jostle(who: NodePath, push: Vector3) -> void:
	var e := get_node_or_null(who) as Enemy
	if e:
		e.model.react(push, 0.7, &"flesh")
		Audio.sfx(&"roll", e.global_position + Vector3.UP, -4.0, 0.8)


# --- Helpers ------------------------------------------------------------------

func _move(horizontal_velocity: Vector3, delta: float, instant := false) -> void:
	if _perched:
		velocity = Vector3.ZERO
		return
	var h := Vector3(velocity.x, 0, velocity.z) - _shoved  # (its own walking, without the knock-back)
	horizontal_velocity *= effects.move_mult()
	if not instant:
		horizontal_velocity += _separation() * 3.0
	h = horizontal_velocity if instant else h.move_toward(horizontal_velocity, 20.0 * delta)
	_shoved = _shove
	_shove = _shove.move_toward(Vector3.ZERO, SHOVE_FADE * delta)
	h += _shoved
	velocity.x = h.x
	velocity.z = h.z
	velocity.y = velocity.y - 22.0 * delta if not is_on_floor() else -0.1
	# Standing still on the floor: the slide finds nothing new, and it is the dearest call
	# in the tick (about 90 us each; the Great Hall's awake pack was 20 ms of it). Do it
	# only every 10th tick (staggered) to notice a floor going or a gate closing.
	if is_on_floor() and h.length_squared() < 0.0001 and (Engine.get_physics_frames() + get_instance_id()) % 10 != 0:
		return
	move_and_slide()
	if _shoved.length() > BUMP_AT:
		_bump_friends()


func _facing_error(to: Vector3) -> float:
	return rad_to_deg(model.forward().angle_to(Vector3(to.x, 0, to.z)))


## Spot a player: in the sight cone (shorter at night) with a clear view, or
## close enough to hear (twice as far if they sprint or fight).
func _find_player() -> Player:
	var best: Player
	var best_d := INF
	for n in get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p == null or p.is_out_of_fight():
			continue
		if p.is_hidden() and not data.boss:
			continue
		if data.boss and not _in_arena(p):
			continue  # a boss waits for you to step into his arena
		var to := p.global_position - global_position
		var d := to.length()
		if data.ambush_range > 0.0 and state == State.IDLE and d > data.ambush_range:
			continue  # lying in wait: only wakes when you are right on top of him
		var loud := p.is_sprinting or p.state == Player.State.ATTACK or p.state == Player.State.ROLL
		var hears := d <= data.hearing_range * (2.0 if loud else 1.0)
		var in_cone := d <= data.sight_range * night_sight() * sight_scale \
				and rad_to_deg(model.forward().angle_to(Vector3(to.x, 0, to.z))) <= data.sight_angle * 0.5
		if (hears or in_cone) and d < best_d and _can_see_cached(p):
			best_d = d
			best = p
	return best


func _player_of_peer(peer: int) -> Player:
	for n in get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p and p.get_multiplayer_authority() == peer:
			return p
	return null


## `_can_see`, but each player's answer is kept for LOS_EVERY physics frames (the
## awareness meter, spotting and archers ask every frame; the ray is the cost).
func _can_see_cached(p: Node3D) -> bool:
	var id := p.get_instance_id()
	var now := Engine.get_physics_frames()
	var c: Array = _los.get(id, [])
	if not c.is_empty() and now - int(c[0]) < LOS_EVERY:
		return c[1]
	var clear := _can_see(p)
	_los[id] = [now, clear]
	return clear


## Bosses and taunted enemies know where you are even out of sight and earshot (STEALTH_PLAN.md).
func _never_loses_track() -> bool:
	return data.boss or _taunt_time > 0.0


## The one it was fighting vanished in front of it: turn on someone else it can see,
## or stand looking at the spot, unsure (so a blow from the dark is a sneak attack).
func _lose_sight(p: Player) -> void:
	threat.erase(p.get_multiplayer_authority())
	_dodge_left = 0.0  # a roll it was in the middle of ends here, or it would stay untouchable
	_taunt_time = 0.0
	_unseen = 0.0
	target = _find_player()
	if target:
		return
	# The meters stood still during the fight: an old notice of a friend who has long
	# since walked off must not send it after them.
	_awareness.clear()
	_quiet.clear()
	_last_noticed = p.global_position
	_awareness[p.get_multiplayer_authority()] = 0.9
	_quiet[p.get_multiplayer_authority()] = 0.0
	_become_suspicious()


## Chasing: true once it has gone LOSE_TRACK_TIME without seeing its target (who is
## not right beside it). Bosses and a taunt never lose track.
func _lost_track(delta: float) -> bool:
	if _never_loses_track() or target == null:
		_unseen = 0.0
		return false
	# Near enough to hear you (just the other side of a wall): it still knows where you are.
	var d := global_position.distance_to(target.global_position)
	if d <= LOSE_TRACK_NEAR or d <= data.hearing_range or _can_see_cached(target):
		_unseen = 0.0
		return false
	_unseen += delta
	return _unseen >= LOSE_TRACK_TIME


func _player_within(dist: float) -> bool:
	for n in get_tree().get_nodes_in_group(&"player"):
		if (n as Node3D).global_position.distance_to(global_position) <= dist:
			return true
	return false


func _can_see(p: Node3D) -> bool:
	var from := global_position + Vector3.UP * 1.6
	var to := p.global_position + Vector3.UP * 1.3
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = see_through(get_tree())
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Invisible zone edges in the "see_through" group: they stop walking, not sight or arrows
## (so the archers on Highcrown's walls, beyond the Tithelands' north edge, can shoot over it).
static func see_through(tree: SceneTree) -> Array[RID]:
	var rids: Array[RID] = []
	for n in tree.get_nodes_in_group(&"see_through"):
		if n is CollisionObject3D:
			rids.append((n as CollisionObject3D).get_rid())
	return rids


func _weapon_tip() -> Node3D:
	if _weapon:
		var tip := _weapon.find_child("Tip", true, false) as Node3D
		return tip if tip else _weapon
	return model


# --- Bosses ---------------------------------------------------------------------------

var _tinted := false


## Fight starts or ends (host). A new fight counts the players in the arena and scales to them.
func _set_engaged(on: bool) -> void:
	if on == _engaged:
		return
	if on:
		_scale_to(_arena_count())
	_engaged = on
	net_engaged = on


## Players inside this boss's arena (or everyone, if it has none).
func _arena_count() -> int:
	var count := 0
	var room: BossRoom
	for n in get_tree().get_nodes_in_group(&"boss_rooms"):
		if (n as BossRoom).contains(_spawn.origin):
			room = n
	for n in get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p and not p.is_dead() and (room == null or room.contains(p.global_position)):
			count += 1
	return maxi(count, 1)


func _scale_to(count: int) -> void:
	var was := _engaged
	_engaged = false
	set_party_size(count)
	_engaged = was


## Bosses switch target only as an attack begins: the taunted player, else the top of the threat table.
func _boss_retarget() -> void:
	var forced := _player_of_peer(_taunt_peer) if _taunt_time > 0.0 else null
	if forced and not forced.is_out_of_fight():
		target = forced
		return
	var best: Player
	var best_threat := 0.0
	for n in get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p == null or p.is_out_of_fight():
			continue
		var t: float = threat.get(p.get_multiplayer_authority(), 0.0)
		if t > best_threat:
			best_threat = t
			best = p
	if best and best != target:
		target = best


func _boss_after_hit(hit: HitInfo) -> void:
	if state != State.PARRIED:
		_poise -= hit.poise_damage
		_poise_timer = data.poise_regen_delay
		if _poise <= 0.0:
			_poise = max_poise
			_stance_break()
	if _phase == 1 and data.phase2_at > 0.0 and health <= max_health * data.phase2_at:
		_start_phase2()


## Parrying a boss attack chips its poise instead of staggering it.
func _boss_parried() -> void:
	_poise -= data.parry_poise_damage
	_poise_timer = data.poise_regen_delay
	_status_fx("Parried", 0.0)
	_net_status_fx.rpc("Parried", 0.0)
	if _poise <= 0.0:
		_poise = max_poise
		_stance_break()


## Poise gone: it kneels, open to a critical hit (riposte).
func _stance_break() -> void:
	if state in [State.PARRIED, State.RIPOSTED, State.CALL, State.DEAD]:
		return
	if _grip_ready or _grip_active:
		_grip_ready = false
		_grip_active = false
		_status_fx("Grip broken!", 0.0)
		_net_status_fx.rpc("Grip broken!", 0.0)
	_set_state(State.PARRIED)
	model.set_overlay("")
	model.play_fitted(CharacterModel.ANIM_GUARD_BREAK, data.stance_time, 0.05)
	_status_fx("Stance broken!", 0.0)
	_net_status_fx.rpc("Stance broken!", 0.0)


func _start_phase2() -> void:
	_phase = 2
	_roaring = true
	_set_state(State.CALL)
	model.set_overlay("")
	model.face_instantly(model.forward())
	model.play(data.call_anim, 0.15, 1.0, true)
	_status_fx(data.phase2_text, 0.0)
	_net_status_fx.rpc(data.phase2_text, 0.0)


func _finish_roar() -> void:
	_roaring = false
	effects.add_mod(&"phase2", 99999.0, {"move": data.phase2_speed_mult})
	model.set_tint(data.phase2_tint)
	if data.adds_scene and get_parent():
		var n := data.adds_count + _party_size - 1
		for i in n:
			var e := data.adds_scene.instantiate() as Enemy
			e.name = "%s_add%d_%d" % [name, i, Time.get_ticks_msec() % 100000]
			var a := TAU * i / maxf(n, 1)
			var at := global_position + Vector3(cos(a), 0.2, sin(a)) * 5.0
			var root := get_parent() as Node3D
			e.position = root.to_local(at) if root else at  # (zones stand away from the origin in the open world)
			get_parent().add_child(e, true)
			e.remove_from_group(&"respawn_on_rest")
			e.set_party_size(_party_size)
			e.target = target
			e._set_state(State.CHASE)
			_adds.append(e)
	_set_state(State.CHASE)


func _free_adds() -> void:
	for e in _adds:
		if is_instance_valid(e):
			e.queue_free()
	_adds.clear()


## Stone Eruption (host): ring after ring of black stone is marked under every player in the arena.
## More players mean more rings at once, and from three players a fourth wave: the arena fills up and
## nobody can just stand behind the tank. Each wave picks where each player stands at that moment.
func _start_bursts(a: AttackData) -> void:
	var waves := a.burst_waves + (1 if _party_size >= 3 else 0)
	for w in waves:
		if w == 0:
			_burst_wave(a)
		else:
			get_tree().create_timer(a.burst_gap * w).timeout.connect(_burst_wave.bind(a))


func _burst_wave(a: AttackData) -> void:
	if state == State.DEAD or not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p == null or p.is_dead() or not _in_arena(p):
			continue
		var at := p.global_position
		# Aim a little ahead of a running player, so a straight sprint does not simply outrun it.
		var v := p.velocity
		v.y = 0.0
		at += v * minf(a.burst_delay, 1.0) * 0.45
		_net_burst.rpc(at, a.burst_radius, a.burst_delay, a.burst_damage)


@rpc("authority", "call_local", "reliable")
func _net_burst(at: Vector3, radius: float, delay: float, damage: float) -> void:
	var b := StoneBurst.new()
	b.radius = radius
	b.delay = delay
	b.damage = damage
	var root := get_parent().get_parent() if get_parent() and get_parent().get_parent() else get_tree().root
	root.add_child(b)
	b.global_position = at


@rpc("authority", "call_local", "reliable")
func _net_fire(at: Vector3, radius: float, time: float) -> void:
	var patch := FirePatch.new()
	patch.radius = radius
	patch.time = time
	var root := get_parent().get_parent() if get_parent() and get_parent().get_parent() else get_tree().root
	root.add_child(patch)
	patch.global_position = at


func _in_arena(p: Node3D) -> bool:
	var found := false
	for n in get_tree().get_nodes_in_group(&"boss_rooms"):
		var room := n as BossRoom
		if room.contains(_spawn.origin):
			found = true
			if room.contains(p.global_position):
				return true
	return not found


## How far round an enemy a matching look counts (metres), and how quickly it stops mattering.
const LOOK_NEAR := 45.0
const LOOK_FADE := 12.0


## Which of `looks` to wear at `where`: the one least like anybody already standing near.
static func pick_look(looks: Array[EnemyLook], where: Vector3, me: Node, tree: SceneTree) -> int:
	var best := 0
	var best_score := INF
	var others: Array[Array] = []   # [outfit path, weapon path, nearness]
	for n in tree.get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null or e == me or e.is_queued_for_deletion() or e.model == null:
			continue
		var dist := e.global_position.distance_to(where)
		if dist < LOOK_NEAR:
			others.append([e.outfit_key(), e.data.weapon_scene.resource_path if e.data.weapon_scene else "", exp(-dist / LOOK_FADE)])
	for i in looks.size():
		var score := randf() * 0.02
		var held := ""
		if not looks[i].keep_main_hand:
			held = (looks[i].main_hand_scene if looks[i].main_hand_scene else looks[i].main_hand.weapon.visual_scene).resource_path
		for o in others:
			if o[0] == looks[i].outfit.resource_path:
				score += 10.0 * float(o[2])
			if held != "" and o[1] == held:
				score += 1.0 * float(o[2])
		if score < best_score:
			best_score = score
			best = i
	return best
