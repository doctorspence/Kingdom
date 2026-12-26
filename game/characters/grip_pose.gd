class_name GripPose
extends SkeletonModifier3D
## Closes a hand round whatever it holds, on top of any animation: each finger curls joint by joint
## until it touches the handle, and the thumb wraps round the other way and rests on the index
## finger. The animations only half-close the fingers (and the mannequin never needed more), so
## without this a weapon's handle went straight through the palm.
##
## The handle sits where CharacterModel._place_in_hand() puts a held item: GRIP, in the hand bone's
## own space (+Y along the fingers, +Z across the knuckles toward the index finger, +X out of the
## palm on the left hand and -X on the right). The finger angles are worked out once, from the
## skeleton's rest pose, so any body on the UAL1 skeleton closes the same way.

## The handle's middle in the left hand bone: out of the palm, level with the knuckles. The right
## hand uses the mirror image (x negated).
const GRIP := Vector3(0.042, 0.13, 0.0)
## A typical handle's radius (sword, mace and shield grips are 0.022 to 0.024).
const GRIP_RADIUS := 0.023
## Half a finger's thickness: the finger's middle line runs this far out from the handle.
const FINGER_HALF := 0.016
## Where the thumb's joints go, in the left hand bone (mirrored for the right): round the handle
## from the wrist side, the tip resting over the index finger.
const THUMB_PATH := [Vector3(0.056, 0.060, 0.042), Vector3(0.088, 0.096, 0.048), Vector3(0.094, 0.138, 0.050)]
## How quickly a hand closes or opens (per second).
const SPEED := 10.0

const FINGERS := ["index", "middle", "ring", "pinky"]

## This body's own handle size and thumb places (a big fist on a long haft closes tighter).
## Set before setup().
var grip_radius := GRIP_RADIUS
var thumb_path: Array = THUMB_PATH

var _model: Node3D
## side -> {hand, mirror, fingers: [[bone, bone, bone]], angles: [[a, a, a]], thumb: [bone x 4], weight}
var _hands := {}


func setup(skeleton: Skeleton3D, model: Node3D) -> bool:
	_model = model
	for side in ["l", "r"]:
		var hand := skeleton.find_bone("hand_" + side)
		if hand < 0:
			return false
		var mirror := -1.0 if side == "r" else 1.0
		var to_hand := skeleton.get_bone_global_rest(hand).affine_inverse()
		var grip := Vector2(GRIP.x * mirror, GRIP.y)
		var fingers: Array = []
		var angles: Array = []
		for f in FINGERS:
			var chain: Array = []
			var pts: Array = []
			for j in ["_01_", "_02_", "_03_", "_04_leaf_"]:
				var b := skeleton.find_bone(f + j + side)
				if b < 0:
					return false
				chain.append(b)
				var p: Vector3 = to_hand * skeleton.get_bone_global_rest(b).origin
				pts.append(Vector2(p.x, p.y))
			fingers.append(chain.slice(0, 3))
			angles.append(_wrap(pts, grip, grip_radius + FINGER_HALF, mirror))
		var thumb: Array = []
		for j in ["_01_", "_02_", "_03_", "_04_leaf_"]:
			var tb := skeleton.find_bone("thumb" + j + side)
			if tb < 0:
				return false
			thumb.append(tb)
		_hands[side] = {"hand": hand, "mirror": mirror, "fingers": fingers, "angles": angles, "thumb": thumb, "weight": 0.0}
	return true


## Bend angles (radians, one per joint) that lay a finger round a circle: each joint turns just far
## enough for the next to touch it. pts: the finger's joints and tip in the hand's x-y plane.
## Curling turns the finger from +Y toward the palm (+X on the left hand, -X on the right).
static func _wrap(pts: Array, centre: Vector2, radius: float, mirror: float) -> Array:
	var out: Array = []
	var p: Vector2 = pts[0]
	var heading := 0.0   # total turn so far
	for i in 3:
		var length: float = (pts[i + 1] as Vector2).distance_to(pts[i])
		var turn := deg_to_rad(110.0)
		for step in 111:
			var a := heading + deg_to_rad(step)
			var tip := p + Vector2(sin(a) * mirror, cos(a)) * length
			if tip.distance_to(centre) <= radius:
				turn = deg_to_rad(step)
				break
		heading += turn
		out.append(turn)
		p += Vector2(sin(heading) * mirror, cos(heading)) * length
	return out


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _model == null:
		return
	for side: String in _hands:
		var h: Dictionary = _hands[side]
		var want := 1.0 if _model.call(&"is_gripping", side) else 0.0
		h.weight = move_toward(h.weight, want, delta * SPEED)
		var w: float = h.weight
		if w <= 0.001:
			continue
		var smooth := w * w * (3.0 - 2.0 * w)
		for i in h.fingers.size():
			var chain: Array = h.fingers[i]
			for j in 3:
				var b: int = chain[j]
				var bent := skeleton.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, h.angles[i][j])
				skeleton.set_bone_pose_rotation(b, skeleton.get_bone_pose_rotation(b).slerp(bent, smooth))
		# the thumb: each joint turned to point at its place round the handle
		var hand_pose := skeleton.get_bone_global_pose(h.hand)
		var thumb: Array = h.thumb
		for j in 3:
			var t: Vector3 = thumb_path[j]
			var target := hand_pose * Vector3(t.x * h.mirror, t.y, t.z)
			_aim(skeleton, thumb[j], thumb[j + 1], target, smooth)


## Turns bone b so its child c points toward `target` (skeleton space), by `amount` (0-1).
static func _aim(skeleton: Skeleton3D, b: int, c: int, target: Vector3, amount: float) -> void:
	var gb := skeleton.get_bone_global_pose(b)
	var gc := skeleton.get_bone_global_pose(c)
	var now := gc.origin - gb.origin
	var want := target - gb.origin
	if now.length_squared() < 1e-10 or want.length_squared() < 1e-10:
		return
	var turn := Quaternion(now.normalized(), want.normalized())
	var parent := skeleton.get_bone_parent(b)
	var parent_basis := skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	var new_global := Basis(turn) * gb.basis
	var local := (parent_basis.inverse() * new_global).get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(b, skeleton.get_bone_pose_rotation(b).slerp(local, amount))
