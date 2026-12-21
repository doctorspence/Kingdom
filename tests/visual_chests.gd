extends Node
## Pictures of the four 12th-century loot chests (game/world/chest_models.gd), closed and open, in the
## combat test arena. Not a pass/fail check. Windowed.
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_chests
## Saves user://shots/chests_*.png (%APPDATA%\Godot\app_userdata\Kingdom\shots).

const SPOT := Vector3(0, 0.1, -30)
const NAMES := ["boarded", "dugout", "coffer", "ark"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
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
	key.light_energy = 1.6
	key.omni_range = 12.0
	world.add_child(key)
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
