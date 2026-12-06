class_name StrideScale
extends SkeletonModifier3D
## Longer walking steps without a new animation.
##
## Runs after the animation each frame: swings the legs (and a little of the arms)
## further from the walk's average pose, so every step covers more ground. The
## walk can then play slower at the same speed, at a believable step rate, with
## the planted foot still matching the ground. CharacterModel sets `amount`.
##
## `relax` (0-1) also makes it an easy, unhurried stroll: the back straightens out
## of the clip's forward hunch, the chest settles over whichever foot carries the
## weight (side to side, once per step), and the arms swing less.

## How much longer each step is (1 = the animation as it is).
var amount := 1.0
## 0 = the walk as animated, 1 = fully relaxed stroll.
var relax := 0.0
## Each bone's share of the longer step: the thighs carry it; knees and ankles
## take less, so a long step doesn't also kick the back foot up high.
const THIGH_SHARE := 1.0
const KNEE_SHARE := 0.35
const ANKLE_SHARE := 0.35
const ARM_SHARE := 0.25
## Relaxed: each bone keeps this share of its swing. Knees bend less (the foot
## skims low instead of lifting), ankles roll less, arms hang easier.
const RELAXED_THIGH := 1.0
const RELAXED_KNEE := 0.7
const RELAXED_ANKLE := 0.7
const RELAXED_ARM_SWING := 0.5
## Relaxed: the back straightens this much (radians, shared up the spine) ...
const LEAN_BACK := 0.2
## ... and the chest leans this far over the planted foot.
const WEIGHT_SHIFT := 0.045
const SPINE_SHARE: Array[float] = [0.4, 0.35, 0.25]

const LEG_BONES: Array[String] = ["thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r"]
const ARM_BONES: Array[String] = ["upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r"]

var _bones: Array[int] = []
var _share: Array[float] = []  # of the longer step
var _relaxed: Array[float] = []  # swing kept when relaxed
var _mean: Array[Quaternion] = []
var _spine: Array[int] = []
var _foot_l := -1
var _foot_r := -1
var _model: Node3D  # the character: its forward is the way the body faces


## Find the bones and the walk's average pose. False if the skeleton or clip lacks them.
func setup(skeleton: Skeleton3D, walk: Animation, model: Node3D = null) -> bool:
	if walk == null:
		return false
	_model = model
	for list: Array[String] in [LEG_BONES, ARM_BONES]:
		for bone_name in list:
			var bone := skeleton.find_bone(bone_name)
			var track := _rotation_track(walk, bone_name)
			if bone < 0 or track < 0:
				continue
			_bones.append(bone)
			if list == ARM_BONES:
				_share.append(ARM_SHARE)
				_relaxed.append(RELAXED_ARM_SWING)
			elif bone_name.begins_with("thigh"):
				_share.append(THIGH_SHARE)
				_relaxed.append(RELAXED_THIGH)
			elif bone_name.begins_with("calf"):
				_share.append(KNEE_SHARE)
				_relaxed.append(RELAXED_KNEE)
			else:
				_share.append(ANKLE_SHARE)
				_relaxed.append(RELAXED_ANKLE)
			_mean.append(_average(walk, track))
	for bone_name in ["spine_01", "spine_02", "spine_03"]:
		var i := skeleton.find_bone(bone_name)
		if i >= 0:
			_spine.append(i)
	_foot_l = skeleton.find_bone("foot_l")
	_foot_r = skeleton.find_bone("foot_r")
	return _bones.size() >= 4


func _process_modification_with_delta(_delta: float) -> void:
	if absf(amount - 1.0) < 0.01 and relax < 0.01:
		return
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	for i in _bones.size():
		var k := (1.0 + (amount - 1.0) * _share[i]) * lerpf(1.0, _relaxed[i], relax)
		var q := skeleton.get_bone_pose_rotation(_bones[i])
		var off := (_mean[i].inverse() * q).normalized()
		if off.w < 0.0:
			off = -off
		var angle := off.get_angle()
		if angle < 0.0001:
			continue
		var amplified := Quaternion(off.get_axis().normalized(), angle * k)
		skeleton.set_bone_pose_rotation(_bones[i], (_mean[i] * amplified).normalized())
	if relax > 0.01 and _spine.size() == SPINE_SHARE.size():
		_relax_spine(skeleton)


## Straighten the back and let the chest ride over the planted foot. Only the spine
## turns, so the feet (and their grip on the ground) are untouched.
func _relax_spine(skeleton: Skeleton3D) -> void:
	# The skeleton's own up / forward / side (the imported armature may be rotated).
	var to_local := skeleton.global_basis.inverse()
	var up := (to_local * Vector3.UP).normalized()
	var fwd := (to_local * (_model.global_basis.z if _model else skeleton.global_basis.z)).normalized()
	var side := up.cross(fwd).normalized()  # turning about this tips "up" toward -forward
	# Which foot is lower carries the weight: +1 left, -1 right.
	var weight := 0.0
	if _foot_l >= 0 and _foot_r >= 0:
		var yl := skeleton.get_bone_global_pose(_foot_l).origin.dot(up)
		var yr := skeleton.get_bone_global_pose(_foot_r).origin.dot(up)
		# Eased, so the chest drifts across between steps instead of snapping.
		weight = clampf((yr - yl) / 0.16, -1.0, 1.0)
		weight = sin(weight * PI * 0.5)
	for i in _spine.size():
		var bone := _spine[i]
		var pose := skeleton.get_bone_global_pose(bone)
		var turn := Basis(side, -LEAN_BACK * relax * SPINE_SHARE[i])
		turn = Basis(fwd, -weight * WEIGHT_SHIFT * relax * SPINE_SHARE[i]) * turn
		pose.basis = turn * pose.basis
		skeleton.set_bone_global_pose(bone, pose)


static func _rotation_track(a: Animation, bone_name: String) -> int:
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and String(a.track_get_path(t)).ends_with(":" + bone_name):
			return t
	return -1


static func _average(a: Animation, track: int) -> Quaternion:
	var n := 48
	var first := a.rotation_track_interpolate(track, 0.0)
	var sum := Vector4.ZERO
	for i in n:
		var q := a.rotation_track_interpolate(track, a.length * i / n)
		if q.dot(first) < 0.0:
			q = -q
		sum += Vector4(q.x, q.y, q.z, q.w)
	sum = sum.normalized()
	return Quaternion(sum.x, sum.y, sum.z, sum.w)
