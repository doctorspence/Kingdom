class_name CounterTwist
extends SkeletonModifier3D
## Turns the hips against the shoulders with every step, seen from above like an X that swaps sides.
##
## The walk, jog and sprint clips swing the chest and arms well, but keep the hips still (the walk even
## turns them along with the chest). Here the hips turn toward the leg that is in front, and the waist
## takes that up again. The clips turn the ribs 58 degrees each way at a run, nearly all in one joint, and
## rock the shoulders 20 degrees up and down: the owner found that too much sway, so the chest keeps only
## a share of it (CALM), spread evenly over the three joints of the spine. The arms swing from the
## shoulders instead, so the hands still go as far forward and back. Knees and feet are put back.
##
## Runs after the layers that move the legs and before those that place arms and weapons; FootLock
## comes last. It follows the clip, so every machine shows the same without anything sent.
## Check: tests/counter_twist_check.gd.

## Clip: [hips turn this much more each way (degrees), when the left hip is most in front (share of the
## stride), the chest turns this much more the other way (degrees), and when]. The hips lead a little.
const WAVES := {
	&"Walk": [7.5, 0.01, 0.0, 0.05],
	&"Jog_Fwd": [9.5, 0.87, 0.0, 0.0],
	&"Sprint": [9.0, 0.88, 0.0, 0.0],
}
## How much of the clip's own turning is kept: [the ribs, the line of the shoulders, its rocking up and down].
const CALM := {
	&"Walk": Vector3(0.85, 0.8, 0.6),
	&"Jog_Fwd": Vector3(0.56, 0.40, 0.35),
	&"Sprint": Vector3(0.75, 0.55, 0.30),
}
## The arms make up for this much of what the hands lose of their way forward and back.
const HANDS := 0.9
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
var _arms: Array = []
var _legs: Array = []
var _weight := 0.0
var _last_clip: StringName
var _now := Vector2.ZERO   # hips and chest as last put out (radians, + = to his left)
var _calm := Vector3.ONE
var _off := Vector2.ZERO   # what is left of a jump from one clip to the next


## False if this skeleton doesn't have the bones (animals).
func setup(skeleton: Skeleton3D) -> bool:
	_pelvis = skeleton.find_bone("pelvis")
	for n: String in ["spine_01", "spine_02", "spine_03"]:
		_spine.append(skeleton.find_bone(n))
	for n: String in ["neck_01", "Head"]:
		_head.append(skeleton.find_bone(n))
	for s: String in ["l", "r"]:
		_arms.append([skeleton.find_bone("clavicle_" + s), skeleton.find_bone("upperarm_" + s), skeleton.find_bone("hand_" + s)])
		_legs.append([skeleton.find_bone("thigh_" + s), skeleton.find_bone("calf_" + s), skeleton.find_bone("foot_" + s)])
	return _pelvis >= 0 and not _spine.has(-1) and not _head.has(-1) and not _legs[0].has(-1) and not _legs[1].has(-1) and not _arms[0].has(-1) and not _arms[1].has(-1)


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
		_calm = CALM[clip] if _last_clip == &"" else _calm
		_last_clip = clip
	if runs:
		_calm = _calm.lerp(CALM[clip], 1.0 - exp(-delta / CATCH))
	_off *= exp(-delta / CATCH)
	_now = want + _off
	var w := smoothstep(0.0, 1.0, _weight)
	_apply(skeleton, _now.x * w, _now.y * w, w)


func _apply(skeleton: Skeleton3D, hips: float, chest: float, w: float) -> void:
	var up := (skeleton.global_basis.inverse() * Vector3.UP).normalized()
	var ankles := [skeleton.get_bone_global_pose(_legs[0][2]).origin, skeleton.get_bone_global_pose(_legs[1][2]).origin]
	var middle := skeleton.get_bone_global_pose(_pelvis).origin
	var from := _yaw(skeleton, _pelvis, up) + hips
	var now: Array[float] = []
	for b in _spine:
		now.append(_yaw(skeleton, b, up))
	var left := skeleton.get_bone_global_rest(_arms[0][1]).origin - skeleton.get_bone_global_rest(_arms[1][1]).origin
	left = (left - up * left.dot(up)).normalized()
	var ahead := left.cross(up)
	var was := _line(skeleton, up, ahead, left)
	var hands := [(skeleton.get_bone_global_pose(_arms[0][2]).origin - middle).dot(ahead), (skeleton.get_bone_global_pose(_arms[1][2]).origin - middle).dot(ahead)]
	var calm := Vector3.ONE.lerp(_calm, w)
	var to := now[2] * calm.x + chest
	_turn(skeleton, _pelvis, up, hips)
	var turned := hips  # by the joints below
	for i in 3:
		var even := lerpf(now[i] + lerpf(hips, to - now[2], SPREAD[i]), lerpf(from, to, SPREAD[i]), w)
		_turn(skeleton, _spine[i], up, even - now[i] - turned)
		turned = even - now[i]
		_turn(skeleton, _spine[i], ahead, -was.y * (1.0 - calm.z) / 3.0)
	for b in _head:  # the face stays as the clip has it
		_turn(skeleton, b, up, (now[2] - to) * 0.5 + chest * 0.5)
		_turn(skeleton, b, ahead, was.y * (1.0 - calm.z) * 0.5)
	var line := _line(skeleton, up, ahead, left)
	for i in 2:
		var arm: Array = _arms[i]
		_turn(skeleton, arm[0], up, was.x * calm.y + chest - line.x)
		var shoulder := skeleton.get_bone_global_pose(arm[1]).origin
		var hand := skeleton.get_bone_global_pose(arm[2]).origin - shoulder
		var lost: float = (hands[i] - (hand + shoulder - middle).dot(ahead)) * HANDS
		var long := Vector2(hand.dot(ahead), hand.dot(-up))
		if long.length() > 0.05:
			var a := asin(clampf(long.x / long.length(), -1.0, 1.0))
			_turn(skeleton, arm[1], left, -clampf(asin(clampf((long.x + lost) / long.length(), -0.97, 0.97)) - a, -0.7, 0.7) * w)
	for i in 2:
		var leg: Array = _legs[i]
		_turn(skeleton, leg[0], up, -hips)
		var right := skeleton.get_bone_global_pose(_legs[1][0]).origin - skeleton.get_bone_global_pose(_legs[0][0]).origin
		StanceSteps.bend_leg(skeleton, leg, up, right.normalized(), ankles[i] - skeleton.get_bone_global_pose(leg[2]).origin, 0.0)


## The line through the shoulders: turned to his left (x), his left shoulder higher (y), in radians.
func _line(skeleton: Skeleton3D, up: Vector3, ahead: Vector3, left: Vector3) -> Vector2:
	var v := skeleton.get_bone_global_pose(_arms[0][1]).origin - skeleton.get_bone_global_pose(_arms[1][1]).origin
	return Vector2(atan2(-v.dot(ahead), v.dot(left)), asin(clampf(v.normalized().dot(up), -1.0, 1.0)))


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
