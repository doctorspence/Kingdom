extends Node
## QA probe (Gullet overhaul area 3, 2026-12-05): which look do Highcrown's chests, gates and secret
## walls get from the shared scripts (loot_chest.gd, shortcut_gate.gd, secret_wall.gd)?
## Headless:  Godot --headless --path . --script res://tests/run.gd -- qa_shared_look_probe


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for path in ["res://levels/highcrown/highcrown.tscn", "res://levels/tithelands/props/gullet.tscn"]:
		var scene: Node = load(path).instantiate()
		get_tree().root.add_child(scene)
		await get_tree().process_frame
		await get_tree().process_frame
		for n in scene.find_children("*", "", true, false):
			var s: Script = n.get_script()
			if s == null or not (s.resource_path.get_file() in ["loot_chest.gd", "shortcut_gate.gd", "secret_wall.gd"]):
				continue
			var meshes: Array = []
			for m in n.find_children("*", "MeshInstance3D", true, false):
				meshes.append((m as MeshInstance3D).mesh.get_class() if (m as MeshInstance3D).mesh else "none")
			print("LOOK %s | %s | %s | %s" % [path.get_file(), s.resource_path.get_file(), n.name, ",".join(meshes)])
		scene.queue_free()
		await get_tree().process_frame
	get_tree().quit()
