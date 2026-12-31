class_name CounterTwist
extends SkeletonModifier3D
## Turns the hips against the shoulders with every step, seen from above like an X that swaps sides.
##
## The walk, jog and sprint clips swing the chest and arms well, but keep the hips still (the walk even
## turns them along with the chest). Here only what is missing is added: the hips turn toward the leg
## that is in front, and the waist takes that up again, so the chest, arms and head stay as the clip has
## them (the walk gets a little more chest too). The clips turn the ribs 58 degrees each way at a run,
## nearly all in one joint: that is spread evenly over the three of the spine. Knees and feet are put back.
##
## Runs after the layers that move the legs and before those that place arms and weapons; FootLock
## comes last. It follows the clip, so every machine shows the same without anything sent.
## Check: tests/counter_twist_check.gd.

## Clip: [hips turn this much more each way (degrees), when the left hip is most in front (share of the
## stride), the chest turns this much more the other way (degrees), and when]. The hips lead a little.
const WAVES := {
	&"Walk": [6.5, 0.01, 2.5, 0.05],
	&"Jog_Fwd": [9.5, 0.87, 0.0, 0.0],
	&"Sprint": [9.0, 0.88, 0.0, 0.0],
}
## A slow jog (the pace with weapons out) gets this share; from RUN (m/s) on it is all of it.
const SLOW := 0.6
const JOG := 3.0
const RUN := 6.0
## With the legs turned this far sideways (lock-on steps) nothing is left of it (radians).
const SIDEWAYS := 0.7
const FADE := 0.18   # seconds in and out
const CATCH := 0.12  # seconds: from one clip's wave into the next one's
## How far each joint of the spine has come from the hips' angle to the ribs'.
const SPREAD: Array[float] = [0.32, 0.66, 1.0]

## Set by CharacterModel every frame.
var on := false
var clip: StringName
var phase := 0.0      # where in the clip (0-1)
var pace := 0.0       # over the ground (m/s)
var sideways := 0.0   # how far LegTwist has the legs turned (radians)

var _pelvis := -1
var _spine: Array[int] = []
var _head: Array[int] = []
var _legs: Array = []
var _weight := 0.0
var _last_clip: StringName
var _now := Vector2.ZERO   # hips and chest as last put out (radians, + = to his left)
var _off := Vector2.ZERO   # what is left of a jump from one clip to the next


## False if this skeleton doesn't have the bones (animals).
func setup(skeleton: Skeleton3D) -> bool:
	_pelvis = skeleton.find_bone("pelvis")
	for n: String in ["spine_01", "spine_02", "spine_03"]:
		_spine.append(skeleton.find_bone(n))
	for n: String in ["neck_01", "Head"]:
		_head.append(skeleton.find_bone(n))
	for s: String in ["l", "r"]:
		_legs.append([skeleton.find_bone("thigh_" + s), skeleton.find_bone("calf_" + s), skeleton.find_bone("foot_" + s)])
	return _pelvis >= 0 and not _spine.has(-1) and not _head.has(-1) and not _legs[0].has(-1) and not _legs[1].has(-1)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	var runs := on and WAVES.has(clip)
	_weight = move_toward(_weight, 1.0 if runs else 0.0, delta / FADE)
	if _weight <= 0.0:
		_now = Vector2.ZERO
		_off = Vector2.ZERO
		_last_clip = &""
		return
	var want := Vector2.ZERO
	if runs:
		var w: Array = WAVES[clip]
		var size := 1.0 if clip == CharacterModel.ANIM_WALK else lerpf(SLOW, 1.0, clampf(inverse_lerp(JOG, RUN, pace), 0.0, 1.0))
		size *= 1.0 - smoothstep(0.1, SIDEWAYS, absf(sideways))
		want = Vector2(-w[0] * cos(TAU * (phase - w[1])), w[2] * cos(TAU * (phase - w[3]))) * deg_to_rad(size)
	if clip != _last_clip:  # carry on from where the last clip left the hips
		_off = _now - want if _last_clip != &"" else Vector2.ZERO
		_last_clip = clip
	_off *= exp(-delta / CATCH)
	_now = want + _off
	var w := smoothstep(0.0, 1.0, _weight)
	_apply(skeleton, _now.x * w, _now.y * w, w)


func _apply(skeleton: Skeleton3D, hips: float, chest: float, spread: float) -> void:
	var up := (skeleton.global_basis.inverse() * Vector3.UP).normalized()
	var ankles := [skeleton.get_bone_global_pose(_legs[0][2]).origin, skeleton.get_bone_global_pose(_legs[1][2]).origin]
	var from := _yaw(skeleton, _pelvis, up) + hips
	var now: Array[float] = []
	for b in _spine:
		now.append(_yaw(skeleton, b, up))
	var to := now[2] + chest
	_turn(skeleton, _pelvis, up, hips)
	var turned := hips  # by the joints below
	for i in 3:
		var even := lerpf(now[i] + lerpf(hips, chest, SPREAD[i]), lerpf(from, to, SPREAD[i]), spread)
		_turn(skeleton, _spine[i], up, even - now[i] - turned)
		turned = even - now[i]
	for b in _head:
		_turn(skeleton, b, up, -chest * 0.5)
	for i in 2:
		var leg: Array = _legs[i]
		_turn(skeleton, leg[0], up, -hips)
		var right := skeleton.get_bone_global_pose(_legs[1][0]).origin - skeleton.get_bone_global_pose(_legs[0][0]).origin
		StanceSteps.bend_leg(skeleton, leg, up, right.normalized(), ankles[i] - skeleton.get_bone_global_pose(leg[2]).origin, 0.0)


## How far a bone is turned to his left from how it stands at rest, seen from above (radians).
func _yaw(skeleton: Skeleton3D, bone: int, up: Vector3) -> float:
	var turn := (skeleton.get_bone_global_pose(bone).basis * skeleton.get_bone_global_rest(bone).basis.inverse()).orthonormalized()
	var ahead := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP).normalized()
	var way := turn * ahead
	return ahead.signed_angle_to(way - up * way.dot(up), up)


func _turn(skeleton: Skeleton3D, bone: int, up: Vector3, angle: float) -> void:
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(up, angle) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
