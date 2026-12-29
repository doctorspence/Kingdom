extends Node3D
## A willow reliquary bound with brass and three witch lights. Local +Z is the clasp.
## Give each cache a stable node name for RPCs and a unique world flag before adding it.

const REWARDS := preload("res://data/loot/loot_mire_elite.tres")
const HINGE := Vector3(0, 0.62, -0.37)

var _key: StringName
var _lid := Node3D.new()
var _light := OmniLight3D.new()
var _timber := StandardMaterial3D.new()
var _brass := StandardMaterial3D.new()
var _stone := StandardMaterial3D.new()
var _surfaces: Dictionary[Material, SurfaceTool] = {}


func setup(key: StringName) -> void:
	_key = key


func _ready() -> void:
	assert(_key != &"")
	_build()
	WorldState.flag_changed.connect(_changed)
	if WorldState.get_flag(_key):
		_unseal(false)
	else:
		add_to_group(&"interactables")


func get_interact_text() -> String:
	return "Unseal the witch's cache" if is_in_group(&"interactables") else ""


func interact(player: Node3D) -> void:
	if multiplayer.is_server():
		_claim(player as Player)
	else:
		_request.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request() -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	for player in get_tree().get_nodes_in_group(&"player"):
		if player is Player and player.get_multiplayer_authority() == sender:
			_claim(player)
			return


func _claim(player: Player) -> void:
	if not player or player.is_dead() or WorldState.get_flag(_key):
		return
	if player.global_position.distance_to(global_position) > Player.INTERACT_RANGE:
		return
	WorldState.set_flag(_key, true)
	Loot.enemy_died(self, REWARDS, 0)


func _changed(key: StringName, value: Variant) -> void:
	if key == _key and value and is_in_group(&"interactables"):
		_unseal(true)


func _unseal(animate: bool) -> void:
	remove_from_group(&"interactables")
	if not animate:
		_lid.rotation_degrees.x = -104.0
		_stone.emission_energy_multiplier = 0
		_light.visible = false
		return
	Audio.sfx(&"pickup", global_position)
	var motion := create_tween().set_parallel()
	motion.tween_property(_lid, "rotation_degrees:x", -104.0, 0.78).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	motion.tween_property(_stone, "emission_energy_multiplier", 0.0, 0.55)
	motion.tween_property(_light, "light_energy", 0.0, 0.85)


func _build() -> void:
	_timber.albedo_color = Color("502c2b")
	_timber.roughness = 0.84
	_brass.albedo_color = Color("d99843")
	_brass.metallic = 0.63
	_brass.roughness = 0.39
	_stone.albedo_color = Color("318578")
	_stone.emission_enabled = true
	_stone.emission = Color("54ffd4")
	_stone.emission_energy_multiplier = 3.8

	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(1.32, 0.65, 0.78)
	collider.shape = bounds
	collider.position.y = bounds.size.y / 2
	body.add_child(collider)
	add_child(body)
	_lid.position = HINGE
	add_child(_lid)
	_light.position = Vector3(0, 0.89, 0.68)
	_light.light_color = Color("7fffd4")
	_light.light_energy = 1.85
	_light.omni_range = 2.65
	add_child(_light)

	# Hollow plank box with bracket feet, folded corner straps and ring pulls.
	_box(Vector3(0, 0.13, 0), Vector3(1.32, 0.1, 0.76))
	for side: int in [-1, 1]:
		_box(Vector3(0.605 * side, 0.4, 0), Vector3(0.08, 0.44, 0.68))
		for i in 4:
			_box(Vector3(0, 0.235 + i * 0.11, 0.34 * side), Vector3(1.3, 0.106, 0.07))
		for end: int in [-1, 1]:
			var x := 0.55 * side
			_box(Vector3(x, 0.08, end * 0.28), Vector3(0.17, 0.16, 0.16), _brass)
			_box(Vector3(x, 0.37, end * 0.38), Vector3(0.09, 0.5, 0.025), _brass)
			for y: float in [0.23, 0.51]:
				_box(Vector3(x, y, end * 0.398), Vector3.ONE * 0.032, _brass, PI / 4)
		_box(Vector3(0.655 * side, 0.47, 0), Vector3(0.065, 0.08, 0.12), _brass)
		_ring(Vector3(0.676 * side, 0.38, 0), 0.094, PI / 2)
	for y: float in [0.165, 0.586]:
		for signum: int in [-1, 1]:
			_box(Vector3(0, y, signum * 0.354), Vector3(1.34, 0.038, 0.092), _brass)
			_box(Vector3(0.625 * signum, y, 0), Vector3(0.09, 0.038, 0.71), _brass)

	_flush(body)
	# Stepped roof, bands over the crown, and a hanging seal in a double halo.
	for i in 4:
		var depth := 0.82 - i * 0.155
		var y := 0.66 + i * 0.073
		_box(Vector3(0, y, 0), Vector3(1.35, 0.072, depth))
		for x: float in [-0.55, 0.0, 0.55]:
			_box(Vector3(x, y, 0), Vector3(0.09, 0.082, depth + 0.02), _brass)
	for side: int in [-1, 1]:
		_box(Vector3(0, 0.783, 0.24 * side), Vector3(1.37, 0.034, 0.5), _brass, 0, side * 0.76)
		_box(Vector3(0.36 * side, 0.56, 0.43), Vector3(0.017, 0.23, 0.02), _brass)
		_charm(Vector3(0.36 * side, 0.42, 0.43), 0.053)
	_ring(Vector3(0, 0.53, 0.445), 0.166)
	_ring(Vector3(0, 0.53, 0.445), 0.126)
	_charm(Vector3(0, 0.53, 0.445), 0.117)
	_flush(_lid)


func _charm(at: Vector3, size: float) -> void:
	_box(at, Vector3(size, size, 0.045), _brass, PI / 4)
	_box(at + Vector3.BACK * 0.025, Vector3(size * 0.7, size * 0.7, 0.03), _stone, PI / 4)


func _ring(at: Vector3, radius: float, yaw := 0.0) -> void:
	var ring := TorusMesh.new()
	ring.rings = 24
	ring.ring_segments = 6
	ring.inner_radius = radius - 0.013
	ring.outer_radius = radius + 0.013
	_append(ring, _brass, at, Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2))


func _box(at: Vector3, size: Vector3, mat := _timber, roll := 0.0, pitch := 0.0) -> void:
	var box := BoxMesh.new()
	box.size = size
	_append(box, mat, at, Basis.from_euler(Vector3(pitch, 0, roll)))


# Bake each moving part once, with one draw per finish.
func _append(mesh: PrimitiveMesh, mat: Material, at: Vector3, basis: Basis) -> void:
	if not _surfaces.has(mat):
		_surfaces[mat] = SurfaceTool.new()
		_surfaces[mat].begin(Mesh.PRIMITIVE_TRIANGLES)
	_surfaces[mat].append_from(mesh, 0, Transform3D(basis, at))


func _flush(parent: Node3D) -> void:
	var model := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	for mat in _surfaces:
		var surface := _surfaces[mat]
		surface.set_material(mat)
		surface.commit(mesh)
	_surfaces.clear()
	model.mesh = mesh
	model.position = -parent.position
	parent.add_child(model)
