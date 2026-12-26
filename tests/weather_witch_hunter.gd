extends SceneTree
## Buildings of the witch-hunter zone under different weather and times of day.
## Run (opens a window):  godot --path . -s tests/weather_witch_hunter.gd -- <output folder>
## Writes weather_<spot>_<time>_<dry|rain>.png for each spot and look below.

# name, map spot (x, y), look toward (x, y), camera height above ground
const SPOTS := [
	["abbey", [189, 215], [215, 272], 4.0],
	["chapel", [188, 222], [170, 220], 3.5],
	["settlement", [128, 152], [105, 175], 4.0],
	["keep", [288, 298], [310, 320], 5.0],
	["gate", [180, 22], [180, 8], 3.0],
	["ridge", [100, 308], [82, 328], 4.0],
]
# time of day, raining
const LOOKS := [["night", false], ["night", true], ["sunrise", false], ["sunrise", true], ["sunset", false], ["sunset", true]]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var scene: Node3D = load("res://levels/witch_hunter/witch_hunter_walk.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 60:
		await physics_frame
	var camera := Camera3D.new()
	camera.far = 1500.0
	camera.fov = 68.0
	scene.add_child(camera)
	var terrain: Node3D = scene.get_node("WitchHunter/Terrain")
	var zone: Node3D = scene.get_node("Zone")
	var weather: Node3D = scene.get_node("Weather")
	scene.get_node("Hud").visible = false
	weather.hold = true
	for look in LOOKS:
		weather.set_time(look[0])
		weather.raining = look[1]
		weather.strength = 1.0 if look[1] else 0.0
		for spot in SPOTS:
			var from := Vector3(spot[1][0] - 180.0, 0, 180.0 - spot[1][1])
			from.y = maxf(zone.height_at(from.x, from.z), 1.25) + spot[3]
			var to := Vector3(spot[2][0] - 180.0, 0, 180.0 - spot[2][1])
			to.y = zone.height_at(to.x, to.z) + 3.0
			camera.look_at_from_position(from, to)
			camera.make_current()
			terrain.set_camera(camera)
			for i in 100:
				await process_frame
			await RenderingServer.frame_post_draw
			var file := "weather_%s_%s_%s.png" % [spot[0], look[0], "rain" if look[1] else "dry"]
			root.get_texture().get_image().save_png(out.path_join(file))
			print("WEATHER ", file)
	scene.queue_free()
	await process_frame
	quit()
