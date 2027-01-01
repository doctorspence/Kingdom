class_name Inertia
extends SkeletonModifier3D
## One move melts into the next, without mixing two clips.
##
## When the clip changes, only the new one plays. What the body was still doing (how far each joint is
## from the new clip's pose, and how fast it was going) is kept and dies away on top of it. So nothing
## jumps, nothing looks like a mixture, and a swing of the body carries on into the next move. Feet that
## are on the ground meanwhile are held by FootLock, which has them step over instead of sliding.
##
## First in the chain, straight after the animation: every other layer works on a whole pose.
## CharacterModel calls begin() for each change, also for the copies of other players and enemies.
## Check: tests/inertia_check.gd.

## Seconds until nothing is left, between easy moves (run to stop, landing to run, attack to idle).
const LEGS := 0.40
const UPPER := 0.46
const HIPS := 0.55
## The speed it still had is gone after this (seconds), and is never more than this (radians a second, m/s).
const CARRY := 0.20
const MOST_TURN := 9.0
const MOST_MOVE := 1.6
## Set by CharacterModel: close enough to be seen, and not on a ladder.
var busy_near := false

var _bones: Array[int] = []
var _kind: PackedByteArray = []      # 0 hips, 1 left leg, 2 right leg, 3 the rest
var _names: Array[StringName] = []
var _last: Array[Quaternion] = []    # as last put out, and the time before
var _before: Array[Quaternion] = []
var _off := PackedVector3Array()     # what was left at the change, as a turn
var _going := PackedVector3Array()   # and how fast
var _hips := Vector3.ZERO            # the same for where the hips are
var _hips_going := Vector3.ZERO
var _hips_last := Vector3.ZERO
var _hips_before := Vector3.ZERO
var _pelvis := -1
var _seen := 0                       # poses recorded since the last reset
var _last_delta := 0.0
var _since := 9.0
var _times := [HIPS, LEGS, LEGS, UPPER]
var _pending := false
var _quick := 0.0
var _falls := false
var _at := Vector3.INF
var _tracks := {}                    # clip -> track of each bone
var _meters := 1.0


func setup(skeleton: Skeleton3D) -> bool:
	_pelvis = skeleton.find_bone("pelvis")
	if _pelvis < 0:
		return false
	var left := skeleton.find_bone("thigh_l")
	var right := skeleton.find_bone("thigh_r")
	for i in skeleton.get_bone_count():
		var n := skeleton.get_bone_name(i)
		if n.contains("leaf") or n == "root" or n.begins_with("loose_"):
			continue
		var up := i
		var kind := 3
		while up >= 0:
			if up == left:
				kind = 1
			elif up == right:
				kind = 2
			up = skeleton.get_bone_parent(up)
		_bones.append(i)
		_names.append(n)
		_kind.append(0 if i == _pelvis else kind)
		_last.append(Quaternion.IDENTITY)
		_before.append(Quaternion.IDENTITY)
	_off.resize(_bones.size())
	_going.resize(_bones.size())
	return true


## The clip has just changed. `quick`: seconds until nothing may be left (attacks, rolls, guard), 0 = an easy
## change. `falls`: from the air, so the fall itself is not carried on.
func begin(quick := 0.0, falls := false) -> void:
	_pending = true
	_quick = quick
	_falls = falls


## Forget everything (teleport, respawn, a ladder).
func reset() -> void:
	_seen = 0
	_since = 9.0
	_pending = false


func busy() -> bool:
	return _since < 1.0


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	var at := skeleton.global_position
	if _at != Vector3.INF and _at.distance_to(at) > maxf(0.5, 25.0 * delta):
		reset()
	_at = at
	if _pending:
		_pending = false
		if _seen >= 2:
			_take(skeleton)
	_since += delta
	var hips_at := skeleton.get_bone_pose_position(_pelvis)
	if _since < HIPS:
		var left: Array[Vector2] = []  # share of the distance, share of the speed (seconds)
		for k in 4:
			var go := minf(CARRY, _times[k])
			left.append(Vector2(_fade(_since / _times[k]), _since * pow(1.0 - _since / go, 3.0) if _since < go else 0.0))
		for i in _bones.size():
			var w := left[_kind[i]]
			if w == Vector2.ZERO:
				continue
			var v := _off[i] * w.x + _going[i] * w.y
			var a := v.length()
			if a > 0.0001:
				skeleton.set_bone_pose_rotation(_bones[i], (Quaternion(v / a, a) * skeleton.get_bone_pose_rotation(_bones[i])).normalized())
		if left[0] != Vector2.ZERO:
			hips_at += _hips * left[0].x + _hips_going * left[0].y
			skeleton.set_bone_pose_position(_pelvis, hips_at)
	if delta <= 0.0:
		return
	# remember what was put out
	var swap := _before
	_before = _last
	_last = swap
	for i in _bones.size():
		_last[i] = skeleton.get_bone_pose_rotation(_bones[i])
	_hips_before = _hips_last
	_hips_last = hips_at
	_last_delta = delta
	_seen += 1


## From 1 to 0 without a corner at either end.
static func _fade(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 - u * u * u * (u * (u * 6.0 - 15.0) + 10.0)


func _take(skeleton: Skeleton3D) -> void:
	_since = 0.0
	_meters = skeleton.global_basis.get_scale().y
	var q := _quick
	_times = [q, q, q, q] if q > 0.0 else [HIPS, LEGS, LEGS, UPPER]
	var dt := maxf(_last_delta, 0.001)
	var clip := _clip_speeds(skeleton)
	for i in _bones.size():
		_off[i] = _turn(_last[i] * skeleton.get_bone_pose_rotation(_bones[i]).inverse())
		_going[i] = (_turn(_last[i] * _before[i].inverse()) / dt - clip[i]).limit_length(MOST_TURN)
	_hips = _hips_last - skeleton.get_bone_pose_position(_pelvis)
	_hips_going = ((_hips_last - _hips_before) / dt).limit_length(MOST_MOVE / _meters)
	if _falls:
		_hips_going = Vector3.ZERO


## How fast each joint of the new clip itself is turning now.
func _clip_speeds(skeleton: Skeleton3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(_bones.size())
	var player := _player(skeleton)
	if player == null or player.current_animation == &"":
		return out
	var clip := player.current_animation
	var a := player.get_animation(clip)
	if not _tracks.has(clip):
		var list := PackedInt32Array()
		var by_name := {}
		for t in a.get_track_count():
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				by_name[StringName(String(a.track_get_path(t)).get_slice(":", 1))] = t
		for n in _names:
			list.append(by_name.get(n, -1))
		_tracks[clip] = list
	var tracks: PackedInt32Array = _tracks[clip]
	var at := player.current_animation_position
	var step := 0.016
	for i in _bones.size():
		if tracks[i] >= 0:
			var x := a.rotation_track_interpolate(tracks[i], at)
			var y := a.rotation_track_interpolate(tracks[i], fposmod(at + step, a.length) if a.loop_mode != Animation.LOOP_NONE else minf(at + step, a.length))
			out[i] = _turn(y * x.inverse()) / step * player.speed_scale
	return out


var _anim: AnimationPlayer

func _player(skeleton: Skeleton3D) -> AnimationPlayer:
	if _anim == null:
		var up: Node = skeleton
		while up and not up is CharacterModel:
			up = up.get_parent()
		_anim = (up as CharacterModel)._anim if up else null
	return _anim


static func _turn(q: Quaternion) -> Vector3:
	if q.w < 0.0:
		q = -q
	var v := Vector3(q.x, q.y, q.z)
	var s := v.length()
	return v * (2.0 * atan2(s, q.w) / s) if s > 1e-6 else v * 2.0
