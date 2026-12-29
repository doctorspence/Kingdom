class_name AbilityCaster
extends Node
## Runs a player's class abilities: cooldowns, the class resource (Resolve,
## Oil (shown to players as "Mana"), Tally) and what each ability actually does. All numbers come from the
## AbilityData files; talents adjust them through modifiers.
##
## Abilities run on the caster's own machine. Heals, buffs, taunts and damage
## reach other players and enemies over the network (see Player and Enemy).

signal resource_changed(current: float, maximum: float)
signal ability_used(slot: int)
## Arcane Surge hook points (fire on EVERY machine that sees this player, owner and remote):
## the channel began (attach the hand charge, start the channel sound)...
signal surge_charge_started(a: AbilityData)
## ...and ended: released = true if the wave was fired, false if it was cancelled or fizzled.
signal surge_charge_ended(released: bool)
## The wave was fired (from = where it starts, dir = flat direction). Owner and remotes.
signal surge_released(from: Vector3, dir: Vector3, travel: float, width: float)

const AREA_SCENE := preload("res://game/classes/area_effect.gd")
const EMBER_SCRIPT := preload("res://game/classes/ember.gd")
const SNARE_SCRIPT := preload("res://game/classes/snare_trap.gd")
const STORM_SCRIPT := preload("res://game/classes/arrow_storm.gd")
const ARROW_SCRIPT := preload("res://game/items/arrow.gd")
const SHIELD_THROW_SCRIPT := preload("res://game/classes/shield_throw.gd")
const SURGE_WAVE_SCRIPT := preload("res://game/classes/arcane_surge_wave.gd")
const SURGE_CHARGE_SCRIPT := preload("res://game/classes/surge_charge.gd")
## Chest height (m above the feet) the surge starts from and aims along.
const SURGE_CHEST := 1.3

## Resolve fades this much per second out of combat; Oil refills this much per second.
const RESOLVE_FADE := 6.0
const OIL_REGEN := 2.5
const OIL_PER_HIT := 4.0
const RESOLVE_PER_BLOCK := 6.0
const RESOLVE_PER_HIT_TAKEN := 4.0
const TALLY_FADE_DELAY := 8.0
const OUT_OF_COMBAT_TIME := 6.0

var resource := 0.0
var cooldowns := {}  # ability id -> seconds left
var _cooldown_full := {}  # ability id -> how long that cooldown was from the start (talents shorten it)

var _since_combat := 99.0
var _since_tally := 99.0

@onready var player: Player = get_parent()


func _ready() -> void:
	surge_charge_started.connect(_on_surge_charge_started)
	surge_charge_ended.connect(_on_surge_charge_ended)


## The hand charge (orb, motes, light, gather / channel sounds) on whoever channels.
var _charge_fx: Node3D


func _on_surge_charge_started(a: AbilityData) -> void:
	if is_instance_valid(_charge_fx):
		_charge_fx.queue_free()
	var model := player.model
	if model == null:
		return
	_charge_fx = SURGE_CHARGE_SCRIPT.new()
	_charge_fx.call(&"setup", model)
	if a != null:
		_charge_fx.set(&"channel_time", a.cast_time)
	model.add_child(_charge_fx)


func _on_surge_charge_ended(released: bool) -> void:
	if is_instance_valid(_charge_fx):
		_charge_fx.call(&"finish", released)
	_charge_fx = null


func stats() -> CharacterStats:
	return player.stats


func abilities() -> Array[AbilityData]:
	return player.stats.abilities()


## Points in the skill that teaches this ability (it gains something at 5 and at 10).
func _rank(a: AbilityData) -> int:
	return stats().ability_rank(a)


func kind() -> ClassData.ResourceKind:
	return player.stats.class_data.resource_kind


## How much of an ability's cooldown is left, 1 (just used) to 0 (ready).
func cooldown_share(a: AbilityData) -> float:
	return clampf(cooldown_left(a) / maxf(float(_cooldown_full.get(a.id, a.cooldown)), 0.01), 0.0, 1.0)


func cooldown_left(a: AbilityData) -> float:
	return cooldowns.get(a.id, 0.0)


func refill() -> void:
	resource = stats().resource_max() if kind() == ClassData.ResourceKind.OIL else 0.0
	cooldowns.clear()
	_emit()


func _physics_process(delta: float) -> void:
	if not player.is_multiplayer_authority() or player.stats == null:
		return
	for id in cooldowns.keys():
		cooldowns[id] -= delta
		if cooldowns[id] <= 0.0:
			cooldowns.erase(id)
	_since_combat += delta
	_since_tally += delta
	match kind():
		ClassData.ResourceKind.RESOLVE:
			if _since_combat > OUT_OF_COMBAT_TIME and resource > 0.0:
				_set_resource(resource - RESOLVE_FADE * delta)
		ClassData.ResourceKind.OIL:
			if resource < stats().resource_max():
				_set_resource(resource + OIL_REGEN * stats().mod_mult("oil_regen_mult") * (1.0 + stats().intellect() / 100.0) * delta)
		ClassData.ResourceKind.TALLY:
			if resource > 0.0 and _since_tally > TALLY_FADE_DELAY + stats().mod_add("tally_fade_add"):
				_set_resource(0.0)
	_path_tick(delta)


func _set_resource(v: float) -> void:
	resource = clampf(v, 0.0, stats().resource_max())
	_emit()


func _emit() -> void:
	resource_changed.emit(resource, stats().resource_max())


# --- Hooks from the player ----------------------------------------------------

## You landed a melee hit (normal attacks and strike abilities).
func on_hit_landed(hit: HitInfo, heavy: bool) -> void:
	_since_combat = 0.0
	match kind():
		ClassData.ResourceKind.OIL:
			_set_resource(resource + OIL_PER_HIT)
		ClassData.ResourceKind.TALLY:
			_since_tally = 0.0
			var notches := 2.0 if (heavy or hit.is_crit) else 1.0
			if hit.is_riposte:
				notches = 3.0
			_set_resource(resource + notches)


func on_blocked() -> void:
	_since_combat = 0.0
	# Answer in Kind (Knight): the next blow after a block or deflect lands harder.
	if player.effects.has_mod(&"answer_stance"):
		_buff(player, &"answer_ready", 4.0, {"next_hit": 1.0 + player.effects.total("answer"), "label": "Answer"})
	if kind() == ClassData.ResourceKind.RESOLVE:
		_set_resource(resource + RESOLVE_PER_BLOCK)


## You killed something (the host says so: Player.killed_one): what the path skills give for it.
func on_kill() -> void:
	var share := stats().mod_add("kill_heal")
	if share > 0.0 and not player.is_dead():
		player.heal_from(player.max_health() * share, player.player_name)
	var longer := stats().mod_add("rage_on_kill")
	if longer > 0.0:
		for id: StringName in [&"battle_fury", &"red_mist"]:
			if player.effects.has_mod(id):
				player.effects.mods[id]["time"] += longer
	var sooner := stats().mod_add("vanish_on_kill")
	if sooner > 0.0 and cooldowns.has(&"ability_vanish"):
		cooldowns[&"ability_vanish"] -= sooner
	if stats().skill_rank(&"skill_throat_cut") >= 10:
		cooldowns.erase(&"ability_throat_cut")
	var slam := _path_ability(AbilityData.Kind.SLAM)
	if slam and _rank(slam) >= 10:
		cooldowns.erase(slam.id)


func on_hit_taken() -> void:
	_since_combat = 0.0
	if kind() == ClassData.ResourceKind.RESOLVE:
		_set_resource(resource + RESOLVE_PER_HIT_TAKEN)


# --- Using abilities ------------------------------------------------------------

## Why an ability can't be used right now ("" = it can).
func why_not(a: AbilityData) -> String:
	var locked := stats().ability_lock(a)
	if locked != "":
		return locked
	if cooldown_left(a) > 0.0:
		return "Not ready"
	if a.needs_shield and player.shield == null:
		return "Needs a shield"
	if a.needs_bow and not player.weapon.is_bow():
		return "Needs a bow"
	if a.needs_two_handed and (not player.weapon.two_handed or player.weapon.is_bow()):
		return "Needs a two-handed weapon"
	if kind() == ClassData.ResourceKind.TALLY:
		if a.kind == AbilityData.Kind.BEHEAD and resource < 1.0:
			return "Needs a notch"
	elif resource < a.cost:
		return "Not enough %s" % stats().class_data.resource_label
	return ""


func try_use(slot: int) -> bool:
	var list := abilities()
	if slot < 0 or slot >= list.size():
		return false
	var a := list[slot]
	var reason := why_not(a)
	if reason != "":
		CombatFx.word(player.global_position + Vector3.UP * 2.2, reason)
		return false
	if not player.can_start_ability():
		return false
	if a.kind == AbilityData.Kind.GHOST_LUNGE:
		ghost = _ghost_spot(9.0 if _rank(a) >= 5 else a.ability_range)
		if ghost.is_empty():
			CombatFx.word(player.global_position + Vector3.UP * 2.2, "No one in reach")
			return false
	if not a.pay_on_release:
		_pay(a)
		_start_cooldown(a)
	_since_combat = 0.0
	ability_used.emit(slot)
	if a.attack:
		player.start_ability_strike(a)
	else:
		player.start_cast(a)
	return true


## Talents shorten one ability's cooldown with "<name>_cooldown_mult"
## (the name is the ability id without "ability_"; Arcane Surge keeps the old
## "arcane_bolt" name so its talents still work).
func _start_cooldown(a: AbilityData) -> void:
	cooldowns[a.id] = a.cooldown * stats().mod_mult(String(a.id).trim_prefix("ability_") + "_cooldown_mult")
	_cooldown_full[a.id] = cooldowns[a.id]


## A pay-on-release ability (Arcane Surge) spends its Mana and starts its cooldown
## the moment it fires, not when it starts. False = it can't be paid now: fizzle.
func commit_cast(a: AbilityData) -> bool:
	if kind() != ClassData.ResourceKind.TALLY and resource < a.cost:
		return false
	_pay(a)
	_start_cooldown(a)
	_since_combat = 0.0
	return true


var _behead_notches := 0.0

func _pay(a: AbilityData) -> void:
	if kind() == ClassData.ResourceKind.TALLY:
		if a.kind == AbilityData.Kind.BEHEAD:
			_behead_notches = resource
			_set_resource(0.0)
		return
	_set_resource(resource - a.cost)


## Adjust a strike ability's hit before it's sent (damage, status, threat...).
func modify_strike_hit(a: AbilityData, hit: HitInfo, target: Node3D) -> void:
	hit.status = a.status
	hit.status_amount = a.status_amount
	hit.threat_mult *= a.threat_mult
	hit.knockdown_chance = a.knockdown_chance
	match a.kind:
		AbilityData.Kind.WHIRLWIND:
			hit.damage *= stats().mod_mult("whirlwind_damage_mult")
			if stats().mod_add("whirlwind_bleed") > 0.0:
				hit.status = Effects.Status.BLEED
				hit.status_amount = stats().mod_add("whirlwind_bleed")
		AbilityData.Kind.SHIELD_BASH:
			if stats().mod_add("shield_bash_bleed") > 0.0:
				hit.status = Effects.Status.BLEED
				hit.status_amount = stats().mod_add("shield_bash_bleed")
		AbilityData.Kind.HAMSTRING:
			hit.status_amount *= stats().mod_mult("hamstring_bleed_mult")
			hit.slow = a.value
			hit.slow_time = a.duration
		AbilityData.Kind.BEHEAD:
			var mult := 0.8 + 0.5 * _behead_notches
			var low: bool = target.has_method("health_ratio") and float(target.call(&"health_ratio")) < 0.3
			if low:
				mult *= 2.0 + stats().mod_add("behead_low_health_mult_add")
				var refund := stats().mod_add("behead_refund")
				if refund > 0.0:
					_set_resource(resource + refund)
			hit.damage *= mult
		AbilityData.Kind.VALIANT_STRIKE:
			hit.damage *= stats().mod_mult("valiant_strike_damage_mult")
			if _rank(a) >= 5 and _is_small(target):
				hit.knockdown_chance = 1.0
		AbilityData.Kind.SHIELD_SLAM:
			hit.damage *= stats().mod_mult("shield_slam_damage_mult")
			if _rank(a) >= 5:
				hit.stun = 1.0
		AbilityData.Kind.PITCH_ARROW, AbilityData.Kind.MULTI_FIRE, AbilityData.Kind.EXPLODE_ARROW, AbilityData.Kind.DISEASE_BOLT:
			hit.damage *= _damage_mod(a)
		AbilityData.Kind.COLD_ARROW:
			hit.damage *= _damage_mod(a)
			_chill(a, hit, target)
		AbilityData.Kind.SLAM, AbilityData.Kind.HARM_TOUCH:
			hit.damage *= _damage_mod(a)
			hit.through_guard = _rank(a) >= 5
		AbilityData.Kind.VENOM_ARROW:
			hit.status_amount += stats().mod_add("venom_arrow_poison_add")
		AbilityData.Kind.HEARTSEEKER:
			hit.damage *= stats().mod_mult("heartseeker_damage_mult")
			hit.through_guard = _rank(a) >= 5
		AbilityData.Kind.THROAT_CUT:
			hit.damage *= stats().mod_mult("throat_cut_damage_mult")
			if _rank(a) >= 5:
				hit.status_amount *= 2.0
			# From behind it is a killing cut (on top of the usual from-behind bonus).
			if target.has_method("is_flanked_by") and bool(target.call(&"is_flanked_by", player.global_position, player.tuning.flank_angle)):
				hit.damage *= 1.0 + a.value
		AbilityData.Kind.CLEAVE:
			hit.damage *= stats().mod_mult("cleave_damage_mult")
			if player.second_sweep():
				hit.damage *= 0.5
			if _rank(a) >= 10 and _is_small(target):
				hit.knockdown_chance = 1.0
			if stats().mod_add("cleave_bleed") > 0.0:
				hit.status = Effects.Status.BLEED
				hit.status_amount = stats().mod_add("cleave_bleed")


## The swing this ability makes at its present rank (Cyclone spins twice from rank 5).
func strike_version(a: AbilityData) -> AbilityData:
	if a.kind != AbilityData.Kind.CLEAVE or _rank(a) < 5:
		return a
	var b := a.duplicate() as AbilityData
	b.attack = a.attack.duplicate() as AttackData
	b.attack.extra_hits = PackedVector2Array([Vector2(0.9, 1.08)])
	b.attack.cancel_time = 1.12
	return b


## How many enemies one swing of it may hit.
func strike_limit(a: AbilityData) -> int:
	if a.kind == AbilityData.Kind.SHIELD_SLAM:
		return 3 if _rank(a) >= 10 else 1
	return 999


## How many enemies its arrow goes through (Heartseeker; Penetrating Arrows by luck).
func pierces(a: AbilityData) -> int:
	if a and a.kind == AbilityData.Kind.HEARTSEEKER and _rank(a) >= 10:
		return 1
	return 1 if randf() < stats().mod_add("arrow_pierce_add") else 0


## How an ability's arrow looks (arrow.gd).
func arrow_look(a: AbilityData) -> int:
	return ARROW_LOOKS.get(a.kind, 0) if a else 0


## Multi Fire: how many arrows leave the string.
func arrow_count(a: AbilityData) -> int:
	if a == null or a.kind != AbilityData.Kind.MULTI_FIRE:
		return 1
	return 7 if _rank(a) >= 10 else (5 if _rank(a) >= 5 else 3)


## Disease Bolt finds its own way from rank 10.
func arrow_seeks(a: AbilityData) -> bool:
	return a != null and a.kind == AbilityData.Kind.DISEASE_BOLT and _rank(a) >= 10


## An ability's own damage growth ("ability_slam" -> "slam_damage_mult").
func _damage_mod(a: AbilityData) -> float:
	return stats().mod_mult(String(a.id).trim_prefix("ability_") + "_damage_mult")


## Cold Arrow's bite: slower, and from rank 10 a smaller enemy can't move at all.
func _chill(a: AbilityData, hit: HitInfo, target: Node3D) -> void:
	hit.status = a.status
	hit.status_amount = a.status_amount
	hit.slow = a.value
	hit.slow_time = a.duration
	if _rank(a) >= 10 and _is_small(target):
		hit.slow = 0.95
		hit.slow_time = 2.0
		hit.stun = 2.0


## A strike ability landed for `dealt` damage: what else it does. Some build Tally per enemy.
func on_strike_hit(a: AbilityData, target: Node3D, dealt: float, poise: float) -> void:
	match a.kind:
		AbilityData.Kind.VALIANT_STRIKE:
			if _rank(a) >= 10:
				for e in player.splash_targets(target, _enemies_near(target.global_position, 2.5)):
					var hit := player.make_hit(dealt, poise)
					hit.origin = target.global_position
					hit.knockdown_chance = 1.0 if _is_small(e) else 0.0
					_send(e, hit)
		AbilityData.Kind.PITCH_ARROW, AbilityData.Kind.VENOM_ARROW, AbilityData.Kind.COLD_ARROW, AbilityData.Kind.EXPLODE_ARROW, AbilityData.Kind.DISEASE_BOLT:
			_arrow_bursts(a, target.global_position, dealt, target)
		AbilityData.Kind.HARM_TOUCH:
			if _rank(a) >= 10:
				player.heal_from(dealt / 3.0, player.player_name)
	if a.kind == AbilityData.Kind.HAMSTRING or a.kind == AbilityData.Kind.CLEAVE:
		_since_tally = 0.0
		_set_resource(resource + 1.0)


## An ability's arrow struck the ground or a wall.
func arrow_landed(a: AbilityData, at: Vector3) -> void:
	if arrow_look(a) > 0:
		_arrow_bursts(a, at, player.weapon_damage() * a.attack.damage_mult * _damage_mod(a), null)


## The special arrows, where they come down: burning, a burst, a chill, a patch of fire or poison.
func _arrow_bursts(a: AbilityData, at: Vector3, dealt: float, struck: Node3D) -> void:
	var rank := _rank(a)
	var floor_at := _ground_at(at, at)
	match a.kind:
		AbilityData.Kind.VENOM_ARROW, AbilityData.Kind.DISEASE_BOLT:
			if rank >= 5:
				_area(&"poison_cloud", floor_at, 5.0 if rank >= 10 and a.kind == AbilityData.Kind.VENOM_ARROW else 2.5, 6.0, 0.0, 12.0)
			return
		AbilityData.Kind.COLD_ARROW:
			if rank >= 5:
				_visual(&"frost_burst", at + Vector3.UP * 0.5, 2.5, 0.5)
				for e in _enemies_near(at, 2.5):
					if e != struck:
						var cold := player.make_hit(0.0, 0.0)
						_chill(a, cold, e)
						_send(e, cold)
			return
		AbilityData.Kind.EXPLODE_ARROW:
			var wide := 4.5 if rank >= 10 else a.radius
			_visual(&"ember_burst", at + Vector3.UP * 0.5, wide, 0.5, &"break_balance")
			for e in _enemies_near(at, wide):
				var blast := player.make_hit(0.0 if e == struck else dealt, 0.0 if e == struck else 25.0)
				blast.origin = at
				blast.knockdown_chance = 1.0 if rank >= 5 and _is_small(e) else 0.0
				if e != struck or blast.knockdown_chance > 0.0:
					_send(e, blast)
			return
	if struck:
		var lasts := a.duration * (2.0 if rank >= 10 else 1.0)
		struck.call(&"apply_effect", &"burning", lasts, {"burn": dealt * a.value / a.duration, "label": "Burning"})
	if rank >= 5:
		_area(&"fire_patch", floor_at, 2.0, 5.0, player.weapon_damage() * 0.15)


## Anything that isn't a boss or one of the big ones.
func _is_small(e: Node3D) -> bool:
	var foe := e as Enemy
	return foe != null and not foe.data.boss and foe.data.scale < 1.4


## Where Ghost Lunge would take you: {"foe", "to"}, or {} if nobody can be reached.
var ghost := {}

func _ghost_spot(reach: float) -> Dictionary:
	var p := player
	var foe := p.forward_target(reach)
	if foe == null:
		return {}
	var space := p.get_world_3d().direct_space_state
	var chest := foe.global_position + Vector3.UP
	if space.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP, chest, 1)):
		return {}  # a wall between
	var ahead: Vector3 = (foe.get(&"model") as CharacterModel).forward()
	var room := 0.8 + (float(foe.call(&"hit_radius")) if foe.has_method("hit_radius") else 0.4)
	for turn in [180.0, 135.0, -135.0, 90.0, -90.0]:  # its back, or as near to it as there is room
		var to := foe.global_position + ahead.rotated(Vector3.UP, deg_to_rad(turn)) * room
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, to + Vector3.UP, 1)):
			continue
		to = _ground_at(to, Vector3.INF)
		if to.is_finite() and absf(to.y - foe.global_position.y) < 1.0:
			return {"foe": foe, "to": to}
	return {}


## The end of a Knight's Charge: from rank 10 it floors everyone close by.
func charge_ended(a: AbilityData, already: Array[Node]) -> void:
	if _rank(a) < 10:
		return
	for e in _enemies_near(player.global_position, 3.0):
		if not e in already:
			var hit := player.make_hit(player.weapon_damage() * 0.5, a.value)
			hit.knockdown_chance = a.knockdown_chance
			_send(e, hit)
	_visual(&"bellow", player.global_position, 3.0, 0.4)


## The moment a cast ability takes effect.
func cast_effect(a: AbilityData) -> void:
	var p := player
	var power := a.power * stats().ability_power()
	match a.kind:
		AbilityData.Kind.CHALLENGE:
			var t := p.forward_target(a.ability_range)
			if t:
				_taunt(t, a.duration + stats().mod_add("challenge_duration_add"))
				CombatFx.word(t.global_position + Vector3.UP * 2.6, "Challenged!")
			else:
				CombatFx.word(p.global_position + Vector3.UP * 2.2, "No target")
		AbilityData.Kind.RALLYING_BELLOW:
			var r := a.radius * stats().mod_mult("bellow_radius_mult")
			for e in _enemies_near(p.global_position, r):
				_taunt(e, a.duration)
			for ally in _allies_near(p.global_position, r):
				_buff(ally, &"rallied", 6.0, {"damage_taken": 1.0 - a.value, "label": "Rallied"})
			_visual(&"bellow", p.global_position, r, 0.6)
		AbilityData.Kind.UNBROKEN:
			_buff(p, &"unbroken", a.duration + stats().mod_add("unbroken_duration_add"),
					{"damage_taken": 1.0 - a.value, "min_health": true, "label": "Unbroken"})
			var refill := stats().mod_add("unbroken_stamina_refill")
			if refill > 0.0:
				p.restore_stamina(refill)
		AbilityData.Kind.KINDLE:
			var range_m := a.ability_range * stats().mod_mult("kindle_range_mult")
			var target := p.aim_point(range_m)
			var ember: Node3D = EMBER_SCRIPT.new()
			ember.set(&"caster", self)
			ember.set(&"heal", power * stats().mod_mult("kindle_heal_mult"))
			ember.set(&"damage", a.value * stats().ability_power() * stats().mod_mult("kindle_enemy_damage_mult"))
			ember.set(&"radius", a.radius * stats().mod_mult("kindle_radius_mult"))
			ember.set(&"from", p.global_position + Vector3.UP * 1.6 + p.model.forward() * 0.4)
			ember.set(&"to", target)
			ember.set(&"owned", true)
			CombatFx.world().add_child(ember)
			_net_ember.rpc(ember.get(&"from"), target)
		AbilityData.Kind.VIGIL_LANTERN:
			_area(&"vigil", p.aim_point(a.ability_range), a.radius, a.duration + stats().mod_add("vigil_duration_add"), power)
		AbilityData.Kind.SNUFF:
			_area(&"snuff", p.aim_point(a.ability_range), a.radius, a.duration, stats().mod_add("snuff_heal") * stats().ability_power())
		AbilityData.Kind.FLARE:
			var r2 := a.radius * stats().mod_mult("flare_radius_mult")
			for e in _enemies_near(p.global_position, r2):
				var to := e.global_position - p.global_position
				to.y = 0.0
				if to.length() < 1.0 or p.model.forward().angle_to(to) < deg_to_rad(70.0):
					_strike(e, 0.0, a.value, Effects.Status.NONE, 0.0, 1.0)
			_scale_threat(0.5)
			_visual(&"flare", p.global_position + Vector3.UP * 1.4 + p.model.forward() * 1.0, r2, 0.35)
		AbilityData.Kind.BEACON:
			_area(&"beacon", p.aim_point(a.ability_range), a.radius, a.duration * stats().mod_mult("beacon_delay_mult"), power)
		AbilityData.Kind.PYRE:
			_area(&"pyre", p.global_position, a.radius, a.duration, power * stats().mod_mult("pyre_regen_mult"), a.value)
		AbilityData.Kind.FEINT:
			_scale_threat(1.0 - (a.value + stats().mod_add("feint_threat_drop_add")))
			_buff(p, &"feint", 3.0, {"guaranteed_crit": true, "label": "Feint"})
		AbilityData.Kind.RED_MIST:
			_buff(p, &"red_mist", a.duration + stats().mod_add("red_mist_duration_add"),
					{"stamina_cost": 0.5, "lifesteal": 0.05, "damage_taken": 1.0 if _rank(a) >= 10 else 1.15,
					"no_stagger": _rank(a) >= 5, "label": "Red Mist"})
		AbilityData.Kind.ANSWER_IN_KIND:
			var stance := 11.0 if _rank(a) >= 5 else a.duration
			if _rank(a) >= 10:
				for ally in _allies_near(p.global_position, 8.0):
					if ally != p:
						_buff(ally, &"answer_guard", stance, {"damage_taken": 0.9, "label": "Guarded"})
			_buff(p, &"answer_stance", stance,
					{"damage_taken": 1.0 - a.value, "answer": a.power + stats().mod_add("answer_in_kind_bonus_add"), "label": "Answer in Kind"})
			_visual(&"bellow", p.global_position, 1.6, 0.4, &"resolve")
		AbilityData.Kind.WAR_CRY:
			var carry := 12.0 if _rank(a) >= 5 else a.radius
			var rally := stats().mod_add("war_cry_rally")
			if rally > 0.0:
				for ally in _allies_near(p.global_position, carry):
					_buff(ally, &"rally", a.duration, {"damage_dealt": 1.0 + rally, "label": "Rally"})
			for e in _enemies_near(p.global_position, carry):
				e.call(&"apply_effect", &"war_cry", a.duration, {"damage_dealt": 1.0 - a.value,
						"damage_taken": 1.0 + a.power + stats().mod_add("war_cry_fear_add"), "label": "Shaken"})
				var shout := p.make_hit(0.0, 14.0)
				shout.stun = 0.5 if _rank(a) >= 10 and _is_small(e) else 0.0
				_send(e, shout)
				CombatFx.word(e.global_position + Vector3.UP * 2.6, "Shaken!")
			_visual(&"bellow", p.global_position, carry, 0.6, &"roar")
		AbilityData.Kind.GROUND_BREAKER:
			var wide := 5.0 if _rank(a) >= 5 else a.radius
			for e in _enemies_near(p.global_position, wide):
				var hit := p.make_hit(p.weapon_damage() * a.power * stats().mod_mult("ground_breaker_damage_mult"), a.value)
				hit.stun = 1.2 if _rank(a) >= 10 else 0.0
				hit.hit_stop = 0.1
				p.add_skill_status(hit)
				_send(e, hit)
				_since_tally = 0.0
				_set_resource(resource + 1.0)
			p.camera_rig.add_shake(0.6)
			_visual(&"bellow", p.global_position + Vector3.DOWN * 0.6, wide, 0.5, &"break_balance")
		AbilityData.Kind.ANCESTRAL_CALL:
			var called: Array[Player] = _allies_near(p.global_position, a.radius) if _rank(a) >= 5 else ([p] as Array[Player])
			for ally in called:
				_buff(ally, &"ancestral_call", a.duration + stats().mod_add("ancestral_call_duration_add"), {"damage_dealt": 1.0 + a.power,
						"attack_speed": 1.0 + a.value, "no_stagger": _rank(a) >= 10, "label": "Ancestral Call"})
			_visual(&"bellow", p.global_position, a.radius if _rank(a) >= 5 else 2.5, 0.6, &"roar")
		AbilityData.Kind.HAMMER_OF_WRATH:
			_hammer_falls(a)
		AbilityData.Kind.HEALING:
			var share := a.power + stats().mod_add("healing_add")
			heal_player(p, p.max_health() * share)
			if _rank(a) >= 5:
				for ally in _allies_near(p.global_position, 12.0 if _rank(a) >= 10 else 6.0):
					if ally != p:
						heal_player(ally, ally.max_health() * share)
			_visual(&"mend", p.global_position, 0.95, 0.5, &"mend")
		AbilityData.Kind.BLINDING_LIGHT:
			var bright := 12.0 if _rank(a) >= 10 else a.radius
			for e in _enemies_near(p.global_position, bright):
				var flash := p.make_hit(0.0, 10.0)
				flash.stun = a.power + stats().mod_add("blinding_light_time_add")
				_send(e, flash)
				if _rank(a) >= 5:
					e.call(&"apply_effect", &"blinded", a.duration, {"damage_dealt": 1.0 - a.value, "label": "Blinded"})
			_visual(&"flare", p.global_position + Vector3.UP * 1.6, bright, 0.45)
		AbilityData.Kind.ENTANGLE:
			_entangle(a)
		AbilityData.Kind.ENGULFING_DARKNESS:
			_engulf(a)
		AbilityData.Kind.DISEASE_TRAIL:
			_since_trail = 99.0
			_buff(p, &"disease_trail", a.duration + stats().mod_add("disease_trail_duration_add"),
					{"move": 1.15 if _rank(a) >= 10 else 1.0, "label": "Disease Trail"})
		AbilityData.Kind.DISEASE_SHIELD:
			_since_fumes = 99.0
			_buff(p, &"disease_shield", a.duration + stats().mod_add("disease_shield_duration_add"),
					{"damage_taken": 0.85 if _rank(a) >= 10 else 1.0, "label": "Disease Shield"})
		AbilityData.Kind.GHOST_LUNGE:
			_ghost_blow(a)
		AbilityData.Kind.HUNTERS_SNARE:
			_set_snare(a)
		AbilityData.Kind.ARROW_STORM:
			_start_storm(p.aim_point(a.ability_range), 6.0 if _rank(a) >= 5 else a.radius, 6.0 if _rank(a) >= 10 else a.duration,
					p.weapon_damage() * a.power * stats().mod_mult("arrow_storm_damage_mult"), a.value)
		AbilityData.Kind.VANISH:
			_scale_threat(0.0)
			_buff(p, &"vanished", a.duration + stats().mod_add("vanish_duration_add"),
					{"hidden": true, "guaranteed_crit": true, "move": 1.25 if _rank(a) >= 5 else 1.0, "label": "Vanished"})
			if _rank(a) >= 10:
				for ally in _allies_near(p.global_position, 6.0):
					if ally != p:
						_buff(ally, &"shadowed", 3.0, {"hidden": true, "label": "Hidden"})
						for e in get_tree().get_nodes_in_group(&"enemies"):
							e.call(&"scale_threat", ally.get_multiplayer_authority(), 0.0)
			_visual(&"smoke", p.global_position, 1.8, 0.9, &"throw")
		AbilityData.Kind.FAN_OF_KNIVES:
			_throw_knives(a)
		AbilityData.Kind.HOLD_THE_LINE:
			_buff(p, &"hold_line", a.duration, {"block_all": true, "label": "Holding the line"})
		AbilityData.Kind.BATTLE_FURY:
			_buff(p, &"battle_fury", a.duration + stats().mod_add("battle_fury_duration_add"),
					{"damage_dealt": 1.0 + a.value + stats().mod_add("battle_fury_damage_add"),
					"attack_speed": 1.0 + a.power, "label": "Battle Fury"})
			_visual(&"bellow", p.global_position, 2.0, 0.4, &"fury")
		AbilityData.Kind.IRON_RESOLVE:
			_buff(p, &"iron_resolve", a.duration + stats().mod_add("iron_resolve_duration_add"),
					{"damage_taken": 1.0 - clampf(a.value + stats().mod_add("iron_resolve_reduction_add"), 0.0, 0.8),
					"poise_taken": 1.0 - a.power, "label": "Iron Resolve"})
			_visual(&"bellow", p.global_position, 2.0, 0.4, &"resolve")
		AbilityData.Kind.SHIELD_THROW:
			_throw_shield(a)
		AbilityData.Kind.ARCANE_SURGE:
			_release_surge(a)
		AbilityData.Kind.MEND:
			_mend(a)
		AbilityData.Kind.HEX:
			var victim := p.forward_target(a.ability_range)
			if victim and victim.has_method("apply_effect"):
				victim.call(&"apply_effect", &"hex", a.duration + stats().mod_add("hex_duration_add"),
						{"damage_dealt": 1.0 - a.power, "damage_taken": 1.0 + a.value + stats().mod_add("hex_vuln_add"), "label": "Hexed"})
				CombatFx.word(victim.global_position + Vector3.UP * 2.6, "Hexed!")
				_visual(&"hex", victim.global_position, 0.95, 0.7, &"hex")
			else:
				CombatFx.word(p.global_position + Vector3.UP * 2.2, "No target")


## Hold the Line: allies right behind you take less damage (called every frame while holding).
func hold_line_cover(a: AbilityData) -> void:
	var p := player
	var reduction := a.value + stats().mod_add("hold_line_ally_reduction_add")
	for ally in _allies_near(p.global_position, 3.5):
		if ally == p:
			continue
		var to := ally.global_position - p.global_position
		to.y = 0.0
		if p.model.forward().dot(to.normalized()) < -0.3:
			_buff(ally, &"covered", 0.4, {"damage_taken": 1.0 - reduction, "label": "Covered"})


## Shoulder Charge / Lunge: hit enemies you run into.
func dash_hit(a: AbilityData, already: Array[Node]) -> void:
	var p := player
	for e in _enemies_near(p.global_position + p.model.forward() * 0.8, 1.4):
		if e in already:
			continue
		already.append(e)
		match a.kind:
			AbilityData.Kind.SHOULDER_CHARGE:
				_strike(e, a.power, a.value, Effects.Status.NONE, 0.0, a.threat_mult)
			AbilityData.Kind.KNIGHTS_CHARGE:
				var hit := p.make_hit(p.weapon_damage() * a.power * stats().mod_mult("knights_charge_damage_mult"), a.value)
				hit.knockdown_chance = a.knockdown_chance
				hit.hit_stop = 0.12
				_send(e, hit)
				p.camera_rig.add_shake(0.3)
				Audio.sfx(&"shield_bash", e.global_position)
			AbilityData.Kind.LUNGE:
				var bleed := stats().mod_add("lunge_bleed")
				_strike(e, p.weapon_damage() * a.power, p.weapon.poise_damage,
						Effects.Status.BLEED if bleed > 0.0 else Effects.Status.NONE, bleed, 1.0)


# --- Helpers that reach across the network ----------------------------------------

func _strike(e: Node3D, damage: float, poise: float, status: Effects.Status, status_amount: float, threat_mult: float, positional := false, hexed_bonus := 0.0) -> void:
	var hit := player.make_hit(damage, poise)
	hit.status = status
	hit.status_amount = status_amount
	hit.threat_mult *= threat_mult
	hit.hexed_bonus = hexed_bonus
	if positional:
		# Thrown and fired abilities get the sneak attack and from-behind bonuses too.
		var sneak := player.is_sneak_target(e)
		hit.damage *= player.position_bonus(e, hit, sneak)
	_send(e, hit)


## A finished hit on its way to an enemy.
func _send(e: Node3D, hit: HitInfo) -> void:
	e.call(&"receive_hit", hit)


func _taunt(e: Node3D, duration: float) -> void:
	if e.has_method("taunt"):
		e.call(&"taunt", multiplayer.get_unique_id(), duration)


## Lower (or raise) this player's threat on every enemy.
func _scale_threat(mult: float) -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.call(&"scale_threat", multiplayer.get_unique_id(), mult)


## Give a buff/debuff to a player (works for friends on other machines).
func _buff(ally: Player, id: StringName, duration: float, values: Dictionary) -> void:
	ally.apply_effect(id, duration, values)


## Heal a player (works for friends on other machines). Lamplighter heals on
## yourself are weaker (passive).
func heal_player(ally: Player, amount: float) -> void:
	if ally == player:
		amount *= stats().mod_mult("self_heal_mult") + stats().mod_add("self_heal_mult_add")
	ally.heal_from(amount, player.player_name)
	Net.report_heal(ally.get_multiplayer_authority(), amount)


func _area(area_kind: StringName, where: Vector3, radius: float, duration: float, power: float, extra := 0.0) -> void:
	var area: Node3D = AREA_SCENE.new()
	area.set(&"kind", area_kind)
	area.set(&"radius", radius)
	area.set(&"duration", duration)
	area.set(&"power", power)
	area.set(&"extra", extra)
	area.set(&"caster", self)
	area.set(&"owned", true)
	CombatFx.world().add_child(area)
	area.global_position = where
	_net_area.rpc(area_kind, where, radius, duration)


func _visual(visual_kind: StringName, where: Vector3, radius: float, duration: float, cue := &"") -> void:
	CombatFx.burst_visual(visual_kind, where, radius, duration)
	if cue != &"":
		Audio.sfx(cue, where)
	_net_visual.rpc(visual_kind, where, radius, duration, cue)


func _enemies_near(where: Vector3, radius: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Node3D
		if e and e.call(&"can_be_locked") and e.global_position.distance_to(where) <= radius + 0.4:
			out.append(e)
	return out


func _allies_near(where: Vector3, radius: float) -> Array[Player]:
	var out: Array[Player] = []
	for n in get_tree().get_nodes_in_group(&"player"):
		var a := n as Player
		if a and not a.is_dead() and a.global_position.distance_to(where) <= radius:
			out.append(a)
	return out


func allies_in(where: Vector3, radius: float) -> Array[Player]:
	return _allies_near(where, radius)


func enemies_in(where: Vector3, radius: float) -> Array[Node3D]:
	return _enemies_near(where, radius)


func poison_enemy(e: Node3D, amount: float) -> void:
	_strike(e, 0.0, 0.0, Effects.Status.POISON, amount, 1.0)


func strike_enemy(e: Node3D, damage: float) -> void:
	_strike(e, damage, 0.0, Effects.Status.NONE, 0.0, 1.0)


## A direct hit from a thrown or fired ability.
func strike(e: Node3D, damage: float, poise: float, threat_mult: float, hexed_bonus := 0.0) -> void:
	_strike(e, damage, poise, Effects.Status.NONE, 0.0, threat_mult, true, hexed_bonus)


# --- Primary class abilities ---------------------------------------------------------

## Shield Throw: the shield flies at your target (or straight ahead) and returns.
func _throw_shield(a: AbilityData) -> void:
	var p := player
	var t := p.forward_target(a.ability_range)
	var dir := p.model.forward()
	if t:
		dir = t.global_position - p.global_position
		dir.y = 0.0
		dir = dir.normalized()
		p.model.face_instantly(dir)
	var dist := a.ability_range * stats().mod_mult("shield_throw_range_mult")
	var from := p.global_position + Vector3.UP * 1.2 + dir * 0.6
	var disc: Node3D = SHIELD_THROW_SCRIPT.new()
	disc.set(&"caster", self)
	disc.set(&"follow", p)
	disc.set(&"owned", true)
	disc.set(&"direction", dir)
	disc.set(&"max_distance", dist)
	disc.set(&"damage", p.weapon_damage() * a.power * stats().mod_mult("shield_throw_damage_mult"))
	disc.set(&"poise", a.value)
	disc.set(&"threat_mult", a.threat_mult)
	CombatFx.world().add_child(disc)
	disc.global_position = from
	# While it's away your shield doesn't block (see Player.receive_hit).
	_buff(p, &"shield_away", dist / 26.0 + dist / 30.0 + 0.4, {"shield_away": true})
	_net_shield_throw.rpc(from, dir, dist)


## The shield came home.
func shield_returned() -> void:
	player.effects.remove_mod(&"shield_away")


# --- The Martial paths ---------------------------------------------------------------

const ARROW_LOOKS := {AbilityData.Kind.PITCH_ARROW: 1, AbilityData.Kind.VENOM_ARROW: 2, AbilityData.Kind.COLD_ARROW: 3,
		AbilityData.Kind.EXPLODE_ARROW: 4, AbilityData.Kind.DISEASE_BOLT: 5}

var _since_bless := 0.0
var _since_trail := 0.0
var _since_fumes := 0.0


## What the path's skills do all the time: Bind Wound, Blessed, Disease Trail, Disease Shield.
func _path_tick(delta: float) -> void:
	var p := player
	if stats().subclass == null or p.is_dead():
		return
	var mending := stats().mod_add("health_regen_add")  # a share of your health every 10 s
	if mending > 0.0 and p.health < p.max_health() and p.state != Player.State.DOWNED:
		p.health = minf(p.max_health(), p.health + p.max_health() * mending * delta / 10.0)
		p.health_changed.emit(p.health, p.max_health())
	_since_bless += delta
	if _since_bless >= 1.0:
		_since_bless = 0.0
		var blessing := stats().mod_add("blessed_add")
		if blessing > 0.0:
			for ally in _allies_near(p.global_position, 8.0):
				_buff(ally, &"blessed", 1.6, {"damage_dealt": 1.0 + blessing, "damage_taken": 1.0 - blessing})
	_since_trail += delta
	if _since_trail >= 0.8 and p.effects.has_mod(&"disease_trail"):
		var trail := _path_ability(AbilityData.Kind.DISEASE_TRAIL)
		_since_trail = 0.0
		if trail:
			_area(&"poison_cloud", _ground_at(p.global_position, p.global_position), trail.radius * (1.5 if _rank(trail) >= 5 else 1.0), 5.0, 0.0, trail.value)
	_since_fumes += delta
	if _since_fumes >= 1.0 and p.effects.has_mod(&"disease_shield"):
		var fumes := _path_ability(AbilityData.Kind.DISEASE_SHIELD)
		_since_fumes = 0.0
		if fumes:
			var wide := 4.5 if _rank(fumes) >= 5 else fumes.radius
			_visual(&"fumes", p.global_position, wide, 0.9)
			for e in _enemies_near(p.global_position, wide):
				_strike(e, p.weapon_damage() * fumes.power, 0.0, Effects.Status.POISON, fumes.value * 2.0, 1.0)


func _path_ability(what: AbilityData.Kind) -> AbilityData:
	for a in stats().abilities():
		if a.kind == what:
			return a
	return null


## Riposte: a blow that landed on you may land on whoever struck it too.
func on_struck(hit: HitInfo) -> void:
	var foe := hit.attacker as Enemy
	if foe == null or foe.global_position.distance_to(player.global_position) > 5.0:
		return
	if randf() < stats().mod_add("riposte_chance_add"):
		CombatFx.word(player.global_position + Vector3.UP * 2.2, "Riposte!")
		_strike(foe, hit.damage, 8.0, Effects.Status.NONE, 0.0, 1.0)


## The enemy an ability falls on, with a word if there is none.
func _victim(a: AbilityData) -> Node3D:
	var foe := player.forward_target(a.ability_range)
	if foe == null:
		CombatFx.word(player.global_position + Vector3.UP * 2.2, "No target")
	return foe


func _hammer_falls(a: AbilityData) -> void:
	var foe := _victim(a)
	if foe == null:
		return
	var at := foe.global_position
	var wide := 3.0 if _rank(a) >= 10 else 0.0
	_visual(&"hammer", at, 1.0, 0.7, &"break_balance")
	for e: Node3D in ([foe] if wide == 0.0 else _enemies_near(at, wide)):
		var hit := player.make_hit(player.weapon_damage() * a.power * _damage_mod(a), a.value)
		hit.stun = 1.2 if _rank(a) >= 5 else 0.0
		hit.hit_stop = 0.1
		_send(e, hit)
	player.camera_rig.add_shake(0.35)


## Roots hold an enemy where it stands, and from rank 5 the ones beside it.
func _entangle(a: AbilityData) -> void:
	var foe := _victim(a)
	if foe == null:
		return
	var wide := 5.0 if _rank(a) >= 10 else (3.0 if _rank(a) >= 5 else 0.0)
	var time := a.duration + stats().mod_add("entangle_time_add")
	for e: Node3D in ([foe] if wide == 0.0 else _enemies_near(foe.global_position, wide)):
		var hit := player.make_hit(0.0, 0.0)
		hit.slow = a.value * (0.4 if e is Enemy and (e as Enemy).data.boss else 1.0)
		hit.slow_time = time
		CombatFx.word(e.global_position + Vector3.UP * 2.6, "Entangled!")
		_send(e, hit)
		_area(&"roots", _ground_at(e.global_position, e.global_position), 0.8, time, 0.0)


func _engulf(a: AbilityData) -> void:
	var foe := _victim(a)
	if foe == null:
		return
	var wide := 4.0 if _rank(a) >= 10 else a.radius
	var dealt := player.weapon_damage() * a.power * _damage_mod(a)
	_visual(&"smoke", foe.global_position, wide, 1.2, &"hex")
	for e in _enemies_near(foe.global_position, wide):
		var hit := player.make_hit(dealt, 12.0)
		hit.stun = 1.5 if _rank(a) >= 5 else 0.0
		_send(e, hit)
		e.call(&"apply_effect", &"engulfed", a.duration, {"burn": dealt / a.duration, "damage_dealt": 1.0 - a.value, "label": "Engulfed"})

## The traps you have lying out: number -> trap (one, two from rank 5).
var _snares := {}
var _snare_no := 0
## The newest trap still lying there, or null.
var _snare: Node3D:
	get:
		return _snares.get(_snare_no) if is_instance_valid(_snares.get(_snare_no)) else null


## Hunter's Snare: laid just ahead of you. One too many and the oldest goes.
func _set_snare(a: AbilityData) -> void:
	var lying := _snares.keys().filter(func(k: int) -> bool:
		return is_instance_valid(_snares[k]) and not bool(_snares[k].get(&"_sprung")))
	while lying.size() >= (2 if _rank(a) >= 5 else 1):
		var oldest: int = lying.pop_front()
		_net_snare_gone(oldest)
		_net_snare_gone.rpc(oldest)
	var p := player
	var at := _ground_at(p.global_position + p.model.forward() * 1.2, p.global_position)
	_net_snare(at, a.duration, _snare_no + 1)
	_snare.set(&"owned", true)
	_snare.set(&"ability", a)
	Audio.sfx(&"shield_clack", at, -6.0)
	_net_snare.rpc(at, a.duration, _snare_no)


## The floor under a spot (within a step or two), or `otherwise`.
func _ground_at(at: Vector3, otherwise: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * 2.5, 1)
	var ground := player.get_world_3d().direct_space_state.intersect_ray(q)
	return ground.position if ground else otherwise


## Something stepped in (the owner's trap only).
func snare_sprung(trap: Node3D, e: Node3D, a: AbilityData) -> void:
	var no: int = _snares.find_key(trap)
	_net_snare_sprung(no)
	_net_snare_sprung.rpc(no)
	var caught: Array[Node3D] = [e]
	if _rank(a) >= 10:
		for near in _enemies_near(trap.global_position, 2.0):
			if near != e:
				caught.append(near)
	for foe: Node3D in caught:
		var hit := player.make_hit(player.weapon_damage() * a.power, 20.0)
		hit.origin = trap.global_position
		hit.status = a.status
		hit.status_amount = a.status_amount
		hit.slow = a.value
		hit.slow_time = 3.0 + stats().mod_add("hunters_snare_hold_add")
		if foe is Enemy and (foe as Enemy).data.boss:
			hit.slow *= 0.4  # too big to hold: it only drags the trap along
		CombatFx.word(foe.global_position + Vector3.UP * 2.6, "Snared!")
		_send(foe, hit)


func _start_storm(at: Vector3, radius: float, duration: float, damage: float, poise: float) -> void:
	var storm := _place_storm(at, radius, duration)
	storm.set(&"owned", true)
	storm.set(&"damage", damage)
	storm.set(&"poise", poise)
	_net_storm.rpc(at, radius, duration)


func _place_storm(at: Vector3, radius: float, duration: float) -> Node3D:
	var storm: Node3D = STORM_SCRIPT.new()
	storm.set(&"caster", self)
	storm.set(&"radius", radius)
	storm.set(&"duration", duration)
	CombatFx.world().add_child(storm)
	storm.global_position = at
	return storm


func storm_hit(e: Node3D, damage: float, poise: float) -> void:
	_strike(e, damage, poise, Effects.Status.NONE, 0.0, 1.0)


## Ghost Lunge: you stand at its back (Player._state_cast took you there); strike.
func _ghost_blow(a: AbilityData) -> void:
	var p := player
	var foe: Node3D = ghost.get("foe") if is_instance_valid(ghost.get("foe")) else null
	if foe and foe.global_position.distance_to(p.global_position) < 3.0:
		var hit := p.make_hit(p.weapon_damage() * a.power * stats().mod_mult("ghost_lunge_damage_mult"), a.value)
		hit.hit_stop = 0.09
		p.add_skill_status(hit)
		_aimed_blow(foe, hit, p.effects.any("guaranteed_crit"))
	if _rank(a) < 10:
		p.reveal()


## Send a hit with the sneak attack, from-behind and sure-critical bonuses.
func _aimed_blow(e: Node3D, hit: HitInfo, sure: bool) -> void:
	var sneak := player.is_sneak_target(e)
	if sure and not sneak and not hit.is_crit:  # (a sneak attack has its own, bigger bonus)
		hit.is_crit = true
		hit.damage *= player.weapon.crit_multiplier + stats().mod_add("crit_damage_add")
	hit.damage *= player.position_bonus(e, hit, sneak)
	_send(e, hit)


## Fan of Knives: every enemy in the wedge ahead that isn't behind a wall, or behind
## another enemy (until the knives go through them).
func _throw_knives(a: AbilityData) -> void:
	var p := player
	var from := p.global_position + Vector3.UP * 1.3
	var ahead := p.model.forward()
	var space := p.get_world_3d().direct_space_state
	var sure := p.effects.any("guaranteed_crit")  # thrown out of Vanish: every knife is a critical
	var half_angle := 180.0 if _rank(a) >= 5 else a.radius
	var foes := _enemies_near(p.global_position, a.ability_range)
	foes.sort_custom(func(x: Node3D, y: Node3D) -> bool:
		return x.global_position.distance_squared_to(from) < y.global_position.distance_squared_to(from))
	var in_the_way: Array[Vector3] = []
	for e in foes:
		var to := e.global_position - p.global_position
		to.y = 0.0
		if to.length() > 1.0 and rad_to_deg(ahead.angle_to(to)) > half_angle:
			continue
		if _rank(a) < 10 and in_the_way.any(func(v: Vector3) -> bool:
				return v.dot(to) > 0.0 and v.cross(to.normalized()).length() < 0.35):
			continue
		in_the_way.append(to)
		var q := PhysicsRayQueryParameters3D.create(from, e.global_position + Vector3.UP * 1.2, 1)
		if space.intersect_ray(q):
			continue
		var hit := p.make_hit(p.weapon_damage() * a.power * stats().mod_mult("fan_of_knives_damage_mult"), 8.0)
		hit.status = a.status
		hit.status_amount = a.status_amount
		p.add_skill_status(hit)
		_aimed_blow(e, hit, sure)
	p.reveal()
	_show_knives(from, ahead, a.ability_range, half_angle)
	_net_knives.rpc(from, ahead, a.ability_range, half_angle)


func _show_knives(from: Vector3, ahead: Vector3, reach: float, half_angle: float) -> void:
	Audio.sfx(&"throw", from)
	for i in 7:
		var dir := ahead.rotated(Vector3.UP, deg_to_rad(lerpf(-half_angle, half_angle, i / 6.0) * 0.9))
		var knife: Node3D = ARROW_SCRIPT.new()
		knife.set(&"direction", dir)
		knife.set(&"speed", 30.0)
		knife.set(&"max_range", reach * 0.7)
		knife.set(&"knife", true)
		CombatFx.world().add_child(knife)
		knife.global_position = from + dir * 0.5


@rpc("authority", "call_remote", "reliable")
func _net_snare(at: Vector3, life: float, no: int) -> void:
	for k in _snares.keys():
		if not is_instance_valid(_snares[k]):
			_snares.erase(k)
	var trap: Node3D = SNARE_SCRIPT.new()
	trap.set(&"caster", self)
	trap.set(&"life", life)
	CombatFx.world().add_child(trap)
	trap.global_position = at
	_snare_no = no
	_snares[no] = trap


@rpc("authority", "call_remote", "reliable")
func _net_snare_sprung(no: int) -> void:
	if is_instance_valid(_snares.get(no)):
		(_snares[no] as Node3D).call(&"spring")


@rpc("authority", "call_remote", "reliable")
func _net_snare_gone(no: int) -> void:
	if is_instance_valid(_snares.get(no)):
		(_snares[no] as Node3D).queue_free()
	_snares.erase(no)


@rpc("authority", "call_remote", "reliable")
func _net_storm(at: Vector3, radius: float, duration: float) -> void:
	_place_storm(at, radius, duration)


@rpc("authority", "call_remote", "unreliable")
func _net_knives(from: Vector3, ahead: Vector3, reach: float, half_angle: float) -> void:
	_show_knives(from, ahead, reach, half_angle)


# --- Arcane Surge ------------------------------------------------------------------
# A channel (cast_time) that ends in a wide wave. Mana and cooldown are paid only at
# the release (AbilityData.pay_on_release). Interrupts (stagger, guard break, roll,
# down, death) reach cast_interrupted() through Player._set_state: no wave, no cost.

## True from the start of the channel until it releases or is cancelled.
var _surging := false
var _surge_target: Node3D


## Called by Player.start_cast for every cast ability.
func cast_begun(a: AbilityData) -> void:
	if a.kind != AbilityData.Kind.ARCANE_SURGE:
		return
	_surging = true
	# Aim: face the lock-on / best enemy ahead, else keep facing where you are.
	_surge_target = player.forward_target(a.ability_range)
	if _surge_target:
		var to := _surge_target.global_position - player.global_position
		to.y = 0.0
		if to.length() > 0.1:
			player.model.face_instantly(to)
	surge_charge_started.emit(a)
	_net_surge_begin.rpc()


## The channel was broken before the release (called by Player._set_state when the
## CAST state ends; harmless if nothing is being channelled).
func cast_interrupted() -> void:
	if not _surging:
		return
	_surging = false
	_surge_target = null
	surge_charge_ended.emit(false)
	_net_surge_cancel.rpc()


## The release: pay, then send the wave. A cast that can't be paid fizzles.
func _release_surge(a: AbilityData) -> void:
	var p := player
	if not _surging:
		return
	_surging = false
	if not commit_cast(a):
		_surge_target = null
		surge_charge_ended.emit(false)
		_net_surge_cancel.rpc()
		CombatFx.word(p.global_position + Vector3.UP * 2.2, "Not enough %s" % stats().class_data.resource_label)
		return
	# Fix the direction now (flat). Turn a little toward the target if it is still valid.
	var dir := p.model.forward()
	if _surge_target and is_instance_valid(_surge_target) and _surge_target.call(&"can_be_locked") \
			and _surge_target.global_position.distance_to(p.global_position) <= a.ability_range + 2.0:
		dir = _surge_target.global_position - p.global_position
		p.model.face_instantly(dir)
	_surge_target = null
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var chest := p.global_position + Vector3.UP * SURGE_CHEST
	var travel := _surge_travel(chest, dir, a.ability_range)
	var mult := stats().ability_power() * stats().mod_mult("arcane_bolt_damage_mult")
	var wave := _spawn_surge_wave(chest, dir, travel, a.radius, a.spread, true)
	wave.set(&"primary_damage", a.power * mult)
	wave.set(&"secondary_damage", a.value * mult)
	wave.set(&"max_targets", a.max_targets)
	wave.set(&"hexed_bonus", a.hexed_bonus)
	if p.camera_rig:
		p.camera_rig.add_shake(0.25)
	surge_charge_ended.emit(true)
	surge_released.emit(chest, dir, travel, a.radius)
	_net_surge_release.rpc(chest, dir, travel, a.radius, a.spread)


## How far the wave goes: the range, or up to the first solid wall (world layer).
func _surge_travel(from: Vector3, dir: Vector3, reach: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * reach, 1)
	q.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		return maxf(0.0, from.distance_to(hit.position) - 0.1)
	return reach


func _spawn_surge_wave(from: Vector3, dir: Vector3, travel: float, width: float, spread: float, owned: bool) -> Node3D:
	var wave: Node3D = SURGE_WAVE_SCRIPT.new()
	wave.set(&"caster", self)
	wave.set(&"owned", owned)
	wave.set(&"origin", from)
	wave.set(&"direction", dir)
	wave.set(&"travel", travel)
	wave.set(&"width", width)
	wave.set(&"spread", spread)
	CombatFx.world().add_child(wave)
	return wave


## Mend: heals the friend in front of you, or yourself if nobody is.
func _mend(a: AbilityData) -> void:
	var p := player
	var amount := a.power * stats().ability_power() * stats().mod_mult("mend_heal_mult")
	var best: Player
	var best_angle := 40.0
	for ally in _allies_near(p.global_position, a.ability_range):
		if ally == p or ally.state == Player.State.DOWNED:
			continue
		var to := ally.global_position - p.global_position
		to.y = 0.0
		var angle := rad_to_deg(p.model.forward().angle_to(to))
		if angle < best_angle:
			best_angle = angle
			best = ally
	if best:
		heal_player(best, amount)
		_visual(&"mend", best.global_position, 0.95, 0.5, &"mend")
	else:
		p.heal_from(amount, p.player_name)  # no self-heal penalty for Mend
		_visual(&"mend", p.global_position, 0.95, 0.5, &"mend")


# --- What other players see -------------------------------------------------------

@rpc("authority", "call_remote", "unreliable")
func _net_ember(from: Vector3, to: Vector3) -> void:
	var ember: Node3D = EMBER_SCRIPT.new()
	ember.set(&"from", from)
	ember.set(&"to", to)
	ember.set(&"owned", false)
	CombatFx.world().add_child(ember)


@rpc("authority", "call_remote", "reliable")
func _net_shield_throw(from: Vector3, dir: Vector3, dist: float) -> void:
	var disc: Node3D = SHIELD_THROW_SCRIPT.new()
	disc.set(&"follow", player)
	disc.set(&"owned", false)
	disc.set(&"direction", dir)
	disc.set(&"max_distance", dist)
	CombatFx.world().add_child(disc)
	disc.global_position = from


## Other machines: the channel started (show the hand charge on this player's model).
@rpc("authority", "call_remote", "reliable")
func _net_surge_begin() -> void:
	var a: AbilityData = null
	if player.stats != null:
		for x in abilities():
			if x.kind == AbilityData.Kind.ARCANE_SURGE:
				a = x
	surge_charge_started.emit(a)


## Other machines: the wave was released (visual copy only, it does no damage).
@rpc("authority", "call_remote", "reliable")
func _net_surge_release(from: Vector3, dir: Vector3, travel: float, width: float, spread: float) -> void:
	_spawn_surge_wave(from, dir, travel, width, spread, false)
	surge_charge_ended.emit(true)
	surge_released.emit(from, dir, travel, width)


## Other machines: the channel was interrupted or fizzled.
@rpc("authority", "call_remote", "reliable")
func _net_surge_cancel() -> void:
	surge_charge_ended.emit(false)


@rpc("authority", "call_remote", "reliable")
func _net_area(area_kind: StringName, where: Vector3, radius: float, duration: float) -> void:
	var area: Node3D = AREA_SCENE.new()
	area.set(&"kind", area_kind)
	area.set(&"radius", radius)
	area.set(&"duration", duration)
	area.set(&"owned", false)
	CombatFx.world().add_child(area)
	area.global_position = where


@rpc("authority", "call_remote", "unreliable")
func _net_visual(visual_kind: StringName, where: Vector3, radius: float, duration: float, cue := &"") -> void:
	CombatFx.burst_visual(visual_kind, where, radius, duration)
	if cue != &"":
		Audio.sfx(cue, where)
