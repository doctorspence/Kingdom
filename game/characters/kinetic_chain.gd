class_name KineticChain
extends SkeletonModifier3D
## A swing starts at the foot: the back foot pushes, the hips open first, then the chest, the upper arm, the
## forearm and last the weapon. Each part starts later than the one before it and turns fastest later.
##
## Adds turns on top of the attack clip, each with its own clock. Counted from the blow back, as shares of
## the forward swing, the hips are fastest at 17%, the chest at 14, the upper arm at 12, the forearm at 6.5.
## During the wind-up the whole body coils the other way. Wrists are never touched: the last whip comes from
## the elbow. How much of it depends on the weapon: a dagger is mostly arm, a great axe the whole body. A
## thrust pushes forward from the back foot and hardly turns. The timing of blows is not touched.
##
## Runs after CombatBody and before the layers that keep both hands on a long weapon. Everything follows the
## clip and its place in it, so a stopped clip (the freeze of a hit, a held charge) stops this too, and
## every machine shows the same. CharacterModel.learn_swing() tells it when each clip's blow lands.
## Check: tests/kinetic_check.gd.

## When the weapon is fastest in each clip (clip seconds), as measured; any other clip: inside its hit window.
const BLOWS := {
	&"ual2/Sword_Regular_A": 0.27, &"ual2/Sword_Regular_B": 0.28, &"ual2/Sword_Regular_C": 0.69,
	&"ual2/Sword_Heavy_Combo": 0.46, &"ual2/Melee_Hook": 0.26, &"ual2/Sword_Dash": 0.33, &"Sword_Attack": 0.43,
	&"Punch_Jab": 0.20, &"Punch_Cross": 0.24, &"ual2/Sword_Regular_Combo": 0.27,
}
const THRUSTS: Array[StringName] = [&"Punch_Jab", &"Punch_Cross", &"ual2/Sword_Dash"]
## Seconds of the clip the weapon takes from standing still to the blow.
const SWING := 0.17
## When each part is fastest, a share of that before the blow.
const HIPS_AT := 0.17
const CHEST_AT := 0.145
const UPPER_AT := 0.12
const FORE_AT := 0.065
## How far each part turns from coiled to through, at weight 1 (degrees).
const HIPS := 20.0
const CHEST := 13.0
const UPPER := 9.0
const FORE := 7.0
## At weight 1: forward over the front foot at the blow, back before it (degrees; m).
const INTO := 7.0
const DROP := 0.05
const PUSH := 0.06
const THRUST := 0.12

var on := false
## Set by CharacterModel: how heavy the weapon is (1 = a sword) and how hard this blow is.
var mass := 1.0
var hard := 1.0
var swings := {}   # clip -> [blow, hit_end, end, heavy]
var starts := {}   # clip -> when its blow can first land
var tails := {}    # follow-through clip -> the clip it belongs to

var _anim: AnimationPlayer
var _pelvis := -1
var _spine: Array[int] = []
var _look: Array[int] = []
var _arm: Array[int] = []
var _legs: Array = []
var _w := 0.0
var _last := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])


func setup(skeleton: Skeleton3D, anim: AnimationPlayer) -> bool:
	_anim = anim
	_pelvis = skeleton.find_bone("pelvis")
	for n: String in ["spine_01", "spine_02", "spine_03"]:
		_spine.append(skeleton.find_bone(n))
	_look = [skeleton.find_bone("neck_01"), skeleton.find_bone("Head")]
	_arm = [skeleton.find_bone("upperarm_r"), skeleton.find_bone("lowerarm_r"), skeleton.find_bone("upperarm_l")]
	for s: String in ["l", "r"]:
		_legs.append([skeleton.find_bone("thigh_" + s), skeleton.find_bone("calf_" + s), skeleton.find_bone("foot_" + s)])
	return _pelvis >= 0 and not _spine.has(-1) and not _look.has(-1) and not _arm.has(-1) and not _legs[0].has(-1) and not _legs[1].has(-1)


func learn(a: AttackData, clip: StringName, heavy: bool) -> void:
	swings[clip] = [BLOWS.get(clip, lerpf(a.hit_start, a.hit_end, 0.6)), a.hit_end, maxf(a.end_time, a.hit_end + 0.15), heavy]
	if a.recovery_anim != &"":
		tails[a.recovery_anim] = clip


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _anim == null:
		return
	var clip: StringName = _anim.current_animation
	var t := _anim.current_animation_position if clip != &"" else 0.0
	if tails.has(clip):
		clip = tails[clip]
		t += _anim.get_animation(clip).length
	var swinging := on and swings.has(clip)
	_w = move_toward(_w, 1.0 if swinging else 0.0, delta / (0.04 if swinging else 0.14))
	if _w <= 0.0:
		return
	if swinging:
		_last = _shape(clip, t)
	_apply(skeleton, _last, smoothstep(0.0, 1.0, _w))


## [hips, chest, upper arm, forearm (radians, + = to his left), into the blow (radians), down, forward (m)]
func _shape(clip: StringName, t: float) -> PackedFloat32Array:
	var s: Array = swings[clip]
	var blow: float = s[0]
	var heavy: bool = s[3]
	var size := pow(mass, 1.3) * (1.3 if heavy else 0.9) * hard
	var arm := clampf(1.7 - mass * 0.7, 0.45, 1.3)
	var side := -1.0 if String(clip).ends_with("_B") else 1.0
	var thrust := THRUSTS.has(clip)
	var long := minf(SWING * lerpf(0.85, 1.25, clampf(mass - 0.5, 0.0, 1.0)), blow * 0.8)
	var back := 1.0 - smoothstep(s[1], s[2], t)
	var out := PackedFloat32Array()
	var when := [HIPS_AT, CHEST_AT, UPPER_AT, FORE_AT]
	var far := [HIPS * size, CHEST * size, UPPER * arm, FORE * arm]
	for i in 4:
		var at: float = blow - when[i] * long
		var half := long * 0.55
		var go := smoothstep(at - half, at + half, t)  # fastest at `at`
		var coil := smoothstep(0.0, maxf(at - half, 0.03), t) * (1.0 - go)
		out.append(deg_to_rad(far[i]) * side * (go * back * 0.5 - coil * 0.5) * (0.25 if thrust else 1.0))
	var through := smoothstep(blow - long * 0.7, blow + long * 0.3, t) * back
	var load := smoothstep(0.0, maxf(blow - long, 0.03), t) * (1.0 - smoothstep(blow - long * 0.7, blow, t))
	out.append(deg_to_rad(INTO) * (through - load * 0.5) * size)
	out.append(DROP * (through + load * 0.6) * size)
	out.append((THRUST if thrust else PUSH) * (through - load * 0.6) * size)
	return out


func _apply(skeleton: Skeleton3D, s: PackedFloat32Array, w: float) -> void:
	var meters := skeleton.global_basis.get_scale().y
	var up := (skeleton.global_basis.inverse() * Vector3.UP).normalized()
	var left := skeleton.get_bone_global_rest(_arm[2]).origin - skeleton.get_bone_global_rest(_arm[0]).origin
	left = (left - up * left.dot(up)).normalized()
	var ahead := left.cross(up)
	var ankles := [skeleton.get_bone_global_pose(_legs[0][2]).origin, skeleton.get_bone_global_pose(_legs[1][2]).origin]
	var pelvis := skeleton.get_bone_global_pose(_pelvis)
	pelvis.basis = Basis(up, s[0] * w) * pelvis.basis
	pelvis.origin += (ahead * s[6] - up * s[5]) * w / meters
	skeleton.set_bone_global_pose(_pelvis, pelvis)
	for b in _spine:
		BodyMotion._turn(skeleton, b, up, s[1] * w / 3.0)
		BodyMotion._turn(skeleton, b, left, s[4] * w / 3.0)
	for b in _look:  # his eyes stay on the one he hits
		BodyMotion._turn(skeleton, b, up, -(s[0] + s[1]) * w * 0.4)
		BodyMotion._turn(skeleton, b, left, -s[4] * w * 0.4)
	BodyMotion._turn(skeleton, _arm[0], up, s[2] * w)
	BodyMotion._turn(skeleton, _arm[1], up, s[3] * w)
	for i in 2:
		var leg: Array = _legs[i]
		BodyMotion._turn(skeleton, leg[0], up, -s[0] * w)
		StanceSteps.bend_leg(skeleton, leg, up, -left, ankles[i] - skeleton.get_bone_global_pose(leg[2]).origin, 0.0)
