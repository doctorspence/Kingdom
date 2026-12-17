extends SceneTree
## Textures for the White Knights' other looks (assets/characters/white_knight/wk_looks.gd):
## recoloured copies of the owner's sheet (wk_views.webp) and a few tiling cloths and metals.
##   Godot_console --headless --path . --script res://tools/wk_look_textures.gd   (then --import)

const Atlas := preload("res://assets/characters/white_knight/wk_atlas.gd")
const TEX := "res://assets/characters/white_knight/textures/"
const N := 512

var _a := FastNoiseLite.new()
var _b := FastNoiseLite.new()


func _initialize() -> void:
	for n in [_a, _b]:
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_octaves = 4
	_a.frequency = 1.0
	_b.seed = 7
	_b.frequency = 1.0
	var src := Image.load_from_file(ProjectSettings.globalize_path(TEX + "wk_views.webp"))
	src.convert(Image.FORMAT_RGBA8)
	_views(src, "brown", Color(0.21, 0.125, 0.095), Color(0.21, 0.125, 0.095), Color(0.80, 0.75, 0.66), Color(0.80, 0.75, 0.66))
	_views(src, "parti", Color(0.25, 0.078, 0.066), Color(0.78, 0.71, 0.56), Color(0.25, 0.078, 0.066), Color(0.78, 0.71, 0.56))
	_views(src, "red", Color(0.50, 0.075, 0.055), Color(0.50, 0.075, 0.055), Color(0.86, 0.80, 0.69), Color(0.86, 0.80, 0.69))
	_steel_views(src)
	_mail()
	_tile("steel", _steel)
	_tile("gambeson", _gambeson)
	_tile("brigandine", _brigandine)
	_tile("checker", _checker)
	_tile("linen", _linen)
	_tile("hide", _hide)
	_tile("fur", _fur)
	print("textures made")
	quit()


## Which side of the body (x sign) an atlas pixel shows.
func _side(px: int, py: int) -> float:
	for v in ["front", "back", "side_r", "side_l"]:
		var d: Dictionary = Atlas.VIEWS[v]
		if px >= d.ox - 4 and px < d.ox + d.w + 4 and py < d.oy + d.h + 4:
			match v:
				"front": return px - d.ox - d.cx
				"back": return -(px - d.ox - d.cx)
				"side_r": return -1.0
				_: return 1.0
	return 1.0


## The sheet with its ivory linen dyed and its red cross and trim dyed (right side, left side).
func _views(src: Image, name: String, cloth_r: Color, cloth_l: Color, trim_r: Color, trim_l: Color) -> void:
	var out := src.duplicate() as Image
	for y in src.get_height():
		for x in src.get_width():
			var c := src.get_pixel(x, y)
			var mx := maxf(c.r, maxf(c.g, c.b))
			var sat := 0.0 if mx < 0.001 else (mx - minf(c.r, minf(c.g, c.b))) / mx
			var red := smoothstep(0.58, 0.70, sat) * smoothstep(0.08, 0.16, c.r) * smoothstep(0.54, 0.46, c.g / maxf(c.r, 0.01))
			var left := _side(x, y) > 0.0
			var cloth := (cloth_l if left else cloth_r) * (c.get_luminance() / 0.62)
			var trim := (trim_l if left else trim_r) * clampf(c.r / 0.43, 0.0, 1.25)
			var q := cloth.lerp(trim, red)
			out.set_pixel(x, y, Color(clampf(q.r, 0, 1), clampf(q.g, 0, 1), clampf(q.b, 0, 1), c.a))
	out.save_webp(ProjectSettings.globalize_path(TEX + "wkv_views_%s.webp" % name), true, 0.9)


func _steel_views(src: Image) -> void:
	var out := src.duplicate() as Image
	for y in src.get_height():
		for x in src.get_width():
			var c := src.get_pixel(x, y)
			var l := clampf(pow(maxf(c.r, maxf(c.g, c.b)) * 1.12, 0.9), 0.0, 1.0)
			out.set_pixel(x, y, Color(l * 0.97, l * 0.98, l, c.a))
	out.save_webp(ProjectSettings.globalize_path(TEX + "wkv_views_steel.webp"), true, 0.9)


func _mail() -> void:
	var im := Image.load_from_file(ProjectSettings.globalize_path(TEX + "wk_chainmail.png"))
	im.convert(Image.FORMAT_RGB8)
	for y in im.get_height():
		for x in im.get_width():
			var l := clampf(im.get_pixel(x, y).get_luminance() * 1.3 + 0.04, 0.0, 1.0)
			im.set_pixel(x, y, Color(l * 0.97, l * 0.98, l))
	im.save_png(ProjectSettings.globalize_path(TEX + "wkv_mail.png"))


# ---------------------------------------------------------------- tiles

## Noise that tiles: x and y (0..1) go round two circles in 4-D, made of two 3-D lookups.
func _n(n: FastNoiseLite, u: float, v: float, fx: float, fy: float) -> float:
	var a := TAU * u
	var b := TAU * v
	var p := Vector3(cos(a) * fx, sin(a) * fx, cos(b) * fy) / TAU
	var q := Vector3(sin(b) * fy / TAU + 31.0, p.x + 5.0, p.y + 9.0)
	return (n.get_noise_3dv(p * 1.0) + n.get_noise_3dv(q)) * 0.75


## fn(u, v) -> [Color, height 0..1]; saves the colour and a normal map made from the height.
func _tile(name: String, fn: Callable) -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	var h := PackedFloat32Array()
	h.resize(N * N)
	for y in N:
		for x in N:
			var r: Array = fn.call((x + 0.5) / N, (y + 0.5) / N)
			im.set_pixel(x, y, (r[0] as Color).clamp())
			h[y * N + x] = r[1]
	var nm := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var dx := h[y * N + (x + 1) % N] - h[y * N + (x + N - 1) % N]
			var dy := h[((y + 1) % N) * N + x] - h[((y + N - 1) % N) * N + x]
			var v := Vector3(-dx * 9.0, dy * 9.0, 1.0).normalized()
			nm.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))
	im.save_png(ProjectSettings.globalize_path(TEX + "wkv_%s.png" % name))
	nm.save_png(ProjectSettings.globalize_path(TEX + "wkv_%s_n.png" % name))


func _steel(u: float, v: float) -> Array:
	var broad := _n(_a, u, v, 4, 4)
	var fine := _n(_b, u, v, 40, 40)
	var scratch := pow(1.0 - absf(_n(_a, u, v, 6, 34)), 18.0) * smoothstep(0.1, 0.4, _n(_b, u, v, 9, 9))
	var pit := smoothstep(0.42, 0.62, _n(_b, u, v, 22, 22) + broad * 0.25)
	var l := 0.56 + broad * 0.12 + fine * 0.05 + scratch * 0.16
	var c := Color(l * 0.985, l * 0.99, l).lerp(Color(0.25, 0.19, 0.14), pit * 0.6)
	return [c, 0.5 + broad * 0.10 - pit * 0.06 - scratch * 0.04]


## Quilting: six by four pads to a tile, stitched lines sunk between them.
func _gambeson(u: float, v: float) -> Array:
	var gx := fposmod(u * 6.0, 1.0)
	var gy := fposmod(v * 4.0, 1.0)
	var ex := minf(gx, 1.0 - gx)
	var ey := minf(gy, 1.0 - gy)
	var puff := pow(clampf(ex * 2.0, 0, 1), 0.45) * pow(clampf(ey * 2.0, 0, 1), 0.38)
	var dirt := _n(_a, u, v, 5, 5)
	var weave := sin(u * TAU * 128.0) * sin(v * TAU * 128.0) * 0.02
	var l := lerpf(0.58, 1.0, puff) * (1.0 + dirt * 0.28) + weave
	var tone := Color(0.60, 0.50, 0.335).lerp(Color(0.46, 0.35, 0.22), smoothstep(-0.1, 0.5, dirt))
	return [Color(tone.r * l, tone.g * l, tone.b * l), puff * 0.75 + _n(_b, u, v, 16, 16) * 0.05]


## Red cloth over plates: rows of plates, a line of three rivets on each.
func _brigandine(u: float, v: float) -> Array:
	var row := v * 6.0
	var gy := fposmod(row, 1.0)
	var col := u * 5.0 + (0.5 if int(floor(row)) % 2 == 1 else 0.0)
	var gx := fposmod(col, 1.0)
	var edge := smoothstep(0.0, 0.10, minf(gy, 1.0 - gy)) * smoothstep(0.0, 0.06, minf(gx, 1.0 - gx))
	var dirt := _n(_a, u, v, 6, 6)
	var l := lerpf(0.55, 1.0, edge) * (1.0 + dirt * 0.35 + _n(_b, u, v, 60, 60) * 0.12)
	var c := Color(0.34, 0.062, 0.058) * l
	var ht := edge * 0.4
	for i in [0.22, 0.5, 0.78]:
		var d := Vector2((gx - i) * 1.2, gy - 0.28).length()
		if d < 0.085:
			var dome := sqrt(1.0 - d * d / 0.00723)
			c = Color(0.70, 0.62, 0.44) * (0.55 + 0.5 * dome)
			ht = 0.45 + dome * 0.35
	return [c, ht]


func _checker(u: float, v: float) -> Array:
	var dark := (int(floor(u * 4.0)) + int(floor(v * 4.0))) % 2 == 0
	var dirt := _n(_a, u, v, 5, 5)
	var f := 1.0 + dirt * 0.3 + _n(_b, u, v, 70, 70) * 0.15
	var worn := smoothstep(0.35, 0.6, _n(_b, u, v, 18, 18))
	var c := (Color(0.055, 0.055, 0.065) if dark else Color(0.74, 0.71, 0.64)) * f
	return [c.lerp(Color(0.36, 0.33, 0.29), worn * 0.6), 0.5 + dirt * 0.1]


## Plain weave, near white: the material's colour dyes it.
func _linen(u: float, v: float) -> Array:
	var dirt := _n(_a, u, v, 4, 4)
	var spots := smoothstep(0.35, 0.65, _n(_b, u, v, 14, 14))
	var fold := _n(_a, u, v, 12, 2)
	var weave := sin(u * TAU * 120.0) * sin(v * TAU * 120.0)
	var l := 0.84 + dirt * 0.14 + fold * 0.12 + weave * 0.03
	return [Color(l, l, l).lerp(Color(0.46, 0.38, 0.30), spots * 0.45), 0.5 + fold * 0.25 + weave * 0.02]


func _hide(u: float, v: float) -> Array:
	var broad := _n(_a, u, v, 6, 6)
	var grain := _n(_b, u, v, 55, 55)
	var crack := pow(1.0 - absf(_n(_b, u, v, 18, 18)), 10.0)
	var l := 0.80 + broad * 0.25 + grain * 0.05 - crack * 0.12
	return [Color(l, l, l), 0.5 + grain * 0.03 - crack * 0.06]


## Fur: dark roots, grey-brown tips. Strands run down v (clumps across u, stretched along v),
## so patched over a cloak it reads as hair hanging, not noise.
func _fur(u: float, v: float) -> Array:
	var strand := _n(_b, u, v, 120.0, 10.0)
	var clump := _n(_a, u, v, 16.0, 3.0)
	var streak := _n(_a, u, v, 36.0, 1.5)
	var tip := smoothstep(-0.25, 0.55, clump + strand * 0.45)
	var c := Color(0.13, 0.095, 0.065).lerp(Color(0.42, 0.36, 0.29), tip)
	var l := 0.78 + strand * 0.34 + streak * 0.22
	return [Color(c.r * l, c.g * l, c.b * l), 0.5 + strand * 0.22 + clump * 0.08]
