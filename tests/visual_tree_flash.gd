extends Node
## Looks for one-frame flashes when trees switch between their detailed and simple
## shapes (the per-tree detail switch in ForestScatter). The camera stands still in the
## woods; the switch is forced back and forth by telling it the camera is here, then far
## away. Each frame right after a switch is compared with the settled picture a few
## frames later: with a still camera they should match, so a big difference is a flash.
## Windowed (needs a GPU):
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_tree_flash
## Add "interp" to turn physics interpolation back on for the forest batches (the old
## behaviour) for an A/B. Frames of the worst switch go to user://tree_flash/.

## Spots in the woods: [x, z, heading in degrees].
const SPOTS := [[120.0, 70.0, 0.0], [90.0, 20.0, 90.0], [-60.0, -60.0, 45.0]]
const SWITCHES := 12

var _forests: Array = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var interp := "interp" in OS.get_cmdline_user_args()
	var tag := "interp" if interp else "fix"
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	Engine.max_fps = 60
	for i in 120:
		await get_tree().process_frame
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	for f in scene.find_children("*", "ForestScatter", true, false):
		if (f.get("_lod") as Array).is_empty():
			continue
		_forests.append(f)
		f.set_process(false)  # this test drives the switch itself
		if interp:
			for c in f.get_children():
				if c is MultiMeshInstance3D:
					c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	print("FLASH %d forests with the detail switch, interpolation %s" % [_forests.size(), "ON (old)" if interp else "off (fix)"])
	DirAccess.make_dir_recursive_absolute("user://tree_flash")
	var worst_all := 0.0
	var noise_all := 0.0
	for si in SPOTS.size():
		var s: Array = SPOTS[si]
		player.global_position = Vector3(s[0], terrain.height_at(s[0], s[1]) + 0.2, s[1])
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		player.camera_rig.yaw = deg_to_rad(s[2])
		player.camera_rig.pitch = deg_to_rad(6.0)
		for i in 90:
			await get_tree().process_frame
		var here := player.global_position
		var worst := 0.0
		# Noise: how much a still picture changes over the same five frames with no switch
		# (the character breathing, wind in the leaves).
		var noise := 0.0
		for k in 4:
			var still: Array[Image] = []
			for i in 6:
				await RenderingServer.frame_post_draw
				still.append(get_viewport().get_texture().get_image())
			noise = maxf(noise, _diff(_lum(still[0]), _lum(still[5])))
		for k in SWITCHES:
			# Even switches: everything near the camera turns detailed; odd: all turns simple.
			var at := Vector2(here.x, here.z) if k % 2 == 0 else Vector2(here.x + 5000.0, here.z)
			await get_tree().process_frame
			for f in _forests:
				for g in f.get("_lod"):
					f.call("_update_lod_group", g, at)
			var shots: Array[Image] = []
			for i in 6:
				await RenderingServer.frame_post_draw
				shots.append(get_viewport().get_texture().get_image())
			var settled := _lum(shots[5])
			var first := maxf(_diff(_lum(shots[0]), settled), _diff(_lum(shots[1]), settled))
			if first > worst:
				worst = first
				for i in 3:
					shots[i].save_jpg("user://tree_flash/%s_spot%d_frame%d.jpg" % [tag, si, i], 0.85)
				shots[5].save_jpg("user://tree_flash/%s_spot%d_settled.jpg" % [tag, si], 0.85)
		print("FLASH spot %d: worst first-frames-vs-settled %.2f, still-picture noise %.2f" % [si, worst, noise])
		worst_all = maxf(worst_all, worst)
		noise_all = maxf(noise_all, noise)
	print("FLASH result: worst %.2f vs noise %.2f -> %s" % [worst_all, noise_all, "FLASHES" if worst_all > noise_all * 2.0 + 1.5 else "no flash"])
	get_tree().quit()


## Grey levels of a 160x90 copy, 0-255.
func _lum(img: Image) -> PackedFloat32Array:
	var s := img.duplicate() as Image
	s.convert(Image.FORMAT_RGB8)
	s.resize(160, 90, Image.INTERPOLATE_BILINEAR)
	var d := s.get_data()
	var out := PackedFloat32Array()
	out.resize(160 * 90)
	for i in out.size():
		out[i] = 0.3 * d[i * 3] + 0.59 * d[i * 3 + 1] + 0.11 * d[i * 3 + 2]
	return out


## Mean absolute grey difference.
func _diff(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var sum := 0.0
	for i in a.size():
		sum += absf(a[i] - b[i])
	return sum / a.size()
