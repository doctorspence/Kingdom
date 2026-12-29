extends Node
## Pictures of the Gullet's mouth in the quarry, for the art pass of 2026-12-29. Not pass/fail. Windowed, about a minute.
##   Godot --path . --resolution 1600x900 --script res://tests/run.gd -- visual_gullet_mouth [tag=x] [only=ref,close] [time=0.45] [stats]
## `fast`: leaves out the parts of the zone you cannot see from the quarry (use it while working; finish with a full run).
## parts=cliff,portal leaves the other parts of the mouth out. eye=x,z,h look=x,z,h fov=60: one free view, in the mouth's own metres.
## Writes user://shots/gm_<tag>_<name>.png. `stats` also prints draw calls, triangles and frame times for each view.

## name: [world x, z, metres above the ground, look-at x, z, metres above the quarry floor (y 12), fov]
const VIEWS := {
	"ref": [-153.0, -96.0, 2.0, -169.0, -98.6, 3.6, 62.0],       # the owner's picture: cart left, mouth centre-right, cliff above
	"close": [-161.0, -98.0, 1.7, -169.0, -98.0, 2.4, 65.0],     # walking up to it
	"left": [-160.0, -91.5, 1.7, -169.0, -97.0, 2.6, 65.0],
	"right": [-160.0, -104.0, 1.7, -169.0, -97.5, 2.6, 65.0],
	"far": [-138.0, -97.0, 2.0, -169.0, -98.0, 5.0, 65.0],       # from the end of Mill Lane
	"up": [-159.0, -97.0, 1.7, -169.0, -98.0, 9.0, 75.0],        # the cliff over it
	"south": [-162.0, -99.0, 1.8, -150.0, -80.0, 5.0, 75.0],     # standing before the door, looking round: the ladder's wall
	"north": [-162.0, -96.0, 1.8, -152.0, -118.0, 6.0, 75.0],    # the stepped benches with the crane
	"east": [-162.0, -98.0, 1.8, -130.0, -96.0, 3.5, 75.0],      # back to the clearing and the hills
	"out": [-171.0, -98.0, 1.7, -155.0, -98.0, 1.6, 70.0],       # coming back out
}


const FAR := ["Outpost", "ForestFelling", "LoggingCamp", "TitheExtras", "StoneWalls", "EnemySpawns", "SpawnDirector", "Arrivals", "Exits", "StoryProps", "Highcrown", "EnemySleep", "Gullet", "Bluebells", "Foxgloves", "WildGarlic", "Sorrel", "Fungi", "Holly", "Brambles"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var only := PackedStringArray()
	var times: Array[float] = [0.45]
	var tag := "now"
	var stats := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="): only = a.substr(5).split(",")
		if a.begins_with("tag="): tag = a.substr(4)
		if a == "stats": stats = true
		if a.begins_with("time="):
			times.clear()
			for t in a.substr(5).split(","): times.append(t.to_float())
	var views := VIEWS.duplicate()
	var free := {}
	for a: String in OS.get_cmdline_user_args():
		for k in ["eye", "look"]:
			if a.begins_with(k + "="): free[k] = a.substr(k.length() + 1).split_floats(",")
		if a.begins_with("fov="): free["fov"] = a.substr(4).to_float()
	if free.has("eye") and free.has("look"):
		var e: PackedFloat64Array = free.eye
		var l: PackedFloat64Array = free.look
		views = {"free": [-169.0 + e[1], -98.0 - e[0], e[2], -169.0 + l[1], -98.0 - l[0], l[2], free.get("fov", 62.0)]}
	var t0 := Time.get_ticks_msec()
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	if "fast" in OS.get_cmdline_user_args():
		for n: Node in scene.get_children():
			if String(n.name).begins_with("Overhaul") or String(n.name) in FAR:
				n.free()
	get_tree().root.add_child(scene)
	for i in (90 if "fast" in OS.get_cmdline_user_args() else 240):
		await get_tree().process_frame
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var dn := get_tree().get_first_node_in_group(&"day_night")
	var cam := Camera3D.new()
	cam.far = 1500.0
	get_tree().root.add_child(cam)
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	print("loaded in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	for day_time in times:
		if dn: dn.call(&"set_time", day_time)
		for key: String in views:
			if not only.is_empty() and not only.has(key): continue
			var v: Array = views[key]
			var at := Vector3(v[0], 0, v[1])
			var gy := ZoneTerrain.at(get_tree(), at).ground_y(at) if at.x > -169.0 else 12.0
			var pos := Vector3(at.x, gy + v[2], at.z)
			if player:
				player.global_position = Vector3(at.x, gy + 0.3, at.z)
				player.velocity = Vector3.ZERO
				player.reset_physics_interpolation()
			cam.fov = v[6]
			cam.global_position = pos
			cam.look_at(Vector3(v[3], 12.0 + v[5], v[4]))
			var gpu := 0.0
			var cpu := 0.0
			for i in 60:
				cam.make_current()
				_hide(scene, player)
				await get_tree().process_frame
				if i >= 40:
					gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 20.0
					cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) / 20.0
			await RenderingServer.frame_post_draw
			var nm := key if times.size() == 1 else "%s_t%.2f" % [key, day_time]
			get_viewport().get_texture().get_image().save_png("user://shots/gm_%s_%s.png" % [tag, nm])
			if stats:
				print("STATS %s gpu %.2f ms, cpu %.2f ms, draws %d, tris %d" % [nm, gpu, cpu,
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	print("done in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	get_tree().quit()


func _hide(scene: Node, player: Node3D) -> void:
	for h in scene.find_children("Hud", "", true, false):
		if h is CanvasLayer: (h as CanvasLayer).visible = false
	for e in get_tree().get_nodes_in_group(&"enemy") + get_tree().get_nodes_in_group(&"enemies"):
		if e is Node3D: (e as Node3D).visible = false
	if player: player.visible = false
