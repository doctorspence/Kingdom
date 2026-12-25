extends Node
## Pictures of the things wearing the aged oak and iron (tools/paint_aged_textures.gd), where they stand.
## Not a pass/fail check. Windowed.
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_aged highcrown|tithelands
## Saves user://shots/aged_<zone>_<n>.png

const WANT := {"DecorChest": 3, "ShortcutGate": 3, "Barrels": 2, "Crates": 2, "Cart": 3, "Door": 3, "Gate": 3,
		"Table": 2, "Bed": 1, "Rack": 2, "Timber": 3, "Palisade": 2}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var zone: String = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	Net.world_scene = "res://levels/%s/%s.tscn" % [zone, zone]
	Net.port = 31500 + zone.length()
	Net.host_game()
	for i in 240:
		await get_tree().process_frame
	var world := get_tree().current_scene
	var p := get_tree().get_first_node_in_group(&"local_player") as Node3D
	var cam := Camera3D.new()
	cam.fov = 60.0
	world.add_child(cam)
	var fill := OmniLight3D.new()   # a soft fill, so dark rooms can be judged
	fill.light_energy = 1.2
	fill.omni_range = 9.0
	world.add_child(fill)
	for h in world.find_children("*", "CanvasLayer", true, false):
		h.visible = false
	var got := {}
	var seen: Array[Vector3] = []
	var n := 0
	for node in world.find_children("*", "Node3D", true, false):
		if not is_instance_valid(node):
			continue
		var label := String(node.name)
		var s: Script = node.get_script()
		if s:
			label += " " + s.get_global_name()
		for key: String in WANT:
			if not key in label or got.get(key, 0) >= WANT[key]:
				continue
			var c: Node3D = node
			if seen.any(func(q: Vector3) -> bool: return q.distance_to(c.global_position) < 4.0):
				continue
			got[key] = got.get(key, 0) + 1
			seen.append(c.global_position)
			var b := c.global_basis.orthonormalized()
			p.global_position = c.global_position + b.z * 4.0 + Vector3.UP * 0.1
			p.visible = false
			cam.global_position = c.global_position + b.z * 2.8 + b.x * 1.0 + Vector3.UP * 1.7
			cam.look_at(c.global_position + Vector3.UP * 0.6)
			cam.make_current()
			fill.global_position = cam.global_position
			for i in 30:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://shots/aged_%s_%d.png" % [zone, n])
			print(n, " ", label, " ", c.global_position.round())
			n += 1
			break
	get_tree().quit()
