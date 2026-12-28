extends SceneTree
## Makes the skill pages' metalwork (our own, worked out in code): every skill and ability
## drawing as a sculpted relief, the bronze rim of a medal and its domed field.
## Used by game/ui/stone_style.gd and docs/skill_trees/build_tester.py.
## Run after changing an icon:  Godot_console --headless --path . --script res://tools/build_skill_medals.gd

const OUT := "res://assets/ui/skills/relief/"
const N := 128
const LIGHT := Vector3(-0.5, -0.62, 0.6)  # from the upper left


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var count := 0
	for dir in ["res://assets/ui/skills/", "res://assets/ui/abilities/"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".svg"):
				_relief(FileAccess.get_file_as_string(dir + f)).save_png(OUT + f.get_basename() + ".png")
				count += 1
	_rim().save_png(OUT + "medal_rim.png")
	_field().save_png(OUT + "medal_field.png")
	print("made ", count, " reliefs")
	quit()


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


## How bright each point of a height map is, 0 to about 1.6, with a metal glint.
func _lit(h: PackedFloat32Array, n: int, x: int, y: int, steep: float) -> float:
	var dx := h[y * n + mini(x + 1, n - 1)] - h[y * n + maxi(x - 1, 0)]
	var dy := h[mini(y + 1, n - 1) * n + x] - h[maxi(y - 1, 0) * n + x]
	var normal := Vector3(-dx * steep, -dy * steep, 1.0).normalized()
	var l := LIGHT.normalized()
	var glint := pow(maxf(normal.dot((l + Vector3(0, 0, 1)).normalized()), 0.0), 26.0)
	return 0.28 + 0.75 * maxf(normal.dot(l), 0.0) + 0.42 * glint


func _ramp(v: float, dark: Color, mid: Color, light: Color) -> Color:
	return dark.lerp(mid, clampf(v / 0.8, 0.0, 1.0)) if v < 0.8 else mid.lerp(light, clampf((v - 0.8) / 0.55, 0.0, 1.0))


func _relief(svg: String) -> Image:
	var img := Image.new()
	img.load_svg_from_string(svg, 1.0)
	img.load_svg_from_string(svg, float(N * 2) / img.get_width())
	img.convert(Image.FORMAT_RGBA8)
	img.resize(N, N, Image.INTERPOLATE_LANCZOS)
	var cover := PackedFloat32Array()
	var face := PackedFloat32Array()
	cover.resize(N * N)
	face.resize(N * N)
	for y in N:
		for x in N:
			var c := img.get_pixel(x, y)
			cover[y * N + x] = c.a
			face[y * N + x] = c.a * smoothstep(0.12, 0.6, c.get_luminance())  # dark lines become cuts
	var fine := _blur(face, N, 1)
	var round_ := _blur(_blur(face, N, 4), N, 3)
	var shade := _blur(_blur(cover, N, 4), N, 3)
	var h := PackedFloat32Array()
	h.resize(N * N)
	for i in N * N:
		h[i] = fine[i] * 1.1 + round_[i] * 3.4 * minf(face[i] + 0.25, 1.0)
	h = _blur(h, N, 1)
	var out := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var i := y * N + x
			var v := _lit(h, N, x, y, 2.6) * lerpf(0.42, 1.0, face[i]) * lerpf(0.72, 1.06, clampf(round_[i] * 1.3, 0.0, 1.0))
			v *= 1.08 - 0.22 * float(y) / N
			var src := img.get_pixel(x, y)
			var warm := clampf((src.r - src.b) * 1.6, 0.0, 1.0) * face[i]  # the drawings' gold parts stay golden
			var c := _ramp(v, Color(0.09, 0.075, 0.05), Color(0.66, 0.58, 0.42).lerp(Color(0.72, 0.5, 0.2), warm), Color(1.0, 0.95, 0.8))
			# its shadow on the field, down and to the right
			var sh := 0.8 * shade[maxi(y - 5, 0) * N + maxi(x - 4, 0)]
			var a := cover[i] + sh * (1.0 - cover[i])
			c = Color(0, 0, 0).lerp(c, cover[i] / maxf(a, 0.001))
			c.a = a
			out.set_pixel(x, y, c)
	return out


## A thick rounded ring, a groove, and a fine inner ring; worn, and pitted here and there.
func _rim() -> Image:
	var n := 256
	var h := PackedFloat32Array()
	h.resize(n * n)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.045
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) / (n * 0.5) - Vector2.ONE
			var r := p.length()
			var v := 0.0
			v += 15.0 * sqrt(maxf(0.0, 1.0 - pow((r - 0.895) / 0.085, 2.0)))
			v = maxf(v, 8.0 * sqrt(maxf(0.0, 1.0 - pow((r - 0.765) / 0.035, 2.0))))
			# four worn clasps gripping the ring
			var turn := absf(fposmod(p.angle() / (PI * 0.5) + 0.5, 1.0) - 0.5) * PI * 0.5 * r
			if r > 0.74 and r < 0.985:
				v = maxf(v, 17.0 * smoothstep(0.075, 0.055, turn) * smoothstep(0.74, 0.78, r) * smoothstep(0.985, 0.955, r))
			h[y * n + x] = v + 1.1 * noise.get_noise_2d(x, y)
	h = _blur(h, n, 1)
	var out := Image.create(n, n, true, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var r := (Vector2(x + 0.5, y + 0.5) / (n * 0.5) - Vector2.ONE).length()
			var v := _lit(h, n, x, y, 0.55) * (1.0 + 0.3 * noise.get_noise_2d(x * 2.2, y * 2.2))
			var green := clampf(noise.get_noise_2d(x * 0.8 + 400, y * 0.8) * 1.6, 0.0, 0.5)
			var c := _ramp(v, Color(0.07, 0.06, 0.035), Color(0.47, 0.41, 0.25).lerp(Color(0.33, 0.42, 0.3), green), Color(0.93, 0.86, 0.6))
			if r < 0.725 or (r > 0.8 and r < 0.812):
				c = Color(0.02, 0.018, 0.012)
			c.a = smoothstep(0.7, 0.725, r) * smoothstep(0.995, 0.975, r)
			out.set_pixel(x, y, c)
	return out


## The field inside the rim, in grey (coloured when drawn): hollow, dark at the edge, brushed.
func _field() -> Image:
	var n := 128
	var out := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.05
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) / (n * 0.5) - Vector2.ONE
			var r := p.length()
			var v := lerpf(1.0, 0.3, smoothstep(0.25, 1.0, r)) + 0.22 * p.dot(Vector2(0.6, 0.8)) * smoothstep(0.3, 1.0, r)
			v *= 1.0 + 0.28 * noise.get_noise_2d(x, y * 0.6)
			out.set_pixel(x, y, Color(v, v, v, smoothstep(1.0, 0.97, r)))
	return out
