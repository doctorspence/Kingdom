extends RefCounted
## Round 2 plant atlas (env-B): one 1024x1024 hand-painted texture holding every hedge, bush, crop, weed and
## hay cell, so all of the round-2 vegetation of a patch is ONE draw call (one material, one merged mesh).
## Cells (4 x 4, 256 px each; index = row * 4 + col). Cells 5, 6, 8, 9, 10, 12 are copied from PlantKit's
## code-painted cards; the rest are drawn here with the same helpers and the same painterly finish.

const PK := preload("res://game/world/plant_kit.gd")
const Painterly := preload("res://game/world/painterly.gd")

const CELL := 256
const SIZE := 1024
const INSET := 2.0

const HAWTHORN := 0
const BLACKTHORN := 1
const HAZEL := 2
const GORSE := 3
const ELDER := 4
const HOLLY := 5
const BRAMBLE := 6
const CROP := 7
const TUSSOCK := 8
const THISTLE := 9
const DOCK := 10
const HAY := 11
const PARSLEY := 12
const CROP_GOLD := 13
const BARK := 14
const RUSH := 15

static var _mat: StandardMaterial3D = null


## A uv inside a cell (u, v in 0..1 of the cell) as atlas uv.
static func uv(cell: int, u: float, v: float) -> Vector2:
	var cx := cell % 4
	var cy := cell / 4
	return Vector2(
		(cx * CELL + INSET + u * (CELL - 2.0 * INSET)) / SIZE,
		(cy * CELL + INSET + v * (CELL - 2.0 * INSET)) / SIZE)


static func material() -> StandardMaterial3D:
	if _mat != null:
		return _mat
	var m := StandardMaterial3D.new()
	var img := BakeCache.image("r2_atlas_v1", [
		"res://levels/tithelands/overhaul/r2_plants/r2_atlas.gd",
		"res://game/world/plant_kit.gd",
		"res://game/world/painterly.gd"], func() -> Image: return _build())
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	m.metallic_specular = 0.15
	m.backlight_enabled = true
	m.backlight = Color(0.16, 0.2, 0.07)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	m.distance_fade_min_distance = 1.8  # (as PlantKit.NEAR_GONE and NEAR_SOLID)
	m.distance_fade_max_distance = 2.3
	_mat = m
	return m


static func _build() -> Image:
	var atlas := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	atlas.fill(Color(0, 0, 0, 0))
	for cell in 16:
		var src: Image
		match cell:
			HOLLY: src = _from_kit("holly")
			BRAMBLE: src = _from_kit("bramble")
			TUSSOCK: src = _from_kit("tussock")
			THISTLE: src = _from_kit("thistle")
			DOCK: src = _from_kit("dock")
			PARSLEY: src = _from_kit("cow_parsley")
			RUSH: src = _from_kit("rush")
			_: src = _draw(cell)
		atlas.blit_rect(src, Rect2i(0, 0, CELL, CELL), Vector2i((cell % 4) * CELL, (cell / 4) * CELL))
	atlas.generate_mipmaps()
	return atlas


static func _from_kit(name: String) -> Image:
	var img: Image = PK._texture(name).get_image()
	img.clear_mipmaps()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


static func _blank() -> Image:
	var img := Image.create(CELL, CELL, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


## One painted cell. Fixed seeds, so the atlas is the same every build.
static func _draw(cell: int) -> Image:
	var img := _blank()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7100 + cell * 31
	match cell:
		HAWTHORN:
			_twigs(img, rng, Color(0.22, 0.15, 0.11), 9)
			for i in 84:
				var c := Vector2(128, 140) + Vector2.from_angle(rng.randf() * TAU) * pow(rng.randf(), 0.6) * 112.0
				_lobed(img, c, rng.randf() * TAU, rng.randf_range(11.0, 16.0), Color(0.24, 0.36, 0.14).lerp(Color(0.44, 0.54, 0.22), rng.randf()))
			for i in 9:  # blossom clusters, muted
				var c := Vector2(128, 130) + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 100.0
				for k in 5:
					PK._blob(img, c + Vector2.from_angle(k * TAU / 5.0) * 3.2, 3.4, 3.2, 0.0, Color(0.88, 0.85, 0.78), 0.0)
			for i in 7:  # haws
				var c := Vector2(128, 130) + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 100.0
				PK._blob(img, c, 3.6, 3.6, 0.0, Color(0.52, 0.1, 0.08), 0.0)
		BLACKTHORN:
			_twigs(img, rng, Color(0.13, 0.1, 0.1), 16)
			for i in 110:
				var c := Vector2(128, 140) + Vector2.from_angle(rng.randf() * TAU) * pow(rng.randf(), 0.55) * 112.0
				PK._blob(img, c, rng.randf_range(8.0, 12.0), rng.randf_range(4.5, 6.5), rng.randf() * TAU, Color(0.12, 0.2, 0.15).lerp(Color(0.22, 0.33, 0.22), rng.randf()), 0.15)
			for i in 26:
				var c := Vector2(128, 130) + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 105.0
				PK._blob(img, c, 3.4, 3.4, 0.0, Color(0.9, 0.9, 0.86), 0.0)
		HAZEL:
			for i in 26:
				var c := Vector2(128, 135) + Vector2.from_angle(rng.randf() * TAU) * pow(rng.randf(), 0.6) * 100.0
				var a := rng.randf() * TAU
				var col := Color(0.27, 0.39, 0.15).lerp(Color(0.46, 0.53, 0.2), rng.randf())
				PK._blob(img, c, rng.randf_range(22.0, 30.0), rng.randf_range(18.0, 24.0), a, col, 0.18)
				PK._line(img, c - Vector2.from_angle(a) * 14.0, c + Vector2.from_angle(a) * 14.0, 1.0, col.lightened(0.18))
			for i in 5:  # catkins
				var c := Vector2(128, 130) + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 90.0
				PK._blob(img, c, 5.0, 14.0, rng.randf_range(-0.4, 0.4), Color(0.7, 0.64, 0.34), 0.1)
		GORSE:
			for i in 70:
				var b := Vector2(128 + rng.randf_range(-40, 40), 250)
				var top := Vector2(128, 140) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20.0, 118.0)
				top.y = minf(top.y, 215.0)
				PK._line(img, b, top, 1.0, Color(0.11, 0.2, 0.09).lerp(Color(0.24, 0.33, 0.12), rng.randf()))
			for i in 44:
				var c := Vector2(128, 130) + Vector2.from_angle(rng.randf() * TAU) * pow(rng.randf(), 0.6) * 108.0
				PK._blob(img, c, 3.4, 3.4, 0.0, Color(0.15, 0.24, 0.1), 0.0)
			for i in 28:  # flowers
				var c := Vector2(128, 120) + Vector2.from_angle(rng.randf() * TAU) * pow(rng.randf(), 0.6) * 108.0
				PK._blob(img, c, 4.2, 3.6, rng.randf() * TAU, Color(0.78, 0.64, 0.14), 0.1)
		ELDER:
			PK._line(img, Vector2(128, 255), Vector2(128, 170), 2.0, Color(0.3, 0.27, 0.22))
			for i in 15:
				var c := Vector2(128, 140) + Vector2.from_angle(rng.randf() * TAU) * pow(rng.randf(), 0.6) * 96.0
				var a := rng.randf() * TAU
				var col := Color(0.22, 0.35, 0.15).lerp(Color(0.4, 0.5, 0.24), rng.randf())
				for k in 5:
					var la := a + (k - 2) * 0.5
					PK._blob(img, c + Vector2.from_angle(la) * 12.0, 14.0, 7.0, la, col, 0.15)
			for i in 3:  # cream umbels
				var c := Vector2(128, 120) + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 80.0
				for k in 14:
					PK._blob(img, c + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 17.0, 3.4, 3.4, 0.0, Color(0.88, 0.86, 0.74), 0.0)
		CROP, CROP_GOLD:
			var gold := cell == CROP_GOLD
			for i in 24:
				var x := 12.0 + i * 9.6 + rng.randf_range(-3, 3)
				var lean := rng.randf_range(-18, 18)
				var top := Vector2(x + lean, rng.randf_range(36, 120) if gold else rng.randf_range(80, 150))
				var mid := Vector2(x + lean * 0.3, (255.0 + top.y) * 0.5)
				var col := Color(0.28, 0.4, 0.14).lerp(Color(0.46, 0.55, 0.22), rng.randf()) if not gold else Color(0.5, 0.44, 0.2).lerp(Color(0.72, 0.6, 0.28), rng.randf())
				PK._line(img, Vector2(x, 255), mid, 1.0, col)
				PK._line(img, mid, top, 1.0, col.lightened(0.06))
				if gold:
					PK._blob(img, top + Vector2(0, -3), 4.0, 11.0, lean * 0.02, Color(0.74, 0.6, 0.26), 0.1)
		HAY:
			img.fill(Color(0.74, 0.6, 0.32, 1.0))
			for i in 900:
				var p := Vector2(rng.randf() * CELL, rng.randf() * CELL)
				var a := -PI * 0.5 + rng.randf_range(-0.55, 0.55)
				var col := Color(0.6, 0.48, 0.26).lerp(Color(0.92, 0.8, 0.48), rng.randf())
				PK._line(img, p, p + Vector2.from_angle(a) * rng.randf_range(14.0, 40.0), 1.0, col)
		BARK:
			img.fill(Color(0.25, 0.19, 0.14, 1.0))
			for i in 120:
				var x := rng.randf() * CELL
				var y := rng.randf() * CELL
				PK._line(img, Vector2(x, y), Vector2(x + rng.randf_range(-3, 3), y + rng.randf_range(20, 60)), 1.0, Color(0.14, 0.11, 0.09).lerp(Color(0.38, 0.3, 0.22), rng.randf()))
	if cell != HAY and cell != BARK:
		Painterly.card(img)
	return img


## Thin dark twigs fanning up from the bottom centre (they show through the leaves).
static func _twigs(img: Image, rng: RandomNumberGenerator, col: Color, n: int) -> void:
	for i in n:
		var top := Vector2(128, 150) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(40.0, 115.0)
		top.y = minf(top.y, 230.0)
		PK._line(img, Vector2(128 + rng.randf_range(-10, 10), 255), top, 1.0, col)


## A three-lobed hawthorn leaf.
static func _lobed(img: Image, c: Vector2, rot: float, size: float, col: Color) -> void:
	for k in 3:
		var a := rot + (k - 1) * 0.7
		var lobe := size * (1.0 if k == 1 else 0.72)
		PK._blob(img, c + Vector2.from_angle(a) * lobe * 0.45, lobe * 0.6, lobe * 0.34, a, col, 0.15)
