extends SceneTree
## godot --headless --script res://tools/sunseam/build.gd -- <working folder>

const DIR := "res://assets/equipment/Armor/Sunseam/"
const RIG_SCENE := "res://assets/characters/mannequin/UAL1_Standard.glb"
var _bin: PackedByteArray

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var src := OS.get_cmdline_user_args()[0] + "/"
	var mat := ShaderMaterial.new()
	mat.shader = load(DIR + "sunseam.gdshader")
	for sheet in ["loom", "findings"]:
		for channel in ["albedo", "orm", "normal"]:
			var key: String = sheet + "_" + channel
			var tex := load(DIR + key + ".png")
			if tex == null:
				quit(1)
				return
			mat.set_shader_parameter(key, tex)
	var dest := DIR + "sunseam.tres"
	if ResourceSaver.save(mat, dest) != OK:
		quit(1)
		return
	mat.take_over_path(dest)
	var skin := _skin()
	for part: String in ["top", "bottom", "hat"]:
		var groups: Array = JSON.parse_string(FileAccess.get_file_as_string(src + part + ".json"))
		_bin = FileAccess.get_file_as_bytes(src + part + ".bin")
		var piece := Node3D.new()
		piece.name = "Sunseam" + part.capitalize()
		piece.set_meta("sunseam", part)
		for g: Dictionary in groups:
			var im := ImporterMesh.new()
			var arrays := _surface(g)
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mat, part)
			im.generate_lods(25., 60., [])
			var mi := MeshInstance3D.new()
			mi.name = "Detail%d_%d" % [g.low, g.high]
			mi.set_meta("first",int(g.low))
			mi.set_meta("last",int(g.high))
			mi.mesh = im.get_mesh()
			mi.skin = skin
			piece.add_child(mi)
			mi.owner = piece
			print(part, " ", mi.name, " tris ", arrays[Mesh.ARRAY_INDEX].size()/3, " LODs ", im.get_surface_lod_count(0))
		var ps := PackedScene.new()
		ps.pack(piece)
		if ResourceSaver.save(ps, DIR + "sunseam_" + part + ".scn", ResourceSaver.FLAG_COMPRESS) != OK:
			quit(1)
			return
		piece.free()
	quit()

func _surface(p: Dictionary) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _vecs(p.v)
	a[Mesh.ARRAY_NORMAL] = _vecs(p.n)
	a[Mesh.ARRAY_TEX_UV] = _uv(p.uv)
	a[Mesh.ARRAY_TEX_UV2] = _uv(p.uv2)
	var rgba := _floats(p.c)
	var colors := PackedColorArray()
	for i in range(0,rgba.size(),4):
		colors.append(Color(rgba[i],rgba[i+1],rgba[i+2],rgba[i+3]))
	a[Mesh.ARRAY_COLOR] = colors
	a[Mesh.ARRAY_BONES] = _ints(p.b)
	a[Mesh.ARRAY_WEIGHTS] = _floats(p.w)
	a[Mesh.ARRAY_INDEX] = _ints(p.t)
	var st := SurfaceTool.new()
	st.create_from_arrays(a)
	st.generate_tangents()
	return st.commit_to_arrays()

func _uv(r: Array) -> PackedVector2Array:
	var data := _floats(r)
	var out := PackedVector2Array()
	for i in range(0,data.size(),2):
		out.append(Vector2(data[i],data[i+1]))
	return out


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
