extends StaticBody3D
## The sealed way down under Blackthorn Abbey: a stone kerb with two iron-bound oak leaves, chained
## crosswise and stamped with the chapter's red cross. The Witchfinder's death (world flag) throws it
## open for good. What lies below is not decided (WORLD_BIBLE.md), so the stair ends in the dark.

const KIT := preload("res://levels/witch_hunter/witch_hunter_kit.gd")
const FLAG := &"vale_witchfinder_killed"
const SIZE := Vector3(2.4, 0.55, 3.2)  # x: towards the altar; z: across the church
const LEAF := 1.26  # each leaf, across

var _leaves: Array[Node3D] = []
var _chains: Node3D
var _open := false


func _ready() -> void:
	add_to_group(&"interactables")
	var stone := _painted(KIT.STONE, Color(0.74, 0.76, 0.88))
	var oak := _painted(KIT.PLANK, Color(0.80, 0.80, 0.98))  # brown boards go black in this moonlight
	var iron := _mat(Color(0.17, 0.17, 0.19), 0.55, 0.5)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.004, 0.004, 0.006)
	var k := 0.28  # the kerb's thickness
	for s: float in [-1.0, 1.0]:
		_box(self, stone, Vector3(0, SIZE.y * 0.5 - 0.15, s * (SIZE.z - k) * 0.5), Vector3(SIZE.x, SIZE.y + 0.3, k))
		_box(self, stone, Vector3(s * (SIZE.x - k) * 0.5, SIZE.y * 0.5 - 0.15, 0), Vector3(k, SIZE.y + 0.3, SIZE.z - k * 2.0))
		_box(self, stone, Vector3(0, SIZE.y - 0.03, s * (SIZE.z - k) * 0.5), Vector3(SIZE.x + 0.12, 0.10, k + 0.12))
		_box(self, stone, Vector3(s * (SIZE.x - k) * 0.5, SIZE.y - 0.03, 0), Vector3(k + 0.12, 0.10, SIZE.z - k * 2.0))
	# the stair: a few steps, each darker, then nothing
	for i in 4:
		var step := _painted(KIT.STONE, Color(0.5, 0.5, 0.58) * (1.0 - 0.27 * i))
		_box(self, step, Vector3(-SIZE.x * 0.5 + k + 0.16 + 0.32 * i, 0.36 - 0.10 * i, 0), Vector3(0.32, 0.14, SIZE.z - k * 2.0))
	_box(self, dark, Vector3(0.42, 0.03, 0), Vector3(1.0, 0.02, SIZE.z - k * 2.0))
	for s: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(0, SIZE.y + 0.05, s * (SIZE.z - k) * 0.5)
		add_child(hinge)
		_leaves.append(hinge)
		for p in 5:
			_box(hinge, oak, Vector3(-0.80 + 0.40 * p, 0.0, -s * LEAF * 0.5 - s * 0.1), Vector3(0.385, 0.10 + 0.012 * (p % 2), LEAF + 0.16))
		for x: float in [-0.72, 0.0, 0.72]:
			_box(hinge, iron, Vector3(x, 0.055, -s * LEAF * 0.5 - s * 0.06), Vector3(0.13, 0.035, LEAF + 0.1))
			for n in 4:
				_box(hinge, iron, Vector3(x, 0.082, -s * (0.16 + 0.34 * n)), Vector3(0.05, 0.03, 0.05))
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.07
		tm.outer_radius = 0.105
		tm.rings = 14
		tm.ring_segments = 6
		tm.material = iron
		ring.mesh = tm
		ring.position = Vector3(0.36, 0.09, -s * (LEAF - 0.16))
		hinge.add_child(ring)
	# two chains crosswise, and the seal where they meet
	_chains = Node3D.new()
	_chains.position.y = SIZE.y + 0.16
	add_child(_chains)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(-1.10, 0, -1.45 * s)
		var b := Vector3(1.10, 0, 1.45 * s)
		var n := 22
		for i in n:
			var link := _box(_chains, iron, a.lerp(b, (i + 0.5) / n), Vector3(0.05, 0.05, 0.20))
			link.basis = Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z)) * Basis(Vector3.BACK, PI * 0.25 + PI * 0.5 * (i % 2))
			link.scale = Vector3(1.5, 0.6, 1.0) if i % 2 else Vector3(0.6, 1.5, 1.0)
	var plate := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.24
	cm.bottom_radius = 0.27
	cm.height = 0.07
	cm.radial_segments = 20
	cm.material = iron
	plate.mesh = cm
	plate.position.y = 0.05
	_chains.add_child(plate)
	var red := _mat(Color(0.45, 0.04, 0.035), 0.6)
	_box(_chains, red, Vector3(0, 0.095, 0), Vector3(0.34, 0.03, 0.085))
	_box(_chains, red, Vector3(0, 0.096, 0), Vector3(0.085, 0.03, 0.34))
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(SIZE.x + 0.1, SIZE.y + 0.4, SIZE.z + 0.1)
	shape.shape = box
	shape.position.y = SIZE.y * 0.5 - 0.1
	add_child(shape)
	WorldState.flag_changed.connect(func(key: StringName, _v: Variant) -> void:
		if key == FLAG:
			_show_open(true))
	if WorldState.get_flag(FLAG, false):
		_show_open(false)


func is_open() -> bool:
	return _open


func get_interact_text() -> String:
	return "Look down into the dark" if _open else "Try the chains"


func interact(_player: Node3D) -> void:
	Net.system_message("The stair goes down into the dark. Cold air comes up. Not yet." if _open
			else "The leaves are chained, and stamped with the red cross.")


func _show_open(animate: bool) -> void:
	if _open:
		return
	_open = true
	_chains.visible = false
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var to := Vector3(deg_to_rad(112.0) * s, 0, 0)
		if animate:
			create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).tween_property(_leaves[i], "rotation", to, 1.6)
		else:
			_leaves[i].rotation = to


func _box(parent: Node3D, mat: Material, at: Vector3, size: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = at
	parent.add_child(mi)
	return mi


static func _painted(source: Material, tint: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = source.duplicate()
	m.albedo_color = m.albedo_color * tint
	m.normal_enabled = false
	return m


static func _mat(tint: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = metal
	return m
