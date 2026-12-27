extends Node
## Does the game stay smooth while Highcrown loads in ahead of you? Starts in the Tithelands, comes to the
## village's north gate and times every frame until the castle is in, and every part the realm adds.
##   Godot_console --path . --script res://tests/run.gd -- castle_stream_check   (with a window: real drawing)

## About 120-150 on the owner's PC with other tests running; it was 1,800 before the castle came in pieces.
## Run it with nothing else busy, and twice after changing the castle (the first run builds its saved copy).
const WORST_MS := 250.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	print("castle_stream_check")
	Net.world_scene = Net.REALM_SCENE
	Net.host_game()
	var p: Player = null
	while p == null:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene and scene.name == "Realm":
			p = get_tree().get_first_node_in_group(&"player") as Player
	print("  in the game after %.1f s" % (Time.get_ticks_msec() / 1000.0))
	await get_tree().create_timer(4.0).timeout
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()
	var realm := get_tree().current_scene
	var ground := (realm.get(&"zones")["tithelands"] as Node).get_node(^"Terrain") as ZoneTerrain
	p.global_position = Vector3(0, ground.ground_y(Vector3(0, 0, -165)) + 0.3, -165)
	p.velocity = Vector3.ZERO
	realm.set(&"time_parts", true)
	var times: Array[float] = []
	var t0 := Time.get_ticks_usec()
	var last := t0
	var after := 0
	var seen := 0
	while after < 60 and Time.get_ticks_usec() - t0 < 120_000_000:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		var parts: Array = realm.get(&"part_times")
		if times[-1] > 60.0:
			print("  at %.1f s a frame of %.0f ms: %s" % [(now - t0) / 1e6, times[-1],
					", ".join(parts.slice(seen).filter(func(a: Array) -> bool: return a[1] > 4.0).map(func(a: Array) -> String: return "%s %.0f" % a))])
		seen = parts.size()
		last = now
		if realm.call(&"is_loaded", "highcrown"):
			after += 1
	var slow := times.filter(func(t: float) -> bool: return t > 50.0)
	var sorted := times.duplicate()
	sorted.sort()
	for a: Array in realm.get(&"part_times"):
		if a[1] > 15.0:
			print("  part %-34s %6.0f ms" % a)
	print("  %d frames in %.1f s; median %.0f ms, 99%% %.0f ms, worst %.0f ms; over 50 ms: %s" % [times.size(),
			(last - t0) / 1e6, sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.99)], sorted[-1], slow.map(func(t: float) -> int: return roundi(t))])
	var ok: bool = after >= 60 and sorted[-1] <= WORST_MS
	print("castle_stream_check: %s" % ("PASS" if ok else "FAIL (a frame over %d ms, or the castle never came)" % WORST_MS))
	get_tree().quit(0 if ok else 1)
