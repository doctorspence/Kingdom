extends Node
## Pictures of the Tithelands' own dirt, roads, cliffs and boulders from fixed views (not a pass/fail check). Windowed.
## visual_tithe_ground <tag> [only=spawn,road...] [rain] [list]. Saves user://shots/tground_<tag>_<view>.png.
## "list" prints where the boulders nearest the start stand.

## name: [camera x, height over the ground, z, looks at x, height, z]
const VIEWS := {
	"spawn": [0.0, 1.7, 122.5, -2.0, 0.6, 112.0],
	"dirt_close": [-1.0, 1.1, 117.0, -1.6, 0.0, 114.6],
	"road": [-0.5, 1.8, 100.0, -1.0, 0.4, 88.0],
	"road_low": [3.5, 0.7, 112.0, 0.0, 0.0, 106.0],
	"camp": [24.0, 2.2, 124.0, 33.0, 0.3, 120.0],
		"cliff": [-46.0, 2.0, -98.0, -46.0, 5.0, -112.0],
	"hill": [-20.0, 3.0, -100.0, -34.0, 2.0, -109.0],
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var args := OS.get_cmdline_user_args().slice(1)
	var tag: String = args[0] if args.size() > 0 else "now"
	var only := PackedStringArray()
	for a in args:
		if a.begins_with("only="):
			only = a.substr(5).split(",")
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	var land_t: SculptedTerrain = scene.get_node("Terrain")
	var dn := scene.get_node("DayNight") as DayNight
	for i in 240:
		await get_tree().process_frame
	var rocks: Array[Transform3D] = []
	for m in scene.get_node("Boulders").find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (m as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			rocks.append((m as Node3D).global_transform * mm.get_instance_transform(i))
	var views := VIEWS.duplicate()
	# The boulders nearest three fixed places, each seen from the south-west.
	var near := {"rock_a": Vector2(0, 100), "rock_b": Vector2(22, 57), "rock_c": Vector2(40, -40), "rock_d": Vector2(-60, 60)}
	for k: String in near:
		rocks.sort_custom(func(a: Transform3D, b: Transform3D) -> bool:
			return Vector2(a.origin.x, a.origin.z).distance_to(near[k]) < Vector2(b.origin.x, b.origin.z).distance_to(near[k]))
		var p := rocks[0].origin
		views[k] = [p.x - 2.2, 1.9, p.z + 2.8, p.x, 0.4, p.z]
		if "list" in args:
			for t in rocks.slice(0, 5):
				print(k, " boulder at ", t.origin.snappedf(0.1))
	print("BOULDERS %d" % rocks.size())
	var cam := Camera3D.new()
	cam.fov = 65.0
	scene.add_child(cam)
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var player := get_tree().get_first_node_in_group(&"player") as Player
	for k: String in views:
		if not only.is_empty() and not k in only:
			continue
		var v: Array = views[k]
		var at := Vector3(v[0], land_t.height_at(v[0], v[2]) + v[1], v[2])
		var to := Vector3(v[3], land_t.height_at(v[3], v[5]) + v[4], v[5])
		# The player stands behind the camera, so the zone draws what is near it.
		var back := at + (at - to).normalized() * 4.0
		player.global_position = Vector3(back.x, land_t.height_at(back.x, back.z) + 0.2, back.z)
		player.velocity = Vector3.ZERO
		player.visible = false
		dn.set_time(0.3)
		dn.set_rain("rain" in args)
		dn.rain_amount = 1.0 if "rain" in args else 0.0
		cam.look_at_from_position(at, to)
		cam.make_current()
		for i in 30:
			await get_tree().process_frame
		cam.make_current()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/tground_%s_%s.png" % [tag, k])
		print("%s: %d fps, %d draw calls, %dk triangles, %d MB textures" % [k, Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576])
	get_tree().quit()
