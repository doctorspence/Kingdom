extends Node
## Fast travel in the open world to zones that aren't loaded: how long each trip takes, the longest stretch without a
## new picture, and whether a travel screen with a moving progress bar covers it. Run with a window (real drawing):
##   Godot_console --path . --script res://tests/run.gd -- fast_travel_check
## "old" after it loads the way it did before 2026-12-29 (no hurry for the zone you travel to), to compare on the same computer.

## [zone, shrine] in turn. Each one is far enough from the last that it has been let go, or never was loaded.
const TRIPS := [["sallow_mire", ""], ["tithelands", ""], ["witch_hunter", ""]]
const LIMIT_S := 15.0

var _bad := 0
var old := "old" in OS.get_cmdline_user_args()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	print("fast_travel_check")
	Net.world_scene = Net.REALM_SCENE
	Net.host_game()
	var p: Player = null
	while p == null:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene and scene.name == "Realm":
			p = get_tree().get_first_node_in_group(&"local_player") as Player
	print("  in the game after %.1f s" % (Time.get_ticks_msec() / 1000.0))
	await get_tree().create_timer(4.0).timeout
	var realm := get_tree().current_scene
	for trip: Array in TRIPS:
		var zone: String = trip[0]
		var shrine := _a_shrine(realm, zone)
		if shrine == "":
			print("  %s has no shrine: skipped" % zone)
			continue
		for e in get_tree().get_nodes_in_group(&"enemies"):
			e.queue_free()   # nobody near: that refuses the trip
		await get_tree().process_frame
		p.exploration.discover_shrine("%s/%s" % [Net.world_name, zone], StringName(shrine))
		var loaded: bool = realm.call(&"is_loaded", zone)
		var t0 := Time.get_ticks_msec()
		var last := t0
		var worst := 0
		var frames := 0
		var seen := {}
		realm.set(&"time_parts", true)
		(realm.get(&"part_times") as Array).clear()
		var why := p.travel_to_zone_shrine(zone, shrine)
		while p.zone() == null or String(p.zone().zone_id) != zone:
			if old:
				realm.call(&"rush", "")
			await get_tree().process_frame
			var now := Time.get_ticks_msec()
			worst = maxi(worst, now - last)
			last = now
			frames += 1
			if frames == 8 and zone == "tithelands" and DisplayServer.get_name() != "headless":
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("user://shots/travel_screen.png")
			if Net.has_method(&"loading_share"):
				seen[snappedf(Net.call(&"loading_share"), 0.01)] = true
			if now - t0 > 90000 or why != "":
				break
		var took := (Time.get_ticks_msec() - t0) / 1000.0
		var there := p.zone() != null and String(p.zone().zone_id) == zone
		print("RESULT %s (%s) was loaded %s: there %s after %.1f s, %d frames, longest frame %d ms, %d steps on the bar %s" % [zone, shrine, loaded, there, took, frames, worst, seen.size(), why])
		var parts: Array = realm.get(&"part_times").duplicate()
		var sum := 0.0
		for a: Array in parts:
			sum += float(a[1])
		parts.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
		print("  %d parts, %.0f ms in all; slowest: %s" % [parts.size(), sum, ", ".join(parts.slice(0, 8).map(func(a: Array) -> String: return "%s %.0f" % a))])
		_ok(there and took < LIMIT_S, "%s in under %d s" % [zone, LIMIT_S])
		if not loaded and took > 0.5:   # (a neighbour may have come in meanwhile: then there is nothing to wait for)
			_ok(seen.size() >= 5, "%s: the progress bar moves" % zone)
		await get_tree().create_timer(3.0).timeout
		_ok(not p.get(&"travelling") and Net.loading_share() == 0.0, "%s: the travel screen is gone and you can move" % zone)
		if zone == "tithelands" and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://shots/travel_arrived.png")
	print("%s: %d problem(s)" % ["PASS" if _bad == 0 else "FAIL", _bad])
	get_tree().quit(0 if _bad == 0 else 1)


func _a_shrine(realm: Node, zone: String) -> String:
	var zone_root: Node = (realm.get(&"_oracle") as Dictionary)[zone]
	for n in zone_root.find_children("*", "", true, false):
		if n is Shrine and not (n is Camp) and String((n as Shrine).shrine_id) != "":
			return String((n as Shrine).shrine_id)
	return ""


func _ok(good: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if good else "BAD ", what])
	if not good:
		_bad += 1
