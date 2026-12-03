extends SceneTree
## Paints the textures of the Highcrown keep's OUTSIDE (Keep look overhaul, 2026-12, stage 2A) in code,
## hand-painted PS2-remaster style, and makes their materials. Used only by game/world/keep_exterior.gd
## and the keep functions of castle_works.gd (the rest of the fortress keeps assets/castle/textures).
##   keep_ashlar    squared limestone in 0.30 m courses, blocks 0.45 to 0.95 m long, each its own tint
##                  (4.8 m tile, triplanar): the keep's walls and corner turrets
##   keep_dressed   paler, finer, tooled dressings: quoins, window and door surrounds, string courses,
##                  pilasters, corbels (2.4 m tile, triplanar)
##   keep_plinth    big rough battered blocks with damp, lichen and a dark foot (2.4 m, mapped by UV)
##   keep_rain      rain wash and streaks hanging under a sill or a course (alpha, mapped by UV)
##   keep_soot      a soot plume above a loop or a brazier (alpha, by UV)
##   keep_stain     the dark staining below a garderobe chute (alpha, by UV)
##   keep_guano     white droppings under the belfry openings and the corbel table (alpha, by UV)
## Output: assets/castle/keep/*.png and *.tres. The materials link their texture only once the png is
## imported, so: run, import, run again, import:
##   Godot_console --headless --path . --script res://tools/paint_keep_textures.gd
##   Godot_console --headless --path . --import
##   Godot_console --headless --path . --script res://tools/paint_keep_textures.gd
##   Godot_console --headless --path . --import

const OUT := "res://assets/castle/keep/"
const BIG := 1024
const MID := 512


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var only := OS.get_cmdline_user_args()
	if not "materials" in only:
		_save(_ashlar(BIG, 16, 101, Color(0.78, 0.72, 0.62), 0.08, 0.45, 0.95, 4.8, false), "keep_ashlar")
		_save(_ashlar(MID, 8, 505, Color(0.70, 0.65, 0.57), 0.05, 0.40, 0.80, 2.8, false, true), "keep_stair")
		_save(_ashlar(MID, 8, 202, Color(0.88, 0.85, 0.77), 0.04, 0.55, 1.0, 2.4, true), "keep_dressed")
		_save(_plinth(), "keep_plinth")
		_save(_rain(), "keep_rain")
		_save(_soot(), "keep_soot")
		_save(_stain(), "keep_stain")
		_save(_guano(), "keep_guano")
	_material("keep_ashlar", 1.0 / 4.8, 0.93, Color(1, 1, 1), true, false)
	_material("keep_ashlar_north", 1.0 / 4.8, 0.95, Color(1.1, 1.12, 1.14), true, false, "keep_ashlar")
	_material("keep_stair", 1.0 / 2.8, 0.9, Color(1, 1, 1), true, false)
	_material("keep_ashlar_south", 1.0 / 4.8, 0.92, Color(1.0, 0.98, 0.93), true, false, "keep_ashlar")
	_material("keep_dressed", 1.0 / 2.4, 0.88, Color(1, 1, 1), true, false)
	_material("keep_plinth", 1.0, 0.95, Color(1, 1, 1), false, false)
	_material("keep_rain", 1.0, 1.0, Color(1, 1, 1), false, true)
	_material("keep_soot", 1.0, 1.0, Color(1, 1, 1), false, true)
	_material("keep_stain", 1.0, 1.0, Color(1, 1, 1), false, true)
	_material("keep_guano", 1.0, 1.0, Color(1, 1, 1), false, true)
	print("keep textures painted")
	quit()


func _noise(seed_: int, freq: float, n: int) -> Image:
	var nz := FastNoiseLite.new()
	nz.seed = seed_
	nz.frequency = freq
	nz.fractal_octaves = 4
	return nz.get_seamless_image(n, n)


func _nv(img: Image, x: int, y: int) -> float:
	var n := img.get_width()
	return img.get_pixel(posmod(x, n), posmod(y, n)).r


## The block boundaries of one course: block starts across n px, widths between wmin and wmax px.
func _course(rng: RandomNumberGenerator, n: int, wmin: int, wmax: int) -> PackedInt32Array:
	var starts := PackedInt32Array([0])
	var x := 0
	while true:
		var w := rng.randi_range(wmin, wmax)
		if n - (x + w) < wmin:
			break   # the last block takes what is left (never narrower than wmin)
		x += w
		starts.append(x)
	return starts


## Squared ashlar in courses. `dressed`: the paler, finer, tooled stone (thin joints, diagonal tooling).
func _ashlar(n: int, rows: int, seed_: int, stone: Color, vary: float, wmin_m: float, wmax_m: float, tile_m: float, dressed: bool, worn := false) -> Image:
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var grime := _noise(seed_, 0.011, n)
	var grain := _noise(seed_ + 1, 0.09, n)
	var bed := _noise(seed_ + 2, 0.03, n)
	var drip := _noise(seed_ + 3, 0.02, n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var rh := n / rows
	var px_m := float(n) / tile_m
	var starts: Array = []
	var lookup: Array = []
	var shift: Array = []
	var tint: Array = []
	for r in rows:
		var st := _course(rng, n, int(wmin_m * px_m), int(wmax_m * px_m))
		starts.append(st)
		var lk := PackedInt32Array()
		lk.resize(n)
		for k in st.size():
			var e := st[k + 1] if k + 1 < st.size() else n
			for x in range(st[k], e):
				lk[x] = k
		lookup.append(lk)
		shift.append(rng.randi_range(0, n - 1))
		var tl: Array = []
		for k in st.size():
			var t := 1.0 + rng.randf_range(-vary, vary)
			var c := Color(stone.r * t + rng.randf_range(-0.012, 0.012), stone.g * t + rng.randf_range(-0.010, 0.010), stone.b * t + rng.randf_range(-0.014, 0.014))
			var roll := rng.randf()
			if not dressed:
				if roll < 0.07:
					c = c.lerp(Color(0.52, 0.40, 0.30), 0.35)    # an iron-stained block
				elif roll < 0.13:
					c = c.lerp(Color(0.34, 0.33, 0.31), 0.40)    # a dark, damp block
				elif roll < 0.19:
					c = c.lerp(Color(0.74, 0.72, 0.64), 0.45)    # a pale new-cut block
				elif roll < 0.24:
					c = c.lerp(Color(0.58, 0.56, 0.48), 0.30)    # a grey block
			tl.append(c)
		tint.append(tl)
	var mortar := Color(0.46, 0.44, 0.40) if dressed else (Color(0.22, 0.20, 0.18) if not worn else Color(0.33, 0.31, 0.28))
	var jw := 1.0 if dressed else (2.0 if not worn else 1.5)
	for y in n:
		var row := y / rh
		var ly := y % rh
		var fy := float(ly) / rh
		var st: PackedInt32Array = starts[row]
		var lk: PackedInt32Array = lookup[row]
		var sh: int = shift[row]
		for x in n:
			var xs := (x + sh) % n
			var k := lk[xs]
			var bs: int = st[k]
			var be: int = st[k + 1] if k + 1 < st.size() else n
			var bw := float(be - bs)
			var fx := float(xs - bs) / bw
			var c: Color = tint[row][k]
			# Bedding, chisel grain, grime and long vertical dirt.
			var g := _nv(grain, x, y)
			var b := _nv(bed, x, y * 3)
			c = c.darkened(0.10 * g + 0.10 * b)
			c = c.darkened((0.08 if dressed else (0.15 if not worn else 0.05)) * smoothstep(0.5, 0.85, _nv(grime, x, y)))
			c = c.darkened((0.12 if not worn else 0.04) * smoothstep(0.5, 0.85, _nv(drip, x * 3, y)))
			# A soft light from the top-left across each block.
			c = c.lightened(0.07 * (1.0 - fy) * (1.0 - fx * 0.6) - 0.05 * fy)
			if dressed:
				# Diagonal tooling lines.
				c = c.darkened(0.035 * (0.5 + 0.5 * sin(float(x + y) * 0.55 + g * 3.0)))
			# Pits.
			if g > 0.86:
				c = c.darkened(0.14)
			var ex := float(mini(xs - bs, be - 1 - xs))
			var ey := float(mini(ly, rh - 1 - ly))
			var e := minf(ex, ey)
			if worn:
				# Worn rounded arrises: a soft bevel (about 6 cm) round every block, its top edge catching the light,
				# its lower edge and the joint in shade; faint pits.
				if e < jw:
					c = mortar.lerp(c, 0.3)
				else:
					var bv := 1.0 - clampf((e - jw) / 11.0, 0.0, 1.0)
					bv *= bv
					if ey < ex and ly < rh / 2:
						c = c.lightened(0.16 * bv)
					else:
						c = c.darkened(0.30 * bv)
			elif e < jw:
				c = mortar.lerp(c, 0.18)
			elif ey < 4.0 + (0.0 if dressed else 1.0) and ly < rh / 2:
				c = c.lightened(0.10 if not dressed else 0.05)
			elif ey < 7.0 and ly >= rh / 2:
				c = c.darkened((0.20 if not dressed else 0.09) * (1.0 - (ey - 1.0) / 6.0))
			elif ex < 3.0 and xs - bs < be - 1 - xs:
				c = c.lightened(0.05)
			img.set_pixel(x, y, c.clamp())
	return img


## Big rough plinth blocks (4 courses, 2.4 m tile): dark, pitted, damp and lichen toward the bottom (v = 1).
func _plinth() -> Image:
	var n := MID
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var grime := _noise(301, 0.015, n)
	var grain := _noise(302, 0.08, n)
	var lichen := _noise(303, 0.045, n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	var rows := 4
	var rh := n / rows
	var starts: Array = []
	var lookup: Array = []
	var shift: Array = []
	var tint: Array = []
	for r in rows:
		var st := _course(rng, n, 90, 190)
		starts.append(st)
		var lk := PackedInt32Array()
		lk.resize(n)
		for k in st.size():
			var e := st[k + 1] if k + 1 < st.size() else n
			for x in range(st[k], e):
				lk[x] = k
		lookup.append(lk)
		shift.append(rng.randi_range(0, n - 1))
		var tl: Array = []
		for k in st.size():
			var t := 1.0 + rng.randf_range(-0.14, 0.12)
			tl.append(Color(0.52 * t, 0.50 * t, 0.45 * t))
		tint.append(tl)
	for y in n:
		var row := y / rh
		var ly := y % rh
		var st: PackedInt32Array = starts[row]
		var lk: PackedInt32Array = lookup[row]
		var sh: int = shift[row]
		var low := smoothstep(0.55, 1.0, float(y) / n)
		for x in n:
			var xs := (x + sh) % n
			var k := lk[xs]
			var bs: int = st[k]
			var be: int = st[k + 1] if k + 1 < st.size() else n
			var c: Color = tint[row][k]
			var g := _nv(grain, x, y)
			c = c.darkened(0.16 * g + 0.26 * smoothstep(0.45, 0.8, _nv(grime, x, y)))
			if g > 0.84:
				c = c.darkened(0.2)
			var ex := float(mini(xs - bs, be - 1 - xs))
			var ey := float(mini(ly, rh - 1 - ly))
			var e := minf(ex, ey)
			if e < 3.0:
				c = Color(0.20, 0.19, 0.17).lerp(c, e / 3.0 * 0.4)
			elif ly < 6:
				c = c.lightened(0.09)
			elif ly > rh - 10:
				c = c.darkened(0.2)
			# Damp, dull grey-olive (never a green glow) and orange-grey lichen toward the foot.
			var ln := _nv(lichen, x, y)
			c = c.lerp(Color(0.26, 0.29, 0.22), low * (0.35 + 0.45 * ln))
			c = c.lerp(Color(0.62, 0.55, 0.36), 0.40 * smoothstep(0.72, 0.9, ln) * (0.3 + low))
			c = c.darkened(0.30 * low)
			img.set_pixel(x, y, c.clamp())
	return img


# ---- alpha stains -----------------------------------------------------------------------

func _rgba(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


## Rain wash: a faint dark edge under the ledge, and streaks of different lengths running down (v 0 = top).
func _rain() -> Image:
	var w := 256
	var h := 512
	var img := _rgba(w, h)
	var rng := RandomNumberGenerator.new()
	rng.seed = 401
	var nz := FastNoiseLite.new()
	nz.seed = 402
	nz.frequency = 0.04
	var streaks: Array = []
	for i in 14:
		streaks.append([rng.randf_range(0.04, 0.96), rng.randf_range(0.008, 0.035), rng.randf_range(0.25, 1.0), rng.randf_range(0.35, 0.8)])
	for y in h:
		var v := float(y) / h
		for x in w:
			var u := float(x) / w
			var a := 0.0
			# The drip line under the ledge.
			a = maxf(a, 0.5 * (1.0 - smoothstep(0.0, 0.05, v)) * smoothstep(0.0, 0.03, u) * (1.0 - smoothstep(0.97, 1.0, u)))
			for s: Array in streaks:
				var du := absf(u - float(s[0])) + nz.get_noise_2d(float(x) * 0.7, float(y) * 0.25) * 0.012
				var wd: float = s[1] * (1.0 - 0.45 * v)
				var line := 1.0 - smoothstep(wd * 0.35, wd, du)
				var fade := 1.0 - smoothstep(0.0, float(s[2]), v)
				a = maxf(a, line * fade * float(s[3]))
			a *= 0.55 + 0.45 * (nz.get_noise_2d(float(x) * 1.7, float(y) * 0.6) * 0.5 + 0.5)
			if a > 0.003:
				img.set_pixel(x, y, Color(0.09, 0.10, 0.085, clampf(a, 0.0, 0.45)))
	return img


## Soot: a plume rising from the bottom centre (v 1) and widening as it fades.
func _soot() -> Image:
	var w := 256
	var h := 256
	var img := _rgba(w, h)
	var nz := FastNoiseLite.new()
	nz.seed = 411
	nz.frequency = 0.03
	for y in h:
		var hh := 1.0 - float(y) / h
		for x in w:
			var u := float(x) / w - 0.5
			var half := 0.08 + 0.38 * hh
			var d := absf(u) / half
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 1.4) * pow(1.0 - hh, 0.9) * 0.85
			a *= 0.55 + 0.9 * (nz.get_noise_2d(float(x) * 1.3, float(y) * 1.3) * 0.5 + 0.5)
			if a > 0.004:
				img.set_pixel(x, y, Color(0.035, 0.03, 0.026, clampf(a, 0.0, 0.8)))
	return img


## The staining under a garderobe chute: a dark band from the spout (top) that widens, with drips and a splash.
func _stain() -> Image:
	var w := 256
	var h := 512
	var img := _rgba(w, h)
	var nz := FastNoiseLite.new()
	nz.seed = 421
	nz.frequency = 0.05
	var rng := RandomNumberGenerator.new()
	rng.seed = 422
	var drips: Array = []
	for i in 7:
		drips.append([rng.randf_range(-0.28, 0.28), rng.randf_range(0.012, 0.03), rng.randf_range(0.45, 0.95)])
	for y in h:
		var v := float(y) / h
		for x in w:
			var u := float(x) / w - 0.5
			var half := 0.10 + 0.22 * smoothstep(0.0, 1.0, v)
			var edge := nz.get_noise_2d(float(x) * 0.8, float(y) * 0.5) * 0.05
			var band := 1.0 - smoothstep(half * 0.6, half, absf(u) + edge)
			var a := band * (0.9 - 0.45 * v)
			for d: Array in drips:
				var line := 1.0 - smoothstep(float(d[1]) * 0.4, float(d[1]), absf(u - float(d[0])) + edge * 0.3)
				a = maxf(a, line * (1.0 - smoothstep(0.0, float(d[2]), v)) * 0.55)
			a *= 0.65 + 0.5 * (nz.get_noise_2d(float(x) * 1.9, float(y) * 0.7) * 0.5 + 0.5)
			if a > 0.004:
				img.set_pixel(x, y, Color(0.07, 0.06, 0.04, clampf(a, 0.0, 0.85)))
	return img


## White droppings: short streaks and splashes.
func _guano() -> Image:
	var w := 128
	var h := 256
	var img := _rgba(w, h)
	var rng := RandomNumberGenerator.new()
	rng.seed = 431
	var nz := FastNoiseLite.new()
	nz.seed = 432
	nz.frequency = 0.06
	var blobs: Array = []
	for i in 9:
		blobs.append([rng.randf_range(0.1, 0.9), rng.randf_range(0.0, 0.5), rng.randf_range(0.012, 0.03), rng.randf_range(0.1, 0.5)])
	for y in h:
		var v := float(y) / h
		for x in w:
			var u := float(x) / w
			var a := 0.0
			for b: Array in blobs:
				var du := absf(u - float(b[0]))
				var dv := v - float(b[1])
				if dv < 0.0:
					continue
				var line := (1.0 - smoothstep(float(b[2]) * 0.3, float(b[2]), du)) * (1.0 - smoothstep(0.0, float(b[3]), dv))
				a = maxf(a, line * 0.8)
			a *= 0.5 + 0.8 * (nz.get_noise_2d(float(x), float(y)) * 0.5 + 0.5)
			if a > 0.01:
				img.set_pixel(x, y, Color(0.86, 0.85, 0.80, clampf(a, 0.0, 0.7)))
	return img


func _save(img: Image, name_: String) -> void:
	img.generate_mipmaps()
	img.save_png(ProjectSettings.globalize_path(OUT + name_ + ".png"))
	print("  ", OUT, name_, ".png")


## A material of the keep. `tex` is the texture's name when it is not the material's own.
func _material(name_: String, scale: float, rough: float, tint: Color, triplanar: bool, alpha: bool, tex := "") -> void:
	var m := StandardMaterial3D.new()
	m.resource_name = name_
	m.albedo_color = tint
	m.roughness = rough
	m.metallic_specular = 0.15
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(scale, scale, scale)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.metallic_specular = 0.0
		m.texture_repeat = false
	var tn := tex if tex != "" else name_
	# The texture is linked by path once it is imported (run the tool again after --import).
	if FileAccess.file_exists(ProjectSettings.globalize_path(OUT + tn + ".png.import")):
		m.albedo_texture = load(OUT + tn + ".png")
	ResourceSaver.save(m, OUT + name_ + ".tres")
