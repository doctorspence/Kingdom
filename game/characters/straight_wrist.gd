extends SkeletonModifier3D
## Straight wrists, and weapons kept out of the body (owner, 2026-12-29: "the wrist on these models shouldn't really flex or bend
## for any reason", "correct angle holding weapons ... so they don't clip through body or head").
##
## The clips and the poses built on them (guard, two hands on a haft, chops, bows ...) say where a held thing is and which way it points.
## They also turned the hand to get there, up to 130 degrees at the wrist. This runs after all of them and does it the way an arm can:
## - The hand always follows on from the forearm. Forearm and hand are one stiff piece that ends at the grip.
## - The elbow swings round (on the circle it is free to move on) until that piece meets the handle at a comfortable angle.
## - What is left goes into the grip: the handle lies a little diagonally in the palm (TILT), as a real sword does. GripPose closes the
##   fingers round it at that angle.
## - Only when that isn't enough does the weapon itself turn, and as little as possible.
## - A blade or shaft that would go through the head, trunk or legs is turned aside, together with the arms that hold it.
## Purely visual, and worked out from the pose every machine already shares: hits and timings don't come from the hands.
##
## Not a class_name: loaded with preload, so it needs no rescan of the project.

## How far the handle may lie from square across the palm: toward the wrist, toward the fingertips (radians). One hand, and both.
const TILT := [deg_to_rad(-15.0), deg_to_rad(35.0)]
const TILT_BOTH := [deg_to_rad(-30.0), deg_to_rad(40.0)]
## A shield's board lies along the forearm: only this much off (radians).
const BOARD := deg_to_rad(4.0)
## An empty hand may bend this much (radians).
const LOOSE := deg_to_rad(8.0)
## How far the elbow may swing from where the clip has it (radians), and how fast (per second).
const SWING := deg_to_rad(85.0)
const SWING_SPEED := deg_to_rad(1440.0)
## Of a hand rolled on the forearm, the wrist takes this many radians and then this share; the elbow takes the rest.
const ROLL_FREE := deg_to_rad(20.0)
const ROLL_SHARE := 0.3
## A weapon is kept this far off the body (m), and given back to the clip when it would have to turn or move more than this.
const PAD := 0.03
const PAD_BOARD := 0.06   # a shield: clear of belts and pouches
const BOARD_CLEAR := 0.05 # a weapon, from the middle of the shield it is in front of or behind
const BOARD_EDGE := 1.3   # ... out to this far from its middle (squared, 1 = 85% of the way to the rim)
const MOST_TURN := deg_to_rad(110.0)
const MOST_SHIFT := 0.28
## The weapon leaves the clip's own line no faster than this (radians and metres per second): a swing that has to cross to the other side of
## the body goes there quickly, it doesn't jump.
const TURN_SPEED := deg_to_rad(1100.0)
const SHIFT_SPEED := 5.0
## What a shoulder, elbow and forearm can do without strain (radians): the upper arm rolled from how it hangs, the palm turned from thumb up,
## the upper arm across the chest and behind the back. Past these the elbow looks for a better place (_comfort).
const ARM_ROLL := deg_to_rad(80.0)
const ARM_ROLL_MOST := deg_to_rad(86.0)   # from here on it counts three times for one hand: a forearm can hand its share on to the weapon (_unroll), a shoulder can't
const FORE_ROLL := deg_to_rad(75.0)
const ARM_CROSS := deg_to_rad(40.0)
const ARM_BACK := deg_to_rad(50.0)
const HINGE_FREE := deg_to_rad(35.0)     # an empty arm: this far the upper arm just rolls to the way the clip bends the elbow
const ELBOW_MOST := deg_to_rad(146.0)
## ... and where the weapon itself gives way: no elbow would do, so it turns on the forearm, or its grip comes out in front of the body.
const FORE_MOST := deg_to_rad(88.0)
const WHOLE_MOST := deg_to_rad(165.0)    # a straight arm: shoulder and forearm together
const EASE_OUT := 0.07                   # metres a frame for each radian too far (fades with KEEP)
## How fast the arm may turn the weapon at the very end, after everything else has had its say (radians per second).
const LAST_WORD := deg_to_rad(420.0)
const EASE_SPEED := deg_to_rad(1000.0)   # how fast it goes there (per second)
## How much of last frame's way round the body is kept (per frame at 60 a second), so a weapon stays on one side of it.
const KEEP := 0.86
## Further from the camera than this (m) weapons aren't kept off the body, and further than NEAR only the wrists are straightened.
const MID := 16.0
const NEAR := 32.0

const GRIP_IN := 0.13   # GripPose.GRIP.y: from the wrist to the handle
const GRIP_OUT := 0.042 # GripPose.GRIP.x: the handle's middle, out from the palm

var _model: CharacterModel
var _arms := {}        # side -> [upper arm, forearm, hand]
var _upper := {}       # side -> length (skeleton space)
var _fore := {}
var _body := {}        # name -> bone
var _chest := Basis()  # the chest's turn since the T-pose, this frame
var _chest_rest := Basis()
var _hang := {}        # side -> [upper arm half raised in front (chest space), its frame there]: the middle of what a shoulder can do
var _ease := {"l": 0.0, "r": 0.0}   # how far the elbow is from the clip's, for comfort
var _total := {"l": 0.0, "r": 0.0}  # the hand's roll on the shoulder, last frame
var _swing := {"l": 0.0, "r": 0.0}
## side -> how the handle lies in that hand (radians, + = its head toward the fingertips). GripPose reads this.
var tilt := {"l": 0.0, "r": 0.0}
var _turn := {"l": Quaternion.IDENTITY, "r": Quaternion.IDENTITY}   # way round the body: the weapon's turn ...
var _shift := {"l": Vector3.ZERO, "r": Vector3.ZERO}                # ... and its grip's move
var _extents := {}     # item id -> [low end, high end] along its handle, or the half sizes of a board
var _near := true
var _mid := true
var _cam: Camera3D
var _look := 0.0

# what _solve() found
var _elbow := Vector3.ZERO
var _along := Vector3.ZERO     # the forearm and hand
var _out := Vector3.ZERO       # hand +X
var _short := Vector3.ZERO     # how much further the grip was than the arm reaches
var _angle := 0.0
var _bend := Vector3.ZERO      # the way the elbow points, square to the line from shoulder to grip
## side -> the way the clip points the weapon. For the tests.
var _was := {"l": Quaternion.IDENTITY, "r": Quaternion.IDENTITY}   # _turn as the last frame left it
var meant := {"l": Vector3.ZERO, "r": Vector3.ZERO}


func setup(skeleton: Skeleton3D, model: CharacterModel) -> bool:
	_model = model
	for side in ["l", "r"]:
		var arm: Array[int] = []
		for n in ["upperarm_", "lowerarm_", "hand_"]:
			var b := skeleton.find_bone(n + side)
			if b < 0:
				return false
			arm.append(b)
		_arms[side] = arm
		_upper[side] = skeleton.get_bone_rest(arm[1]).origin.length()
		_fore[side] = skeleton.get_bone_rest(arm[2]).origin.length()
		var top := skeleton.get_bone_global_rest(arm[0]).basis.orthonormalized()
		var half := Vector3(0.5 if side == "l" else -0.5, -0.6, 0.6).normalized()
		_hang[side] = [half, Basis(Quaternion(top.y, half)) * top]
	for n in ["pelvis", "spine_01", "spine_03", "neck_01", "Head", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]:
		_body[n] = skeleton.find_bone(n)
		if _body[n] < 0:
			return false
	_chest_rest = skeleton.get_bone_global_rest(_body.spine_03).basis.orthonormalized().inverse()
	return true


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or _model == null or _model.on_ladder():
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		_cam = get_viewport().get_camera_3d()
		var far := _cam.global_position.distance_squared_to(sk.global_position) if _cam else 0.0
		_near = far < NEAR * NEAR
		_mid = far < MID * MID
	delta = clampf(delta, 0.0, 0.1)
	_chest = (sk.get_bone_global_pose(_body.spine_03).basis.orthonormalized() * _chest_rest).orthonormalized()
	var right := _model.in_hand("r")
	var left := _model.in_hand("l")
	var haft: Vector2 = _model.off_hand_on_haft()   # how much the left hand is on the right one's haft, how far below it
	if not _near or (is_instance_valid(_cam) and _cam.global_basis.z.dot(sk.global_position - _cam.global_position) > 3.0):   # far off or behind you
		for side in ["l", "r"]:
			_straighten(sk, side, 0.0 if _model.is_gripping(side) else LOOSE)
			var item := right if side == "r" else left
			if item:
				item.transform = _model.place_in_hand(item)
		tilt.l = 0.0
		tilt.r = 0.0
		return
	if _model.holds_stock():
		_hold_stock(sk, right, delta)
		return
	if right and haft.x > 0.0:
		_hold_both(sk, right, haft, delta)
		return
	_guard = []
	if right and left and _mid and _model.is_shield(left) and not _model.is_shield(right):
		_clip_side(sk, right, left)
	for side: String in ["l", "r"]:   # the shield first: a weapon has to stay on its own side of it
		var item := right if side == "r" else left
		if item and _model.is_shield(item):
			_hold_board(sk, side, item, delta)
		elif item:
			_hold_one(sk, side, item, delta)
		elif _model.is_gripping(side):   # round something that isn't its own: a planted axe, a drawn string
			_hold_fixed(sk, side, delta)
		else:
			_forget(side, true)
			_hang_true(sk, side, delta)
			_straighten(sk, side, LOOSE)


func _forget(side: String, swinging := false) -> void:
	tilt[side] = 0.0
	if not swinging:
		_swing[side] = 0.0
	_ease[side] = 0.0
	_turn[side] = Quaternion.IDENTITY
	_shift[side] = Vector3.ZERO


# --- One thing in one hand ------------------------------------------------------

func _hold_one(sk: Skeleton3D, side: String, item: Node3D, delta: float) -> void:
	var hand := sk.get_bone_global_pose(_arms[side][2])
	var held := hand * _model.place_in_hand(item)   # where the clip has it
	var grip := hand * _grip(side)
	var elbow := _pole(sk, side)
	var shoulder := sk.get_bone_global_pose(_arms[side][0]).origin
	var way := held.basis.y.normalized()
	meant[side] = way
	var ends := _ends(item, held, grip)
	_fade(side, delta)
	var parts := _parts(sk) if _mid else []
	var at: Vector3 = grip + _shift[side]
	var axis: Vector3 = _turn[side] * way
	_one = true
	elbow = _comfort(side, shoulder, at, axis, elbow, TILT, parts, delta)
	at += _nudge
	var swing: float = _swing[side]
	var solved := Vector3.INF   # the grip and axis the arm was last worked out for
	var solved_axis := axis
	for i in 4:
		_solve(side, shoulder, at, axis, elbow, TILT, swing, delta)
		at -= _short
		solved = at
		solved_axis = axis
		axis = _unroll(side, _within(axis, _along, TILT), shoulder)
		var push := _push(parts, at, axis, ends, i)
		if push.is_empty() and side == "r" and not _guard.is_empty():
			push = _push_guard(at, axis, ends)
		if push.is_empty():
			break
		at = push[0]
		axis = push[1]
	at = grip + _remember(side, way, axis, at - grip, delta)
	axis = _turn[side] * way
	if not _same(at, axis, solved, solved_axis):
		_solve(side, shoulder, at, axis, elbow, TILT, swing, delta)
		at -= _short
	_one = false
	# the last word is the arm's: the weapon turns with it
	axis = _toward(axis, _unroll(side, axis, shoulder), LAST_WORD * delta)
	_turn[side] = Quaternion(way, axis) if way.dot(axis) > -0.999 else Quaternion.IDENTITY
	_swing[side] = _angle
	_write(sk, side, axis)
	tilt[side] = asin(clampf(axis.dot(_along), -1.0, 1.0))
	_carry(sk, side, item, held, grip, way, axis, at)


## A hand closed round something that stays where it is.
func _hold_fixed(sk: Skeleton3D, side: String, delta: float) -> void:
	var hand := sk.get_bone_global_pose(_arms[side][2])
	var axis := hand.basis.z.normalized()
	var shoulder := sk.get_bone_global_pose(_arms[side][0]).origin
	var elbow := _comfort(side, shoulder, hand * _grip(side), axis, _pole(sk, side), TILT_BOTH, _parts(sk) if _mid else [], delta)
	_solve(side, shoulder, hand * _grip(side), axis, elbow,
			TILT_BOTH, _swing[side], delta)
	_swing[side] = _angle
	_write(sk, side, axis)
	tilt[side] = asin(clampf(axis.dot(_along), -1.0, 1.0))
	_turn[side] = Quaternion.IDENTITY
	_shift[side] = Vector3.ZERO


# --- Both hands on one haft -----------------------------------------------------

func _hold_both(sk: Skeleton3D, item: Node3D, haft: Vector2, delta: float) -> void:
	var hand := sk.get_bone_global_pose(_arms.r[2])
	var held := hand * _model.place_in_hand(item)
	var grip := hand * _grip("r")
	var way := held.basis.y.normalized()
	var ends := _ends(item, held, grip)
	meant.r = way
	var elbow_r := _pole(sk, "r")
	var elbow_l := _pole(sk, "l")
	var top_r := sk.get_bone_global_pose(_arms.r[0]).origin
	var top_l := sk.get_bone_global_pose(_arms.l[0]).origin
	var way_out: Dictionary = _model.elbows_in_swing()   # two hands swinging one weapon: where the elbows go for the way it points
	if way_out.w > 0.0:
		elbow_r = elbow_r.lerp(top_r + (way_out.r as Vector3).normalized() * 0.3, way_out.w)
		elbow_l = elbow_l.lerp(top_l + (way_out.l as Vector3).normalized() * 0.3, way_out.w)
	var hand_l := sk.get_bone_global_pose(_arms.l[2])
	var own_l := hand_l * _grip("l")         # on its way to the haft: from where its clip has it
	var own_way := hand_l.basis.z.normalized()
	var w := haft.x
	_fade("r", delta)
	var parts := _parts(sk) if _mid else []
	var at: Vector3 = grip + _shift.r
	var axis: Vector3 = _turn.r * way
	elbow_r = _comfort("r", top_r, at, axis, elbow_r, TILT_BOTH, parts, delta)
	var nudge := _nudge
	elbow_l = _comfort("l", top_l, own_l.lerp(at - axis * haft.y, w), _blend(own_way, axis, w), elbow_l, TILT_BOTH, parts, delta)
	at += nudge + _nudge * w
	var arm_r := []      # the right arm as last worked out, and the grip and axis both were worked out for
	var solved := Vector3.INF
	var solved_axis := axis
	var clear := false
	for i in 6:
		_solve("r", top_r, at, axis, elbow_r, TILT_BOTH, _swing.r, delta)
		arm_r = [_elbow, _along, _out, _bend, _angle]
		at -= _short
		solved = at
		solved_axis = axis
		var a := _unroll("r", _within(axis, _along, TILT_BOTH), top_r)
		_solve("l", top_l, own_l.lerp(at - axis * haft.y, w), _blend(own_way, axis, w), elbow_l, TILT_BOTH, _swing.l, delta)
		at -= _short * w
		var b := _unroll("l", _within(axis, _along, TILT_BOTH), top_l)
		axis = (axis + (a - axis) + (b - axis) * w).normalized()
		var push := _push(parts, at, axis, ends, i)
		if not push.is_empty():
			at = push[0]
			axis = push[1]
		elif a.distance_squared_to(axis) < 0.0001 and b.distance_squared_to(axis) < 0.0001:
			clear = true
			break
	for i in 0 if clear else 3:   # the arms and the body can't both have their way: the body goes first, the grip lies a little more slanting
		var push := _push(parts, at, axis, ends, i)
		if push.is_empty():
			break
		at = push[0]
		axis = push[1]
	var before: Quaternion = _was.r
	at = grip + _remember("r", way, axis, at - grip, delta)
	axis = _turn.r * way
	var axis_l := _blend(own_way, axis, w)
	var done := clear and _same(at, axis, solved, solved_axis)
	var arm_l := [_elbow, _along, _out, _bend, _angle]
	# the grip goes where both arms reach; if there is no such place, the left hand slides up the haft
	for i in 0 if done else 9:
		if i > 1 and absf(haft.y) > 0.08:
			haft.y *= 0.75
		_solve("l", top_l, own_l.lerp(at - axis * haft.y, w), axis_l, elbow_l, TILT_BOTH, _swing.l, delta)
		var over := _short * w
		at -= over
		_solve("r", top_r, at, axis, elbow_r, TILT_BOTH, _swing.r, delta)
		at -= _short
		var push := _push(parts, at, axis, ends, i) if i < 5 else []   # not back into the body on the way
		if not push.is_empty():
			at = push[0]
			axis = _toward(axis, push[1], LAST_WORD * 0.5 * delta)
			axis_l = _blend(own_way, axis, w)
		elif over.length_squared() < 0.000004 and _short.length_squared() < 0.000004:
			break
	if done:
		_recall(arm_r)
	else:
		var rolled := _toward(axis, _unroll("r", axis, top_r), LAST_WORD * delta)
		if _push(parts, at, rolled, ends, 0).is_empty():
			axis = rolled
		# all in all no faster than a weapon may turn
		axis = _toward(before * way, axis, TURN_SPEED * delta)
		axis_l = _blend(own_way, axis, w)
		_turn.r = Quaternion(way, axis) if way.dot(axis) > -0.999 else Quaternion.IDENTITY
	_shift.r = at - grip
	_swing.r = _angle
	_write(sk, "r", axis)
	tilt.r = asin(clampf(axis.dot(_along), -1.0, 1.0))
	_carry(sk, "r", item, held, grip, way, axis, at)
	if done:
		_recall(arm_l)
	else:
		_solve("l", top_l, own_l.lerp(at - axis * haft.y, w), axis_l, elbow_l, TILT_BOTH, _swing.l, delta)
		# still not quite there: the hand slides along the haft to where the arm does reach
		for i in 4:
			var along_haft := _short.dot(axis)
			if _short.length_squared() < 0.0001 or absf(along_haft) < 0.002:
				break
			haft.y = maxf(haft.y + along_haft, 0.08) if haft.y > 0.0 else haft.y + along_haft
			_solve("l", top_l, own_l.lerp(at - axis * haft.y, w), axis_l, elbow_l, TILT_BOTH, _swing.l, delta)
	_swing.l = _angle
	_write(sk, "l", axis_l)
	tilt.l = asin(clampf(axis_l.dot(_along), -1.0, 1.0))
	_turn.l = Quaternion.IDENTITY
	_shift.l = Vector3.ZERO


func _recall(arm: Array) -> void:
	_elbow = arm[0]
	_along = arm[1]
	_out = arm[2]
	_bend = arm[3]
	_angle = arm[4]


## Within a tenth of a degree and a third of a millimetre: not worth working the arms out again.
static func _same(at: Vector3, axis: Vector3, at_2: Vector3, axis_2: Vector3) -> bool:
	return at.distance_squared_to(at_2) < 1e-7 and axis.distance_squared_to(axis_2) < 3e-6


## From one direction toward another, no more than this far (radians).
static func _toward(from: Vector3, to: Vector3, most: float) -> Vector3:
	var gap := from.angle_to(to)
	return to if gap <= most else from.slerp(to, most / gap).normalized()


static func _blend(a: Vector3, b: Vector3, w: float) -> Vector3:
	if w >= 1.0:
		return b
	var v := a.lerp(b, w)
	return v.normalized() if v.length_squared() > 0.01 else b


# --- A shield: its board lies along the forearm ----------------------------------

func _hold_board(sk: Skeleton3D, side: String, item: Node3D, delta: float) -> void:
	var hand := sk.get_bone_global_pose(_arms[side][2])
	var grip := hand * _grip(side)
	var face := hand.basis.x.normalized()
	meant[side] = (hand * _model.place_in_hand(item)).basis.y.normalized()
	var shoulder := sk.get_bone_global_pose(_arms[side][0]).origin
	var elbow := _pole(sk, side)
	var board := _board(item)
	_fade(side, delta)
	var parts := _parts(sk) if _mid else []
	var at: Vector3 = grip + _shift[side]
	for i in 3:
		_solve_face(side, shoulder, at, face, elbow, _swing[side], delta)
		at -= _short
		var z := _out.cross(_along)
		var mid: Vector3 = at + _out * board[0].x - _along * board[0].z + z * board[0].y
		var up: Vector3 = z * board[1].y
		var on: Vector3 = _along * board[1].z
		var move := _push_flat(parts, mid, [up, on, (up + on) * 0.68, (up - on) * 0.68], _out * signf(board[0].x))
		if move == Vector3.ZERO:
			break
		at += move
	_solve_face(side, shoulder, at, face, elbow, _swing[side], delta)
	at -= _short
	_swing[side] = _angle
	_shift[side] = (at - grip).limit_length(MOST_SHIFT)
	_turn[side] = Quaternion.IDENTITY
	_write(sk, side, _out.cross(_along))
	tilt[side] = 0.0
	item.transform = _model.place_in_hand(item)
	if side == "l" and not _guard.is_empty():
		var z := _out.cross(_along)
		_guard[1] = at + _out * board[0].x - _along * board[0].z + z * board[0].y
		_guard[2] = _out * signf(board[0].x)
		_guard[3] = z / float(board[1].y)
		_guard[4] = _along / float(board[1].z)


# --- A crossbow: the stock stays where it is aimed, each hand comes to it ---------

func _hold_stock(sk: Skeleton3D, item: Node3D, delta: float) -> void:
	var hand := sk.get_bone_global_pose(_arms.r[2])
	var held := hand * _model.place_in_hand(item) if item else Transform3D.IDENTITY
	var parts := _parts(sk) if _mid else []
	for side: String in ["r", "l"]:
		if not (item and _model.is_gripping("r")):
			_straighten(sk, side, LOOSE)
			continue
		var pose := sk.get_bone_global_pose(_arms[side][2])
		var shoulder := sk.get_bone_global_pose(_arms[side][0]).origin
		var elbow := _pole(sk, side)
		var at := pose * _grip(side)
		elbow = _comfort(side, shoulder, at, pose.basis.z.normalized(), elbow, [-1.5, 1.5], parts, delta)
		if side == "r":   # a fist round the stock, its thumb up
			var top := pose.basis.z.normalized()
			_solve(side, shoulder, at, top, elbow, [-1.5, 1.5], 0.0, 1.0)
			_write(sk, side, top)
		else:             # palm up under it
			# (turned in a little from flat: palm quite up is as far as a forearm goes)
			_solve_face(side, shoulder, at, (pose.basis.x.normalized() - _side * 0.8).normalized(), elbow, 0.0, 1.0, deg_to_rad(35.0))
			_write(sk, side, _out.cross(_along))
		tilt[side] = 0.0
	if item:
		meant.r = held.basis.y.normalized()
		item.transform = sk.get_bone_global_pose(_arms.r[2]).affine_inverse() * held if _model.is_gripping("r") else _model.place_in_hand(item)


# --- The arm --------------------------------------------------------------------

func _grip(side: String) -> Vector3:
	return Vector3(GripPose.GRIP.x if side == "l" else -GripPose.GRIP.x, GripPose.GRIP.y, GripPose.GRIP.z)


## The arm that holds a handle at `grip` running along `axis` with a straight wrist: _elbow, _along (forearm and hand), _out (hand +X).
## The elbow stays near `pole` (where the clip has it) unless the handle would lie further than `room` from square across the palm.
func _solve(side: String, shoulder: Vector3, grip: Vector3, axis: Vector3, pole: Vector3, room: Array, last: float, delta: float) -> void:
	var out := GRIP_OUT if side == "l" else -GRIP_OUT
	var guess := (grip - pole).normalized()
	for i in 9:   # which side the palm is on moves the wrist, and that turns the forearm a little: usually settled the second time
		_short = Vector3.ZERO
		_out = _square(guess, axis).cross(axis).normalized()
		if i < 2:
			_reach(side, shoulder, grip - _out * out, axis, pole, sin(room[0]), sin(room[1]), last, delta)
		else:     # going to and fro between two ways to hold it: keep to this elbow
			var angle := _angle
			_reach(side, shoulder, grip - _out * out, axis, shoulder + _bend, -1.0, 1.0, 0.0, 0.0)
			_angle = angle
		if _square(_along, axis).cross(axis).dot(_out) > 0.9985:
			break
		guess = _along if i < 2 else (guess.normalized() + _along)
	_out = _along.cross(_square(axis, _along)).normalized()


## The same for a flat thing whose face is `face` (hand +X): the forearm lies along the board.
func _solve_face(side: String, shoulder: Vector3, grip: Vector3, face: Vector3, pole: Vector3, last: float, delta: float, room := BOARD) -> void:
	var out := GRIP_OUT if side == "l" else -GRIP_OUT
	_short = Vector3.ZERO
	_reach(side, shoulder, grip - face * out, face, pole, -sin(room), sin(room), last, delta)
	_out = _square(face, _along)


static func _square(v: Vector3, to: Vector3) -> Vector3:
	var p := v - to * v.dot(to)
	return p.normalized() if p.length_squared() > 1e-8 else to.cross(Vector3.RIGHT if absf(to.x) < 0.9 else Vector3.UP).normalized()


## Two bones to `target`, the second one stiff through the wrist. The elbow swings on its circle until forearm . axis is between low and high.
func _reach(side: String, shoulder: Vector3, target: Vector3, axis: Vector3, pole: Vector3, low: float, high: float, last: float, delta: float) -> void:
	var a: float = _upper[side]
	var b: float = _fore[side] + GRIP_IN
	var to := target - shoulder
	var far := to.length()
	var u := to / far if far > 0.001 else Vector3.DOWN
	var d := clampf(far, _folded(a, b), a + b - 0.004)
	_short += u * (far - d)
	var x := (a * a + d * d - b * b) / (2.0 * d)
	var r := sqrt(maxf(a * a - x * x, 0.0))
	var n0 := _square(pole - shoulder, u)
	var n1 := u.cross(n0)
	# forearm . axis = still - swing * cos(angle - best)
	var c0 := axis.dot(n0)
	var c1 := axis.dot(n1)
	var still := axis.dot(u) * (d - x) / b
	var span := r / b * sqrt(c0 * c0 + c1 * c1)
	var angle := 0.0
	var now := still - span * cos(-atan2(c1, c0))
	if span > 0.01 and (now < low or now > high):
		var best := atan2(c1, c0)
		var half := acos(clampf((still - (low if now < low else high)) / span, -1.0, 1.0))
		var p := wrapf(best + half, -PI, PI)
		var q := wrapf(best - half, -PI, PI)
		if high - low < 1.3 and high - low > 0.3:   # a handle: only as far as the arm likes it; the handle turns for the rest (_within)
			var room := [asin(low), asin(high)]
			var here := _discomfort(side, 0.0, n0, n1, r, u * x, u * d, shoulder, axis, room, [], last)
			var by_p := _discomfort(side, p, n0, n1, r, u * x, u * d, shoulder, axis, room, [], last)
			var by_q := _discomfort(side, q, n0, n1, r, u * x, u * d, shoulder, axis, room, [], last)
			if by_q < by_p:
				p = q
				by_p = by_q
			if here < by_p:
				p = 0.0
		else:
			var outward := 1.0 if side == "l" else -1.0
			if _strain(q, n0, n1, r, outward, u * x, u * d, axis) + 0.35 * absf(q - last) < _strain(p, n0, n1, r, outward, u * x, u * d, axis) + 0.35 * absf(p - last):
				p = q
		angle = p
		angle = clampf(angle, -SWING, SWING)
	var slow := move_toward(last, angle, SWING_SPEED * delta)
	if span > 0.01:   # not so slowly that the forearm would lie along the handle meanwhile
		now = still - span * cos(slow - atan2(c1, c0))
		if now < low - 0.2 or now > high + 0.2:
			slow = move_toward(slow, angle, SWING_SPEED * delta * 1.5)
	angle = slow
	_angle = angle
	_bend = n0 * cos(angle) + n1 * sin(angle)
	_elbow = shoulder + u * x + _bend * r
	_along = (shoulder + u * d - _elbow).normalized()


## How near the shoulder the grip may come: the elbow folds to ELBOW_MOST and no further.
static func _folded(a: float, b: float) -> float:
	return sqrt(a * a + b * b + 2.0 * a * b * cos(ELBOW_MOST))


## Where the clip's elbow points. A straight arm's elbow points nowhere, so the way the upper arm is made to hinge has a say.
func _pole(sk: Skeleton3D, side: String) -> Vector3:
	return sk.get_bone_global_pose(_arms[side][1]).origin - sk.get_bone_global_pose(_arms[side][0]).basis.z.normalized() * 0.05


## The clip's elbow, or the nearest place for it where shoulder, elbow and forearm all stay within what they can do.
func _comfort(side: String, shoulder: Vector3, grip: Vector3, axis: Vector3, pole: Vector3, room: Array, parts: Array, delta: float) -> Vector3:
	var a: float = _upper[side]
	var b: float = _fore[side] + GRIP_IN
	var to := grip - shoulder
	var far := to.length()
	if far < 0.05:
		return pole
	var u := to / far
	var d := clampf(far, _folded(a, b), a + b - 0.004)
	var x := (a * a + d * d - b * b) / (2.0 * d)
	var r := sqrt(maxf(a * a - x * x, 0.0))
	var n0 := _square(pole - shoulder, u)
	var n1 := u.cross(n0)
	var want := 0.0
	var last: float = _ease[side]
	var least := _discomfort(side, 0.0, n0, n1, r, u * x, u * d, shoulder, axis, room, parts, last)
	if least > 0.12 + 0.12 * absf(last):
		for i in 12:
			var angle := last + i * TAU / 12.0
			var now := _discomfort(side, angle, n0, n1, r, u * x, u * d, shoulder, axis, room, parts, last)
			if now < least:
				least = now
				want = angle
		var step := PI / 12.0
		for i in 4:
			for turn: float in [want - step, want + step]:
				var now := _discomfort(side, turn, n0, n1, r, u * x, u * d, shoulder, axis, room, parts, last)
				if now < least:
					least = now
					want = turn
			step *= 0.5
	want = wrapf(want, -PI, PI)
	# the short way there, unless that takes the elbow over the top
	var next := rotate_toward(last, want, EASE_SPEED * delta)
	if least > 0.12 or next != want:   # hurting on the way there: be quick about it
		var there := _discomfort(side, next, n0, n1, r, u * x, u * d, shoulder, axis, room, parts, last)
		if there > least + 0.4:
			next = rotate_toward(last, want, EASE_SPEED * 2.5 * delta)
	last = next
	_ease[side] = wrapf(last, -PI, PI)
	var off := (n0 * cos(last) + n1 * sin(last))
	# still too far across, behind the back or against the trunk: the grip has to come out in front
	_nudge = Vector3.ZERO
	if least > 0.12:
		var elbow := u * x + off * r
		var here := elbow.normalized() * _chest
		var m := 1.0 if side == "l" else -1.0
		var cross := maxf(-here.x * m - sin(ARM_CROSS), 0.0)
		var back := maxf(-here.z - sin(ARM_BACK), 0.0)
		var deep := 0.0
		var f := (u * d - elbow).normalized()
		for i in range(2, mini(parts.size(), 6)):
			var near := Geometry3D.get_closest_points_between_segments(shoulder + elbow, shoulder + u * d - f * GRIP_IN, parts[i][0], parts[i][1])
			deep = maxf(deep, float(parts[i][2]) + 0.03 - near[0].distance_to(near[1]))
		_nudge = _chest * Vector3(m * cross, 0.0, cross * 0.6 + back + deep * 5.0) * EASE_OUT
	return shoulder + u * x + off * maxf(r, 0.05)


var _nudge := Vector3.ZERO
var _one := false   # working out an arm that holds a weapon by itself (two hands swing by the fitted places in two_hand_hold.gd)


## The axis, turned on the forearm _solve() found until the palm is no further round than a forearm goes.
func _unroll(side: String, axis: Vector3, shoulder: Vector3) -> Vector3:
	var a := (_elbow - shoulder).normalized()
	var hinge := a.cross(_along)
	var bent := hinge.length()
	var z := _square(axis, _along)
	var w := smoothstep(0.1, 0.4, bent)
	var by := 0.0
	if w > 0.0:
		var roll := _square(hinge.cross(_along), _along).signed_angle_to(z, _along)
		by = w * signf(roll) * maxf(absf(roll) - FORE_MOST, 0.0)
	if w < 1.0:
		var roll := _square(_free(side, a).z, _along).signed_angle_to(z, _along)
		by += (1.0 - w) * signf(roll) * maxf(absf(roll) - WHOLE_MOST, 0.0)
	return axis if absf(by) < 0.002 else axis.rotated(_along, -by)


## How far past what they can do the joints are with the elbow there (radians, added up), and a little for leaving the clip's.
func _discomfort(side: String, angle: float, n0: Vector3, n1: Vector3, r: float, middle: Vector3, target: Vector3, shoulder: Vector3, axis: Vector3, room: Array,
		parts: Array, last: float) -> float:
	var elbow := middle + (n0 * cos(angle) + n1 * sin(angle)) * r
	var a := elbow.normalized()
	var f := (target - elbow).normalized()
	var z := _square(axis, f)
	var m := 1.0 if side == "l" else -1.0
	var here := a * _chest   # in the chest's space
	var out := 2.0 * maxf(-here.x * m - sin(ARM_CROSS), 0.0) + 2.0 * maxf(-here.z - sin(ARM_BACK), 0.0)
	var slant := asin(clampf(axis.dot(f), -1.0, 1.0))
	out += 1.5 * (maxf(slant - float(room[1]), 0.0) + maxf(float(room[0]) - slant, 0.0))
	var hinge := a.cross(f)
	var bent := hinge.length()
	var free := _free(side, a).x
	var w := smoothstep(0.1, 0.4, bent)
	if w > 0.0:
		hinge /= bent
		var rolled := _square(free, a).angle_to(hinge)
		out += w * (maxf(rolled - ARM_ROLL, 0.0) + (2.0 * maxf(rolled - ARM_ROLL_MOST, 0.0) if _one else 0.0) + maxf(hinge.cross(f).angle_to(z) - FORE_ROLL, 0.0))
	if w < 1.0:
		out += (1.0 - w) * maxf(_square(free.cross(a), f).angle_to(z) - ARM_ROLL - FORE_ROLL, 0.0)
	for i in range(2, mini(parts.size(), 6)):
		var part: Array = parts[i]
		var near := Geometry3D.get_closest_points_between_segments(shoulder + elbow, shoulder + target - f * GRIP_IN, part[0], part[1])
		out += 6.0 * maxf(float(part[2]) + 0.03 - near[0].distance_to(near[1]), 0.0)
	return out + 0.12 * absf(wrapf(angle, -PI, PI)) + 0.1 * absf(wrapf(angle - last, -PI, PI))


## The upper arm's own frame pointing along `a` (skeleton space), rolled the way it hangs by itself.
func _free(side: String, a: Vector3) -> Basis:
	var hang: Array = _hang[side]
	return _chest * Basis(Quaternion(hang[0], (a * _chest).normalized())) * (hang[1] as Basis)


## How awkward an elbow is there: far from the clip's, up high, tucked across the body, or with the hand rolled palm out to hold on.
func _strain(angle: float, n0: Vector3, n1: Vector3, r: float, outward: float, middle: Vector3, target: Vector3, axis: Vector3) -> float:
	var off := (n0 * cos(angle) + n1 * sin(angle)) * r
	var elbow := middle + off
	var along := target - elbow
	var palm := along.cross(axis).normalized().dot(elbow.cross(along).normalized())
	return absf(angle) + 4.0 * maxf(off.dot(_up), 0.0) + 4.0 * maxf(-off.dot(_side) * outward, 0.0) + 1.5 * maxf(-palm, 0.0)


## The axis, turned just enough to lie within `room` of square to the forearm.
static func _within(axis: Vector3, along: Vector3, room: Array) -> Vector3:
	var s := axis.dot(along)
	var want := clampf(s, sin(room[0]), sin(room[1]))
	if absf(want - s) < 0.0005:
		return axis
	return (_square(axis, along) * sqrt(1.0 - want * want) + along * want).normalized()


## Puts the arm where _solve() found it, the hand's +Z on the thumb's side along `axis`.
func _write(sk: Skeleton3D, side: String, axis: Vector3) -> void:
	var arm: Array = _arms[side]
	var top := sk.get_bone_global_pose(arm[0])
	var a := (_elbow - top.origin).normalized()
	var z := _square(axis, _along)
	# a bent elbow says how the upper arm is rolled; a straight arm shares the hand's roll between the shoulder and the forearm
	var free := _free(side, a)
	var last: float = _total[side]
	var total := last + wrapf(_square(free.z, _along).signed_angle_to(z, _along) - last, -PI, PI)
	if absf(total) > deg_to_rad(200.0):
		total = wrapf(total, -PI, PI)
	_total[side] = total
	var hinge := a.cross(_along)
	var bent := hinge.length()
	var by := clampf(total * 0.5, -PI * 0.5, PI * 0.5)
	if bent > 0.1:
		by = lerp_angle(by, free.x.signed_angle_to(hinge / bent, a), smoothstep(0.1, 0.4, bent))
	top.basis = Basis(a, by) * free
	sk.set_bone_global_pose(arm[0], top)
	var fore := sk.get_bone_global_pose(arm[1])
	fore.basis = Basis(Quaternion((sk.get_bone_global_pose(arm[2]).origin - fore.origin).normalized(), _along)) * fore.basis
	var roll := _square(fore.basis.z, _along).signed_angle_to(z, _along)
	var over := maxf(absf(roll) - ROLL_FREE, 0.0) * (1.0 - ROLL_SHARE)
	fore.basis = Basis(_along, signf(roll) * over) * fore.basis
	sk.set_bone_global_pose(arm[1], fore)
	var hand := sk.get_bone_global_pose(arm[2])
	hand.basis = Basis(_along.cross(z), _along, z)
	sk.set_bone_global_pose(arm[2], hand)


## An empty arm keeps its hand where the clip has it, but its upper arm is rolled so the elbow folds the way it is hinged. A clip that bends the
## elbow the wrong way round (a flung-out arm) gets it swung over to the side it does bend to.
func _hang_true(sk: Skeleton3D, side: String, delta: float) -> void:
	var arm: Array = _arms[side]
	var top := sk.get_bone_global_pose(arm[0])
	var fore := sk.get_bone_global_pose(arm[1])
	var wrist := sk.get_bone_global_pose(arm[2]).origin
	var a := (fore.origin - top.origin).normalized()
	var hinge := a.cross((wrist - fore.origin).normalized())
	var bent := hinge.length()
	var last: float = _swing[side]
	var over := 0.0
	var off := 0.0
	if bent >= 0.1:
		off = _square(top.basis.x, a).signed_angle_to(hinge / bent, a)
		off = last + wrapf(off - last, -PI, PI)   # half way round it stays on the side it was
		over = clampf(off, -PI, PI)
		over = signf(over) * maxf(absf(over) - HINGE_FREE, 0.0) * smoothstep(0.1, 0.3, bent)
	over = move_toward(last, over, EASE_SPEED * 2.5 * delta)   # (a nearly straight arm: the elbow itself moves a few centimetres)
	_swing[side] = over
	if absf(over) > 0.01:
		var u := (wrist - top.origin).normalized()
		var elbow := top.origin + (fore.origin - top.origin).rotated(u, -over)
		var b := (elbow - top.origin).normalized()
		var f := (wrist - elbow).normalized()
		top.basis = Basis(Quaternion(a, b)) * top.basis
		fore.basis = Basis(Quaternion((wrist - fore.origin).normalized(), f)) * fore.basis
		fore.origin = elbow
		a = b
		hinge = a.cross(f)
		bent = hinge.length()
	if bent >= 0.1:
		off = _square(top.basis.x, a).signed_angle_to(hinge / bent, a) * smoothstep(0.1, 0.4, bent)
		top.basis = Basis(a, off) * top.basis
	var hand := sk.get_bone_global_pose(arm[2])
	sk.set_bone_global_pose(arm[0], top)
	sk.set_bone_global_pose(arm[1], fore)
	sk.set_bone_global_pose(arm[2], hand)


## Bends the hand back in line with its forearm, to within `most`.
func _straighten(sk: Skeleton3D, side: String, most: float) -> void:
	var arm: Array = _arms[side]
	var hand := sk.get_bone_global_pose(arm[2])
	var along := (hand.origin - sk.get_bone_global_pose(arm[1]).origin).normalized()
	var y := hand.basis.y.normalized()
	var bend := y.angle_to(along)
	if bend <= most + 0.001:
		return
	hand.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(y, along), 1.0 - most / bend)) * hand.basis
	sk.set_bone_global_pose(arm[2], hand)


## The item goes with the hand, but keeps the way the clip has it turned round its handle (the edge still leads the swing).
func _carry(sk: Skeleton3D, side: String, item: Node3D, held: Transform3D, grip: Vector3, way: Vector3, axis: Vector3, at: Vector3) -> void:
	var turn := Basis(Quaternion(way, axis)) if way.dot(axis) > -0.999 else Basis.IDENTITY
	var now := Transform3D(turn * held.basis, at + turn * (held.origin - grip))
	item.transform = sk.get_bone_global_pose(_arms[side][2]).affine_inverse() * now


# --- Round the body -------------------------------------------------------------

var _up := Vector3.UP
var _side := Vector3.RIGHT   # the character's left


## [from, to, radius] of the head, neck, trunk and legs (skeleton space), clothes included.
func _parts(sk: Skeleton3D) -> Array:
	var o := {}
	for n: String in _body:
		o[n] = sk.get_bone_global_pose(_body[n]).origin
	_up = sk.get_bone_global_pose(_body.spine_03).basis.y.normalized()
	_side = (sk.get_bone_global_pose(_arms.l[0]).origin - sk.get_bone_global_pose(_arms.r[0]).origin).normalized()
	var up := sk.get_bone_global_pose(_body.Head).basis.y.normalized()
	var s := _side * 0.06
	var chest: Vector3 = o.spine_03.lerp(o.neck_01, 0.4)
	return [
		[o.Head + up * 0.04, o.Head + up * 0.14, 0.115],
		[o.neck_01, o.Head, 0.065],
		[o.spine_01 + s, chest + s, 0.12], [o.spine_01 - s, chest - s, 0.12],
		[o.pelvis + s, o.spine_01 + s, 0.12], [o.pelvis - s, o.spine_01 - s, 0.12],
		[o.thigh_l, o.calf_l, 0.08], [o.thigh_r, o.calf_r, 0.08],
		[o.calf_l, o.foot_l, 0.055], [o.calf_r, o.foot_r, 0.055],
	]


## Where the weapon has to go to clear the part it is deepest in: [grip, axis], or nothing when it is clear.
func _push(parts: Array, at: Vector3, axis: Vector3, ends: Vector2, pass_nr: int) -> Array:
	var low := at + axis * ends.x
	var high := at + axis * ends.y
	var deep := 0.002
	var from := Vector3.ZERO
	var aside := Vector3.ZERO
	for part: Array in parts:
		var near := Geometry3D.get_closest_points_between_segments(low, high, part[0], part[1])
		var gap := near[0] - near[1]
		var by: float = part[2] + PAD - gap.length()
		if by > deep:
			deep = by
			from = near[0]
			aside = gap.normalized() if gap.length_squared() > 1e-8 else -_side
	if aside == Vector3.ZERO:
		return []
	var arm := (from - at).dot(axis)
	if absf(arm) < 0.16:
		return [at + aside * deep, axis]
	var turned := ((from + aside * deep - at) * signf(arm)).normalized()
	return [at + aside * deep * (0.0 if pass_nr == 0 else 0.4), turned]


## The same for a board: how far to move it. `lines` are half lines across it from its middle, `face` the way out of its front.
func _push_flat(parts: Array, mid: Vector3, lines: Array, face: Vector3) -> Vector3:
	var deep := 0.002
	var move := Vector3.ZERO
	for h: Vector3 in lines:
		for part: Array in parts:
			var near := Geometry3D.get_closest_points_between_segments(mid - h, mid + h, part[0], part[1])
			var gap := near[0] - near[1]
			var by: float = part[2] + PAD_BOARD - gap.length()
			if by > deep:
				deep = by
				move = (gap.normalized() if gap.length() > 0.04 else face) * by
	return move


## The left arm's shield while the right hand has a weapon: [side of it the clip has the weapon on (1 = in front), middle, way out of its
## front, up and along it (over its half sizes)], or empty when the clip has them apart.
var _guard := []


func _clip_side(sk: Skeleton3D, weapon: Node3D, shield: Node3D) -> void:
	var board := _board(shield)
	var there := sk.get_bone_global_pose(_arms.l[2]) * _model.place_in_hand(shield)
	var hand := sk.get_bone_global_pose(_arms.r[2])
	var held := hand * _model.place_in_hand(weapon)
	var grip := hand * _grip("r")
	var axis := held.basis.y.normalized()
	var ends := _ends(weapon, held, grip)
	var mid: Vector3 = there * (board[0] as Vector3)
	var front := there.basis.x.normalized() * signf(board[0].x)
	var wide: float = (board[1].y + board[1].z) * 0.5
	var near := Geometry3D.get_closest_point_to_segment(mid, grip + axis * ends.x, grip + axis * ends.y)
	if near.distance_to(mid) < wide + 0.25:
		_guard = [1.0 if (near - mid).dot(front) > 0.0 else -1.0, mid, front, there.basis.y.normalized() / float(board[1].y), there.basis.z.normalized() / float(board[1].z)]


## Where the weapon has to go to stay on its side of the shield: [grip, axis], or nothing when it does.
func _push_guard(at: Vector3, axis: Vector3, ends: Vector2) -> Array:
	var mid: Vector3 = _guard[1]
	var out: Vector3 = _guard[2] * _guard[0]
	var up: Vector3 = _guard[3]
	var on: Vector3 = _guard[4]
	# the stretch of it that is over the board
	var q := Vector2((at - mid).dot(up), (at - mid).dot(on))
	var k := Vector2(axis.dot(up), axis.dot(on))
	var kk := maxf(k.length_squared(), 1e-6)
	var root := q.dot(k) * q.dot(k) - kk * (q.length_squared() - BOARD_EDGE)
	if root <= 0.0:
		return []
	root = sqrt(root)
	var first := maxf((-q.dot(k) - root) / kk, ends.x)
	var last := minf((-q.dot(k) + root) / kk, ends.y)
	if first >= last:
		return []
	var slope := axis.dot(out)
	var from := at + axis * (first if slope > 0.0 else last)   # its end nearest to the board, or furthest through
	var deep := BOARD_CLEAR - (from - mid).dot(out)
	if deep < 0.005 or deep > 0.4:
		return []
	var arm := (from - at).dot(axis)
	if absf(arm) < 0.16:
		return [at + out * deep, axis]
	return [at + out * deep * 0.3, ((from + out * deep - at) * signf(arm)).normalized()]


## Last frame's way round the body, partly let go.
func _fade(side: String, delta: float) -> void:
	var k := pow(KEEP, delta * 60.0)
	var turn: Quaternion = _turn[side]
	_was[side] = turn
	if turn.get_angle() > MOST_TURN or (_shift[side] as Vector3).length() > MOST_SHIFT:
		k *= 0.5   # too far round: the clip has crossed to the other side
	_turn[side] = Quaternion.IDENTITY.slerp(turn, k)
	_shift[side] *= k


## Keeps this frame's way round the body, as far as the weapon may go in one frame. Gives the grip's move.
func _remember(side: String, way: Vector3, axis: Vector3, shift: Vector3, delta: float) -> Vector3:
	var want := Quaternion(way, axis) if way.dot(axis) > -0.999 else Quaternion.IDENTITY
	var last: Quaternion = _was[side]
	var far := last.angle_to(want)
	_turn[side] = want if far <= TURN_SPEED * delta else last.slerp(want, TURN_SPEED * delta / far)
	_shift[side] = (_shift[side] as Vector3).move_toward(shift, SHIFT_SPEED * delta)
	return _shift[side]


## Where a weapon starts and ends along its handle, from the grip.
func _ends(item: Node3D, held: Transform3D, grip: Vector3) -> Vector2:
	var id := item.get_instance_id()
	if not _extents.has(id):
		if _extents.size() > 12:
			_extents.clear()
		var box := _model.box_of(item)
		_extents[id] = Vector2(box.position.y, box.end.y)
	var y := held.basis.y.normalized().dot(grip - held.origin)
	return (_extents[id] as Vector2) - Vector2(y, y)


## A board's middle and half sizes, in its own space.
func _board(item: Node3D) -> Array:
	var id := item.get_instance_id()
	if not _extents.has(id):
		if _extents.size() > 12:
			_extents.clear()
		var box := _model.box_of(item)
		_extents[id] = [box.get_center(), box.size * 0.5 * 0.85]
	return _extents[id]
