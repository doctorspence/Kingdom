class_name AttackRunner
extends RefCounted
## Plays one attack: advances its clock, keeps the animation in sync, switches
## to the follow-through animation, and says when the weapon can hit.
## Shared by players and enemies.

var attack: AttackData
var t := 0.0
var previous := 0.0
var sweep := false
var _blade: Node3D
var _length := 0.0
var _previous_tip := Vector3.INF
const Blade := preload("res://game/combat/gore/blade_trace.gd")
var hit_targets: Array[Node] = []
## Extra slow-down of the wind-up for this one swing (enemies' delayed swings: below 1 = held longer).
var windup_scale := 1.0
## Each combo hit can strike the same target again.
var _last_window := -1

var _model: CharacterModel
var _in_recovery := false


func start(a: AttackData, model: CharacterModel, clip := &"", heavy := false) -> void:
	attack = a
	_model = model
	t = 0.0
	previous = 0.0
	sweep = false
	_previous_tip = Vector3.INF
	_blade = model._hand_items.get("r") as Node3D
	_length = Blade._blade_length(_blade) if is_instance_valid(_blade) else 0.0
	windup_scale = 1.0
	_in_recovery = false
	hit_targets.clear()
	_last_window = -1
	model.learn_swing(a, clip, heavy)
	model.play(clip if clip != &"" else a.anim, 0.08, a.anim_speed, true)


## Advance by `delta` real seconds. `extra_mult` slows or freezes it (charging, hit-stop).
func step(delta: float, extra_mult := 1.0) -> void:
	var mult := extra_mult
	if t < attack.windup_until:
		mult *= attack.windup_speed_mult * windup_scale
	var speed := attack.anim_speed * mult
	previous = t
	t += delta * speed
	_model.set_speed(speed)
	if not _in_recovery and attack.recovery_anim != &"" and t >= _model.anim_length(attack.anim):
		_in_recovery = true
		_model.play(attack.recovery_anim, 0.06, speed, true)
		_model.seek(t - _model.anim_length(attack.anim))


func in_hit_window() -> bool:
	return _window() >= 0


## Which hit moment we're in (0 = the main one, 1+ = extra combo hits), or -1.
func _window() -> int:
	if t >= attack.hit_start and (t <= attack.hit_end or previous < attack.hit_start):
		return 0
	for i in attack.extra_hits.size():
		var w := attack.extra_hits[i]
		if t >= w.x and (t <= w.y or previous < w.x):
			return i + 1
	return -1


func past(time: float) -> bool:
	return t >= time


func done() -> bool:
	return t >= attack.end_time


## Forward speed (m/s) from the attack's lunge right now.
func lunge_speed() -> float:
	var span := attack.lunge_end - attack.lunge_start
	if span <= 0.0 or t < attack.lunge_start or t > attack.lunge_end:
		return 0.0
	return attack.lunge_distance / (span / attack.anim_speed)


func edge_kind() -> int:
	return Blade.edge_of(_blade.scene_file_path) if is_instance_valid(_blade) else Blade.Edge.NONE


## Integrate displacement in clip space. A paused windup contributes no motion.
func drive(dt: float) -> float:
	var a := attack
	if dt <= 0.0 or a.lunge_end <= a.lunge_start:
		return 0.0
	var before := smoothstep(a.lunge_start, a.lunge_end, previous)
	var after := smoothstep(a.lunge_start, a.lunge_end, t)
	return a.lunge_distance * (after - before) / dt


static func clear_path(source: Node3D, target: Node3D) -> bool:
	var chest := Vector3.UP * 1.1
	var ray := PhysicsRayQueryParameters3D.create(source.global_position + chest, target.global_position + chest, 1)
	return source.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Test the visible shaft and its swept tip against a vertical capsule.
## Authored reach remains available around mid-swing for short/offset models.
func _touches(target: Node3D, radius: float, tip: Vector3, w: int) -> bool:
	if not tip.is_finite() or attack.arc_degrees >= 300.0:
		return true
	var low := target.global_position + Vector3.UP * radius
	var high := low + Vector3.UP * maxf(0.25, 1.8 - 2.0 * radius)
	for start in [_blade.global_position, _previous_tip]:
		if not start.is_finite():
			continue
		var pair := Geometry3D.get_closest_points_between_segments(start, tip, low, high)
		if pair[0].distance_to(pair[1]) <= radius + 0.12:
			return true
	var span := Vector2(attack.hit_start, attack.hit_end) if w == 0 else attack.extra_hits[w - 1]
	return t >= lerpf(span.x, span.y, 0.45)


func find_new_targets(attacker: Node3D, forward: Vector3, group: StringName) -> Array[Node3D]:
	var result: Array[Node3D] = []
	var w := _window()
	if w < 0:
		return result
	var tip := Vector3.INF
	if sweep and is_instance_valid(_blade) and _blade.get_parent() is BoneAttachment3D:
		tip = _blade.global_transform * (Vector3.UP * _length)
	if w != _last_window:
		_previous_tip = Vector3.INF
		_last_window = w
		hit_targets.clear()
	for n in attacker.get_tree().get_nodes_in_group(group):
		var target := n as Node3D
		if target == null or target == attacker or hit_targets.has(target):
			continue
		if not target.has_method("receive_hit"):
			continue
		var radius: float = target.call("hit_radius") if target.has_method("hit_radius") else 0.4
		var to := target.global_position - attacker.global_position
		if absf(to.y) > 2.0:
			continue
		to.y = 0.0
		var dist := to.length()
		if dist > attack.reach + radius:
			continue
		if dist > radius and rad_to_deg(forward.angle_to(to)) > attack.arc_degrees * 0.5:
			continue
		if sweep and not _touches(target, radius, tip, w):
			continue
		if not clear_path(attacker, target):
			continue
		hit_targets.append(target)
		result.append(target)
	_previous_tip = tip
	return result
