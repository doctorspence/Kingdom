extends Node
## Pictures of every enemy that can raise a guard (not a pass/fail check): the guard,
## and the pose it holds after a blow lands on it, each from the front and the side.
## Run through tests/run.gd WITHOUT --headless:
##   Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_enemy_guard
## Pictures go to user://shots/enemy_guard_<n>.png (one row per enemy).

const PER_SHEET := 7
const CELL := Vector2i(330, 400)
## Camera offsets from the enemy (turned to face -Z): [offset, after a blocked blow]
const VIEWS := [[Vector3(0.9, 1.6, -2.4), false], [Vector3(2.6, 1.5, -0.2), false],
		[Vector3(0.9, 1.6, -2.4), true], [Vector3(2.6, 1.5, -0.2), true]]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _physics(40)
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node3D).global_position = Vector3(60, 0, 60)
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	for n in get_tree().root.find_children("*", "Hud", true, false):
		(n as CanvasLayer).visible = false
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.fov = 48.0
	var lamp := DirectionalLight3D.new()
	cam.add_child(lamp)
	lamp.light_energy = 1.2

	# one enemy scene for each kind that guards or holds the guard pose
	var list: Array = []
	var files := Array(DirAccess.get_files_at("res://game/enemies"))
	files.sort()
	for f: String in files:
		if not f.ends_with(".tscn"):
			continue
		var made: Node = (load("res://game/enemies/" + f) as PackedScene).instantiate()
		var e := made as Enemy
		if e and e.data and e.data.weapon_scene and not e.data.boss and e.data.keep_distance <= 0.0 \
				and (e.data.guard_after_hits > 0 or e.data.block_chance > 0.0):
			list.append(f)
		made.free()

	var sheet: Image
	for i in list.size():
		var row := i % PER_SHEET
		if row == 0:
			sheet = Image.create(CELL.x * VIEWS.size(), CELL.y * mini(PER_SHEET, list.size() - i), false, Image.FORMAT_RGB8)
		var e := (load("res://game/enemies/" + list[i]) as PackedScene).instantiate() as Enemy
		e.name = "Guard_%d" % i
		e.position = Vector3(0, 0.05, 12)
		scene.add_child(e)
		e.process_mode = Node.PROCESS_MODE_DISABLED
		# only its body animates
		e.model.process_mode = Node.PROCESS_MODE_ALWAYS
		await _physics(3)
		e.model.face_instantly(Vector3.FORWARD)
		e.model.sheathe(false)
		for col in VIEWS.size():
			var view: Array = VIEWS[col]
			if view[1]:
				e.model.play(&"ual2/Sword_Block", 0.04, 1.6, col == 2)
			else:
				e.model.play(CharacterModel.ANIM_BLOCK, 0.08)
			var size := e.data.scale
			cam.global_position = e.global_position + (view[0] as Vector3) * size
			cam.look_at(e.global_position + Vector3(0, 1.15 * size, -0.1))
			cam.make_current()
			await _physics(40)
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			var cw := img.get_height() * CELL.x / CELL.y
			var crop := img.get_region(Rect2i((img.get_width() - cw) / 2, 0, cw, img.get_height()))
			crop.resize(CELL.x, CELL.y)
			sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, CELL), Vector2i(col * CELL.x, row * CELL.y))
		print("sheet %d row %d: %s  guard '%s'" % [i / PER_SHEET, row, list[i].get_basename(), e.model.guard_style])
		e.queue_free()
		await _physics(2)
		if row == PER_SHEET - 1 or i == list.size() - 1:
			sheet.save_png("user://shots/enemy_guard_%d.png" % (i / PER_SHEET))
	get_tree().quit()


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
