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
## The right hand is the upper one, so the head leans out over the right shoulder and the butt comes to the left hand in front of the belt:
## leaning the other way the left forearm would have to go through the belly.
const CARRY := {"grip": Vector3(0.16, -0.35, 0.41), "blade": Vector3(0.36, 0.86, 0.22)}
const CARRY_CLIPS: Array[StringName] = [&"Idle", &"Sword_Idle", &"Walk", &"Jog_Fwd", &"Sprint", &"Crouch_Idle",
		&"Crouch_Fwd", &"Jump_Start", &"Jump", &"Jump_Land",
		&"ual2/Melee_Hook_Rec", &"Hit_Chest"]
## The clips end every swing with one arm hanging at the right hip, where the left can't follow except through the belly. So once a blow is
## spent (seconds into its clip) the weapon comes back to the carry instead. The sprinting swing is a punch, over at 0.32.
const SPENT := {&"ual2/Melee_Hook": 0.34, &"ual2/Sword_Regular_A_Rec": 0.30, &"ual2/Sword_Regular_B_Rec": 0.18, &"ual2/Sword_Regular_C": 1.35,
	&"ual2/Sword_Dash": 0.75, &"Sword_Attack": 0.90, &"cut/Jump_Chop": 0.5, &"cut/High_Cut": 0.9, &"cut/Jump_Slam": 1.05}
## A shove: the weapon held as in the carry, pushed out this far in front (metres) and back.
const SHOVE := &"ual2/Shield_OneShot"
const SHOVE_OUT := 0.16
## Eating and drinking, doors and levers, throws and spells, falling dead.
const LET_GO := ["Consume", "Interact", "Death", "Knock", "Spell", "Throw", "Surge", "PickUp"]
const TAKE_SPEED := 9.0    # per second: the left hand back onto the haft
const CARRY_IN := 6.0      # per second: from a swing into the carry
const CARRY_OUT := 10.0    # ... and out of it, into a swing

## The clips fling the right hand past the hip, far out and behind the back. Two hands on one haft can't go there: they stay in front of the
## chest and the weapon does the travelling. So the middle between the hands is drawn in toward MIDDLE (right, up, forward from the point
## between the shoulders, along the trunk), leaving this share of the way the clip takes it, and kept this far in front (low, and overhead).
const MIDDLE := Vector3(0.02, -0.22, 0.43)
const SHARE := Vector3(0.5, 0.85, 0.5)
const FRONT_LOW := 0.34
const FRONT_HIGH := 0.12
## The weapon runs from there to where the clip has its tip (this far along it), so the blow keeps its arc. A tip that is low behind the body
## goes round the side instead, no nearer than CLEAR to the trunk's line.
const TIP := 0.95
const CLEAR := 0.6
const ROOM := 0.36        # metres from a shoulder to its hand
const AIM_SPEED := deg_to_rad(1500.0)   # per second

var _carry := 0.0
var _pelvis := -1
var _round := 1.0       # the side a tip behind the body goes round
var _aim_now := Vector3.ZERO
var _left := 0.0
## How far the left hand ended up from the haft (0 = on it), and whether it should be there. For the tests.
var miss := 0.0
var holding := false


func setup_hold(skeleton: Skeleton3D, model: Node3D) -> bool:
	_model = model
	_pelvis = skeleton.find_bone("pelvis")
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
	var time := float(_model.call(&"anim_time"))
	var carrying := StringName(clip) in CARRY_CLIPS or clip == String(SHOVE) or time > float(SPENT.get(StringName(clip), INF))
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
		var out := SHOVE_OUT * smoothstep(0.12, 0.28, time) * (1.0 - smoothstep(0.42, 0.75, time)) if clip == String(SHOVE) else 0.0
		_hold(skeleton, "r", mid + frame * ((CARRY.grip as Vector3) + Vector3(0.0, out * 0.6, out)), (frame * (CARRY.blade as Vector3)).normalized(),
				(right - up * 0.8).normalized(), forward, smoothstep(0.0, 1.0, _carry))
	if _left <= 0.001:
		return
	var w := smoothstep(0.0, 1.0, _left)
	on_haft = Vector2(w, float(_model.get(&"hands_apart")))
	var pole := (-right - up * 0.8).normalized()
	var arm := _length("l", skeleton) * 0.985
	var chest := (shoulder + skeleton.get_bone_global_pose(_arms["r"][0]).origin) * 0.5
	var trunk := (chest - skeleton.get_bone_global_pose(_pelvis).origin).normalized()
	var ahead := (forward - trunk * forward.dot(trunk)).normalized()
	var own := Basis(ahead.cross(trunk).normalized(), trunk, ahead)
	var between := (_point(skeleton) + _axis(skeleton) * float(_model.get(&"hands_apart")) * 0.5 - chest) * own
	var to := MIDDLE + (between - MIDDLE) * SHARE
	to.x = clampf(to.x, -0.28, 0.28)
	to.z = clampf(to.z, lerpf(FRONT_LOW, FRONT_HIGH, smoothstep(-0.1, 0.25, to.y)), 0.55)
	var clip_way := _axis(skeleton)
	var tip := (_point(skeleton) + clip_way * (float(_model.get(&"hands_apart")) + TIP) - chest) * own
	# how high it is where it passes the body: over the head it may point straight back
	var passing := to.y + (tip.y - to.y) * clampf(to.z / maxf(to.z - tip.z, 0.05), 0.0, 1.0)
	var behind := 1.0 - smoothstep(0.35, 0.55, passing)
	if tip.z < 0.1:
		tip.z = lerpf(tip.z, 0.1 + (tip.z - 0.1) * 0.1, behind)
	if absf(tip.x) > 0.15:
		_round = signf(tip.x)
	var wide := sqrt(maxf(CLEAR * CLEAR - tip.z * tip.z, 0.0)) * behind
	if tip.x * _round < wide:
		tip.x = _round * wide
	var aim := (tip - to).normalized()
	if _aim_now != Vector3.ZERO and _aim_now.angle_to(aim) > AIM_SPEED * delta:
		aim = _aim_now.slerp(aim, AIM_SPEED * delta / _aim_now.angle_to(aim)).normalized()
	_aim_now = aim
	var share := w * (1.0 - smoothstep(0.0, 1.0, _carry))
	if share > 0.0:
		var hand := skeleton.get_bone_global_pose(_arms["r"][2])
		var turn := Basis(Quaternion.IDENTITY.slerp(Quaternion(clip_way, (own * aim).normalized()), share)) * hand.basis
		var way := turn.z.normalized()
		var grip := chest + own * between.lerp(to, share) + way * float(_model.get(&"hands_apart")) * 0.5
		# no hand right up against its own shoulder
		var top := skeleton.get_bone_global_pose(_arms["r"][0]).origin
		var other := grip - way * float(_model.get(&"hands_apart"))
		var tight := maxf(ROOM - grip.distance_to(top), ROOM - other.distance_to(shoulder))
		if tight > 0.0:
			grip += ahead * tight * 1.3 * share
		_shift_right(skeleton, grip - turn * Vector3(-GripPose.GRIP.x, GripPose.GRIP.y, GripPose.GRIP.z) - hand.origin)
		var moved := skeleton.get_bone_global_pose(_arms["r"][2])
		moved.basis = turn
		skeleton.set_bone_global_pose(_arms["r"][2], moved)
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
