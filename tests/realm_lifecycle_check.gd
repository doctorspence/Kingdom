extends Node
## Exercise the real streaming queue without building terrain or starting a host.

class TinyRealm extends "res://levels/realm/realm.gd":
	func _instance(_id: String) -> Node3D:
		var zone := Node3D.new()
		for part in ["Terrain", "First", "Second"]:
			var child := Node3D.new()
			child.name = part
			zone.add_child(child)
		return zone


func _ready() -> void:
	var failures := 0
	for stage in ["fetching", "adding", "loaded"]:
		var realm := TinyRealm.new()
		var oracle := realm._instance("test")
		realm._oracle["test"] = oracle
		realm._begin("test")
		var zone: Node3D = realm.zones.test
		var parts: Array = realm._parts.test
		var watched := [oracle, zone, zone.get_node("Terrain"), parts[0], parts[1]]
		if stage != "fetching":
			realm.add_child(zone)
			zone.add_child(parts.pop_front())
		if stage == "loaded":
			zone.add_child(parts.pop_front())
			realm._parts.erase("test")
		realm.free()
		var live := watched.filter(is_instance_valid)
		print("  %s: %d surviving nodes" % [stage, live.size()])
		failures += live.size()
		for node in live:
			if is_instance_valid(node):
				node.free()
	print("PASS: realm lifecycle" if failures == 0 else "FAIL: %d surviving nodes" % failures)
	get_tree().quit(0 if failures == 0 else 1)
