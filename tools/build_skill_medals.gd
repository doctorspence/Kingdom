extends SceneTree
## Cuts the sheet from tools/skill_icons/skills.py into the skill pages' pictures: each one gets firm light and
## shade, a dark edge and a shadow on the medal; plus the medal's rim and its coloured field.
## Used by game/ui/stone_style.gd, game/ui/ability_icons.gd and docs/skill_trees/build_tester.py.
##   Godot_console --headless --path . --script res://tools/build_skill_medals.gd -- C:/out/skills.png

const OUT := "res://assets/ui/skills/relief/"
const N := 144
const FILL := 0.86  # how much of the square the circle round a picture takes; the rest is for its edge and shadow


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var file := OS.get_cmdline_user_args()[0]
	var sheet := Image.load_from_file(file)
	sheet.convert(Image.FORMAT_RGBA8)
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file.get_basename() + ".json"))
	var px: float = sheet.get_width() / float(info.size[0])
	for id: String in info.items:
		var at: Array = info.items[id]
		var half := 0.55  # a little more than the cell, for tips that reach out
		var cut := sheet.get_region(Rect2i(roundi((at[0] + 0.5 - half) * px), roundi((at[1] + 0.5 - half) * px), roundi(half * 2 * px), roundi(half * 2 * px)))
		if id == "medal_rim":
			cut.resize(256, 256, Image.INTERPOLATE_LANCZOS)
			_finish(cut, 1.2, 2, 0.0, 0.40, Color(1.0, 0.86, 0.52)).save_png(OUT + id + ".png")
		else:
			cut = _fit(sheet, Vector2(at[0], at[1]) * px, px)
			_finish(cut, 1.3, 2, 0.75, 0.47, Color(1.0, 0.91, 0.68)).save_png(OUT + id + ".png")
	_field().save_png(OUT + "medal_field.png")
	print("made ", info.items.size(), " pictures")
	quit()


## The picture moved and scaled so the smallest circle round it always fills the same part of the square:
## that keeps every one of them, tips and all, inside its medal.
func _fit(sheet: Image, corner: Vector2, px: float) -> Image:
	var from := Vector2i((corner - Vector2.ONE * px * 0.13).round())
	var cell := sheet.get_region(Rect2i(from, Vector2i.ONE * roundi(px * 1.26)))
	var pts := PackedVector2Array()
	for y in cell.get_height():
		var first := -1
		var last := -1
		for x in cell.get_width():
			if cell.get_pixel(x, y).a > 0.25:
				first = x if first < 0 else first
				last = x
		if first >= 0:
			pts.append(Vector2(first, y))
			pts.append(Vector2(last + 1, y))
	var c := Vector2.ONE * cell.get_width() * 0.5
	var r := 0.0
	for step in 400:  # walk toward the farthest point, in ever smaller steps
		var far := pts[0]
		for p in pts:
			if p.distance_squared_to(c) > far.distance_squared_to(c):
				far = p
		r = far.distance_to(c)
		c += (far - c) / (step + 2.0)
	var side := r * 2.0 / FILL
	var out := Image.create(ceili(side), ceili(side), false, Image.FORMAT_RGBA8)
	out.blit_rect(sheet, Rect2i(from + Vector2i((c - Vector2.ONE * side * 0.5).round()), out.get_size()), Vector2i.ZERO)
	out.resize(N, N, Image.INTERPOLATE_LANCZOS)
	return out


## Stronger light and dark, a dark line round the edge, and a soft shadow down and to the right.
func _finish(img: Image, contrast: float, edge: int, shadow: float, bright: float, tint: Color) -> Image:
	var n := img.get_width()
	var stain := FastNoiseLite.new()  # centuries of dirt, in blotches and fine specks
	stain.seed = 11
	stain.frequency = 0.028
	var cover := PackedFloat32Array()
	cover.resize(n * n)
	for y in n:
		for x in n:
			cover[y * n + x] = img.get_pixel(x, y).a
	var line := _blur(cover, n, edge)
	var soft := _blur(_blur(cover, n, 5), n, 4)
	var out := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var i := y * n + x
			var c := img.get_pixel(x, y)
			var l := maxf(c.get_luminance(), 0.001)
			var k := clampf((l - 0.46) * contrast * 1.25 + bright, 0.03, 0.93)
			k *= 1.0 - 0.20 * smoothstep(0.0, 0.5, stain.get_noise_2d(x, y)) - 0.12 * smoothstep(0.1, 0.5, stain.get_noise_2d(x * 6 + 300, y * 6))
			c = Color(c.r * k / l, c.g * k / l, c.b * k / l).lerp(Color(k * tint.r, k * tint.g, k * tint.b), 0.75)
			var back := maxf(clampf(line[i] * 2.4, 0.0, 0.92), shadow * soft[maxi(y - 4, 0) * n + maxi(x - 3, 0)])
			var a := cover[i] + back * (1.0 - cover[i])
			c = Color(0.02, 0.015, 0.008).lerp(c, cover[i] / maxf(a, 0.001))
			c.a = a
			out.set_pixel(x, y, c)
	return out


## A box blur, along then down.
func _blur(src: PackedFloat32Array, n: int, r: int) -> PackedFloat32Array:
	var a := src
	for pass_i in 2:
		var b := PackedFloat32Array()
		b.resize(n * n)
		var step := 1 if pass_i == 0 else n
		var line := n if pass_i == 0 else 1
		for i in n:
			var sum := 0.0
			for k in range(-r, r + 1):
				sum += a[i * line + clampi(k, 0, n - 1) * step]
			for j in n:
				b[i * line + j * step] = sum / (2 * r + 1)
				sum += a[i * line + mini(j + r + 1, n - 1) * step] - a[i * line + maxi(j - r, 0) * step]
		a = b
	return a


## The field inside the rim, in grey (coloured when drawn): old enamel, flat, darker toward the edge and mottled.
func _field() -> Image:
	var n := 128
	var out := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.035
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) / (n * 0.5) - Vector2.ONE
			var r := p.length()
			var v := lerpf(0.98, 0.34, smoothstep(0.45, 1.0, r - 0.10 * p.dot(Vector2(0.6, 0.8))))
			v *= 1.0 + 0.30 * noise.get_noise_2d(x, y) + 0.12 * noise.get_noise_2d(x * 5, y * 5)
			out.set_pixel(x, y, Color(v, v, v, smoothstep(1.0, 0.97, r)))
	return out
