class_name LadderClimb
extends SkeletonModifier3D
## Climbing a ladder rung by rung. There is no ladder clip in the animation
## libraries (ClimbUp_1m is a wall mantle), so the hands and feet are placed on
## the actual rungs, two-bone IK for each arm and leg, on top of a standing pose.
##
## It's a pure function of how far up you are (`progress`, in rungs), so it never
## slides: climb down and the same steps run backwards. Diagonal pairs move
## together (left hand with right foot, then right hand with left foot); while one
## pair reaches for the next rung, the other holds the one it's on.
##
## CharacterModel fills in the fields below; Ladder.RUNG_GAP is the rung spacing.

## Fades the whole pose in and out.
var climbing := false
var weight := 0.0
## The ladder's transform in the world: +Y up the rails, +Z toward the climber, rungs on z = 0.
var ladder_xf := Transform3D.IDENTITY
## Climber's height on the ladder in rungs (height / rung gap).
var progress := 0.0
## Highest point on the rails (ladder space): hands never reach above it.
var rail_top := 99.0
var rung_gap := 0.35

const FADE := 0.2
## Hand / foot rung relative to the body's rung (in rungs): hands reach about head height.
const HAND_RUNGS := 4.0
const FOOT_RUNGS := 0.0

var _limbs: Array = []  # {bones, pair, hand, side}


func setup(skeleton: Skeleton3D) -> bool:
	# Left hand + right foot step together (pair 0); right hand + left foot (pair 1).
	var specs := [
		["upperarm_l", "lowerarm_l", "hand_l", 0, true, -1.0],
		["upperarm_r", "lowerarm_r", "hand_r", 1, true, 1.0],
		["thigh_l", "calf_l", "foot_l", 1, false, -1.0],
		["thigh_r", "calf_r", "foot_r", 0, false, 1.0],
	]
	for sp in specs:
		var bones := [skeleton.find_bone(sp[0]), skeleton.find_bone(sp[1]), skeleton.find_bone(sp[2])]
		if bones.has(-1):
			return false
		_limbs.append({"bones": bones, "pair": sp[3], "hand": sp[4], "side": sp[5]})
	return true


## Where pair `k` has its rung, in rungs, and how far through its reach it is (0-1).
## One pair moves while the other is planted, and each moves two rungs at a time.
static func rung_of_pair(k: int, p: float) -> Vector2:
	var u := (p - float(k)) / 2.0
	var base := floorf(u)
	var s := smoothstep(0.5, 1.0, u - base)
	return Vector2(2.0 * base + float(k) + 2.0 * s, s)


func _process_modification_with_delta(delta: float) -> void:
	weight = move_toward(weight, 1.0 if climbing else 0.0, delta / FADE)
	if weight < 0.01:
		return
	var sk := get_skeleton()
	if sk == null:
		return
	var to_sk := sk.global_transform.affine_inverse()
	_lean(sk, to_sk)
	for limb in _limbs:
		var bones: Array = limb["bones"]
		var side: float = limb["side"]
		var rp := rung_of_pair(limb["pair"], progress)
		var reaching := sin(PI * rp.y)
		var local: Vector3
		var pole: Vector3
		if limb["hand"]:
			var y := minf((rp.x + HAND_RUNGS) * rung_gap, rail_top - 0.12)
			local = Vector3(side * 0.2, y, 0.05 + reaching * 0.08)
			pole = Vector3(side * 1.0, -0.6, 0.5)
		else:
			var y := maxf((rp.x + FOOT_RUNGS) * rung_gap, 0.0) + 0.09
			local = Vector3(side * 0.16, y + reaching * 0.05, 0.14 + reaching * 0.08)
			pole = Vector3(side * 0.25, 0.0, -1.0)
		var want := to_sk * (ladder_xf * local)
		var pole_sk := to_sk.basis * (ladder_xf.basis * pole)
		_solve(sk, bones, want, pole_sk, not limb["hand"])


## The body leans in toward the rungs and rolls a little with each step, before the limbs reach.
func _lean(sk: Skeleton3D, to_sk: Transform3D) -> void:
	var right := (to_sk.basis * (ladder_xf.basis * Vector3.RIGHT)).normalized()
	var fwd := (to_sk.basis * (ladder_xf.basis * Vector3.FORWARD)).normalized()
	var roll := sin(PI * progress) * 0.06
	for bone_name in ["spine_01", "spine_02", "spine_03"]:
		var i := sk.find_bone(bone_name)
		if i < 0:
			continue
		var pose := sk.get_bone_global_pose(i)
		pose.basis = Basis(right, -0.07 * weight) * Basis(fwd, roll * weight) * pose.basis
		sk.set_bone_global_pose(i, pose)


## Two-bone IK: put the end bone on `want` (skeleton space), bending the middle joint
## toward `pole`, blended in by `weight`.
func _solve(sk: Skeleton3D, bones: Array, want: Vector3, pole: Vector3, keep_end_basis: bool) -> void:
	var upper := sk.get_bone_global_pose(bones[0])
	var mid := sk.get_bone_global_pose(bones[1])
	var end := sk.get_bone_global_pose(bones[2])
	var s := upper.origin
	var e := mid.origin
	var w := end.origin
	var a := s.distance_to(e)
	var b := e.distance_to(w)
	if a < 0.0001 or b < 0.0001:
		return
	var target := w.lerp(want, weight)
	var d := target - s
	var dist := clampf(d.length(), absf(a - b) + 0.001, (a + b) * 0.999)
	var dn := d.normalized()
	var x := (a * a - b * b + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(a * a - x * x, 0.0))
	var side_dir := pole - dn * pole.dot(dn)
	side_dir = dn.cross(Vector3.RIGHT) if side_dir.length() < 0.001 else side_dir.normalized()
	var new_e := s + dn * x + side_dir * h
	var new_w := s + dn * dist
	var end_basis := end.basis

	upper.basis = _swing(e - s, new_e - s) * upper.basis
	sk.set_bone_global_pose(bones[0], upper)
	mid = sk.get_bone_global_pose(bones[1])
	w = sk.get_bone_global_pose(bones[2]).origin
	mid.basis = _swing(w - new_e, new_w - new_e) * mid.basis
	sk.set_bone_global_pose(bones[1], mid)
	if keep_end_basis:
		end = sk.get_bone_global_pose(bones[2])
		end.basis = end_basis
		sk.set_bone_global_pose(bones[2], end)


static func _swing(from: Vector3, to: Vector3) -> Basis:
	var f := from.normalized()
	var t := to.normalized()
	if f.cross(t).length() < 0.00001:
		return Basis.IDENTITY
	return Basis(Quaternion(f, t))
