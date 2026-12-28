extends Node
## A photo of the whole open world from straight above, with zone borders and shrines.
var OUT := (OS.get_environment("MAP_DIR") if OS.get_environment("MAP_DIR") != "" else "user:/") + "/"  # where the pictures go
const TILE := 100.0
const PX := 200
var cam: Camera3D
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()
func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var scene: Node = load("res://levels/realm/realm.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(20)
	var realm: Node = get_tree().get_first_node_in_group(&"realm")
	for id: String in Net.REALM_ZONES:
		realm.call(&"ensure", id, 100000.0)
	while Time.get_ticks_msec() - t0 < 240000:
		var all := true
		for id: String in Net.REALM_ZONES:
			all = all and realm.call(&"is_loaded", id)
		if all: break
		await get_tree().process_frame
	for id: String in Net.REALM_ZONES:
		print(id, " loaded ", realm.call(&"is_loaded", id), " square ", realm.call(&"_square", id))
	await _frames(40)
	print("load ms ", Time.get_ticks_msec() - t0)
	for l in get_tree().root.find_children("*", "CanvasLayer", true, false): (l as CanvasLayer).visible = false
	for f in get_tree().root.find_children("*", "FogVolume", true, false): (f as Node3D).visible = false
	for g in realm.get(&"_grounds").values(): (g as Node3D).visible = true
	for n in get_tree().root.find_children("*", "WorldEnvironment", true, false): (n as WorldEnvironment).environment = null
	for n in get_tree().root.find_children("*", "DirectionalLight3D", true, false): (n as Node3D).process_mode = Node.PROCESS_MODE_DISABLED; (n as Light3D).light_energy = 0.0
	# The painted far-off castle fades with the camera; paused it would stand over the Mire and hide its water.
	for n in get_tree().root.find_children("Skyline", "", true, false): n.set(&"visible", false)
	for m in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null: continue
		var bb := mi.global_transform * mi.get_aabb()
		if bb.size.y < 3.0 and maxf(bb.size.x, bb.size.z) > 250.0:
			var path := String(mi.get_path())
			var hide_it := path.ends_with("Clouds") or OS.get_environment("HIDE_MOOR") != "" and path.ends_with("FarMoor")
			print("SHEET ", path, " y ", bb.position.y, " size ", bb.size, " hidden ", hide_it)
			if hide_it: mi.visible = false
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -40, 0)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 400.0
	add_child(sun)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = TILE
	cam.near = 0.5
	cam.far = 500.0
	cam.environment = env
	add_child(cam)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	cam.make_current()
	for t in get_tree().root.find_children("*", "Terrain3D", true, false):
		t.call(&"set_camera", cam)
	get_tree().paused = true
	var b := Rect2()
	for id: String in Net.REALM_ZONES:
		var r: Rect2 = realm.call(&"_square", id)
		b = r if b.size == Vector2.ZERO else b.merge(r)
	b = Rect2(-245, -885, 800, 1082)  # the same frame every time, so pictures can be compared
	var nx := ceili(b.size.x / TILE)
	var nz := ceili(b.size.y / TILE)
	var img := Image.create(nx * PX, nz * PX, false, Image.FORMAT_RGB8)
	for j in nz:
		for i in nx:
			cam.global_position = Vector3(b.position.x + (i + 0.5) * TILE, 190.0, b.position.y + (j + 0.5) * TILE)
			cam.make_current()
			await _frames(8)
			await RenderingServer.frame_post_draw
			var s := get_viewport().get_texture().get_image()
			var side := mini(s.get_width(), s.get_height())
			s = s.get_region(Rect2i((s.get_width() - side) / 2, (s.get_height() - side) / 2, side, side))
			s.convert(Image.FORMAT_RGB8)
			s.resize(PX, PX, Image.INTERPOLATE_LANCZOS)
			img.blit_rect(s, Rect2i(0, 0, PX, PX), Vector2i(i * PX, j * PX))
	img.save_png(OUT + "raw.png")
	var k := PX / TILE
	var size := Vector2i(int(b.size.x * k), int(b.size.y * k))
	var vp := SubViewport.new()
	vp.size = size
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(img)
	vp.add_child(tr)
	var used := []
	var cols := [Color(1, 0.9, 0.4), Color(1, 0.55, 0.4), Color(0.5, 1, 0.7), Color(0.6, 0.8, 1)]
	var names := ["THE TITHELANDS", "HIGHCROWN", "THE SALLOW MIRE", "BLACKTHORN VALE"]
	for q in Net.REALM_ZONES.size():
		var r: Rect2 = realm.call(&"_square", Net.REALM_ZONES[q])
		var a := (r.position - b.position) * k
		var e := (r.end - b.position) * k
		var ln := Line2D.new()
		ln.width = 4
		ln.default_color = cols[q]
		ln.points = [a, Vector2(e.x, a.y), e, Vector2(a.x, e.y), a]
		vp.add_child(ln)
		_label(vp, names[q], a + Vector2(14, 8), 40, cols[q])
	for n in get_tree().get_nodes_in_group(&"interactables"):
		if n is Shrine:
			var p := (n as Node3D).global_position
			var at := (Vector2(p.x, p.z) - b.position) * k
			print("shrine ", (n as Shrine).shrine_name, " ", p)
			var d := ColorRect.new()
			d.color = Color(1, 0.8, 0.2)
			d.size = Vector2(12, 12)
			d.position = at - Vector2(6, 6)
			vp.add_child(d)
			var tw := String((n as Shrine).shrine_name).length() * 11.5
			var lp := at + Vector2(9, -14)
			if lp.x + tw > size.x: lp.x = at.x - tw - 9
			for tryn in 6:
				var clash := false
				for q in used: clash = clash or (q as Rect2).intersects(Rect2(lp, Vector2(tw, 24)))
				if not clash: break
				lp.y += 25
			used.append(Rect2(lp, Vector2(tw, 24)))
			_label(vp, String((n as Shrine).shrine_name), lp, 21, Color.WHITE)
	var bar := ColorRect.new()
	bar.size = Vector2(100 * k, 6)
	bar.position = Vector2(size.x - 100 * k - 40, size.y - 50)
	vp.add_child(bar)
	_label(vp, "100 m   (north is up)", bar.position + Vector2(0, -36), 22, Color.WHITE)
	await _frames(5)
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_jpg(OUT + (OS.get_environment("MAP_NAME") if OS.get_environment("MAP_NAME") != "" else "realm_new") + ".jpg", 0.9)
	print("DONE ", size, " ms ", Time.get_ticks_msec() - t0)
	get_tree().quit()
func _label(p: Node, t: String, at: Vector2, s: int, c: Color) -> void:
	var l := Label.new()
	l.text = t
	l.position = at
	l.add_theme_font_size_override(&"font_size", s)
	l.add_theme_color_override(&"font_color", c)
	l.add_theme_color_override(&"font_outline_color", Color.BLACK)
	l.add_theme_constant_override(&"outline_size", 8)
	p.add_child(l)
func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame
