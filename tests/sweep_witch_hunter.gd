extends SceneTree
## Systematic visual sweep of the witch-hunter zone, written as 2x2 contact sheets.
##   grid:      a camera spot every STEP metres over the map at eye height, 4 headings each
##   buildings: every building from 3 sides plus a close look into each walk-through doorway
## Run (opens a window):
##   godot --path . --resolution 1600x900 -s tests/sweep_witch_hunter.gd -- <out folder> grid|buildings [time] [rain]
## time = night (default), dusk or day; rain = rain to make it rain.
## Prints SWEEP lines with the frame rate of every view, and the slowest views at the end.

const STEP := 40.0
const EYE := 1.7

var camera: Camera3D
var terrain: Node3D
var zone: Node3D
var out := ""
var rates := []        # [fps, label]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	var mode: String = args[1] if args.size() > 1 else "grid"
	var start := Time.get_ticks_msec()
	var scene: Node3D = load("res://levels/witch_hunter/witch_hunter_walk.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	print("SWEEP load %.1f s" % ((Time.get_ticks_msec() - start) / 1000.0))
	for i in 60:
		await physics_frame
	camera = Camera3D.new()
	camera.far = 1500.0
	camera.fov = 68.0
	scene.add_child(camera)
	terrain = scene.get_node("WitchHunter/Terrain")
	zone = scene.get_node("Zone")
	scene.get_node("Hud").visible = false
	var player := get_first_node_in_group(&"local_player") as Node3D
	if player:
		player.visible = false
	var weather: Node = scene.get_node_or_null("Weather")
	if weather:
		weather.set("hold", true)
		weather.call("set_time", args[2] if args.size() > 2 else "night")
		var wet := args.size() > 3 and args[3] == "rain"
		weather.set("raining", wet)
		weather.set("strength", 1.0 if wet else 0.0)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if mode == "grid":
		await _grid()
	else:
		await _buildings(scene)
	rates.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for r in rates.slice(0, 12):
		print("SWEEP slowest %.0f fps  %s" % r)
	scene.queue_free()
	await process_frame
	quit()


func _ground(x: float, y: float) -> float:
	return maxf(zone.height_at(x - 180.0, 180.0 - y), 1.25)


## One view: camera at map (x, y) h metres above the ground, looking at map (lx, ly, lh above ground).
func _view(label: String, x: float, y: float, h: float, lx: float, ly: float, lh: float) -> Image:
	var from := Vector3(x - 180.0, _ground(x, y) + h, 180.0 - y)
	var to := Vector3(lx - 180.0, _ground(lx, ly) + lh, 180.0 - ly)
	if from.distance_to(to) < 0.1:
		to += Vector3(0, 0, -1)
	camera.look_at_from_position(from, to)
	camera.make_current()
	terrain.call("set_camera", camera)
	for i in 40:
		await process_frame
	var time := Time.get_ticks_usec()
	for i in 30:
		await process_frame
	var fps := 30.0 / ((Time.get_ticks_usec() - time) / 1000000.0)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	rates.append([fps, label])
	print("SWEEP %-28s %4.0f fps %5d draws" % [label, fps, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	return img


## 2x2 sheet of four views, each at half size, with no labels (the file name says it).
func _sheet(name_: String, images: Array) -> void:
	var w := 800
	var h := 450
	var sheet := Image.create(w * 2, h * 2, false, Image.FORMAT_RGB8)
	for i in images.size():
		var img: Image = images[i]
		img.convert(Image.FORMAT_RGB8)
		img.resize(w, h, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(img, Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
	sheet.save_png(out.path_join(name_ + ".png"))


func _grid() -> void:
	var y := STEP * 0.5
	while y < 360.0:
		var x := STEP * 0.5
		while x < 360.0:
			var images := []
			for k in 4:
				var a := k * PI * 0.5
				var label := "grid_%03d_%03d_%s" % [x, y, ["N", "E", "S", "W"][k]]
				images.append(await _view(label, x, y, EYE, x + sin(a) * 20.0, y + cos(a) * 20.0, EYE * 0.8))
			_sheet("grid_%03d_%03d" % [x, y], images)
			x += STEP
		y += STEP


func _buildings(scene: Node3D) -> void:
	var nature := scene.get_node("WitchHunter/Nature")
	var kit: RefCounted = nature.get("_buildings")
	var sites: Array = kit.get("sites")
	var doorways: Array = kit.get("doorways")
	for overlap in kit.get("hole_overlaps"):
		print("SWEEP hole overlap: ", overlap)
	print("SWEEP %d buildings, %d walk-through doorways" % [sites.size(), doorways.size()])
	for s: Array in sites:
		var name_: String = s[0]
		var cx: float = s[1]
		var cy: float = s[2]
		var yaw := deg_to_rad(float(s[3]))
		var r := maxf(float(s[4]), float(s[5])) * 0.75 + 6.0
		var safe := name_.to_lower().replace(" ", "_").replace("'", "")
		var images := []
		# front (local +z faces map south at yaw 0, turned clockwise by yaw), then the two back corners
		for k in 3:
			var a: float = yaw + [0.0, PI * 0.75, -PI * 0.75][k]
			var dx := -sin(a) * r
			var dy := -cos(a) * r
			images.append(await _view("%s_%d" % [safe, k], cx + dx, cy + dy, 3.0, cx, cy, 2.0))
		var mine := doorways.filter(func(d: Array) -> bool: return d[0] == name_)
		if mine.is_empty():
			images.append(await _view("%s_top" % safe, cx - sin(yaw) * r * 0.6, cy - cos(yaw) * r * 0.6, r * 0.9, cx, cy, 0.0))
		else:
			images.append(await _door(safe + "_door0", mine[0]))
		_sheet("bld_" + safe, images)
		if mine.size() > 1:
			var more := []
			for i in range(1, mine.size()):
				more.append(await _door("%s_door%d" % [safe, i], mine[i]))
				if more.size() == 4:
					_sheet("bld_%s_doors%d" % [safe, i], more)
					more = []
			if more.size() > 0:
				_sheet("bld_%s_doors" % safe, more)


## Stand 2.5 m in front of a doorway (on the side the camera is not inside the wall) and look through.
func _door(label: String, d: Array) -> Image:
	var c: Vector3 = d[1]
	var n: Vector3 = d[2]
	var mx := c.x + 180.0
	var my := 180.0 - c.z
	# pick the side that is more open (lower ground difference) for the camera
	var side := 1.0
	var p1 := c + n * 2.5
	var p2 := c - n * 2.5
	if absf(_ground(p2.x + 180.0, 180.0 - p2.z) - c.y) < absf(_ground(p1.x + 180.0, 180.0 - p1.z) - c.y):
		side = -1.0
	var p := c + n * 2.5 * side
	var from := Vector3(p.x, c.y + 1.6, p.z)
	var to := Vector3(c.x - n.x * side * 3.0, c.y + 1.3, c.z - n.z * side * 3.0)
	camera.look_at_from_position(from, to)
	camera.make_current()
	terrain.call("set_camera", camera)
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	print("SWEEP %-28s door at map (%.1f, %.1f)" % [label, mx, my])
	return root.get_texture().get_image()
