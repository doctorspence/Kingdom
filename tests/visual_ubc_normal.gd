extends Node
## Preview only: the downloaded Quaternius male (UBC_DIR env var = its "Base Characters/Godot - UE" folder's
## parent "Universal Base Characters[Standard]" folder) toned down to an ordinary build, with trousers
## and boots made from the body's own shape. Left: as downloaded. Right: toned down.
## Pictures go to user://shots/ubcn_*.png

var world: Node3D
var cam: Camera3D

const SMOOTH := 7          # relaxing passes (smooths muscle bulges)
const SMOOTH_K := 0.6
const INSET := 0.002       # m, thins the whole body
const TROUSER_OUT := 0.022
const BOOT_OUT := 0.019
const NORMAL_SCALE := 0.3     # how strongly the painted muscle shading shows
const WAIST_Y := 1.075
const BOOT_TOP := 0.40
const ANKLE_Y := 0.0


func _ready() -> void:
	_run.call_deferred()


func _load(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		push_error("load failed " + path)
	return doc.generate_scene(st)


func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic_specular = 0.1
	return m


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	world = Node3D.new()
	get_tree().root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = load("res://levels/common/overcast_env.tres")
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	world.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, 200, 0)
	fill.light_energy = 0.6
	world.add_child(fill)
	cam = Camera3D.new()
	cam.fov = 30
	world.add_child(cam)
	cam.current = true

	var base := OS.get_environment("UBC_DIR")
	var orig := _load(base + "/Base Characters/Godot - UE/Superhero_Male_FullBody.gltf")
	orig.position = Vector3(-0.9, 0, 0)
	world.add_child(orig)
	_pose(orig)

	var normal := _load(base + "/Base Characters/Godot - UE/Superhero_Male_FullBody.gltf")
	normal.position = Vector3(0.0, 0, 0)
	world.add_child(normal)
	_tone_down(normal)
	for mi in normal.find_children("Eyebrows", "MeshInstance3D", true, false):
		mi.set_surface_override_material(0, _mat(Color(0.16, 0.10, 0.06), 0.9))
	_pose(normal)

	# hair and beard from the pack, rigged to the head bone
	var nsk: Skeleton3D = normal.find_children("*", "Skeleton3D", true, false)[0]
	for h in ["Hair_SimpleParted", "Hair_Beard"]:
		var hd := _load(base + "/Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)/%s.gltf" % h)
		world.add_child(hd)
		hd.position = normal.position
		for mi in hd.find_children("*", "MeshInstance3D", true, false):
			var c := MeshInstance3D.new()
			c.mesh = mi.mesh
			c.skin = mi.skin
			nsk.add_child(c)
			for s in c.mesh.get_surface_count():
				var mm := _mat(Color(0.20, 0.125, 0.07), 0.85)
				c.set_surface_override_material(s, mm)
		hd.queue_free()

	for i in 6:
		await get_tree().process_frame
	var views := {
		"front": [Vector3(0.0, 1.1, 5.0), Vector3(-0.45, 0.95, 0), 30.0],
		"side": [Vector3(4.0, 1.1, 0.0), Vector3(0, 0.95, 0), 30.0],
		"back": [Vector3(0.0, 1.1, -4.5), Vector3(0, 0.95, 0), 30.0],
		"upper": [Vector3(0.4, 1.45, 2.2), Vector3(0.0, 1.38, 0), 24.0],
		"three_q": [Vector3(2.0, 1.3, 3.0), Vector3(0, 1.0, 0), 28.0],
	}
	for v in views:
		cam.fov = views[v][2]
		cam.look_at_from_position(views[v][0], views[v][1])
		for i in 3:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("user://shots/ubcn_%s.png" % v)
	get_tree().quit()


## Arms down to a relaxed stance.
func _pose(root: Node3D) -> void:
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	for side in ["l", "r"]:
		var b := sk.find_bone("upperarm_" + side)
		var par := sk.get_bone_parent(b)
		var ang := deg_to_rad(58.0) * (-1.0 if side == "l" else 1.0)
		var want := Basis(Vector3.BACK, ang) * sk.get_bone_global_rest(b).basis
		var local := sk.get_bone_global_rest(par).basis.inverse() * want
		sk.set_bone_pose_rotation(b, local.get_rotation_quaternion())
		var f := sk.find_bone("lowerarm_" + side)
		sk.set_bone_pose_rotation(f, Quaternion(Vector3.RIGHT, deg_to_rad(-15.0)) * sk.get_bone_rest(f).basis.get_rotation_quaternion())


func _tone_down(root: Node3D) -> void:
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	var body: MeshInstance3D
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "SuperHero_Male":
			body = mi
	var mesh: ArrayMesh = body.mesh
	var arr: Array = mesh.surface_get_arrays(0)
	var mat: Material = mesh.surface_get_material(0)
	if mat is BaseMaterial3D:
		mat.normal_scale = NORMAL_SCALE
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var B: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var W: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if I.is_empty():
		I.resize(V.size())
		for i in V.size():
			I[i] = i
	var per := B.size() / V.size()
	# which vertices are hands, fingers or head: left alone
	var keep := PackedByteArray()
	keep.resize(V.size())
	for i in V.size():
		var hw := 0.0
		for k in per:
			var bn := sk.get_bone_name(B[i * per + k])
			if bn.begins_with("hand") or bn.begins_with("thumb") or bn.begins_with("index") or bn.begins_with("middle") \
					or bn.begins_with("ring") or bn.begins_with("pinky") or bn == "Head" or bn.begins_with("foot") or bn.begins_with("ball"):
				hw += W[i * per + k]
		keep[i] = 1 if hw > 0.4 else 0
	# weld vertices by position
	var key_of := {}
	var group := PackedInt32Array()
	group.resize(V.size())
	var gpos: Array[Vector3] = []
	for i in V.size():
		var k := Vector3i(roundi(V[i].x * 2000.0), roundi(V[i].y * 2000.0), roundi(V[i].z * 2000.0))
		if not key_of.has(k):
			key_of[k] = gpos.size()
			gpos.append(V[i])
		group[i] = key_of[k]
	var nb: Array = []
	nb.resize(gpos.size())
	for g in gpos.size():
		nb[g] = {}
	for t in I.size() / 3:
		var a := group[I[t * 3]]
		var b := group[I[t * 3 + 1]]
		var c := group[I[t * 3 + 2]]
		nb[a][b] = true
		nb[a][c] = true
		nb[b][a] = true
		nb[b][c] = true
		nb[c][a] = true
		nb[c][b] = true
	var gkeep := PackedByteArray()
	gkeep.resize(gpos.size())
	for i in V.size():
		if keep[i] == 1:
			gkeep[group[i]] = 1
	for pass_ in SMOOTH:
		var np: Array[Vector3] = gpos.duplicate()
		for g in gpos.size():
			if gkeep[g] == 1 or nb[g].is_empty():
				continue
			var avg := Vector3.ZERO
			for o in nb[g]:
				avg += gpos[o]
			avg /= nb[g].size()
			np[g] = gpos[g].lerp(avg, SMOOTH_K)
		gpos = np
	# new normals from the relaxed shape
	var gn: Array[Vector3] = []
	gn.resize(gpos.size())
	gn.fill(Vector3.ZERO)
	for t in I.size() / 3:
		var a := group[I[t * 3]]
		var b := group[I[t * 3 + 1]]
		var c := group[I[t * 3 + 2]]
		var fn := (gpos[b] - gpos[a]).cross(gpos[c] - gpos[a])
		# keep the original winding convention: compare against the stored normal
		if fn.dot(N[I[t * 3]]) < 0.0:
			fn = -fn
		gn[a] += fn
		gn[b] += fn
		gn[c] += fn
	var V2 := V.duplicate()
	var N2 := N.duplicate()
	for i in V.size():
		var g := group[i]
		var n := gn[g].normalized() if gn[g].length() > 0.0 else N[i]
		var p := gpos[g]
		if keep[i] == 0:
			p -= n * INSET
		V2[i] = p
		N2[i] = n
	# the toned-down body
	var out_arr := arr.duplicate()
	out_arr[Mesh.ARRAY_VERTEX] = V2
	out_arr[Mesh.ARRAY_NORMAL] = N2
	out_arr[Mesh.ARRAY_INDEX] = I
	var bm := ArrayMesh.new()
	bm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out_arr)
	bm.surface_set_material(0, mat)
	body.mesh = bm
	# trousers and boots: copies of the body's own legs, pushed out a little
	_layer(sk, body, V2, N2, out_arr, I, "trousers", Color(0.20, 0.17, 0.15), TROUSER_OUT, BOOT_TOP - 0.03, WAIST_Y)
	_layer(sk, body, V2, N2, out_arr, I, "boots", Color(0.19, 0.125, 0.085), BOOT_OUT, -1.0, BOOT_TOP)


func _layer(sk: Skeleton3D, body: MeshInstance3D, V: PackedVector3Array, N: PackedVector3Array, arr: Array,
		I: PackedInt32Array, nm: String, col: Color, out: float, y0: float, y1: float) -> void:
	var V2 := V.duplicate()
	for i in V.size():
		V2[i] = V[i] + N[i] * out
	var sel := PackedInt32Array()
	for t in I.size() / 3:
		var cy := (V[I[t * 3]].y + V[I[t * 3 + 1]].y + V[I[t * 3 + 2]].y) / 3.0
		if cy >= y0 and cy <= y1:
			sel.append(I[t * 3])
			sel.append(I[t * 3 + 1])
			sel.append(I[t * 3 + 2])
	var a := arr.duplicate()
	a[Mesh.ARRAY_VERTEX] = V2
	a[Mesh.ARRAY_INDEX] = sel
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, _mat(col))
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = m
	mi.skin = body.skin
	sk.add_child(mi)
