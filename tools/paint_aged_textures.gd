extends SceneTree
## The chests' aged oak, planks and rusty iron (game/world/chest_*.gdshader) baked into ordinary textures,
## so doors, gates, furniture, barrels, carts, the Gullet's timbers and the Outpost share their look with
## the standard materials they already use (owner, 2026-12-25). Houses and other surfaces are not touched.
## Writes assets/textures_aged/ and overwrites the Outpost's oak_stained, oak_weathered and iron textures.
##   Godot_console.exe --headless --path . --script res://tools/paint_aged_textures.gd

const DST := "res://assets/textures_aged/"
const OUTPOST := "res://assets/outpost/materials/textures/"
const DARK := Color(0.125, 0.092, 0.066)
const MID := Color(0.285, 0.215, 0.153)
const LIGHT := Color(0.37, 0.288, 0.21)

var _scan: Image
var _noise := {}


func _initialize() -> void:
	for d in ["oak", "planks", "iron"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DST + d))
	_scan = _load("res://assets/textures/wood/color.jpg", 512)
	for k in [["blotch", 0.006, 1], ["fine", 0.03, 2], ["grit", 0.22, 3], ["warp", 0.012, 4]]:
		var n := FastNoiseLite.new()
		n.frequency = k[1]
		n.seed = k[2]
		n.fractal_octaves = 4
		_noise[k[0]] = n.get_seamless_image(1024, 1024)
	_save(_wood(false, Color.WHITE), DST + "oak/color.png")
	_save(_wood(true, Color.WHITE), DST + "planks/color.png")
	_save(_wood_normal(false), DST + "oak/normal.png")
	_save(_wood_normal(true), DST + "planks/normal.png")
	_save(_iron(), DST + "iron/color.png")
	# The Outpost's materials multiply nothing, so its two oaks carry their own tone.
	_save(_wood(false, Color(0.9, 0.84, 0.8)), OUTPOST + "oak_stained.png")
	_save(_wood(false, Color(1.18, 1.18, 1.18)), OUTPOST + "oak_weathered.png")
	_save(_iron(), OUTPOST + "iron.png")
	quit()


func _load(path: String, size: int) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return img


func _save(img: Image, path: String) -> void:
	img.save_png(ProjectSettings.globalize_path(path))
	print("painted ", path)


func _n(key: String, x: int, y: int) -> float:
	return (_noise[key] as Image).get_pixel(posmod(x, 1024), posmod(y, 1024)).r


## Six boards to a tile when `planks`: which board, and how far (pixels) from its joint.
func _board(y: int) -> Vector2:
	var w := 1024.0 / 6.0
	var f := fposmod(y, w)
	return Vector2(int(y / w), minf(f, w - f))


func _wood(planks: bool, tone: Color) -> Image:
	var img := Image.create(1024, 1024, false, Image.FORMAT_RGB8)
	for y in 1024:
		var b := _board(y)
		var shift := int(b.x * 317.0) if planks else 0
		var shade := 1.0 + (fposmod(b.x * 0.618, 1.0) - 0.5) * 0.3 if planks else 1.0
		for x in 1024:
			var wob := int((_n("warp", x, y) - 0.5) * 22.0)
			var s := _scan.get_pixel(posmod(x + shift, 512), posmod(y + wob, 512))
			var ridge := smoothstep(0.12, 0.30, s.r * 0.35 + s.g * 0.4 + s.b * 0.25)
			var c := DARK.lerp(MID, 0.55 + 0.45 * smoothstep(0.0, 0.7, ridge))
			c = c.lerp(LIGHT, smoothstep(0.6, 1.0, ridge) * 0.35)
			var m := shade * lerpf(0.9, 1.08, _n("fine", x + 311, y))
			# Greasy blotches, grit, and drying cracks that open and close along the grain.
			m *= lerpf(1.0, 0.82, smoothstep(0.42, 0.82, _n("blotch", x, y) + (_n("fine", x, y) - 0.5) * 0.3))
			m *= 1.0 - 0.22 * smoothstep(0.72, 0.84, _n("grit", x, y))
			var crack := 1.0 - smoothstep(0.004, 0.014, absf(_n("warp", int(x * 0.35), y * 3) - 0.5))
			m *= 1.0 - 0.6 * crack * smoothstep(0.55, 0.68, _n("blotch", x + 500, y + 200))
			if planks:
				m *= lerpf(0.25, 1.0, smoothstep(1.0, 7.0, b.y + (_n("fine", x, y) - 0.5) * 4.0))
			img.set_pixel(x, y, Color(c.r * m * tone.r, c.g * m * tone.g, c.b * m * tone.b))
	return img


func _wood_normal(planks: bool) -> Image:
	var scan := _load("res://assets/textures/wood/normal.jpg", 512)
	var img := Image.create(1024, 1024, false, Image.FORMAT_RGB8)
	for y in 1024:
		var b := _board(y)
		var f := fposmod(y, 1024.0 / 6.0)
		var groove := (1.0 - smoothstep(1.0, 9.0, b.y)) * (-1.0 if f < 85.0 else 1.0) if planks else 0.0
		var shift := int(b.x * 317.0) if planks else 0
		for x in 1024:
			var wob := int((_n("warp", x, y) - 0.5) * 22.0)
			var s := scan.get_pixel(posmod(x + shift, 512), posmod(y + wob, 512))
			var v := Vector3((s.r - 0.5) * 0.9, (s.g - 0.5) * 0.9 + groove * 0.3, 0.5).normalized()
			img.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))
	return img


func _iron() -> Image:
	var img := Image.create(512, 512, false, Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			var c := Color(0.11, 0.105, 0.10).lerp(Color(0.25, 0.235, 0.22), _n("fine", x * 2, y * 2))
			var rust := smoothstep(0.55, 0.72, _n("blotch", x * 2, y * 2) + (_n("grit", x * 2, y * 2) - 0.5) * 0.25)
			c = c.lerp(Color(0.20, 0.11, 0.07).lerp(Color(0.33, 0.19, 0.10), _n("grit", x * 2 + 90, y * 2)), rust * 0.6)
			c = c.lerp(Color(0.085, 0.07, 0.05), smoothstep(0.55, 0.7, _n("blotch", x * 2 + 700, y * 2 + 100)) * 0.4)
			img.set_pixel(x, y, c)
	return img
