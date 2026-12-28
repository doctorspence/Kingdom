extends SceneTree
## Sculpted pieces (tools/keep/sculpt.py) in torchlight, each from four sides. Windowed.
##   -- <out.jpg> res://.../lion.obj [more] [paint_a=#A52F35] [paint_b=..] [gilt=..] [tint=..] [paint_left=0.7] [metal=1] ...

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var looks := {}
	var names := []
	for a in OS.get_cmdline_user_args().slice(1):
		if "=" in a:
			var v := a.get_slice("=", 1)
			looks[a.get_slice("=", 0)] = Color(v) if v.begins_with("#") else float(v)
		else:
			names.append(a.trim_suffix(".obj"))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1600, 400 * names.size())
	root.msaa_3d = Viewport.MSAA_4X
	var w := Node3D.new()
	root.add_child(w)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.05, 0.055)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.55, 0.65)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	we.environment = e
	w.add_child(we)
	var carved: Script = load("res://game/world/keep/carved.gd")
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.12 * names.size()
	w.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.9, 10), Vector3.ZERO)
	for s: Array in [[Vector3(-5, 5, 6), Color(1.0, 0.82, 0.6), 3.2, true], [Vector3(6, 1, 2), Color(0.5, 0.65, 1.0), 0.5, false]]:
		var l := DirectionalLight3D.new()
		w.add_child(l)
		l.look_at_from_position(s[0], Vector3.ZERO)
		l.light_color = s[1]
		l.light_energy = s[2]
		l.shadow_enabled = s[3]
		l.directional_shadow_max_distance = 30.0
	for i in names.size():
		var m: Mesh = carved.shape(names[i])
		var b := m.get_aabb()
		print("%s: %d triangles, %.2f x %.2f x %.2f m" % [names[i].get_file(), m.get_faces().size() / 3, b.size.x, b.size.y, b.size.z])
		var k := 1.0 / maxf(b.size.y, Vector2(b.size.x, b.size.z).length() * 0.95)
		for j in 4:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.material_override = carved.look(names[i], looks)
			var r := Basis(Vector3.UP, [0.0, 0.7, PI * 0.5, PI][j]).scaled(Vector3.ONE * k)
			mi.transform = Transform3D(r, Vector3((j - 1.5) * 1.12, (names.size() * 0.5 - i - 0.5) * 1.12, 0) - r * b.get_center())
			w.add_child(mi)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.93)
	quit()
