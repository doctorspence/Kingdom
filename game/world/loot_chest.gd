class_name LootChest
extends Node3D
## A chest that rolls its drop table when opened (once, until someone rests at a shrine).
## Coins and souls go to everyone nearby; items drop on the floor for need/greed.

@export var table: LootTable
@export var chest_name := "Chest"

## Which 12th-century chest it looks like (game/world/chest_models.gd). Auto: a dug-out chest in the
## Gullet, a plank-and-stile chest anywhere else.
@export_enum("Auto", "Plank-and-stile", "Dug-out", "Iron-bound coffer", "Gabled ark") var style := 0

var opened := false
var _lid: Node3D
var _open_deg := -100.0
var _tween: Tween

const MODELS := preload("res://game/world/chest_models.gd")


func _ready() -> void:
	add_to_group(&"interactables")
	add_to_group(&"respawn_on_rest")
	var m: Dictionary = MODELS.build(_kind())
	var body := MeshInstance3D.new()
	body.mesh = m.body
	add_child(body)
	_lid = Node3D.new()
	_lid.position = m.hinge
	var lm := MeshInstance3D.new()
	lm.mesh = m.lid
	_lid.add_child(lm)
	add_child(_lid)
	_open_deg = m.open_deg
	var size: Vector3 = m.size
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y * 0.5
	var sb := StaticBody3D.new()
	sb.add_child(shape)
	add_child(sb)


func _kind() -> int:
	if style > 0:
		return style - 1
	var in_gullet: bool = get_parent() != null and get_parent().get_script() == load("res://game/world/gullet.gd")
	return MODELS.DUGOUT if in_gullet else MODELS.BOARDED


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
	# The lid swings up and falls back a little on its hinge.
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_lid, "rotation_degrees:x", _open_deg * 1.04, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_lid, "rotation_degrees:x", _open_deg, 0.18).set_trans(Tween.TRANS_SINE)
	Audio.sfx(&"pickup", global_position)


## Its zone was let go and has come back (levels/realm/realm.gd), and nobody rested since it was
## opened: it stands open and empty, as you left it.
func leave_open() -> void:
	opened = true
	_lid.rotation_degrees.x = _open_deg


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
	if _tween:
		_tween.kill()
	_lid.rotation_degrees.x = 0.0
