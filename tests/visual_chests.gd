extends Node
## Pictures of the four 12th-century loot chests (game/world/chest_models.gd), closed and open, in the
## combat test arena. Not a pass/fail check. Windowed.
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_chests
## Add "highcrown" or "tithelands" to photograph the real chests where they stand instead (chests_at_*.png).
## Saves user://shots/chests_*.png (%APPDATA%\Godot\app_userdata\Kingdom\shots).

const SPOT := Vector3(0, 0.1, -30)
const NAMES := ["boarded", "dugout", "coffer", "ark"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var args := OS.get_cmdline_user_args().slice(1)
	if not args.is_empty():
		await _in_place(args[0])
		get_tree().quit()
		return
	Net.host_game()
	for i in 90:
		await get_tree().process_frame
	var world := get_tree().current_scene
	var p := get_tree().get_first_node_in_group(&"local_player") as Node3D
	p.global_position = Vector3(0, 0.2, 80)
	var cam := Camera3D.new()
	cam.fov = 34.0
	world.add_child(cam)
	var key := OmniLight3D.new()
	key.light_energy = 3.0
	key.light_color = Color(1.0, 0.86, 0.68)
	key.shadow_enabled = true
	key.omni_range = 12.0
	world.add_child(key)
	for h in world.find_children("*", "CanvasLayer", true, false):
		h.visible = false
	var chests: Array[Node3D] = []
	for k in 4:
		for open in [false, true]:
			var c := LootChest.new()
			c.style = k + 1
			c.position = SPOT + Vector3((k - 1.5) * 1.8, 0, -1.2 if open else 1.2)
			world.add_child(c)
			chests.append(c)
			if open:
				c._show_open()
	for i in 40:
		await get_tree().process_frame
	# The row from the front, high three-quarter.
	_aim(cam, key, SPOT + Vector3(-1.5, 3.2, 6.5), SPOT + Vector3(0, 0.3, 0))
	await _shot("chests_row")
	# Each chest close up, closed then open.
	for k in 4:
		for open in [false, true]:
			var c: Node3D = chests[k * 2 + (1 if open else 0)]
			var at := c.global_position + Vector3(0, 0.35, 0)
			_aim(cam, key, at + Vector3(1.0, 0.9 if open else 0.55, 1.9), at)
			await _shot("chests_%s_%s" % [NAMES[k], "open" if open else "closed"])
	get_tree().quit()


## The chests of a real zone, in its own light, from about where a player opens them.
func _in_place(zone: String) -> void:
	Net.world_scene = "res://levels/%s/%s.tscn" % [zone, zone]
	Net.port = 31500 + zone.length()   # so two zones can be photographed at the same time
	Net.host_game()
	for i in 200:
		await get_tree().process_frame
	var world := get_tree().current_scene
	var p := get_tree().get_first_node_in_group(&"local_player") as Node3D
	var cam := Camera3D.new()
	cam.fov = 50.0
	world.add_child(cam)
	for h in world.find_children("*", "CanvasLayer", true, false):
		h.visible = false
	var n := 0
	for c in get_tree().get_nodes_in_group(&"interactables"):
		if not c is LootChest:
			continue
		var b: Basis = c.global_basis
		p.global_position = c.global_position + b.z * 2.4 + Vector3.UP * 0.1
		p.visible = false
		cam.global_position = c.global_position + b.z * 1.9 + b.x * 0.7 + Vector3.UP * 1.25
		cam.look_at(c.global_position + Vector3.UP * 0.35)
		cam.make_current()
		for i in 30:
			await get_tree().process_frame
		# What the chest costs to draw: graphics time with it and without it.
		var with := await _gpu_ms()
		c.visible = false
		var without := await _gpu_ms()
		c.visible = true
		print("%s style %d: %.2f ms with, %.2f ms without" % [c.chest_name, c.style, with, without])
		await _shot("chests_at_%s_%d" % [zone, n])
		n += 1


func _gpu_ms() -> float:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var sum := 0.0
	for i in 24:
		await get_tree().process_frame
		if i >= 8:
			sum += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	return sum / 16.0


func _aim(cam: Camera3D, key: OmniLight3D, from: Vector3, to: Vector3) -> void:
	cam.global_position = from
	cam.look_at(to)
	cam.make_current()
	key.global_position = from + Vector3(-1.0, 1.0, 0.5)


func _shot(name: String) -> void:
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "user://shots/%s.png" % name
	img.save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))
