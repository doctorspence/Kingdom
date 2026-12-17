extends "res://tests/visual_vanguard.gd"
## The three classes side by side: bare body, default clothes, starting gear. Not a pass/fail check.
## Run windowed: Godot_console.exe --path . --resolution 1600x900 --script res://tests/run.gd -- visual_classes_row
## Pictures: user://shots/classes_bare.png, classes_base.png, classes_gear.png


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	world = Node3D.new()
	get_tree().root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = load("res://levels/common/overcast_env.tres")
	world.add_child(env)
	for l in [[Vector3(-35, 25, 0), 1.3], [Vector3(-20, -40, 0), 0.5]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		sun.shadow_enabled = l[1] > 1.0
		world.add_child(sun)
	var f := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	f.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.39, 0.37)
	f.material_override = mat
	world.add_child(f)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.fov = 24.0
	cam.look_at_from_position(Vector3(0, 1.25, 6.6), Vector3(0, 0.97, 0))
	cam.current = true
	for kind in ["bare", "base", "gear"]:
		var geared: bool = kind == "gear"
		var row: Array = []
		for i in 3:
			var c: ClassData = Classes.ALL[i]
			var cm := CharacterModel.new()
			cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
			world.add_child(cm)
			cm.position.x = (i - 1) * 1.45
			cm.set_body(false)
			cm.set_outfit(true, false, preload("res://assets/equipment/eq_outcast.gd").look_for(c.id))
			if geared:
				for item in c.starting_items:
					if item is ItemData and SLOT.has(item.slot) and item.model_scene:
						cm.set_armor(SLOT[item.slot], item.model_scene)
				if c.weapon: cm.attach_to_hand(c.weapon.visual_scene.instantiate(), "r")
				if c.shield: cm.attach_to_hand(c.shield.visual_scene.instantiate(), "l")
			if kind == "bare":
				for piece: String in cm._outfit:
					for n in cm._outfit[piece]:
						n.visible = piece.begins_with("bare_") or piece in ["head", "hair", "scalp", "beard"]
			row.append(cm)
		for cm in row:
			await _pose(cm, &"Idle", 0.5)
		await _frames(20)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/classes_%s.png" % kind)
		for cm in row: cm.queue_free()
		await _frames(3)
	get_tree().quit()
