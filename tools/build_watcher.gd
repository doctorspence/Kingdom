extends "res://tools/build_class_look.gd"
## Packs the Watcher (assets/characters/hunter/): new clothes and kit from tools/watcher/garments.py over pieces the player's
## classes already wear.
##   Godot_console --headless --path . --script res://tools/build_watcher.gd -- <folder with watcher.json>

const TO := "res://assets/characters/hunter/"
const VANGUARD := OUT + "hero_vanguard_hd.scn"
const MARTIAL := DIR + "hero_martial.scn"
## Where the coat is torn off, and how much mud climbs the legs (metres above the ground).
const COAT_HEM := 0.47

const STUFF := {
	"wool_hood": {"weave": "wool", "color": Color("424034"), "worn": Color("7a7462"), "stains": 0.26, "tatter": 0.075, "seed": 1.0},
	"cape": {"weave": "wool", "color": Color("403e33"), "worn": Color("726d5c"), "stains": 0.30, "tatter": 0.26, "hem_span": 0.4, "seed": 2.0, "depth": -0.05, "outer_side_only": true},
	"coat": {"weave": "leather", "color": Color("3b2a1e"), "worn": Color("76583d"), "stains": 0.22, "weave_size": 0.24, "rough": 0.62, "shine": 0.34, "fuzz": 0.0, "bump": 0.8, "tatter": 0.05, "seed": 3.0},
	"linen_wrap": {"weave": "linen", "color": Color("4d463b"), "worn": Color("8b8069"), "stains": 0.30, "weave_size": 0.10, "fuzz": 0.06, "bump": 0.4},
	"leather": {"weave": "leather", "color": Color("2c1f17"), "worn": Color("7a5a3f"), "stains": 0.10, "weave_size": 0.16, "rough": 0.55, "shine": 0.38, "fuzz": 0.0, "bump": 0.7},
	"gloves": {"weave": "leather", "color": Color("241a14"), "worn": Color("5b4330"), "stains": 0.14, "weave_size": 0.12, "rough": 0.58, "shine": 0.34, "fuzz": 0.0, "bump": 0.55},
	"sleeve_wool": {"weave": "wool", "color": Color("332f28"), "worn": Color("6a6353"), "stains": 0.24, "weave_size": 0.12, "fuzz": 0.1, "bump": 0.6},
	"cloth_token": {"weave": "linen", "color": Color("5b1d18"), "worn": Color("8d4a3c"), "stains": 0.45, "weave_size": 0.08, "fuzz": 0.05, "tatter": 0.05, "seed": 5.0},
	"horn": {"weave": "leather", "color": Color("6b5338"), "worn": Color("a08a66"), "stains": 0.25, "weave_size": 0.30, "rough": 0.5, "shine": 0.4, "fuzz": 0.0, "bump": 0.15},
	"feather": {"weave": "linen", "color": Color("5d574b"), "worn": Color("8b8475"), "stains": 0.3, "weave_size": 0.05, "fuzz": 0.1},
}


func _run() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	_bind = _skin()
	_info = JSON.parse_string(FileAccess.get_file_as_string(from + "/watcher.json"))
	_bin = FileAccess.get_file_as_bytes(from + "/watcher.bin")
	var mats := {}
	for k: String in STUFF:
		mats[k] = _stuff(k)
	mats["steel"] = _metal("old_steel", Color(0.85, 0.83, 0.79), 0.62)
	mats["pewter"] = _metal("old_pewter", Color(1.0, 0.95, 0.86), 0.6)
	var root := Node3D.new()
	root.name = "Watcher"
	var body: Node = (load(MARTIAL) as PackedScene).instantiate()
	for n: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if String(n.name).begins_with("bare_"):
			_piece(root, n.name, n.mesh)
		elif String(n.name) in ["boots", "leg_wraps"]:
			_piece(root, n.name, _muddy(n.mesh))
		elif String(n.name) in ["trousers", "trousers_top"]:   # under the coat: drawn behind it, so a bent leg can't show through
			var under: ArrayMesh = n.mesh.duplicate()
			for i in under.get_surface_count():
				under.surface_set_material(i, load(OUT + "under_robe.tres"))
			_piece(root, n.name, under)
	body.free()
	var knight: Node = (load(VANGUARD) as PackedScene).instantiate()
	_piece(root, "mail", _darker((knight.get_node("mail") as MeshInstance3D).mesh))
	_piece(root, "coat", _leathered([knight.get_node("coat"), knight.get_node("skirt")], mats["coat"]))
	knight.free()
	_draped(root, "hood", "wool_hood", mats["wool_hood"])
	_draped(root, "face_wrap", "linen_wrap", mats["linen_wrap"])
	_draped(root, "gloves", "gloves", mats["gloves"])
	_draped(root, "sleeves", "sleeve_wool", mats["sleeve_wool"])
	for s in ["leather", "steel", "pewter", "cloth_token", "horn", "feather"]:
		_draped(root, "kit_of_" + s, s, mats[s])
	var total := 0
	for n: MeshInstance3D in root.get_children():
		if String(n.name).begins_with("bare_"):
			continue
		var t := 0
		for i in n.mesh.get_surface_count():
			t += (n.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
		total += t
		print("  %s %d" % [n.name, t])
	root.set_meta("triangles", total)
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, TO + "watcher.scn", ResourceSaver.FLAG_COMPRESS)
	root.free()
	# the cloak: its skin is the grid of cloth points (cape_sim.gd)
	var c: Dictionary = _info.cape
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, _arrays(c, true), [], {}, mats["cape"], "cape")
	im.generate_lods(25.0, 60.0, [])
	var cape := im.get_mesh()
	var points := PackedVector3Array()
	for q: Array in c.points:
		points.append(Vector3(q[0], q[1], q[2]))
	var names := []
	for b: Array in c.bones:
		names.append(b.map(func(i): return _info.bones[int(i)]))
	# longer than the player's: the calves push its lowest rows too; and it still stirs far away, where he stands and watches
	var solids := []
	for s: Array in preload("res://game/characters/cape_sim.gd").SOLIDS:
		var mine := s.duplicate()
		if String(s[0]).begins_with("thigh"):
			mine[7] = 8
		elif String(s[0]).begins_with("calf"):
			mine[7] = 10
		solids.append(mine)
	cape.set_meta("cape", {"cols": int(c.cols), "rows": int(c.rows), "points": points, "aim": points.duplicate(), "bones": names, "weights": c.weights,
			"solids": solids, "far": 130.0, "breeze": 1.1})
	err += ResourceSaver.save(cape, TO + "watcher_cape.res", ResourceSaver.FLAG_COMPRESS)
	print("watcher: %d triangles dressed (without head and cloak), cloak %d%s" % [total, cape.surface_get_array_index_len(0) / 3, "" if err == OK else " NOT SAVED"])
	quit()


func _stuff(k: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = "watcher_" + k
	m.shader = load(TO + "ragged_cloth.gdshader")
	var leather: bool = STUFF[k].weave == "leather"
	m.set_shader_parameter("tex_weave", load(TO + "leather_grain.png" if leather else OUT + STUFF[k].weave + "_weave.png"))
	m.set_shader_parameter("tex_weave_normal", load(TO + "leather_grain_normal.png" if leather else OUT + STUFF[k].weave + "_weave_normal.png"))
	m.set_shader_parameter("tex_stains", load(OUT + "cloth_stains.png"))
	for p: String in STUFF[k]:
		if p != "weave":
			m.set_shader_parameter(p, STUFF[k][p])
	ResourceSaver.save(m, TO + "watcher_%s.tres" % k)
	m.take_over_path(TO + "watcher_%s.tres" % k)
	return m


func _metal(called: String, tint: Color, rough: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = (load(OUT + "collar_steel.tres") as StandardMaterial3D).duplicate()
	m.resource_name = called
	m.albedo_color = tint
	m.roughness = rough / 0.5
	m.uv1_scale = Vector3(6, 6, 6)
	ResourceSaver.save(m, TO + called + ".tres")
	m.take_over_path(TO + called + ".tres")
	return m


## Clothes the player has too, darker, with mud climbing up from the ground.
func _muddy(mesh: Mesh) -> Mesh:
	var im := ImporterMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c := PackedColorArray()
		c.resize(v.size())
		for i in v.size():
			var p := v[i]
			var patchy := 0.5 + 0.5 * sin(p.x * 41.0 + p.y * 23.0 + 1.0) * sin(p.z * 37.0 - p.y * 31.0 + 2.0)
			var mud := clampf(smoothstep(0.52, 0.10, p.y + 0.12 * patchy) + 0.1 * patchy, 0.0, 1.0)
			c[i] = Color(0.46, 0.44, 0.42).lerp(Color(0.24, 0.19, 0.145), mud)
		a[Mesh.ARRAY_COLOR] = c
		var own: Material = mesh.surface_get_material(s)
		var m: StandardMaterial3D = own.duplicate()
		m.resource_name = "watcher_" + own.resource_name
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = false
		ResourceSaver.save(m, TO + m.resource_name + ".tres")
		m.take_over_path(TO + m.resource_name + ".tres")
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m, (mesh as ArrayMesh).surface_get_name(s))
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()


func _darker(mesh: Mesh) -> Mesh:
	var out: ArrayMesh = mesh.duplicate()
	for s in out.get_surface_count():
		var m: BaseMaterial3D = out.surface_get_material(s).duplicate()
		m.resource_name = "watcher_" + m.resource_name
		m.albedo_color = Color(0.80, 0.78, 0.74)
		ResourceSaver.save(m, TO + m.resource_name + ".tres")
		m.take_over_path(TO + m.resource_name + ".tres")
		out.surface_set_material(s, m)
	return out


## The Vanguard's surcoat as a leather coat, torn off at the knee.
func _leathered(from: Array, mat: Material) -> Mesh:
	var im := ImporterMesh.new()
	for n: MeshInstance3D in from:
		var a := n.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for i in v.size():
			c[i].a = clampf((v[i].y - COAT_HEM) / 0.2, 0.0, 1.0)
			c[i].g = clampf(smoothstep(0.85, 0.45, v[i].y) * 0.8 + 0.1, 0.0, 1.0)
		a[Mesh.ARRAY_COLOR] = c
		var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for i in range(0, t.size(), 3):
			if maxf(v[t[i]].y, maxf(v[t[i + 1]].y, v[t[i + 2]].y)) > COAT_HEM:
				keep.append_array([t[i], t[i + 1], t[i + 2]])
		a[Mesh.ARRAY_INDEX] = keep
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mat, n.name)
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()
