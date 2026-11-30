extends Node3D
## A wall lever (MASTER_PLAN K11): interact to pull it, and it sets a world flag. The flag is the
## world's (WorldState): the host decides, every player sees the lever down and whatever listens to
## the flag (the Cell-Block Gate listens to its own "opened_" flag) reacts. It stays pulled, saved
## with the world. It works any time; it faces its local +Z.

@export var flag := &"lever"
@export var prompt := "Pull the lever"

var _arm: Node3D


func _ready() -> void:
	var iron: Material = load("res://levels/common/materials/iron.tres")
	var stone: Material = load("res://levels/common/materials/dark_wood.tres")
	var plate := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.5, 0.9, 0.12)
	pm.material = stone
	plate.mesh = pm
	plate.position = Vector3(0, 1.3, 0.06)
	add_child(plate)
	var slot := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.08, 0.6, 0.06)
	sm.material = iron
	slot.mesh = sm
	slot.position = Vector3(0, 1.3, 0.14)
	add_child(slot)
	_arm = Node3D.new()
	_arm.position = Vector3(0, 1.3, 0.2)
	add_child(_arm)
	var rod := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.07, 0.7, 0.07)
	rm.material = iron
	rod.mesh = rm
	rod.position = Vector3(0, 0.3, 0)
	_arm.add_child(rod)
	var knob := MeshInstance3D.new()
	var km := SphereMesh.new()
	km.radius = 0.1
	km.height = 0.2
	km.material = iron
	knob.mesh = km
	knob.position = Vector3(0, 0.68, 0)
	_arm.add_child(knob)
	WorldState.flag_changed.connect(func(key: StringName, _v: Variant) -> void:
		if key == flag:
			_show(true))
	if is_pulled():
		_show(false)
	else:
		_arm.rotation.x = -0.6
		add_to_group(&"interactables")


func is_pulled() -> bool:
	return WorldState.get_flag(flag, false)


func get_interact_text() -> String:
	return "" if is_pulled() else prompt


func interact(_player: Node3D) -> void:
	if is_pulled():
		return
	WorldState.set_flag(flag, true)
	Audio.sfx(&"shield_bash", global_position, -2.0)
	CombatFx.word(global_position + Vector3.UP * 2.0, "Something shifts far off")


func _show(animate: bool) -> void:
	remove_from_group(&"interactables")
	if animate:
		create_tween().tween_property(_arm, "rotation:x", 0.6, 0.5).set_trans(Tween.TRANS_SINE)
	else:
		_arm.rotation.x = 0.6
