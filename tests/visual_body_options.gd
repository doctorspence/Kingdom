extends Node
## Pictures of the shirtless body mock-ups (assets/characters/hero/hero_body_options.gd) next to the
## current hero. Not pass/fail. Run windowed:
##   Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_body_options
## Pictures go to user://shots/body_*.png

const RIG := "res://assets/characters/mannequin/UAL1_Standard.glb"
const Mesh_ := preload("res://assets/characters/bandit/bandit_mesh.gd")
const Paint := preload("res://assets/characters/bandit/bandit_paint.gd")
const Parts := preload("res://assets/characters/hero/hero_parts.gd")
const Options := preload("res://assets/characters/hero/hero_body_options.gd")

var world: Node3D
var cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _make(opt: String, x: float) -> Node3D:
	var rig: Node3D = (load(RIG) as PackedScene).instantiate()
	rig.position = Vector3(x, 0, 0)
	world.add_child(rig)
	var sk: Skeleton3D = rig.find_children("*", "Skeleton3D", true, false)[0]
	if opt == "mannequin":
		for mi in sk.get_children():
			if mi is MeshInstance3D:
				print("mannequin mesh ", mi.name, " tris ", (mi.mesh as ArrayMesh).surface_get_array_len(0) / 3, " aabb ", mi.mesh.get_aabb())
		return rig
	for mi in sk.get_children():
		if mi is MeshInstance3D:
			mi.queue_free()
	var bones := {}
	var skin := Skin.new()
	for i in sk.get_bone_count():
		bones[sk.get_bone_name(i)] = i
		skin.add_bind(i, sk.get_bone_global_rest(i).affine_inverse())
		skin.set_bind_name(i, sk.get_bone_name(i))
	var m = Mesh_.new()
	if opt == "current":
		Parts.build(m)
	else:
		Options.build(m, Options.OPTIONS[opt])
	m.pack(1024)
	var img: Image = Paint.bake(m, 1024, false, Parts.COLORS, true)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.96
	mat.metallic_specular = 0.08
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.scale_bone("Head", Parts.Body.HEAD_PIVOT, Parts.Body.HEAD_SCALE)
	var meshes: Dictionary = m.meshes(1024, mat, bones)
	for g in meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[g]
		mi.skin = skin
		sk.add_child(mi)
	print(opt, " triangles ", m.triangle_count())
	# arms down to a relaxed stance (the rig has no animations of its own)
	for side in ["l", "r"]:
		var b := sk.find_bone("upperarm_" + side)
		if b >= 0:
			var ang := deg_to_rad(62.0) * (-1.0 if side == "l" else 1.0)
			sk.set_bone_pose_rotation(b, Quaternion(Vector3.FORWARD, ang) * sk.get_bone_rest(b).basis.get_rotation_quaternion())
	return rig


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
	var names: Array = OS.get_cmdline_user_args().slice(1) if OS.get_cmdline_user_args().size() > 1 else ["current"] + Options.OPTIONS.keys()
	var xs := {}
	for i in names.size():
		xs[names[i]] = (i - (names.size() - 1) * 0.5) * 1.1
		await _make(names[i], xs[names[i]])
	await _frames(8)
	var views := {
		"front": [Vector3(0, 1.15, 5.2), Vector3(0, 0.95, 0)],
		"back": [Vector3(0, 1.15, -5.2), Vector3(0, 0.95, 0)],
		"side": [Vector3(5.2, 1.15, 0), Vector3(0, 0.95, 0)],
	}
	for v in views:
		cam.look_at_from_position(views[v][0], views[v][1])
		await _frames(3)
		get_viewport().get_texture().get_image().save_png("user://shots/body_%s.png" % v)
	# one close-up of the upper body per option
	cam.fov = 20
	for n in names:
		var x: float = xs[n]
		cam.look_at_from_position(Vector3(x + 0.35, 1.5, 1.7), Vector3(x, 1.42, 0))
		await _frames(3)
		get_viewport().get_texture().get_image().save_png("user://shots/body_close_%s.png" % n)
	print("saved")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
