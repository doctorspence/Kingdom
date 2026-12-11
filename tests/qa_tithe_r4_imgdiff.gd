extends SceneTree
## QA helper (round 4): compares two pictures pixel by pixel (not a game check).
##   Godot --headless --script res://tests/qa_tithe_r4_imgdiff.gd -- <a.png> <b.png> [<a2.png> <b2.png> ...]
## Prints the mean absolute difference (0-255), the share of pixels differing by more than 15, and their bounding box.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i + 1 < args.size():
		var a := Image.load_from_file(args[i])
		var b := Image.load_from_file(args[i + 1])
		if a == null or b == null or a.get_size() != b.get_size():
			print("DIFF %s: cannot compare" % args[i].get_file())
			i += 2
			continue
		a.convert(Image.FORMAT_RGB8)
		b.convert(Image.FORMAT_RGB8)
		var w := a.get_width()
		var h := a.get_height()
		var total := 0.0
		var big := 0
		var box := Rect2i()
		var have := false
		for y in range(0, h, 2):
			for x in range(0, w, 2):
				var ca := a.get_pixel(x, y)
				var cb := b.get_pixel(x, y)
				var d := (absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)) / 3.0 * 255.0
				total += d
				if d > 15.0:
					big += 1
					if not have:
						box = Rect2i(x, y, 1, 1)
						have = true
					else:
						box = box.expand(Vector2i(x, y))
		var n := (w / 2) * (h / 2)
		print("DIFF %s vs %s: mean %.2f/255, %.2f%% of pixels differ by > 15, box %s" % [args[i].get_file(), args[i + 1].get_file(), total / n, 100.0 * big / n, str(box) if have else "none"])
		i += 2
	quit()
