extends Node
## Round 7 QA (qa-engineer). Not a game change; parts picked by name after the check name:
##   Godot --path . --resolution 1600x900 --script res://tests/run.gd -- qa_tithe_r7 lantern [lp:2.0,13]
##   Godot --path . --resolution 1600x900 --script res://tests/run.gd -- qa_tithe_r7 transition
##   Godot --path . --resolution 1600x900 --script res://tests/run.gd -- qa_tithe_r7 trees
##   Godot --headless --path . --script res://tests/run.gd -- qa_tithe_r7 cave
## lantern:    the Gullet at a few dark spots, day, overcast: the belt lantern as it is now (1.5 / 11 m), the round-5
##             values (2.2 / 15 m, the old warmer colour), and, with "lp:<power>,<range>", a proposed cave value.
##             Saves round7_qa_lantern_<spot>_{new,old,prop}.png and prints the mean brightness of the frame and of
##             the enemy's box (0..255). The override is test-side: the lantern node is set after the player's own update.
## transition: overcast -> rain at the bridge by day, a shot every 6 s for 36 s (round7_qa_transition_<s>s.png),
##             and prints the light and fog values each second (are there jumps?).
## trees:      the scattered trees (multimesh instances of Woods / Oaks) within 3.5 m of the bridge-to-mill line, and
##             within 6 m, with their height over the eye line (the sightline finding).
## cave:       the look values (exposure, ambient, fog, brightness, contrast) inside a cave, overcast vs storm. Fails if
##             the storm changes the cave's look (no storm reaches underground).

const OUT := "res://docs/tithelands_overhaul/shots/"
const OLD_POWER := 2.2
const OLD_RANGE := 15.0
const OLD_COLOR := Color(1.0, 0.68, 0.38)
const NEW_COLOR := Color(1.0, 0.74, 0.5)

var failures := 0
var player: Player
var scene: Node
var dn: DayNight
## Lantern override: [power, range, colour] or empty for the game's own values.
var _lamp: Array = []
## Enemies frozen for the lantern shots; kept drawn (another session's idle culling may hide a frozen one).
var _frozen: Array = []


func _ready() -> void:
	process_priority = 1000
	process_physics_priority = 1000
	_run.call_deferred()


func _fail(msg: String) -> void:
	failures += 1
	print("FAIL " + msg)


func _physics_process(_d: float) -> void:
	_apply_lamp()


func _process(_d: float) -> void:
	_apply_lamp()
	if dn:
		dn.set("_weather_timer", 1.0e9)  # no random change while we look


func _apply_lamp() -> void:
	for en: Node in _frozen:
		var m = en.get("model")
		if m != null and (m as Object).has_method("set_idle_culled"):
			m.call("set_idle_culled", false)
	if player != null and _frozen.size() > 0 and player.health < 100.0:
		print("   (the player took %.0f damage here; health topped up)" % (100.0 - player.health))
		player.health = 100.0
	if player == null or _lamp.is_empty():
		return
	var l := player.get_node_or_null("Lantern") as OmniLight3D
	if l == null:
		return
	var glow: float = player.get("_lantern_glow")
	l.light_energy = glow * float(_lamp[0])
	l.omni_range = float(_lamp[1])
	l.light_color = _lamp[2]


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var part := String(args[1]) if args.size() > 1 else "cave"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	scene = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(60)
	player = get_tree().get_first_node_in_group(&"player") as Player
	dn = scene.get_node("DayNight") as DayNight
	var hud := scene.get_node_or_null("Hud")
	if hud:
		hud.set("visible", false)
	match part:
		"lantern":
			await _lantern(args)
		"transition":
			await _transition()
		"trees":
			await _trees()
		"cave":
			await _cave()
	print("QA_R7 %s %s: %d failure(s)" % [part, "PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(failures)


func _settle(state: int) -> void:
	dn.set_weather(state)
	dn.rain_amount = float(DayNight.WEATHER_RAIN_AMOUNT[state])
	dn.storm = 1.0 if state == DayNight.WEATHER_STORM else 0.0
	dn.thin_cloud = 1.0 if state == DayNight.WEATHER_BREAK else 0.0
	dn.set("wet_ground", 1.0 if DayNight.is_wet(state) else 0.0)
	await _frames(20)


# ------------------------------------------------------------------ lantern in the Gullet

func _lantern(args: PackedStringArray) -> void:
	var prop: Array = []
	for a in args:
		if String(a).begins_with("lp:"):
			var v := String(a).substr(3).split(",")
			prop = [float(v[0]), float(v[1]), NEW_COLOR]
	dn.set_time(0.30)
	await _settle(DayNight.WEATHER_OVERCAST)
	var g: Node3D = scene.get_node("Gullet")
	# Enemies inside the Gullet, frozen where they stand so every variant sees the same pose.
	var inside: Array = []
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var en := e as Node3D
		var lp := en.global_position - g.global_position
		if absf(lp.x) < 75.0 and absf(lp.z) < 50.0 and lp.y < 8.0 and lp.y > -6.0:
			inside.append(en)
	print("enemies in the Gullet: %d" % inside.size())
	for en: Node3D in inside:
		print("   %s at local (%.1f, %.1f, %.1f)" % [en.name, (en.global_position - g.global_position).x, (en.global_position - g.global_position).y, (en.global_position - g.global_position).z])
	# name, local position, yaw (deg); or name, "enemy", index: stand 4.5 m from that enemy, facing it.
	var spots: Array = [
		["camp", Vector3(-10, 0.3, -4), -90.0],
		["tunnel", Vector3(-36, 0.3, 25), -90.0],
		["dig", Vector3(34, 0.3, 0), -90.0],
		["chamber", Vector3(10, 0.3, 30), -90.0],
		["hidden", Vector3(-41, 0.3, 4), 90.0],
	]
	# Fight spots: the player 5-6 m from a named enemy, on open floor, facing it.
	var fights := {"fight_hall": ["B03_Hall_Patrol_A", Vector3(-27, 0.3, 24)], "fight_dig": ["B17_Captain", Vector3(43, 0.3, 0.5)]}
	var fight: Node3D = null
	# Freeze every enemy in the zone (not only those inside), so nothing walks in and attacks during the shots.
	for en in get_tree().get_nodes_in_group(&"enemies"):
		en.process_mode = Node.PROCESS_MODE_DISABLED
		_frozen.append(en)
	# "new" is set explicitly too (the game's values, read from the lantern before any override), so a variant
	# never inherits the previous one's range or colour.
	var l0 := player.get_node("Lantern") as OmniLight3D
	var new_power: float = Player.LANTERN_POWER
	print("game lantern: power %.2f range %.1f colour %s" % [new_power, l0.omni_range, l0.light_color])
	var variants: Array = [["new", [new_power, l0.omni_range, l0.light_color]], ["old", [OLD_POWER, OLD_RANGE, OLD_COLOR]]]
	if not prop.is_empty():
		variants.append(["prop", prop])
	var all_spots: Array = spots.duplicate()
	for fname: String in fights:
		all_spots.append([fname, null, 0.0])
	for spot in all_spots:
		var pos: Vector3
		var yaw: float
		if spot[1] == null:
			var fd: Array = fights[spot[0]]
			fight = null
			for en: Node3D in inside:
				if String(en.name).begins_with(fd[0]):
					fight = en
			if fight == null:
				_fail("no enemy %s in the Gullet" % fd[0])
				continue
			var ep := fight.global_position
			pos = g.global_position + (fd[1] as Vector3)
			var dir := ep - pos
			yaw = atan2(-dir.x, -dir.z)
			print("%s: enemy %s, %.1f m from the player" % [spot[0], fight.name, Vector2(ep.x - pos.x, ep.z - pos.z).length()])
		else:
			pos = g.global_position + (spot[1] as Vector3)
			yaw = deg_to_rad(float(spot[2]))
		for v in variants:
			_lamp = v[1]
			player.global_position = pos
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			player.camera_rig.yaw = yaw
			player.camera_rig.pitch = deg_to_rad(-12.0)
			await _frames(150)
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png(ProjectSettings.globalize_path(OUT) + "round7_qa_lantern_%s_%s.png" % [spot[0], v[0]])
			var l := player.get_node("Lantern") as OmniLight3D
			var enemy_lum := -1.0
			if spot[1] == null:
				var cam := get_viewport().get_camera_3d()
				if cam.is_position_behind(fight.global_position):
					print("   (the enemy is behind the camera)")
				var top := cam.unproject_position(fight.global_position + Vector3.UP * 1.9)
				var bot := cam.unproject_position(fight.global_position)
				var hh := absf(bot.y - top.y)
				enemy_lum = _mean(img, Rect2i(int(top.x - hh * 0.25), int(top.y), int(hh * 0.5), int(hh)))
			if player.state == Player.State.DEAD or DayNight.cave < 0.99:
				_fail("%s %s: the player is dead or out of the Gullet (cave %.2f); the shot does not count" % [spot[0], v[0], DayNight.cave])
			print("LANTERN %-8s %-4s energy %.2f range %.1f cave %.2f  frame mean %.1f  floor (lower third) %.1f  enemy box %.1f" % [spot[0], v[0], l.light_energy, l.omni_range, DayNight.cave,
					_mean(img, Rect2i(0, 0, img.get_width(), img.get_height())), _mean(img, Rect2i(0, img.get_height() * 2 / 3, img.get_width(), img.get_height() / 3)), enemy_lum])
	_lamp = []


func _mean(img: Image, r: Rect2i) -> float:
	r = r.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	if r.size.x <= 0 or r.size.y <= 0:
		return -1.0
	var s := 0.0
	var n := 0
	var step := 4
	for y in range(r.position.y, r.end.y, step):
		for x in range(r.position.x, r.end.x, step):
			var c := img.get_pixel(x, y)
			s += (0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b) * 255.0
			n += 1
	return s / maxf(n, 1)


# ------------------------------------------------------------------ transition overcast -> rain

func _transition() -> void:
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	for m in player.find_children("*", "VisualInstance3D", true, false):
		(m as VisualInstance3D).visible = false
	var cam := Camera3D.new()
	cam.far = 400.0
	cam.fov = 70.0
	scene.add_child(cam)
	cam.global_position = Vector3(8.0, terrain.height_at(8.0, 9.0) + 1.7, 9.0)
	cam.look_at(Vector3(-16.0, terrain.height_at(-16.0, 3.0) + 1.5, 3.0))
	cam.make_current()
	player.global_position = Vector3(10.0, terrain.height_at(8.0, 9.0) + 0.2, 9.0)
	dn.set_time(0.30)
	await _settle(DayNight.WEATHER_OVERCAST)
	await _frames(30)
	var sun := scene.get_node("Sun") as DirectionalLight3D
	var env: Environment = (scene.get_node("WorldEnvironment") as WorldEnvironment).environment
	dn.set_weather(DayNight.WEATHER_RAIN)
	var t0 := Time.get_ticks_msec()
	var next_shot := 0
	var next_print := 0
	var prev_lum := -1.0
	var worst_jump := 0.0
	while true:
		var el := (Time.get_ticks_msec() - t0) / 1000.0
		if el >= next_print:
			print("t %4.1f s  rain %.3f  sun %.3f  fog %.5f  exposure %.3f  emitting %s" % [el, dn.rain_amount, sun.light_energy, env.fog_density, env.tonemap_exposure, (dn.get_node("Rain") as GPUParticles3D).emitting])
			next_print += 1
		if el >= next_shot:
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png(ProjectSettings.globalize_path(OUT) + "round7_qa_transition_%02ds.png" % next_shot)
			var lum := _mean(img, Rect2i(0, 0, img.get_width(), img.get_height()))
			if prev_lum >= 0.0:
				worst_jump = maxf(worst_jump, absf(lum - prev_lum))
			print("SHOT %2d s frame mean %.2f" % [next_shot, lum])
			prev_lum = lum
			next_shot += 6
		if el > 36.5:
			break
		await get_tree().process_frame
	print("largest change in frame brightness between shots 6 s apart: %.2f / 255" % worst_jump)


# ------------------------------------------------------------------ trees on the sightline

func _trees() -> void:
	await _frames(240)
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	var mill := scene.get_node("Places/Mill") as Node3D
	var bridge := scene.get_node("Places/Bridge") as Node3D
	var space := scene.get_viewport().get_world_3d().direct_space_state
	var bp := bridge.global_position
	var dh := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(bp.x, 40, bp.z), Vector3(bp.x, -10, bp.z)))
	var deck_y: float = dh.position.y if not dh.is_empty() else terrain.height_at(bp.x, bp.z)
	var eye := Vector3(bp.x, deck_y + 1.7, bp.z)
	var roof := mill.global_position + Vector3(0, 13.4, 0)
	var a := Vector2(eye.x, eye.z)
	var b := Vector2(roof.x, roof.z)
	print("eye %s  roof %s  (%.1f m)" % [eye, roof, a.distance_to(b)])
	for rn in ["Woods", "Oaks"]:
		var r0 := scene.get_node_or_null(rn)
		if r0 == null:
			print("TREES %s: no node" % rn)
			continue
		var pts: Array = []
		_mm_points(r0, pts)
		var n35 := 0
		var n6 := 0
		var seen := {}
		for p3: Vector3 in pts:
			var key := Vector2i(roundi(p3.x * 4.0), roundi(p3.z * 4.0))
			if seen.has(key):
				continue  # the near and far batches of one tree
			seen[key] = true
			var p := Vector2(p3.x, p3.z)
			var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
			var d := p.distance_to(a.lerp(b, t))
			if d < 6.0:
				n6 += 1
				var line_y := eye.lerp(roof, t).y
				var gy := terrain.height_at(p.x, p.y)
				if d < 3.5:
					n35 += 1
				print("   %s tree (%.1f, %.1f) %.1f m off the line, %.0f m from the bridge; ground %.1f, eye line %.1f%s" % [rn, p.x, p.y, d, t * (b - a).length(), gy, line_y, "  (under 3.5 m)" if d < 3.5 else ""])
		print("TREES %s: %d trees (multimesh points, deduplicated); %d within 3.5 m of the line, %d within 6 m" % [rn, seen.size(), n35, n6])


func _mm_points(root: Node, out: Array) -> void:
	for c in root.get_children():
		if c is MultiMeshInstance3D:
			var mm := (c as MultiMeshInstance3D).multimesh
			if mm:
				var gt := (c as Node3D).global_transform
				var n := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
				for i in n:
					out.append(gt * mm.get_instance_transform(i).origin)
		elif c is MeshInstance3D:
			out.append((c as Node3D).global_position)
		_mm_points(c, out)


# ------------------------------------------------------------------ the cave in a storm

func _cave() -> void:
	var env: Environment = (scene.get_node("WorldEnvironment") as WorldEnvironment).environment
	var sun := scene.get_node("Sun") as DirectionalLight3D
	dn.set_time(0.30)
	var cam := get_viewport().get_camera_3d()
	DayNight.indoor_boxes.append([AABB(cam.global_position - Vector3.ONE * 6.0, Vector3.ONE * 12.0), 1.0])
	var looks := {}
	for s in [DayNight.WEATHER_OVERCAST, DayNight.WEATHER_STORM, DayNight.WEATHER_BREAK]:
		await _settle(s)
		await _frames(240)
		looks[s] = [env.tonemap_exposure, env.ambient_light_energy, env.fog_density, env.volumetric_fog_density, env.adjustment_brightness, env.adjustment_contrast, sun.light_energy, (dn.get_node("Rain") as GPUParticles3D).emitting]
		print("CAVE %-8s cave %.2f exposure %.4f ambient %.4f fog %.5f vol %.5f brightness %.3f contrast %.3f sun %.3f rain %s" % [DayNight.WEATHER_NAMES[s], DayNight.cave,
				looks[s][0], looks[s][1], looks[s][2], looks[s][3], looks[s][4], looks[s][5], looks[s][6], looks[s][7]])
	DayNight.indoor_boxes.clear()
	var o: Array = looks[DayNight.WEATHER_OVERCAST]
	for s in [DayNight.WEATHER_STORM, DayNight.WEATHER_BREAK]:
		var w: Array = looks[s]
		var names := ["exposure", "ambient", "fog", "vol fog", "brightness", "contrast", "sun"]
		for i in names.size():
			if not is_equal_approx(float(o[i]), float(w[i])):
				_fail("in a cave the %s differs in the %s: %.4f vs %.4f overcast (%+.1f %%)" % [names[i], DayNight.WEATHER_NAMES[s], float(w[i]), float(o[i]), 100.0 * (float(w[i]) / maxf(float(o[i]), 1e-6) - 1.0)])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
