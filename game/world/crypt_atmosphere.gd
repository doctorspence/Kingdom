extends RefCounted
## What the crypts and the sewer lack against the owner's reference sheets: low drifting mist (green near the
## corruption), damp and moss on the walls, wet puddles that shine back the torches, and green fires. All of it
## looks only (no collision). CastleDressing calls these per room and tunnel and puts the nodes in the
## underground group (so they hide with the rest when the camera is above ground).
##
## Damp, moss and puddles are Godot Decals: they lie on whatever stone is there, so they need no
## measurements, and the puddle's "ORM" map makes the floor glossy where it lies.

const Flame := preload("res://game/world/crypt_flame.gd")

static var _tex := {}


## A soft blob mask as an image: noise cut at `cut` and faded out toward the edge, coloured `col`.
## `glowing`: for a decal's glow, which ignores the alpha: the colour itself fades to black instead.
static func _blob(key: String, seed_: int, freq: float, cut: float, col: Color, max_alpha: float, glowing := false) -> ImageTexture:
	if _tex.has(key):
		return _tex[key]
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = freq
	n.fractal_octaves = 3
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var u := Vector2(x, y) / (size - 1.0) * 2.0 - Vector2.ONE
			var edge := 1.0 - smoothstep(0.55, 1.0, u.length())
			var v := n.get_noise_2d(x, y) * 0.5 + 0.5
			var a := smoothstep(cut, cut + 0.14, v) * edge * max_alpha
			img.set_pixel(x, y, Color(col.r * a, col.g * a, col.b * a, 1.0) if glowing else Color(col.r, col.g, col.b, a))
	var t := ImageTexture.create_from_image(img)
	_tex[key] = t
	return t


static func _orm(key: String, rough: float) -> ImageTexture:
	if _tex.has(key):
		return _tex[key]
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(1.0, rough, 0.0, 1.0))
	var t := ImageTexture.create_from_image(img)
	_tex[key] = t
	return t


## kind: "puddle" (floor, glossy), "moss" (green growth), "damp" (dark stain).
static func decal(at: Vector3, size: Vector2, yaw: float, kind: String, variant := 0, wall_normal := Vector3.ZERO) -> Decal:
	var d := Decal.new()
	var depth := 0.5
	match kind:
		"puddle":
			d.texture_albedo = _blob("puddle%d" % (variant % 3), 11 + variant % 3 * 7, 0.035, 0.46, Color(0.015, 0.04, 0.03), 0.97)
			d.texture_orm = _orm("orm_wet", 0.0)
			d.modulate = Color(1, 1, 1, 1)
		"moss":
			d.texture_albedo = _blob("moss%d" % (variant % 3), 41 + variant % 3 * 5, 0.05, 0.42, Color(0.07, 0.2, 0.05), 0.95)
			d.texture_orm = _orm("orm_moss", 0.9)
			d.texture_emission = _blob("moss_glow%d" % (variant % 3), 41 + variant % 3 * 5, 0.05, 0.55, Color(0.05, 0.22, 0.06), 0.8, true)
			d.emission_energy = 0.7
		_:
			d.texture_albedo = _blob("damp%d" % (variant % 3), 71 + variant % 3 * 9, 0.045, 0.38, Color(0.015, 0.02, 0.015), 0.7)
			d.texture_orm = _orm("orm_damp", 0.35)
	d.size = Vector3(size.x, depth, size.y)
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	d.normal_fade = 0.25
	d.distance_fade_enabled = true
	d.distance_fade_begin = 22.0
	d.distance_fade_length = 8.0
	if wall_normal == Vector3.ZERO:
		d.position = at
		d.rotation.y = yaw
	else:
		# A decal projects along its local -Y; stand it so that points into the wall.
		var y := wall_normal.normalized()
		var z := Vector3.UP
		var x := y.cross(z).normalized()
		d.basis = Basis(x, y, z.rotated(y, yaw))
		d.position = at
	return d


## A fog bank lying low over the floor of a room or a stretch of tunnel. `tint` colours the mist, `glow` makes it
## faintly luminous (near the corruption).
static func mist(at: Vector3, size: Vector3, density: float, tint: Color, glow: Color) -> FogVolume:
	var fv := FogVolume.new()
	fv.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	fv.size = size
	var fm := FogMaterial.new()
	fm.density = density
	fm.albedo = tint
	fm.emission = glow
	fm.edge_fade = 0.7
	fm.height_falloff = 1.2
	fv.material = fm
	fv.position = at
	return fv


static func flame(at: Vector3, scale_up := 1.8, energy := 2.8, reach := 8.5) -> Node3D:
	var f := Node3D.new()
	f.set_script(Flame)
	f.set(&"scale_up", scale_up)
	f.set(&"light_energy", energy)
	f.set(&"light_range", reach)
	f.position = at
	return f
