class_name HitInfo
extends RefCounted
## Everything about one hit, passed from the attacker to whoever gets hit.
## The one being hit decides what happened and returns a Result.

## No enemy blow on a player is worth more than this before the player's armor and guard, with
## every boost counted: fury, night, grip (owner, 2026-12-27, for the current enemies and bosses).
const MAX_ENEMY_BLOW := 75.0

enum Result { IGNORED, HIT, BLOCKED, PARRIED, DODGED, KILLED }

const BladeTrace := preload("res://game/combat/gore/blade_trace.gd")

var attacker: Node3D
var attack: AttackData
var damage := 0.0
var poise_damage := 0.0
var is_crit := false
var is_riposte := false
## Where the blow came from (for blocking direction and blood spray).
var origin := Vector3.ZERO
var parryable := true
var unblockable := false
var hit_stop := 0.05
## Status buildup this hit adds (bleed, poison, frost).
var status := Effects.Status.NONE
var status_amount := 0.0
## Threat multiplier (the Bulwark makes 2.5×).
var threat_mult := 1.0
## Slow the target (0.3 = 30% slower) for slow_time seconds.
var slow := 0.0
var slow_time := 0.0
## Attacker's level (for the armor formula).
var attacker_level := 1
## Extra damage if the target is Hexed (0.15 = +15%). Applied by the host (Hex lives there).
var hexed_bonus := 0.0
## A second status from the attacker's own skills, when the blow already carries another kind
## (Envenom's poison on a blade that bleeds).
var skill_status := Effects.Status.NONE
var skill_status_amount := 0.0
## Damage multiplier if the target is bleeding, for a friend's hits: only the host knows who bleeds.
var bleeding_mult := 1.0
## Where the weapon really met the body (HitInfo.trace): the spot, the way it was moving, the way
## the edge lay, and the part of the body, for blood and for what a killing blow takes off.
## point stays INF when nothing is known (a spell, a burst): the chest is used.
var point := Vector3.INF
var dir := Vector3.ZERO
var blade := Vector3.ZERO
var edge := 0  # BladeTrace.Edge
var part := &""
var along := 0.5
var more := []
## Seconds until the blade is there, after any hit-stop: blood and cuts wait for it.
var wait := 0.0
## Chance (0-1) to knock the target down (Shield Bash). Rolled by the host.
var knockdown_chance := 0.0
## Seconds it leaves an enemy reeling (bosses shrug it off).
var stun := 0.0
## Shields and raised guards don't stop it (Heartseeker).
var through_guard := false


## Packed into a Dictionary to send over the network.
func to_dict() -> Dictionary:
	return {"d": damage, "p": poise_damage, "c": is_crit, "r": is_riposte, "o": origin,
			"hs": hit_stop, "s": status, "sa": status_amount, "t": threat_mult,
			"sl": slow, "st": slow_time, "l": attacker_level, "hx": hexed_bonus, "s2": skill_status, "s2a": skill_status_amount, "bm": bleeding_mult, "kd": knockdown_chance, "sn": stun, "tg": through_guard,
			"pt": point, "dr": dir, "bl": blade, "ed": edge, "pa": part, "al": along, "mo": more, "wa": wait}


static func from_dict(d: Dictionary) -> HitInfo:
	var h := HitInfo.new()
	h.damage = d.get("d", 0.0)
	h.poise_damage = d.get("p", 0.0)
	h.is_crit = d.get("c", false)
	h.is_riposte = d.get("r", false)
	h.origin = d.get("o", Vector3.ZERO)
	h.hit_stop = d.get("hs", 0.05)
	h.status = d.get("s", Effects.Status.NONE)
	h.status_amount = d.get("sa", 0.0)
	h.threat_mult = d.get("t", 1.0)
	h.slow = d.get("sl", 0.0)
	h.slow_time = d.get("st", 0.0)
	h.attacker_level = d.get("l", 1)
	h.hexed_bonus = d.get("hx", 0.0)
	h.skill_status = d.get("s2", Effects.Status.NONE)
	h.skill_status_amount = d.get("s2a", 0.0)
	h.bleeding_mult = d.get("bm", 1.0)
	h.knockdown_chance = d.get("kd", 0.0)
	h.stun = d.get("sn", 0.0)
	h.through_guard = d.get("tg", false)
	h.point = d.get("pt", Vector3.INF)
	h.dir = d.get("dr", Vector3.ZERO)
	h.blade = d.get("bl", Vector3.ZERO)
	h.edge = d.get("ed", 0)
	h.part = d.get("pa", &"")
	h.along = d.get("al", 0.5)
	h.more = d.get("mo", [])
	h.wait = d.get("wa", 0.0)
	return h


## Work out where this swing lands on `victim` (BladeTrace). `t` = the attack's clip time.
func trace(attacker_model: CharacterModel, a: AttackData, t: float, victim: CharacterModel) -> void:
	_landed(BladeTrace.trace(attacker_model, a, t, victim))


## The same for something that flew there: an arrow at `at`, going `way`.
func trace_shot(at: Vector3, way: Vector3, victim: CharacterModel) -> void:
	_landed(BladeTrace.shot(at, way, victim))


func _landed(r: Dictionary) -> void:
	if r.is_empty():
		return
	point = r.point
	dir = r.dir
	blade = r.blade
	edge = r.edge
	part = r.part
	along = r.along
	more = r.more
	wait = r.wait


## Armor against blows that land on a PLAYER (DESIGN.md 5.12): armor² ÷ (armor² + K²),
## K = 35 + 3 × attacker level, capped at 55%. Armor matters, but a player always bleeds.
static func player_armor_reduction(armor: float, attacker_level: int) -> float:
	var a := maxf(armor, 0.0)
	var k := 90.0 + 2.0 * attacker_level
	return clampf(a / (a + k), 0.0, 0.6)


## Armor reduction for blows that land on enemies (DESIGN.md 5.12): armor ÷ (armor + 60 + 15 × attacker level), max 75%.
static func armor_reduction(armor: float, attacker_level: int) -> float:
	return clampf(armor / (armor + 60.0 + 15.0 * attacker_level), 0.0, 0.75)
