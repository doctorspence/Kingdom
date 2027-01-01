class_name BodyMotion
extends SkeletonModifier3D
## The whole body tips, gives and gathers, on top of whatever clip is playing:
##
## 1. Lean. In a bend he tips inward, as far as the turn asks for: tan(angle) = speed x turning rate / 9.81.
##    Our characters turn much faster than people, so it stops at 15 degrees (run) or 18 (sprint). The body
##    tips about the ground under it; the neck and head turn back, so the eyes stay nearly level.
## 2. Gathering for a jump. The hips sink, the knees bend, the arms drop; then one leg drives him off.
## 3. Landing. The knees take it: down in 0.15 s, up again in 0.35, deeper the further he fell.
##
## Only bones move, never the character: camera and collision follow that. Runs after the arms and weapons
## are placed and before FootLock, which puts the feet back on their spots.
## Check: tests/body_motion_check.gd.

const LEAN_RUN := 15.0      # degrees, at most
const LEAN_SPRINT := 18.0
const LEAN_FROM := 2.8      # m/s: nothing below (a walk), all of it from LEAN_ALL on
const LEAN_ALL := 5.5
const LEAN_SPRING := 11.0   # how quickly it follows the turn (radians a second; it never swings past)
const NECK := 0.30          # share of the lean the neck and the head take back
const HEAD := 0.35
## Clips he can lean in. Never in guard, in a swing or stepping sideways.
const RUNS: Array[StringName] = [&"Jog_Fwd", &"Sprint", &"Walk", &"gait/Jog", &"gait/Run", &"gait/Sprint"]

const GATHER := 0.24        # hips down before a jump (m), standing ...
const GATHER_RUN := 0.19    # ... and running
const GATHER_BEND := 16.0   # back forward (degrees)
const ARMS_BACK := 34.0     # arms swung back while he gathers, and forward and up as he leaves (degrees)
const ARMS_UP := 40.0
const PUSH := 0.13          # seconds the last foot keeps pushing at the ground after he left

const SINK_TIME := 0.15
const RISE_TIME := 0.35
## Height fallen (m) -> how far the hips go down (m).
const DEPTH: Array[Vector2] = [Vector2(0.7, 0.07), Vector2(1.1, 0.15), Vector2(2.0, 0.28), Vector2(3.0, 0.40), Vector2(4.0, 0.46), Vector2(8.0, 0.50)]
const LAND_BEND := 62.0     # degrees the back goes forward per metre of that
## A move that is not running or standing makes an end of the landing in this time (seconds).
const GIVE_UP := 0.08
const STANDS := 0.87        # the hips of someone standing (m)
const LOWEST := 0.36

## Set by CharacterModel.
var clip: StringName
var lean_on := true
var travel := Vector3.ZERO
var facing := 0.0          # sideways share of the step (radians LegTwist has the legs turned)
var free_left := true      # nothing in that hand, or something that may swing
var free_right := true
var held_both := false     # one weapon in both hands: the arms stay on it

var lean := 0.0            # radians, + = to his left
var _lean_v := 0.0
var _way := Vector3.ZERO
var _turning := 0.0
var _gather := 0.0
var _gather_time := 0.0
var _gather_for := 0.08
var _running := false
var _left_ground := 9.0    # seconds since he jumped
var _push_leg := -1
var _push_spot := Vector3.ZERO
var _land := 9.0
var _depth := 0.0
var _land_w := 1.0
var _pelvis := -1
var _spine: Array[int] = []
var _neck := -1
var _head := -1
var _legs: Array = []
var _arms: Array[int] = []


func setup(skeleton: Skeleton3D) -> bool:
	_pelvis = skeleton.find_bone("pelvis")
	_neck = skeleton.find_bone("neck_01")
	_head = skeleton.find_bone("Head")
	for n: String in ["spine_01", "spine_02", "spine_03"]:
		_spine.append(skeleton.find_bone(n))
	for s: String in ["l", "r"]:
		_legs.append([skeleton.find_bone("thigh_" + s), skeleton.find_bone("calf_" + s), skeleton.find_bone("foot_" + s)])
		_arms.append(skeleton.find_bone("upperarm_" + s))
	return _pelvis >= 0 and _neck >= 0 and _head >= 0 and not _spine.has(-1) and not _arms.has(-1) and not _legs[0].has(-1) and not _legs[1].has(-1)


## Once a physics tick: how hard he turns, from the way he really travels.
func turn(velocity: Vector3, delta: float) -> void:
	var v := Vector3(velocity.x, 0.0, velocity.z)
	var rate := 0.0
	if v.length() > 1.0 and _way.length() > 1.0:
		rate = _way.signed_angle_to(v, Vector3.UP) / maxf(delta, 0.001)
	_way = v
	_turning = lerpf(_turning, clampf(rate, -9.0, 9.0), 1.0 - exp(-14.0 * delta))


## He is about to jump, in `seconds`.
func gather(seconds: float, running: bool) -> void:
	_gather_for = maxf(seconds, 0.01)
	_gather_time = 0.0
	_running = running
	_left_ground = -1.0


## Off the ground now.
func launch() -> void:
	_left_ground = 0.0
	_push_leg = -2  # the nearest, found with the next pose


func cancel() -> void:
	_left_ground = 9.0


func land(height: float) -> void:
	_depth = depth_of(height)
	_land = 0.0
	_land_w = 1.0
	_left_ground = 9.0


static func depth_of(height: float) -> float:
	if height < DEPTH[0].x:
		return 0.0
	for i in range(1, DEPTH.size()):
		if height < DEPTH[i].x:
			return lerpf(DEPTH[i - 1].y, DEPTH[i].y, inverse_lerp(DEPTH[i - 1].x, DEPTH[i].x, height))
	return DEPTH[-1].y


func reset() -> void:
	lean = 0.0
	_lean_v = 0.0
	_way = Vector3.ZERO
	_turning = 0.0
	_gather = 0.0
	_left_ground = 9.0
	_land = 9.0


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or delta <= 0.0:
		return
	# --- Lean ---
	var speed := travel.length()
	var want := 0.0
	if lean_on and RUNS.has(clip):
		var most := deg_to_rad(lerpf(LEAN_RUN, LEAN_SPRINT, clampf((speed - 6.3) / 2.3, 0.0, 1.0)))
		want = clampf(atan(speed * _turning / 9.81), -most, most)
		want *= smoothstep(LEAN_FROM, LEAN_ALL, speed) * (1.0 - smoothstep(0.15, 0.8, absf(facing)))
	var steps := maxi(1, ceili(delta / 0.008))
	for i in steps:
		var h := delta / steps
		_lean_v += ((want - lean) * LEAN_SPRING * LEAN_SPRING - 2.0 * LEAN_SPRING * _lean_v) * h
		lean += _lean_v * h

	# --- Down for a jump, or from one ---
	var sink := 0.0
	var bend := 0.0
	var arms := 0.0
	if _left_ground < 0.0:
		_gather_time += delta
		_gather = smoothstep(0.0, 1.0, _gather_time / _gather_for)
		if _gather_time > _gather_for + 0.15:
			_left_ground = 9.0  # he never left
	elif _left_ground < 1.0:
		_left_ground += delta
		_gather *= exp(-16.0 * delta)
		arms = -deg_to_rad(ARMS_UP) * smoothstep(0.0, 0.12, _left_ground) * (1.0 - smoothstep(0.16, 0.5, _left_ground))
	else:
		_gather *= exp(-16.0 * delta)
	sink += (GATHER_RUN if _running else GATHER) * _gather
	bend += deg_to_rad(GATHER_BEND) * _gather
	arms += deg_to_rad(ARMS_BACK) * _gather
	if _land < SINK_TIME + RISE_TIME:
		_land += delta
		var easy := RUNS.has(clip) or clip == CharacterModel.ANIM_LAND or CharacterModel.STANCE_POSES.has(clip) and clip != CharacterModel.ANIM_BLOCK
		_land_w = move_toward(_land_w, 1.0 if easy and _land_w >= 1.0 else 0.0, delta / GIVE_UP)
		var down := sin(minf(_land / SINK_TIME, 1.0) * PI * 0.5)
		if _land > SINK_TIME:
			down = 1.0 - smoothstep(0.0, 1.0, (_land - SINK_TIME) / RISE_TIME)
		var deep := _depth * down * _land_w
		if clip == CharacterModel.ANIM_LAND:  # that clip goes down by itself
			var meters := skeleton.global_basis.get_scale().y
			var up_ := (skeleton.global_basis.inverse() * Vector3.UP).normalized()
			deep = maxf(0.0, deep - maxf(0.0, STANDS - skeleton.get_bone_global_pose(_pelvis).origin.dot(up_) * meters))
		sink += deep
		bend += deg_to_rad(LAND_BEND) * deep
		arms += deg_to_rad(40.0) * deep / 0.4
	if absf(lean) < 0.001 and sink < 0.001 and absf(arms) < 0.005 and (_left_ground < 0.0 or _left_ground > PUSH * 2.0):
		return
	_apply(skeleton, sink, bend, arms)


func _apply(skeleton: Skeleton3D, sink: float, bend: float, arms: float) -> void:
	var meters := skeleton.global_basis.get_scale().y
	var up := (skeleton.global_basis.inverse() * Vector3.UP).normalized()
	var left := skeleton.get_bone_global_rest(_arms[0]).origin - skeleton.get_bone_global_rest(_arms[1]).origin
	left = (left - up * left.dot(up)).normalized()
	var ahead := left.cross(up)
	var pelvis := skeleton.get_bone_global_pose(_pelvis)
	sink = clampf(sink, 0.0, maxf(0.0, pelvis.origin.dot(up) * meters - LOWEST)) / meters
	var feet := [skeleton.get_bone_global_pose(_legs[0][2]), skeleton.get_bone_global_pose(_legs[1][2])]
	var tip := Basis(ahead, -lean)
	pelvis.origin = tip * (pelvis.origin - up * sink)
	pelvis.basis = tip * pelvis.basis
	skeleton.set_bone_global_pose(_pelvis, pelvis)
	if absf(bend) > 0.001:
		for b in _spine:
			_turn(skeleton, b, left, bend / 3.0)
		_turn(skeleton, _neck, left, -bend * 0.3)
		_turn(skeleton, _head, left, -bend * 0.4)
	if absf(lean) > 0.001:
		_turn(skeleton, _neck, ahead, lean * NECK)
		_turn(skeleton, _head, ahead, lean * HEAD)
	if absf(arms) > 0.005 and not held_both:
		_turn(skeleton, _arms[0], left, arms * (1.0 if free_left else 0.35))
		_turn(skeleton, _arms[1], left, arms * (1.0 if free_right else 0.35))
	# The feet: on the ground they stay where they were; the higher, the more they go with the body.
	var right := -(tip * left)
	for i in 2:
		var foot: Transform3D = feet[i]
		var high := foot.origin.dot(up) * meters
		var keep := 1.0 - smoothstep(0.16, 0.45, high) * (1.0 if sink <= 0.0 else 0.5)
		var with_body := Transform3D(tip, Vector3.ZERO) * foot
		with_body.origin -= tip * up * sink
		var at := with_body.interpolate_with(foot, keep)
		if _left_ground >= 0.0 and _left_ground < PUSH * 2.0:
			at = _push(skeleton, i, foot, at, up)
		var leg: Array = _legs[i]
		StanceSteps.bend_leg(skeleton, leg, up, right, at.origin - skeleton.get_bone_global_pose(leg[2]).origin, 0.0)
		var pose := skeleton.get_bone_global_pose(leg[2])
		pose.basis = at.basis
		skeleton.set_bone_global_pose(leg[2], pose)


## The foot nearest the ground stays down a moment longer: that leg straightens and throws him up.
func _push(skeleton: Skeleton3D, i: int, foot: Transform3D, at: Transform3D, up: Vector3) -> Transform3D:
	var world := skeleton.get_global_transform_interpolated()
	if _push_leg == -2:
		var other := skeleton.get_bone_global_pose(_legs[1][2]).origin
		_push_leg = 0 if foot.origin.dot(up) <= other.dot(up) else 1
		_push_spot = world * ((foot if _push_leg == 0 else skeleton.get_bone_global_pose(_legs[1][2])).origin)
	if i != _push_leg:
		return at
	var w := 1.0 - smoothstep(PUSH * 0.6, PUSH * 1.8, _left_ground)
	var to := world.affine_inverse() * _push_spot
	var hip := skeleton.get_bone_global_pose(_legs[i][0]).origin
	var knee := skeleton.get_bone_global_pose(_legs[i][1]).origin
	var ankle := skeleton.get_bone_global_pose(_legs[i][2]).origin
	var long := (hip.distance_to(knee) + knee.distance_to(ankle)) * 0.985
	if hip.distance_to(to) > long:
		to = hip + (to - hip).normalized() * long
	at.origin = at.origin.lerp(to, w)
	return at


static func _turn(skeleton: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(axis, angle) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
