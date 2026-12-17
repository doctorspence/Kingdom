extends SceneTree
## Paints the blood pictures in assets/vfx/blood (splats, streaks, pools, small drops, noise).
## Only needed again to change how they look:
##   Godot_console.exe --headless --path . --script res://tools/blood/bake_blood.gd
## then open the editor once (or run --import) so Godot picks the new files up.
##
## Every splat is a field of soft blobs added together and cut at a level, so drops that touch
## run into each other the way liquid does. "Up" in each picture is the way the blood flew.

const OUT := "res://assets/vfx/blood/"
const THICK := Color(0.20, 0.008, 0.010)
const THIN := Color(0.44, 0.030, 0.022)
const CUT := 0.24

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for i in 4:
		rng.seed = 100 + i * 7
		_save("splat_%d" % i, _splat(512), 512, 1.0)
	for i in 3:
		rng.seed = 300 + i * 13
		_save("streak_%d" % i, _streak(512), 512, 1.0)
	for i in 2:
		rng.seed = 500 + i * 5
		_save("pool_%d" % i, _pool(512), 512, 0.35)
	_drops()
	_noise()
	var orm := Image.create(4, 4, false, Image.FORMAT_RGB8)
	orm.fill(Color(1.0, 0.26, 0.0))
	orm.save_png(OUT + "wet_orm.png")
	print("blood pictures saved")
	quit()


func _field(size: int) -> PackedFloat32Array:
	var f := PackedFloat32Array()
	f.resize(size * size)
	return f


## Add one soft blob (an ellipse: `along` is its long axis, `ratio` how much longer it is).
func _blob(f: PackedFloat32Array, size: int, at: Vector2, r: float, along := Vector2.UP, ratio := 1.0, strength := 1.0) -> void:
	var reach := r * 1.7 * maxf(ratio, 1.0)
	var x0 := maxi(0, int(at.x - reach))
	var x1 := mini(size - 1, int(at.x + reach) + 1)
	var y0 := maxi(0, int(at.y - reach))
	var y1 := mini(size - 1, int(at.y + reach) + 1)
	var side := Vector2(-along.y, along.x)
	var rr := r * 1.7
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var d := Vector2(x + 0.5, y + 0.5) - at
			var q := (d.dot(along) / ratio) ** 2 + d.dot(side) ** 2
			q /= rr * rr
			if q < 1.0:
				f[y * size + x] += (1.0 - q) * (1.0 - q) * strength


## A thrown finger of blood: thick at the root, thin, then a bead at the end.
func _finger(f: PackedFloat32Array, size: int, from: Vector2, dir: Vector2, length: float, width: float) -> void:
	var steps := maxi(4, int(length / maxf(width * 0.5, 1.0)))
	var bend := rng.randf_range(-0.25, 0.25)
	var p := from
	var d := dir
	for i in steps:
		var k := float(i) / steps
		var w := width * lerpf(1.0, 0.28, pow(k, 0.6)) * rng.randf_range(0.85, 1.15)
		_blob(f, size, p, w, d, 1.5, 0.75)
		d = d.rotated(bend / steps)
		p += d * length / steps
		if k > 0.45 and rng.randf() < 0.10:
			p += d * width * rng.randf_range(0.8, 2.0)  # a break: the liquid has come apart
	_blob(f, size, p, width * rng.randf_range(0.45, 0.8), d, rng.randf_range(1.1, 1.8))


func _splat(size: int) -> PackedFloat32Array:
	var f := _field(size)
	var c := Vector2(size, size) * 0.5
	var r := size * 0.072
	for i in 9:
		_blob(f, size, c + Vector2.from_angle(rng.randf() * TAU) * r * rng.randf_range(0.0, 0.9), r * rng.randf_range(0.45, 0.95))
	for i in rng.randi_range(20, 30):
		var a := rng.randf() * TAU
		var d := Vector2.from_angle(a)
		_finger(f, size, c + d * r * 0.8, d, size * rng.randf_range(0.04, 0.22) * rng.randf_range(0.6, 1.1), size * rng.randf_range(0.008, 0.022))
	for i in 190:
		var a := rng.randf() * TAU
		var d := Vector2.from_angle(a)
		var far := size * lerpf(0.10, 0.46, pow(rng.randf(), 0.9))
		_blob(f, size, c + d * far, size * lerpf(0.0035, 0.015, pow(rng.randf(), 3.0)), d, rng.randf_range(1.0, 2.0))
	return f


## Thrown one way (up): a ragged body low in the picture, long fingers and drops ahead of it.
func _streak(size: int) -> PackedFloat32Array:
	var f := _field(size)
	var c := Vector2(size * 0.5, size * 0.76)
	for i in 8:
		_blob(f, size, c + Vector2(rng.randf_range(-0.09, 0.09), rng.randf_range(-0.10, 0.06)) * size, size * rng.randf_range(0.02, 0.042), Vector2.UP, rng.randf_range(1.0, 2.2))
	for i in rng.randi_range(16, 22):
		var d := Vector2.UP.rotated(rng.randfn(0.0, 0.26))
		_finger(f, size, c + Vector2(rng.randf_range(-0.10, 0.10) * size, rng.randf_range(-0.08, 0.02) * size), d, size * rng.randf_range(0.10, 0.46), size * rng.randf_range(0.007, 0.018))
	for i in 210:
		var d := Vector2.UP.rotated(rng.randfn(0.0, 0.30))
		var far := size * lerpf(0.08, 0.68, pow(rng.randf(), 0.75))
		_blob(f, size, c + d * far, size * lerpf(0.003, 0.013, pow(rng.randf(), 3.0)), d, rng.randf_range(1.2, 3.6))
	return f


func _pool(size: int) -> PackedFloat32Array:
	var f := _field(size)
	var c := Vector2(size, size) * 0.5
	for i in 16:
		var a := rng.randf() * TAU
		_blob(f, size, c + Vector2.from_angle(a) * size * rng.randf_range(0.0, 0.17), size * rng.randf_range(0.09, 0.17), Vector2.from_angle(rng.randf() * TAU), rng.randf_range(1.0, 1.4), 0.8)
	for i in 7:
		var a := rng.randf() * TAU
		_blob(f, size, c + Vector2.from_angle(a) * size * rng.randf_range(0.2, 0.3), size * rng.randf_range(0.03, 0.06), Vector2.from_angle(a), rng.randf_range(1.0, 2.0))
	for i in 14:
		_blob(f, size, c + Vector2.from_angle(rng.randf() * TAU) * size * rng.randf_range(0.36, 0.46), size * rng.randf_range(0.004, 0.012))
	return f


func _shade(f: PackedFloat32Array, size: int, soft: float) -> Array[Image]:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi() % 1000
	noise.frequency = 7.0 / size
	noise.fractal_octaves = 4
	var col := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var thick := PackedFloat32Array()
	thick.resize(size * size)
	for y in size:
		for x in size:
			var v := f[y * size + x]
			var n := noise.get_noise_2d(x, y)
			if v > 0.02:
				v += n * 0.10
			var a := smoothstep(CUT, CUT + 0.07, v)
			# deeper in the middle; a dark line where the edge dries first
			var t := clampf((v - CUT) / 0.9, 0.0, 1.0)
			var rim := smoothstep(CUT + 0.02, CUT + 0.10, v) * (1.0 - smoothstep(CUT + 0.10, CUT + 0.26, v))
			var depth := clampf(0.25 + sqrt(t) * 0.75 + rim * 0.35 + n * 0.22, 0.0, 1.0)
			var c := THIN.lerp(THICK, depth)
			c.a = a * lerpf(0.86, 0.98, depth)
			col.set_pixel(x, y, c)
			thick[y * size + x] = a * (0.35 + 0.65 * sqrt(t))
	var nrm := Image.create(size, size, false, Image.FORMAT_RGB8)
	var k := 3.2 * soft
	for y in size:
		for x in size:
			var l := thick[y * size + maxi(x - 1, 0)]
			var r := thick[y * size + mini(x + 1, size - 1)]
			var u := thick[maxi(y - 1, 0) * size + x]
			var d := thick[mini(y + 1, size - 1) * size + x]
			var v := Vector3((l - r) * k, (d - u) * k, 1.0).normalized()
			nrm.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))
	return [col, nrm]


func _save(name: String, f: PackedFloat32Array, size: int, soft: float) -> void:
	var both := _shade(f, size, soft)
	both[0].save_png(OUT + name + ".png")
	both[1].save_png(OUT + name + "_n.png")
	print(name)


## 8 x 4 small marks in one picture: the top two rows fell straight down (round), the lower two
## came in at a slant (long, with a tail ahead).
func _drops() -> void:
	var cell := 128
	var col := Image.create(cell * 8, cell * 4, false, Image.FORMAT_RGBA8)
	var nrm := Image.create(cell * 8, cell * 4, false, Image.FORMAT_RGB8)
	for i in 32:
		rng.seed = 900 + i
		var f := _field(cell)
		var c := Vector2(cell, cell) * 0.5
		if i < 16:
			var r := cell * rng.randf_range(0.17, 0.23)
			_blob(f, cell, c, r, Vector2.from_angle(rng.randf() * TAU), rng.randf_range(1.0, 1.15), 1.3)
			for k in rng.randi_range(6, 15):  # the crown of little spikes round a drop that fell far
				var d := Vector2.from_angle(rng.randf() * TAU)
				_blob(f, cell, c + d * r * rng.randf_range(1.1, 1.45), cell * rng.randf_range(0.018, 0.04), d, rng.randf_range(1.2, 2.2), 0.8)
			for k in rng.randi_range(1, 6):
				_blob(f, cell, c + Vector2.from_angle(rng.randf() * TAU) * cell * rng.randf_range(0.32, 0.44), cell * rng.randf_range(0.012, 0.03))
		else:
			c = Vector2(cell * 0.5, cell * 0.64)
			_blob(f, cell, c, cell * rng.randf_range(0.10, 0.14), Vector2.UP, rng.randf_range(1.5, 2.1), 1.3)
			_finger(f, cell, c + Vector2.UP * cell * 0.14, Vector2.UP, cell * rng.randf_range(0.14, 0.30), cell * rng.randf_range(0.035, 0.055))
			for k in rng.randi_range(0, 3):
				_finger(f, cell, c + Vector2(rng.randf_range(-0.06, 0.06), -0.14) * cell, Vector2.UP.rotated(rng.randf_range(-0.2, 0.2)), cell * rng.randf_range(0.08, 0.2), cell * 0.022)
		var both := _shade(f, cell, 0.8)
		var at := Vector2i((i % 8) * cell, (i / 8) * cell)
		col.blit_rect(both[0], Rect2i(0, 0, cell, cell), at)
		nrm.blit_rect(both[1], Rect2i(0, 0, cell, cell), at)
	col.save_png(OUT + "drops.png")
	nrm.save_png(OUT + "drops_n.png")


## Seamless noise for the liquid in the air, the soaked cloth and the raw flesh:
## red = stringy (for torn liquid), green = cloudy, blue = fine grain.
func _noise() -> void:
	var size := 256
	var ridged := FastNoiseLite.new()
	ridged.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridged.frequency = 0.012
	ridged.fractal_octaves = 3
	var cloud := FastNoiseLite.new()
	cloud.frequency = 0.014
	cloud.fractal_octaves = 4
	var fine := FastNoiseLite.new()
	fine.frequency = 0.06
	var a := ridged.get_seamless_image(size, size)
	var b := cloud.get_seamless_image(size, size)
	var c := fine.get_seamless_image(size, size)
	var out := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			out.set_pixel(x, y, Color(a.get_pixel(x, y).r, b.get_pixel(x, y).r, c.get_pixel(x, y).r))
	out.save_png(OUT + "blood_noise.png")
