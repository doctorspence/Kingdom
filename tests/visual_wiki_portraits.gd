extends Node
## Portraits for the game wiki (tools/wiki): one square picture of every enemy in data/enemies and
## of every playable class (data/classes) in its starting gear,
## photographed in the combat test arena against a dark backdrop. Not a pass/fail check. Windowed.
##   Godot --path . --resolution 640x640 --script res://tests/run.gd -- visual_wiki_portraits [enemy or class id ... | looks]
## "looks" does every other way an enemy can be dressed (EnemyData.looks): portraits/looks/<look id>.png
## Seen from behind? Set WIKI_TURN=3.74 and redo it (enemy_watcher, fort_reaper, swamp_witch, coven_matriarch need it).
## Saves tools/wiki/portraits/<enemy file name>.png (e.g. enemy_bandit_sword.png). With no ids it does them all.

const OUT := "res://tools/wiki/portraits"
const SPOT := Vector3(0, 0.1, -30)
## Enemies that a level's script makes, with no file in data/enemies: [script, what its set-up takes]
const MADE := {
	"swamp_witch": ["res://levels/sallow_mire/wickweir/witch.gd", false],
	"coven_matriarch": ["res://levels/sallow_mire/wickweir/witch.gd", true],
	"fort_reaper": ["res://levels/sallow_mire/fort/witch.gd", 0],
	"fort_thorn": ["res://levels/sallow_mire/fort/witch.gd", 1],
	"fort_elder": ["res://levels/sallow_mire/fort/witch.gd", 2],
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var only := OS.get_cmdline_user_args().slice(1)
	Net.host_game()
	for i in 90:
		await get_tree().process_frame
	var world := get_tree().current_scene
	var p := get_tree().get_first_node_in_group(&"local_player") as Node3D
	p.global_position = Vector3(0, 0.2, 80)  # far away, so nobody starts a fight
	var cam := Camera3D.new()
	cam.fov = 28.0
	world.add_child(cam)
	# A plain dark wall behind the subject, so every portrait has the same background.
	var wall := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(40, 30)
	wall.mesh = quad
	var wm := StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.albedo_color = Color(0.085, 0.08, 0.1)
	wall.material_override = wm
	world.add_child(wall)
	wall.global_position = SPOT + Vector3(0, 4, -6)
	# A soft key light from the camera side, so night or fog in the arena doesn't hide the face.
	var key := OmniLight3D.new()
	key.light_energy = 2.2
	key.omni_range = 14.0
	key.shadow_enabled = false
	world.add_child(key)
	var files := Array(DirAccess.get_files_at("res://data/enemies")) + Array(DirAccess.get_files_at("res://data/classes"))
	var jobs: Array[Array] = []  # [file, look number or -1]
	for f: String in files:
		if not f.ends_with(".tres"):
			continue
		if only.is_empty() or only.has(f.get_basename()):
			jobs.append([f, -1])
		if (only.is_empty() or only.has("looks")) and f.begins_with("enemy_"):
			for i in (load("res://data/enemies/" + f) as EnemyData).looks.size():
				jobs.append([f, i])
	for id: String in MADE:
		if only.is_empty() or only.has(id):
			jobs.append([id, -1])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "/looks"))
	for job in jobs:
		var f: String = job[0]
		var id := f.get_basename()
		var is_class := id.begins_with("class_")
		var facing := 0.0 if is_class else PI  # enemies look down -Z, a bare character model down +Z
		var e: Node3D
		if is_class:
			e = _class_model(load("res://data/classes/" + f), world)
		elif MADE.has(id):
			e = _made(id)
			e.position = SPOT
			e.rotation.y = facing
			world.add_child(e)
		else:
			var scene_path := _scene_for(id)
			if scene_path == "":
				print("no scene for ", id)
				continue
			e = (load(scene_path) as PackedScene).instantiate()
			e.name = "Portrait"
			e.position = SPOT
			e.rotation.y = facing
			if job[1] >= 0:
				(e as Enemy).net_look = job[1]
			world.add_child(e)
			if job[1] >= 0:
				id = "looks/" + String((e as Enemy).look.id)
		# No thinking: it stays where it is put, in its idle pose, facing the camera.
		e.set_physics_process(false)
		e.set_process(false)
		for k in 45:
			await get_tree().process_frame
		e.global_position = SPOT
		e.rotation.y = facing + float(OS.get_environment("WIKI_TURN") if OS.get_environment("WIKI_TURN") != "" else "0.6")  # fighting stances stand side-on: turn the chest toward the camera
		for k in 3:
			await get_tree().process_frame
		_hide_overlays(world)
		var box := _bounds(e)
		# Some models (the hounds) face the other way: turn them round if the head is away from the camera.
		var head := _head(e)
		# (Setting WIKI_TURN by hand skips this: the Executioner's axe reaches so far forward that it fooled it.)
		if not is_class and OS.get_environment("WIKI_TURN") == "" and head != Vector3.INF and head.z < box.get_center().z - 0.05:
			e.rotation.y += PI
			e.reset_physics_interpolation()
			for k in 3:
				await get_tree().process_frame
			box = _bounds(e)
		var h := box.size.y
		var wide := maxf(box.size.x, box.size.z) > h * 1.15  # hounds and other four-legged things
		var look: Vector3
		var frame_h: float
		if wide:
			look = box.get_center()
			frame_h = maxf(h, maxf(box.size.x, box.size.z) * 0.8) * 1.15
		else:
			# Head and shoulders down to the belt, centred on the head bone (the box's middle can sit
			# off the body when the arms or a cloak reach out).
			var hd := _head(e)
			if hd == Vector3.INF:
				hd = Vector3(box.get_center().x, box.end.y - h * 0.1, box.get_center().z)
			look = Vector3(hd.x, hd.y - h * 0.17, hd.z)
			frame_h = h * 0.78
		# WIKI_ZOOM=1.5 stands further back and aims a little higher (antlers, tall hats).
		var back := float(OS.get_environment("WIKI_ZOOM")) if OS.get_environment("WIKI_ZOOM") != "" else 1.0
		look.y += frame_h * 0.25 * (back - 1.0)
		frame_h *= back
		var dist := (frame_h * 0.5) / tan(deg_to_rad(cam.fov * 0.5))
		cam.global_position = look + Vector3(0.18 * dist, 0.03 * dist, dist)
		cam.look_at(look)
		cam.make_current()
		key.global_position = cam.global_position + Vector3(-1.5, 1.5, 0)
		# Physics interpolation (on project-wide) would otherwise slide the camera over from its last spot.
		cam.reset_physics_interpolation()
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var s := mini(img.get_width(), img.get_height())
		img = img.get_region(Rect2i((img.get_width() - s) / 2, (img.get_height() - s) / 2, s, s))
		var size := 256 if job[1] >= 0 else 384
		if s > size:
			img.resize(size, size, Image.INTERPOLATE_LANCZOS)
		img.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT, id]))
		print("portrait ", id)
		e.queue_free()
		await get_tree().process_frame
	get_tree().quit()


## A class as a new player starts: its base look, starting armor and weapon.
func _class_model(c: ClassData, world: Node) -> Node3D:
	var cm := CharacterModel.new()
	cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	cm.position = SPOT
	world.add_child(cm)
	cm.set_body(false)
	cm.set_outfit(true, false, preload("res://assets/equipment/eq_outcast.gd").look_for(c.id))
	var slots := {ItemData.Slot.HEAD: "head", ItemData.Slot.SHOULDERS: "shoulders", ItemData.Slot.CHEST: "chest",
			ItemData.Slot.HANDS: "hands", ItemData.Slot.LEGS: "legs", ItemData.Slot.FEET: "feet", ItemData.Slot.CLOAK: "cloak"}
	for it in c.starting_items:
		if it.weapon:
			cm.attach_to_hand(it.weapon.visual_scene.instantiate(), "r")
		elif it.shield:
			cm.attach_to_hand(it.shield.visual_scene.instantiate(), "l")
		elif it.model_scene and slots.has(it.slot):
			cm.set_armor(slots[it.slot], it.model_scene)
	cm.play(&"Sword_Idle", 0.0)
	return cm


func _made(id: String) -> Node3D:
	var e: Node3D
	if MADE[id][1] is bool:
		e = (load(MADE[id][0]) as GDScript).new()
		e.setup(MADE[id][1], Rect2(SPOT.x - 9, SPOT.z - 9, 18, 18))
	else:
		e = (load("res://game/enemies/acolyte.tscn") as PackedScene).instantiate()
		e.set_script(load(MADE[id][0]))
		e.half = Vector2(8, 9)
		e.room = SPOT
		e.configure(MADE[id][1])
	e.name = "Portrait"
	return e


func _scene_for(id: String) -> String:
	# The enemy scene whose data is this file (game/enemies/*.tscn point at data/enemies/<id>.tres).
	var want := "res://data/enemies/%s.tres" % id
	for f in DirAccess.get_files_at("res://game/enemies"):
		if f.ends_with(".tscn") and FileAccess.get_file_as_string("res://game/enemies/" + f).contains(want):
			return "res://game/enemies/" + f
	return ""


func _bounds(root: Node3D) -> AABB:
	# The skeleton's bones (plus a margin for flesh and armour) give the body without weapons,
	# trails or stowed gear sticking out.
	var box := AABB()
	var first := true
	for n in root.find_children("*", "Skeleton3D", true, false):
		var sk := n as Skeleton3D
		for b in sk.get_bone_count():
			var pt := sk.global_transform * sk.get_bone_global_pose(b).origin
			if first:
				box = AABB(pt, Vector3.ZERO)
				first = false
			else:
				box = box.expand(pt)
	if not first:
		return box.grow(0.12)
	for n in root.find_children("*", "VisualInstance3D", true, false):
		var vi := n as VisualInstance3D
		if not vi.is_visible_in_tree() or vi is Light3D or vi is GPUParticles3D or vi is CPUParticles3D or vi is Decal:
			continue
		var b := vi.global_transform * vi.get_aabb()
		if b.size.length() > 20.0:  # not a light range or an effect volume
			continue
		box = b if first else box.merge(b)
		first = false
	if first:
		box = AABB(root.global_position + Vector3(-0.5, 0, -0.5), Vector3(1, 2, 1))
	return box


func _head(root: Node3D) -> Vector3:
	for n in root.find_children("*", "Skeleton3D", true, false):
		var sk := n as Skeleton3D
		for b in sk.get_bone_count():
			if sk.get_bone_name(b).to_lower().contains("head"):
				return sk.global_transform * sk.get_bone_global_pose(b).origin
	return Vector3.INF


func _hide_overlays(world: Node) -> void:
	# The HUD and floating name/health labels don't belong in a portrait.
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	for n in world.find_children("*", "Label3D", true, false):
		(n as Label3D).visible = false
	for n in world.find_children("*", "Sprite3D", true, false):
		(n as Sprite3D).visible = false
