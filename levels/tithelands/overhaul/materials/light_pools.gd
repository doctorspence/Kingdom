extends RefCounted
## Warm light pools for the Tithelands overhaul (round 2, item 5): emission-only Decals that
## show lantern, fire and window light falling on ground and walls at night. Textures are
## painted in code and cached (no files). Colours stay redder and dimmer than the shrine flame.
##   var d := Decal.new(); LightPools.apply(d, "lamp"); d.size = Vector3(6.0, 2.5, 6.0)
## Peak emission energy per kind is in KINDS; the owner scales it with the night factor.

const KINDS := {
	"lamp": {"color": Color(1.0, 0.52, 0.2), "energy": 1.0, "power": 1.7, "seed": 5},
	"window": {"color": Color(1.0, 0.5, 0.18), "energy": 0.9, "power": 1.5, "seed": 9},
	"fire": {"color": Color(1.0, 0.36, 0.1), "energy": 1.2, "power": 1.4, "seed": 13},
}

static var _cache := {}


static func energy(key: String) -> float:
	return float(KINDS[key]["energy"])


static func apply(d: Decal, key: String) -> void:
	d.texture_emission = texture(key)
	d.emission_energy = 0.0
	d.albedo_mix = 0.0
	d.normal_fade = 0.55
	d.upper_fade = 0.5
	d.lower_fade = 0.5
	d.distance_fade_enabled = true
	d.distance_fade_begin = 32.0
	d.distance_fade_length = 12.0


## Soft warm radial falloff with a little noise in the edge so it is not a perfect disc.
static func texture(key: String) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var p: Dictionary = KINDS[key]
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = int(p["seed"])
	noise.frequency = 0.05
	var c: Color = p["color"]
	var power: float = p["power"]
	for y in n:
		for x in n:
			var u := (float(x) + 0.5) / n * 2.0 - 1.0
			var v := (float(y) + 0.5) / n * 2.0 - 1.0
			var r := sqrt(u * u + v * v) * (1.0 + 0.16 * noise.get_noise_2d(x, y))
			var f := clampf(1.0 - r, 0.0, 1.0)
			f = pow(f, power)
			f = f * f * (3.0 - 2.0 * f) if r > 0.55 else f
			img.set_pixel(x, y, Color(c.r * f, c.g * f, c.b * f, 1.0))
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t
