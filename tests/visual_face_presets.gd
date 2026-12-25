extends Node
## A picture of every ready-made face (face_presets.gd) with its name. Windowed:
##   Godot_console --path . --resolution 1920x1080 --script res://tests/run.gd -- visual_face_presets [out dir]
## face_presets_1.png, _2.png ...: ten to a page, on different classes; the names on SLENDER use that body.

const Presets := preload("res://game/characters/faces/face_presets.gd")
const Kit := preload("res://game/characters/faces/face_kit.gd")
const SLENDER := ["Miller's wife", "Marsh widow", "Abbess", "Fishwife", "Wise woman", "Lady-at-arms", "Herb gatherer", "Iron widow", "Camp cook"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[1] if args.size() > 1 else "user://shots"
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.13, 0.115, 0.10)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.72, 0.72, 0.76)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.25
	sun.rotation_degrees = Vector3(-32, -30, 0)
	add_child(sun)
	# each head gets its own small camera, so rows can't overlap
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	add_child(grid)
	var world := get_viewport().world_3d
	for page in ceili(Presets.ALL.size() / 10.0):
		var men := []
		for n in range(page * 10, mini(page * 10 + 10, Presets.ALL.size())):
			var name_: String = Presets.ALL[n][0]
			var slender := name_ in SLENDER
			var cm := CharacterModel.new()
			cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
			add_child(cm)
			cm.position.x = (n % 10) * 6.0
			cm.rotation_degrees.y = 24
			var code := Presets.code(n)
			cm.set_face(code)
			cm.set_body(slender)
			cm.set_outfit(true, slender, ["outcast", "vanguard", "mystic"][n % 3])
			cm.set_tint(Kit.skin_color(code))
			men.append(cm)
			var box := SubViewportContainer.new()
			var vp := SubViewport.new()
			vp.size = Vector2i(384, 540)
			vp.msaa_3d = Viewport.MSAA_4X
			vp.world_3d = world
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			box.add_child(vp)
			grid.add_child(box)
			var cam := Camera3D.new()
			cam.fov = 24
			vp.add_child(cam)
			cam.global_position = Vector3(cm.position.x, 1.58, 1.75)
			cam.make_current()
			var l := Label.new()
			l.text = name_
			l.size = Vector2(384, 40)
			l.position = Vector2(0, 492)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", 28)
			l.add_theme_color_override("font_outline_color", Color.BLACK)
			l.add_theme_constant_override("outline_size", 10)
			vp.add_child(l)
			men.append(box)
		for i in 20:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/face_presets_%d.png" % [out, page + 1])
		print("saved page ", page + 1)
		for m: Node in men:
			m.free()
	get_tree().quit()
