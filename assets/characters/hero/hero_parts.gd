extends RefCounted
## The player character (the Outcast, DESIGN.md 12.1) built the same way as the bandits: low-poly,
## flat-shaded, hand-painted, on the shared UAL1 skeleton, from the same body (bandit_shape.gd and
## bandit_body.gd), so the player and the bandits are one family.
##
## Unlike a bandit, the player is split into pieces so armor can replace them cleanly: every piece is
## its own mesh, and CharacterModel hides a piece while armor covers it (PIECES says which slots do).
## The body under the clothes is hero_bare.gd, shared by every class; it shows only where the clothes are
## off and the armor leaves it open, so there is no hidden skin to poke through anything.
##
## What it wears (the Outcast sheet, docs/concept/outcast_male_sheet.webp): a laced linen shirt with
## rolled sleeves and a shirt tail, leather bracers over wrapped forearms, dark wool trousers, cuffed
## boots, a belt with a pouch, a satchel strap and a faded red sash, an olive cowl with the hood down,
## a long olive cloak held by a bronze clasp, shoulder-length brown hair and a short beard.
## tools/build_hero.gd builds and paints it (hero_male.scn).

const Shape := preload("res://assets/characters/bandit/bandit_shape.gd")
const Mesh_ := preload("res://assets/characters/bandit/bandit_mesh.gd")
const Body := preload("res://assets/characters/bandit/bandit_body.gd")
const Hair := preload("res://assets/characters/bandit/bandit_hair.gd")
const Clothes := preload("res://assets/characters/bandit/bandit_clothes.gd")
const Armor := preload("res://assets/characters/bandit/bandit_armor.gd")
const HeroHair := preload("res://assets/characters/hero/hero_hair.gd")

## piece -> the armor slots that hide it ([] = always shows).
const PIECES := {
	"head": [], "skin": ["chest"], "hands": ["hands"], "hair": ["head"], "beard": [],
	"shirt": ["chest"], "bracers": ["hands", "chest"], "belt": ["chest"], "cloak": ["chest", "cloak"],
	"trousers": ["legs"], "boots": ["feet"],
}

## Which armor slots take the clothes off each part of the bare body (hero_bare.gd).
const BARE := {"upper": ["chest"], "lower": ["legs"]}

## The Outcast's colours, as overrides of bandit_paint.gd STYLES.
const COLORS := {
	# undyed linen
	"tunic": Color(0.560, 0.505, 0.390), "tunic_skirt": Color(0.535, 0.478, 0.365), "sleeve": Color(0.575, 0.520, 0.405),
	# dark wool
	"trousers": Color(0.200, 0.172, 0.150),
	# olive cowl, hood and cloak
	"cowl": Color(0.255, 0.268, 0.150), "hood": Color(0.232, 0.245, 0.138), "cloak": Color(0.225, 0.240, 0.135),
	# faded red sash
	"mask": Color(0.420, 0.130, 0.090),
	# bronze clasp
	"pick_edge": Color(0.560, 0.400, 0.200),
	"hair": Color(0.225, 0.142, 0.082), "fur": Color(0.155, 0.097, 0.058), "beard": Color(0.215, 0.135, 0.080), "brow": Color(0.140, 0.088, 0.055),
	"bracer": Color(0.235, 0.150, 0.088),
	# laced boots in dark brown leather, as on the Outcast sheet (bandit_clothes.gd BOOT_COLORS "dark")
	"boot": Color(0.178, 0.126, 0.088), "boot_cuff": Color(0.205, 0.148, 0.102), "boot_foot": Color(0.165, 0.118, 0.082),
}


## Builds every piece into `m` (a bandit_mesh.gd builder), each in its own group.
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
	m.group = "shirt"
	Clothes._tunic(m, "tunic")
	Clothes._skirt(m, "tunic_skirt")
	_neckline(m)
	for s in [1.0, -1.0]:
		_rolled_sleeve(m, s)
	m.group = "bracers"
	for s in [1.0, -1.0]:
		Armor._forearm(m, s, true)
	m.group = "trousers"
	Clothes._trousers(m)
	for s in [1.0, -1.0]:
		Clothes._leg(m, s)
	m.group = "boots"
	for s in [1.0, -1.0]:
		Clothes._boot(m, s, "laced")
	m.group = "belt"
	Armor._belt(m, 0.002)
	Armor._pouch(m)
	Armor._diagonal(m, 1.0, 0.002)
	_sash(m)
	m.group = "cloak"
	Clothes._cowl(m, false, true)
	Clothes._cloak(m)
	_clasp(m)


## Only the parts that lie on the body (skin, shirt body, trousers, boots, hands, head), with their
## weights: armor copies its weights from these (eq_armor.gd body_source) so it bends like the body.
static func build_weight_source(m) -> void:
	m.group = "src"
	Body._neck(m)
	for s in [1.0, -1.0]:
		Body._arm(m, s)
		Body._hand(m, s)
		Clothes._leg(m, s)
		Clothes._boot(m, s, "laced")
		_rolled_sleeve(m, s)
	Body._head(m)
	Clothes._tunic(m, "tunic")
	Clothes._trousers(m)


## The open neck of the shirt: a V of skin, laced across.
static func _neckline(m) -> void:
	var w := Shape.torso_weights
	var top_l := Shape.torso_face(0.040, 1.540, 1.0, 0.003)
	var top_r := Shape.torso_face(-0.040, 1.540, 1.0, 0.003)
	var bottom := Shape.torso_face(0.0, 1.405, 1.0, 0.003)
	var mid_l := Shape.torso_face(0.024, 1.472, 1.0, 0.003)
	var mid_r := Shape.torso_face(-0.024, 1.472, 1.0, 0.003)
	m.poly("skin", [top_l, mid_l, bottom, mid_r, top_r], w, Vector3(0, 1.47, 0.0))
	# the hem round the opening
	for pair in [[top_l, mid_l], [mid_l, bottom], [bottom, mid_r], [mid_r, top_r]]:
		m.bar("tunic", pair[0], pair[1], 0.012, 0.007, Vector3.BACK, w)
	# laces crossing the V
	for i in 3:
		var y := 1.425 + i * 0.034
		var half := lerpf(0.006, 0.034, (y - 1.405) / 0.135) + 0.006
		var a := Shape.torso_face(half, y, 1.0, 0.008)
		var b := Shape.torso_face(-half, y + 0.022, 1.0, 0.008)
		var c := Shape.torso_face(-half, y, 1.0, 0.008)
		var d := Shape.torso_face(half, y + 0.022, 1.0, 0.008)
		m.bar("lace", a, b, 0.006, 0.005, Vector3.BACK, w)
		m.bar("lace", c, d, 0.006, 0.005, Vector3.BACK, w)


## A full linen sleeve rolled up to just above the elbow: the arm, then a thick turned-back roll.
static func _rolled_sleeve(m, s: float) -> void:
	# [|x|, y, z, radius up/down, radius front/back]
	var rows := [
		[0.125, 1.420, -0.040, 0.076, 0.082], [0.188, 1.436, -0.058, 0.090, 0.090], [0.250, 1.440, -0.065, 0.081, 0.083],
		[0.318, 1.440, -0.068, 0.074, 0.076], [0.385, 1.440, -0.069, 0.072, 0.074], [0.420, 1.440, -0.069, 0.066, 0.068],
	]
	var rings := []
	for r in rows:
		rings.append(Shape.arm_ring(s, r[0], r[1], r[2], r[3], r[4], 10))
	m.loft("sleeve", rings, Shape.arm_weights)
	# the roll: a fat ring of turned cloth, a little uneven
	var roll := []
	for r in [[0.398, 0.070, 0.072], [0.408, 0.082, 0.085], [0.432, 0.084, 0.087], [0.446, 0.064, 0.066]]:
		var ring := Shape.arm_ring(s, r[0], 1.440, -0.069, r[1], r[2], 10)
		for i in ring.size():
			ring[i].x += 0.004 * sin(i * 2.1) * s
		roll.append(ring)
	m.loft("sleeve", roll, Shape.arm_weights)


## The faded red sash: knotted at the left of the belt, two torn ends hanging to the knee.
static func _sash(m) -> void:
	var w := Clothes.skirt_weights
	var knot := Shape.torso_face(0.070, 1.050, 1.0, 0.030)
	var kw: Dictionary = Shape.torso_weights(knot)
	m.box("mask", knot, Vector3(0.050, 0.052, 0.024), kw, Basis(Vector3.BACK, 0.25))
	# [top offset x, bottom x, bottom y, width]
	for e in [[0.058, 0.082, 0.700, 0.052], [0.084, 0.124, 0.775, 0.042]]:
		var top := Vector3(e[0], 1.020, 0.150)
		var low := Vector3(e[1], e[2], 0.168)
		var mid := top.lerp(low, 0.5) + Vector3(0.0, 0.0, 0.010)
		var half: float = e[3] * 0.5
		# a strip in three parts, its end cut in a V
		var left := [top + Vector3(-half, 0, 0), mid + Vector3(-half * 1.05, 0, 0), low + Vector3(-half * 1.1, 0, 0)]
		var right := [top + Vector3(half, 0, 0), mid + Vector3(half * 1.05, 0, 0), low + Vector3(half * 1.1, 0.018, 0)]
		for i in 2:
			m.poly("mask", [left[i], right[i], right[i + 1], left[i + 1]], w, (left[i] + right[i + 1]) * 0.5 - Vector3(0, 0, 0.04))
		var tip := low + Vector3(0.0, -0.030, 0.002)
		m.poly("mask", [left[2], right[2], tip], w, low - Vector3(0, 0, 0.04))


## A bronze ring clasp where the cowl meets at the throat.
static func _clasp(m) -> void:
	var c := Vector3(0.0, 1.475, 0.168)
	var w := {"spine_03": 1.0}
	var n := 8
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var p := c + Vector3(cos(a), sin(a), 0.0) * 0.024
		var q := c + Vector3(cos(b), sin(b), 0.0) * 0.024
		m.bar("pick_edge", p, q + (q - p) * 0.1, 0.010, 0.010, Vector3.BACK, w)
	m.bar("pick_edge", c + Vector3(-0.022, 0.0, 0.004), c + Vector3(0.022, 0.0, 0.004), 0.007, 0.007, Vector3.BACK, w)
