extends RefCounted
## Round 3 verge-plant atlas (env-B): one 1024x1024 hand-painted texture (4 x 4 cells of 256 px) so every verge plant,
## root flare and leaf-litter patch of a 48 m patch is ONE draw call. Cells 0-2 and 7 are PlantKit's code-painted
## cards (bracken, foxglove, dock, cow parsley); nettle, wildflowers, litter and bark are drawn here with the same
## helpers and the same painterly finish. Same look and material settings as the round-2 atlas (r2_plants/).

const PK := preload("res://game/world/plant_kit.gd")
const Painterly := preload("res://game/world/painterly.gd")

const CELL := 256
const SIZE := 1024
const INSET := 2.0

const BRACKEN := 0
const FOXGLOVE := 8
const DOCK := 9
const NETTLE := 3
const WILD := 4
const LITTER := 5
const BARK := 6
const PARSLEY := 7

static var _mat: StandardMaterial3D = null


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
	var img := BakeCache.image("r3_atlas_v2", [
		"res://levels/tithelands/overhaul/r3_plants/r3_atlas.gd",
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
	for cell in 10:
		var src: Image
		match cell:
			BRACKEN: src = _from_kit("bracken")
			PARSLEY: src = _from_kit("cow_parsley")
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


static func _draw(cell: int) -> Image:
	var img := Image.create(CELL, CELL, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9300 + cell * 37
	match cell:
		NETTLE:
			# three upright stems with opposite toothed heart leaves, smaller towards the top, a few pale catkin tassels
			for s in 3:
				var x := 52.0 + s * 76.0 + rng.randf_range(-8, 8)
				var top := Vector2(x + rng.randf_range(-14, 14), rng.randf_range(30, 80))
				PK._line(img, Vector2(x, 255), top, 1.5, Color(0.22, 0.3, 0.14))
				for k in 7:
					var t := 0.1 + k * 0.13
					var p := Vector2(x, 255).lerp(top, t)
					var sz := 24.0 - k * 2.2
					for sgn: float in [-1.0, 1.0]:
						var a := -PI * 0.5 + sgn * (1.0 - k * 0.07)
						var col := Color(0.16, 0.29, 0.11).lerp(Color(0.3, 0.42, 0.17), rng.randf())
						PK._blob(img, p + Vector2.from_angle(a) * sz * 0.55, sz, sz * 0.62, a, col, 0.18)
						PK._line(img, p, p + Vector2.from_angle(a) * sz * 0.9, 1.0, col.lightened(0.15))
				for k in 2:
					PK._blob(img, top + Vector2(rng.randf_range(-6, 6), 12 + k * 9), 2.5, 7.0, 0.1, Color(0.5, 0.56, 0.34), 0.1)
		WILD:
			# short strap leaves and thin stems carrying small flowers: ox-eye white, buttercup yellow, vetch violet, clover pink
			for i in 7:
				var x := 26.0 + i * 34.0 + rng.randf_range(-6, 6)
				PK._blob(img, Vector2(x, 232), 8.0, 24.0, rng.randf_range(-0.35, 0.35), Color(0.22, 0.34, 0.14).lerp(Color(0.34, 0.46, 0.2), rng.randf()), 0.1)
			var cols := [Color(0.9, 0.88, 0.8), Color(0.82, 0.68, 0.16), Color(0.5, 0.4, 0.68), Color(0.78, 0.5, 0.58), Color(0.9, 0.88, 0.8), Color(0.82, 0.68, 0.16)]
			for i in 6:
				var x := 30.0 + i * 38.0 + rng.randf_range(-6, 6)
				var top := Vector2(x + rng.randf_range(-12, 12), rng.randf_range(70, 170))
				PK._line(img, Vector2(x, 245), top, 1.0, Color(0.26, 0.38, 0.17))
				var col: Color = cols[i]
				for k in 6:
					PK._blob(img, top + Vector2.from_angle(k * TAU / 6.0 + 0.3) * 7.0, 8.0, 4.0, k * TAU / 6.0 + 0.3, col, 0.1)
				PK._blob(img, top, 4.0, 4.0, 0.0, Color(0.8, 0.62, 0.14) if i % 3 == 0 else col.darkened(0.2), 0.0)
		LITTER:
			# flat patch of fallen leaves: brown, ochre, rust, dark wet brown; thins out to a ragged rim (alpha cut-outs)
			var pal := [Color(0.34, 0.22, 0.1), Color(0.46, 0.32, 0.13), Color(0.4, 0.17, 0.08), Color(0.22, 0.15, 0.08), Color(0.52, 0.4, 0.18), Color(0.3, 0.26, 0.1)]
			for i in 330:
				var c := Vector2(128, 128) + Vector2.from_angle(rng.randf() * TAU) * (pow(rng.randf(), 0.7) * 118.0)
				PK._blob(img, c, rng.randf_range(8.0, 15.0), rng.randf_range(4.5, 8.0), rng.randf() * TAU, pal[rng.randi() % pal.size()], 0.15)
		FOXGLOVE:
			# a leafy rosette at the foot, three spires of muted purple-pink bells (drooping, smaller and greener towards the tip)
			for i in 7:
				var a := -PI * 0.5 + (i - 3) * 0.36 + rng.randf_range(-0.1, 0.1)
				PK._blob(img, Vector2(128, 248) + Vector2.from_angle(a) * 34.0, 40.0, 14.0, a, Color(0.2, 0.32, 0.14).lerp(Color(0.3, 0.42, 0.2), rng.randf()), 0.15)
			for sp: Vector2 in [Vector2(92, 24), Vector2(158, 46), Vector2(196, 96)]:
				var x0: float = sp.x
				PK._line(img, Vector2(x0 + 6, 235), Vector2(x0, sp.y), 2.0, Color(0.3, 0.4, 0.2))
				var yy := 205.0
				var k := 0
				while yy > sp.y + 8.0:
					var t := 1.0 - (yy - sp.y) / (205.0 - sp.y)
					var sz := lerpf(11.0, 4.5, t)
					var sgn := 1.0 if k % 2 == 0 else -1.0
					var sx := x0 + 6.0 * (1.0 - t) + sgn * 7.0
					var col := Color(0.6, 0.36, 0.55).lerp(Color(0.76, 0.5, 0.68), rng.randf())
					if t > 0.85:
						col = Color(0.34, 0.44, 0.22)
					PK._blob(img, Vector2(sx, yy), sz * 1.3, sz * 0.8, PI * 0.5 - sgn * 0.5, col, 0.2)
					PK._blob(img, Vector2(sx, yy + sz * 0.7), sz * 0.45, sz * 0.4, 0.0, Color(0.88, 0.8, 0.82), 0.0)
					yy -= lerpf(15.0, 9.0, t)
					k += 1
		DOCK:
			# a rust-brown seed spike behind a fan of broad matte-green leaves with pale midribs
			PK._line(img, Vector2(128, 250), Vector2(128, 18), 2.0, Color(0.42, 0.28, 0.14))
			for k in 17:
				var yk := 30.0 + k * 8.0
				var sg := 1.0 if k % 2 == 0 else -1.0
				PK._blob(img, Vector2(128 + sg * 6, yk), 8.0, 5.0, sg * 0.6, Color(0.34, 0.22, 0.11).lerp(Color(0.44, 0.3, 0.15), rng.randf()), 0.15)
			var ang := [-1.05, -0.6, 0.6, 1.05, -0.2, 0.25]
			for i in 6:
				var a: float = -PI * 0.5 + float(ang[i])
				var ln := 74.0 - absf(float(ang[i])) * 14.0
				var c := Vector2(128, 252) + Vector2.from_angle(a) * ln * 0.85
				var col := Color(0.24, 0.38, 0.15).lerp(Color(0.33, 0.46, 0.2), rng.randf())
				PK._blob(img, c, ln, 32.0, a, col, 0.12)
				PK._line(img, Vector2(128, 252), Vector2(128, 252) + Vector2.from_angle(a) * ln * 1.7, 1.0, Color(0.52, 0.6, 0.34))
		BARK:
			img.fill(Color(0.21, 0.16, 0.12, 1.0))
			for i in 150:
				var x := rng.randf() * CELL
				var y := rng.randf() * CELL
				PK._line(img, Vector2(x, y), Vector2(x + rng.randf_range(-3, 3), y + rng.randf_range(20, 70)), 1.0, Color(0.1, 0.08, 0.07).lerp(Color(0.34, 0.27, 0.2), rng.randf()))
			for i in 30:  # a little moss
				PK._blob(img, Vector2(rng.randf() * CELL, rng.randf() * CELL), rng.randf_range(8, 18), rng.randf_range(5, 10), rng.randf() * TAU, Color(0.17, 0.25, 0.1), 0.2)
	if cell != BARK:
		Painterly.card(img)
	return img
