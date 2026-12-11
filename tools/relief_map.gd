extends Node
## Top-down relief map of the Tithelands as baked: height colours, hill shading, a contour every
## 2.5 m (heavier every 10 m), water in blue, roads in tan. For judging the shape of the land.
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- ../tools/relief_map out=C:/path/map.png

const PX := 2.0       # pixels per metre
const HALF := 182.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://relief_map.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 10:
		await get_tree().process_frame
	var t = scene.get_node("Terrain")
	var n := int(HALF * 2.0 * PX)
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	var lo := INF
	var hi := -INF
	for iy in n:
		for ix in n:
			var h: float = t.height_at(-HALF + ix / PX, -HALF + iy / PX)
			hs[iy * n + ix] = h
			lo = minf(lo, h)
			hi = maxf(hi, h)
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var light := Vector3(-1.0, 1.6, -1.0).normalized()
	for iy in n:
		for ix in n:
			var x := -HALF + ix / PX
			var z := -HALF + iy / PX
			var h := hs[iy * n + ix]
			var hx := hs[iy * n + mini(ix + 1, n - 1)] - hs[iy * n + maxi(ix - 1, 0)]
			var hz := hs[mini(iy + 1, n - 1) * n + ix] - hs[maxi(iy - 1, 0) * n + ix]
			var nrm := Vector3(-hx * PX * 0.5, 1.0, -hz * PX * 0.5).normalized()
			var shade := clampf(nrm.dot(light), 0.0, 1.0) * 0.75 + 0.35
			var k := clampf((h - 0.0) / 50.0, 0.0, 1.0)
			var col := _tint(k) * shade
			var slope := rad_to_deg(acos(nrm.y))
			if slope > 31.0:   # where the ground shader starts painting rock (slope 0.6)
				col = col.lerp(Color(0.62, 0.6, 0.62) * shade, clampf((slope - 31.0) / 14.0, 0.0, 1.0) * 0.85)
			if float(t.river_distance(x, z)) < 12.0 and h < float(t.water_level_at(x, z)) - 0.02:
				col = Color(0.2, 0.35, 0.6)
			# contours
			var c0 := floorf(h / 2.5)
			var cx := floorf(hs[iy * n + mini(ix + 1, n - 1)] / 2.5)
			var cz := floorf(hs[mini(iy + 1, n - 1) * n + ix] / 2.5)
			if c0 != cx or c0 != cz:
				var major := int(maxf(c0, maxf(cx, cz))) % 4 == 0
				col = col.darkened(0.45 if major else 0.2)
			img.set_pixel(ix, iy, col)
	# roads
	for line in t.roads:
		for p: Vector2 in line:
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var px := int((p.x + HALF) * PX) + dx
					var py := int((p.y + HALF) * PX) + dy
					if px >= 0 and py >= 0 and px < n and py < n:
						img.set_pixel(px, py, Color(0.85, 0.75, 0.55))
	img.save_png(out)
	print("RELIEF lowest %.1f highest %.1f -> %s" % [lo, hi, out])
	get_tree().quit()


func _tint(k: float) -> Color:
	var stops := [Color(0.32, 0.45, 0.28), Color(0.55, 0.6, 0.35), Color(0.7, 0.62, 0.42), Color(0.62, 0.5, 0.42), Color(0.92, 0.9, 0.88)]
	var f := k * (stops.size() - 1)
	var i := mini(int(f), stops.size() - 2)
	return (stops[i] as Color).lerp(stops[i + 1], f - i)
