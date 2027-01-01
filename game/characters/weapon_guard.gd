extends SkeletonModifier3D
## Guard with the weapon: when a character raises its guard without a shield, this
## moves the arms so the weapon is held up in front of the body and takes the blow,
## instead of the empty left arm the guard animation lifts. It works on top of the
## guard clip (CharacterModel.ANIM_BLOCK), so it needs no new animation, follows
## the clip name every machine already shares, and keeps working while stepping.
## It also takes over the clip for a blow landing on the guard, which would squat and
## drop the weapon or shield: the body stays in the guard clip's pose and what it
## guards with is knocked back a little instead.
##
## CharacterModel.guard_style picks the pose. Each hand is put on a point of the
## handle with two-bone IK and turned so the weapon points the way the pose asks.
## "" = the guard clip as it is, which is what shields use.
##
## Not a class_name: loaded with preload, so it needs no rescan of the project.

## Places are (right, up, forward) in meters from the point between the shoulders;
## "blade" is the way the weapon's tip points (same axes). "off" is where the second
## hand holds, in meters along the handle from the first (negative = toward the
## pommel); without it the left arm hangs ready at the side.
const POSES := {
	# sword, axe, mace, pick: blade slanted up across the face and chest
	&"one_hand": {"grip": Vector3(0.21, -0.25, 0.37), "blade": Vector3(-0.74, 0.66, 0.1)},
	# dagger: short, so it is held higher and flatter
	&"dagger": {"grip": Vector3(0.12, -0.12, 0.38), "blade": Vector3(-0.88, 0.46, 0.1)},
	# greatsword: both hands low on the right, the long blade rising across
	&"two_hand": {"grip": Vector3(0.13, -0.24, 0.43), "blade": Vector3(0.42, 0.89, 0.16), "off": -0.13},
	# staff, spear: held crosswise with the hands apart
	&"staff": {"grip": Vector3(0.20, -0.20, 0.42), "blade": Vector3(0.95, 0.3, 0.0), "off": -0.46},
	# bow: held upright in front
	&"bow": {"grip": Vector3(0.1, -0.2, 0.42), "blade": Vector3(-0.42, 0.9, 0.0)},
}
const BLEND_SPEED := 10.0  # per second: how quickly the arms take the pose
const KICK_TIME := 0.24    # seconds a blow knocks the weapon back and it returns
const KICK_BACK := 0.09    # meters toward the body at the hardest moment
## Seconds the held pose takes to hand back to the guard clip after a blow.
const SETTLE := 0.25
## Shield Bash's shove (guard_shove.gd) starts from this guard pose, so it counts as
## guarding, and the weapon snaps up into it faster.
const SHOVE_CLIP := &"cut/Guard_Shove"
const SHOVE_BLEND_SPEED := 30.0

var _model: Node3D
var _anim: AnimationPlayer
var _clip: StringName
var _hit_clip: StringName
var _since_hit := KICK_TIME
## side -> [upper arm, forearm, hand]
var _arms := {}
var _weight := 0.0
var _pose: Dictionary = {}
var _turns := {}   # bone -> its rotation in the guard clip
var _places := {}  # bone -> its position in the guard clip
## x: how much the second hand is on the handle (0 to 1), y: how far below the first (m, negative = above). For straight_wrist.gd.
var on_haft := Vector2.ZERO
var _held := 0.0   # how much of that pose is held over the playing clip (after a blow)


func setup(skeleton: Skeleton3D, anim: AnimationPlayer, model: Node3D, clip: StringName, hit_clip: StringName) -> bool:
	_model = model
	_anim = anim
	_clip = clip
	_hit_clip = hit_clip
	# heard on every machine: the host playing it and friends copying it
	model.connect(&"anim_started", func(started: StringName) -> void:
		if started == _hit_clip:
			_since_hit = 0.0)
	for side in ["l", "r"]:
		var arm: Array = []
		for n in ["upperarm_", "lowerarm_", "hand_"]:
			var b := skeleton.find_bone(n + side)
			if b < 0:
				return false
			arm.append(b)
		_arms[side] = arm
	if anim.has_animation(clip):
		var guard := anim.get_animation(clip)
		for i in guard.get_track_count():
			var bone := skeleton.find_bone(String(guard.track_get_path(i).get_concatenated_subnames()))
			if bone < 0:
				continue
			if guard.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				_turns[bone] = guard.rotation_track_interpolate(i, 0.0)
			elif guard.track_get_type(i) == Animation.TYPE_POSITION_3D:
				_places[bone] = guard.position_track_interpolate(i, 0.0)
	return true


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	on_haft = Vector2.ZERO
	if skeleton == null or _model == null:
		return
	# the model's own note of the clip: it stays after a one-off clip has finished
	var now: StringName = _model.call(&"current_anim")
	var guarding := now == _clip or now == _hit_clip or now == SHOVE_CLIP
	var style: StringName = _model.get(&"guard_style")
	_since_hit = minf(_since_hit + delta, KICK_TIME)
	# A blow: hold the guard pose over its clip, then ease back (so nothing dips).
	if now == _hit_clip and _model.call(&"is_gripping", "l" if style == &"" else "r"):
		_held = 1.0
	elif now == _clip:
		_held = move_toward(_held, 0.0, delta / SETTLE)
	else:
		_held = 0.0
	if _held > 0.001:
		_hold_guard_pose(skeleton)
	if style == &"":
		if _held > 0.001:
			_knock_shield(skeleton)
		return
	var on: bool = POSES.has(style) and guarding and _model.call(&"is_gripping", "r")
	if on:
		_pose = POSES[style]
	elif not guarding:
		_weight = 0.0  # an attack or a hit takes over at once
	_weight = move_toward(_weight, 1.0 if on else 0.0, delta * (SHOVE_BLEND_SPEED if now == SHOVE_CLIP else BLEND_SPEED))
	if _weight <= 0.001 or _pose.is_empty():
		return
	var w := _weight * _weight * (3.0 - 2.0 * _weight)

	# Directions in the skeleton's own space, from the way the character faces.
	var to_skel := skeleton.global_basis.orthonormalized().inverse()
	var up := (to_skel * Vector3.UP).normalized()
	var forward := to_skel * _model.global_basis.z
	forward = (forward - up * forward.dot(up)).normalized()
	var right := forward.cross(up).normalized()
	var frame := Basis(right, up, forward)  # (right, up, forward) -> skeleton space

	var mid := (skeleton.get_bone_global_pose(_arms["l"][0]).origin \
			+ skeleton.get_bone_global_pose(_arms["r"][0]).origin) * 0.5
	var kick := sin(PI * _since_hit / KICK_TIME)  # 0, hardest halfway, 0
	var spread := maxf(float(_model.get(&"hands_apart")) - 0.14, 0.0) if _model.get(&"both_hands") and float(_pose.get("off", 0.0)) == -0.13 else 0.0
	var grip: Vector3 = mid + frame * ((_pose.grip as Vector3) + Vector3(0.0, 0.5, 0.2) * spread + Vector3(0.0, -0.02, -KICK_BACK) * kick)
	var blade := (frame * ((_pose.blade as Vector3) + Vector3(0.0, 0.0, -0.3) * kick)).normalized()
	_hold(skeleton, "r", grip, blade, (right - up * 0.8).normalized(), forward, w)

	if _pose.has("off"):
		# the second hand follows the first, so it stays on the handle while blending
		var hand := skeleton.get_bone_global_pose(_arms["r"][2])
		on_haft = Vector2(w, -float(_pose.off))
		var axis := hand.basis.z.normalized()
		var held := hand * Vector3(-GripPose.GRIP.x, GripPose.GRIP.y, GripPose.GRIP.z)
		_hold(skeleton, "l", held + axis * float(_pose.off), axis, (-right - up * 0.8).normalized(), forward, w)
	else:
		# the left arm hangs ready at the side instead of covering the body
		var arm: Array = _arms["l"]
		var s := skeleton.get_bone_global_pose(arm[0]).origin
		_aim(skeleton, arm[0], skeleton.get_bone_global_pose(arm[1]).origin - s, -up * 0.95 - right * 0.3 + forward * 0.05, w)
		var e := skeleton.get_bone_global_pose(arm[1]).origin
		_aim(skeleton, arm[1], skeleton.get_bone_global_pose(arm[2]).origin - e, -up * 0.75 - right * 0.1 + forward * 0.5, w)


## The whole body as the guard clip has it, as far as `_held` says.
func _hold_guard_pose(skeleton: Skeleton3D) -> void:
	for bone: int in _turns:
		skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(_turns[bone], _held))
	for bone: int in _places:
		skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone).lerp(_places[bone], _held))


## A blow on a shield: the shield arm is knocked back toward the body and out again.
func _knock_shield(skeleton: Skeleton3D) -> void:
	var kick := sin(PI * _since_hit / KICK_TIME)  # 0, hardest halfway, 0
	if kick <= 0.001:
		return
	var forward := skeleton.global_basis.orthonormalized().inverse() * _model.global_basis.z.normalized()
	var arm: Array = _arms["l"]
	var shoulder := skeleton.get_bone_global_pose(arm[0]).origin
	var elbow := skeleton.get_bone_global_pose(arm[1]).origin
	var hand := skeleton.get_bone_global_pose(arm[2])
	var target := hand.origin - forward * KICK_BACK * kick
	# the elbow keeps bending the way it already does; the shield keeps its angle
	_reach(skeleton, arm, target, elbow - (shoulder + hand.origin) * 0.5, 1.0)
	var moved := skeleton.get_bone_global_pose(arm[2])
	moved.basis = hand.basis
	skeleton.set_bone_global_pose(arm[2], moved)


## Put one hand round the handle at `grip`, the handle running along `blade` (the
## hand bone's +Z, see CharacterModel._place_in_hand), the elbow bent toward `pole`.
func _hold(skeleton: Skeleton3D, side: String, grip: Vector3, blade: Vector3, pole: Vector3,
		forward: Vector3, weight: float) -> void:
	var arm: Array = _arms[side]
	var mirror := -1.0 if side == "r" else 1.0
	var local := Vector3(GripPose.GRIP.x * mirror, GripPose.GRIP.y, GripPose.GRIP.z)
	# The fingers (hand +Y) lie across the handle, following on from the forearm.
	var fingers := forward
	var basis := Basis.IDENTITY
	var reach := Vector3.ZERO
	for pass_nr in 3:
		var y := fingers - blade * fingers.dot(blade)
		if y.length() < 0.001:
			y = blade.cross(Vector3.RIGHT)
		y = y.normalized()
		basis = Basis(y.cross(blade).normalized(), y, blade)
		reach = grip - basis * local
		var elbow := _elbow_for(skeleton, arm, reach, pole)
		fingers = (reach - elbow).normalized()
	_reach(skeleton, arm, reach, pole, weight)
	var hand := skeleton.get_bone_global_pose(arm[2])
	var q := hand.basis.orthonormalized().get_rotation_quaternion().slerp(basis.get_rotation_quaternion(), weight)
	hand.basis = Basis(q).scaled_local(hand.basis.get_scale())
	skeleton.set_bone_global_pose(arm[2], hand)


## Where the elbow goes for the hand to land on `target`.
func _elbow_for(skeleton: Skeleton3D, arm: Array, target: Vector3, pole: Vector3) -> Vector3:
	var s := skeleton.get_bone_global_pose(arm[0]).origin
	var e := skeleton.get_bone_global_pose(arm[1]).origin
	var h := skeleton.get_bone_global_pose(arm[2]).origin
	var a := s.distance_to(e)
	var b := e.distance_to(h)
	var to := target - s
	var d := clampf(to.length(), absf(a - b) + 0.01, a + b - 0.01)
	var u := to.normalized()
	var cos_s := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var n := pole - u * pole.dot(u)
	n = n.normalized() if n.length() > 0.001 else Vector3.UP
	return s + u * a * cos_s + n * a * sqrt(1.0 - cos_s * cos_s)


## Two-bone reach: bend the elbow toward `pole` so the hand lands on `target`.
func _reach(skeleton: Skeleton3D, arm: Array, target: Vector3, pole: Vector3, weight: float) -> void:
	var elbow := _elbow_for(skeleton, arm, target, pole)
	var s := skeleton.get_bone_global_pose(arm[0]).origin
	var e := skeleton.get_bone_global_pose(arm[1]).origin
	_aim(skeleton, arm[0], e - s, elbow - s, weight)
	e = skeleton.get_bone_global_pose(arm[1]).origin
	var h := skeleton.get_bone_global_pose(arm[2]).origin
	_aim(skeleton, arm[1], h - e, target - e, weight)


## Turn a bone (about its own joint) so `from` points along `to`.
func _aim(skeleton: Skeleton3D, bone: int, from: Vector3, to: Vector3, weight: float) -> void:
	if from.length() < 0.0001 or to.length() < 0.0001:
		return
	var q := Quaternion(from.normalized(), to.normalized())
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(Quaternion.IDENTITY.slerp(q, weight)) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
