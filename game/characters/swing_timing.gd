class_name SwingTiming
extends SkeletonModifier3D
## Puts the parts of a swing in the right order. Some attack clips turn the chest after the arm, or the forearm
## before the upper arm. Here each part plays the clip a moment (at most 45 ms) earlier or later around the
## blow, so the hips are fastest first, then the chest, the upper arm, the forearm and last the weapon.
##
## How much is worked out once for every clip, from the clip itself (study()). The blow itself comes when it
## did: nothing about the timing of an attack changes. Runs straight after Inertia, on the bare clip;
## KineticChain adds the force to it later in the chain and shares its switch and its swings.
## Check: tests/kinetic_check.gd.

const PARTS: Array = [["pelvis"], ["spine_01", "spine_02", "spine_03"], ["clavicle_r", "upperarm_r"], ["lowerarm_r"]]
const CHAIN: Array[String] = ["root", "pelvis", "spine_01", "spine_02", "spine_03", "clavicle_r", "upperarm_r", "lowerarm_r"]
const MOST := 0.045
const STEP := 0.004

var chain: KineticChain
var _anim: AnimationPlayer
var _bones := {}          # bone name -> index
var _rests := {}
static var _known := {}   # clip -> how much earlier each part is taken from the clip (seconds); the same for everyone


func setup(skeleton: Skeleton3D, anim: AnimationPlayer) -> bool:
	_anim = anim
	for n in CHAIN:
		_bones[n] = skeleton.find_bone(n)
		if _bones[n] < 0 and n != "root":
			return false
		_rests[n] = skeleton.get_bone_rest(_bones[n]).basis.get_rotation_quaternion() if _bones[n] >= 0 else Quaternion.IDENTITY
	return true


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or chain == null or _anim == null or not chain.on:
		return
	var clip: StringName = _anim.current_animation
	if clip == &"" or not chain.swings.has(clip) or KineticChain.THRUSTS.has(clip):
		return
	var blow: float = chain.swings[clip][0]
	if not _known.has(clip):
		_known[clip] = study(clip, blow)
	var t := _anim.current_animation_position
	var w := smoothstep(maxf(blow - 0.22, 0.0), maxf(blow - 0.07, 0.05), t) * (1.0 - smoothstep(blow + 0.02, blow + 0.12, t))
	if w <= 0.0:
		return
	var a := _anim.get_animation(clip)
	var early: PackedFloat32Array = _known[clip]
	for i in PARTS.size():
		if absf(early[i]) < 0.001:
			continue
		for n: String in PARTS[i]:
			var track := _track(a, clip, n)
			if track < 0:
				continue
			# the difference between that moment of the clip and this one, so that what other layers left stays
			var now := a.rotation_track_interpolate(track, t)
			var then := a.rotation_track_interpolate(track, clampf(t + early[i] * w, 0.0, a.length))
			skeleton.set_bone_pose_rotation(_bones[n], (skeleton.get_bone_pose_rotation(_bones[n]) * now.inverse() * then).normalized())


## How much earlier (+) or later each part has to come.
func study(clip: StringName, blow: float) -> PackedFloat32Array:
	var a := _anim.get_animation(clip)
	var early := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var long := KineticChain.SWING
	var when := [KineticChain.HIPS_AT, KineticChain.CHEST_AT, KineticChain.UPPER_AT, KineticChain.FORE_AT]
	# the way the forearm goes at the blow is the way of the swing
	var x := _pose(a, clip, blow - STEP, early)
	var y := _pose(a, clip, blow + STEP, early)
	var axis := Inertia._turn(y[3] * x[3].inverse()).normalized()
	for pass_ in 4:
		var list: Array = []
		var from := maxf(0.02, blow - 0.14)
		var n := int((blow + 0.05 - from) / STEP)
		for k in n + 1:
			list.append(_pose(a, clip, from + k * STEP, early))
		for i in 4:
			var best := 0.0
			var at := blow
			for k in range(1, n):
				var v := Inertia._turn((list[k + 1][i] as Quaternion) * (list[k - 1][i] as Quaternion).inverse()).dot(axis)
				if v > best:
					best = v
					at = from + k * STEP
			if best > 0.02:
				early[i] = clampf(early[i] + (at - (blow - when[i] * long)) * 0.7, -MOST, MOST)
	return early


## Hips, chest, upper arm and forearm at a moment of the clip, each part taken that much earlier.
func _pose(a: Animation, clip: StringName, t: float, early: PackedFloat32Array) -> Array[Quaternion]:
	var out: Array[Quaternion] = []
	var q: Quaternion = _rests["root"]
	var i := 0
	for part: Array in PARTS:
		for n: String in part:
			var track := _track(a, clip, n)
			q = q * (a.rotation_track_interpolate(track, clampf(t + early[i], 0.0, a.length)) if track >= 0 else _rests[n] as Quaternion)
		out.append(q.normalized())
		i += 1
	return out


var _tracks := {}

func _track(a: Animation, clip: StringName, bone: String) -> int:
	if not _tracks.has(clip):
		_tracks[clip] = {}
	var mine: Dictionary = _tracks[clip]
	if not mine.has(bone):
		mine[bone] = StrideScale._rotation_track(a, bone)
	return mine[bone]
