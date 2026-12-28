extends SceneTree
## The mason's kit (game/world/stone_craft.gd) as labelled reference sheets, like tests/visual_craft_kit.gd for the oak
## and iron. Not a pass/fail check. Windowed.
##   Godot --path . --resolution 1280x960 --script res://tests/visual_stone_kit.gd [-- arch tomb ...]
## Saves docs/craft_kit/5_carved_stone, 6_castle and 7_church .png

const TILE := Vector2i(640, 480)
const COLS := 3

var world: Node3D
var cam: Camera3D
var C: GDScript
var S: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	C = load("res://game/world/oak_craft.gd")
	S = load("res://game/world/stone_craft.gd")
	root.size = Vector2i(1280, 960)
	world = Node3D.new()
	root.add_child(world)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.25, 0.25, 0.26)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.84)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = e
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 52, 0)   # raking light, so the carving shows
	sun.light_energy = 1.8
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.shadow_enabled = true
	world.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 34
	world.add_child(cam)
	cam.make_current()
	var only := OS.get_cmdline_user_args()   # name some tiles to photograph only those, one picture each
	var K: Dictionary = {
		5: ["Craftsman's kit 5: carved stone", "5_carved_stone", [
			["arch", "Zigzag arch", [[S.sample("arch"), Vector3.ZERO, 0.0]], Vector3(1.1, 1.5, 5.2), Vector3(0, 1.05, 0)],
			["bands", "Bands: billet, star, zigzag, rope", [[S.sample("bands"), Vector3.ZERO, 0.0]], Vector3(0.8, 0.9, 3.2), Vector3(0, 0.74, 0)],
			["crossed", "Crossed arches on a painted wall", [[S.sample("crossed"), Vector3.ZERO, 0.0]], Vector3(0.7, 0.9, 3.4), Vector3(0, 0.6, 0)],
			["cushion", "Cushion capital", [[S.sample("cushion"), Vector3.ZERO, 0.35]], Vector3(0.2, 0.75, 2.3), Vector3(0, 0.62, 0)],
			["scallop", "Scalloped capital", [[S.sample("scallop"), Vector3.ZERO, 0.35]], Vector3(0.2, 0.75, 2.3), Vector3(0, 0.62, 0)],
			["leaf", "Leaf capital", [[S.sample("leaf"), Vector3.ZERO, 0.35]], Vector3(0.2, 0.75, 2.3), Vector3(0, 0.62, 0)],
			["corbels", "Carved brackets under a ledge", [[S.sample("corbels"), Vector3.ZERO, 0.0]], Vector3(0.5, 0.3, 3.9), Vector3(0, 0.76, 0)],
			["pillars", "Spiral, zigzag and diamond pillars", [[S.sample("pillars"), Vector3.ZERO, 0.0]], Vector3(0.4, 1.3, 3.7), Vector3(0, 0.98, 0)],
			["roundel", "Cross and roses", [[S.sample("roundel"), Vector3.ZERO, 0.0]], Vector3(0.45, 0.35, 2.0), Vector3.ZERO, false]]],
		6: ["Craftsman's kit 6: the castle", "6_castle", [
			["gate", "Gate arch and portcullis", [[S.gate(), Vector3.ZERO, 0.0]], Vector3(2.6, 1.9, 10.2), Vector3(0, 2.3, 0)],
			["battlements", "Battlements on carved brackets", [[S.battlements(), Vector3.ZERO, 0.0]], Vector3(2.2, 2.0, 7.8), Vector3(0, 1.85, 0)],
			["loop", "Arrow loop", [[S.arrow_loop(), Vector3(0, 1.5, 0), 0.0]], Vector3(1.0, 1.7, 6.0), Vector3(0, 1.5, 0)],
			["twin", "Lord's twin window", [[S.twin_window(), Vector3.ZERO, 0.0]], Vector3(1.0, 1.7, 6.0), Vector3(0, 1.45, 0)],
			["fireplace", "Hall fireplace", [[S.fireplace(), Vector3.ZERO, 0.0]], Vector3(1.8, 1.7, 7.2), Vector3(0, 1.75, 0)],
			["well", "Castle well", [[S.well(), Vector3.ZERO, 0.45]], Vector3(0.3, 2.2, 6.6), Vector3(0, 1.45, 0)],
			["basket", "Iron fire basket", [[S.fire_basket(), Vector3.ZERO, 0.2]], Vector3(0.2, 1.7, 3.8), Vector3(0, 0.86, 0)],
			["grille", "Strongroom gate", [[S.grille(), Vector3.ZERO, 0.0]], Vector3(1.0, 1.5, 5.4), Vector3(0, 1.28, 0)],
			["stair", "Turret stair", [[S.turret_stair(), Vector3.ZERO, 0.0]], Vector3(1.0, 3.0, 7.4), Vector3(0, 1.65, 0)]]],
		7: ["Craftsman's kit 7: the church", "7_church", [
			["door", "Church doorway", [[S.church_door(), Vector3.ZERO, 0.0], [C.door_of(1.6, 2.3, false), Vector3(0, 1.15, -0.22), 0.0]], Vector3(1.9, 1.8, 8.8), Vector3(0, 2.1, 0)],
			["window", "Painted glass window", [[S.church_window(), Vector3.ZERO, 0.0]], Vector3(1.2, 1.7, 7.2), Vector3(0, 1.75, 0)],
			["altar", "Altar", [[S.altar(), Vector3.ZERO, 0.25]], Vector3(0.3, 1.7, 5.2), Vector3(0, 0.85, 0)],
			["font", "Font with its oak lid", [[S.font(), Vector3.ZERO, 0.3]], Vector3(0.2, 1.6, 3.6), Vector3(0, 0.7, 0)],
			["tomb", "Knight's tomb", [[S.tomb(), Vector3.ZERO, -0.3]], Vector3(0.2, 2.1, 4.3), Vector3(0, 0.52, 0)],
			["shrine", "Gilt shrine", [[S.shrine(), Vector3.ZERO, -0.35]], Vector3(0.1, 0.85, 2.1), Vector3(0, 0.46, 0)],
			["lectern", "Reading desk", [[S.lectern(), Vector3.ZERO, 0.5]], Vector3(0.1, 2.0, 3.4), Vector3(0, 0.78, 0)],
			["crown", "Candle crown", [[S.candle_crown(), Vector3(0, 1.0, 0), 0.2]], Vector3(0.2, 1.75, 4.1), Vector3(0, 1.55, 0)],
			["bell", "Bell in its frame", [[S.bell(), Vector3.ZERO, 0.4]], Vector3(0.2, 1.4, 5.2), Vector3(0, 1.05, 0)]]]}
	for n: int in K:
		var tiles: Array = []
		for t: Array in K[n][2]:
			if not only.is_empty() and not only.has(t[0]):
				continue
			var im := await _photo(t[2], t[3], t[4], t.size() < 6)
			var tris := 0
			for s: int in (t[2][0][0] as ArrayMesh).get_surface_count():
				var arr: Array = (t[2][0][0] as ArrayMesh).surface_get_arrays(s)
				tris += (arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX] != null and arr[Mesh.ARRAY_INDEX].size() > 0 else arr[Mesh.ARRAY_VERTEX].size()) / 3
			print("%s: %d triangles" % [t[0], tris])
			tiles.append([t[1], im])
		if not tiles.is_empty():
			await _sheet(K[n][0], tiles, ("res://docs/craft_kit/%s.png" % K[n][1]) if only.is_empty() else "user://kit_%d.png" % n)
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
