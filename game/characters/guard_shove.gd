extends SkeletonModifier3D
## Shield Bash: a shove from behind the guard.
##
## The libraries have no shove, so this builds one on top of the guard pose. The clip
## CLIP ("cut/Guard_Shove", see CharacterModel._add_cut_clips) is the guard clip's
## first frame held still; WeaponGuard (which runs before this) puts the weapon up in
## its guard for characters without a shield. This then drives the guard forward:
## a short pull back, a hard thrust with the body leaning in and the guarding side's
## shoulder leading, a beat held at full stretch, and back to the guard.
##
## With a shield (CharacterModel.guard_style "") the left arm drives the shield out.
## Without one the weapon hand does (and the second hand too, on a two-handed grip),
## so the braced weapon is rammed forward like a bar.
##
## It reads the animation's own clock, so other players' screens show it too.
## Timings below are in that clip's seconds; the Shield Bash strike's hit window
## (class_bulwark.tres, Strike_bash) is set around the thrust (KEYS[2]).
##
## Not a class_name: loaded with preload, so it needs no rescan of the project.

const CLIP := &"cut/Guard_Shove"
## The clip's length: matches the strike's end_time.
const LENGTH := 0.7

## [time, push (meters the guarding hand moves forward; negative = pulled back)]
const KEYS := [
	[0.00, 0.0],
	[0.07, -0.07],  # gather: the guard drawn in toward the chest
	[0.15, 0.32],   # the shove
	[0.30, 0.29],   # held at full stretch
	[0.62, 0.0],    # back to the guard
]
const PEAK := 0.32
const LEAN := 14.0   # degrees the upper body leans into the shove at its peak
const TWIST := 20.0  # degrees the chest turns so the guarding shoulder leads

const WEAPON_GUARD := preload("res://game/characters/weapon_guard.gd")

var _model: Node3D
var _anim: AnimationPlayer
var _spine_mid := -1
var _chest := -1
## side -> [upper arm, forearm, hand]
var _arms := {}


func setup(skeleton: Skeleton3D, anim: AnimationPlayer, model: Node3D) -> bool:
	_model = model
	_anim = anim
	_spine_mid = skeleton.find_bone("spine_02")
	_chest = skeleton.find_bone("spine_03")
	if _spine_mid < 0 or _chest < 0:
		return false
	for side in ["l", "r"]:
		var arm: Array = []
		for n in ["upperarm_", "lowerarm_", "hand_"]:
			var b := skeleton.find_bone(n + side)
			if b < 0:
				return false
			arm.append(b)
		_arms[side] = arm
	return true


func _process_modification_with_delta(_delta: float) -> void:
	if _anim == null or _anim.current_animation != CLIP:
		return
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	var push := _sample(_anim.current_animation_position)
	var f := push / PEAK

	# Directions in the skeleton's own space, from the way the character faces.
	var to_skel := skeleton.global_basis.orthonormalized().inverse()
	var up := (to_skel * Vector3.UP).normalized()
	var forward := to_skel * _model.global_basis.z
	forward = (forward - up * forward.dot(up)).normalized()
	var right := forward.cross(up).normalized()
	var shoulders := skeleton.get_bone_global_pose(_arms["r"][0]).origin - skeleton.get_bone_global_pose(_arms["l"][0]).origin
	if shoulders.dot(right) < 0.0:
		right = -right  # in case this skeleton is mirrored
		forward = up.cross(right).normalized()

	# Which hands drive the shove: the shield arm, or the weapon hand (plus the
	# second hand on a two-handed grip).
	var style: StringName = _model.get(&"guard_style")
	var sides: Array[String] = []
	if style == &"":
		sides = ["l"]
	else:
		sides = ["r"]
		if WEAPON_GUARD.POSES.get(style, {}).has("off"):
			sides.append("l")

	# Body: lean into it, the guarding shoulder leading (left for a shield).
	var lead := -1.0 if style == &"" else 1.0
	_rotate_bone(skeleton, _spine_mid, right, -deg_to_rad(LEAN) * 0.5 * f)
	_rotate_bone(skeleton, _chest, right, -deg_to_rad(LEAN) * 0.5 * f)
	_rotate_bone(skeleton, _chest, up, lead * deg_to_rad(TWIST) * maxf(f, 0.0))

	# Arms: each driving hand moves straight forward, keeping its angle (the shield
	# face or the braced weapon stays square to the front).
	for side in sides:
		var arm: Array = _arms[side]
		var shoulder := skeleton.get_bone_global_pose(arm[0]).origin
		var elbow := skeleton.get_bone_global_pose(arm[1]).origin
		var hand := skeleton.get_bone_global_pose(arm[2])
		var target := hand.origin + forward * push
		_reach(skeleton, arm, target, elbow - (shoulder + hand.origin) * 0.5)
		var moved := skeleton.get_bone_global_pose(arm[2])
		moved.basis = hand.basis
		skeleton.set_bone_global_pose(arm[2], moved)


## How far the guard is pushed at clip time `t` (meters), smoothly between the keys.
func _sample(t: float) -> float:
	if t <= float(KEYS[0][0]):
		return float(KEYS[0][1])
	for i in range(1, KEYS.size()):
		if t <= float(KEYS[i][0]):
			var k0: Array = KEYS[i - 1]
			var k1: Array = KEYS[i]
			var x: float = (t - float(k0[0])) / (float(k1[0]) - float(k0[0]))
			# The shove bursts out (ease out); everything else eases in and out.
			x = x * (2.0 - x) if i == 2 else smoothstep(0.0, 1.0, x)
			return lerpf(float(k0[1]), float(k1[1]), x)
	return float(KEYS[KEYS.size() - 1][1])


## Two-bone reach: bend the elbow toward `pole` so the hand lands on `target`.
func _reach(skeleton: Skeleton3D, arm: Array, target: Vector3, pole: Vector3) -> void:
	var s := skeleton.get_bone_global_pose(arm[0]).origin
	var e := skeleton.get_bone_global_pose(arm[1]).origin
	var h := skeleton.get_bone_global_pose(arm[2]).origin
	var a := s.distance_to(e)
	var b := e.distance_to(h)
	var to := target - s
	var d := clampf(to.length(), absf(a - b) + 0.01, a + b - 0.01)
	var u := to.normalized()
	var cos_s := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var n := pole - u * pole.dot(u)
	n = n.normalized() if n.length() > 0.001 else Vector3.UP
	var elbow := s + u * a * cos_s + n * a * sqrt(1.0 - cos_s * cos_s)
	_aim(skeleton, arm[0], e - s, elbow - s)
	e = skeleton.get_bone_global_pose(arm[1]).origin
	h = skeleton.get_bone_global_pose(arm[2]).origin
	_aim(skeleton, arm[1], h - e, s + u * d - e)


## Turn a bone (about its own joint) so `from` points along `to`.
func _aim(skeleton: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
	if from.length() < 0.0001 or to.length() < 0.0001:
		return
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(Quaternion(from.normalized(), to.normalized())) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)


func _rotate_bone(skeleton: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	if absf(angle) < 0.0001:
		return
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(axis, angle) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
