extends Node
## The Gaoler's lever (C65, K11): shut gate blocks, pulling the lever sets the gate's world flag, the gate opens.
##   Godot_console --headless --path . --script res://tests/run.gd -- highcrown_lever_check

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var bad := 0
	WorldState.reset()
	var scene: Node = load("res://levels/highcrown/highcrown.tscn").instantiate()
	scene.get_node(^"SpawnDirector").free()
	get_tree().root.add_child(scene)
	for i in 5:
		await get_tree().physics_frame
	var lever := scene.get_node(^"GaolersLever")
	var gate := scene.get_node(^"CellBlockGate")
	var shape := gate.get_child(gate.get_child_count() - 1) as CollisionShape3D
	if lever == null or gate == null or shape == null or shape.disabled:
		print("FAIL: lever or shut gate missing"); bad += 1
	if not lever.is_in_group(&"interactables"):
		print("FAIL: lever is not interactable"); bad += 1
	lever.call(&"interact", null)
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not WorldState.get_flag(&"opened_hc_cell_block", false):
		print("FAIL: the flag is not set"); bad += 1
	if not shape.disabled:
		print("FAIL: the gate did not open"); bad += 1
	if lever.is_in_group(&"interactables"):
		print("FAIL: the pulled lever is still interactable"); bad += 1
	WorldState.reset()
	print("PASS: lever opens the Cell-Block Gate" if bad == 0 else "FAIL: %d" % bad)
	get_tree().quit(0 if bad == 0 else 1)
