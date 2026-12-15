extends RefCounted
## The Mystic's base look (owner 2026-12-10): the same player body as the Outcast (hero_parts.gd),
## dressed in a plain 12th-century monk's robe of undyed brown wool, tied with a rope, with no hood
## or hat.
##
## Unlike the Outcast, a bare body is built under the robe: skin torso and shoulders, bare legs and
## short linen braies. The robe hides as soon as chest or leg armor goes on, so armor covers the
## body instead of sitting over the robe. tools/build_hero.gd -- mystic builds hero_mystic.scn.

const Shape := preload("res://assets/characters/bandit/bandit_shape.gd")
const Body := preload("res://assets/characters/bandit/bandit_body.gd")
const Hair := preload("res://assets/characters/bandit/bandit_hair.gd")
const Clothes := preload("res://assets/characters/bandit/bandit_clothes.gd")
const HeroHair := preload("res://assets/characters/hero/hero_hair.gd")
const Parts := preload("res://assets/characters/hero/hero_parts.gd")
const HA := preload("res://assets/characters/hero/hero_armor.gd")

## piece -> the armor slots that hide it ([] = always shows).
const PIECES := {
	"head": [], "skin": [], "hands": ["hands"], "hair": ["head"], "beard": [],
	"torso": ["chest"], "braies": ["legs"], "legs": ["legs"],
	"robe": ["chest", "legs"], "shoes": ["feet"],
}

## bare piece -> the clothing that covers it: it shows only once that is off, so no skin can poke
## through the robe while running.
const UNDER := {"torso": "robe", "braies": "robe", "legs": "robe"}

## Pieces that come off keep their soft shadows to themselves, so none is painted on the bare body.
const AO_GROUPS := {"robe": "robe", "braies": "braies"}

## Brown undyed wool, a darker hem, a hemp rope, linen braies; hair and face as the Outcast.
static func colors() -> Dictionary:
	var c: Dictionary = Parts.COLORS.duplicate()
	c.merge({
		"tunic": Color(0.300, 0.210, 0.140), "sleeve": Color(0.305, 0.214, 0.142), "cloak": Color(0.288, 0.200, 0.133),
		"hood_edge": Color(0.230, 0.160, 0.105),
		"rope": Color(0.500, 0.420, 0.285),
		"trousers": Color(0.560, 0.505, 0.395),
		"boot": Color(0.200, 0.140, 0.095), "boot_cuff": Color(0.225, 0.158, 0.108), "boot_foot": Color(0.185, 0.130, 0.090),
	}, true)
	return c


static func build(m) -> void:
	m.density = 1.0
	m.group = "skin"
	Body._neck(m)
	for s in [1.0, -1.0]:
		Body._arm(m, s)
	m.group = "hands"
	for s in [1.0, -1.0]:
		Body._hand(m, s)
	m.group = "head"
	Body._head(m)
	Body._face(m, false)
	m.group = "hair"
	m.density = 1.2
	HeroHair.build(m)
	m.group = "beard"
	Hair._beard(m)
	m.density = 1.0

	# --- the bare body, seen only once armor has taken the robe's place
	m.group = "torso"
	_bare_torso(m)
	m.group = "legs"
	var first: int = m.charts.size()
	for s in [1.0, -1.0]:
		Clothes._leg(m, s)
	_restyle(m, first, "skin")
	m.group = "braies"
	_braies(m)
	m.group = "shoes"
	for s in [1.0, -1.0]:
		Clothes._boot(m, s, "cuffed")

	# --- the robe
	m.group = "robe"
	_robe(m)


static func _restyle(m, first: int, style: String) -> void:
	for i in range(first, m.charts.size()):
		m.charts[i].style = style


## The bare chest and shoulders: the torso's own shape (a hair inside the robe) and the shoulder
## caps the arms (Body._arm, from |x| 0.30) do not reach.
static func _bare_torso(m) -> void:
	var rings := []
	for y in [0.96, 1.05, 1.15, 1.24, 1.33, 1.41, 1.47, 1.52, 1.552]:
		rings.append(Shape.torso_ring(y, -0.002, 14))
	m.loft("bare_torso", rings, Shape.torso_weights)
	for s in [1.0, -1.0]:
		var caps := []
		for r in [[0.125, 1.420, -0.040, 0.070, 0.074], [0.190, 1.434, -0.058, 0.080, 0.080], [0.250, 1.440, -0.065, 0.068, 0.070], [0.310, 1.441, -0.068, 0.058, 0.060]]:
			caps.append(Shape.arm_ring(s, r[0], r[1], r[2], r[3], r[4], 8))
		m.loft("skin", caps, Shape.arm_weights)


## Short linen braies: the hips (Clothes._trousers) and the tops of the thighs.
static func _braies(m) -> void:
	Clothes._trousers(m)
	for s in [1.0, -1.0]:
		var thigh: String = Shape.sided("thigh", s)
		var rings := []
		for r in [[0.955, 0.086, -0.008, 0.095, 0.110], [0.880, 0.090, -0.007, 0.100, 0.106], [0.800, 0.094, -0.006, 0.097, 0.102]]:
			rings.append(Clothes.Mesh_.ring(Vector3(r[1] * s, r[0], r[2]), Vector3.RIGHT, Vector3.BACK, r[3], r[4], 9, 2.3, -PI * 0.5))
		m.loft("trousers", rings, [{"pelvis": 0.5, thigh: 0.5}, {"pelvis": 0.2, thigh: 0.8}, {"pelvis": 0.08, thigh: 0.92}])


## The habit: one long wool robe to the ankles, full sleeves to the wrist that widen a little, a round
## neck, a darker hem, and a rope tied at the waist with its two ends hanging at the left hip.
static func _robe(m) -> void:
	var rings := []
	for y in [1.05, 1.15, 1.24, 1.33, 1.41, 1.47, 1.52, 1.552]:
		rings.append(Shape.torso_ring(y, 0.012, 14))
	m.loft("tunic", rings, Shape.torso_weights)
	# a turned neck band
	var band := []
	for r in [[1.538, 0.012], [1.550, 0.020], [1.566, 0.016], [1.572, 0.006]]:
		band.append(Shape.torso_ring(r[0], r[1], 14))
	m.loft("hood_edge", band, Shape.torso_weights)
	# from the waist to the ankle, loose
	var rows := [
		[1.060, 0.164, 0.128, -0.134], [0.960, 0.192, 0.140, -0.152], [0.860, 0.212, 0.150, -0.164],
		[0.700, 0.224, 0.162, -0.178], [0.500, 0.236, 0.176, -0.194], [0.300, 0.250, 0.190, -0.210], [0.110, 0.266, 0.204, -0.224],
	]
	var skirt := []
	for r in rows:
		skirt.append(HA._oval(r[0], r[1], r[2], r[3], 20))
	m.loft("cloak", skirt, HA.robe_weights)
	var hem := []
	for r in [[0.160, 0.260, 0.200, -0.220, 0.003], [0.158, 0.262, 0.202, -0.222, 0.007], [0.108, 0.268, 0.206, -0.226, 0.007], [0.104, 0.264, 0.202, -0.222, 0.0]]:
		hem.append(HA._oval(r[0], r[1] + r[4], r[2] + r[4], r[3] - r[4], 20))
	m.loft("hood_edge", hem, HA.robe_weights)
	for s in [1.0, -1.0]:
		_sleeve(m, s)
	_rope(m)


static func _sleeve(m, s: float) -> void:
	var rows := [
		[0.125, 1.420, -0.040, 0.080, 0.086], [0.188, 1.436, -0.058, 0.094, 0.094], [0.250, 1.440, -0.065, 0.086, 0.088],
		[0.340, 1.440, -0.068, 0.082, 0.084], [0.440, 1.441, -0.069, 0.084, 0.086], [0.540, 1.441, -0.068, 0.090, 0.093],
		[0.640, 1.441, -0.068, 0.098, 0.101], [0.700, 1.441, -0.068, 0.102, 0.105],
	]
	var rings := []
	for r in rows:
		rings.append(Shape.arm_ring(s, r[0], r[1], r[2], r[3], r[4], 10))
	m.loft("sleeve", rings, Shape.arm_weights)
	# a darker band round the opening
	var cuff := []
	for r in [[0.672, 0.100, 0.103], [0.674, 0.106, 0.109], [0.704, 0.108, 0.111], [0.706, 0.101, 0.104]]:
		cuff.append(Shape.arm_ring(s, r[0], 1.441, -0.068, r[1], r[2], 10))
	m.loft("hood_edge", cuff, Shape.arm_weights)


## A hemp rope round the waist, knotted at the left hip, two ends hanging to the knee.
static func _rope(m) -> void:
	for r in [[1.030, 0.026], [1.046, 0.026]]:
		var rings := []
		for k in [[r[0] - 0.007, 0.0], [r[0], 0.008], [r[0] + 0.007, 0.0], [r[0], -0.004]]:
			rings.append(Shape.torso_ring(k[0], r[1] + k[1], 16))
		m.loft("rope", rings, Shape.torso_weights)
	var knot := Shape.torso_face(0.100, 1.036, 1.0, 0.040)
	m.box("rope", knot, Vector3(0.034, 0.030, 0.026), Shape.torso_weights(knot))
	for e in [[0.090, 0.000, 0.040], [0.116, 0.018, 0.020]]:
		var top := knot + Vector3(e[1] - 0.008, -0.014, 0.004)
		var mid := Vector3(e[0] + 0.012, 0.820, 0.170 + e[2] * 0.2)
		var end := Vector3(e[0] + 0.006, 0.600, 0.186 + e[2] * 0.2)
		m.bar("rope", top, mid, 0.014, 0.012, Vector3.BACK, Clothes.skirt_weights)
		m.bar("rope", mid, end, 0.013, 0.011, Vector3.BACK, HA.robe_weights)
		m.box("rope", end + Vector3(0, -0.012, 0), Vector3(0.022, 0.026, 0.020), HA.robe_weights(end))
