extends Node
## Pictures: the oddest face-kit heads under each hood and hat, broad then slender. Nothing may poke through.
##   Godot_console --path . --resolution 1920x1000 --script res://tests/run.gd -- visual_face_hoods [out dir]

const Kit := preload("res://game/characters/faces/face_kit.gd")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[1] if args.size() > 1 else "user://shots"
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.25, 0.26, 0.27)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	add_child(sun)
	var faces := [{"shape": 8, "ears": 1, "hair": 9}, {"shape": 3, "beard": 6, "nose": 1}, {"shape": 2, "hair": 6, "brow": 2, "skin": 3}]
	for row in 2:
		var x := -2.0
		for hat in ["Leather/leather_hood", "Mystic/mystic_hood", "Mystic/mystic_hat"]:
			for f: Dictionary in faces:
				var cm := CharacterModel.new()
				cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
				add_child(cm)
				cm.position = Vector3(x, -row * 1.0, -row * 0.9)
				cm.position.y = 0.62 * (1 - row)
				cm.rotation_degrees.y = 25
				var c := Kit.default_choice()
				c.merge(f, true)
				cm.set_face(Kit.encode(c))
				cm.set_body(row == 1)
				cm.set_outfit(true, row == 1, "outcast")
				cm.set_tint(Kit.skin_color(Kit.encode(c)))
				cm.set_armor("head", load("res://assets/equipment/Armor/%s%s.scn" % [hat, "_f" if row == 1 else ""]))
				cm.visible = true
				cm.set_meta("row", row)
				x += 0.5
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	cam.fov = 26
	for row in 2:
		for n in get_children():
			if n is CharacterModel:
				n.visible = n.get_meta("row") == row
				n.position.y = 0
				n.position.z = 0
		cam.position = Vector3(0, 1.68, 5.4)
		for i in 15:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/face_hoods_%d.png" % [out, row])
	get_tree().quit()
