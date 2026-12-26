extends SceneTree
## The craftsman's kit (game/world/oak_craft.gd) as labelled reference sheets, for the owner to approve and for
## anyone building a new piece. Not a pass/fail check. Windowed.
##   Godot --path . --resolution 1280x960 --script res://tests/visual_craft_kit.gd
## Saves docs/craft_kit/1_ironwork_and_wood, 2_pieces, 3_eleventh_century and 4_twelfth_century .png

const TILE := Vector2i(640, 480)
const COLS := 3

var world: Node3D
var cam: Camera3D
var C: GDScript
var CH: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	C = load("res://game/world/oak_craft.gd")
	CH = load("res://game/world/chest_models.gd")
	root.size = Vector2i(1280, 960)
	world = Node3D.new()
	root.add_child(world)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.25, 0.25, 0.26)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.84)
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = e
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_energy = 2.0
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.shadow_enabled = true
	world.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 34
	world.add_child(cam)
	cam.make_current()
	var iron: Array = []
	for t: Array in [["strap", "Strap ending in ram's horns"], ["hinge", "Great hinge with crescent"], ["corner", "Corner iron and pegged boards"],
			["ring", "Drop ring handle"], ["lock", "Lock plate"], ["nails", "Square nail heads"],
			["rose", "Carved six-petal rose"], ["joint", "Pegged joint with iron strap"]]:
		iron.append([t[1], await _photo([[C.sample(t[0]), Vector3.ZERO, 0.0]], Vector3(0.35, 0.3, 1.75), Vector3.ZERO, false)])
	var chest: Dictionary = CH.build(CH.COFFER)
	iron.append(["The chest it all comes from", await _photo([[chest.body, Vector3.ZERO, -0.35], [chest.lid, Basis(Vector3.UP, -0.35) * (chest.hinge as Vector3), -0.35]],
			Vector3(0.2, 1.25, 2.7), Vector3(0, 0.36, 0), true)])
	await _sheet("Craftsman's kit 1: ironwork and wood", iron, "res://docs/craft_kit/1_ironwork_and_wood.png")
	var p: Array = []
	p.append(["Gate, outside", await _photo([[C.door(3.6, 3.2), Vector3(0, 1.6, 0), 0.0], [C.door_frame(3.6, 3.2), Vector3.ZERO, 0.0]], Vector3(1.4, 1.9, 7.4), Vector3(0, 1.72, 0), true)])
	p.append(["Gate, inside with draw-bar", await _photo([[C.door(3.6, 3.2), Vector3(0, 1.6, 0), PI], [C.door_frame(3.6, 3.2), Vector3.ZERO, PI]], Vector3(1.4, 1.9, 7.4), Vector3(0, 1.72, 0), true)])
	p.append(["Small door", await _photo([[C.door(1.4, 2.4), Vector3(0, 1.2, 0), 0.0], [C.door_frame(1.4, 2.4), Vector3.ZERO, 0.0]], Vector3(1.0, 1.5, 5.4), Vector3(0, 1.3, 0), true)])
	p.append(["Table, bench and chair", await _photo([[C.table(2.0, 0.95, 0.9), Vector3(0.3, 0, -0.2), 0.0], [C.bench(1.8), Vector3(0.4, 0, 0.85), 0.0], [C.chair(), Vector3(-1.35, 0, 0.1), 0.7]], Vector3(0.6, 2.0, 5.2), Vector3(-0.05, 0.55, 0), true)])
	p.append(["Barrel and crates", await _photo([[C.barrel(0.42, 0.95), Vector3(-0.65, 0, 0), 0.4], [C.crate(0.85), Vector3(0.45, 0, 0), 0.35], [C.crate(0.5), Vector3(0.42, 0.85, 0), -0.2]], Vector3(0.4, 1.7, 4.2), Vector3(-0.05, 0.62, 0), true)])
	p.append(["Soldier's bed", await _photo([[C.bed(1.0, 2.0, 0.5, 1.15, 1.0), Vector3.ZERO, 0.6]], Vector3(0.3, 1.9, 4.6), Vector3(0, 0.5, 0), true)])
	p.append(["Weapon rack", await _photo([[C.rack(1.9), Vector3.ZERO, -0.3]], Vector3(0.2, 1.4, 4.6), Vector3(0, 0.92, 0), true)])
	p.append(["Cart wheel", await _photo([[C.wheel(0.65), Vector3(0, 0.65, 0), 0.45]], Vector3(0.2, 1.0, 3.2), Vector3(0, 0.65, 0), true)])
	p.append(["Mine and gatehouse timber", await _photo([[C.timber_frame(3.0, 2.8), Vector3.ZERO, 0.0]], Vector3(1.3, 1.6, 6.8), Vector3(0, 1.42, 0), true)])
	await _sheet("Craftsman's kit 2: what the same hand would make", p, "res://docs/craft_kit/2_pieces.png")
	for age: Array in [[true, "Craftsman's kit 3: 11th-century designs", "3_eleventh_century"], [false, "Craftsman's kit 4: 12th-century designs", "4_twelfth_century"]]:
		var early: bool = age[0]
		var t2: Array = []
		for t: Array in ([["e_strap", "Forked strap, round nails"], ["e_hinge", "C-hinge with serpent heads"], ["e_lock", "Round lock plate and nails"],
				["e_knot", "Carved knotwork"], ["e_chevron", "Carved zigzag"]] if early else
				[["l_strap", "Branching scroll strap, leaf tip"], ["l_hinge", "Crescent hinge with leaf"], ["l_lock", "Shaped lock plate"],
				["l_arcade", "Carved arcade"], ["l_grid_rose", "Roses between zigzag bands"]]):
			t2.append([t[1], await _photo([[C.sample_of(t[0]), Vector3.ZERO, 0.0]], Vector3(0.3, 0.25, 1.6), Vector3.ZERO, false)])
		t2.append(["Door and frame", await _photo([[C.door_of(1.5, 2.5, early), Vector3(0, 1.25, 0), 0.0], [C.frame_of(1.5, 2.5, early), Vector3.ZERO, 0.0]], Vector3(1.0, 1.6, 5.8), Vector3(0, 1.42, 0), true)])
		t2.append(["Great gate", await _photo([[C.door_of(3.4, 3.2, early), Vector3(0, 1.6, 0), 0.0], [C.frame_of(3.4, 3.2, early), Vector3.ZERO, 0.0]], Vector3(1.4, 1.9, 7.6), Vector3(0, 1.8, 0), true)])
		if early:
			t2.append(["Plank table and stools", await _photo([[C.early_table(1.8, 0.85, 0.82), Vector3.ZERO, 0.2], [C.early_stool(), Vector3(-0.8, 0, 1.0), 0.0], [C.early_stool(), Vector3(0.7, 0, 1.15), 0.8]], Vector3(0.6, 1.8, 4.9), Vector3(0, 0.45, 0.2), true)])
		else:
			t2.append(["Lord's chair", await _photo([[C.late_chair(), Vector3.ZERO, 0.35]], Vector3(0.2, 1.5, 4.2), Vector3(0, 0.92, 0), true)])
		var ch: Dictionary = CH.build(CH.DUGOUT if early else CH.ARK)
		t2.append(["Dug-out chest (in game now)" if early else "Gabled ark (in game now)", await _photo([[ch.body, Vector3.ZERO, -0.35], [ch.lid, Basis(Vector3.UP, -0.35) * (ch.hinge as Vector3), -0.35]],
				Vector3(0.2, 1.25, 2.9), Vector3(0, 0.38, 0), true)])
		await _sheet(age[1], t2, "res://docs/craft_kit/%s.png" % age[2])
	quit()


func _photo(things: Array, from: Vector3, at: Vector3, floor_: bool) -> Image:
	var hold := Node3D.new()
	world.add_child(hold)
	for t: Array in things:
		var mi := MeshInstance3D.new()
		mi.mesh = t[0]
		mi.position = t[1]
		mi.rotation.y = t[2]
		hold.add_child(mi)
	if floor_:
		var g := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(60, 60)
		g.mesh = pm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.17, 0.165, 0.16)
		m.roughness = 1.0
		g.material_override = m
		hold.add_child(g)
	cam.position = from
	cam.look_at(at)
	for i in 16:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
	hold.free()
	return im


func _sheet(title: String, tiles: Array, path: String) -> void:
	var rows := ceili(float(tiles.size()) / COLS)
	var pad := 16
	var cap := 46
	var head := 84
	var size := Vector2i(COLS * (TILE.x + pad) + pad, head + rows * (TILE.y + cap + pad))
	var vp := SubViewport.new()
	vp.size = size
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.11, 0.1, 0.095)
	bg.size = size
	vp.add_child(bg)
	_label(vp, title, Vector2(pad + 4, 16), 38, Color(0.93, 0.88, 0.78))
	for i in tiles.size():
		var at := Vector2(pad + (i % COLS) * (TILE.x + pad), head + (i / COLS) * (TILE.y + cap + pad))
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(tiles[i][1])
		tr.position = at
		vp.add_child(tr)
		_label(vp, "%d. %s" % [i + 1, tiles[i][0]], at + Vector2(4, TILE.y + 4), 27, Color(0.85, 0.81, 0.73))
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	print(path, " ", error_string(vp.get_texture().get_image().save_png(path)))
	vp.queue_free()


func _label(to: Node, text: String, at: Vector2, px: int, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.position = at
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_color_override(&"font_color", col)
	to.add_child(l)
