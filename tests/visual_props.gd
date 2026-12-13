extends SceneTree
## Screenshots of the starting-zone props (not pass/fail). Windowed.
##   Godot_console.exe --path . --resolution 1600x900 --script res://tests/visual_props.gd -- <out dir> [group...]
## Groups: lighting camp bones farm tools table nature (each lays the group's baked scenes in a row on dark ground).

const Catalog := preload("res://assets/props/catalog.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://shots"
	DirAccess.make_dir_recursive_absolute(out)
	var groups: Array = ["lighting", "camp", "bones"]
	if args.size() > 1:
		groups = args.slice(1)
	for g in groups:
		var stage := Node3D.new()
		root.add_child(stage)
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.02, 0.02, 0.025)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.55, 0.58, 0.68)
		env.ambient_light_energy = 0.55
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		var we := WorldEnvironment.new()
		we.environment = env
		stage.add_child(we)
		var sun := DirectionalLight3D.new()
		sun.light_energy = 0.7
		sun.light_color = Color(0.85, 0.85, 0.95)
		sun.rotation_degrees = Vector3(-50, 35, 0)
		sun.shadow_enabled = true
		stage.add_child(sun)
		var floor_ := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(40, 40)
		floor_.mesh = pm
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(0.16, 0.13, 0.1)
		fm.roughness = 1.0
		floor_.material_override = fm
		stage.add_child(floor_)
		var items: Array = []
		# "@CM03,BN08" = just those assets, close up.
		var close: bool = g.begins_with("@")
		var ids: PackedStringArray = g.substr(1).split(",") if close else PackedStringArray()
		for e in Catalog.entries():
			if (close and ids.has(e[1].substr(0, 4))) or (not close and e[0] == g):
				items.append(e)
		# A grid of cells, seen from above and in front.
		var cols := 4 if not close else items.size()
		var cell: float = {"camp": 4.6, "farm": 5.2, "nature": 3.4, "tools": 2.8}.get(g, 2.4)
		if close:
			cell = 1.5
			# Big props (a wain, a rick) need a wider cell and a camera further back.
			for e in items:
				var mn := ((load("res://assets/props/%s/%s.scn" % [e[0], e[1]]) as PackedScene).instantiate() as Node3D).get_node("Mesh") as MeshInstance3D
				var sz := mn.mesh.get_aabb().size
				cell = maxf(cell, maxf(sz.x, sz.z) * 1.15)
				mn.get_parent().free()
		var rows := int(ceil(items.size() / float(cols)))
		for i in items.size():
			var e = items[i]
			var n := (load("res://assets/props/%s/%s.scn" % [e[0], e[1]]) as PackedScene).instantiate() as Node3D
			stage.add_child(n)
			n.position = Vector3((i % cols - (cols - 1) * 0.5) * cell, 0.0, (i / cols - (rows - 1) * 0.5) * cell)
			if e[1].contains("hanging"):
				n.position.y = 1.9
		var cam := Camera3D.new()
		stage.add_child(cam)
		cam.fov = 40
		var span := cols * cell
		cam.position = Vector3(0, span * 0.5, span * 0.55 + rows * cell * 0.3)
		cam.look_at(Vector3(0, 0.2, 0))
		if close:
			cam.position = Vector3(0, 1.1 + cell * 0.3, 0.6 * cell * items.size() + 0.8)
			cam.look_at(Vector3(0, cell * 0.18, 0))
		cam.current = true
		for i in 120:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/props_%s.png" % [out, g.replace("@", "close_").replace(",", "_")])
		stage.queue_free()
		await process_frame
	quit()
