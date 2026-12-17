extends Node
## Pictures of the White Knights' looks (not a pass/fail check). Windowed:
##   Godot_console --path . --resolution 1800x800 --script res://tests/run.gd -- visual_wk_looks <out dir> [shots...]
## Shots: lineup, lineup_back, heads, walk, swing; or <look>:<degrees>, <look>:<degrees>:head.

const LOOKS := ["white_knight", "plate", "brigandine", "checker", "brown", "sergeant", "kettle", "mantle", "levy"]
const DIR := "res://assets/characters/white_knight/"

var world: Node3D
var cam: Camera3D
var men: Array[Node3D] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[1] if args.size() > 1 else "user://shots/wk_looks"
	DirAccess.make_dir_recursive_absolute(out)
	var shots: Array = args.slice(2) if args.size() > 2 else ["lineup", "lineup_back", "heads", "walk", "swing"]
	_stage()
	for i in LOOKS.size():
		var m: Node3D = (load(DIR + "white_knight.tscn") as PackedScene).instantiate()
		m.position = Vector3((i - (LOOKS.size() - 1) * 0.5) * 1.05, 0, 0)
		world.add_child(m)
		if i > 0:
			m.call(&"set_armor", "white_knight", load(DIR + "WK_%s.scn" % LOOKS[i]))
		men.append(m)
	await _frames(10)
	for s: String in shots:
		for m in men:
			m.visible = true
			m.rotation.y = 0.0
			_pose(m, &"Idle", 0.5)
		_aim(Vector3(0, 1.25, 12.0), Vector3(0, 0.97, 0), 22.0)
		match s:
			"lineup":
				pass
			"lineup_back":
				for m in men:
					m.rotation.y = PI
			"heads":
				_aim(Vector3(0, 1.75, 12.0), Vector3(0, 1.45, 0), 20.0)
			"walk":
				for i in men.size():
					_pose(men[i], &"Jog_Fwd", 0.1 + 0.07 * i)
					men[i].rotation.y = deg_to_rad(40.0)
			"swing":
				for i in men.size():
					_pose(men[i], &"ual2/Sword_Regular_Combo", 0.1 + 0.16 * i)
			_:
				var i := LOOKS.find(s.get_slice(":", 0))
				for m in men:
					m.visible = m == men[i]
				men[i].rotation.y = deg_to_rad(float(s.get_slice(":", 1)))
				var x := men[i].position.x
				if s.get_slice_count(":") > 2:
					_aim(Vector3(x, 1.75, 1.6), Vector3(x, 1.62, 0), 24.0)
				else:
					_aim(Vector3(x, 1.2, 4.0), Vector3(x, 0.96, 0), 30.0)
		await _frames(10)
		get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, s.replace(":", "_")])
		print("saved ", s)
	get_tree().quit()


func _aim(from: Vector3, to: Vector3, fov: float) -> void:
	cam.global_position = from
	cam.look_at(to)
	cam.fov = fov


func _pose(b: Node3D, anim: StringName, at: float) -> void:
	b.call(&"play", anim, 0.0, 1.0, true)
	b.call(&"seek", at)
	b.call(&"set_speed", 0.0)


func _stage() -> void:
	world = Node3D.new()
	get_tree().root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.36, 0.37, 0.38)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.74, 0.80)
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	world.add_child(env)
	for l in [[Vector3(-42, 28, 0), 1.5, true], [Vector3(-20, -60, 0), 0.5, false], [Vector3(-25, 200, 0), 0.6, false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		sun.shadow_enabled = l[2]
		world.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.3, 0.3, 0.29)
	ground.material_override = gm
	world.add_child(ground)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.current = true


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
