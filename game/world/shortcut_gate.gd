class_name ShortcutGate
extends StaticBody3D
## A gate that only opens from one side (the node's -Z side). Once opened it
## stays open for everyone in this world, and the host's world save remembers.

@export var gate_id := &"gate"
@export var width := 6.0
@export var gate_height := 3.4
## If set, nobody opens it by hand: it opens by itself when this world flag turns on (a boss kill).
@export var open_flag := &""

const TIM := preload("res://game/world/gullet_timbers.gd")

var _door: MeshInstance3D
var _shape: CollisionShape3D


func _ready() -> void:
	if open_flag == &"":
		add_to_group(&"interactables")
	_door = MeshInstance3D.new()
	_door.position.y = gate_height * 0.5
	add_child(_door)
	# Only the Gullet's gates get the worked look; every other zone's gates keep the plain one.
	if String(gate_id).begins_with("gullet"):
		_door.mesh = _door_mesh()
		_dress_door()
	else:
		_classic_look()
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, gate_height, 0.4)
	_shape.shape = box
	_shape.position.y = gate_height * 0.5
	add_child(_shape)
	WorldState.flag_changed.connect(func(key: StringName, _v: Variant) -> void:
		if key == _flag():
			_show_open(true))
	if is_open():
		_show_open(false)


func _oak(rng: RandomNumberGenerator) -> Color:
	var v := rng.randf_range(0.78, 1.0)
	return Color(0.86 * v, 0.82 * v, 0.77 * v)


func _pale(rng: RandomNumberGenerator) -> Color:
	var v := rng.randf_range(0.92, 1.08)
	return Color(1.0 * v, 0.9 * v, 0.68 * v)


const IRON := Color(0.17, 0.165, 0.16)
const ROPE := Color(0.5, 0.44, 0.34)


## The sliding part, built as one merged mesh around the door's own centre (the floor is at y = -gate_height / 2).
## Both faces: grey-brown boards nailed in rows. Front (+Z, the side you meet it from): a Z-brace of planks,
## loose offcuts and a heap of rubble, so it reads as a blocked passage. Camp side (-Z, only for a gate you
## open by hand): battens, iron straps, two hand-holds, a lift bar and the rope ring. It sinks as one piece.
func _door_mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20 + int(width * 10.0) + String(gate_id).hash() % 1000
	var fy := -gate_height * 0.5
	var b := TIM.Batch.new(rng, fy)
	var by_hand := open_flag == &""
	# Rows of boards, each in one or two pieces; the top rows are ragged.
	var rows := 13
	var rh := gate_height / rows
	for r in rows:
		var y := fy + (r + 0.5) * rh
		var ragged := r >= rows - 2
		var split := rng.randf_range(-0.9, 0.9)
		var pieces: Array = [[-width * 0.5, split - 0.02], [split + 0.02, width * 0.5]]
		for pc in pieces:
			if ragged and rng.randf() < 0.3:
				continue
			var x0: float = pc[0]
			var x1: float = pc[1]
			if ragged:
				x1 -= rng.randf_range(0.0, 0.5)
			if x1 - x0 < 0.2:
				continue
			b.box(&"wood", Vector3((x0 + x1) * 0.5, y + rng.randf_range(-0.015, 0.015), rng.randf_range(-0.025, 0.025)),
					Vector3(x1 - x0, rh * rng.randf_range(0.84, 0.94), 0.1), _oak(rng),
					Basis(Vector3.BACK, rng.randf_range(-0.015, 0.015)), 0.5)
	# Front face: Z-brace and offcuts.
	var zf := 0.11
	b.beam(&"wood", Vector3(-width * 0.5 + 0.12, fy + gate_height - 0.55, zf), Vector3(width * 0.5 - 0.12, fy + gate_height - 0.55, zf), 0.2, 0.06, _oak(rng))
	b.beam(&"wood", Vector3(-width * 0.5 + 0.12, fy + 0.65, zf), Vector3(width * 0.5 - 0.12, fy + 0.65, zf), 0.2, 0.06, _oak(rng))
	b.beam(&"wood", Vector3(-width * 0.5 + 0.2, fy + 0.7, zf + 0.04), Vector3(width * 0.5 - 0.2, fy + gate_height - 0.6, zf + 0.04), 0.2, 0.06, _oak(rng))
	for k in 5:
		var nx := rng.randf_range(-width * 0.42, width * 0.42)
		var ny := fy + rng.randf_range(0.5, gate_height - 0.5)
		b.box(&"iron", Vector3(nx, ny, zf + 0.03), Vector3(0.04, 0.04, 0.02), IRON, Basis.IDENTITY, 0.0)
	# The rubble heap against the planks (inside the gate's own depth zone plus 0.5 m), broken boards in it.
	for k in 12:
		var sz := rng.randf_range(0.18, 0.5)
		var rx := rng.randf_range(-width * 0.47, width * 0.47)
		var rz := rng.randf_range(0.2, 0.55)
		var lift := (0.55 - rz) * 1.2
		b.rock(&"stone", Vector3(rx, fy + sz * 0.3 + lift * rng.randf(), rz), Vector3(sz * 1.2, sz, sz), Color(0.78, 0.74, 0.68) * rng.randf_range(0.85, 1.1))
	for k in 4:
		var a := Vector3(rng.randf_range(-1.2, 1.2), fy + 0.12, rng.randf_range(0.25, 0.5))
		b.beam(&"wood", a, a + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.1, 0.5), 0.1), 0.1, 0.05, _pale(rng) * 0.85)
	# The back (-Z).
	var zb := -0.11
	if by_hand:
		for x in [-1.2, -0.4, 0.4, 1.2]:
			b.box(&"wood", Vector3(x, 0.0, zb - 0.045), Vector3(0.14, gate_height - 0.1, 0.05), _oak(rng), Basis.IDENTITY, 0.5)
		for f in [0.17, 0.5, 0.83]:
			var sy: float = fy + gate_height * f
			b.box(&"iron", Vector3(0, sy, zb - 0.1), Vector3(width * 0.97, 0.16, 0.04), IRON, Basis.IDENTITY, 0.0)
			for x in [-1.5, -0.9, -0.2, 0.5, 1.1, 1.55]:
				b.box(&"iron", Vector3(x, sy, zb - 0.125), Vector3(0.05, 0.05, 0.02), IRON, Basis.IDENTITY, 0.0)
		# Two iron hand-holds, one each side, at hand height.
		for s in [-1.0, 1.0]:
			var hx: float = s * (width * 0.5 - 0.7)
			var hy := fy + 1.3
			b.pole(&"iron", Vector3(hx, hy - 0.22, zb - 0.27), Vector3(hx, hy + 0.22, zb - 0.27), 0.022, 0.022, IRON, 6, 0.0)
			b.pole(&"iron", Vector3(hx, hy - 0.22, zb - 0.27), Vector3(hx, hy - 0.22, zb - 0.1), 0.02, 0.02, IRON, 6, 0.0)
			b.pole(&"iron", Vector3(hx, hy + 0.22, zb - 0.27), Vector3(hx, hy + 0.22, zb - 0.1), 0.02, 0.02, IRON, 6, 0.0)
		# A lift bar low on the door, on two iron brackets: pale from use, a rope wrapped round it.
		var ly := fy + 0.55
		b.pole(&"wood", Vector3(-0.62, ly, zb - 0.3), Vector3(0.62, ly, zb - 0.3), 0.045, 0.045, _pale(rng), 8, 0.0)
		for x in [-0.45, 0.45]:
			b.beam(&"iron", Vector3(x, ly, zb - 0.28), Vector3(x, ly, zb - 0.1), 0.05, 0.05, IRON, 0.0)
		for x in [-0.55, -0.3, 0.3, 0.55]:
			b.pole(&"rope", Vector3(x - 0.015, ly, zb - 0.3), Vector3(x + 0.015, ly, zb - 0.3), 0.052, 0.052, ROPE, 6, 0.0)
		# The rope ring at the top, and the rope that runs up to the hoist wheel.
		var ry := fy + 3.0
		b.box(&"iron", Vector3(0, ry, zb - 0.13), Vector3(0.2, 0.2, 0.025), IRON, Basis.IDENTITY, 0.0)
		b.pole(&"iron", Vector3(0, ry, zb - 0.14), Vector3(0, ry, zb - 0.2), 0.05, 0.05, IRON, 8, 0.0)
		b.pole(&"rope", Vector3(0, ry, zb - 0.2), Vector3(0, fy + 3.17, -1.5), 0.02, 0.02, ROPE, 5, 0.0)
	else:
		# Barred by a boss: heavy cross-timbers and iron on the inside face.
		for f in [0.25, 0.75]:
			b.beam(&"wood", Vector3(-width * 0.5 - 0.05, fy + gate_height * f, zb - 0.09), Vector3(width * 0.5 + 0.05, fy + gate_height * f, zb - 0.09), 0.22, 0.14, _oak(rng))
		for f in [0.17, 0.5, 0.83]:
			b.box(&"iron", Vector3(0, fy + gate_height * f, zb - 0.01), Vector3(width * 0.97, 0.14, 0.03), IRON, Basis.IDENTITY, 0.0)
	return b.to_mesh()


## The fixed frame: two posts and a lintel with iron straps, and (for a gate you open by hand) the hoist beam
## with its wheel and the hanging pull rope on the camp side. It stays when the door has sunk.
func _dress_door() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33 + int(width * 10.0)
	var b := TIM.Batch.new(rng)
	var gh := gate_height
	for side in [-1.0, 1.0]:
		var px: float = side * (width * 0.5 + 0.1)
		b.box(&"wood", Vector3(px, (gh + 0.2) * 0.5, 0.0), Vector3(0.4, gh + 0.2, 0.55), _oak(rng), Basis.IDENTITY, 0.5)
		b.box(&"iron", Vector3(px, gh - 0.55, 0.0), Vector3(0.45, 0.12, 0.6), IRON, Basis.IDENTITY, 0.0)
		b.box(&"iron", Vector3(px, 0.7, 0.0), Vector3(0.45, 0.12, 0.6), IRON, Basis.IDENTITY, 0.0)
	b.box(&"wood", Vector3(0, gh - 0.1, 0.0), Vector3(width + 0.9, 0.4, 0.6), _oak(rng), Basis.IDENTITY, 0.1)
	for side in [-1.0, 1.0]:
		b.box(&"iron", Vector3(side * (width * 0.5 - 0.3), gh - 0.1, 0.0), Vector3(0.1, 0.46, 0.64), IRON, Basis.IDENTITY, 0.0)
	if open_flag == &"":
		# The hoist: a beam out over the camp side, a wheel under its end, iron hangers.
		b.beam(&"wood", Vector3(0, gh, -0.25), Vector3(0, gh, -1.65), 0.2, 0.22, _oak(rng), 0.1)
		b.beam(&"wood", Vector3(0, gh - 1.0, -0.36), Vector3(0, gh - 0.28, -1.3), 0.13, 0.15, _oak(rng), 0.1)
		b.box(&"iron", Vector3(0, gh, -1.65), Vector3(0.26, 0.26, 0.04), IRON, Basis.IDENTITY, 0.0)
		for s in [-1.0, 1.0]:
			b.box(&"iron", Vector3(s * 0.065, gh - 0.3, -1.5), Vector3(0.02, 0.4, 0.1), IRON, Basis.IDENTITY, 0.0)
		b.pole(&"iron", Vector3(-0.045, gh - 0.4, -1.5), Vector3(0.045, gh - 0.4, -1.5), 0.17, 0.17, IRON, 12, 0.0)
		# The pull rope hangs from the wheel to hand height, with a knot and a pale toggle.
		b.pole(&"rope", Vector3(0, gh - 0.4, -1.67), Vector3(0, 1.35, -1.67), 0.022, 0.022, ROPE, 5, 0.0)
		b.blob(&"rope", Vector3(0, 1.3, -1.67), Vector3(0.06, 0.08, 0.06), ROPE)
		b.pole(&"wood", Vector3(-0.17, 1.2, -1.67), Vector3(0.17, 1.2, -1.67), 0.032, 0.032, _pale(rng), 8, 0.0)
	var mi := MeshInstance3D.new()
	mi.name = "GateFrame"
	mi.mesh = b.to_mesh()
	add_child(mi)


func _flag() -> StringName:
	if open_flag != &"":
		return open_flag
	return StringName("opened_" + String(gate_id))


func is_open() -> bool:
	return WorldState.get_flag(_flag(), false)


func get_interact_text() -> String:
	if is_open():
		return ""
	return "Open the gate"


func interact(player: Node3D) -> void:
	if is_open() or open_flag != &"":
		return
	var to_player := player.global_position - global_position
	if to_player.dot(global_transform.basis.z) > 0.0:
		CombatFx.word(global_position + Vector3.UP * 3.0, "It won't open from this side")
		return
	WorldState.set_flag(_flag(), true)
	Net.system_message("A shortcut has opened.")


func _show_open(animate: bool) -> void:
	_shape.disabled = true
	remove_from_group(&"interactables")
	if animate:
		var tween := create_tween()
		tween.tween_property(_door, "position:y", -gate_height * 0.5 + 0.1, 1.2).set_trans(Tween.TRANS_SINE)
	else:
		_door.position.y = -gate_height * 0.5 + 0.1


## The plain look the other zones' gates still use (Highcrown, the Tithelands): a slab with straps, posts and a lintel.
func _classic_look() -> void:
	var m := BoxMesh.new()
	m.size = Vector3(width, gate_height, 0.3)
	m.material = load("res://levels/common/materials/dark_wood.tres")
	_door.mesh = m
	var iron: Material = load("res://levels/common/materials/iron.tres")
	var timber: Material = load("res://levels/common/materials/wood.tres")
	for face in [-1.0, 1.0]:
		for frac in [0.18, 0.5, 0.82]:
			var strap := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(width * 0.98, 0.2, 0.06)
			sm.material = iron
			strap.mesh = sm
			strap.position = Vector3(0, (frac - 0.5) * gate_height, face * 0.18)
			_door.add_child(strap)
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.4, gate_height + 0.5, 0.55)
		pm.material = timber
		post.mesh = pm
		post.position = Vector3(side * (width * 0.5 + 0.1), 0.25, 0)
		_door.add_child(post)
	var lintel := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(width + 0.9, 0.4, 0.6)
	lm.material = timber
	lintel.mesh = lm
	lintel.position = Vector3(0, gate_height * 0.5 + 0.3, 0)
	_door.add_child(lintel)
