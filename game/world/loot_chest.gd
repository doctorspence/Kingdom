class_name LootChest
extends Node3D
## A chest that rolls its drop table when opened (once, until someone rests at a shrine).
## Coins and souls go to everyone nearby; items drop on the floor for need/greed.

@export var table: LootTable
@export var chest_name := "Chest"

var opened := false
var _lid: Node3D

const TIM := preload("res://game/world/gullet_timbers.gd")


func _ready() -> void:
	add_to_group(&"interactables")
	add_to_group(&"respawn_on_rest")
	# The iron-bound look is the Gullet's (look overhaul); other chests (Highcrown) keep the classic boxes.
	var in_gullet: bool = get_parent() != null and get_parent().get_script() == load("res://game/world/gullet.gd")
	var body := MeshInstance3D.new()
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.6, -0.35)
	var lm := MeshInstance3D.new()
	if in_gullet:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5150
		body.mesh = _body_mesh(rng)
		lm.mesh = _lid_mesh(rng)
	else:
		_classic_look(body, lm)
	add_child(body)
	_lid.add_child(lm)
	add_child(_lid)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 0.8, 0.7)
	shape.shape = box
	shape.position.y = 0.4
	var sb := StaticBody3D.new()
	sb.add_child(shape)
	add_child(sb)


## The original plain box chest (kept for chests outside the Gullet, e.g. Highcrown).
func _classic_look(body: MeshInstance3D, lm: MeshInstance3D) -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3(1.1, 0.6, 0.7)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.38, 0.25, 0.13)
	bm.material = mat
	body.mesh = bm
	body.position.y = 0.3
	var lb := BoxMesh.new()
	lb.size = Vector3(1.1, 0.2, 0.7)
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.3, 0.2, 0.1)
	lb.material = lmat
	lm.mesh = lb
	lm.position = Vector3(0, 0.1, 0.35)


## The chest's own wood and iron (dark grey-brown oak, dark iron). The front is +Z, the hinge is at the back.
const OAK := Color(0.78, 0.72, 0.66)
const OAK_DARK := Color(0.6, 0.55, 0.5)
const IRON := Color(0.17, 0.165, 0.16)


## The box: planks (grooves between them), an iron foot band, two iron straps, corner plates and a lock plate.
func _body_mesh(rng: RandomNumberGenerator) -> ArrayMesh:
	var b := TIM.Batch.new(rng)
	b.box(&"wood", Vector3(0, 0.3, 0), Vector3(1.1, 0.6, 0.7), OAK, Basis.IDENTITY, 0.2)
	# Plank grooves and edges on the front and the two ends.
	for k in 3:
		var gy := 0.14 + 0.15 * k
		b.box(&"wood", Vector3(0, gy, 0.352), Vector3(1.08, 0.014, 0.012), OAK_DARK, Basis.IDENTITY, 0.0)
		for s in [-1.0, 1.0]:
			b.box(&"wood", Vector3(s * 0.552, gy, 0), Vector3(0.012, 0.014, 0.68), OAK_DARK, Basis.IDENTITY, 0.0)
	# Foot band and straps (they wrap the front, the top rail and the ends).
	b.box(&"iron", Vector3(0, 0.035, 0), Vector3(1.13, 0.07, 0.73), IRON, Basis.IDENTITY, 0.0)
	b.box(&"iron", Vector3(0, 0.575, 0), Vector3(1.13, 0.05, 0.73), IRON, Basis.IDENTITY, 0.0)
	for sx in [-0.38, 0.38]:
		b.box(&"iron", Vector3(sx, 0.3, 0.354), Vector3(0.09, 0.6, 0.012), IRON, Basis.IDENTITY, 0.0)
	for s in [-1.0, 1.0]:
		b.box(&"iron", Vector3(s * 0.554, 0.3, 0.0), Vector3(0.012, 0.6, 0.1), IRON, Basis.IDENTITY, 0.0)
		b.box(&"iron", Vector3(s * 0.554, 0.3, 0.27), Vector3(0.012, 0.6, 0.07), IRON, Basis.IDENTITY, 0.0)
		b.box(&"iron", Vector3(s * 0.554, 0.3, -0.27), Vector3(0.012, 0.6, 0.07), IRON, Basis.IDENTITY, 0.0)
		# Carry handle ring on each end.
		b.pole(&"iron", Vector3(s * 0.57, 0.4, -0.05), Vector3(s * 0.62, 0.4, -0.05), 0.012, 0.012, IRON, 4, 0.0)
		b.pole(&"iron", Vector3(s * 0.62, 0.4, -0.05), Vector3(s * 0.62, 0.3, -0.05), 0.012, 0.012, IRON, 4, 0.0)
		b.pole(&"iron", Vector3(s * 0.62, 0.3, -0.05), Vector3(s * 0.62, 0.3, 0.05), 0.012, 0.012, IRON, 4, 0.0)
		b.pole(&"iron", Vector3(s * 0.62, 0.3, 0.05), Vector3(s * 0.57, 0.4, 0.05), 0.012, 0.012, IRON, 4, 0.0)
	# The back too (hinge straps), so it reads from any side.
	for sx in [-0.38, 0.38]:
		b.box(&"iron", Vector3(sx, 0.3, -0.354), Vector3(0.09, 0.6, 0.012), IRON, Basis.IDENTITY, 0.0)
		b.box(&"iron", Vector3(sx, 0.56, -0.364), Vector3(0.12, 0.1, 0.02), IRON, Basis.IDENTITY, 0.0)
		for ry in [0.1, 0.3]:
			b.box(&"iron", Vector3(sx, ry, -0.362), Vector3(0.035, 0.035, 0.02), IRON, Basis.IDENTITY, 0.0)
	# Rivets.
	for sx in [-0.38, 0.38]:
		for ry in [0.1, 0.3, 0.5]:
			b.box(&"iron", Vector3(sx, ry, 0.362), Vector3(0.035, 0.035, 0.02), IRON, Basis.IDENTITY, 0.0)
	# The lock plate and keyhole on the front, under the lid's edge.
	b.box(&"iron", Vector3(0, 0.46, 0.36), Vector3(0.14, 0.18, 0.02), IRON, Basis.IDENTITY, 0.0)
	b.box(&"iron", Vector3(0, 0.46, 0.372), Vector3(0.025, 0.06, 0.006), Color(0.04, 0.04, 0.04), Basis.IDENTITY, 0.0)
	return b.to_mesh()


## The lid, in the pivot's own space (hinge along the back-bottom edge): a low vault of three facets, strapped.
func _lid_mesh(rng: RandomNumberGenerator) -> ArrayMesh:
	var b := TIM.Batch.new(rng, -0.6)
	var c := OAK * 0.95
	var tilt := 0.62
	b.box(&"wood", Vector3(0, 0.22, 0.35), Vector3(1.1, 0.05, 0.3), c, Basis.IDENTITY, 0.0)
	for s in [-1.0, 1.0]:
		b.box(&"wood", Vector3(0, 0.13 + 0.0, 0.35 + s * 0.27), Vector3(1.1, 0.05, 0.32), c, Basis(Vector3.RIGHT, s * tilt), 0.0)
	# The sides under the vault, closing the ends.
	for s in [-1.0, 1.0]:
		b.box(&"wood", Vector3(s * 0.54, 0.09, 0.35), Vector3(0.02, 0.18, 0.7), OAK_DARK, Basis.IDENTITY, 0.0)
	b.box(&"wood", Vector3(0, 0.05, 0.7), Vector3(1.1, 0.1, 0.02), OAK_DARK, Basis.IDENTITY, 0.0)
	b.box(&"wood", Vector3(0, 0.05, 0.0), Vector3(1.1, 0.1, 0.02), OAK_DARK, Basis.IDENTITY, 0.0)
	# Iron straps over the vault (three facets each) and an iron rim.
	for sx in [-0.38, 0.38]:
		b.box(&"iron", Vector3(sx, 0.24, 0.35), Vector3(0.09, 0.012, 0.3), IRON, Basis.IDENTITY, 0.0)
		for s in [-1.0, 1.0]:
			b.box(&"iron", Vector3(sx, 0.145, 0.35 + s * 0.275), Vector3(0.09, 0.012, 0.32), IRON, Basis(Vector3.RIGHT, s * tilt), 0.0)
	b.box(&"iron", Vector3(0, 0.0, 0.35), Vector3(1.13, 0.03, 0.73), IRON, Basis.IDENTITY, 0.0)
	# The hasp, hanging from the lid over the lock plate.
	b.box(&"iron", Vector3(0, 0.0, 0.715), Vector3(0.06, 0.14, 0.015), IRON, Basis.IDENTITY, 0.0)
	return b.to_mesh()


func get_interact_text() -> String:
	return "" if opened else "Open the %s" % chest_name


func interact(_player: Node3D) -> void:
	if opened:
		return
	if multiplayer.is_server():
		_open_on_host()
	else:
		_net_open.rpc_id(1)
		_show_open()


@rpc("any_peer", "call_remote", "reliable")
func _net_open() -> void:
	if multiplayer.is_server() and not opened:
		_open_on_host()


func _open_on_host() -> void:
	if opened:
		return
	_show_open()
	if Net.is_online():
		_net_opened.rpc()
	if table:
		Loot.enemy_died(self, table, 0)


@rpc("authority", "call_remote", "reliable")
func _net_opened() -> void:
	_show_open()


func _show_open() -> void:
	opened = true
	_lid.rotation_degrees.x = 100.0
	Audio.sfx(&"pickup", global_position)


## Someone rested: the chest is full again.
func reset_from_rest() -> void:
	if Net.is_online():
		_net_reset.rpc()
	_reset()


@rpc("authority", "call_remote", "reliable")
func _net_reset() -> void:
	_reset()


func _reset() -> void:
	opened = false
	_lid.rotation_degrees.x = 0.0
