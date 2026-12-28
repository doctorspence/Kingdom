extends Node
## The rolling ground fog (game/world/ground_fog.gd) in Highcrown: it lies over the open ground, not in the halls,
## and doesn't jump when its noise or the day starts over.
##   Godot_console --headless --path . --script res://tests/run.gd -- ground_fog_check

var _bad := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	_bad += 0 if good else 1


func _run() -> void:
	var scene: Node = load(Net.ZONES["highcrown"]).instantiate()
	get_tree().root.add_child(scene)
	var fog: GroundFog = null
	for i in 3000:
		await get_tree().process_frame
		if fog == null:
			var found := scene.find_children("*", "GroundFog", true, false)
			fog = found[0] if found else null
		elif fog._row >= fog._map.get_height() and fog._boxes > 0 and fog._boxes == DayNight.indoor_boxes.size():
			break
	_ok(fog != null and fog._texture != null, "Highcrown has ground fog")
	_ok("skip_vertex_transform" in GroundFog.SHADER.code, "its shader places it once, so it doesn't jump as the camera moves on")
	if fog and fog._texture:
		_ok(fog._boxes > 0, "it knows the castle's halls (%d)" % fog._boxes)
		var halls := 0
		var foggy := 0
		for b: Array in DayNight.indoor_boxes:
			var box: AABB = b[0]
			var c := box.get_center()
			var p := c - fog.terrain.global_position
			var floor_y := fog.terrain.height_at(p.x, p.z) + fog.terrain.global_position.y + 1.0
			if box.size.x < 6.0 or box.size.z < 6.0 or not box.has_point(Vector3(c.x, floor_y, c.z)):
				continue  # (too small for the picture, or not on the ground)
			halls += 1
			if _at(fog, p.x, p.z).g > 0.05:
				foggy += 1
		_ok(halls > 0 and foggy == 0, "no fog in the halls on the ground (%d looked at, %d with fog)" % [halls, foggy])
		_ok(_at(fog, 0.0, 160.0).g > 0.9, "fog on the field before the gate")
		var dn := scene.get_node("DayNight") as DayNight
		var worst := 0.0
		for t: float in [0.0, 0.1, 0.5]:
			dn.time = fposmod(t - 0.02 / dn.day_length(), 1.0)
			fog._blow()
			var a: Array = _slides(fog)
			dn.time = fposmod(t + 0.02 / dn.day_length(), 1.0)
			fog._blow()
			var b: Array = _slides(fog)
			for i in a.size():
				var d: Vector2 = b[i] - a[i]
				worst = maxf(worst, (d - d.round()).length())
		_ok(worst < 0.01, "it blows on without a jump, over midnight too (%.4f of a tile)" % worst)
	print("PASS: 0 problem(s)" if _bad == 0 else "FAIL: %d problem(s)" % _bad)
	get_tree().quit(0 if _bad == 0 else 1)


func _at(fog: GroundFog, x: float, z: float) -> Color:
	var r := fog.terrain.rect()
	var u := (Vector2(x, z) - r.position) / r.size
	return fog._map.get_pixel(roundi(u.x * (fog._map.get_width() - 1)), roundi(u.y * (fog._map.get_height() - 1)))


func _slides(fog: GroundFog) -> Array:
	return GroundFog.WINDS.keys().map(func(k: String) -> Vector2: return fog._mat.get_shader_parameter(StringName(k)))
