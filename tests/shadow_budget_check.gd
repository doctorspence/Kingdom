extends Node
## Synthetic scene with the same Core/zone split as the realm and a separate portrait.

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(ok: bool, label: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + label)
	if not ok:
		_fails += 1


func _add_manager(parent: Node) -> ShadowBudget:
	var manager := ShadowBudget.new()
	parent.add_child(manager)
	if DisplayServer.get_name() == "headless":
		manager._find_lights() # Normally skipped by the headless server.
	return manager


func _run() -> void:
	var realm := Node3D.new()
	realm.add_to_group(&"realm")
	add_child(realm)
	var core := Node3D.new()
	realm.add_child(core)
	var preview := SubViewport.new()
	preview.own_world_3d = true
	core.add_child(preview)
	var torch := OmniLight3D.new()
	torch.shadow_enabled = true
	preview.add_child(torch)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	core.add_child(sun)
	var zone := Node3D.new()
	realm.add_child(zone)
	zone.add_child(OmniLight3D.new()) # A non-shadowing lantern.
	var lamps: Array[Light3D] = []
	for x in [2, 5, 8, 12, 80]:
		var lamp: Light3D = SpotLight3D.new() if x == 5 else OmniLight3D.new()
		lamp.position.x = x
		lamp.shadow_enabled = true
		zone.add_child(lamp)
		lamps.append(lamp)
	var manager := _add_manager(core)
	_ok(manager._lights.size() == lamps.size() and manager._lights.has(lamps[1]), "sibling zone lamps found")
	_ok(not manager._lights.has(torch) and not manager._lights.has(sun), "portrait and sun excluded")
	manager._apply_budget(Vector3.ZERO)
	_ok(lamps.all(func(l: Light3D): return l.shadow_enabled == (l.position.x <= 8)), "nearest three only")
	manager._apply_budget(Vector3(80, 0, 0))
	_ok(lamps.all(func(l: Light3D): return l.shadow_enabled == (l.position.x == 80)), "camera move restores the distant lamp")
	_ok(sun.shadow_enabled and torch.shadow_enabled, "other lighting unaffected")
	zone.free()
	manager._apply_budget(Vector3.ZERO)
	_ok(manager._lights.is_empty(), "unloaded lamps released")
	var added := OmniLight3D.new()
	added.shadow_enabled = true
	realm.add_child(added)
	_ok(manager._lights.has(added), "later streamed lamp discovered without rescanning")
	realm.free()
	var standalone := Node3D.new()
	add_child(standalone)
	var fire := OmniLight3D.new()
	fire.shadow_enabled = true
	standalone.add_child(fire)
	manager = _add_manager(standalone)
	_ok(manager._lights.size() == 1 and manager._lights.has(fire), "standalone zone supported")
	standalone.free()
	print("PASS: shadow budget" if _fails == 0 else "FAIL: %d problem(s)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)
