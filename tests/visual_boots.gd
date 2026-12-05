extends Node
## Pictures of the boot styles (bandit_clothes.gd BOOT_LOOKS) side by side, on bandits that wear each,
## with the player at the end. Not a pass/fail check. Run windowed:
##   Godot_console.exe --path . --resolution 1600x700 --script res://tests/run.gd -- visual_boots [outfits...]
## Pictures go to user://shots/boots_<view>.png (legs front, legs back, full).

const DEFAULT := ["rough", "brute", "marksman", "rogue", "marauder", "captain", "bleacher", "rook"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var world := Node3D.new()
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
	var names: Array = OS.get_cmdline_user_args().slice(1)
	if names.is_empty():
		names = DEFAULT
	var gap := 0.75
	var x0 := -gap * names.size() * 0.5
	var models: Array = []
	for i in names.size():
		var b: Node3D = (load("res://assets/characters/bandit/bandit.tscn") as PackedScene).instantiate()
		b.name = "Boots_" + String(names[i])
		b.set(&"outfit", load("res://assets/characters/bandit/BD_%s.scn" % names[i]))
		b.position = Vector3(x0 + gap * i, 0, 0)
		world.add_child(b)
		models.append(b)
	var hero := CharacterModel.new()
	hero.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	hero.position = Vector3(x0 + gap * names.size(), 0, 0)
	world.add_child(hero)
	hero.set_body(false)
	hero.set_outfit(true, false)
	models.append(hero)
	await _frames(4)
	for m in models:
		(m as CharacterModel).play(&"Idle", 0.0)
	await _frames(3)
	for m in models:
		(m as CharacterModel).seek(0.4)
		(m as CharacterModel).set_speed(0.0)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	var mid := Vector3(x0 + gap * names.size() * 0.5, 0, 0)
	for shot in [["legs", Vector3(0, 0.55, 3.4), 0.32, 34.0], ["legs_back", Vector3(0, 0.55, -3.4), 0.32, 34.0], ["full", Vector3(0, 1.1, 6.6), 0.9, 40.0]]:
		cam.fov = shot[3]
		cam.look_at_from_position(mid + shot[1], mid + Vector3(0, shot[2], 0))
		await _frames(5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/boots_%s.png" % shot[0])
		print("saved ", shot[0])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
