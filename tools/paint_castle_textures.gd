extends SceneTree
## Paints Highcrown's hand-painted textures in code (HIGHCROWN_FORTRESS_PLAN.md stage 5) and
## makes their materials. Seamless 512 px tiles:
##   ashlar       pale cut-stone blocks in courses (walls, towers, the keep)
##   ashlar_dark  the same, darker and greener with damp (footings, tunnels, crypts)
##   flagstone    big worn floor slabs (interiors, wall walks)
##   slate        blue-grey slates in rows (roofs, cones)
## Stage E1 floors (laid over the interiors' flagstone by game/world/castle_dressing.gd):
##   marble       ivory slabs with grey veins (Great Hall, Throne Hall)
##   tile         cream and charcoal castle tile (side aisles, Command Chambers)
##   herringbone  chevron-laid wood planks (Knights' Quarters, Noble Wing)
##   rug_red      deep red carpet with a gold lattice (runners)
##   rug_blue     blue carpet with an ivory lattice (war table, noble rugs)
##   mosaic       tesserae in square rings: ivory, dark red, tarnished gold, charcoal
## The script paints only these; add "-- all" to repaint the stone and slate as well.
## Output: assets/castle/textures/*.png and assets/castle/materials/*.tres (triplanar, so the
## code-built meshes need no UVs). Run, then import:
##   Godot_console --headless --path . --script res://tools/paint_castle_textures.gd
##   Godot_console --headless --path . --import

const TEX := "res://assets/castle/textures/"
const MAT := "res://assets/castle/materials/"
const N := 512


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(TEX)
	DirAccess.make_dir_recursive_absolute(MAT)
	if "all" in OS.get_cmdline_user_args():
		_save(_blocks(Color(0.70, 0.68, 0.62), Color(0.30, 0.28, 0.25), 8, 4, 0.09, 11, 0.0), "ashlar")
		_save(_blocks(Color(0.44, 0.45, 0.40), Color(0.16, 0.16, 0.14), 8, 4, 0.11, 23, 0.35), "ashlar_dark")
		_save(_blocks(Color(0.55, 0.53, 0.49), Color(0.22, 0.21, 0.19), 4, 3, 0.10, 37, 0.1), "flagstone")
		_save(_slate(), "slate")
		_material("ashlar", 0.25, 0.92, Color(1, 1, 1))
		_material("ashlar_dark", 0.25, 0.85, Color(1, 1, 1))
		_material("flagstone", 0.2, 0.9, Color(1, 1, 1))
		_material("slate", 0.33, 0.7, Color(1, 1, 1))
	_save(_marble(), "marble")
	_save(_tile(), "tile")
	_save(_herringbone(), "herringbone")
	_save(_rug(Color(0.42, 0.06, 0.08), Color(0.72, 0.55, 0.20), Color(0.30, 0.03, 0.05), 51), "rug_red")
	_save(_rug(Color(0.10, 0.15, 0.36), Color(0.82, 0.78, 0.66), Color(0.06, 0.09, 0.24), 52), "rug_blue")
	_save(_mosaic(), "mosaic")
	_material("marble", 0.3, 0.35, Color(1, 1, 1))
	_material("tile", 0.5, 0.55, Color(1, 1, 1))
	_material("herringbone", 0.5, 0.7, Color(1, 1, 1))
	_material("rug_red", 0.3, 0.95, Color(1, 1, 1))
	_material("rug_blue", 0.3, 0.95, Color(1, 1, 1))
	_material("mosaic", 0.3, 0.5, Color(1, 1, 1))
	print("castle textures painted")
	quit()


func _noise(seed_: int, freq: float) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = freq
	n.fractal_octaves = 4
	return n.get_seamless_image(N, N)


func _nv(img: Image, x: int, y: int) -> float:
	return img.get_pixel(posmod(x, N), posmod(y, N)).r


## Courses of blocks: `rows` courses per tile, `per_row` blocks per course (offset every other
## course), mortar lines, a lit top edge and a shaded bottom edge, a tint per block, grime and
## (`damp` > 0) green damp rising from the bottom of each tile.
func _blocks(stone: Color, mortar: Color, rows: int, per_row: int, vary: float, seed_: int, damp: float) -> Image:
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	var grime := _noise(seed_, 0.012)
	var grain := _noise(seed_ + 1, 0.08)
	var rng := RandomNumberGenerator.new()
	var rh := N / rows
	var bw := N / per_row
	for y in N:
		var row := y / rh
		var fy := float(y % rh) / rh
		var shift := (bw / 2) * (row % 2) + (row * 37) % 11
		for x in N:
			var xs := posmod(x + shift, N)
			var col := xs / bw
			var fx := float(xs % bw) / bw
			rng.seed = seed_ * 1000 + row * 97 + col * 13
			var tint := 1.0 + rng.randf_range(-vary, vary)
			var hue := Color(rng.randf_range(-0.008, 0.008), rng.randf_range(-0.006, 0.006), rng.randf_range(-0.008, 0.008))
			var c := Color(stone.r * tint + hue.r, stone.g * tint + hue.g, stone.b * tint + hue.b)
			# Chisel grain and grime.
			var g := _nv(grain, x, y)
			c = c.darkened(0.12 * g)
			c = c.darkened(0.25 * smoothstep(0.45, 0.8, _nv(grime, x, y)))
			# Edges: mortar, a light top-left lip, a dark bottom-right lip.
			var ex := minf(fx, 1.0 - fx) * bw
			var ey := minf(fy, 1.0 - fy) * rh
			var edge := minf(ex, ey)
			if edge < 2.5:
				c = mortar.lerp(c, edge / 2.5 * 0.3)
			elif fy < 0.12 or fx < 0.05:
				c = c.lightened(0.10)
			elif fy > 0.86 or fx > 0.95:
				c = c.darkened(0.18)
			if damp > 0.0:
				var d := smoothstep(0.55, 1.0, float(y) / N) * damp * (0.6 + 0.4 * g)
				c = c.lerp(Color(0.20, 0.25, 0.16), d)
			img.set_pixel(x, y, c.clamp())
	return img


func _slate() -> Image:
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	var grain := _noise(77, 0.05)
	var moss := _noise(78, 0.015)
	var rng := RandomNumberGenerator.new()
	var rows := 10
	var rh := N / rows
	var per := 8
	var bw := N / per
	for y in N:
		var row := y / rh
		var fy := float(y % rh) / rh
		for x in N:
			var xs := posmod(x + (bw / 2) * (row % 2), N)
			var col := xs / bw
			var fx := float(xs % bw) / bw
			rng.seed = 5000 + row * 53 + col * 7
			var t := rng.randf_range(0.85, 1.12)
			var c := Color(0.26 * t, 0.29 * t, 0.33 * t)
			c = c.darkened(0.15 * _nv(grain, x, y))
			c = c.lerp(Color(0.24, 0.28, 0.17), 0.45 * smoothstep(0.6, 0.85, _nv(moss, x, y)))
			if fx < 0.04 or fx > 0.96:
				c = c.darkened(0.45)
			if fy > 0.82:
				c = c.darkened(0.35 * (fy - 0.82) / 0.18 + 0.1)
			elif fy < 0.08:
				c = c.lightened(0.08)
			img.set_pixel(x, y, c.clamp())
	return img


## Ivory marble: four big slabs a tile, each a little different, grey veins, dark joints.
func _marble() -> Image:
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	var vein := _noise(61, 0.006)
	var vein2 := _noise(62, 0.014)
	var cloud := _noise(63, 0.01)
	var rng := RandomNumberGenerator.new()
	var half := N / 2
	for y in N:
		for x in N:
			rng.seed = 700 + (x / half) * 5 + (y / half) * 11
			var t := 1.0 + rng.randf_range(-0.05, 0.04)
			var c := Color(0.86 * t, 0.84 * t, 0.78 * t)
			c = c.darkened(0.10 * _nv(cloud, x, y))
			var v := absf(_nv(vein, x, y) - 0.5)
			var v2 := absf(_nv(vein2, x, y) - 0.5)
			c = c.lerp(Color(0.45, 0.45, 0.47), 0.7 * (1.0 - smoothstep(0.0, 0.018, v)))
			c = c.lerp(Color(0.55, 0.54, 0.52), 0.35 * (1.0 - smoothstep(0.0, 0.012, v2)))
			var e := mini(mini(x % half, half - 1 - x % half), mini(y % half, half - 1 - y % half))
			if e < 2:
				c = Color(0.30, 0.29, 0.28)
			elif e < 4:
				c = c.darkened(0.18)
			img.set_pixel(x, y, c.clamp())
	return img


## Castle tile: an 8 x 8 chequer of cream and charcoal, grouted, worn.
func _tile() -> Image:
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	var wear := _noise(64, 0.03)
	var grain := _noise(65, 0.09)
	var rng := RandomNumberGenerator.new()
	var cell := N / 8
	for y in N:
		for x in N:
			var cx := x / cell
			var cy := y / cell
			rng.seed = 900 + cx * 31 + cy * 7
			var light := (cx + cy) % 2 == 0
			var t := 1.0 + rng.randf_range(-0.07, 0.07)
			var c := Color(0.80 * t, 0.76 * t, 0.66 * t) if light else Color(0.36 * t, 0.35 * t, 0.38 * t)
			c = c.darkened(0.16 * _nv(grain, x, y) + 0.22 * smoothstep(0.55, 0.85, _nv(wear, x, y)))
			var e := mini(mini(x % cell, cell - 1 - x % cell), mini(y % cell, cell - 1 - y % cell))
			if e < 2:
				c = Color(0.13, 0.12, 0.11)
			elif e < 4:
				c = c.lightened(0.07)
			img.set_pixel(x, y, c.clamp())
	return img


## Chevron-laid planks: bands 64 px wide whose planks run at 45 degrees, mirrored band to band.
func _herringbone() -> Image:
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	var grain := _noise(66, 0.05)
	var wear := _noise(67, 0.012)
	var rng := RandomNumberGenerator.new()
	var bw := 64
	var sw := 16
	for y in N:
		for x in N:
			var band := x / bw
			var lx := x % bw
			var s := posmod(y + (lx if band % 2 == 0 else -lx), N)
			var stripe := s / sw
			var fs := float(s % sw) / sw
			rng.seed = 1300 + band * 41 + stripe * 5
			var t := 1.0 + rng.randf_range(-0.16, 0.16)
			var c := Color(0.36 * t, 0.22 * t, 0.12 * t)
			c = c.darkened(0.15 * _nv(grain, x * 3, y) + 0.25 * smoothstep(0.55, 0.85, _nv(wear, x, y)))
			if fs < 0.1 or lx < 2 or lx > bw - 3:
				c = Color(0.08, 0.05, 0.03)
			elif fs > 0.9:
				c = c.darkened(0.2)
			img.set_pixel(x, y, c.clamp())
	return img


## A carpet: field, a lozenge lattice in a thin braid, a darker diamond in each cell, a woven grain.
func _rug(field: Color, braid: Color, dark: Color, seed_: int) -> Image:
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	var grain := _noise(seed_, 0.12)
	var wear := _noise(seed_ + 10, 0.02)
	var cell := N / 4
	for y in N:
		for x in N:
			var u := float(x % cell) / cell - 0.5
			var v := float(y % cell) / cell - 0.5
			var d := absf(u) + absf(v)   # 0 at the cell centre, 1 at its corners
			var c := field
			if d < 0.2:
				c = dark
			if d > 0.48 and d < 0.54:
				c = braid
			elif d >= 0.54 and d < 0.58:
				c = dark
			if d < 0.07:
				c = braid
			var weave := 0.5 + 0.5 * sin(float(x) * 1.6) * sin(float(y) * 1.6)
			c = c.darkened(0.12 * _nv(grain, x, y) + 0.06 * weave + 0.18 * smoothstep(0.6, 0.9, _nv(wear, x, y)))
			img.set_pixel(x, y, c.clamp())
	return img


## Mosaic: tesserae (8 px) laid in square rings: ivory, dark red, gold, charcoal, with a diagonal star.
func _mosaic() -> Image:
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	var grain := _noise(68, 0.2)
	var rng := RandomNumberGenerator.new()
	var pal: Array[Color] = [Color(0.84, 0.80, 0.68), Color(0.46, 0.07, 0.08), Color(0.72, 0.55, 0.20), Color(0.17, 0.16, 0.17)]
	var tess := 8
	var mid := N / tess / 2
	for y in N:
		for x in N:
			var tx := x / tess
			var ty := y / tess
			var dx := absi(tx - mid)
			var dy := absi(ty - mid)
			var k := (maxi(dx, dy) / 3) % 4
			if absi(dx - dy) <= 1 and maxi(dx, dy) < 24:
				k = 0
			rng.seed = 1700 + tx * 53 + ty * 17
			var t := 1.0 + rng.randf_range(-0.10, 0.08)
			var c := pal[k] * t
			c = c.darkened(0.10 * _nv(grain, x, y))
			if mini(x % tess, tess - 1 - x % tess) < 1 or mini(y % tess, tess - 1 - y % tess) < 1:
				c = Color(0.22, 0.20, 0.18)
			img.set_pixel(x, y, c.clamp())
	return img


func _save(img: Image, name_: String) -> void:
	img.generate_mipmaps()
	img.save_png(ProjectSettings.globalize_path(TEX + name_ + ".png"))
	print("  ", TEX, name_, ".png")


func _material(name_: String, scale: float, rough: float, tint: Color) -> void:
	var m := StandardMaterial3D.new()
	m.resource_name = name_
	m.albedo_color = tint
	m.roughness = rough
	m.metallic_specular = 0.2
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# The texture is linked by path once it is imported (see _link in a second run).
	if ResourceLoader.exists(TEX + name_ + ".png"):
		m.albedo_texture = load(TEX + name_ + ".png")
	ResourceSaver.save(m, MAT + name_ + ".tres")
