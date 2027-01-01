extends "res://tests/wrist_check.gd"
## Checks that no joint bends further than a man's can, in every clip played with something in the hand: shoulder, upper arm roll, elbow,
## forearm roll, arms through the trunk, hip, knee, ankle, back and neck. Same groups and arguments as wrist_check.
##   Godot_console --headless --fixed-fps 60 --path . --script res://tests/run.gd -- joint_check [group ...] [table]
## Degrees. A clip fails when a joint is past its limit in more than SHARE of the frames, or past HARD more than it at any time.

## What each joint can do (the usual clinical ranges, with the collar bone's help at the shoulder).
const LIMITS := {
	"arm_back": 60.0,     # upper arm behind the body's side plane
	"arm_cross": 62.0,    # upper arm across the chest, past straight ahead
	"arm_roll": 95.0,     # upper arm rolled on its length, from how it hangs
	"elbow": 150.0,       # folded
	"elbow_side": 25.0,   # the forearm out of the plane the elbow hinges in, or folded the wrong way
	"fore_roll": 95.0,    # palm turned, from thumb up (the shoulder and wrist lend a little)
	"arm_in": 0.045,      # metres the forearm or elbow is inside the trunk
	# (whole turns, bend and twist together)
	"hip": 140.0, "knee": 155.0, "knee_side": 60.0, "ankle": 75.0, "back": 100.0, "neck": 80.0,
}
const HARD := 15.0
const SHARE := 0.04

var _j := {}
var _n := 0
var _all := {}
var _rest := {}


func _take_bones() -> void:
	super._take_bones()
	_rest.clear()
	for n in _b:
		_rest[n] = sk.get_bone_global_rest(_b[n])


func _run(id: String, clips: Array) -> void:
	for spec: String in clips:
		if _clips.size() > 0 and not Array(_clips).any(func(c): return c in spec):
			continue
		cm.play(&"Idle", 0.0)
		await _wait(0.2)
		_j.clear()
		_n = 0
		_on = true
		for clip in spec.split("+"):
			if cm.has_anim(StringName(clip)):
				cm.play(StringName(clip), 0.08)
				await _wait(minf(cm.anim_length(StringName(clip)), 2.5))
		_on = false
		var text := ""
		var bad := false
		for k: String in _j:
			var joint := k.trim_suffix("_l").trim_suffix("_r")
			var hard := 0.03 if joint == "arm_in" else HARD
			var over: bool = float(_j[k][1]) / maxi(_n, 1) > SHARE or _j[k][0] > LIMITS[joint] + hard
			bad = bad or over
			if over:
				text += "  %s %.*f in %.0f%% at %.2f" % [k, 3 if joint == "arm_in" else 0, _j[k][0], 100.0 * _j[k][1] / maxi(_n, 1), _j[k][2]]
				_all[joint] = _all.get(joint, 0) + 1
		if bad:
			_failures += 1
		if bad or _table:
			print("%s %-18s %-30s%s" % ["BAD" if bad else "ok ", id, spec.get_slice("+", 0), text])


func _exit_tree() -> void:
	print("joint_check: clips past a limit, by joint: ", _all)


func _note(k: String, v: float) -> void:
	var joint := k.trim_suffix("_l").trim_suffix("_r")
	if not _j.has(k):
		_j[k] = [v, 0, 0.0]
	if v > _j[k][0]:
		_j[k][0] = v
		_j[k][2] = cm._anim.current_animation_position
	if v > LIMITS[joint]:
		_j[k][1] += 1


func _measure() -> void:
	if not _on or not is_instance_valid(cm):
		return
	_n += 1
	_frames_all += 1
	var p := {}
	for n in _b:
		p[n] = sk.get_bone_global_pose(_b[n])
	# the chest's own turn since the T-pose: its left, up and forward
	var chest: Basis = (p.spine_03.basis * (_rest.spine_03 as Transform3D).basis.inverse()).orthonormalized()
	var hips: Basis = (p.pelvis.basis * (_rest.pelvis as Transform3D).basis.inverse()).orthonormalized()
	var trunk := _parts().filter(func(q): return q[0] in ["chest", "hips"])
	for s: String in ["l", "r"]:
		var m := 1.0 if s == "l" else -1.0
		var up: Transform3D = p["upperarm_" + s]
		var fore: Transform3D = p["lowerarm_" + s]
		var hand: Transform3D = p["hand_" + s]
		var a := (fore.origin - up.origin).normalized()
		var f := (hand.origin - fore.origin).normalized()
		var d := chest.inverse() * a
		d.x *= m                                  # out, up, forward
		_note("arm_back_" + s, rad_to_deg(asin(clampf(-d.z, -1.0, 1.0))))
		_note("arm_cross_" + s, rad_to_deg(asin(clampf(-d.x, -1.0, 1.0))))
		# roll: from how it lies when it goes the short way there from half raised in front
		var rest_up: Basis = (_rest["upperarm_" + s] as Transform3D).basis.orthonormalized()
		var mid := Vector3(0.5 * m, -0.6, 0.6).normalized()
		var at_mid := Basis(Quaternion((rest_up * Vector3.UP).normalized(), mid)) * rest_up
		var free := Basis(Quaternion(mid, (chest.inverse() * a).normalized())) * at_mid
		var now := (chest.inverse() * up.basis).orthonormalized()
		var bend := a.angle_to(f)
		_note("arm_roll_" + s, rad_to_deg(_flat(free.z, now.y).angle_to(_flat(now.z, now.y))))
		_note("elbow_" + s, rad_to_deg(bend))
		var x := up.basis.x.normalized()
		var side := rad_to_deg(asin(clampf(absf(f.dot(x)), 0.0, 1.0)))
		if f.dot(up.basis.z.normalized()) < 0.0:
			side = maxf(side, rad_to_deg(bend))
		_note("elbow_side_" + s, side)
		_note("fore_roll_" + s, rad_to_deg(_flat(x.cross(f), f).angle_to(_flat(hand.basis.z, f))))
		var deep := 0.0
		for part: Array in trunk:
			var near := Geometry3D.get_closest_points_between_segments(fore.origin, hand.origin, part[1], part[2])
			deep = maxf(deep, part[3] + 0.035 - near[0].distance_to(near[1]) * sk.global_basis.get_scale().x)
		_note("arm_in_" + s, deep)
		var hip: Vector3 = p["thigh_" + s].origin
		var kn: Vector3 = p["calf_" + s].origin
		var an: Vector3 = p["foot_" + s].origin
		var th := (kn - hip).normalized()
		var sh := (an - kn).normalized()
		_note("hip_" + s, rad_to_deg(th.angle_to(hips * Vector3.DOWN)))
		_note("knee_" + s, rad_to_deg(th.angle_to(sh)))
		var foot: Basis = p["foot_" + s].basis * (_rest["foot_" + s] as Transform3D).basis.inverse()
		var shin: Basis = p["calf_" + s].basis * (_rest["calf_" + s] as Transform3D).basis.inverse()
		# a bent knee points where the foot points
		var line := (an - hip).normalized()
		var knee := kn - hip - line * (kn - hip).dot(line)
		_note("knee_side_" + s, rad_to_deg(knee.angle_to(_flat(foot.orthonormalized().z, line))) if knee.length() > 0.09 and an.y < 0.25 else 0.0)   # (in the air it hangs free)
		_note("ankle_" + s, rad_to_deg((shin.orthonormalized().inverse() * foot.orthonormalized()).get_rotation_quaternion().get_angle()))
	_note("back", rad_to_deg((hips.inverse() * chest).get_rotation_quaternion().get_angle()))
	var head: Basis = (p.Head.basis * (_rest.Head as Transform3D).basis.inverse()).orthonormalized()
	_note("neck", rad_to_deg((chest.inverse() * head).get_rotation_quaternion().get_angle()))


static func _flat(v: Vector3, along: Vector3) -> Vector3:
	return (v - along * v.dot(along)).normalized()
