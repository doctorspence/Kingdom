extends SceneTree
## Writes the tier 2 weapons' own game models as .glb files, for the pictures tier2.py renders. Run:
##   Godot_console.exe --headless --path . --script res://tools/item_icons/export_models.gd -- <folder>

const Spec := preload("res://assets/equipment/eq_spec_weapons.gd")


func _initialize() -> void:
	quit.call_deferred()
	var out: String = OS.get_cmdline_user_args()[0]
	for e: Dictionary in Spec.entries():
		var id := String(e.id).trim_prefix("item_")
		var node := Spec.build(id)
		var holder := Node3D.new()
		holder.add_child(node)
		if id == "unsworn_shield":  # stood up straight and facing the viewer
			node.transform = Spec.shield_frame().affine_inverse()
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var m := mi.get_active_material(s)
				m.resource_name = m.resource_path.get_file().get_basename()
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var err := doc.append_from_scene(holder, state)
		if err == OK:
			err = doc.write_to_filesystem(state, "%s/item_%s.glb" % [out, id])
		print(id, " err=", err)
