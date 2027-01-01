class_name RunStride
extends SkeletonModifier3D
## Going faster changes the shape of the step, not only its tempo.
##
## The run clip is made for 6.3 m/s and the sprint clip for 8.6. In between (setting off, letting go, slowed by
## gear or water) a clip alone only plays slower, like a film at the wrong speed. Here the legs swing less or
## more about their middle pose, so half of every change in speed is a longer step and half a quicker one.
## CharacterModel plays the clip slower or faster by the same share, so the feet still fit the ground.
##
## It also sets how far forward the back leans at a sprint (more the faster), keeps the eyes ahead, and lets
## an empty hand swing wider.
## Check: tests/run_stride_check.gd.

const RUN := 6.3
const SPRINT := 8.6
## The clip's own step covers this much (m) at its own speed: [metres in a whole stride, m/s].
const CLIPS := {&"Jog_Fwd": Vector2(4.71, 6.3), &"Sprint": Vector2(5.55, 8.6)}
const SLOWEST := 0.72      # share of the full step at a slow jog
const LONGEST := 1.14      # never stretched further than this
## Share of the change each joint takes.
const THIGH := 1.0
const KNEE := 0.75
const ANKLE := 0.6
## At full sprint: an empty hand swings this much wider, heels lift this much higher.
const ARM := 1.14
const HEEL := 1.10
## The sprint clip leans 37 degrees at full speed. Slower it stands this much straighter at RUN speed (degrees),
## over half of it in the hips.
const LEAN := 12.0
const FROM_HIPS := 0.55
## At full sprint the neck and head lift by this, to look ahead (degrees).
const LOOK := 7.0

var on := false
var clip: StringName
var pace := 0.0
var free_left := true
var free_right := true
var amount := 1.0          # how long the step is now, a share of the clip's own

var _mean := {}            # clip -> bone -> its middle pose
var _bones := {}
var _pelvis := -1
var _spine: Array[int] = []
var _look: Array[int] = []
var _legs: Array = []
var _arm_l := -1
var _arm_r := -1
var _w := 0.0
var _fast := 0.0
var _was: StringName


func setup(skeleton: Skeleton3D, anim: AnimationPlayer) -> bool:
	for n: String in ["thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r", "upperarm_l", "upperarm_r"]:
		_bones[n] = skeleton.find_bone(n)
		if _bones[n] < 0:
			return false
	_pelvis = skeleton.find_bone("pelvis")
	for n: String in ["spine_01", "spine_02", "spine_03"]:
		_spine.append(skeleton.find_bone(n))
	_look = [skeleton.find_bone("neck_01"), skeleton.find_bone("Head")]
	for c: StringName in CLIPS:
		if not anim.has_animation(c):
			return false
		var a := anim.get_animation(c)
		var poses := {}
		for n: String in _bones:
			var t := StrideScale._rotation_track(a, n)
			if t < 0:
				return false
			poses[n] = StrideScale._average(a, t)
		_mean[c] = poses
	for s: String in ["l", "r"]:
		_legs.append([_bones["thigh_" + s], _bones["calf_" + s], _bones["foot_" + s]])
	return _pelvis >= 0 and not _spine.has(-1) and not _look.has(-1)


## How long the step is at this speed, as a share of the clip's own.
static func share(which: StringName, speed: float) -> float:
	if not CLIPS.has(which):
		return 1.0
	var c: Vector2 = CLIPS[which]
	var long: float
	if speed >= RUN:  # the faster, the longer: half the change in the step, half in the tempo
		long = (CLIPS[&"Jog_Fwd"] as Vector2).x * sqrt(speed / RUN)
	else:
		long = (CLIPS[&"Jog_Fwd"] as Vector2).x * lerpf(SLOWEST, 1.0, clampf((speed - 2.6) / (RUN - 2.6), 0.0, 1.0))
	return clampf(long / c.x, SLOWEST * 0.9, LONGEST)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	var runs := on and _mean.has(clip)
	_w = move_toward(_w, 1.0 if runs else 0.0, delta / 0.15)
	if runs:
		_was = clip
	if _w <= 0.0 or not _mean.has(_was):
		return
	_fast = lerpf(_fast, clampf((pace - RUN) / (SPRINT - RUN), 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	amount = lerpf(amount, share(_was, pace), 1.0 - exp(-12.0 * delta))
	var w := smoothstep(0.0, 1.0, _w)
	var k := (amount - 1.0) * w
	var poses: Dictionary = _mean[_was]
	for s: String in ["l", "r"]:
		_swing(skeleton, poses, "thigh_" + s, 1.0 + k * THIGH)
		_swing(skeleton, poses, "calf_" + s, 1.0 + k * KNEE + (HEEL - 1.0) * _fast * w)
		_swing(skeleton, poses, "foot_" + s, 1.0 + k * ANKLE)
		if free_left if s == "l" else free_right:
			_swing(skeleton, poses, "upperarm_" + s, 1.0 + (ARM - 1.0) * _fast * w + k * 0.5)
	if _was != &"Sprint":
		return
	var up := (skeleton.global_basis.inverse() * Vector3.UP).normalized()
	var left := skeleton.get_bone_global_rest(_bones["upperarm_l"]).origin - skeleton.get_bone_global_rest(_bones["upperarm_r"]).origin
	left = (left - up * left.dot(up)).normalized()
	var straighter := deg_to_rad(LEAN) * (1.0 - _fast) * w
	if straighter > 0.001:
		var ankles := [skeleton.get_bone_global_pose(_legs[0][2]), skeleton.get_bone_global_pose(_legs[1][2])]
		BodyMotion._turn(skeleton, _pelvis, left, -straighter * FROM_HIPS)
		for b in _spine:
			BodyMotion._turn(skeleton, b, left, -straighter * (1.0 - FROM_HIPS) / 3.0)
		for i in 2:
			BodyMotion._turn(skeleton, _legs[i][0], left, straighter * FROM_HIPS)
			StanceSteps.bend_leg(skeleton, _legs[i], up, -left, (ankles[i] as Transform3D).origin - skeleton.get_bone_global_pose(_legs[i][2]).origin, 0.0)
	var look := deg_to_rad(LOOK) * _fast * w
	BodyMotion._turn(skeleton, _look[0], left, -look * 0.5)
	BodyMotion._turn(skeleton, _look[1], left, -look * 0.5)


func _swing(skeleton: Skeleton3D, poses: Dictionary, n: String, k: float) -> void:
	if absf(k - 1.0) < 0.005:
		return
	var bone: int = _bones[n]
	var mean: Quaternion = poses[n]
	var off := (mean.inverse() * skeleton.get_bone_pose_rotation(bone)).normalized()
	if off.w < 0.0:
		off = -off
	var a := off.get_angle()
	if a > 0.0001:
		skeleton.set_bone_pose_rotation(bone, (mean * Quaternion(off.get_axis().normalized(), a * k)).normalized())
