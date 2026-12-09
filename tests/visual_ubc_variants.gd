extends Node
## Preview only: four versions of the toned-down base male with different haircuts, facial hair, face
## shapes and colouring (uses the helper functions of visual_ubc_normal.gd). Env var UBC_DIR as there.
## Pictures go to user://shots/ubcv_*.png

const T := preload("res://tests/visual_ubc_normal.gd")

## Face shape: scales the head about its middle. jaw = width of the lower face, h = height.
const VARIANTS := [
	{"name": "1 Clean-shaven, parted", "hair": "Hair_SimpleParted", "beard": false, "color": Color(0.20, 0.125, 0.07),
		"w": 1.0, "d": 1.0, "h": 1.0, "jaw": 1.0, "tint": Color(1, 1, 1)},
	{"name": "2 Buzzed, full beard", "hair": "Hair_Buzzed", "beard": true, "color": Color(0.10, 0.07, 0.05),
		"w": 1.04, "d": 1.0, "h": 0.98, "jaw": 1.12, "tint": Color(0.96, 0.92, 0.9)},
	{"name": "3 Long hair, beard", "hair": "Hair_Long+Hair_Buzzed", "beard": true, "color": Color(0.36, 0.22, 0.11),
		"w": 0.96, "d": 1.02, "h": 1.05, "jaw": 0.94, "tint": Color(1.0, 0.97, 0.95)},
	{"name": "4 Grey, weathered", "hair": "Hair_SimpleParted", "beard": true, "color": Color(0.46, 0.43, 0.38),
		"w": 1.02, "d": 0.98, "h": 1.0, "jaw": 1.05, "tint": Color(0.88, 0.80, 0.75)},
]

var world: Node3D
var cam: Camera3D
var helper


func _ready() -> void:
	_run.call_deferred()


## The same reshaping for the head, hair and beard, so they stay together.
func _shape(p: Vector3, v: Dictionary) -> Vector3:
	var pivot := Vector3(0.0, 1.60, -0.01)
	var q := p - pivot
	var low := smoothstep(1.64, 1.74, p.y)          # 0 at the jaw, 1 at the brow and up
	q.x *= float(v.w) * lerpf(float(v.jaw), 1.0, low)
	q.z *= float(v.d)
	q.y *= float(v.h)
	return pivot + q


func _reshape_mesh(mesh: ArrayMesh, v: Dictionary, only_head: Array) -> ArrayMesh:
	var arr: Array = mesh.surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var B: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var W: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := B.size() / V.size()
	for i in V.size():
		if not only_head.is_empty():
			var hw := 0.0
			for k in per:
				if B[i * per + k] == only_head[0]:
					hw += W[i * per + k]
			if hw < 0.5:
				continue
		V[i] = _shape(V[i], v)
	arr[Mesh.ARRAY_VERTEX] = V
	for ci in range(Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM3 + 1):
		arr[ci] = null
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.surface_set_material(0, mesh.surface_get_material(0))
	return out


func _run() -> void:
	helper = T.new()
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
	for i in VARIANTS.size():
		var v: Dictionary = VARIANTS[i]
		var x := (i - (VARIANTS.size() - 1) * 0.5) * 0.9
		var root: Node3D = helper._load(base + "/Base Characters/Godot - UE/Superhero_Male_FullBody.gltf")
		root.position = Vector3(x, 0, 0)
		world.add_child(root)
		helper._tone_down(root)
		helper._pose(root)
		var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
		var head_bone := sk.find_bone("Head")
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			if mi.name == "SuperHero_Male":
				mi.mesh = _reshape_mesh(mi.mesh, v, [head_bone])
				var mat = mi.mesh.surface_get_material(0)
				if mat is BaseMaterial3D:
					mat.albedo_color = v.tint
			elif mi.name == "Eyebrows":
				mi.mesh = _reshape_mesh(mi.mesh, v, [])
				mi.set_surface_override_material(0, helper._mat((v.color as Color).darkened(0.25), 0.9))
			elif mi.name == "Eyes":
				mi.mesh = _reshape_mesh(mi.mesh, v, [])
		var pieces: Array = String(v.hair).split("+")
		if v.beard:
			pieces.append("Hair_Beard")
		for h in pieces:
			var hd: Node3D = helper._load(base + "/Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)/%s.gltf" % h)
			world.add_child(hd)
			for mi in hd.find_children("*", "MeshInstance3D", true, false):
				var c := MeshInstance3D.new()
				c.mesh = _reshape_mesh(mi.mesh, v, [])
				c.skin = mi.skin
				sk.add_child(c)
				for s in c.mesh.get_surface_count():
					c.set_surface_override_material(s, helper._mat(v.color, 0.85))
			hd.queue_free()

	for i in 6:
		await get_tree().process_frame
	var views := {
		"front": [Vector3(0.0, 1.1, 5.4), Vector3(0, 0.95, 0), 30.0],
		"upper": [Vector3(0.0, 1.45, 3.4), Vector3(0, 1.45, 0), 26.0],
		"heads": [Vector3(0.0, 1.70, 2.4), Vector3(0, 1.68, 0), 22.0],
		"side": [Vector3(4.0, 1.7, 0.0), Vector3(0, 1.65, 0), 14.0],
	}
	for k in views:
		cam.fov = views[k][2]
		cam.look_at_from_position(views[k][0], views[k][1])
		for i in 3:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("user://shots/ubcv_%s.png" % k)
	get_tree().quit()
