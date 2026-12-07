extends Node
## World terrain inspection (docs/world_bible/TERRAIN_INSPECTION.md). Not a pass/fail check, changes nothing.
## Loads the open world (levels/realm/realm.tscn) with every zone pinned, then:
##   survey  - samples each zone's ground every 2 m and writes user://shots/terrain_<zone>_slope.png
##             (hillshade tinted by slope, 5 m contours), terrain_<zone>_relief.png (height range within
##             a 40 m square: how "hilly" a spot feels) and terrain_stats.txt.
##   shots   - saves user://shots/wt_<name>.png from the viewpoints in SPOTS.
##   Godot --path . --resolution 1600x900 --script res://tests/run.gd -- visual_world_terrain [survey] [shots] [clear] [only=a,b] [time=0.42]
##   clear: inspection only, thins the fog and hides the mist banks so the land shapes read (saved as wt_<name>_clear.png).
##   Without it the shots are as played.
## Spot: [name, x, z (realm metres), h, yaw, pitch]. h > 0: metres above the ground; h <= 0: absolute
## world height -h. yaw: 0 = north (-z), 90 = west, -90 = east, 180 = south. Pitch in degrees.

const ZONES := {"tithelands": "Tithelands", "highcrown": "Highcrown", "sallow_mire": "SallowMire"}
const STEP := 2.0

const SPOTS := [
	# --- Tithelands (zone 1, realm origin) ---
	["t01_green_north", -4.0, 118.0, 1.8, 0.0, -2.0],
	["t02_bridge_low", 2.0, 18.0, 1.8, 0.0, 0.0],
	["t04_crag_summit_north", 112.0, 26.0, 9.0, 10.0, -8.0],
	["t05_overlook_east", -152.0, 16.0, 1.8, -80.0, -8.0],
	["t06_scarp_top_east", -160.0, -75.0, 1.8, -60.0, -8.0],
	["t07_south_ridge_north", 30.0, 165.0, 1.8, 0.0, -4.0],
	["t08_east_woods_ridge", 160.0, 40.0, 1.8, 100.0, -5.0],
	["t09_ford_flat", 30.0, -30.0, 1.8, -10.0, 0.0],
	["t10_mill_lane_flat", -60.0, 80.0, 1.8, -30.0, 0.0],
	["t11_village_aerial", 0.0, 230.0, -60.0, 0.0, -18.0],
	["t12_zone_aerial_north", 0.0, 260.0, -140.0, 0.0, -32.0],
	# --- The Gullet's surface: the quarry and the scarp above it ---
	["g01_quarry_floor_west", -138.0, -96.0, 1.8, 88.0, 4.0],
	["g02_quarry_rim_down", -150.0, -126.0, -42.0, 180.0, -38.0],
	["g03_quarry_ramp_top", -133.0, -114.0, 1.8, 80.0, -10.0],
	["g04_clearing_to_scarp", -122.0, -78.0, 1.8, 60.0, 2.0],
	["g05_quarry_aerial", -90.0, -60.0, -55.0, 60.0, -24.0],
	# --- White Knights Outpost (north end of zone 1) ---
	["o01_gap_to_outpost", 0.0, -95.0, 1.8, 0.0, 1.0],
	["o02_outpost_street", 0.0, -150.0, 1.8, 0.0, 2.0],
	["o03_outpost_back_south", 0.0, -178.0, 1.8, 180.0, -2.0],
	["o04_gap_hill_west", -40.0, -118.0, -45.0, -10.0, -15.0],
	["o05_outpost_aerial", 70.0, -60.0, -75.0, 40.0, -25.0],
	# --- Highcrown (zone 2, realm z - 412) and the Keep ---
	["h01_camp_to_castle", 0.0, -205.0, 1.8, 0.0, 4.0],
	["h02_west_hill_to_keep", -185.0, -440.0, 1.8, -70.0, 2.0],
	["h03_gorge_floor_north", 152.0, -330.0, 1.8, 0.0, 6.0],
	["h04_keep_roof_south", 0.0, -482.0, -90.0, 180.0, -20.0],
	["h05_keep_roof_north", 0.0, -511.0, -90.0, 0.0, -20.0],
	["h06_bailey_to_keep", 0.0, -430.0, 1.8, 0.0, 8.0],
	["h07_highcrown_aerial", -10.0, -150.0, -120.0, 0.0, -22.0],
	["h08_postern_down_mire", 36.0, -625.0, 1.8, 0.0, -6.0],
	# --- Sallow Mire (zone 3), looking back up ---
	["m01_stair_foot_back", 36.0, -742.0, 1.8, 180.0, 6.0],
	["m02_mire_aerial", 36.0, -1000.0, -170.0, 180.0, -18.0],
	# --- P1 overlooks (TERRAIN_IMPROVEMENT_PLAN.md), standing at each one ---
	["p1_scarp_overlook", -152.0, 16.0, 1.8, -60.0, -6.0],
	["p1_crag_tower_north", 105.0, 26.0, 13.0, 15.0, -6.0],
	["p1_crag_tower_west", 105.0, 26.0, 13.0, 90.0, -8.0],
	["p1_gap_hill_south", -40.0, -118.0, 1.8, 180.0, -6.0],
	["p1_gap_hill_north", -40.0, -118.0, 1.8, 0.0, -4.0],
	["p1_chapel_north", -48.0, 148.0, 1.8, 0.0, -4.0],
	["p1_quarry_rim_down", -150.0, -121.0, 1.8, 180.0, -32.0],
	["p1_quarry_rim_east", -150.0, -121.0, 1.8, -110.0, -6.0],
	["p1_postern_top", 36.0, -640.0, 1.8, 0.0, -10.0],
	# Relief pass (TERRAIN_IMPROVEMENT_PLAN.md P4): the river between low cliffs, and the valley from above.
	["r01_river_cliffs_west", -55.0, -28.0, 1.8, 150.0, -18.0],
	["r02_river_cliffs_east", 70.0, -21.0, 1.8, 180.0, -20.0],
	["r03_river_aerial", -40.0, 50.0, -42.0, 0.0, -32.0],
	["r04_valley_from_south", 0.0, 140.0, 1.8, 0.0, -3.0],
	["r05_mill_weir", -80.0, 12.0, 1.8, 70.0, -8.0],
	["r06_gap_hills_from_tithe_barn", 20.0, -40.0, 1.8, 10.0, 6.0],
]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var args := OS.get_cmdline_user_args()
	var do_survey := args.has("survey")
	var do_shots := args.has("shots") or not do_survey
	var only := PackedStringArray()
	var day_time := 0.42
	for a in args:
		if String(a).begins_with("only="):
			only = String(a).substr(5).split(",")
		if String(a).begins_with("time="):
			day_time = String(a).substr(5).to_float()
	var scene: Node = load("res://levels/realm/realm.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(30)
	var realm := get_tree().get_first_node_in_group(&"realm")
	for id: String in ZONES:
		realm.call(&"ensure", id, 100000.0)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 180000:
		var all := true
		for id: String in ZONES:
			if not realm.call(&"is_loaded", id):
				all = false
		if all:
			break
		await get_tree().process_frame
	await _frames(600)  # builders that slice their work over frames (forest felling, dressing)
	if do_survey:
		_survey()
	if do_shots:
		await _shots(scene, only, day_time, args.has("clear"))
	get_tree().quit()


# ---------------------------------------------------------------- survey

func _survey() -> void:
	var out := PackedStringArray()
	out.append("Terrain survey, %s, every %.0f m. Slope bands by share of the zone's square." % [Time.get_datetime_string_from_system(), STEP])
	for n in get_tree().get_nodes_in_group(&"zone_terrain"):
		var t := n as ZoneTerrain
		if t == null:
			continue
		var id := ""
		for zid: String in ZONES:
			if t.get_parent().name == ZONES[zid]:
				id = zid
		if id == "":
			continue
		var half := t.size * 0.5
		var cnt := int(t.size / STEP) + 1
		var h := PackedFloat32Array()
		h.resize(cnt * cnt)
		var oy := t.global_position.y
		for j in cnt:
			for i in cnt:
				h[j * cnt + i] = t.height_at(-half + i * STEP, -half + j * STEP) + oy
		# Slope, stats.
		var bands := [0, 0, 0, 0, 0]  # <5, 5-15, 15-30, 30-45, >45 degrees
		var slope := PackedFloat32Array()
		slope.resize(cnt * cnt)
		var lo := INF
		var hi := -INF
		for j in cnt:
			for i in cnt:
				var k := j * cnt + i
				lo = minf(lo, h[k])
				hi = maxf(hi, h[k])
				var dx := (h[j * cnt + mini(i + 1, cnt - 1)] - h[j * cnt + maxi(i - 1, 0)]) / (STEP * 2.0)
				var dz := (h[mini(j + 1, cnt - 1) * cnt + i] - h[maxi(j - 1, 0) * cnt + i]) / (STEP * 2.0)
				var s := rad_to_deg(atan(sqrt(dx * dx + dz * dz)))
				slope[k] = s
				bands[0 if s < 5.0 else (1 if s < 15.0 else (2 if s < 30.0 else (3 if s < 45.0 else 4)))] += 1
		# Local relief: max - min within a 40 m square (separable running max/min).
		var w := int(20.0 / STEP)
		var rmax := _run_filter(_run_filter(h, cnt, w, true, true), cnt, w, true, false)
		var rmin := _run_filter(_run_filter(h, cnt, w, false, true), cnt, w, false, false)
		var rel_bands := [0, 0, 0, 0]  # <3, 3-8, 8-20, >20 m
		for k in h.size():
			var r := rmax[k] - rmin[k]
			rel_bands[0 if r < 3.0 else (1 if r < 8.0 else (2 if r < 20.0 else 3))] += 1
		var total := float(cnt * cnt)
		out.append("")
		out.append("%s (%.0f m square, world origin y %.1f): ground %.1f .. %.1f m (range %.1f m)" % [id, t.size, oy, lo, hi, hi - lo])
		out.append("  slope <5: %.0f%%  5-15: %.0f%%  15-30: %.0f%%  30-45: %.0f%%  >45: %.0f%%" % [
			bands[0] / total * 100.0, bands[1] / total * 100.0, bands[2] / total * 100.0, bands[3] / total * 100.0, bands[4] / total * 100.0])
		out.append("  relief in 40 m <3 m: %.0f%%  3-8 m: %.0f%%  8-20 m: %.0f%%  >20 m: %.0f%%" % [
			rel_bands[0] / total * 100.0, rel_bands[1] / total * 100.0, rel_bands[2] / total * 100.0, rel_bands[3] / total * 100.0])
		# Inner square only (the walkable part, 30 m in from the edge walls).
		var inner_flat := 0
		var inner_n := 0
		for j in cnt:
			for i in cnt:
				var x := -half + i * STEP
				var z := -half + j * STEP
				if absf(x) < half - 30.0 and absf(z) < half - 30.0:
					inner_n += 1
					if rmax[j * cnt + i] - rmin[j * cnt + i] < 3.0:
						inner_flat += 1
		out.append("  playable inner square: %.0f%% has under 3 m of relief within 40 m" % [float(inner_flat) / inner_n * 100.0])
		_save_maps(id, cnt, h, slope, rmax, rmin, lo, hi)
	var f := FileAccess.open("user://shots/terrain_stats.txt", FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n")
	print("\n".join(out))


func _run_filter(src: PackedFloat32Array, cnt: int, w: int, take_max: bool, rows: bool) -> PackedFloat32Array:
	var dst := PackedFloat32Array()
	dst.resize(src.size())
	for a in cnt:
		for b in cnt:
			var v := -INF if take_max else INF
			for d in range(maxi(b - w, 0), mini(b + w, cnt - 1) + 1):
				var s := src[a * cnt + d] if rows else src[d * cnt + a]
				v = maxf(v, s) if take_max else minf(v, s)
			if rows:
				dst[a * cnt + b] = v
			else:
				dst[b * cnt + a] = v
	return dst


func _save_maps(id: String, cnt: int, h: PackedFloat32Array, slope: PackedFloat32Array,
		rmax: PackedFloat32Array, rmin: PackedFloat32Array, lo: float, hi: float) -> void:
	var img := Image.create(cnt, cnt, false, Image.FORMAT_RGB8)
	var rel := Image.create(cnt, cnt, false, Image.FORMAT_RGB8)
	var light := Vector3(-1, 1.4, -1).normalized()  # from the north-west
	for j in cnt:
		for i in cnt:
			var k := j * cnt + i
			var dx := (h[j * cnt + mini(i + 1, cnt - 1)] - h[j * cnt + maxi(i - 1, 0)]) / (STEP * 2.0)
			var dz := (h[mini(j + 1, cnt - 1) * cnt + i] - h[maxi(j - 1, 0) * cnt + i]) / (STEP * 2.0)
			var nrm := Vector3(-dx, 1.0, -dz).normalized()
			var shade := clampf(0.35 + 0.75 * nrm.dot(light), 0.15, 1.15)
			var s := slope[k]
			var c: Color
			if s < 5.0:
				c = Color(0.62, 0.70, 0.55)
			elif s < 15.0:
				c = Color(0.80, 0.76, 0.45)
			elif s < 30.0:
				c = Color(0.85, 0.55, 0.30)
			elif s < 45.0:
				c = Color(0.75, 0.30, 0.25)
			else:
				c = Color(0.45, 0.20, 0.35)
			var hn := (h[k] - lo) / maxf(hi - lo, 0.01)
			c = c.lerp(Color(1, 1, 1), hn * 0.25) * shade
			# 5 m contours (darker every 25 m).
			var band := floori(h[k] / 5.0)
			if (i + 1 < cnt and floori(h[k + 1] / 5.0) != band) or (j + 1 < cnt and floori(h[k + cnt] / 5.0) != band):
				c = c.darkened(0.55 if posmod(band + 1, 5) == 0 else 0.3)
			img.set_pixel(i, j, Color(clampf(c.r, 0, 1), clampf(c.g, 0, 1), clampf(c.b, 0, 1)))
			var r := clampf((rmax[k] - rmin[k]) / 30.0, 0.0, 1.0)
			var rc := Color(0.12, 0.16, 0.30).lerp(Color(0.20, 0.55, 0.45), clampf(r * 3.0, 0, 1))
			if r > 0.33:
				rc = rc.lerp(Color(0.95, 0.85, 0.35), clampf((r - 0.33) * 3.0, 0, 1))
			if r > 0.66:
				rc = rc.lerp(Color(0.85, 0.25, 0.20), clampf((r - 0.66) * 3.0, 0, 1))
			rel.set_pixel(i, j, rc * (0.75 + 0.3 * shade))
	img.resize(cnt * 2, cnt * 2, Image.INTERPOLATE_NEAREST)
	rel.resize(cnt * 2, cnt * 2, Image.INTERPOLATE_NEAREST)
	img.save_png("user://shots/terrain_%s_slope.png" % id)
	rel.save_png("user://shots/terrain_%s_relief.png" % id)


# ---------------------------------------------------------------- shots

func _shots(scene: Node, only: PackedStringArray, day_time: float, clear: bool) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var dn := get_tree().get_first_node_in_group(&"day_night")
	if dn and dn.has_method(&"set_time"):
		dn.call(&"set_time", day_time)
	if clear:
		await _frames(10)
		_thin_fog(dn)
	var huds := scene.find_children("Hud", "", true, false)
	var hud := huds[0] as CanvasLayer if not huds.is_empty() else null
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 3000.0
	get_tree().root.add_child(cam)
	for spot in SPOTS:
		var name: String = spot[0]
		if not only.is_empty() and not only.has(name):
			continue
		var at := Vector3(spot[1], 0, spot[2])
		var terrain := ZoneTerrain.at(get_tree(), at)
		var ground := terrain.ground_y(at) if terrain else 0.0
		var hh: float = spot[3]
		var pos := Vector3(at.x, ground + hh if hh > 0.0 else -hh, at.z)
		if player:
			player.global_position = Vector3(pos.x, ground + 0.3, pos.z)
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			_hide_body(player)
		cam.global_position = pos
		cam.rotation = Vector3(deg_to_rad(float(spot[5])), deg_to_rad(float(spot[4])), 0)
		for i in 90:
			cam.make_current()
			if hud:
				hud.visible = false
			if player:
				player.global_position = Vector3(pos.x, ground + 0.3, pos.z)
				player.velocity = Vector3.ZERO
				_hide_body(player)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/wt_%s%s.png" % [name, "_clear" if clear else ""])
		print("shot %s  camera %.1f, %.1f, %.1f  ground %.1f" % [name, pos.x, pos.y, pos.z, ground])


## Inspection only: stop the day clock re-applying the fog, thin it, hide the drifting mist banks.
func _thin_fog(dn: Node) -> void:
	if dn:
		dn.set_process(false)
		dn.set_physics_process(false)
	for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		var env := (we as WorldEnvironment).environment
		if env:
			env.fog_density = 0.0012
			env.fog_height_density = 0.0
			env.volumetric_fog_density = 0.002
	for fv in get_tree().root.find_children("*", "FogVolume", true, false):
		(fv as FogVolume).visible = false

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _hide_body(p: Player) -> void:
	p.visible = true
	for c in p.get_children():
		if c is Node3D and c.name != &"Visual" and not (c is CollisionShape3D):
			(c as Node3D).visible = false
	var v := p.get_node_or_null(^"Visual")
	if v:
		for c in v.get_children():
			if c is Node3D and c.name != &"Lantern":
				(c as Node3D).visible = false
