extends "res://tests/watcher_check.gd"
## Pictures of the Watcher in a fight, with the game's own camera and HUD. Not a pass/fail check.
## Run windowed: Godot_console.exe --path . --resolution 1600x900 --script res://tests/run.gd -- visual_watcher_fight
## Pictures: user://shots/fight_<what>.png

func _run() -> void:
	seed(3)
	scene = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(30)
	player = get_tree().get_first_node_in_group(&"player") as Player
	for n in get_tree().get_nodes_in_group(&"enemies"):
		n.queue_free()
	him = load("res://game/enemies/watcher.tscn").instantiate()
	scene.get_node("Enemies").add_child(him)
	await _frames(5)
	var at := player.global_position
	var a := him.data.attacks
	for step in [["watching", -1, 16.0, 40], ["arrow", 5, 12.0, 45], ["fulldraw", 7, 10.0, 80], ["overhead", 2, 3.2, 62], ["redsweep", 4, 3.2, 62], ["leap", 3, 5.5, 60], ["guard", -2, 2.6, 14], ["roll", -3, 3.4, 13], ["heal", -4, 7.0, 70]]:
		him.global_position = at + -player.model.forward() * 0.0 + Vector3(0, 0.1, -step[2])
		player.global_position = at
		player.health = player.max_health()
		player.model.face_instantly(Vector3.FORWARD)
		him.model.face_instantly(Vector3.BACK)
		player.camera_rig.global_rotation.y = 0.0
		him._dodge_left = 0.0
		him.model.set_overlay("")
		him._mind = Watcher.Mind.FIGHT
		var i: int = step[1]
		if i == -1:
			him._reset()
			him._patience = 1000.0
		else:
			him.target = player
			him._met = true
			him.model.sheathe(false)
			him._set_state(Enemy.State.CHASE)
			him._cooldown = 100.0
			if i >= 0:
				him._wield(a[i].projectile_speed > 0.0)
				him.start_attack(i, 1.0)
			elif i == -2:
				him._wield(false)
				him._start_guard()
			elif i == -3:
				him._wield(false)
				him._roll(Vector3.RIGHT, Vector3.BACK)
			else:
				him._mind = Watcher.Mind.HEAL
				him._hurt_mark = 0.0
		await _frames(step[3])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/fight_%s.png" % step[0])
		if step[0] in ["watching", "arrow", "guard", "heal"]:   # and close, from his side
			var near := Camera3D.new()
			scene.add_child(near)
			near.fov = 40.0
			near.look_at_from_position(him.global_position + Vector3(1.9, 1.5, 2.2), him.global_position + Vector3.UP * 1.05)
			near.make_current()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://shots/fight_%s_near.png" % step[0])
			player.camera_rig.camera.make_current()
			near.queue_free()
	get_tree().quit()
