extends Skeleton3D
## Moves a cloak like cloth. The cloak mesh is skinned to a grid of points (one small bone each, hung from the
## shoulders); every frame the points swing, trail behind a run and are pushed aside by legs, arms and back.
## The points also lean towards the shape the cloak was made in, so a standing character shows the sculpted folds.
##
## The mesh carries its grid in the meta "cape" (tools/build_martial.gd; optional: solids, far, breeze): cols, rows, points (rest pose), aim (where
## they like to hang), bones
## and weights (what each point follows on the body when nothing is moving it).
## character_model.gd set_outfit() puts one on for any outfit piece whose mesh has that meta.

const GRAVITY := 13.0
## How hard the air holds the cloak back while running, and how fast its own swinging dies down (per second).
const AIR := 1.15
const CALM := 3.2
## How strongly each row leans towards its made shape (per 1/60 s), top row first.
const HOLD := [1.0, 0.42, 0.16, 0.085, 0.055, 0.040, 0.032, 0.026]
const STEP := 1.0 / 75.0
## It never swings faster than this against the body (m/s), and keeps this little of the speed of a shove.
const TOP_SPEED := 4.0
const KICK := 0.2
## Further from the camera than this the cloak just follows the body.
const FAR := 28.0
## Body parts it must stay outside of: [bone, point, bone, point, radius at each end, first row, last row, side].
## Points are in the T-pose. side 0 = every column, 1 = only the left half, -1 = the right half.
const SOLIDS := [
	["pelvis", Vector3(0.075, 0.93, 0.0), "spine_02", Vector3(0.075, 1.17, -0.005), 0.190, 0.180, 2, 5, 0],
	["pelvis", Vector3(-0.075, 0.93, 0.0), "spine_02", Vector3(-0.075, 1.17, -0.005), 0.190, 0.180, 2, 5, 0],
	["spine_02", Vector3(0.075, 1.17, -0.005), "spine_03", Vector3(0.085, 1.40, -0.020), 0.180, 0.175, 2, 3, 0],
	["spine_02", Vector3(-0.075, 1.17, -0.005), "spine_03", Vector3(-0.085, 1.40, -0.020), 0.180, 0.175, 2, 3, 0],
	["thigh_l", Vector3(0.089, 0.932, 0.0), "calf_l", Vector3(0.089, 0.532, -0.002), 0.125, 0.092, 3, 7, 0],
	["thigh_r", Vector3(-0.089, 0.932, 0.0), "calf_r", Vector3(-0.089, 0.532, -0.002), 0.125, 0.092, 3, 7, 0],
	["calf_l", Vector3(0.089, 0.532, -0.002), "foot_l", Vector3(0.089, 0.104, -0.03), 0.095, 0.072, 5, 7, 0],
	["calf_r", Vector3(-0.089, 0.532, -0.002), "foot_r", Vector3(-0.089, 0.104, -0.03), 0.095, 0.072, 5, 7, 0],
]
## Leg bones are left out of what the hanging cloth follows: legs push it, they do not carry it.
const NOT_CARRIED := {"thigh_l": "pelvis", "thigh_r": "pelvis", "calf_l": "pelvis", "calf_r": "pelvis", "foot_l": "pelvis", "foot_r": "pelvis"}

var mesh_node: MeshInstance3D
var _body: Skeleton3D
var _cols := 0
var _rows := 0
var _n := 0
var _rest := PackedVector3Array()
var _rest_basis: Array[Basis] = []
## per point, up to 4: body bone, its offset in that bone (already times the weight), the weight
var _bone_of := PackedInt32Array()
var _offset := PackedVector3Array()
var _weight := PackedFloat32Array()
var _down := PackedFloat32Array()    # rest distance to the point above
var _across := PackedFloat32Array()  # rest distance to the next column
var _solid: Array = []               # [bone a, local a, bone b, local b, ra, rb, points, room per point]
var _x := PackedVector3Array()
var _was := PackedVector3Array()
var _goal := PackedVector3Array()
var _last_xf := Transform3D.IDENTITY
var _last_ends: Array = []
var _last_top := PackedVector3Array()
var _cold := true
var _neck := 0
var _hips := 0
var _tumble := 0.0   # 0 upright, 1 lying or upside down
var _frame := -1
var _time := 0.0
## A cloak's own numbers from its meta (the Watcher's is longer, and stirs while he stands far off).
var _far := FAR
var _breeze := 0.35


## Hang the cloak on a body. Add this node to the body skeleton first.
func hang(body: Skeleton3D, mesh: Mesh, node_name: String) -> MeshInstance3D:
	_body = body
	var info: Dictionary = mesh.get_meta(&"cape")
	_cols = info.cols
	_rows = info.rows
	_n = _cols * _rows
	_rest = info.points
	var aim: PackedVector3Array = info.aim
	var skin := Skin.new()
	for i in _n:
		add_bone("p%d" % i)
		var t := Transform3D(Basis.IDENTITY, _rest[i])
		set_bone_rest(i, t)
		set_bone_pose_position(i, _rest[i])
		skin.add_bind(i, t.affine_inverse())
		for k in 4:
			var bname: String = info.bones[i][k]
			if i >= _cols:
				bname = NOT_CARRIED.get(bname, bname)
			var b := body.find_bone(bname)
			var w: float = info.weights[i][k]
			_bone_of.append(maxi(b, 0))
			_weight.append(w)
			_offset.append(body.get_bone_global_rest(maxi(b, 0)).affine_inverse() * aim[i])
		_down.append(aim[i].distance_to(aim[i - _cols]) if i >= _cols else 0.0)
		_across.append(aim[i].distance_to(aim[i + 1]) if i % _cols < _cols - 1 else 0.0)
	_x = aim.duplicate()
	_was = aim.duplicate()
	_goal = aim.duplicate()
	_neck = body.find_bone("neck_01")
	_hips = body.find_bone("pelvis")
	for i in _n:
		_rest_basis.append(_basis_at(_rest, i).inverse())
	_far = info.get("far", FAR)
	_breeze = info.get("breeze", 0.35)
	for s: Array in info.get("solids", SOLIDS):
		var points := PackedInt32Array()
		var room := PackedFloat32Array()
		for i in range(int(s[6]) * _cols, (int(s[7]) + 1) * _cols):
			if s[8] != 0 and _rest[i].x * s[8] < -0.02:
				continue
			points.append(i)
			# never asks for more room than the cloak has where it was made
			var ab: Vector3 = s[3] - s[1]
			var t := clampf((aim[i] - s[1]).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var have: float = aim[i].distance_to(s[1] + ab * t)
			room.append(minf(0.0, have + (0.015 if s[8] == 0 and int(s[6]) < 3 else 0.0) - lerpf(s[4], s[5], t)))
		var a := body.find_bone(s[0])
		var b := body.find_bone(s[2])
		_solid.append([a, body.get_bone_global_rest(a).affine_inverse() * s[1], b, body.get_bone_global_rest(b).affine_inverse() * s[3], s[4], s[5], points, room])
	mesh_node = MeshInstance3D.new()
	mesh_node.name = node_name
	mesh_node.mesh = mesh
	mesh_node.skin = skin
	mesh_node.custom_aabb = AABB(Vector3(-1.2, -0.3, -1.6), Vector3(2.4, 2.4, 2.8))
	add_child(mesh_node)
	mesh_node.skeleton = NodePath("..")
	body.skeleton_updated.connect(_follow)
	return mesh_node


func _basis_at(p: PackedVector3Array, i: int) -> Basis:
	var c := i % _cols
	var r := i / _cols
	var u := p[i + 1 if c < _cols - 1 else i] - p[i - 1 if c > 0 else i]
	var v := p[i + _cols if r < _rows - 1 else i] - p[i - _cols if r > 0 else i]
	u = u.normalized()
	var w := u.cross(v)
	if w.length_squared() < 1e-9:
		return Basis.IDENTITY
	w = w.normalized()
	return Basis(u, w.cross(u), w)


## The body has its final pose for this frame.
func _follow() -> void:
	# (out of the world, as the menu gives way to the game, there is no camera to ask for: a packaged game crashed there)
	if not is_inside_tree() or not mesh_node.is_visible_in_tree():
		_cold = true
		return
	var frame := Engine.get_process_frames()
	if frame == _frame:
		return
	var delta := get_process_delta_time() * (1.0 if _frame < 0 else float(mini(frame - _frame, 6)))
	_frame = frame
	var poses := {}
	for b in _bone_of:
		if not poses.has(b):
			poses[b] = _body.get_bone_global_pose(b)
	var xf := _body.get_global_transform_interpolated() if _body.is_physics_interpolated_and_enabled() else _body.global_transform
	for i in _n:
		var g := Vector3.ZERO
		for k in range(i * 4, i * 4 + 4):
			var w := _weight[k]
			if w > 0.0:
				g += (poses[_bone_of[k]] as Transform3D * _offset[k]) * w
		_goal[i] = xf * g
	var ends := []
	for s in _solid:
		ends.append([xf * (_body.get_bone_global_pose(s[0]) * (s[1] as Vector3)), xf * (_body.get_bone_global_pose(s[2]) * (s[3] as Vector3))])
	var spine := xf.basis * (_body.get_bone_global_pose(_neck).origin - _body.get_bone_global_pose(_hips).origin)
	_tumble = clampf((0.65 - spine.normalized().y) / 0.6, 0.0, 1.0)
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(xf.origin) > _far * _far:
		_x = _goal.duplicate()
		_cold = true
	else:
		var moved := xf.origin - _last_xf.origin
		if _cold or delta <= 0.0:
			_x = _goal.duplicate()
			_was = _goal.duplicate()
			_last_ends = ends
			_last_top = _goal.slice(0, _cols)
			if _cold:
				for i in 14:
					_step(STEP, xf, Vector3.ZERO, ends, 1.0)
			_cold = false
		else:
			if moved.length() > 1.5:   # a teleport: the cloak comes along
				for i in _n:
					_x[i] += moved
					_was[i] += moved
				_last_ends = ends
				_last_top = _goal.slice(0, _cols)
				moved = Vector3.ZERO
			var steps := clampi(ceili(delta / STEP), 1, 4)
			var dt := minf(delta, 0.066) / steps
			for i in steps:
				_step(dt, xf, moved / steps, ends, float(i + 1) / steps)
			_last_ends = ends
			_last_top = _goal.slice(0, _cols)
	_last_xf = xf
	var inv := xf.affine_inverse()
	var here := PackedVector3Array()
	here.resize(_n)
	for i in _n:
		here[i] = inv * _x[i]
	for i in _n:
		set_bone_pose_position(i, here[i])
		set_bone_pose_rotation(i, (_basis_at(here, i) * _rest_basis[i]).get_rotation_quaternion())


func _step(dt: float, xf: Transform3D, carried: Vector3, ends: Array, t: float) -> void:
	_time += dt
	var scale_ := xf.basis.get_scale().y
	var back := -xf.basis.z.normalized()
	var fall := Vector3.DOWN * GRAVITY * dt * dt
	var calm := 1.0 - CALM * dt
	var air := 1.0 - AIR * dt
	var floor_y := xf.origin.y + 0.015
	for c in _cols:
		_x[c] = _last_top[c].lerp(_goal[c], t)
	for r in range(1, _rows):
		# in a roll or a fall it wraps round the body instead of flying about
		var hold: float = 1.0 - pow(1.0 - lerpf(HOLD[mini(r, HOLD.size() - 1)], 0.4, _tumble), dt * 60.0)
		var breeze := (back * sin(_time * 1.7 + r * 0.6) + xf.basis.x * sin(_time * 1.1 + r * 0.4) * 0.6) * _breeze * dt * dt * r / _rows
		for c in _cols:
			var i := r * _cols + c
			var p := _x[i]
			var v := carried + (p - _was[i] - carried) * calm
			v = carried + (v * air - carried).limit_length(TOP_SPEED * dt)
			_was[i] = p
			p += v + fall + breeze
			p += (_goal[i] - p) * hold
			# not longer than the cloth is (and not crumpled into the point above)
			var above := _x[i - _cols]
			var d := p - above
			var l := d.length()
			var full := _down[i] * scale_
			if l > full:
				p = above + d * (full / l)
			elif l < full * 0.8 and l > 0.0001:
				p = above + d * (full * 0.8 / l)
			_x[i] = p
		for c in _cols - 1:
			var i := r * _cols + c
			var d := _x[i + 1] - _x[i]
			var l := d.length()
			var full := _across[i] * scale_
			var want := clampf(l, full * 0.82, full * 1.05)
			if l > 0.0001 and want != l:
				var fix := d * ((l - want) / l * 0.5)
				_x[i] += fix
				_x[i + 1] -= fix
	for pass_ in 2:
		_push_out(ends, t, back, scale_)
		for i in range(_cols, _n):
			var d := _x[i] - _x[i - _cols]
			var l := d.length()
			var most := _down[i] * scale_ * 1.15
			if l > most:   # pushed too far from the point above: the cloth gives a little, no more
				var fix := d * (most / l - 1.0)
				_x[i] += fix
				_was[i] += fix * (1.0 - KICK)
			if _x[i].y < floor_y:
				_x[i].y = floor_y


## Out of the legs and the back.
func _push_out(ends: Array, t: float, back: Vector3, scale_: float) -> void:
	for si in _solid.size():
		var s: Array = _solid[si]
		var a: Vector3 = (_last_ends[si][0] as Vector3).lerp(ends[si][0], t)
		var b: Vector3 = (_last_ends[si][1] as Vector3).lerp(ends[si][1], t)
		var ab := b - a
		var len2 := maxf(ab.length_squared(), 1e-6)
		var ra: float = s[4]
		var rb: float = s[5]
		var points: PackedInt32Array = s[6]
		var room: PackedFloat32Array = s[7]
		for j in points.size():
			var i := points[j]
			var p := _x[i]
			var k := clampf((p - a).dot(ab) / len2, 0.0, 1.0)
			var near := a + ab * k
			var d := p - near
			var r := (lerpf(ra, rb, k) + room[j]) * scale_
			if d.length_squared() < r * r:
				var side := d.dot(back)
				if side < 0.0:   # it hangs behind the body: never pushed out through the front
					d += back * (-side * 1.4 + 0.02)
				var out := near + d.normalized() * r
				_was[i] += (out - p) * (1.0 - KICK)
				_x[i] = out
