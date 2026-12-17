extends RefCounted
## The parts of a body a blow can land on, and where each can be cut off. Two bodies: the shared
## humanoid skeleton (players, bandits, knights) and the wolf's.

class Part:
	var id: StringName
	var bone: StringName      # cut along this bone ...
	var end: StringName       # ... toward this one
	var radius: float         # how thick it is (m)
	var cut_from: float       # the cut lands between these shares of the bone's length
	var cut_to: float
	var beyond: float         # the part reaches this far past `end` (m): the head, hands, feet
	var limb: bool            # false = the trunk: nothing comes off

	func _init(i: StringName, b: StringName, e: StringName, r: float, f := 0.0, t := 1.0, past := 0.0, is_limb := true) -> void:
		id = i
		bone = b
		end = e
		radius = r
		cut_from = f
		cut_to = t
		beyond = past
		limb = is_limb


static var _humanoid: Array[Part] = []
static var _wolf: Array[Part] = []


## The parts of this skeleton (empty: a body this doesn't know).
static func of(sk: Skeleton3D) -> Array[Part]:
	if sk == null:
		return []
	if sk.find_bone("upperarm_l") >= 0 and sk.find_bone("neck_01") >= 0:
		if _humanoid.is_empty():
			_humanoid = [
				Part.new(&"head", &"neck_01", &"Head", 0.10, 0.35, 0.85, 0.20),
				Part.new(&"trunk", &"spine_01", &"neck_01", 0.145, 0.0, 1.0, 0.0, false),
				Part.new(&"hips", &"pelvis", &"spine_01", 0.15, 0.0, 1.0, 0.0, false),
			]
			for s in ["_l", "_r"]:
				_humanoid.append(Part.new(StringName("arm" + s), StringName("upperarm" + s), StringName("lowerarm" + s), 0.065, 0.22, 0.92))
				_humanoid.append(Part.new(StringName("forearm" + s), StringName("lowerarm" + s), StringName("hand" + s), 0.05, 0.12, 0.9, 0.12))
				_humanoid.append(Part.new(StringName("thigh" + s), StringName("thigh" + s), StringName("calf" + s), 0.085, 0.42, 0.9))
				_humanoid.append(Part.new(StringName("shin" + s), StringName("calf" + s), StringName("foot" + s), 0.06, 0.08, 0.85, 0.06))
		return _humanoid
	if sk.find_bone("UpperArm_L") >= 0 and sk.find_bone("Shin_L") >= 0:
		if _wolf.is_empty():
			_wolf = [
				Part.new(&"head", &"Neck", &"Head", 0.11, 0.25, 0.8, 0.22),
				Part.new(&"trunk", &"Spine1", &"Neck", 0.17, 0.0, 1.0, 0.0, false),
				Part.new(&"tail", &"Tail1", &"Tail2", 0.05, 0.2, 0.9, 0.2),
			]
			for s in ["_L", "_R"]:
				_wolf.append(Part.new(StringName("arm" + s), StringName("UpperArm" + s), StringName("Forearm" + s), 0.07, 0.45, 0.9))
				_wolf.append(Part.new(StringName("forearm" + s), StringName("Forearm" + s), StringName("FrontFoot" + s), 0.045, 0.1, 0.9, 0.08))
				_wolf.append(Part.new(StringName("thigh" + s), StringName("Thigh" + s), StringName("Shin" + s), 0.08, 0.5, 0.95))
				_wolf.append(Part.new(StringName("shin" + s), StringName("Shin" + s), StringName("RearFoot" + s), 0.045, 0.1, 0.9, 0.12))
		return _wolf
	return []


static func find(sk: Skeleton3D, id: StringName) -> Part:
	for p in of(sk):
		if p.id == id:
			return p
	return null


## The part's two ends right now, in the world.
static func segment(sk: Skeleton3D, p: Part) -> PackedVector3Array:
	var a := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(p.bone)).origin
	var e := sk.get_bone_global_pose(sk.find_bone(p.end))
	var b := sk.global_transform * e.origin
	if p.beyond > 0.0:
		var dir := (b - a).normalized()
		if p.id == &"head":
			dir = (sk.global_transform.basis * e.basis.y).normalized()
		b += dir * p.beyond * sk.global_transform.basis.get_scale().x
	return PackedVector3Array([a, b])
