extends "res://tests/visual_vanguard.gd"
## Pictures of the Martial (class_headsman): its own clothes, every armor and every weapon. Not a pass/fail check.
## Run windowed: Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_martial <tag> <sheet> [ids...]
## Sheets: stand (all sides), close (face, chest, hands, boots), portrait (the head, big), versions (his ready-made selves), face (ids = face codes), move, live (moving for real, ids = armor), weapons (ids = weapon files), armor (ids = armor sets by "+")
## Pictures: user://shots/martial_<tag>_<sheet>.png

## Another class can stand in: set KINGDOM_CLASS to class_lamplighter (the Mystic) or class_bulwark (the Vanguard); its pictures are
## named after it.
var CLASS_ID := OS.get_environment("KINGDOM_CLASS") if OS.get_environment("KINGDOM_CLASS") != "" else "class_headsman"
var MARTIAL: ClassData = load("res://data/classes/%s.tres" % CLASS_ID)
const SLOTS_ALL := {1: "head", 2: "shoulders", 3: "chest", 4: "hands", 5: "legs", 6: "feet", 7: "cloak"}


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	world = Node3D.new()
	get_tree().root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = load("res://levels/common/overcast_env.tres")
	world.add_child(env)
	for l in [[Vector3(-38, 35, 0), 1.5, Color(1.0, 0.95, 0.88)], [Vector3(-25, 205, 0), 0.7, Color(0.80, 0.88, 1.0)]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		sun.light_color = l[2]
		sun.shadow_enabled = l[1] > 1.0
		world.add_child(sun)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	floor_.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.30, 0.29, 0.27)
	floor_.material_override = fm
	world.add_child(floor_)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.current = true
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var args := OS.get_cmdline_user_args()
	var tag: String = args[1] if args.size() > 1 else "a"
	var sheet: String = args[2] if args.size() > 2 else "stand"
	var ids: Array = args.slice(3)
	match sheet:
		"stand":
			var cm := _martial(ids)
			await _pose(cm, &"Idle", 0.5)
			for yaw in [0.0, 40.0, 90.0, 180.0, -40.0]:
				await _shot(yaw, 4.6, 0.95, 26.0)
			_save_as(tag, sheet, 5)
		"close":
			var cm := _martial(ids)
			await _pose(cm, &"Idle", 0.5)
			await _shot(12.0, 1.7, 1.62, 20.0)
			await _shot(75.0, 1.7, 1.62, 20.0)
			await _shot(20.0, 2.2, 1.28, 20.0)
			await _shot(-25.0, 2.2, 0.95, 20.0)
			await _shot(30.0, 2.0, 0.30, 20.0)
			await _hand(cm, "l", Vector3(0.95, 0.25, 0.55))
			await _shot(180.0, 2.6, 1.15, 24.0)
			_save_as(tag, sheet, 7)
		"face":
			for code: String in (ids if not ids.is_empty() else [""]):
				OS.set_environment("KINGDOM_FACE", code)
				var cm := _martial([])
				await _pose(cm, &"Idle", 0.5)
				await _shot(8.0, 1.05, 1.60, 20.0)
				await _shot(70.0, 1.05, 1.60, 20.0)
				cm.queue_free()
				await _frames(2)
			_save_as(tag, sheet, 4)
		"versions":   # his ready-made selves (style_kit.gd VERSIONS), front and back, two sheets of heads
			var Kit := preload("res://game/characters/looks/style_kit.gd")
			var some: Array = ids.map(func(i): return int(i)) if not ids.is_empty() else range(Kit.VERSIONS.size())
			for i: int in some:
				OS.set_environment("KINGDOM_FACE", Kit.version_face(i))
				OS.set_environment("KINGDOM_STYLE", Kit.version_style(i))
				var cm := _martial([])
				await _pose(cm, &"Idle", 0.5)
				await _shot(20.0, 4.4, 0.95, 26.0)
				await _shot(200.0, 4.4, 0.95, 26.0)
				await _shot(14.0, 1.9, 1.60, 20.0)
				cm.queue_free()
				await _frames(2)
			_save_as(tag, sheet, 6)
		"portrait":   # the head big, one picture per view and light. ids = face codes
			var i := 0
			for code: String in (ids if not ids.is_empty() else [""]):
				OS.set_environment("KINGDOM_FACE", code)
				var cm := _martial([])
				await _pose(cm, &"Idle", 0.5)
				var at: Vector3 = cm._skeleton.global_transform * cm._skeleton.get_bone_global_pose(cm._skeleton.find_bone("Head")).origin + Vector3(0, 0.085, 0.03)
				for yaw in [10.0, 48.0, 90.0]:
					var a := deg_to_rad(yaw)
					cam.fov = 15.0
					cam.look_at_from_position(at + Vector3(sin(a), 0.06, cos(a)) * 1.45, at)
					await _frames(4)
					await RenderingServer.frame_post_draw
					var img := get_viewport().get_texture().get_image()
					img.convert(Image.FORMAT_RGB8)
					var w := mini(img.get_width(), int(img.get_height() * 0.80))
					img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, img.get_height())).save_png("user://shots/portrait_%s_%d.png" % [tag, i])
					i += 1
				cm.queue_free()
				await _frames(2)
		"game":   # the over-the-shoulder distance the player sees all day
			var cm := _martial([])
			cm.attach_to_hand(MARTIAL.weapon.visual_scene.instantiate(), "r")
			for p in [[&"Idle", 0.5, 160.0], [&"Jog_Fwd", 0.2, 170.0], [&"Sword_Attack", 0.5, 30.0]]:
				await _pose(cm, p[0], p[1])
				await _shot(p[2], 4.0, 1.1, 40.0)
			_save_as(tag, sheet, 3)
		"move":
			var cm := _martial([])
			cm.attach_to_hand(MARTIAL.weapon.visual_scene.instantiate(), "r")
			for a in (ids if not ids.is_empty() else ["Jog_Fwd", "Sprint", "Sword_Attack", "Crouch_Fwd", "Walk", "Roll"]):
				var length := cm.anim_length(StringName(a))
				for k in [[0.1, 40.0], [0.35, -140.0], [0.6, 90.0], [0.85, 0.0]]:
					await _pose(cm, StringName(a), length * k[0])
					await _shot(k[1], 5.2, 0.95, 26.0)
			_save_as(tag, sheet, 8)
		"live":   # really moving, so the cloak swings as it does in play: [clip, seconds, forward speed]
			var cm := _martial(ids)
			cm.attach_to_hand(MARTIAL.weapon.visual_scene.instantiate(), "r")
			for step in [["Idle", 1.2, 0.0], ["Walk", 1.2, 1.6], ["Jog_Fwd", 1.4, 4.5], ["Sprint", 1.4, 7.0], ["Idle", 0.35, 0.0], ["Idle", 0.8, 0.0], ["Sword_Attack", 0.45, 1.0], ["Sword_Attack", 0.5, 0.0],
					["Roll", 0.35, 5.0], ["Roll", 0.6, 4.0], ["Crouch_Fwd", 1.2, 1.2], ["Idle", 0.7, 0.0]]:
				cm.play(StringName(step[0]), 0.15)
				var t := 0.0
				while t < step[1]:
					await get_tree().process_frame
					var dt := minf(cm.get_process_delta_time(), 0.05)
					t += dt
					cm.position.z += step[2] * dt
				for yaw in [150.0, 80.0]:
					world.position.z = -cm.position.z   # the camera looks at the middle
					await RenderingServer.frame_post_draw
					var a := deg_to_rad(yaw)
					cam.fov = 26.0
					cam.look_at_from_position(Vector3(sin(a) * 5.0, 1.35, cos(a) * 5.0), Vector3(0, 0.95, 0))
					await RenderingServer.frame_post_draw
					var img := get_viewport().get_texture().get_image()
					img.convert(Image.FORMAT_RGB8)
					img.resize(CELL.y * img.get_width() / img.get_height(), CELL.y)
					_cells.append(img.get_region(Rect2i((img.get_width() - CELL.x) / 2, 0, CELL.x, CELL.y)))
			_save_as(tag, sheet, 8)
		"raise":   # arms up, bends and kicks: does anything come open? ids = clips
			var cm := _martial([])
			for a in (ids if not ids.is_empty() else ["Sword_Attack", "Roll", "Jump_Start", "Punch_Cross"]):
				for k in [[0.15, 40.0], [0.35, 200.0], [0.55, 90.0], [0.8, -50.0]]:
					await _pose(cm, StringName(a), cm.anim_length(StringName(a)) * k[0])
					await _frames(20)
					await _shot(k[1], 3.6, 1.05, 26.0)
			_save_as(tag, sheet, 8)
		"armor":
			for set_: String in ids:
				var cm := _martial(Array(set_.split("+")))
				for v in [[&"Idle", 0.5, 25.0], [&"Idle", 0.5, 180.0], [&"Jog_Fwd", 0.15, 50.0], [&"Sword_Attack", 0.5, 20.0]]:
					await _pose(cm, v[0], cm.anim_length(v[0]) * v[1])
					await _shot(v[2], 4.4, 0.95, 26.0)
				cm.queue_free()
				await _frames(2)
			_save_as(tag, "armor_" + ids[0], 8)
		"weapons":
			for id: String in ids:
				var w: WeaponData = load("res://data/weapons/%s.tres" % id)
				var cm := _martial([])
				cm.both_hands = w.both_hands_always
				cm.attach_to_hand(w.visual_scene.instantiate(), "r")
				await _pose(cm, &"Sword_Idle", 0.5)
				await _frames(12)
				await _shot(35.0, 4.4, 1.05, 30.0)
				await _shot(-60.0, 1.8, 1.0, 26.0)
				cm.queue_free()
				await _frames(2)
			_save_as(tag, "weapons_" + ids[0], 8)
		"swing":   # ids = clips: really playing, seen from behind, cloak white and all under it magenta
			var cm := _martial([])
			var flat := {}
			for piece: String in cm._outfit:
				var c := Color.WHITE if piece in ["cape", "cloak"] else (Color.GREEN if piece.begins_with("kit_") else Color.MAGENTA)
				if not flat.has(c):
					flat[c] = StandardMaterial3D.new()
					flat[c].shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					flat[c].albedo_color = c
					flat[c].cull_mode = BaseMaterial3D.CULL_DISABLED
				for n: MeshInstance3D in cm._outfit[piece]:
					var own: ShaderMaterial = n.mesh.surface_get_material(0) as ShaderMaterial if n.mesh.get_surface_count() > 0 else null
					if piece == "cape" and own:   # keep the way its shader is drawn nearer
						own = own.duplicate()
						own.shader = Shader.new()
						own.shader.code = (n.mesh.surface_get_material(0) as ShaderMaterial).shader.code.replace("	AO = orm.r;", "	ALBEDO = vec3(0.0); SPECULAR = 0.0; EMISSION = vec3(1.0);")
						n.material_override = own
					else:
						n.material_override = flat[c]
			for clip: String in ids:
				cm.play(&"Idle", 0.1)
				await _frames(40)
				cm.play(StringName(clip), 0.05)
				for i in 6:
					await get_tree().create_timer(cm.anim_length(StringName(clip)) / 7.0).timeout
					cam.fov = 32.0
					cam.look_at_from_position(Vector3(1.0 if i % 2 else -1.0, 1.5, -3.6), Vector3(0, 0.95, 0))
					await RenderingServer.frame_post_draw
					var img := get_viewport().get_texture().get_image()
					img.convert(Image.FORMAT_RGB8)
					_cells.append(img.get_region(Rect2i((img.get_width() - CELL.x) / 2, 0, CELL.x, CELL.y)))
			_save_as(tag, sheet, 12)
		"parts":   # ids = rows of the face panel (hair, beard, nose ...), skin or hair_color: every choice of the row
			var kit := preload("res://game/characters/faces/face_kit.gd")
			for part: String in ids:
				var many: int = {"skin": kit.Parts.SKINS.size(), "hair_color": kit.Parts.HAIRS.size()}.get(part, kit.Parts.PARTS.get(part, []).size())
				for i in many:
					var choice: Dictionary = kit.default_choice()
					if part != "hair":
						choice.hair = 1 if part in ["ears", "shape"] else 2
					choice[part] = i
					OS.set_environment("KINGDOM_FACE", kit.encode(choice))
					var t := Time.get_ticks_usec()
					var cm := _martial([])
					print("%s %d built in %.0f ms" % [part, i, (Time.get_ticks_usec() - t) / 1000.0])
					await _pose(cm, &"Idle", 0.5)
					await _shot(14.0 if part == "marks" else 32.0, 0.95 if part == "marks" else 1.15, 1.60, 20.0)
					cm.queue_free()
					await _frames(2)
				while _cells.size() % 14:
					_cells.append(Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGB8))
			_save_as(tag, "parts_" + ids[0], 14)
		"grips":   # ids = weapon files (all when left out), or shield_*: the hand from two sides, a swing, the guard, and put away
			for id: String in ids:
				var shield := id.begins_with("shield_")
				var data: Resource = load("res://data/%s/%s.tres" % ["shields" if shield else "weapons", id])
				var side := "l" if shield else "r"
				var cm := _martial([])
				cm.both_hands = not shield and data.both_hands_always
				cm.attach_to_hand(data.visual_scene.instantiate(), side)
				cm.guard_style = &"" if shield else _guard_style(data)
				await _pose(cm, &"Sword_Idle", 0.5)
				await _frames(14)
				await _hand(cm, side, Vector3(-0.75 if side == "r" else 0.75, 0.15, 0.25))
				await _hand(cm, side, Vector3(0.12, 0.35, 0.75))
				await _pose(cm, &"ual2/Sword_Regular_A", 0.25)
				await _frames(14)
				await _shot(25.0, 4.2, 1.0, 36.0)
				await _pose(cm, CharacterModel.ANIM_BLOCK, 0.5)
				await _frames(20)
				await _shot(25.0, 4.2, 1.0, 36.0)
				await _pose(cm, &"Idle", 0.5)
				if String(data.id).ends_with("bow"):
					cm.stow_places = {"r": "bow", "l": "back"}
				cm.sheathe(true)
				await _frames(30)
				await _shot(150.0, 4.2, 1.0, 36.0)
				cm.queue_free()
				await _frames(2)
			_save_as(tag, "grips_" + ids[0], 10)
	get_tree().quit()


## As in player.gd.
func _guard_style(weapon: WeaponData) -> StringName:
	var id := String(weapon.id)
	if id.ends_with("bow"):
		return &"bow"
	if id.ends_with("staff") or id.ends_with("spear"):
		return &"staff"
	if id.ends_with("dagger"):
		return &"dagger"
	return &"two_hand" if weapon.two_handed else &"one_hand"


## A close picture of one hand.
func _hand(cm: CharacterModel, side: String, from: Vector3) -> void:
	var sk: Skeleton3D = cm._skeleton
	var at: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_" + side)) * Vector3(0.0, 0.09, 0.0)
	cam.fov = 22.0
	cam.look_at_from_position(at + from, at)
	var lamp := OmniLight3D.new()
	world.add_child(lamp)
	lamp.omni_range = 3.0
	lamp.light_energy = 0.8
	lamp.position = at + from + Vector3(0.2, 0.4, 0.2)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(CELL.y * img.get_width() / img.get_height(), CELL.y)
	_cells.append(img.get_region(Rect2i((img.get_width() - CELL.x) / 2, 0, CELL.x, CELL.y)))
	lamp.queue_free()


func _martial(armor: Array) -> CharacterModel:
	var cm := CharacterModel.new()
	cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	world.add_child(cm)
	cm.set_body(false)
	var face := OS.get_environment("KINGDOM_FACE")
	if face != "":
		cm.set_face(face)
	cm.set_style(OS.get_environment("KINGDOM_STYLE"))
	cm.set_outfit(true, false, preload("res://assets/equipment/eq_outcast.gd").look_for(MARTIAL.id))
	for id: String in armor:
		var item: ItemData = load("res://data/items/armor/item_%s.tres" % id)
		cm.set_armor(SLOTS_ALL[item.slot], item.model_scene)
	return cm


func _save_as(tag: String, sheet: String, columns: int) -> void:
	_save(sheet, columns)
	DirAccess.rename_absolute(ProjectSettings.globalize_path("user://shots/vanguard_%s.png" % sheet), ProjectSettings.globalize_path("user://shots/%s_%s_%s.png" % [CLASS_ID.trim_prefix("class_").replace("headsman", "martial"), tag, sheet]))
