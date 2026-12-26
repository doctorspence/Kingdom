extends Node
## Close-ups of the Headsman's hands on his axe, resting and through his attacks, in plain light.
##   Godot_console --path . --script res://tests/run.gd -- visual_headsman_grip <folder>

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(900, 900)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.48, 0.52)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.84, 0.9)
	env.environment.ambient_light_energy = 0.9
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.4
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 34
	cam.current = true
	var e: Node = load("res://game/enemies/headsman.tscn").instantiate()
	var data: EnemyData = e.get(&"data")
	var vis: CharacterModel = e.get_node(^"Visual")
	vis.owner = null
	e.remove_child(vis)
	e.free()
	add_child(vis)
	vis.attach_to_hand(data.weapon_scene.instantiate(), "r")
	# standing alone he counts as calm only in his idle clip
	vis.play(&"Idle", 0.0)
	await get_tree().create_timer(1.0).timeout
	# the axe alone, turned like the owner's picture
	vis.visible = false
	var axe: Node3D = data.weapon_scene.instantiate()
	add_child(axe)
	axe.rotation.z = -deg_to_rad(27.1)
	cam.fov = 14
	cam.look_at_from_position(Vector3(0.32, 0.42, 7.0), Vector3(0.32, 0.42, 0))
	await _shot(out, "axe")
	axe.queue_free()
	vis.visible = true
	# framed like the owner's engraving: straight on, long lens, head to thighs
	cam.fov = 14
	cam.look_at_from_position(Vector3(0, 1.45, 6.0), Vector3(-0.12, 1.38, 0))
	await _shot(out, "ref_match")
	cam.look_at_from_position(Vector3(0, 1.75, 2.6), Vector3(0, 1.72, 0))
	await _shot(out, "hood_front")
	cam.look_at_from_position(Vector3(2.6, 1.75, 0.3), Vector3(0, 1.72, 0))
	await _shot(out, "hood_side")
	cam.fov = 26
	cam.look_at_from_position(Vector3(1.1, 1.75, 1.9), Vector3(0.22, 1.42, 0))
	await _shot(out, "shoulder")
	cam.look_at_from_position(Vector3(1.6, 1.6, -3.6), Vector3(0, 1.15, 0))
	await _shot(out, "back")
	cam.fov = 34
	cam.look_at_from_position(Vector3(0, 1.3, 4.0), Vector3(-0.2, 0.9, 0))
	await _shot(out, "rest_full")
	cam.look_at_from_position(Vector3(0.45, 1.6, 1.4), Vector3(-0.05, 1.2, 0.2))
	await _shot(out, "rest_hands")
	cam.look_at_from_position(Vector3(-1.2, 1.5, 0.8), Vector3(-0.05, 1.2, 0.25))
	await _shot(out, "rest_hands_side")
	cam.fov = 26
	cam.look_at_from_position(Vector3(0.7, 0.8, 2.6), Vector3(0.0, 0.42, 0))
	await _shot(out, "legs")
	cam.fov = 34
	var n := 0
	for a: AttackData in data.attacks:
		for t: float in [a.windup_until, a.hit_start, a.hit_end]:
			vis.play(a.anim, 0.0)
			vis.seek(t)
			vis.set_speed(0.0)
			await get_tree().create_timer(0.25).timeout
			cam.fov = 50
			cam.look_at_from_position(Vector3(1.4, 1.8, 3.4), Vector3(0, 1.15, 0))
			await _shot(out, "swing_%d" % n)
			n += 1
		# the blade is on one side only: does the sharp side lead? (1 = straight on, -1 = backwards)
		var lead := []
		var was := Vector3.ZERO
		for k in 9:
			vis.seek(lerpf(a.windup_until, a.hit_end, k / 8.0))
			await get_tree().process_frame
			await get_tree().process_frame
			var held: Transform3D = vis.call(&"carried_axe").global_transform
			var now := held * Vector3(0.41, 0.94, 0)
			if k > 0:
				lead.append("%.2f@%.2f" % [(now - was).normalized().dot(held.basis.x.normalized()), (now - was).length()])
			was = now
		print("EDGE ", a.anim, " ", lead)
	get_tree().quit()


func _shot(out: String, name_: String) -> void:
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name_ + ".png"))
