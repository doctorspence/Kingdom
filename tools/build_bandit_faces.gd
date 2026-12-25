extends SceneTree
## Bakes the bandits' face-kit heads (game/characters/faces/bandit_faces.gd) into
## assets/characters/bandit/faces/BF_<outfit>_<n>.res. Run again after changing the kit or that file:
##   Godot_console --headless --path . --script res://tools/build_bandit_faces.gd


func _initialize() -> void:
	var Faces: GDScript = load("res://game/characters/faces/bandit_faces.gd")
	var Kit: GDScript = load("res://game/characters/faces/face_kit.gd")
	DirAccess.make_dir_recursive_absolute(Faces.DIR)
	var mat_path: String = Faces.DIR + "bandit_face.tres"
	var mat: StandardMaterial3D = Kit.material().duplicate()
	ResourceSaver.save(mat, mat_path)
	mat = load(mat_path)
	for outfit: String in Faces.KINDS:
		var most := 0
		var t := Time.get_ticks_usec()
		for n in int(Faces.KINDS[outfit].count):
			var made: Dictionary = Kit.build(Faces.params(outfit, n))
			var a: Array = made.head.surface_get_arrays(0)
			if made.hair:
				var h: Array = made.hair.surface_get_arrays(0)
				for ch in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
					var both: Variant = a[ch]
					both.append_array(h[ch])
					a[ch] = both
			a[Mesh.ARRAY_TANGENT] = null
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			m.surface_set_material(0, mat)
			most = maxi(most, m.surface_get_array_len(0) / 3)
			var err := ResourceSaver.save(m, "%sBF_%s_%d.res" % [Faces.DIR, outfit, n], ResourceSaver.FLAG_COMPRESS)
			if err != OK:
				push_error("%s %d: %d" % [outfit, n, err])
		print("%-9s %d faces, up to %d triangles, %.1f ms each" % [outfit, int(Faces.KINDS[outfit].count), most, (Time.get_ticks_usec() - t) / 1000.0 / int(Faces.KINDS[outfit].count)])
	quit()
