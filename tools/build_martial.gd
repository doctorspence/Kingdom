extends SceneTree
## Builds the Martial's HD look (assets/characters/hero/martial/) from the bundle that tools/martial/export_game.py
## writes: hero_martial.scn (one skinned mesh per piece), martial_cape.res (the cloak with its cloth points) and
## martial_face.res (the head with every slider of the character creator, hair and beards).
##   Godot_console --headless --path . --script res://tools/build_martial.gd -- <folder with bundle.json and tex/>
## The first time (new textures) it asks for an import between two runs, like tools/build_hero.gd.

const DIR := "res://assets/characters/hero/martial/"
const RIG_SCENE := "res://assets/characters/mannequin/UAL1_Standard.glb"
const FaceData := preload("res://game/characters/faces/hd_face_data.gd")
const SETS := ["skin", "cloth", "gear"]

var _bin: PackedByteArray


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("give the folder with bundle.json")
		quit(1)
		return
	var from: String = args[0]
	if _textures(from + "/tex/"):
		print("NEXT: run Godot with --import, then run this tool again.")
		quit()
		return
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/bundle.json"))
	_bin = FileAccess.get_file_as_bytes(from + "/bundle.bin")
	var mats := {}
	for s: String in SETS:
		mats[s] = _material(s)
	mats["braies"] = mats["cloth"].duplicate()
	mats["braies"].resource_name = "martial_braies"
	mats["braies"].albedo_color = Color(1.9, 1.95, 2.0)   # the trousers' weave, undyed
	ResourceSaver.save(mats["braies"], DIR + "martial_braies.tres")
	mats["braies"].take_over_path(DIR + "martial_braies.tres")
	var tuck := ShaderMaterial.new()
	tuck.resource_name = "martial_tucked"
	tuck.shader = load(DIR + "tucked.gdshader")
	for t in ["albedo", "normal", "orm"]:
		tuck.set_shader_parameter("tex_" + t, load(DIR + "martial_cloth_%s.png" % t))
	ResourceSaver.save(tuck, DIR + "martial_tucked.tres")
	var tuck_gear := tuck.duplicate() as ShaderMaterial
	tuck_gear.resource_name = "martial_tucked_gear"
	tuck_gear.set_shader_parameter("shine", 0.3)
	for t in ["albedo", "normal", "orm"]:
		tuck_gear.set_shader_parameter("tex_" + t, load(DIR + "martial_gear_%s.png" % t))
	ResourceSaver.save(tuck_gear, DIR + "martial_tucked_gear.tres")
	var outer := tuck.duplicate() as ShaderMaterial
	outer.resource_name = "martial_cape"
	outer.set_shader_parameter("depth", -0.035)
	outer.set_shader_parameter("outer_side_only", true)
	ResourceSaver.save(outer, DIR + "martial_cape_cloth.tres")
	var skin := _skin()
	var root := Node3D.new()
	root.name = "HeroMartial"
	var meshes := {}
	for p: Dictionary in info.pieces:
		if p.piece == "cape":
			continue
		if not meshes.has(p.piece):
			meshes[p.piece] = ImporterMesh.new()
		var arrays := _arrays(p, true)
		if p.piece == "leg_wraps":   # how far tucked.gdshader pushes them back: not at all at the ankle, over the shoe
			var how := PackedColorArray()
			for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				how.append(Color(smoothstep(0.185, 0.26, v.y), 0, 0))
			arrays[Mesh.ARRAY_COLOR] = how
		(meshes[p.piece] as ImporterMesh).add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mats[p.set], p.set)
	var total := 0
	for piece: String in meshes:
		var im: ImporterMesh = meshes[piece]
		im.generate_lods(25.0, 60.0, [])
		var mi := MeshInstance3D.new()
		mi.name = piece
		mi.mesh = im.get_mesh()
		mi.skin = skin
		root.add_child(mi)
		mi.owner = root
		var n := 0
		for s in mi.mesh.get_surface_count():
			n += (mi.mesh as ArrayMesh).surface_get_array_index_len(s) / 3
		if not piece.begins_with("bare_"):
			total += n
		print("  %s %d" % [piece, n])
	root.set_meta("triangles", total)
	var ps := PackedScene.new()
	ps.pack(root)
	_save(ps, "hero_martial.scn")
	root.free()
	# the cloak: its skin is the grid of cloth points
	var c: Dictionary = info.cape
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, _arrays(c, true), [], {}, mats.cloth, "cape")
	im.generate_lods(25.0, 60.0, [])
	var cape := im.get_mesh()
	var points := PackedVector3Array()
	for q: Array in c.points:
		points.append(Vector3(q[0], q[1], q[2]))
	var aim := PackedVector3Array()   # where the points like to hang: the made shape without its bumps
	for q: Array in c.aim:
		aim.append(Vector3(q[0], q[1], q[2]))
	var names := []
	for b: Array in c.bones:
		names.append(b.map(func(i): return info.bones[int(i)]))
	cape.set_meta("cape", {"cols": int(c.cols), "rows": int(c.rows), "points": points, "aim": aim, "bones": names, "weights": c.weights})
	_save(cape, "martial_cape.res")
	# the face
	var data: Resource = FaceData.new()
	for f: Dictionary in info.face:
		var part := {"mat": f.mat, "arrays": _arrays(f, f.name == "head"), "shapes": {}}
		for k: String in f.shapes:
			part.shapes[k] = [_ints(f.shapes[k][0]), _vecs(f.shapes[k][1])]
		if f.has("follow"):
			part["follow"] = [_ints(f.follow[0]), _floats(f.follow[1])]
		if f.has("weld"):
			part["weld"] = _ints(f.weld)
		data.parts[f.name] = part
	_save(data, "martial_face.res")
	print("martial: %d triangles dressed (without head and cloak), cloak %d" % [total, cape.surface_get_array_index_len(0) / 3])
	quit()


func _save(res: Resource, file: String) -> void:
	var err := ResourceSaver.save(res, DIR + file, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("%s: %d" % [file, err])


## Copies the painted textures in, with their import settings. True when Godot has to import them first.
func _textures(from: String) -> bool:
	var wait := false
	for f in DirAccess.get_files_at(from):
		if not f.ends_with(".png"):
			continue
		var fresh := FileAccess.get_file_as_bytes(from + f)
		if FileAccess.get_file_as_bytes(DIR + f) != fresh:
			var out := FileAccess.open(DIR + f, FileAccess.WRITE)
			out.store_buffer(fresh)
			out.close()
			wait = true
		var cfg := ConfigFile.new()
		cfg.load(DIR + f + ".import")
		var want := {"compress/mode": 2, "mipmaps/generate": true, "detect_3d/compress_to": 0, "compress/high_quality": f.contains("hair") or f.contains("strands") or f.contains("brow") or f.contains("beard") or f.contains("locks") or f.contains("lashes") or f.contains("_eye") or f.contains("skin_albedo") or f.contains("head_albedo"), "process/fix_alpha_border": not (f.contains("marks") or f.contains("dye") or f.contains("head_albedo")), "compress/normal_map": 1 if f.ends_with("normal.png") or f.ends_with("_n.png") or f.ends_with("pores.png") else 2}
		var changed := false
		for k: String in want:
			if not cfg.has_section_key("params", k) or cfg.get_value("params", k) != want[k]:
				cfg.set_value("params", k, want[k])
				changed = true
		if changed:
			cfg.set_value("remap", "importer", "texture")
			cfg.set_value("remap", "type", "CompressedTexture2D")
			cfg.set_value("deps", "source_file", DIR + f)
			cfg.save(DIR + f + ".import")
			wait = true
	return wait


func _material(s: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "martial_" + s
	m.albedo_texture = load(DIR + "martial_%s_albedo.png" % s)
	m.normal_enabled = true
	m.normal_texture = load(DIR + "martial_%s_normal.png" % s)
	var orm: Texture2D = load(DIR + "martial_%s_orm.png" % s)
	m.ao_enabled = true
	m.ao_texture = orm
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.ao_light_affect = 0.15
	m.roughness_texture = orm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0 if s == "gear" else 0.0
	if s == "gear":
		m.metallic_texture = orm
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.metallic_specular = {"skin": 0.32, "cloth": 0.12, "gear": 0.34}[s]
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if s == "cloth" else BaseMaterial3D.CULL_BACK
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ResourceSaver.save(m, DIR + "martial_%s.tres" % s)
	m.take_over_path(DIR + "martial_%s.tres" % s)
	return m


func _skin() -> Skin:
	var rig: Node = (load(RIG_SCENE) as PackedScene).instantiate()
	var sk: Skeleton3D = rig.find_children("*", "Skeleton3D", true, false)[0]
	var skin := Skin.new()
	for i in sk.get_bone_count():
		skin.add_bind(i, sk.get_bone_global_rest(i).affine_inverse())
		skin.set_bind_name(i, sk.get_bone_name(i))
	rig.free()
	return skin


func _floats(r: Array) -> PackedFloat32Array:
	return _bin.slice(int(r[0]), int(r[0]) + int(r[1]) * 4).to_float32_array()


func _ints(r: Array) -> PackedInt32Array:
	return _bin.slice(int(r[0]), int(r[0]) + int(r[1]) * 4).to_int32_array()


func _vecs(r: Array) -> PackedVector3Array:
	var f := _floats(r)
	var out := PackedVector3Array()
	out.resize(f.size() / 3)
	for i in out.size():
		out[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return out


func _arrays(p: Dictionary, tangents: bool) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _vecs(p.v)
	a[Mesh.ARRAY_NORMAL] = _vecs(p.n)
	var uv := _floats(p.uv)
	var uvs := PackedVector2Array()
	uvs.resize(uv.size() / 2)
	for i in uvs.size():
		uvs[i] = Vector2(uv[i * 2], uv[i * 2 + 1])
	a[Mesh.ARRAY_TEX_UV] = uvs
	if p.has("c"):
		var c := _floats(p.c)
		var cs := PackedColorArray()
		cs.resize(c.size() / 4)
		for i in cs.size():
			cs[i] = Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
		a[Mesh.ARRAY_COLOR] = cs
	a[Mesh.ARRAY_BONES] = _ints(p.b)
	a[Mesh.ARRAY_WEIGHTS] = _floats(p.w)
	a[Mesh.ARRAY_INDEX] = _ints(p.t)
	if not tangents:
		return a
	var st := SurfaceTool.new()
	st.create_from_arrays(a)
	st.generate_tangents()
	var b := st.commit_to_arrays()
	if (b[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() == (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		a[Mesh.ARRAY_TANGENT] = b[Mesh.ARRAY_TANGENT]
	else:
		push_error("tangents changed the vertex count")
	return a
