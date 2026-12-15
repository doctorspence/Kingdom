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


# ------------------------------------------------------------------ Classic Mystic Robes

## The Classic Mystic Robes (docs/concept/mystic/, owner 2026-12-10: "basic wizard, hat and hood
## variation"): a plain blue robe top and a separate robe skirt, a soft pointed hat or a deep hood,
## brown gloves and shoes. No gold, no stars, no runes.
const MYSTIC := ["mystic_robe_top", "mystic_robe_skirt", "mystic_hat", "mystic_hood", "mystic_gloves", "mystic_shoes"]

## Head pieces that sit on top of the hair instead of hiding it (eq_outcast.gd is_hidden).
const KEEP_HAIR := ["mystic_hat"]

## Mystic blue wool, a darker skirt, undyed linen trim, a brown sash and brown leather.
const MYSTIC_COLORS := {
	"tunic": Color(0.200, 0.300, 0.500), "sleeve": Color(0.205, 0.305, 0.505),
	"cloak": Color(0.160, 0.245, 0.410), "robe_lining": Color(0.130, 0.200, 0.335),
	"hood_up": Color(0.195, 0.295, 0.490), "cowl": Color(0.190, 0.288, 0.480), "hood": Color(0.190, 0.288, 0.480),
	"hood_edge": Color(0.640, 0.595, 0.480),
	"mask": Color(0.290, 0.225, 0.175),
	"strap": Color(0.300, 0.200, 0.130), "belt": Color(0.240, 0.160, 0.100),
	"grip": Color(0.330, 0.225, 0.150), "trim": Color(0.250, 0.170, 0.110),
	"boot": Color(0.300, 0.205, 0.120), "boot_cuff": Color(0.330, 0.228, 0.135), "boot_foot": Color(0.280, 0.190, 0.110),
	"metal": Color(0.330, 0.312, 0.290),
}


static func build_mystic(m) -> void:
	m.density = 1.0
	m.group = "mystic_robe_top"
	_robe_top(m)
	m.group = "mystic_robe_skirt"
	_robe_skirt(m)
	m.group = "mystic_hat"
	_wizard_hat(m)
	m.group = "mystic_hood"
	Clothes._hood(m, true, "deep")
	m.group = "mystic_gloves"
	var first: int = m.charts.size()
	for s in [1.0, -1.0]:
		_glove(m, s)
	for i in range(first, m.charts.size()):
		if m.charts[i].style in ["hand", "finger"]:
			m.charts[i].style = "grip"
	m.group = "mystic_shoes"
	for s in [1.0, -1.0]:
		Clothes._boot(m, s, "cuffed")


## The robe top: the body to the hips with a linen hem band, full sleeves with wide turned-back linen
## cuffs, a linen V at the neck, a cloth sash knotted at the hip and one pouch.
static func _robe_top(m) -> void:
	Clothes._tunic(m, "tunic")
	# to the hips, straight hem (no split: it stops above the stride)
	var rows := [[1.040, 0.164, 0.126, -0.132], [0.955, 0.198, 0.140, -0.154], [0.875, 0.218, 0.150, -0.166]]
	var rings := []
	for r in rows:
		rings.append(_oval(r[0], r[1], r[2], r[3], 18))
	m.loft("tunic", rings, Clothes.skirt_weights)
	var hem := []
	for r in [[0.902, 0.214, 0.150, -0.164, 0.004], [0.900, 0.218, 0.154, -0.168, 0.008], [0.868, 0.224, 0.156, -0.170, 0.008], [0.866, 0.220, 0.152, -0.166, 0.002]]:
		hem.append(_oval(r[0], r[1] + r[4], r[2] + r[4], r[3] - r[4], 18))
	m.loft("hood_edge", hem, Clothes.skirt_weights)
	for s in [1.0, -1.0]:
		_robe_sleeve(m, s)
	_linen_v(m)
	# the sash: a cloth band round the waist, knotted at the left hip with two hanging ends
	var band := []
	for r in [[1.020, 0.006], [1.028, 0.020], [1.084, 0.019], [1.092, 0.005]]:
		band.append(Shape.torso_ring(r[0], r[1], 16))
	m.loft("mask", band, Shape.torso_weights, {"inside": Vector3(0, 1.054, -0.01)})
	Parts._sash(m)
	Armor._pouch(m)


## An oval ring round the body: height, half width, front z, back z.
static func _oval(y: float, hw: float, front: float, back: float, n: int) -> Array:
	var cz := (front + back) * 0.5
	var hd := (front - back) * 0.5
	var out := []
	for i in n:
		var a := TAU * i / n
		var sn := sin(a)
		var cs := cos(a)
		out.append(Vector3(signf(sn) * pow(absf(sn), 0.8) * hw, y, cz + signf(cs) * pow(absf(cs), 0.8) * hd))
	return out


## A full-length sleeve to the wrist, ending in a wide turned-back linen cuff.
static func _robe_sleeve(m, s: float) -> void:
	# [|x|, y, z, radius up/down, radius front/back]
	var rows := [
		[0.125, 1.420, -0.040, 0.076, 0.082], [0.188, 1.436, -0.058, 0.092, 0.092], [0.250, 1.440, -0.065, 0.084, 0.086],
		[0.330, 1.440, -0.068, 0.080, 0.082], [0.430, 1.441, -0.069, 0.079, 0.081], [0.520, 1.441, -0.068, 0.080, 0.082],
		[0.600, 1.441, -0.068, 0.078, 0.081],
	]
	var rings := []
	for r in rows:
		rings.append(Shape.arm_ring(s, r[0], r[1], r[2], r[3], r[4], 10))
	m.loft("sleeve", rings, Shape.arm_weights)
	var cuff := []
	for r in [[0.596, 0.076, 0.079], [0.606, 0.092, 0.095], [0.690, 0.096, 0.099], [0.700, 0.086, 0.089], [0.684, 0.074, 0.077]]:
		cuff.append(Shape.arm_ring(s, r[0], 1.441, -0.068, r[1], r[2], 10))
	m.loft("hood_edge", cuff, Shape.arm_weights)


## The neck: a V of undyed linen undershirt, edged in the robe's blue.
static func _linen_v(m) -> void:
	var w := Shape.torso_weights
	var top_l := Shape.torso_face(0.046, 1.540, 1.0, 0.004)
	var top_r := Shape.torso_face(-0.046, 1.540, 1.0, 0.004)
	var bottom := Shape.torso_face(0.0, 1.395, 1.0, 0.004)
	var mid_l := Shape.torso_face(0.028, 1.468, 1.0, 0.004)
	var mid_r := Shape.torso_face(-0.028, 1.468, 1.0, 0.004)
	m.poly("hood_edge", [top_l, mid_l, bottom, mid_r, top_r], w, Vector3(0, 1.47, 0.0))
	for pair in [[top_l, mid_l], [mid_l, bottom], [bottom, mid_r], [mid_r, top_r]]:
		m.bar("tunic", pair[0], pair[1], 0.014, 0.008, Vector3.BACK, w)


## The robe skirt (Legs): waist to ankle, widening to the hem, with a linen hem band. It follows the
## pelvis at the top and the legs more and more toward the hem.
static func _robe_skirt(m) -> void:
	var rows := [
		[1.030, 0.152, 0.112, -0.120], [0.950, 0.182, 0.128, -0.142], [0.860, 0.206, 0.140, -0.156],
		[0.700, 0.218, 0.154, -0.170], [0.500, 0.230, 0.168, -0.186], [0.300, 0.244, 0.182, -0.202], [0.130, 0.258, 0.196, -0.216],
	]
	_slit_skirt(m, "cloak", rows)
	var hem := []
	for r in [[0.190, 0.252, 0.190, -0.210, 0.004], [0.188, 0.254, 0.192, -0.212, 0.009], [0.128, 0.260, 0.198, -0.218, 0.009], [0.124, 0.256, 0.194, -0.214, 0.0]]:
		hem.append(_slit_oval(r[0], r[1] + r[4], r[2] + r[4], r[3] - r[4], 20))
	m.loft("hood_edge", hem, robe_weights, {"closed": false})


## Where the slit up the back of a long robe ends (just under the seat).
const SLIT_TOP := 0.74


## A long skirt from rows of [height, half width, front z, back z], slit up the back below SLIT_TOP so
## each half moves with its own leg and a heel kicked up behind does not go through the cloth.
static func _slit_skirt(m, style: String, rows: Array) -> void:
	var rings := []
	for k in rows.size() - 1:
		# extra rings round the knees, where the cloth has to bend
		var steps := 4 if rows[k + 1][0] < 0.65 and rows[k][0] > 0.35 else 1
		for i in steps:
			var t := float(i) / steps
			var r := []
			for j in 4:
				r.append(lerpf(rows[k][j], rows[k + 1][j], t))
			rings.append(_slit_oval(r[0], r[1], r[2], r[3], 20))
	var last: Array = rows[rows.size() - 1]
	rings.append(_slit_oval(last[0], last[1], last[2], last[3], 20))
	m.loft(style, rings, robe_weights, {"closed": false})
	# the lining: a wall of cloth inside each half, from the front to the slit, so a leg is wrapped all
	# round and nobody sees into the robe through the slit
	for side in [1.0, -1.0]:
		var wall := []
		for i in 10:
			var y := lerpf(SLIT_TOP + 0.03, last[0], i / 9.0)
			var k := 0
			while k < rows.size() - 2 and rows[k + 1][0] > y:
				k += 1
			var t: float = (rows[k][0] - y) / (rows[k][0] - rows[k + 1][0])
			var front := lerpf(rows[k][2], rows[k + 1][2], t) - 0.004
			var back := lerpf(rows[k][3], rows[k + 1][3], t)
			var line := []
			for j in 7:
				var u := j / 6.0
				line.append(Vector3(side * lerpf(0.004, _slit_gap(y), u), y, lerpf(front, back, u)))
			wall.append(line)
		m.loft("robe_lining", wall, robe_weights, {"closed": false, "inside": Vector3(side * 0.1, 0.42, 0.0)})


static func _slit_gap(y: float) -> float:
	return 0.018 * clampf((SLIT_TOP - y) / 0.6, 0.0, 1.0)


## _oval, but open at the back: the gap is nothing at SLIT_TOP and under two centimeters a side at the hem.
static func _slit_oval(y: float, hw: float, front: float, back: float, n: int) -> Array:
	var gap := _slit_gap(y)
	var cz := (front + back) * 0.5
	var hd := (front - back) * 0.5
	var out := []
	for i in n + 1:
		var a := PI + TAU * i / n
		var sn := sin(a)
		var cs := cos(a)
		var x := signf(sn) * pow(absf(sn), 0.8) * hw
		if i == 0 or i == n:
			x = -gap if i == 0 else gap
		out.append(Vector3(x, y, cz + signf(cs) * pow(absf(cs), 0.8) * hd))
	return out


static func robe_weights(p: Vector3) -> Dictionary:
	var low := smoothstep(SLIT_TOP, 0.50, p.y)
	# the back follows the shins more than the front, so a heel kicked up behind lifts the cloth
	var back := smoothstep(0.06, -0.12, p.z)
	var legs := clampf((1.0 - p.y) / 0.25, 0.0, 1.0) * lerpf(0.92, 1.0, low * back)
	var calf := lerpf(clampf((0.60 - p.y) / 0.30, 0.0, 1.0) * 0.45, smoothstep(0.62, 0.44, p.y), back)
	# the two halves part along the slit: below it each side belongs to one leg only
	var left := clampf(0.5 + p.x / lerpf(0.14, 0.003, low * back), 0.0, 1.0)
	var out := {"pelvis": 1.0 - legs}
	for pair in [["thigh_l", (1.0 - calf) * left], ["thigh_r", (1.0 - calf) * (1.0 - left)], ["calf_l", calf * left], ["calf_r", calf * (1.0 - left)]]:
		if legs * pair[1] > 0.001:
			out[pair[0]] = legs * pair[1]
	return out


## Where a point must be built so it lands on `p` once the head is scaled (bandit_body.gd HEAD_SCALE).
static func _pre(p: Vector3) -> Vector3:
	return Body.HEAD_PIVOT + (p - Body.HEAD_PIVOT) / Body.HEAD_SCALE


static func _head_ring(y: float, cx: float, cz: float, rx: float, rz: float, n: int, droop := 0.0) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		# the brim dips a little at the sides and back
		var dy := -droop * (0.6 + 0.4 * sin(a) * sin(a)) * (1.0 if cos(a) < 0.3 else 0.5)
		out.append(_pre(Vector3(cx + sin(a) * rx, y + dy, cz + cos(a) * rz)))
	return out


## The wizard hat: a tall soft felt cone that leans back and to one side near the tip, a wide floppy
## brim and a plain leather band. Sized to sit just outside the player's hair (top 1.84 m, ±0.10 m).
static func _wizard_hat(m) -> void:
	var w := {"Head": 1.0}
	var n := 16
	var cz := -0.032
	# brim: a flat ring with some thickness, drooping toward its edge
	var brim := [
		_head_ring(1.728, 0.0, cz, 0.120, 0.128, n), _head_ring(1.718, 0.0, cz, 0.270, 0.282, n, 0.024),
		_head_ring(1.708, 0.0, cz, 0.272, 0.284, n, 0.026), _head_ring(1.716, 0.0, cz, 0.118, 0.126, n),
	]
	m.loft("hood_up", brim, w)
	# the cone, from the band to a bent tip
	var cone_rows := [
		[1.726, 0.000, cz, 0.119, 0.127], [1.800, 0.000, cz - 0.004, 0.108, 0.116], [1.880, 0.004, cz - 0.012, 0.088, 0.094],
		[1.960, 0.014, cz - 0.030, 0.064, 0.068], [2.030, 0.034, cz - 0.058, 0.040, 0.043], [2.080, 0.064, cz - 0.090, 0.020, 0.022],
		[2.096, 0.094, cz - 0.116, 0.004, 0.004],
	]
	var cone := []
	for r in cone_rows:
		cone.append(_head_ring(r[0], r[1], r[2], r[3], r[4], n))
	m.loft("hood_up", cone, w, {"cap_end": true})
	# the leather band round the base of the cone
	var band := []
	for r in [[1.730, 0.0], [1.733, 0.007], [1.772, 0.006], [1.776, 0.0]]:
		var k: float = (r[0] - 1.726) / 0.074
		band.append(_head_ring(r[0], 0.0, cz - 0.004 * k, lerpf(0.119, 0.108, k) + r[1], lerpf(0.127, 0.116, k) + r[1], n))
	m.loft("strap", band, w)
