extends Node
## QA perf probe (Gullet overhaul areas 1-2, 2026-12-02): frame rate where perf_zone has no spot:
## the adit mouth, the descent and the Entrance Yard. Same method as perf_zone (player camera,
## 4 windows of 30 frames, best reported). Windowed:
##   Godot --path . --resolution 1920x1080 --script res://tests/run.gd -- qa_perf_spots [hide:QuarryWorks]
## Spot kinds: w = world x, z (yaw deg); d = metres along the descent; g = Gullet-local x, z.

const SPOTS := [
	["adit_mouth", "w", -160.0, -98.0, 90.0],
	["mouth_from_lane", "w", -144.0, -100.0, 90.0],
	["descent_s20", "d", 20.0, 0.0, 0.0],
	["descent_s50", "d", 50.0, 0.0, 0.0],
	["descent_s80", "d", 80.0, 0.0, 0.0],
	["yard_from_door", "g", -57.0, 22.5, -90.0],
	["yard_to_door", "g", -44.0, 25.0, 90.0],
]


## Area 4 (Bandit Camp), added by qa-engineer 2026-12-05: run with the "camp" argument.
const CAMP_SPOTS := [
	["camp_entry", "g", -14.0, -2.0, -90.0],
	["campfire", "g", 1.0, -1.0, -80.0],
	["camp_from_east", "g", 27.0, 1.0, 95.0],
	["camp_table_awning", "g", 4.0, -6.0, 120.0],
	["camp_west_stores", "g", -4.0, 4.0, 100.0],
	["camp_spring", "g", 15.0, -12.0, 60.0],
	["walkway_west", "k", -9.0, -16.0, -90.0],
	["walkway_east", "k", 20.0, -16.0, 90.0],
]
## Area 3 (Old Tunnels), added by qa-engineer 2026-12-05: run with the "tunnels" argument.
## Area 5 (Halfway Shrine), added by qa-engineer 2026-12-05: run with the "shrine" argument.
const SHRINE_SPOTS := [
	["shrine_corridor", "g", 17.0, 11.0, 180.0],
	["shrine_frame", "g", 17.0, 13.0, 180.0],
	["shrine_alcove_w", "g", 12.0, 17.6, -90.0],
	["shrine_bench", "g", 22.5, 16.5, 120.0],
]
## Area 6 (Excavation), added by lighting-atmosphere-artist 2026-12-05: run with the "dig" argument.
const DIG_SPOTS := [
	["dig_entry", "g", 31.0, -2.0, -90.0],
	["dig_from_east", "g", 66.0, -8.0, 90.0],
	["falls", "g", 48.0, -6.0, 180.0],
	["rope_bridge", "k", 25.0, -15.9, -90.0],  # added by qa-engineer (area 6 QA): on the deck, looking east
	["north_gallery", "k", 50.0, -24.0, 180.0],  # on the gallery between the archers, looking south over the dig
]
const TUNNEL_SPOTS := [
	["tunnel_from_yard", "g", -38.0, 25.0, -90.0],
	["long_hall", "g", -27.0, 26.0, 0.0],
	["archer_nook", "g", -29.0, 14.0, 42.0],
	["west_tunnel", "g", -39.0, 12.0, 0.0],
	["secret_wall", "g", -39.0, 4.0, 90.0],
	["hidden_chest", "g", -49.5, 4.0, 90.0],
	["barricade_camp", "g", -18.0, -2.0, 180.0],
	["barricade_front", "g", -18.0, 12.0, 0.0],
	["leg_to_camp", "g", -38.0, -5.0, -90.0],
	["hall_patrol_b03", "g", -27.0, 17.0, 180.0],
]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for i in 90:
		await get_tree().process_frame
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("hide:"):
			for n in String(a).substr(5).split(","):
				var node := scene.get_node_or_null(n) as Node3D
				if node:
					node.visible = false
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	var o := (scene.get_node("Gullet") as Node3D).global_position
	QuarryDescent.compute()
	var vp := get_viewport().get_viewport_rid()
	var spots: Array = DIG_SPOTS if "dig" in OS.get_cmdline_user_args() else SHRINE_SPOTS if "shrine" in OS.get_cmdline_user_args() else TUNNEL_SPOTS if "tunnels" in OS.get_cmdline_user_args() else (CAMP_SPOTS if "camp" in OS.get_cmdline_user_args() else SPOTS)
	for spot in spots:
		var pos := Vector3.ZERO
		var yaw: float = spot[4]
		match String(spot[1]):
			"w":
				pos = Vector3(spot[2], terrain.height_at(spot[2], spot[3]) + 0.2, spot[3])
			"d":
				var s: float = spot[2]
				var k := 0
				while k < QuarryDescent.cum.size() - 2 and QuarryDescent.cum[k + 1] < s:
					k += 1
				var a3: Vector3 = QuarryDescent.pts[k]
				var b3: Vector3 = QuarryDescent.pts[k + 1]
				var t := clampf((s - QuarryDescent.cum[k]) / maxf(0.001, QuarryDescent.cum[k + 1] - QuarryDescent.cum[k]), 0.0, 1.0)
				pos = a3.lerp(b3, t) + Vector3(0, 0.2, 0)
				var dir := b3 - a3
				yaw += rad_to_deg(atan2(-dir.x, -dir.z))
			"g":
				pos = o + Vector3(spot[2], 0.2, spot[3])
			"k":  # on the camp walkway deck (top at 4 m)
				pos = o + Vector3(spot[2], 4.2, spot[3])
		player.global_position = pos
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		player.camera_rig.yaw = deg_to_rad(yaw)
		player.camera_rig.pitch = deg_to_rad(8.0)
		player.camera_rig.global_position = player.global_position + Vector3.UP * 1.55
		for i in 60:
			await get_tree().process_frame
		await _measure(String(spot[0]), scene, player)
		if "ab" in OS.get_cmdline_user_args():
			# A/B/A: hide the overhaul's new dressing near this spot (an upper bound on its cost).
			var hid := _overhaul_nodes(scene, o, String(spot[1]))
			for n: Node3D in hid:
				n.visible = false
			for i in 20:
				await get_tree().process_frame
			await _measure(String(spot[0]) + " -new", scene, player)
			for n: Node3D in hid:
				n.visible = true
			for i in 20:
				await get_tree().process_frame
			await _measure(String(spot[0]) + " again", scene, player)
		if "drawcalls" in OS.get_cmdline_user_args():
			await _draw_breakdown(scene)
	get_tree().quit()


func _measure(label: String, scene: Node, player: Node3D) -> void:
	var best := 1e9
	var all := 0.0
	for w in 4:
		var t0 := Time.get_ticks_usec()
		for i in 30:
			await get_tree().process_frame
		var wms := (Time.get_ticks_usec() - t0) / 30000.0
		all += wms / 4.0
		best = minf(best, wms)
	print("PERF %-22s %5.1f FPS best (%5.1f ms, avg %5.1f ms)  %4d draw calls  %5dk primitives  lights %d" % [label, 1000.0 / best, best, all,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			_lights_near(scene, player.global_position)])
	if "dig" in OS.get_cmdline_user_args():
		print("      player at Gullet-local %s" % ((player.global_position - (scene.get_node("Gullet") as Node3D).global_position).snappedf(0.1)))


## w: QuarryWorks and the adit's own meshes; d: the descent's timber and fixture meshes (not the rock shell);
## g: every small mesh and hideout piece in the yard rectangle.
func _overhaul_nodes(scene: Node, o: Vector3, kind: String) -> Array:
	var out: Array = []
	if "dig" in OS.get_cmdline_user_args():
		# Area 6 (qa-engineer): the round-3 Excavation dressing, the tripod lamp and the five new hung lanterns (light + rig).
		var lamps: Array = []
		for l in [[1130, 463, 3.0], [1230, 463, 3.0], [1120, 166, 5.0], [1235, 166, 5.0], [1345, 285, 3.2]]:
			var v: Vector3 = Gullet.px(l[0], l[1])
			lamps.append(Vector3(v.x, l[2], v.z))
		for c in scene.get_node("Gullet").get_children():
			var nm := String(c.name)
			if nm in ["DigWorkWest", "DigWorkEast", "DigStreamBanks", "BridgeDress", "DigTripodLantern"] or nm.begins_with("Dig_"):
				out.append(c)
			elif nm.begins_with("@") and c is Node3D:
				var p := (c as Node3D).global_position - o
				for q: Vector3 in lamps:
					if Vector2(p.x - q.x, p.z - q.z).length() < 0.3 and p.y > q.y - 0.5 and p.y < q.y + 8.0:
						out.append(c)
						break
		print("      A/B hides %d area-6 nodes" % out.size())
		return out
	match kind:
		"w":
			out.append(scene.get_node("QuarryWorks"))
			out.append(scene.get_node("Places/GulletMouth"))
		"d":
			var mis := scene.get_node("QuarryDescent").find_children("*", "MeshInstance3D", false, false)
			for i in range(1, mis.size()):
				out.append(mis[i])
		"g":
			for c in scene.get_node("Gullet").get_children():
				if not c is Node3D or c is Light3D:
					continue
				var p := (c as Node3D).global_position - o
				if p.x > -59.5 and p.x < -41.5 and p.z > 15.5 and p.z < 34.5 and p.y < 1.0:
					if c is MeshInstance3D and (c as MeshInstance3D).get_aabb().size.y > 6.0:
						continue
					out.append(c)
	return out


func _lights_near(scene: Node, p: Vector3) -> int:
	var n := 0
	for l in scene.find_children("*", "OmniLight3D", true, false):
		if (l as Node3D).is_visible_in_tree() and (l as Node3D).global_position.distance_to(p) < 20.0:
			n += 1
	return n
func _draw_breakdown(scene: Node) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var base := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var base_p := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var parts: PackedStringArray = []
	for c in scene.get_children():
		if not c is Node3D or not (c as Node3D).visible:
			continue
		(c as Node3D).visible = false
		for i in 3:
			await get_tree().process_frame
		var d := base - int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var dp := base_p - int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		(c as Node3D).visible = true
		if d >= 20 or dp >= 100000:
			parts.append("%s %d/%dk" % [c.name, d, dp / 1000])
	for i in 3:
		await get_tree().process_frame
	print("      draw calls by node: ", ", ".join(parts))
