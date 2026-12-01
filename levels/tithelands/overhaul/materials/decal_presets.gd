class_name TitheDecalPresets
extends RefCounted
## Ground decal looks for the Tithelands overhaul: moss, mud, leaf_litter, damp, scorch, path_wear.
## Textures are painted in code (soft noisy blob, soft alpha edge) and cached; no files.
## Use:  var d := Decal.new(); TitheDecalPresets.apply(d, "mud"); d.size = Vector3(sx, 3.0, sz)
## Decal size.y 2-4 works on the gentle Tithelands ground. Dark, muted palette (DESIGN 12.1).

const PRESETS := {
	"moss": {"base": Color(0.20, 0.27, 0.12), "freq": 0.09, "cut": 0.30, "mix": 0.85, "normal_fade": 0.6, "seed": 11, "edge": 0.5},
	"mud": {"base": Color(0.18, 0.13, 0.09), "freq": 0.06, "cut": 0.25, "mix": 0.9, "normal_fade": 0.4, "seed": 23, "edge": 0.45},
	"leaf_litter": {"base": Color(0.33, 0.22, 0.10), "freq": 0.16, "cut": 0.38, "mix": 0.8, "normal_fade": 0.7, "seed": 37, "edge": 0.4, "speckle": true},
	"damp": {"base": Color(0.07, 0.07, 0.06), "freq": 0.05, "cut": 0.20, "mix": 0.55, "normal_fade": 0.5, "seed": 41, "edge": 0.6},
	"scorch": {"base": Color(0.05, 0.045, 0.04), "freq": 0.07, "cut": 0.30, "mix": 0.95, "normal_fade": 0.5, "seed": 53, "edge": 0.5},
	"path_wear": {"base": Color(0.30, 0.25, 0.17), "freq": 0.05, "cut": 0.30, "mix": 0.7, "normal_fade": 0.6, "seed": 67, "edge": 0.5, "stretch": true},
}

static var _cache := {}


static func has(key: String) -> bool:
	return PRESETS.has(key)


## Configure a Decal for a preset (texture, modulate, albedo_mix, fades). Size is the caller's.
static func apply(d: Decal, key: String) -> void:
	if not PRESETS.has(key):
		push_warning("TitheDecalPresets: unknown preset '%s'" % key)
		return
	var p: Dictionary = PRESETS[key]
	d.texture_albedo = texture(key)
	d.modulate = Color.WHITE
	d.albedo_mix = p["mix"]
	d.normal_fade = p["normal_fade"]
	d.upper_fade = 0.4
	d.lower_fade = 0.4
	d.distance_fade_enabled = true
	d.distance_fade_begin = 35.0
	d.distance_fade_length = 10.0


static func texture(key: String) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var p: Dictionary = PRESETS[key]
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var f1 := FastNoiseLite.new()
	f1.seed = int(p["seed"])
	f1.frequency = float(p["freq"])
	f1.fractal_octaves = 3
	var f2 := FastNoiseLite.new()
	f2.seed = int(p["seed"]) + 100
	f2.frequency = 0.35
	var base: Color = p["base"]
	var cut: float = p["cut"]
	var edge: float = p["edge"]
	for y in n:
		for x in n:
			var u := (float(x) + 0.5) / n * 2.0 - 1.0
			var v := (float(y) + 0.5) / n * 2.0 - 1.0
			if p.get("stretch", false):
				u *= 0.8
			var r := sqrt(u * u + v * v)
			var nz := f1.get_noise_2d(x, y) * 0.5 + 0.5
			var body := clampf(1.0 - r, 0.0, 1.0)
			# Noisy edge: the blob's rim is eaten by the noise, so it is never a clean disc.
			var a := smoothstep(cut, cut + edge, body * 0.8 + nz * 0.5 - 0.25)
			a *= smoothstep(1.0, 0.8, r)
			var grain := f2.get_noise_2d(x, y) * 0.5 + 0.5
			if p.get("speckle", false):
				a *= 0.45 + 0.55 * (1.0 if grain >= 0.45 else 0.0)
			var shade := 0.8 + 0.4 * grain
			var c := Color(base.r * shade, base.g * shade, base.b * shade, a * 0.95)
			img.set_pixel(x, y, c)
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t
