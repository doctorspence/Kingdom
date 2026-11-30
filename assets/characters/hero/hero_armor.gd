extends RefCounted
## Player armor built with the same kit as the player's own clothes (hero_parts.gd, bandit_*.gd): the same
## low-poly shapes, sized for the same body, painted by bandit_paint.gd. Each piece is its own group, saved
## as its own item scene by tools/build_hero_armor.gd, so every piece can be worn on its own.
## Owner, 2026-11-29: "make it like the default one" (docs/armor_redesign/).
##
## A piece replaces the clothes it covers (hero_parts.gd PIECES hides them), so it is built at the size
## of those clothes, not over them.

const Shape := preload("res://assets/characters/bandit/bandit_shape.gd")
const Body := preload("res://assets/characters/bandit/bandit_body.gd")
const Clothes := preload("res://assets/characters/bandit/bandit_clothes.gd")
const Armor := preload("res://assets/characters/bandit/bandit_armor.gd")
const Parts := preload("res://assets/characters/hero/hero_parts.gd")

## The leather set: item scene name -> the group it is built in.
const LEATHER := ["leather_body", "leather_breeches", "leather_gloves", "leather_boots", "leather_hood", "leather_pauldrons"]

## Colours for the leather set (overrides of bandit_paint.gd STYLES), after the armor sheet: a deep
## brown jerkin, darker straps and belt, undyed linen sleeves, charcoal-brown trousers, warm brown boots.
const LEATHER_COLORS := {
	"tunic": Color(0.560, 0.505, 0.390), "sleeve": Color(0.575, 0.520, 0.405),
	"vest": Color(0.235, 0.150, 0.090), "trim": Color(0.135, 0.088, 0.055), "lace": Color(0.300, 0.215, 0.135),
	"strap": Color(0.140, 0.090, 0.055), "belt": Color(0.130, 0.082, 0.050),
	"bracer": Color(0.215, 0.138, 0.082), "pauldron": Color(0.245, 0.158, 0.092),
	"trousers": Color(0.165, 0.128, 0.098),
	"boot": Color(0.290, 0.190, 0.105), "boot_cuff": Color(0.320, 0.212, 0.115), "boot_foot": Color(0.250, 0.165, 0.092),
	"hood_up": Color(0.235, 0.152, 0.092), "hood_edge": Color(0.165, 0.105, 0.062),
	"cowl": Color(0.225, 0.146, 0.088),
	"grip": Color(0.205, 0.132, 0.078),
	# a dull, dark buckle (no bright or gold metal)
	"metal": Color(0.330, 0.312, 0.290),
}


static func build_leather(m) -> void:
	m.density = 1.0
	m.group = "leather_body"
	_leather_jerkin(m)
	m.group = "leather_breeches"
	Clothes._trousers(m)
	for s in [1.0, -1.0]:
		Clothes._leg(m, s)
	m.group = "leather_boots"
	for s in [1.0, -1.0]:
		Clothes._boot(m, s)
	m.group = "leather_gloves"
	var first: int = m.charts.size()
	for s in [1.0, -1.0]:
		_glove(m, s)
	# the hand's skin styles become leather
	for i in range(first, m.charts.size()):
		if m.charts[i].style in ["hand", "finger"]:
			m.charts[i].style = "grip"
	m.group = "leather_hood"
	Clothes._hood(m, true)
	m.group = "leather_pauldrons"
	for s in [1.0, -1.0]:
		Armor._shoulder(m, s, "pauldron")


## The jerkin: a linen shirt under a leather vest laced down the front, which carries on below the belt
## as a short split skirt to the top of the thighs; sleeves rolled to the elbow, strapped leather
## bracers, one strap across the chest and a belt with a square buckle (the armor sheet's leather set).
static func _leather_jerkin(m) -> void:
	Clothes._tunic(m, "tunic")
	Parts._neckline(m)
	for s in [1.0, -1.0]:
		Parts._rolled_sleeve(m, s)
		Armor._forearm(m, s, true)
	Armor._vest(m, true)
	Armor._laces(m)
	_jerkin_skirt(m)
	Armor._diagonal(m, 1.0, Armor.VEST)
	Armor._belt(m, Armor.VEST)


## The vest below the belt: a plain leather skirt to the top of the thighs, split at the front so the
## legs can move, with a darker edge along the hem.
static func _jerkin_skirt(m) -> void:
	# [height, half width, front z, back z, front split (radians)]
	var rows := [
		[1.075, 0.168, 0.128, -0.134, 0.06], [0.985, 0.190, 0.138, -0.150, 0.08],
		[0.905, 0.202, 0.144, -0.158, 0.13], [0.890, 0.203, 0.145, -0.159, 0.135],
	]
	var n := 19
	var rings := []
	for r in rows:
		var cz: float = (r[2] + r[3]) * 0.5
		var hd: float = (r[2] - r[3]) * 0.5
		var ring := []
		for i in n:
			var a := lerpf(r[4], TAU - r[4], float(i) / (n - 1))
			var sn := sin(a)
			var cs := cos(a)
			ring.append(Vector3(signf(sn) * pow(absf(sn), 0.78) * r[1], r[0], cz + signf(cs) * pow(absf(cs), 0.78) * hd))
		rings.append(ring)
	var inside := Vector3(0, 0.98, -0.01)
	m.loft("vest", rings.slice(0, 3), Clothes.skirt_weights, {"closed": false, "inside": inside})
	m.loft("trim", rings.slice(2, 4), Clothes.skirt_weights, {"closed": false, "inside": inside})


## A leather glove: the hand's own shape (the hands piece hides under it) painted as leather, with a
## short flared cuff over the wrist.
static func _glove(m, s: float) -> void:
	Body._hand(m, s)
	var cuff := []
	for r in [[0.700, 0.046, 0.054], [0.722, 0.050, 0.058], [0.745, 0.044, 0.052]]:
		cuff.append(Shape.arm_ring(s, r[0], 1.443, -0.066, r[1], r[2], 8))
	m.loft("trim", cuff, Shape.arm_weights)
