extends Node
## Looks at a downloaded base body (path in the UBC_PATH environment variable, a .gltf) next to the
## game's UAL1 rig: lists meshes and compares bone names, then takes pictures.
## Pictures go to user://shots/ubc_*.png

const RIG := "res://assets/characters/mannequin/UAL1_Standard.glb"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var world := Node3D.new()
	get_tree().root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = load("res://levels/common/overcast_env.tres")
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.3
	world.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, 200, 0)
	fill.light_energy = 0.6
	world.add_child(fill)
	var cam := Camera3D.new()
	cam.fov = 30
	world.add_child(cam)
	cam.current = true

	var rig: Node3D = (load(RIG) as PackedScene).instantiate()
	var sk0: Skeleton3D = rig.find_children("*", "Skeleton3D", true, false)[0]
	var ref := {}
	for i in sk0.get_bone_count():
		ref[sk0.get_bone_name(i)] = sk0.get_bone_global_rest(i).origin
	rig.free()

	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var err := doc.append_from_file(OS.get_environment("UBC_PATH"), st)
	print("load err ", err)
	var body: Node3D = doc.generate_scene(st)
	world.add_child(body)
	var sk: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	print("bones ", sk.get_bone_count(), " (UAL1 ", ref.size(), ")")
	var missing: Array = []
	var far: Array = []
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if not ref.has(n):
			missing.append(n)
		else:
			var d: float = (sk.get_bone_global_rest(i).origin - ref[n]).length()
			if d > 0.03:
				far.append("%s %.3f" % [n, d])
	print("not in UAL1: ", missing)
	print("rest position differs >3cm: ", far)
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		print("mesh ", mi.name, " tris ", (mesh.surface_get_array_len(0) / 3) if mesh.get_surface_count() > 0 else 0, " surfaces ", mesh.get_surface_count(), " aabb ", mesh.get_aabb())
	await get_tree().process_frame
	await get_tree().process_frame
	var views := {"front": Vector3(0, 1.1, 4.5), "side": Vector3(4.5, 1.1, 0), "back": Vector3(0, 1.1, -4.5)}
	for v in views:
		cam.look_at_from_position(views[v], Vector3(0, 0.95, 0))
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("user://shots/ubc_%s.png" % v)
	cam.fov = 18
	cam.look_at_from_position(Vector3(0.5, 1.5, 2.2), Vector3(0, 1.42, 0))
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://shots/ubc_shoulders.png")
	get_tree().quit()
