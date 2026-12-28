class_name WeaponData
extends Resource
## A weapon type and its moveset. Files live in data/weapons/.

## Permanent ID used by saves and the network. Never change it.
@export var id := &"weapon_unnamed"
@export var display_name := "Weapon"
@export var visual_scene: PackedScene
@export var damage := 20.0
@export var poise_damage := 12.0
@export_range(0.0, 1.0) var crit_chance := 0.05
@export var crit_multiplier := 1.5
## Damage multiplier for the first blow on an enemy that hasn't noticed you (a
## sneak attack). Daggers 3.0, two-handers 1.5. It replaces the crit multiplier.
@export var sneak_multiplier := 2.0
## Share of damage stopped when you block with this weapon (no shield).
@export_range(0.0, 1.0) var block_reduction := 0.6
## Damage bonus per stat point = scaling ÷ 100 (DESIGN.md 5.12).
@export var scaling_strength := 0.5
@export var scaling_agility := 0.5
@export var scaling_intellect := 0.0
## Two-handed weapons can't be used with a shield.
@export var two_handed := false
## Both hands stay on the handle all the time, not just in the guard (game/characters/two_hand_hold.gd).
@export var both_hands_always := false
## ... the right hand that far above the weapon's own grip point, and the left that far below the right (metres).
@export var hands_choke := 0.08
@export var hands_apart := 0.2
## Status buildup on every hit (axes: bleed).
@export var status := Effects.Status.NONE
@export var status_amount := 0.0
## Ignores this share of the target's armor (maces).
@export_range(0.0, 1.0) var armor_pierce := 0.0

@export_group("Moveset")
## Light attack combo, in order. The last one loops back to the first.
@export var light_combo: Array[AttackData] = []
@export var heavy: AttackData
## Extra damage for a fully charged heavy attack.
@export var heavy_charge_bonus := 0.5
## Seconds of holding to fully charge.
@export var heavy_charge_time := 0.6
@export var running_attack: AttackData
@export var rolling_attack: AttackData
@export var riposte: AttackData

@export_group("Extra moves (optional; made from the basic attacks when left empty)")
@export var jump_light: AttackData
@export var jump_heavy: AttackData
## Falling attack from a height: lands with a heavy blow around you.
@export var plunge: AttackData
## Light attack right out of a raised guard.
@export var guard_counter: AttackData
@export var running_heavy: AttackData
@export var rolling_heavy: AttackData
## Light attack right after a backstep.
@export var backstep_attack: AttackData

@export_group("Handling")
@export_range(0.6, 1.4) var tempo := 1.0
@export_range(0.5, 1.6) var drive := 1.0
@export_range(0.5, 1.6) var impact := 1.0
@export_range(0.4, 1.5) var tracking := 1.0

var _variants := {}


## One of the extra moves: the one set in the data file, or one made from the
## basic light and heavy attacks (stronger, longer reach, more stamina).
func move(kind: StringName) -> AttackData:
	var explicit: AttackData = get(kind) if kind != &"running_light" else null
	if explicit:
		return explicit
	if _variants.has(kind):
		return _variants[kind]
	var light: AttackData = light_combo[0] if not light_combo.is_empty() else null
	var made: AttackData
	match kind:
		&"jump_light":
			made = _make(light, 1.15, 1.2, 1.2, 0.2)
			# A straight overhead chop (OverheadChop drives the arm; blow at 0.27 s).
			_downward(made, &"cut/Jump_Chop", 0.2, 0.32, 0.55, 0.75, 1.0)
		&"jump_heavy":
			made = _make(heavy, 1.3, 1.4, 1.15, 0.2)
			# A two-handed overhead slam that lands in a crouch.
			_downward(made, &"cut/Jump_Slam", 0.34, 0.5, 0.95, 1.15, 1.0)
		&"plunge":
			made = _make(heavy, 2.2, 2.5, 1.0, 0.9)
			if made:
				# The slam again: held overhead while falling, brought down on landing.
				_downward(made, &"cut/Jump_Slam", 0.34, 0.5, 0.95, 1.15, 1.0)
				made.arc_degrees = 360.0
				made.lunge_distance = 0.0
				made.stamina_cost = 30.0
		&"guard_counter":
			made = _make(heavy, 1.4, 1.8, 0.8, 0.3)
		&"running_light":
			# Sprinting light: the weapon's running attack, but sword-style dashes become a
			# lunging hook-slash (Melee_Hook), so it isn't the dash you also roll into.
			# The player's sprint carries you into it (Player._try_sprint_attack, which
			# also sets its stamina cost). Fists, bows and staffs keep their own.
			if running_attack:
				made = running_attack.duplicate() as AttackData
				if made.projectile_speed <= 0.0 and made.anim == &"ual2/Sword_Dash":
					_sprint_swing(made, &"ual2/Melee_Hook", &"ual2/Melee_Hook_Rec", 0.16, 0.32, 0.7, 1.0)
					made.lunge_distance = 0.6  # the run carries you; no extra jolt on top
					made.arc_degrees = maxf(made.arc_degrees, 110.0)
				made.display_name = "Sprinting light"
		&"running_heavy":
			# Sprinting heavy: spin round into a low lunging sweep (cut/Sprint_Spin, the
			# middle of the heavy combo, so not the jump slam); a wide, committed blow with
			# a long recovery. No dedicated sprint-attack animation exists yet (ART_NEEDS.md).
			# The player's sprint carries into it (Player._try_sprint_attack); its stamina
			# cost is set there too. Bows and staffs keep their shot.
			made = _make(heavy, 1.35, 1.6, 1.0, 0.3)
			if made and made.projectile_speed <= 0.0:
				_sprint_swing(made, &"cut/Sprint_Spin", &"", 0.28, 0.45, 0.95, 0.9)
				made.display_name = "Sprinting heavy"
				made.arc_degrees = maxf(made.arc_degrees, 160.0)  # a sweep
				made.lunge_distance = 0.8
				made.hit_stop = maxf(made.hit_stop, 0.12)
			elif made:
				made.lunge_distance += 1.2
		&"rolling_heavy":
			made = _make(heavy, 1.25, 1.3, 1.1, 0.2)
			if made:
				made.lunge_distance += 0.6
		&"backstep_attack":
			made = _make(light, 1.2, 1.2, 1.1, 0.4)
			if made:
				made.lunge_distance += 1.0
				made.arc_degrees = minf(made.arc_degrees, 70.0)
	_variants[kind] = made
	return made


## A bow or crossbow: its basic attack is a shot.
func is_bow() -> bool:
	return not light_combo.is_empty() and light_combo[0].projectile_speed > 0.0 and scaling_intellect <= 0.0


func is_heavy(a: AttackData) -> bool:
	return a != null and (a == heavy or kind_is_heavy(a))


func kind_is_heavy(a: AttackData) -> bool:
	for k in [&"jump_heavy", &"plunge", &"guard_counter", &"running_heavy", &"rolling_heavy"]:
		if _variants.get(k) == a or get(k) == a:
			return true
	return false


## Swap a jump move's swing for a downward one (melee only; bows keep their shot).
## Times are in the new animation's seconds.
func _downward(a: AttackData, anim_name: StringName, hit_start: float, hit_end: float, cancel: float, end: float, speed: float) -> void:
	if a == null or a.projectile_speed > 0.0:
		return
	a.anim = anim_name
	a.recovery_anim = &""
	a.anim_speed = speed
	a.windup_until = 0.0
	a.windup_speed_mult = 1.0
	a.hit_start = hit_start
	a.hit_end = hit_end
	a.chain_time = cancel
	a.cancel_time = cancel
	a.end_time = end
	a.extra_hits = PackedVector2Array()
	a.arc_degrees = minf(a.arc_degrees, 100.0)  # a downward blow hits what's in front
	a.lunge_start = 0.0
	a.lunge_end = hit_start


## Swap a sprinting attack's swing (melee only). It never chains or cancels early: the
## recovery always plays. Times are in the new animation's seconds.
func _sprint_swing(a: AttackData, anim_name: StringName, recovery: StringName, hit_start: float, hit_end: float, end: float, speed: float) -> void:
	a.anim = anim_name
	a.recovery_anim = recovery
	a.anim_speed = speed
	a.windup_until = 0.0
	a.windup_speed_mult = 1.0
	a.hit_start = hit_start
	a.hit_end = hit_end
	a.chain_time = end
	a.cancel_time = end
	a.end_time = end
	a.extra_hits = PackedVector2Array()
	a.lunge_start = 0.0
	a.lunge_end = hit_start


func _make(base: AttackData, damage: float, poise: float, stamina: float, reach_bonus: float) -> AttackData:
	if base == null:
		return null
	var a := base.duplicate() as AttackData
	a.display_name = base.display_name
	a.damage_mult = base.damage_mult * damage
	a.poise_mult = base.poise_mult * poise
	a.stamina_cost = base.stamina_cost * stamina
	a.reach = base.reach + reach_bonus
	return a
