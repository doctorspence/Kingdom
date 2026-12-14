extends SceneTree
## Round 7 QA: mean absolute pixel difference (0..255, over RGB) between same-named PNGs in two folders.
##   Godot --headless --script res://tests/qa_tithe_r7_diff.gd -- <folder A> <folder B>
##   Godot --headless --script res://tests/qa_tithe_r7_diff.gd -- mean <folder> <file prefix>
## Prints "DIFF <name> mean <m> max <x> share>16 <p %>" per pair (share>16: pixels where a channel differs by more than 16).

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args[0] == "mean":
		# mean <folder> <prefix>: mean brightness (0..255) of each PNG starting with prefix, whole frame and top half.
		for n in DirAccess.get_files_at(args[1]):
			if n.begins_with(args[2]) and n.ends_with(".png"):
				var im := Image.load_from_file(String(args[1]).path_join(n))
				im.convert(Image.FORMAT_RGB8)
				var d := im.get_data()
				var w := im.get_width()
				var s0 := 0.0
				var s1 := 0.0
				for i in range(0, d.size(), 3):
					var l := 0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2]
					s0 += l
					if i / 3 < w * im.get_height() / 2:
						s1 += l
				print("MEAN %-44s frame %6.2f  top half %6.2f" % [n, s0 / (d.size() / 3), s1 / (d.size() / 6)])
		quit()
		return
	var a: String = args[0]
	var b: String = args[1]
	var names := DirAccess.get_files_at(a)
	for n in names:
		if not n.ends_with(".png") or not FileAccess.file_exists(b.path_join(n)):
			continue
		var ia := Image.load_from_file(a.path_join(n))
		var ib := Image.load_from_file(b.path_join(n))
		if ia.get_size() != ib.get_size():
			print("DIFF %s size differs" % n)
			continue
		ia.convert(Image.FORMAT_RGB8)
		ib.convert(Image.FORMAT_RGB8)
		var da := ia.get_data()
		var db := ib.get_data()
		var s := 0
		var mx := 0
		var big := 0
		for i in range(0, da.size(), 3):
			var px := 0
			for c in 3:
				var d := absi(int(da[i + c]) - int(db[i + c]))
				s += d
				mx = maxi(mx, d)
				px = maxi(px, d)
			if px > 16:
				big += 1
		print("DIFF %-28s mean %.2f  max %3d  share>16 %.2f %%" % [n, float(s) / da.size(), mx, 100.0 * big / (da.size() / 3)])
	quit()
