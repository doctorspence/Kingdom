extends SceneTree
## Makes the Hunting Bow's model: the forged bows' shape in plain dark yew, horn tips, no metal.
##   Godot_console --headless --path . --script res://tools/build_hunting_bow.gd

func _initialize() -> void:
	var from: Node3D = load("res://assets/equipment/Weapons/Bows/steel_bow.scn").instantiate()
	var src: ArrayMesh = (from.get_node("Mesh") as MeshInstance3D).mesh
	var mesh := ArrayMesh.new()
	for i in src.get_surface_count():
		var mat := src.surface_get_material(i).duplicate() as StandardMaterial3D
		if i == 0:
			mat.albedo_color = Color(0.62, 0.45, 0.33)
		elif i == 1:
			mat.albedo_color = Color(0.62, 0.55, 0.48)
		elif i == 2:   # the metal fittings become bound horn
			mat = (src.surface_get_material(1) as StandardMaterial3D).duplicate()
			mat.albedo_color = Color(0.42, 0.35, 0.28)
			mat.resource_name = "horn"
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(i))
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	from.name = "Weapon_bow_hunting"
	from.scene_file_path = ""
	(from.get_node("Mesh") as MeshInstance3D).mesh = mesh
	for n in from.get_children():
		n.owner = from
	var out := PackedScene.new()
	out.pack(from)
	print("saved ", ResourceSaver.save(out, "res://assets/equipment/Weapons/Bows/hunting_bow.scn", ResourceSaver.FLAG_COMPRESS))
	from.free()
	quit()
