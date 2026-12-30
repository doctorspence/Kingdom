extends SceneTree
const DIR := "res://assets/equipment/Weapons/Hedge/"

func _initialize() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load(DIR+"hedge.gdshader")
	mat.set_shader_parameter("grain",load(DIR+"grain.png"))
	for key in ["wickstaff","blackthorn_rod"]:
		var bytes := FileAccess.get_file_as_bytes(OS.get_cmdline_user_args()[0]+"/"+key+".bin")
		var count := bytes.decode_u32(bytes.size()-4)
		var data := bytes.to_float32_array()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0,count*12,12):
			st.set_normal(Vector3(data[i+3],data[i+4],data[i+5]))
			st.set_color(Color(data[i+6],data[i+7],data[i+8],data[i+9]))
			st.set_uv(Vector2(data[i+10],data[i+11]))
			st.add_vertex(Vector3(data[i],data[i+1],data[i+2]))
		var idx := bytes.slice(count*48,bytes.size()-4).to_int32_array()
		for i in idx:
			st.add_index(i)
		st.generate_tangents()
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES,st.commit_to_arrays(),[],{},mat,key)
		im.generate_lods(25.,60.,[])
		print(key," tris ",idx.size()/3," LODs ",im.get_surface_lod_count(0))
		var root := Node3D.new()
		root.name = key
		var mi := MeshInstance3D.new()
		mi.mesh = im.get_mesh()
		mi.name = "Carving"
		root.add_child(mi)
		mi.owner = root
		var tip := Marker3D.new()
		tip.name = "Tip"
		tip.position.y = 1.265 if key=="wickstaff" else .5
		root.add_child(tip)
		tip.owner = root
		if key=="wickstaff":
			var light := OmniLight3D.new()
			light.name = "Light"
			light.position = Vector3(-.137,1.037,0)
			light.light_color = Color("bcd2e2")
			light.light_energy = .17
			light.omni_range = 5.
			root.add_child(light)
			light.owner = root
		var scene := PackedScene.new()
		if scene.pack(root)!=OK or ResourceSaver.save(scene,DIR+key+".scn",ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
		root.free()
	quit()
