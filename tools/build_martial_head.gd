extends "res://tools/build_martial.gd"
## Puts the Martial's head, hair and bare skin in the game (martial_face.res, the bare_* pieces of hero_martial.scn) from
## the bundle that tools/martial/human/export_head.py writes. Clothes, gear and the cloak stay as build_martial.gd made them.
##   Godot_console --headless --path . --script res://tools/build_martial_head.gd -- <folder with head.json, head.bin and tex/>
## The first time (new textures) it asks for an import between two runs.


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("give the folder with head.json")
		quit(1)
		return
	var from: String = args[0]
	if _textures(from + "/tex/"):
		print("NEXT: run Godot with --import, then run this tool again.")
		quit()
		return
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/head.json"))
	_bin = FileAccess.get_file_as_bytes(from + "/head.bin")
	var skin := _material("skin")
	var root: Node3D = (ResourceLoader.load(DIR + "hero_martial.scn", "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
	for p: Dictionary in info.pieces:
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, _arrays(p, true), [], {}, skin, "skin")
		im.generate_lods(25.0, 60.0, [])
		(root.get_node(NodePath(p.piece)) as MeshInstance3D).mesh = im.get_mesh()
		print("  %s %d" % [p.piece, (p.t[1] as float) / 3])
	var ps := PackedScene.new()
	ps.pack(root)
	_save(ps, "hero_martial.scn")
	root.free()
	var data: Resource = FaceData.new()
	for f: Dictionary in info.face:
		var arrays := _arrays(f, f.name == "head")
		if f.has("tan"):
			arrays[Mesh.ARRAY_TANGENT] = _floats(f.tan)
		var part := {"mat": f.mat, "arrays": arrays, "shapes": {}, "lods": {}}
		if f.has("lods"):   # hair: fewer locks further away
			for l: Array in f.lods:
				part.lods[float(l[0])] = _ints(l[1])
		else:
			var im := ImporterMesh.new()
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
			im.generate_lods(25.0, 60.0, [])
			for i in im.get_surface_lod_count(0):
				part.lods[im.get_surface_lod_size(0, i)] = im.get_surface_lod_indices(0, i)
		for k: String in f.shapes:
			part.shapes[k] = [_ints(f.shapes[k][0]), _vecs(f.shapes[k][1])]
		if f.has("follow"):
			part["follow"] = [_ints(f.follow[0]), _floats(f.follow[1])]
		if f.has("per"):
			part["per"] = int(f.per)
		if f.has("weld"):
			part["weld"] = _ints(f.weld)
		data.parts[f.name] = part
		print("  %s %d, further away %s" % [f.name, (f.t[1] as float) / 3, part.lods.values().map(func(l): return l.size() / 3)])
	_save(data, "martial_face.res")
	quit()
