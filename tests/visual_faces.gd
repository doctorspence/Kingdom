extends Node
## Pictures of the face-kit heads in the game (not a pass/fail check). Windowed:
##   Godot_console --path . --resolution 1920x600 --script res://tests/run.gd -- visual_faces [out dir]
## faces_bandits_<outfit>.png: every baked face of each kind of bandit, close up. faces_band.png: a mixed
## group from the fighting camera's distance.

const Faces := preload("res://game/characters/faces/bandit_faces.gd")
const SCENES := {"rough": "sword", "marksman": "archer", "brute": "pick", "rogue": "lookout", "captain": "captain", "rook": "rook"}

var stage: Node3D
var cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[1] if args.size() > 1 else "user://shots"
	DirAccess.make_dir_recursive_absolute(out)
	stage = Node3D.new()
	get_tree().root.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.17, 0.18, 0.18)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.66, 0.72)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.3
	sun.rotation_degrees = Vector3(-35, -35, 0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	cam = Camera3D.new()
	stage.add_child(cam)
	cam.make_current()
	for kind: String in SCENES:
		var n: int = Faces.KINDS[kind].count
		var made := []
		for i in n:
			made.append(_bandit(kind, i, Vector3((i - (n - 1) * 0.5) * 0.40, 0, 0), 22.0))
		cam.fov = 24.0
		cam.position = Vector3(0, 1.60, maxf(1.5, n * 0.42 / 3.2 / (2.0 * tan(deg_to_rad(12.0))) + 0.2))
		cam.rotation = Vector3.ZERO
		await _shot("%s/faces_bandits_%s.png" % [out, kind])
		for b in made:
			b.queue_free()
		await get_tree().process_frame
	var i := 0
	for q in [["rough", 0, -2.2, 0], ["brute", 1, -1.1, -0.6], ["marksman", 2, 0.0, 0.1], ["rough", 4, 1.1, -0.5], ["rogue", 1, 2.1, 0], ["captain", 0, 3.1, -0.6]]:
		_bandit(q[0], q[1], Vector3(q[2], 0, q[3]), 10.0 - i * 6.0)
		i += 1
	cam.fov = 50.0
	cam.position = Vector3(0.4, 1.9, 4.6)
	cam.rotation_degrees = Vector3(-9, 0, 0)
	await _shot(out + "/faces_band.png")
	get_tree().quit()


## Enemies pick their face by name, so try names until one gives the face we want.
func _bandit(kind: String, face: int, at: Vector3, yaw: float) -> Node3D:
	var holder := Node3D.new()
	var k := 0
	while posmod(("B%d" % k).hash() / 7, int(Faces.KINDS[kind].count)) != face:
		k += 1
	holder.name = "B%d" % k
	var group := Node3D.new()   # keeps the names unique
	stage.add_child(group)
	group.position = at
	group.rotation_degrees.y = yaw
	group.add_child(holder)
	var enemy: Node = load("res://game/enemies/bandit_%s.tscn" % SCENES[kind]).instantiate()
	var model := enemy.get_node("Visual") if enemy.has_node("Visual") else enemy.find_children("*", "CharacterModel", true, false)[0]
	model.get_parent().remove_child(model)
	model.owner = null
	holder.add_child(model)
	enemy.free()
	model.play(&"Idle", 0.0)
	return group


func _shot(path: String) -> void:
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
