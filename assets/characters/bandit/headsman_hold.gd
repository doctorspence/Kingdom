extends SkeletonModifier3D
## Seats the Headsman's planted axe in his hands. A hand is placed so the haft runs through the spot
## the fingers close round (GripPose.GRIP), never just "near" it.
##
## Calm: the axe is planted head-down to his right, both hands on the end of the haft, feet apart.
## Stirred: he carries and swings it like the player's own Executioner's Axe (two_hand_hold.gd).
## Purely visual: attack timings and hits don't come from the hands.

const AXE := preload("res://assets/characters/bandit/BD_headsman_axe.scn")
const CALM: Array[StringName] = [&"Idle", &"Sword_Idle", &"ual2/Idle_FoldArms"]
## In the model's own space (before its scale): the end of the haft, and the middle of the blades.
const BUTT := Vector3(0.03, 1.23, 0.27)
const HEAD := Vector3(-0.61, 0.24, 0.3)
## Heights along the axe (its own Y; the end of the haft is at -0.29, the blade at about 0.94).
const BUTT_Y := -0.29
const REST_RIGHT := -0.075   # (the axe leans to his right: the right hand is the lower one)
const REST_LEFT := -0.205
const STANCE := 0.21

var model: Node3D
var _planted: Node3D
var _was_resting := false
## How far each hand ended up from the haft it should be round (0 = seated). For the tests.
var miss := {"l": 0.0, "r": 0.0}
var _hands := {"l": false, "r": false}


## True while this hold has that hand on the haft (the model closes its fingers).
func has_hand(side: String) -> bool:
	return _hands.get(side, false)


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or model == null:
		return
	_hands = {"l": false, "r": false}
	var axe: Node3D = model.carried_axe()
	if axe == null:
		return
	# (a boss has no calm post, so this goes by his state, which every machine shares)
	var him := model.get_parent() as Enemy
	var resting: bool = (him == null or him.state == Enemy.State.IDLE) and CALM.has(model.current_anim())
	if resting and _planted == null:
		_planted = AXE.instantiate()
		var dir := (HEAD - BUTT).normalized()
		var across := dir.cross(Vector3.BACK).normalized()
		_planted.transform = Transform3D(Basis(across, dir, across.cross(dir)), BUTT - dir * BUTT_Y)
		model.add_child(_planted)
	if _planted:
		_planted.visible = resting
	if resting or _was_resting:
		axe.visible = not resting
	_was_resting = resting
	if resting:
		_rest(sk)


func _rest(sk: Skeleton3D) -> void:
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
	var along := (to.basis * _planted.transform.basis.y).normalized()   # toward the head
	for s: float in [1.0, -1.0]:
		var side := "l" if s > 0.0 else "r"
		var point: Vector3 = to * (_planted.transform * Vector3(0, REST_LEFT if s > 0.0 else REST_RIGHT, 0))
		# fingers cross the haft from each hand's own side, knuckles forward, palms to his body
		var fingers := _square_to(-right * s - up * 0.25, along)
		var thumb := along
		if (fingers.cross(thumb) * s).dot(fwd) > 0.0:
			thumb = -along
		var pole := (right * s - up * 0.35 - fwd * 0.2).normalized()
		_seat(sk, side, point, fingers, thumb, pole)


static func _square_to(v: Vector3, along: Vector3) -> Vector3:
	var out := v - along * v.dot(along)
	return out.normalized() if out.length() > 0.001 else along.cross(Vector3.RIGHT).normalized()


static func _hand_basis(fingers: Vector3, thumb: Vector3) -> Basis:
	return Basis(fingers.cross(thumb).normalized(), fingers, thumb).orthonormalized()


## Where the wrist has to be for the haft at `point` to sit in the grip.
static func _wrist(side: String, point: Vector3, fingers: Vector3, thumb: Vector3) -> Vector3:
	var mirror := 1.0 if side == "l" else -1.0
	return point - _hand_basis(fingers, thumb) * Vector3(GripPose.GRIP.x * mirror, GripPose.GRIP.y, GripPose.GRIP.z)


## Puts a hand round the haft: `point` on the haft, `thumb` along it, `fingers` across it.
func _seat(sk: Skeleton3D, side: String, point: Vector3, fingers: Vector3, thumb: Vector3, pole: Vector3) -> void:
	_reach(sk, "upperarm_" + side, "lowerarm_" + side, "hand_" + side, _wrist(side, point, fingers, thumb), pole)
	var h := sk.find_bone("hand_" + side)
	var pose := sk.get_bone_global_pose(h)
	pose.basis = _hand_basis(fingers, thumb)
	sk.set_bone_global_pose(h, pose)
	_hands[side] = true
	miss[side] = pose.origin.distance_to(_wrist(side, point, fingers, thumb))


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
