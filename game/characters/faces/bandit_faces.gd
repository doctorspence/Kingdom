extends RefCounted
## The bandits' faces, from the face kit (owner, 2026-12-23: "a recognizable look but still small
## variance"). Every bandit shares the family look: one heavy, low brow, narrowed eyes with bags, a
## broken nose, hollow cheeks, stubble and dirt. Each one differs a little: which way and how far the nose is
## bent, the brow, the jaw, hair colour, beard length, a scar or a chewed ear.
## tools/build_bandit_faces.gd bakes them (assets/characters/bandit/faces/); bandit_model.gd wears them.
## Hobb, Harl and the marauders keep their own heads.

const Kit := preload("res://game/characters/faces/face_kit.gd")
const DIR := "res://assets/characters/bandit/faces/"

const FAMILY := {
	"ridge": 1.8, "slope": 0.15, "cheek": 0.5, "temple": 0.5, "jaw": 1.0,
	"bGap": 0.45, "bIn": 0.0, "bMid": 0.35, "bOut": 0.7, "bW": 1.55, "bW2": 1.25, "bT": 1.25,
	"eH": 0.95, "lid": 0.3, "bag": 0.55,
	"nOut": 2.7, "hump": 0.8, "bent": 1.0, "nW": 2.3, "tip": 0.6, "nRed": 0.25,
	"mC": -0.55, "mW": 2.7, "stub": 0.32, "ruddy": 0.2, "soot": 0.14,
}
const LONG_BEARD := [[-10.3, -6.8, -5.0, -0.5], [-16.0, -15.0, -12.0, -7.0]]
const GOATEE := [[-10.2, -9.6, null, null], [-17.0, -14.0, null, null]]
const LONG := [8.6, 6.8, 1.0, -9.0, -12.5, -13.5]
const CROP := [8.4, 7.8, 4.6, -1.0, -6.5, -8.5]

## outfit -> how many faces it has, and what that kind of bandit always has.
const KINDS := {
	"rough": {"count": 8, "set": {"crown": 1.2, "hair": LONG, "vol": 1.0, "jag": 1.0, "flare": 0.3, "beard": LONG_BEARD, "bdM": 1.1, "mous": 1.3, "mLen": 3.5, "mDrop": 0.6}},
	"marksman": {"count": 8, "set": {"crown": 1.18, "hair": LONG, "vol": 0.7, "jag": 0.8, "beard": GOATEE, "bdM": 0.9, "taper": 0.45, "mous": 1.1, "mDrop": 0.8, "cheek": 0.8, "long": 1.05}},
	"brute": {"count": 8, "set": {"hair": CROP, "vol": 0.4, "beard": LONG_BEARD, "bdM": 1.2, "mous": 1.4, "mLen": 3.5, "jaw": 1.16, "ridge": 2.2, "crown": 1.21}},
	# hood and cloth mask: only the brows and eyes show, so nothing may push through the cloth
	"rogue": {"count": 6, "hood": true, "set": {"bald": 1.0, "scalp": true, "hair": [5.4, 5.4, 2.0, -3.0, -9.0, -9.0], "nOut": 1.6, "hump": 0.5, "bT": 0.9}},
	"captain": {"count": 4, "hood": true, "set": {"bald": 1.0, "beard": LONG_BEARD, "bdM": 1.4, "mous": 1.7, "mLen": 3.9, "mDrop": 1.0, "scar": 1.0}},
	# one man, one face
	"rook": {"count": 1, "set": {"crown": 1.14, "hair": [5.6, 8.8, 6.0, -1.0, -7.0, -9.0], "vol": 0.7, "jag": 0.0, "jaw": 0.84, "cheek": 1.0, "nOut": 3.3, "hump": 1.2, "bOut": 1.7, "stub": 0.2, "scar": 2.0, "chinW": -0.7, "drop": 0.8}},
}
const HAIR := [Color(0.105, 0.080, 0.062), Color(0.150, 0.100, 0.066), Color(0.210, 0.132, 0.080), Color(0.085, 0.070, 0.062)]
## Matches the painted necks and hands (bandit_paint.gd STYLES).
const SKIN := Color(0.640, 0.470, 0.335)


static func outfit_of(scene_path: String) -> String:
	var name_ := scene_path.get_file().get_basename().trim_prefix("BD_")
	return name_ if KINDS.has(name_) else ""


## The baked face for a bandit, picked by its name so everyone in a co-op game sees the same one.
static func face_for(outfit: String, who: String) -> ArrayMesh:
	var n := posmod(who.hash() / 7, int(KINDS[outfit].count))
	var path := "%sBF_%s_%d.res" % [DIR, outfit, n]
	return load(path) if ResourceLoader.exists(path) else null


static func params(outfit: String, n: int) -> Dictionary:
	var kind: Dictionary = KINDS[outfit]
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s%d" % [outfit, n]).hash()
	var p: Dictionary = Kit.Parts.BASE.duplicate()
	p.merge(FAMILY, true)
	p.merge(kind.set, true)
	p.hc = HAIR[(n + outfit.hash() % 4) % HAIR.size()]
	var light := rng.randf_range(0.92, 1.06)
	p.skin = Color(SKIN.r * light, SKIN.g * light, SKIN.b * light)
	if int(kind.count) > 1:
		p.bent *= (1.0 if n % 2 == 0 else -1.0) * rng.randf_range(0.6, 1.3)
		p.nOut += rng.randf_range(-0.4, 0.6)
		p.nW += rng.randf_range(-0.3, 0.5)
		p.nLen += rng.randf_range(-0.4, 0.5)
		p.jaw *= rng.randf_range(0.92, 1.1)
		p.cheek += rng.randf_range(-0.3, 0.3)
		p.long *= rng.randf_range(0.97, 1.06)
		p.chin += rng.randf_range(-0.4, 0.9)
		p.bOut += rng.randf_range(-0.5, 0.6)
		p.bW *= rng.randf_range(0.88, 1.2)
		p.aB = [0.0, 0.0, 0.7, 0.0, 0.5, 0.0, 0.8, 0.0][n % 8]
		p.eX += rng.randf_range(-0.25, 0.2)
		p.mS = rng.randf_range(-0.3, 0.3)
		p.ruddy += rng.randf_range(-0.05, 0.15)
		if float(p.scar) == 0.0:
			p.scar = [0.0, 1.0, 0.0, 0.0, 2.0, 0.0, 0.0, 0.0][n % 8]
		p.earBad = 1.0 if n % 8 == 5 else 0.0
		if p.beard != null and not kind.has("hood"):
			# trimmed or grown out a little
			var grow := rng.randf_range(-3.0, 1.0)
			var low: Array = p.beard[1].duplicate()
			for i in low.size():
				if low[i] != null and i < 2:
					low[i] += grow
			p.beard = [p.beard[0], low]
	return Kit.under_helmet(p) if kind.has("hood") else p
