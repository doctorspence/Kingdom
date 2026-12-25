extends RefCounted
## Paints the witch hunters' textures: old cracked leather, coarse woven cloth, beaten steel. Each is
## a grey tile (the colour comes from the part it is on) with a matching bump map.

const SIZE := 512
const DIR := "res://assets/characters/witch_hunter/textures/"


static func _noise(seed_: int, freq: float, octaves := 4, type := FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> PackedByteArray:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = freq
	n.noise_type = type
	n.fractal_octaves = octaves
	return n.get_seamless_image(SIZE, SIZE, false, false, 0.2).get_data()


static func _save(name_: String, height: PackedByteArray, colour: PackedByteArray, bump: float) -> void:
	var c := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, colour)
	c.save_png(DIR + name_ + ".png")
	var h := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_L8, height)
	h.convert(Image.FORMAT_RGBA8)
	h.bump_map_to_normal_map(bump)
	h.convert(Image.FORMAT_RGB8)
	h.save_png(DIR + name_ + "_n.png")


## Paints those named (leather, cloth, steel), or all of them.
static func paint_all(only: Array = []) -> void:
	if only.is_empty() or "leather" in only:
		_leather()
	if only.is_empty() or "cloth" in only:
		_cloth()
	if only.is_empty() or "steel" in only:
		_steel()


static func _put(out: PackedByteArray, i: int, v: float, tint := Vector3.ONE) -> void:
	out[i * 3] = int(clampf(v * tint.x, 0.0, 1.0) * 255.0)
	out[i * 3 + 1] = int(clampf(v * tint.y, 0.0, 1.0) * 255.0)
	out[i * 3 + 2] = int(clampf(v * tint.z, 0.0, 1.0) * 255.0)


## Creases where it has bent for years, a fine grain, scuffs worn pale.
static func _leather() -> void:
	var crease := _noise(3, 0.010, 3)
	var crack := _noise(8, 0.035, 2)
	var grain := _noise(5, 0.16, 2, FastNoiseLite.TYPE_CELLULAR)
	var wear := _noise(11, 0.012, 5)
	var height := PackedByteArray()
	height.resize(SIZE * SIZE)
	var col := PackedByteArray()
	col.resize(SIZE * SIZE * 3)
	for i in SIZE * SIZE:
		var fold := 1.0 - smoothstep(0.0, 0.055, absf(crease[i] / 255.0 - 0.5))
		var thin := 1.0 - smoothstep(0.0, 0.045, absf(crack[i] / 255.0 - 0.5))
		var g := grain[i] / 255.0
		var w := smoothstep(0.30, 0.90, wear[i] / 255.0)
		height[i] = int(clampf(0.60 - 0.10 * fold - 0.10 * thin * w + 0.34 * g, 0.0, 1.0) * 255.0)
		var v := 0.64 + 0.20 * (g - 0.5) - 0.045 * fold - 0.05 * thin * w + 0.20 * w
		_put(col, i, v, Vector3(1.0, 0.985, 0.95))
	_save("wh_leather", height, col, 5.0)


## Thick uneven threads over and under, with worn and stained patches.
static func _cloth() -> void:
	var slub := _noise(21, 0.05, 2)
	var stain := _noise(23, 0.010, 4)
	var wrinkle := _noise(27, 0.014, 2)
	var height := PackedByteArray()
	height.resize(SIZE * SIZE)
	var col := PackedByteArray()
	col.resize(SIZE * SIZE * 3)
	const THREAD := 8
	for y in SIZE:
		for x in SIZE:
			var i := y * SIZE + x
			var s := slub[i] / 255.0 - 0.5
			var over := (x / THREAD + y / THREAD) % 2 == 0
			var tx := sin(PI * (float(x % THREAD) + 0.5) / THREAD)
			var ty := sin(PI * (float(y % THREAD) + 0.5) / THREAD)
			var h := (tx * 0.75 + ty * 0.25) if over else (ty * 0.75 + tx * 0.25)
			var wr := 1.0 - smoothstep(0.0, 0.10, absf(wrinkle[i] / 255.0 - 0.5))
			height[i] = int(clampf(0.22 + 0.40 * h + 0.35 * s + 0.16 * wr, 0.0, 1.0) * 255.0)
			var v := 0.56 + 0.24 * h + 0.30 * s + 0.34 * (stain[i] / 255.0 - 0.5) + (0.03 if over else -0.03)
			_put(col, i, v, Vector3(1.0, 0.99, 0.96))
	_save("wh_cloth", height, col, 3.0)


## Hammer marks, scratches, rust in the hollows.
static func _steel() -> void:
	var dent := _noise(31, 0.028, 2, FastNoiseLite.TYPE_CELLULAR)
	var spot := _noise(33, 0.014, 5)
	var scr := _noise(37, 0.09, 2)
	var height := PackedByteArray()
	height.resize(SIZE * SIZE)
	var col := PackedByteArray()
	col.resize(SIZE * SIZE * 3)
	for y in SIZE:
		for x in SIZE:
			var i := y * SIZE + x
			var d := dent[i] / 255.0
			var streak := scr[((y * 6) % SIZE) * SIZE + x] / 255.0
			var rust := smoothstep(0.50, 0.92, spot[i] / 255.0 + 0.25 * (scr[i] / 255.0 - 0.5))
			height[i] = int(clampf(0.35 + 0.45 * d - 0.10 * rust, 0.0, 1.0) * 255.0)
			var v := 0.60 + 0.22 * d + 0.34 * (streak - 0.5) - 0.20 * rust
			_put(col, i, v, Vector3(1, 1, 1).lerp(Vector3(1.08, 0.80, 0.62), rust * 0.75))
	_save("wh_steel", height, col, 2.5)
