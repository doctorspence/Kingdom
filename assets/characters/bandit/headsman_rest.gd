extends SkeletonModifier3D
## The Headsman at rest: feet apart, the double axe planted head-down to his right, both hands on
## the end of the haft. Purely visual; the moment he stirs, the carried axe is his weapon again.

const AXE := preload("res://assets/characters/bandit/BD_headsman_axe.scn")
const CALM: Array[StringName] = [&"Idle", &"Sword_Idle", &"ual2/Idle_FoldArms"]
## In the model's own space (before its scale): the end of the haft, and the middle of the blades.
const BUTT := Vector3(-0.05, 1.30, 0.30)
const HEAD := Vector3(-0.66, 0.27, 0.30)
## Along the axe's haft: from the grip (its origin) down to the end of the haft.
const BUTT_DOWN := 0.27
const STANCE := 0.21

var model: Node3D
var _planted: Node3D
var _was_resting := false


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or model == null:
		return
	var axe: Node3D = model.carried_axe()
	# (a boss has no calm post, so this goes by his state, which every machine shares)
	var him := model.get_parent() as Enemy
	var calm := him == null or him.state == Enemy.State.IDLE
	var resting: bool = axe != null and calm and CALM.has(model.current_anim())
	if resting and _planted == null:
		_planted = AXE.instantiate()
		var dir := (HEAD - BUTT).normalized()
		var across := dir.cross(Vector3.BACK).normalized()
		_planted.transform = Transform3D(Basis(across, dir, across.cross(dir)), BUTT + dir * BUTT_DOWN)
		model.add_child(_planted)
	if _planted:
		_planted.visible = resting
	if axe and (resting or _was_resting):
		axe.visible = not resting
	_was_resting = resting
	if not resting:
		return

	var to := sk.global_transform.affine_inverse() * model.global_transform
	var b := to.basis.orthonormalized()
	var right := b * Vector3.RIGHT   # his own left is +X
	var up := b * Vector3.UP
	var fwd := b * Vector3.BACK
	for s: float in [1.0, -1.0]:
		var side := "l" if s > 0.0 else "r"
		var foot := sk.find_bone("foot_" + side)
		var here := sk.get_bone_global_pose(foot)
		var local := to.affine_inverse() * here.origin
		local.x = s * STANCE
		local.z = 0.02
		_reach(sk, "thigh_" + side, "calf_" + side, "foot_" + side, to * local, fwd)
		var after := sk.get_bone_global_pose(foot)
		after.basis = here.basis
		sk.set_bone_global_pose(foot, after)
	var haft := (BUTT - HEAD).normalized()
	var along := (b * haft).normalized()
	for s: float in [1.0, -1.0]:
		var side := "l" if s > 0.0 else "r"
		# fingers wrap across the haft, each hand from its own side
		var fingers := (-right * s + fwd * 0.25).normalized()
		fingers = (fingers - along * fingers.dot(along)).normalized()
		var thumb := along if s < 0.0 else -along
		var spot := BUTT - haft * (0.15 if s > 0.0 else 0.03) + Vector3(0.015 * s, 0.0 if s > 0.0 else 0.02, 0.02 if s > 0.0 else -0.01)
		var pole := (right * s - up * 0.35 - fwd * 0.25).normalized()
		_reach(sk, "upperarm_" + side, "lowerarm_" + side, "hand_" + side, to * spot - fingers * 0.07 - fwd * 0.02, pole)
		var h := sk.find_bone("hand_" + side)
		var pose := sk.get_bone_global_pose(h)
		pose.basis = Basis(fingers.cross(thumb).normalized(), fingers, thumb).orthonormalized()
		sk.set_bone_global_pose(h, pose)


## Two-bone reach to `target`, the joint bending toward `pole`.
func _reach(sk: Skeleton3D, top: String, mid: String, end: String, target: Vector3, pole: Vector3) -> void:
	var i := sk.find_bone(top)
	var j := sk.find_bone(mid)
	var k := sk.find_bone(end)
	var s := sk.get_bone_global_pose(i).origin
	var e := sk.get_bone_global_pose(j).origin
	var w := sk.get_bone_global_pose(k).origin
	var a := s.distance_to(e)
	var c := e.distance_to(w)
	var to := target - s
	var d := clampf(to.length(), absf(a - c) * 1.01, (a + c) * 0.998)
	var u := to.normalized()
	var cs := clampf((a * a + d * d - c * c) / (2.0 * a * d), -1.0, 1.0)
	var n := (pole - u * pole.dot(u)).normalized()
	var bend := s + u * a * cs + n * a * sqrt(1.0 - cs * cs)
	_aim(sk, i, e - s, bend - s)
	e = sk.get_bone_global_pose(j).origin
	w = sk.get_bone_global_pose(k).origin
	_aim(sk, j, w - e, s + u * d - e)


func _aim(sk: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
	var pose := sk.get_bone_global_pose(bone)
	pose.basis = Basis(Quaternion(from.normalized(), to.normalized())) * pose.basis
	sk.set_bone_global_pose(bone, pose)
