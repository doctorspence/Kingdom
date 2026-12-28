extends SceneTree
## Builds the knight's plate (owner 2026-12-28: "12th century medieval armor like this") from what tools/martial/plate/paint.py
## writes: assets/equipment/Armor/KnightPlate/knight_{breastplate,spaudlers,great_helm,leg_plates}.scn, textures and materials.
## The same tool builds the 12th century mail set into Armor/NormanMail.
##   Godot_console --headless --path . --script res://tools/build_knight_plate.gd -- <folder with set.json and ktex/> <knight|mail>
## The first time (new textures) it asks for an import between two runs, like tools/build_martial.gd.

const DIRS := {"knight": "res://assets/equipment/Armor/KnightPlate/", "mail": "res://assets/equipment/Armor/NormanMail/"}
const SHEETS := {"knight": "knightplate", "mail": "normanmail"}
const RIG_SCENE := "res://assets/characters/mannequin/UAL1_Standard.glb"
const PIECES := {
	"knight": {"chest": "knight_breastplate", "shoulders": "knight_spaudlers", "helm": "knight_great_helm", "legs": "knight_leg_plates"},
	"mail": {"chest": "norman_hauberk", "helm": "norman_helm", "legs": "norman_hose"},
}

var _dir := ""
var _bin: PackedByteArray


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	var kind: String = OS.get_cmdline_user_args()[1]
	var names: Dictionary = PIECES[kind]
	_dir = DIRS[kind]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	if _textures(from + "/ktex/"):
		print("NEXT: run Godot with --import, then run this tool again.")
		quit()
		return
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/set.json"))
	_bin = FileAccess.get_file_as_bytes(from + "/set.bin")
	var mats := {SHEETS[kind]: _material(SHEETS[kind])}
	mats["knightmail"] = _material("knightmail") if kind == "knight" else load(DIRS.knight + "knightmail.tres")   # one mail for all
	var skin := _skin()
	for item: String in names:
		var im := ImporterMesh.new()
		var total := 0
		for s: String in info.items[item]:
			var a := _arrays(info.items[item][s])
			total += a[Mesh.ARRAY_INDEX].size() / 3
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mats[s], s)
		im.generate_lods(25.0, 60.0, [])
		var root := Node3D.new()
		root.name = String(names[item]).to_pascal_case()
		var mi := MeshInstance3D.new()
		mi.name = "Mesh"
		mi.mesh = im.get_mesh()
		mi.skin = skin
		root.add_child(mi)
		mi.owner = root
		var ps := PackedScene.new()
		ps.pack(root)
		var err := ResourceSaver.save(ps, _dir + names[item] + ".scn", ResourceSaver.FLAG_COMPRESS)
		print("%s: %d triangles%s" % [names[item], total, "" if err == OK else " NOT SAVED %d" % err])
		root.free()
	quit()


func _textures(from: String) -> bool:
	var wait := false
	for f in DirAccess.get_files_at(from):
		if not f.ends_with(".png"):
			continue
		var fresh := FileAccess.get_file_as_bytes(from + f)
		if FileAccess.get_file_as_bytes(_dir + f) != fresh:
			var out := FileAccess.open(_dir + f, FileAccess.WRITE)
			out.store_buffer(fresh)
			out.close()
			wait = true
		var cfg := ConfigFile.new()
		cfg.load(_dir + f + ".import")
		var want := {"compress/mode": 2, "mipmaps/generate": true, "detect_3d/compress_to": 0, "compress/normal_map": 1 if f.ends_with("normal.png") else 2}
		var changed := false
		for k: String in want:
			if not cfg.has_section_key("params", k) or cfg.get_value("params", k) != want[k]:
				cfg.set_value("params", k, want[k])
				changed = true
		if changed:
			cfg.set_value("remap", "importer", "texture")
			cfg.set_value("remap", "type", "CompressedTexture2D")
			cfg.set_value("deps", "source_file", _dir + f)
			cfg.save(_dir + f + ".import")
			wait = true
	return wait


## Every plate is a single sheet with a rolled rim, so both sides are drawn.
func _material(tex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = tex
	m.vertex_color_use_as_albedo = tex == "knightmail"   # the mail tiles, so its shadows are in its points
	m.albedo_texture = load(_dir + tex + "_albedo.png")
	m.normal_enabled = true
	m.normal_texture = load(_dir + tex + "_normal.png")
	var orm: Texture2D = load(_dir + tex + "_orm.png")
	m.ao_enabled = true
	m.ao_texture = orm
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.ao_light_affect = 0.25
	m.roughness_texture = orm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = orm
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.metallic_specular = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var path := _dir + m.resource_name + ".tres"
	ResourceSaver.save(m, path)
	m.take_over_path(path)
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


func _arrays(p: Dictionary) -> Array:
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
		var col := PackedColorArray()
		for x in _floats(p.c):
			col.append(Color(x, x, x))
		a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_BONES] = _ints(p.b)
	a[Mesh.ARRAY_WEIGHTS] = _floats(p.w)
	a[Mesh.ARRAY_INDEX] = _ints(p.t)
	var st := SurfaceTool.new()
	st.create_from_arrays(a)
	st.generate_tangents()
	return st.commit_to_arrays()
