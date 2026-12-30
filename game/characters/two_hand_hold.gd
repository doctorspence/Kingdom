extends "res://game/characters/weapon_guard.gd"
## Keeps both hands on a long weapon all the time (WeaponData.both_hands_always: The Executioner's
## Axe), on top of any animation; the clips swing every weapon with the right hand alone.
##
## Standing and moving, the axe is carried slanted across the body. In an attack, a roll or a flinch the
## right hand goes where the clip takes it and the left is brought onto the haft below; when the left
## arm can't reach, the whole grip is drawn in toward it. The left hand lets go only for things
## that need it (LET_GO), and when the weapon isn't in the hand (a ladder, death).
## Purely visual: it runs from the clip every machine already shares, and hits don't come from the hands.

## The right hand takes the haft WeaponData.hands_choke up from the weapon's own grip point, the left hands_apart below it.
## (right, up, forward) from the point between the shoulders, as in weapon_guard.gd.
const CARRY := {"grip": Vector3(0.13, -0.40, 0.31), "blade": Vector3(-0.38, 0.86, 0.34)}
const CARRY_CLIPS: Array[StringName] = [&"Idle", &"Sword_Idle", &"Walk", &"Jog_Fwd", &"Sprint", &"Crouch_Idle",
		&"Crouch_Fwd", &"Jump_Start", &"Jump", &"Jump_Land",
		&"ual2/Melee_Hook_Rec"]
## The sprinting swing is a punch: past this many seconds (its blow is over at 0.32) it would take a long shaft through the hips and
## chest, so the weapon comes back to the carry instead.
const HOOK := &"ual2/Melee_Hook"
const HOOK_OVER := 0.34
## Eating and drinking, doors and levers, throws and spells, falling dead.
const LET_GO := ["Consume", "Interact", "Death", "Knock", "Spell", "Throw", "Surge", "PickUp"]
const TAKE_SPEED := 9.0    # per second: the left hand back onto the haft
const CARRY_IN := 6.0      # per second: from a swing into the carry
const CARRY_OUT := 14.0    # ... and out of it, into a swing

var _carry := 0.0
var _left := 0.0
## How far the left hand ended up from the haft (0 = on it), and whether it should be there. For the tests.
var miss := 0.0
var holding := false


func setup_hold(skeleton: Skeleton3D, model: Node3D) -> bool:
	_model = model
	for side in ["l", "r"]:
		var arm: Array = []
		for n in ["upperarm_", "lowerarm_", "hand_"]:
			var b := skeleton.find_bone(n + side)
			if b < 0:
				return false
			arm.append(b)
		_arms[side] = arm
	return true


func _process_modification_with_delta(delta: float) -> void:
	holding = false
	on_haft = Vector2.ZERO
	var skeleton := get_skeleton()
	if skeleton == null or _model == null or not _model.get(&"both_hands") or not _model.call(&"is_gripping", "r"):
		_carry = 0.0
		_left = 0.0
		return
	var clip := String(_model.call(&"current_anim"))
	_left = move_toward(_left, 0.0 if _lets_go(clip) else 1.0, delta * TAKE_SPEED)
	var carrying := StringName(clip) in CARRY_CLIPS or (StringName(clip) == HOOK and float(_model.call(&"anim_time")) > HOOK_OVER)
	_carry = move_toward(_carry, 1.0 if carrying else 0.0, delta * (CARRY_IN if carrying else CARRY_OUT))

	var to_skel := skeleton.global_basis.orthonormalized().inverse()
	var up := (to_skel * Vector3.UP).normalized()
	var forward := to_skel * _model.global_basis.z
	forward = (forward - up * forward.dot(up)).normalized()
	var right := forward.cross(up).normalized()
	var frame := Basis(right, up, forward)
	var shoulder := skeleton.get_bone_global_pose(_arms["l"][0]).origin
	if _carry > 0.001:
		var mid := (shoulder + skeleton.get_bone_global_pose(_arms["r"][0]).origin) * 0.5
		_hold(skeleton, "r", mid + frame * (CARRY.grip as Vector3), (frame * (CARRY.blade as Vector3)).normalized(),
				(right - up * 0.8).normalized(), forward, smoothstep(0.0, 1.0, _carry))
	if _left <= 0.001:
		return
	var w := smoothstep(0.0, 1.0, _left)
	on_haft = Vector2(w, float(_model.get(&"hands_apart")))
	var pole := (-right - up * 0.8).normalized()
	var arm := _length("l", skeleton) * 0.985
	# out of the left arm's reach: draw the right hand, and the weapon with it, toward the left shoulder
	for i in 16:
		var over := _wrist_at(skeleton, shoulder) - shoulder
		if over.length() <= arm:
			break
		_shift_right(skeleton, -over.normalized() * (over.length() - arm + 0.004) * w)
	var axis := _axis(skeleton)
	var point := _point(skeleton)
	_hold(skeleton, "l", point, axis, pole, _across(point - shoulder, axis), w)
	if w < 1.0:
		return
	# whatever is left (the wrist turns with the forearm, at full stretch): bring the haft to the hand
	for i in 4:
		var gap := skeleton.get_bone_global_pose(_arms["l"][2]) * GripPose.GRIP - point
		if gap.length() < 0.003:
			break
		_shift_right(skeleton, gap)
		point = _point(skeleton)
		_hold(skeleton, "l", point, axis, pole, _across(point - shoulder, axis), 1.0)
	holding = true
	miss = (skeleton.get_bone_global_pose(_arms["l"][2]) * GripPose.GRIP).distance_to(point)


## Moves the right hand, and the weapon in it, without turning it.
func _shift_right(skeleton: Skeleton3D, by: Vector3) -> void:
	var hand := skeleton.get_bone_global_pose(_arms["r"][2])
	var elbow := skeleton.get_bone_global_pose(_arms["r"][1]).origin
	var top := skeleton.get_bone_global_pose(_arms["r"][0]).origin
	_reach(skeleton, _arms["r"], hand.origin + by, elbow - (top + hand.origin) * 0.5, 1.0)
	var moved := skeleton.get_bone_global_pose(_arms["r"][2])
	moved.basis = hand.basis
	skeleton.set_bone_global_pose(_arms["r"][2], moved)


static func _lets_go(clip: String) -> bool:
	for word: String in LET_GO:
		if clip.contains(word):
			return true
	return false


## True while the left hand is on the haft (the fingers close: CharacterModel.is_gripping).
func has_left() -> bool:
	return _left > 0.5


## The haft's direction, toward the head, and the point on it the left hand holds.
func _axis(skeleton: Skeleton3D) -> Vector3:
	return skeleton.get_bone_global_pose(_arms["r"][2]).basis.z.normalized()


func _point(skeleton: Skeleton3D) -> Vector3:
	return skeleton.get_bone_global_pose(_arms["r"][2]) * Vector3(-GripPose.GRIP.x, GripPose.GRIP.y, GripPose.GRIP.z) \
			- _axis(skeleton) * float(_model.get(&"hands_apart"))


## Where the left wrist has to be for the fingers to close round that point.
func _wrist_at(skeleton: Skeleton3D, shoulder: Vector3) -> Vector3:
	var axis := _axis(skeleton)
	var point := _point(skeleton)
	var y := _across(point - shoulder, axis)
	return point - Basis(y.cross(axis).normalized(), y, axis) * GripPose.GRIP


static func _across(v: Vector3, axis: Vector3) -> Vector3:
	var y := v - axis * v.dot(axis)
	return y.normalized() if y.length() > 0.001 else axis.cross(Vector3.RIGHT).normalized()


func _length(side: String, skeleton: Skeleton3D) -> float:
	var a := skeleton.get_bone_global_pose(_arms[side][0]).origin
	var b := skeleton.get_bone_global_pose(_arms[side][1]).origin
	return a.distance_to(b) + b.distance_to(skeleton.get_bone_global_pose(_arms[side][2]).origin)
