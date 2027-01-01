class_name FootLock
extends SkeletonModifier3D
## Keeps a foot where it came down until it lifts again, and puts feet on the real ground.
##
## The walk, run and sprint clips move a planted foot back at not quite the speed of the ground, so it
## slid. Here the part of the sole that carries the weight (heel, then ball, then toes) is held at its
## spot in the world, and the foot rolls over it. After it lifts, the correction fades away in the air.
## The back and arms stay as the clip has them. The hips do too on flat ground; on a slope or stairs
## they come down by the gap the round body shape leaves under him, and they follow a hop up a step.
##
## Everything is worked out where the character is DRAWN (between physics ticks), or the feet would
## tremble. Runs after everything else that moves the legs. Never locks while StanceSteps is stepping.
## Check: tests/foot_lock_check.gd.

## Clips whose feet are held.
const LOCKED: Array[StringName] = [&"Walk", &"Jog_Fwd", &"Sprint", &"Crouch_Fwd", &"gait/Jog", &"gait/Run", &"gait/Sprint"]
## Clips in the air: no ground under these feet.
const AIRBORNE: Array[StringName] = [&"Jump_Start", &"Jump", &"Roll", &"Death01"]
## The sole counts as down below the first height (m) and as lifted above the second.
const DOWN := 0.03
const UP := 0.045
## A held foot may be this far from where the clip has it (m); beyond that it lets go.
const FAR := 0.30
## The leg is never made straighter than this (share of its full length), unless the clip does.
const REACH := 0.985
## and it slows down over the last bit (m).
const EASE := 0.05
## The heel may rise this much more to help a leg that is too short (radians).
const HEEL := 0.6
const RAY_UP := 0.9
const RAY_DOWN := 0.7
## A foot still travelling skims at least this high (m), instead of scraping along before it lands.
const SKIM := 0.018
## A foot that lands this high or lower over the ground is let down onto it (m).
const SETTLE := 0.03
## A foot that is down is turned back by this much at most while the body turns over it (radians).
const TWIST := 0.45
## The most he stands down on a slope or stair (m).
const DOWN_MOST := 0.16
## Rising faster than this (m/s, beyond the slope) is a hop up a step.
const HOP_SPEED := 3.0
## Ground further than this from the slope the character stands on is not for this foot (m).
const STEP := 0.45

## Set by CharacterModel every frame.
var clip: StringName
var stepping := false   # StanceSteps moves the feet now
var climbing := false
var cycle := 0.8        # seconds in one stride
var travel := Vector3.ZERO  # over the ground (m/s)
## Standing and fighting too: a foot stays where it is, and when it ends up in the wrong place it takes a
## small step there instead of sliding (Inertia and KineticChain count on it).
var plants := false
const PLANT_REST := 0.07    # this far off, a foot steps over (m) ...
const PLANT_BACK := 0.34    # ... the back foot in a lunge: it pushes as long as it can
const PLANT_FRONT := 0.12
const PLANT_TIME := 0.13    # seconds for such a step
const PLANT_LIFT := 0.055   # and how high it goes (m)

var _feet: Array[Foot] = []
var _pelvis := -1
var _fit := 0.0         # 0-1, how much the ground counts
var _last := Vector3.INF
var _floor := Vector3.UP
var _hop := 0.0         # how far the hips are still behind a step up (m)
var _down := 0.0        # how far he stands down into a slope (m)


class Foot:
	var other: Foot
	var bones: Array = []          # thigh, calf, foot
	var toe := -1
	var sole: Array[Vector3] = []  # heel and ball in the foot's space, toes in the toe bone's
	var before: Array[Vector3] = []  # those three in the world, a frame ago, as the clip has them
	var down := false
	var spent := false             # let go while still down: wait for the next step
	var late := false              # should be down, but the leg does not get there yet (downhill)
	var pivot := 0
	var spot := Vector3.ZERO       # where the pivot is held (world)
	var off := Vector3.ZERO        # the correction (world, flat)
	var from := Vector3.ZERO       # the correction when it lifted
	var since := 9.0
	var fade := 0.2
	var rise := 0.0                # ground here above the slope under the body (smoothed)
	var tilt := Vector3.UP
	var face := NAN                # which way it pointed when it came down (flat, world)
	var twist := 0.0               # how far it is turned back to that now (radians)
	var twist_from := 0.0
	var skim := 0.0
	var settle := 0.0
	var roll := 0.0                # heel raised by this much more (radians)
	var out: Array[Vector3] = []   # heel, ball and toes as last put out (world)
	var short := 0.0               # how much the leg lacked to get to the ground (m)
	var level := NAN               # the drawn step this foot is on or over (world height)
	var aim := 0.0                 # the one it is going to
	var tread := 0.0               # 0 = goes by the slope of a stair, 1 = by the drawn step
	var stretch := 1.0             # 0-1, how much this foot reaches for lower ground
	var planted := false           # held in place while standing or fighting
	var place := Vector3.ZERO      # where (the ball, world)
	var step := -1.0               # 0-1 while it steps over
	var step_from := Vector3.ZERO  # how far off it was then
	var step_to := Vector3.ZERO
	var step_at := Vector3.ZERO    # and the spot it left (world)


func setup(skeleton: Skeleton3D) -> bool:
	_pelvis = skeleton.find_bone("pelvis")
	for side: String in ["l", "r"]:
		var f := Foot.new()
		f.bones = [skeleton.find_bone("thigh_" + side), skeleton.find_bone("calf_" + side), skeleton.find_bone("foot_" + side)]
		f.toe = skeleton.find_bone("ball_" + side)
		if f.bones.has(-1) or f.toe < 0 or _pelvis < 0:
			return false
		var foot := skeleton.get_bone_global_rest(f.bones[2])
		var toe := skeleton.get_bone_global_rest(f.toe)
		var ahead := toe.origin - foot.origin
		ahead.y = 0.0
		var ball := Vector3(toe.origin.x, 0.0, toe.origin.z)
		f.sole = [foot.affine_inverse() * (ball - ahead * 1.3), foot.affine_inverse() * ball, toe.affine_inverse() * (ball + ahead * 0.5)]
		_feet.append(f)
	return true


## Forget every spot (teleport, respawn).
func reset() -> void:
	_hop = 0.0
	for f in _feet:
		f.down = false
		f.spent = false
		f.off = Vector3.ZERO
		f.since = 9.0
		f.rise = 0.0
		f.face = NAN
		f.twist = 0.0
		f.twist_from = 0.0
		f.skim = 0.0
		f.settle = 0.0
		f.roll = 0.0
		f.out.clear()
		f.level = NAN
		f.short = 0.0
		f.before.clear()
		f.planted = false
		f.step = -1.0


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or delta <= 0.0:
		return
	var body := (skeleton.get_parent() as Node3D).get_global_transform_interpolated() if skeleton.get_parent() is Node3D else skeleton.global_transform
	var world := skeleton.get_global_transform_interpolated()
	var base := body.origin
	var fresh := _last == Vector3.INF or _last.distance_to(base) > maxf(0.5, 25.0 * delta)
	if fresh:
		reset()
	var moved := Vector3.ZERO if fresh else base - _last
	_last = base
	var hips := (world * skeleton.get_bone_global_pose(_pelvis).origin).y - base.y
	var stands := not climbing and not AIRBORNE.has(clip) and hips > 0.34
	if stands and _fit <= 0.0:  # just landed: what the ground was like in the air does not count
		for f in _feet:
			f.rise = 0.0
	_fit = move_toward(_fit, 1.0 if stands else 0.0, delta / (0.03 if plants and stands else 0.12))
	var walking := stands and not stepping and LOCKED.has(clip) and travel.length() > 0.3
	var still := plants and stands and not stepping and not walking
	if _fit <= 0.0 and _feet[0].since > 1.0 and _feet[1].since > 1.0:
		_feet[0].down = false
		_feet[1].down = false
		if plants and AIRBORNE.find(clip) in [0, 1]:
			_clear(skeleton, world, base)
		return
	var space := skeleton.get_world_3d().direct_space_state
	var under := _ground(space, base, base)
	_floor = _floor.lerp(under[1] if under[1].y > 0.6 else Vector3.UP, 1.0 - exp(-20.0 * delta)).normalized()
	# On a slope the round foot of the body's shape hovers a little, and drawn steps lie lower still.
	# He stands down by that much; on flat ground it is nothing.
	var gap: float = base.y - (under[0] if is_nan(under[3]) else minf(under[0], under[3]))
	_down = lerpf(_down, clampf(gap, 0.0, DOWN_MOST) if _floor.y < 0.995 else 0.0, 1.0 - exp(-9.0 * delta))
	# A solid step lifts his whole body at once: the hips come after it smoothly.
	var hop := moved.y + (moved.x * _floor.x + moved.z * _floor.z) / _floor.y
	if stands and hop > HOP_SPEED * delta and hop < 0.4:
		_hop = minf(_hop + hop, 0.25)
	_hop *= exp(-9.0 * delta)
	var lower := (_down + _hop) * _fit
	var was: Array = [skeleton.get_bone_global_pose(_feet[0].bones[2]), skeleton.get_bone_global_pose(_feet[0].toe),
			skeleton.get_bone_global_pose(_feet[1].bones[2]), skeleton.get_bone_global_pose(_feet[1].toe)]
	if lower > 0.001:
		var pose := skeleton.get_bone_global_pose(_pelvis)
		pose.origin += world.basis.inverse() * Vector3(0, -lower, 0)
		skeleton.set_bone_global_pose(_pelvis, pose)
	for i in 2:
		_feet[i].other = _feet[1 - i]
		if not still or not _plant(_feet[i], world * (was[i * 2] as Transform3D), base, space, delta):
			_unplant(_feet[i])
		_do_foot(_feet[i], skeleton, world, base, space, walking, delta, world * (was[i * 2] as Transform3D), world * (was[i * 2 + 1] as Transform3D))
	if not stands and plants and AIRBORNE.find(clip) in [0, 1]:
		_clear(skeleton, world, base)


## Just off the ground, or about to land: no shoe goes through it.
func _clear(skeleton: Skeleton3D, world: Transform3D, base: Vector3) -> void:
	var ray := PhysicsRayQueryParameters3D.create(base + Vector3.UP * 0.3, base + Vector3.DOWN * 1.0, 1)
	var hit := skeleton.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return
	var up := (world.basis.inverse() * Vector3.UP).normalized()
	for f in _feet:
		var foot := world * skeleton.get_bone_global_pose(f.bones[2])
		var toe := world * skeleton.get_bone_global_pose(f.toe)
		var low := minf(minf((foot * f.sole[0]).y, (foot * f.sole[1]).y), (toe * f.sole[2]).y)
		if low < hit.position.y:
			StanceSteps.bend_leg(skeleton, f.bones, up, (world.basis.inverse() * world.basis.x).normalized(), world.basis.inverse() * Vector3(0, hit.position.y - low, 0), 0.0)


## Most flights are a smooth slope with steps drawn on it. This tells the feet where the steps are:
## `from` the floor in front of the first riser `to` the back of the last tread, in the space of the
## shape's body. The slope is still what one walks on.
static func mark_treads(shape: CollisionShape3D, from: Vector3, to: Vector3, count: int) -> void:
	shape.set_meta(&"treads", [from, to, count])


## The height (world) of the drawn step at `at`, for a ray's `hit`; NAN when there are none.
## `edges`: of the line along the steps' edges instead.
static func tread_height(hit: Dictionary, at: Vector3, edges := false) -> float:
	var body := hit.collider as CollisionObject3D
	if body == null or hit.shape < 0:
		return NAN
	var shape := body.shape_owner_get_owner(body.shape_find_owner(hit.shape)) as Node
	if shape == null or not shape.has_meta(&"treads"):
		return NAN
	var t: Array = shape.get_meta(&"treads")
	var from: Vector3 = body.global_transform * (t[0] as Vector3)
	var way: Vector3 = body.global_transform * (t[1] as Vector3) - from
	var flat := Vector3(way.x, 0, way.z)
	var step: float = (at - from).dot(flat) / flat.length_squared() * t[2] + 1.0
	if not edges:
		step = floorf(step)
	return from.y + way.y * clampf(step, 0.0, t[2]) / t[2]


func _do_foot(f: Foot, skeleton: Skeleton3D, world: Transform3D, base: Vector3, space: PhysicsDirectSpaceState3D, walking: bool, delta: float, foot: Transform3D, toe: Transform3D) -> void:
	var sole: Array[Vector3] = [foot * f.sole[0], foot * f.sole[1], toe * f.sole[2]]
	var low := 0
	for i in 3:
		if sole[i].y < sole[low].y - 0.004:
			low = i
	var height := sole[low].y - base.y  # as on flat ground: the clip decides when a foot is down

	# --- Down or not ---
	var slips := 0.0
	var speed := travel.length()
	if f.before.size() == 3:
		var v := (sole[low] - f.before[low]) / delta
		v.y = 0.0
		slips = v.length()
		if f.planted:
			pass  # _plant() has it
		elif f.down:
			var next := f.pivot
			if low != f.pivot:  # it rolls on: from heel to ball, from ball to toes
				next = low
				f.spot = f.out[low]
				f.pivot = next
			var want := f.spot - sole[f.pivot]
			want.y = 0.0
			if not walking or height > UP or slips > speed * 0.65 + 0.8:
				_let_go(f, false)
			elif want.length() > FAR:
				_let_go(f, true)
			else:
				f.off = want
		elif height > UP:
			f.spent = false
			f.late = false
		elif walking and height < DOWN and f.short >= 0.02:
			f.late = true
		elif walking and not f.spent and f.short < 0.02 and height < DOWN and slips < (speed * 0.9 + 1.0 if f.late else speed * 0.45 + 0.5):
			f.down = true
			f.pivot = low
			f.spot = sole[low] + f.off
	f.before = sole
	if f.planted:
		f.down = f.step < 0.0
		f.pivot = 1
		f.off = f.place - sole[1]
		f.off.y = 0.0
		f.spot = f.place
	elif not f.down:
		f.since += delta
		f.off = f.from * (1.0 - smoothstep(0.0, 1.0, f.since / f.fade))

	# in a bend the body turns over a foot that is down: the foot keeps pointing where it did
	var points_to := Vector2(sole[1].x - sole[0].x, sole[1].z - sole[0].z)
	if f.down and walking and points_to.length() > 0.02:
		if is_nan(f.face):
			f.face = points_to.angle() - f.twist
		f.twist = clampf(wrapf(points_to.angle() - f.face, -PI, PI), -TWIST, TWIST)
		f.twist_from = f.twist
	else:
		f.face = NAN
		f.twist = f.twist_from * (1.0 - smoothstep(0.0, 1.0, f.since / f.fade)) if walking else f.twist * exp(-15.0 * delta)
		if not walking:
			f.twist_from = f.twist

	f.skim = lerpf(f.skim, SKIM * smoothstep(0.5, 2.5, slips) if walking and not f.down else 0.0, 1.0 - exp(-90.0 * delta))
	if f.planted and f.step >= 0.0:
		f.skim = PLANT_LIFT * clampf(f.step_from.length() / 0.25, 0.45, 1.2) * sqrt(maxf(sin(PI * f.step), 0.0))  # up at once and down late, so it never scrapes along
	f.settle = lerpf(f.settle, clampf(height, 0.0, SETTLE) if f.down and low < 2 else 0.0, 1.0 - exp(-22.0 * delta))

	# --- The ground under it ---
	var flat := _fit * (1.0 - smoothstep(0.02, 0.16, height))  # the sole follows the slope as it comes down
	var turn := Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, f.tilt), flat) if f.tilt.y < 0.9995 else Quaternion.IDENTITY
	if absf(f.twist) > 0.001:
		turn = turn * Quaternion(Vector3.UP, f.twist)
	var at := sole[low] + f.off
	# over a stair it swings above the edges of the steps, and comes down on a step
	var landing := 1.0 if f.down or not walking else (1.0 - smoothstep(0.04, 0.13, height)) * (1.0 - smoothstep(3.0, 8.0, slips))
	f.tread = lerpf(f.tread, landing, 1.0 - exp(-40.0 * delta))
	var heel := _ground(space, at + turn * (sole[0] - sole[low]), base)
	var tip := _ground(space, at + turn * (sole[1] - sole[low]), base)
	var toes := _ground(space, at + turn * (sole[2] - sole[low]), base)
	var step := NAN if is_nan(heel[3]) and is_nan(tip[3]) else maxf(-INF if is_nan(heel[3]) else heel[3], -INF if is_nan(tip[3]) else tip[3])
	if is_nan(step):
		f.level = NAN
	else:  # one step for the whole foot, and the same one until it lifts
		if is_nan(f.level):
			f.level = step
			f.aim = step
		if not f.down:
			f.aim = step
		f.level = lerpf(f.level, f.aim, 1.0 - exp((-40.0 if f.aim > f.level else -14.0) * (2.0 if f.down else 1.0) * delta))
		for g: Array in [heel, tip, toes]:
			var y := lerpf(maxf(g[0], g[4] if not is_nan(g[4]) else -INF), f.level, f.tread)
			g[2] += y - g[0]
			g[0] = y
			g[1] = (g[1] as Vector3).lerp(Vector3.UP, f.tread).normalized()
	var normal: Vector3 = heel[1] + tip[1]
	normal = normal.normalized() if normal.length() > 0.1 and heel[1].dot(tip[1]) > 0.9 else Vector3.UP
	f.tilt = f.tilt.lerp(normal, 1.0 - exp(-25.0 * delta)).normalized()
	var here: Array = heel if low == 0 else tip
	f.rise = lerpf(f.rise, here[2], 1.0 - exp((-45.0 if f.down else -18.0) * delta))
	# in the air under the middle of the foot, on the ground under the part that carries him
	var middle := (sole[0] + sole[1]) * 0.5 + f.off
	var lift := _plane(middle.lerp(at, flat), base) - base.y + f.rise
	var ahead := smoothstep(-0.05, 0.15, (foot.origin - base).dot(travel / speed)) if walking and not f.down else 1.0
	f.stretch = lerpf(f.stretch, ahead, 1.0 - exp((-60.0 if f.down else -30.0) * delta))
	if lift < 0.0:  # lower ground is only reached for as the foot comes down to it
		lift *= f.stretch * (1.0 - smoothstep(0.03, 0.2, height))
	else:  # a foot swinging up behind him (downhill) is high enough by itself
		lift *= lerpf(0.35, 1.0, maxf(f.stretch, 1.0 - smoothstep(0.03, 0.2, height)))
	if not is_nan(f.level):
		lift = lerpf(lift, f.level - base.y, f.tread)
	lift = (lift - f.settle) * _fit

	var ankle := at + turn * (foot.origin - sole[low]) + Vector3.UP * lift
	var points: Array[Vector3] = []
	for p in sole:
		points.append(at + turn * (p - sole[low]) + Vector3.UP * lift)
	# never in the ground (a pose that dips into flat ground by itself may, unless he walks)
	var sunk := 0.0
	for i in 3:
		var ground: float = [heel, tip, toes][i][0]
		var allowed := 0.0 if walking or f.down or f.planted else minf(sole[i].y - base.y, 0.0)
		sunk = maxf(sunk, ground + allowed + f.skim - points[i].y)
	ankle.y += clampf(sunk, 0.0, STEP) * _fit
	f.out = points
	f.short = 0.0
	if (ankle - foot.origin).length() < 0.0005 and f.roll < 0.002 and _down + _hop < 0.001 and turn.is_equal_approx(Quaternion.IDENTITY):
		return

	# --- The leg ---
	var hip := world * skeleton.get_bone_global_pose(f.bones[0]).origin
	var knee := world * skeleton.get_bone_global_pose(f.bones[1]).origin
	var now := world * skeleton.get_bone_global_pose(f.bones[2]).origin
	var leg := hip.distance_to(knee) + knee.distance_to(now)
	var most := maxf(REACH * leg, hip.distance_to(now))
	var ball := maxi(f.pivot, 1)
	var pivot := points[ball] + Vector3.UP * clampf(sunk, 0.0, STEP) * _fit
	var axis := (ankle - pivot).cross(Vector3.UP)
	axis = axis.normalized() if axis.length() > 0.001 else Vector3.RIGHT
	var need := 0.0
	if f.down and f.pivot > 0 and hip.distance_to(ankle) > most:  # roll further over the ball
		var lo := 0.0
		need = HEEL
		for i in 8:
			var mid := (lo + need) * 0.5
			if hip.distance_to(pivot + (ankle - pivot).rotated(axis, mid)) > most:
				lo = mid
			else:
				need = mid
	f.roll = maxf(need, f.roll * exp((-25.0 if f.down else -9.0) * delta))
	var unrolled := turn
	if f.roll > 0.002:
		ankle = pivot + (ankle - pivot).rotated(axis, f.roll)
		turn = Quaternion(axis, f.roll) * turn
	# the last bit before the leg is straight comes gently
	var far := hip.distance_to(ankle)
	var ease_from := maxf(most - EASE, hip.distance_to(now))
	var room := most - ease_from
	var short := far - most if room < 0.002 else (far - (most - room * exp(-(far - ease_from) / room)) if far > ease_from else 0.0)
	f.short = maxf(short, 0.0)
	if short > 0.0:
		ankle += (hip - ankle).normalized() * short
		if short > 0.04 and f.down:
			_let_go(f, true)
	var to_skel := world.affine_inverse()
	var up := (to_skel.basis * Vector3.UP).normalized()
	var sole_was := skeleton.get_bone_global_pose(f.bones[2]).basis
	var right := (to_skel.basis * world.basis.x).normalized()
	StanceSteps.bend_leg(skeleton, f.bones, up, right, to_skel * ankle - to_skel * now, 0.0)
	if not turn.is_equal_approx(Quaternion.IDENTITY):
		var pose := skeleton.get_bone_global_pose(f.bones[2])
		pose.basis = to_skel.basis * Basis(turn) * world.basis * sole_was
		var toe_pose := skeleton.get_bone_global_pose(f.toe)
		skeleton.set_bone_global_pose(f.bones[2], pose)
		if f.roll > 0.002 and ball == 1:  # the toes stay flat while the heel comes up
			var toe_was := toe_pose.basis
			toe_pose = skeleton.get_bone_global_pose(f.toe)
			toe_pose.basis = to_skel.basis * Basis(unrolled) * world.basis * toe_was
			skeleton.set_bone_global_pose(f.toe, toe_pose)


## Standing or fighting: this foot keeps its place, or is on its way to a better one. False: the clip has it in the air.
func _plant(f: Foot, foot: Transform3D, base: Vector3, space: PhysicsDirectSpaceState3D, delta: float) -> bool:
	var ball := foot * f.sole[1]
	if ball.y - base.y > (UP + 0.06 if f.planted else UP):
		return false
	var under := PhysicsRayQueryParameters3D.create(base + Vector3.UP * 0.4, base + Vector3.DOWN * 0.3, 1)
	if space.intersect_ray(under).is_empty():
		return false  # he is in the air, whatever the clip
	if not f.planted:
		f.planted = true
		f.step = -1.0
		f.place = ball + f.off
	var gap := f.place - ball
	gap.y = 0.0
	if f.step < 0.0:
		var most := PLANT_REST
		var speed := travel.length()
		if speed > 0.6:  # a lunge: the front foot goes, the back one pushes until the leg is straight
			most = PLANT_BACK if (ball - base).dot(travel) < 0.0 else PLANT_FRONT
		if gap.length() > most and (f.other.step < 0.0 or gap.length() > most * 2.5):
			f.step = 0.0
			f.step_from = gap
			f.step_at = f.place
	if f.step >= 0.0:
		f.step += delta / PLANT_TIME
		# from the spot it stood on to where the clip has it by then: it does not move while it is still down
		if f.step < 0.7:  # and then it comes down at one spot
			f.step_to = ball
		f.place = f.step_at.lerp(f.step_to, smoothstep(0.06, 0.9, f.step))
		if f.step >= 1.0:
			f.step = -1.0
	else:
		f.place = ball + gap
	return true


func _unplant(f: Foot) -> void:
	if not f.planted:
		return
	f.planted = false
	f.step = -1.0
	f.down = false
	f.spent = false
	f.from = f.off
	f.since = 0.0
	f.fade = 0.14


func _let_go(f: Foot, early: bool) -> void:
	if f.planted:
		f.step = 0.0
		f.step_from = f.off
		f.step_at = f.place
		return
	f.down = false
	f.spent = early
	f.from = f.off
	f.since = 0.0
	f.fade = clampf(cycle * 0.38, 0.1, 0.35)


## The slope the character stands on, carried on to `at` (height in the world).
func _plane(at: Vector3, base: Vector3) -> float:
	return base.y - ((at.x - base.x) * _floor.x + (at.z - base.z) * _floor.z) / _floor.y


## [height in the world, normal, height above the slope under the body, height of the drawn step or NAN,
## height of the line along the edges of the drawn steps]
func _ground(space: PhysicsDirectSpaceState3D, at: Vector3, base: Vector3) -> Array:
	var flat := _plane(at, base)
	var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, base.y + RAY_UP, at.z), Vector3(at.x, base.y - RAY_DOWN, at.z), 1)
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or absf(hit.position.y - flat) > STEP:
		return [flat, _floor, 0.0, NAN, -INF]
	return [hit.position.y, hit.normal if hit.normal.y > 0.6 else Vector3.UP, hit.position.y - flat, tread_height(hit, at), tread_height(hit, at, true)]
