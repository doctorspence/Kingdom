extends Node
## Pictures of every hood style (bandit_clothes.gd HOOD_LOOKS) on the player in the leather set, for the
## owner to choose from. Not a pass/fail check. Run windowed:
##   Godot_console.exe --path . --resolution 1600x900 --script res://tests/run.gd -- visual_hoods [shots...]
## Shots: lineup, lineup_back, lineup_side, <style> (close-up, three-quarter), <style>_side.
## Pictures go to user://shots/hoods_<shot>.png

const Mesh_ := preload("res://assets/characters/bandit/bandit_mesh.gd")
const Paint := preload("res://assets/characters/bandit/bandit_paint.gd")
const Body := preload("res://assets/characters/bandit/bandit_body.gd")
const Clothes := preload("res://assets/characters/bandit/bandit_clothes.gd")
const HA := preload("res://assets/characters/hero/hero_armor.gd")
const RIG := "res://assets/characters/mannequin/UAL1_Standard.glb"
const LEATHER := {"chest": "Leather/leather_body", "legs": "Leather/leather_breeches", "feet": "Leather/leather_boots", "hands": "Leather/leather_gloves"}

var world: Node3D
var cam: Camera3D
var hoods := {}   # style -> PackedScene


func _ready() -> void:
	_run.call_deferred()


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
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	floor_.mesh = pm
	world.add_child(floor_)
	cam = Camera3D.new()
	cam.fov = 30
	world.add_child(cam)
	cam.current = true
	_build_hoods()
	var shots: Array = OS.get_cmdline_user_args().slice(1)
	if shots.is_empty():
		shots = ["lineup", "lineup_back", "lineup_side"]
		for s: String in Clothes.HOOD_LOOKS:
			shots.append(s)
			shots.append(s + "_side")
	for shot: String in shots:
		await _take(shot)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/hoods_%s.png" % shot)
		print("saved ", shot)
	get_tree().quit()


## Every style built and painted in memory, as a wearable head-slot scene.
func _build_hoods() -> void:
	var rig: Node = (load(RIG) as PackedScene).instantiate()
	var sk: Skeleton3D = rig.find_children("*", "Skeleton3D", true, false)[0]
	var bones := {}
	var skin := Skin.new()
	for i in sk.get_bone_count():
		bones[sk.get_bone_name(i)] = i
		skin.add_bind(i, sk.get_bone_global_rest(i).affine_inverse())
		skin.set_bind_name(i, sk.get_bone_name(i))
	rig.free()
	for style: String in Clothes.HOOD_LOOKS:
		var m = Mesh_.new()
		m.group = "hood"
		Clothes._hood(m, true, style)
		m.scale_bone("Head", Body.HEAD_PIVOT, Body.HEAD_SCALE)
		m.pack(512)
		# a dark green wool for the comparison, so each shape stands out against the brown leather
		var cols: Dictionary = HA.LEATHER_COLORS.duplicate()
		cols["hood_up"] = Color(0.205, 0.235, 0.140)
		cols["cowl"] = Color(0.190, 0.220, 0.130)
		cols["hood_edge"] = Color(0.130, 0.150, 0.090)
		var img: Image = Paint.bake(m, 512, false, cols, false)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = ImageTexture.create_from_image(img)
		mat.roughness = 0.96
		mat.metallic_specular = 0.08
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var root := Node3D.new()
		var mi := MeshInstance3D.new()
		mi.mesh = m.meshes(512, mat, bones)["hood"]
		mi.skin = skin
		root.add_child(mi)
		mi.owner = root
		var ps := PackedScene.new()
		ps.pack(root)
		root.free()
		hoods[style] = ps


func _clear() -> void:
	for c in world.get_children():
		if c is CharacterModel or c is Label3D:
			c.queue_free()
	await _frames(2)


func _hero(pos: Vector3, style: String, label := true) -> void:
	var cm := CharacterModel.new()
	cm.add_child((load(RIG) as PackedScene).instantiate())
	cm.position = pos
	world.add_child(cm)
	cm.set_body(false)
	cm.set_outfit(true, false)
	for slot in LEATHER:
		cm.set_armor(slot, load("res://assets/equipment/Armor/%s.scn" % LEATHER[slot]))
	cm.set_armor("head", hoods[style])
	cm.play(&"Idle", 0.0)
	await _frames(3)
	cm.seek(0.5)
	cm.set_speed(0.0)
	if label:
		var l := Label3D.new()
		var names: Array = Clothes.HOOD_LOOKS.keys()
		l.text = "%d. %s" % [names.find(style) + 1, style.capitalize()]
		l.font_size = 64
		l.outline_size = 12
		l.pixel_size = 0.002
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = pos + Vector3(0, 2.15, 0)
		world.add_child(l)


func _take(shot: String) -> void:
	await _clear()
	var styles: Array = Clothes.HOOD_LOOKS.keys()
	if shot.begins_with("lineup"):
		var gap := 0.78
		for i in styles.size():
			await _hero(Vector3((i - (styles.size() - 1) * 0.5) * gap, 0, 0), styles[i])
		# turned a little, so the depth of each hood and anything hanging down the back shows
		for c in world.get_children():
			if c is CharacterModel:
				c.rotation_degrees.y = 28.0 if shot != "lineup_back" else -35.0
		var at := Vector3(0, 1.25, 0)
		match shot:
			"lineup":
				cam.fov = 30.0
				cam.look_at_from_position(Vector3(0.8, 1.55, 7.6), at)
			"lineup_back":
				cam.fov = 30.0
				cam.look_at_from_position(Vector3(-0.8, 1.55, -7.6), at)
			"lineup_side":
				# each turned side-on, from the front-left
				for c in world.get_children():
					if c is CharacterModel:
						c.rotation_degrees.y = 90.0
				cam.fov = 30.0
				cam.look_at_from_position(Vector3(0.6, 1.55, 7.6), at)
	else:
		var style := shot.trim_suffix("_side")
		await _hero(Vector3.ZERO, style, false)
		var at := Vector3(0, 1.55, 0)
		cam.fov = 26.0
		if shot.ends_with("_side"):
			cam.look_at_from_position(Vector3(2.2, 1.75, 0.3), at)
		else:
			cam.look_at_from_position(Vector3(0.9, 1.8, 2.0), at)
	await _frames(6)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
