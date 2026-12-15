extends RefCounted
## The Vanguard's base look (owner 2026-12-15, from a reference photo): the same player body as the
## Outcast (hero_parts.gd), dressed as a plain 12th-century knight. A mail shirt to the knee under a
## long sleeveless cloth surcoat, stained and undyed with grey edges, tied with a rope; a riveted
## steel collar, steel forearm guards and gauntlets; wool hose and leather boots. Short sandy hair.
##
## No badge or colours on the cloth. tools/build_hero.gd -- vanguard builds hero_vanguard.scn.

const Shape := preload("res://assets/characters/bandit/bandit_shape.gd")
const Mesh_ := preload("res://assets/characters/bandit/bandit_mesh.gd")
const Body := preload("res://assets/characters/bandit/bandit_body.gd")
const Clothes := preload("res://assets/characters/bandit/bandit_clothes.gd")
const HeroHair := preload("res://assets/characters/hero/hero_hair.gd")
const Parts := preload("res://assets/characters/hero/hero_parts.gd")

## piece -> the armor slots that hide it ([] = always shows).
const PIECES := {
	"head": [], "skin": ["chest"], "arms": ["chest"], "hands": ["hands", "chest"], "hair": ["head"], "scalp": ["head"],
	"surcoat": ["chest"], "shoulders": ["chest"], "tail": ["chest"], "collar": ["chest"], "mail": ["chest"], "skirts": ["chest", "legs"],
	"vambraces": ["hands", "chest"], "trousers": ["legs"], "thighs": ["legs"], "boots": ["feet"],
}

## Which armor slots take the clothes off each part of the bare body (hero_bare.gd). His gauntlets come
## off with the coat, so they never clash with another armor's sleeves and bracers.
const BARE := {"upper": ["chest"], "lower": ["legs"], "hands": ["chest"]}

## bare piece -> the clothing that covers it: it shows only once that is off.
const UNDER := {"arms": "mail", "thighs": "skirts"}

## Pieces that come off keep their soft shadows to themselves.
const AO_GROUPS := {"surcoat": "coat", "shoulders": "shoulders", "tail": "tail", "scalp": "scalp", "collar": "coat", "mail": "coat", "skirts": "coat", "vambraces": "coat"}

## How far the surcoat stands off the body (the mail is under it).
const COAT := 0.022

## The surcoat below the waist: [height, half width, front z, back z].
const SKIRT := [
	[1.060, 0.170, 0.130, -0.138], [0.960, 0.199, 0.147, -0.160], [0.860, 0.217, 0.158, -0.172],
	[0.700, 0.229, 0.170, -0.186], [0.500, 0.241, 0.184, -0.202], [0.330, 0.252, 0.195, -0.215],
]


static func colors() -> Dictionary:
	var c: Dictionary = Parts.COLORS.duplicate()
	c.merge({
		"trousers": Color(0.215, 0.215, 0.220),
		"rope": Color(0.340, 0.300, 0.235),
		"grip": Color(0.175, 0.125, 0.090),
		"hair": Color(0.375, 0.285, 0.190), "fur": Color(0.320, 0.240, 0.158), "brow": Color(0.250, 0.180, 0.118),
		"boot": Color(0.200, 0.145, 0.100), "boot_cuff": Color(0.230, 0.168, 0.115), "boot_foot": Color(0.185, 0.133, 0.092),
	}, true)
	return c


static func build(m) -> void:
	m.density = 1.0
	m.group = "skin"
	Body._neck(m)
	m.group = "arms"
	for s in [1.0, -1.0]:
		Body._arm(m, s)
	# a younger, clean-shaven face without the Outcast's scar
	Body.set_face({"face": {"scar": false, "stubble": 0.12, "frown": 0.7, "mouth": 0.7}})
	m.group = "head"
	Body._head(m)
	Body._face(m, false)
	m.group = "hair"
	m.density = 1.2
	_hair(m)
	m.density = 1.0

	m.group = "hands"
	for s in [1.0, -1.0]:
		_gauntlet(m, s)
	m.group = "vambraces"
	for s in [1.0, -1.0]:
		_vambrace(m, s)
	m.group = "mail"
	for s in [1.0, -1.0]:
		_mail_sleeve(m, s)
	m.group = "surcoat"
	_coat(m)
	_rope(m)
	m.group = "shoulders"
	_shoulders(m)
	m.group = "collar"
	_collar(m)
	m.group = "skirts"
	_skirts(m)
	_rope_ends(m)
	m.group = "trousers"
	Clothes._trousers(m)
	for s in [1.0, -1.0]:
		Clothes._leg(m, s)
	_split_thighs(m)
	m.group = "boots"
	for s in [1.0, -1.0]:
		Clothes._boot(m, s, "laced")


## Moves the hips and thighs of the hose into their own piece, hidden while the long skirts cover them,
## so no knee or thigh can push through the cloth in a stride.
static func _split_thighs(m) -> void:
	for i in m.charts.size():
		var c: Dictionary = m.charts[i]
		if c.group != "trousers":
			continue
		var high := []
		var low := []
		for t in c.tris:
			(high if minf(t[0].p.y, minf(t[1].p.y, t[2].p.y)) > 0.58 else low).append(t)
		if high.is_empty():
			continue
		c.tris = low
		var d := c.duplicate()
		d.group = "thighs"
		d.tris = high
		m.charts.append(d)
	m.charts = m.charts.filter(func(c): return not c.tris.is_empty())


# ------------------------------------------------------------------ hair

## Cropped round the sides, a rough fringe combed forward over the brow.
static func _hairline(a: float) -> float:
	var x := absf(wrapf(a, -PI, PI))
	var keys := [[0.0, 1.772], [0.45, 1.768], [0.80, 1.752], [1.05, 1.732], [1.35, 1.712], [1.60, 1.712], [1.85, 1.676], [2.2, 1.645], [PI, 1.632]]
	for i in keys.size() - 1:
		if x <= keys[i + 1][0]:
			return lerpf(keys[i][1], keys[i + 1][1], (x - keys[i][0]) / (keys[i + 1][0] - keys[i][0]))
	return keys[keys.size() - 1][1]


static func _hair(m) -> void:
	var n := 22
	var rows := 8
	var rings := []
	for k in rows:
		var t := lerpf(0.03, 1.0, float(k) / (rows - 1))
		var ring := []
		for i in n:
			var a := PI + TAU * i / n
			var y := lerpf(HeroHair.TOP, _hairline(a), pow(t, 0.85))
			if k == rows - 1:
				y += 0.006 if i % 2 == 0 else -0.005
			ring.append(HeroHair.surf(a, y, 0.003 + 0.004 * (1.0 - t)))
		rings.append(ring)
	m.group = "scalp"
	m.loft("fur", rings, HeroHair.weights, {"cap_start": true, "inside": HeroHair.C})
	m.group = "hair"
	# the fringe: short locks from the crown forward, ends uneven over the forehead
	var i := 0
	for a: float in [-0.80, -0.56, -0.34, -0.12, 0.10, 0.32, 0.54, 0.78]:
		var drop: float = [0.004, -0.008, 0.002, -0.010, -0.002, -0.009, 0.004, -0.004][i]
		HeroHair._lock(m, [[a * 1.5 + 0.12, 1.836], [a * 1.15 + 0.06, 1.812], [a + 0.04 * sin(i * 2.0), _hairline(a) + drop]], 0.040, 0.005, 0.004)
		i += 1
	# the sides and the back, combed down
	for s in [1.0, -1.0]:
		for q in [[1.05, 1.736], [1.32, 1.716], [1.62, 1.712], [1.92, 1.674], [2.25, 1.646], [2.62, 1.632]]:
			var a: float = q[0] * s
			HeroHair._lock(m, [[a - 0.10 * s, 1.826], [a - 0.03 * s, 1.780], [a + 0.03 * s, q[1]]], 0.050, 0.001, -0.012)
	HeroHair._lock(m, [[PI, 1.830], [PI + 0.05, 1.760], [PI - 0.03, 1.628]], 0.054, 0.002, -0.010)
	# across the crown, over the roots of the fringe
	for y in [1.836, 1.828]:
		HeroHair._lock(m, [[1.25, y - 0.014], [0.55, y], [-0.55, y], [-1.25, y - 0.014]], 0.050, 0.005)
	# over the crown, front to back
	for q in [[0.30, PI - 0.60], [-0.10, PI - 0.15], [-0.45, PI + 0.30], [0.65, PI - 1.0], [-0.80, PI + 0.80], [1.05, PI - 1.3], [-1.15, PI + 1.2]]:
		HeroHair._lock(m, [[q[0], 1.830], [lerpf(q[0], q[1], 0.5), 1.842], [q[1], 1.806], [q[1], 1.750]], 0.062, 0.004)


# ------------------------------------------------------------------ mail and steel

## The mail shirt's sleeve, loose to the wrist, bunching a little at the elbow.
static func _mail_sleeve(m, s: float) -> void:
	var rows := [
		[0.150, 1.428, -0.048, 0.084, 0.086], [0.200, 1.436, -0.060, 0.091, 0.090], [0.250, 1.440, -0.065, 0.085, 0.087],
		[0.330, 1.438, -0.068, 0.079, 0.081], [0.400, 1.437, -0.069, 0.076, 0.078], [0.430, 1.437, -0.069, 0.081, 0.083],
		[0.455, 1.437, -0.069, 0.072, 0.074], [0.485, 1.437, -0.069, 0.078, 0.080], [0.520, 1.439, -0.068, 0.072, 0.075],
		[0.600, 1.440, -0.068, 0.066, 0.070], [0.690, 1.441, -0.067, 0.052, 0.058],
	]
	var rings := []
	for r in rows:
		rings.append(Shape.arm_ring(s, r[0], r[1], r[2], r[3], r[4], 10))
	m.loft("hauberk", rings, Shape.arm_weights)


## Part of a ring round the arm, from angle a0 to a1 (0 = front, PI/2 = up).
static func _arm_arc(s: float, x: float, y: float, z: float, ry: float, rz: float, a0: float, a1: float, n: int) -> Array:
	var out := []
	for i in n:
		var a := lerpf(a0, a1, float(i) / (n - 1))
		out.append(Vector3(x * s, y + sin(a) * ry, z + cos(a) * rz))
	return out


## A steel forearm guard over the mail: flared toward the elbow, rolled at both ends, two straps.
static func _vambrace(m, s: float) -> void:
	var rings := []
	for r in [[0.520, 0.092, 0.098], [0.545, 0.080, 0.085], [0.600, 0.073, 0.078], [0.660, 0.063, 0.069], [0.700, 0.058, 0.064]]:
		var ring := Shape.arm_ring(s, r[0], 1.440, -0.068, r[1], r[2], 10)
		if r[0] < 0.53:
			# the outer (top) side runs up over the elbow in a point
			for p_i in ring.size():
				ring[p_i].x -= 0.030 * s * clampf((ring[p_i].y - 1.440) / 0.092, 0.0, 1.0)
		rings.append(ring)
	m.loft("steel", rings, Shape.arm_weights)
	for x in [[0.578, 0.077, 0.082], [0.662, 0.065, 0.071]]:
		var strap := []
		for k in [[-0.008, 0.0], [-0.007, 0.004], [0.007, 0.004], [0.008, 0.0]]:
			strap.append(Shape.arm_ring(s, x[0] + k[0], 1.440, -0.068, x[1] + k[1], x[2] + k[1], 10))
		m.loft("strap", strap, Shape.arm_weights)


## A gauntlet: a dark leather glove with a flared steel cuff and steel plates over the back of the hand
## and the fingers. The palm stays plain leather, so it closes on a weapon like the bare hand.
static func _gauntlet(m, s: float) -> void:
	var first: int = m.charts.size()
	Body._hand(m, s)
	for i in range(first, m.charts.size()):
		m.charts[i].style = "grip"
	var hand: String = Shape.sided("hand", s)
	# the cuff, over the end of the forearm guard
	var cuff := []
	for r in [[0.676, 0.072, 0.080], [0.704, 0.062, 0.071], [0.736, 0.052, 0.066], [0.758, 0.048, 0.068]]:
		cuff.append(Shape.arm_ring(s, r[0], 1.443, -0.067, r[1], r[2], 10))
	m.loft("steel", cuff, Shape.arm_weights)
	# three overlapping plates over the back of the hand
	for k in 3:
		var x := 0.748 + k * 0.036
		var lift := 0.004 * (2 - k)
		var plate := [
			_arm_arc(s, x, 1.440, -0.069, 0.046 + lift, 0.068, 0.10, PI - 0.10, 7),
			_arm_arc(s, x + 0.044, 1.440, -0.070, 0.042 + lift, 0.069, 0.10, PI - 0.10, 7),
		]
		m.loft("steel", plate, {hand: 1.0}, {"closed": false, "inside": Vector3(x * s, 1.40, -0.069)})
	# a plate on each finger joint
	for f in [["index", -0.033, [0.852, 0.899, 0.934]], ["middle", -0.059, [0.852, 0.903, 0.939]], ["ring", -0.084, [0.850, 0.897, 0.929]], ["pinky", -0.107, [0.844, 0.887, 0.914]]]:
		var j: Array = f[2]
		for k in 2:
			var bone: String = Shape.sided("%s_0%d" % [f[0], k + 1], s)
			var y := 1.4635 - k * 0.0035
			m.bar("steel", Vector3((j[k] + 0.003) * s, y, f[1]), Vector3((j[k + 1] - 0.002) * s, y - 0.002, f[1]), 0.023 - k * 0.002, 0.008, Vector3.UP, {bone: 1.0})


## The steel collar: a short standing neck on a broad round plate over the shoulders and the top of
## the chest, with a rolled edge and a row of brass rivets.
static func _collar_point(r: Array, a: float) -> Vector3:
	# r = [front y, front z, side x, side y, back y, back z]
	var c := cos(a)
	var s2 := sin(a) * sin(a)
	var y: float = lerpf(r[0] if c > 0.0 else r[4], r[3], s2)
	return Vector3(sin(a) * r[2], y, c * (r[1] if c > 0.0 else -r[5]))


static func _collar_weights(p: Vector3) -> Dictionary:
	var side := smoothstep(0.06, 0.16, absf(p.x)) * 0.35
	return {"spine_03": 1.0 - side, Shape.sided("clavicle", p.x): side}


static func _collar(m) -> void:
	var n := 20
	var lofts := [
		# the standing neck, its top edge rolled out
		["steel", [[1.560, 0.072, 0.080, 1.570, 1.572, -0.094], [1.566, 0.068, 0.076, 1.576, 1.578, -0.090], [1.562, 0.063, 0.071, 1.572, 1.574, -0.085],
				[1.545, 0.066, 0.072, 1.558, 1.556, -0.088], [1.532, 0.092, 0.092, 1.556, 1.550, -0.122]]],
		# the plate
		["steel", [[1.536, 0.088, 0.088, 1.558, 1.553, -0.118], [1.512, 0.130, 0.120, 1.557, 1.536, -0.160], [1.474, 0.159, 0.146, 1.552, 1.506, -0.184],
				[1.432, 0.174, 0.168, 1.543, 1.468, -0.197]]],
		# its thick rim
		["steel", [[1.438, 0.172, 0.165, 1.545, 1.474, -0.195], [1.438, 0.180, 0.171, 1.550, 1.474, -0.203], [1.424, 0.182, 0.176, 1.543, 1.460, -0.205], [1.422, 0.172, 0.171, 1.536, 1.458, -0.195]]],
	]
	for l in lofts:
		var rings := []
		for r in l[1]:
			var ring := []
			for i in n:
				ring.append(_collar_point(r, PI + TAU * i / n))
			rings.append(ring)
		m.loft(l[0], rings, _collar_weights, {"inside": Vector3(0, 1.46, -0.01)} if rings.size() == 4 else {})
	for i in 14:
		var a := TAU * (i + 0.5) / 14
		var p := _collar_point([1.452, 0.171, 0.157, 1.551, 1.486, -0.194], a)
		m.box("brass", p, Vector3(0.011, 0.011, 0.011), _collar_weights(p), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.5))


# ------------------------------------------------------------------ the surcoat

static func _coat(m) -> void:
	var rings := []
	for r in [[1.040, COAT - 0.004], [1.062, COAT + 0.002], [1.092, COAT + 0.020], [1.150, COAT + 0.024], [1.240, COAT + 0.016], [1.330, COAT + 0.006],
			[1.410, COAT], [1.470, COAT], [1.520, COAT], [1.552, COAT - 0.006]]:
		rings.append(Shape.torso_ring(r[0], r[1], 18))
	m.loft("surcoat", rings, Shape.torso_weights)
	# its hem under the belt, seen once leg armor has taken the long skirts off
	var tail := []
	for r in [SKIRT[0], SKIRT[1], [0.925, 0.206, 0.150, -0.164]]:
		tail.append(_arc(r, PI, PI + TAU * 19.0 / 20.0, 20, -0.022))
	m.group = "tail"
	m.loft("surcoat", tail, skirt_weights)


## Over the shoulders, cut off at the top of the arm with a grey edge.
static func _shoulders(m) -> void:
	for s in [1.0, -1.0]:
		var caps := []
		for r in [[0.105, 1.424, -0.036, 0.090, 0.096], [0.150, 1.431, -0.048, 0.096, 0.100], [0.206, 1.437, -0.060, 0.102, 0.103]]:
			caps.append(Shape.arm_ring(s, r[0], r[1], r[2], r[3], r[4], 12))
		m.loft("surcoat", caps, Shape.arm_weights)
		var edge := []
		for r in [[0.197, 0.101, 0.102], [0.199, 0.107, 0.108], [0.222, 0.108, 0.109], [0.224, 0.098, 0.099]]:
			edge.append(Shape.arm_ring(s, r[0], 1.437, -0.060, r[1], r[2], 12))
		m.loft("surcoat_trim", edge, Shape.arm_weights)


## Part of an oval round the hips, from angle a0 to a1 (0 = front, PI/2 = his left), `out` further out.
static func _arc(r: Array, a0: float, a1: float, n: int, out := 0.0) -> Array:
	var front: float = r[2] + out
	var back: float = r[3] - out
	var pts := []
	for i in n:
		var a := lerpf(a0, a1, float(i) / (n - 1))
		var sn := sin(a)
		var cs := cos(a)
		pts.append(Vector3(signf(sn) * pow(absf(sn), 0.8) * (r[1] + out), r[0], (front + back) * 0.5 + signf(cs) * pow(absf(cs), 0.8) * (front - back) * 0.5))
	return pts


## Below the belt: the surcoat hangs as a front and a back panel, open at the sides so the legs can
## stride, over the mail shirt's skirt and, under that, the hem of a grey quilted tunic.
static func _skirts(m) -> void:
	for side in [0.0, PI]:
		# how far round each panel reaches: they meet at the belt and part toward the hem
		var reach := [1.60, 1.46, 1.36, 1.28, 1.22, 1.18]
		var rings := []
		var left := []
		var right := []
		for k in SKIRT.size():
			var ring := _arc(SKIRT[k], side - reach[k], side + reach[k], 13)
			# soft hanging folds, deeper toward the hem
			for i in ring.size():
				var d := 0.016 * float(k) / SKIRT.size() * sin(i * 2.1 + side)
				ring[i] += Vector3(ring[i].x, 0.0, ring[i].z).normalized() * d
				if k == SKIRT.size() - 1:
					ring[i].y += 0.010 * sin(i * 1.7 + side * 2.0)
			rings.append(ring)
			var up := Vector3(0, 0.0, 0)
			left.append(_edge(ring[0], ring[1], up))
			right.append(_edge(ring[12], ring[11], up))
		var inside := Vector3(0, 0.7, -0.01)
		m.loft("surcoat", rings, skirt_weights, {"closed": false, "inside": inside})
		m.loft("surcoat_trim", left, skirt_weights, {"closed": false, "inside": inside})
		m.loft("surcoat_trim", right, skirt_weights, {"closed": false, "inside": inside})
	# the mail, to the knee, and the tunic under it: only at the open sides, tucked behind the panels'
	# edges (nothing else of them is ever seen, and it keeps them from pushing through the cloth)
	for side in [PI * 0.5, -PI * 0.5]:
		var mail := []
		for r in [[1.030, 0.160, 0.122, -0.130], [0.960, 0.184, 0.132, -0.145], [0.860, 0.203, 0.144, -0.158], [0.720, 0.212, 0.152, -0.168], [0.590, 0.218, 0.158, -0.176]]:
			var ring := _arc(r, side - 0.85, side + 0.85, 9)
			if r[0] < 0.6:
				for i in ring.size():
					ring[i].y += 0.008 * (1.0 if i % 2 == 0 else -1.0)
			mail.append(ring)
		var open := {"closed": false, "inside": Vector3(0, 0.75, -0.01)}
		m.loft("hauberk", mail, skirt_weights, open)
		var under := []
		for r in [[0.680, 0.200, 0.140, -0.156], [0.570, 0.206, 0.146, -0.164], [0.480, 0.212, 0.152, -0.170]]:
			under.append(_arc(r, side - 0.85, side + 0.85, 9))
		m.loft("surcoat_trim", under, skirt_weights, open)


## Two points of a trim strip along a panel's edge: the edge itself and 22 mm in, just proud of the cloth.
static func _edge(p: Vector3, inner: Vector3, _up: Vector3) -> Array:
	var out := Vector3(p.x, 0.0, p.z).normalized() * 0.004
	return [p + out, p + (inner - p).normalized() * 0.022 + out]


## Every layer below the belt bends by position, so none pokes through another: the pelvis at the top,
## the thighs, then the shins toward the hem (more at the back, so a heel kicked up lifts the cloth).
static func skirt_weights(p: Vector3) -> Dictionary:
	var legs := clampf((1.03 - p.y) / 0.20, 0.0, 1.0) * 0.96
	var back := smoothstep(0.06, -0.10, p.z)
	var calf := clampf((0.61 - p.y) / lerpf(0.30, 0.17, back), 0.0, 1.0) * lerpf(0.72, 0.97, back)
	var left := clampf(0.5 + p.x / 0.11, 0.0, 1.0)
	var out := {"pelvis": 1.0 - legs}
	for pair in [["thigh_l", (1.0 - calf) * left], ["thigh_r", (1.0 - calf) * (1.0 - left)], ["calf_l", calf * left], ["calf_r", calf * (1.0 - left)]]:
		if legs * pair[1] > 0.001:
			out[pair[0]] = legs * pair[1]
	return out


## A thick rope wound twice round the waist and knotted in front, two ends hanging to the knee, frayed.
static func _rope(m) -> void:
	for y in [1.034, 1.056]:
		var rings := []
		for k in [[-0.011, 0.001], [-0.007, 0.010], [0.007, 0.010], [0.011, 0.001], [0.0, -0.006]]:
			rings.append(Shape.torso_ring(y + k[0], COAT + 0.008 + k[1], 18))
		m.loft("rope", rings, Shape.torso_weights)
	var knot := Shape.torso_face(0.036, 1.044, 1.0, COAT + 0.026)
	m.box("rope", knot, Vector3(0.050, 0.044, 0.034), Shape.torso_weights(knot), Basis(Vector3.BACK, 0.35))


static func _rope_ends(m) -> void:
	var knot := Shape.torso_face(0.036, 1.044, 1.0, COAT + 0.026)
	for e in [[0.024, 0.640], [0.066, 0.560]]:
		var top := knot + Vector3((e[0] - 0.045) * 0.4, -0.014, 0.004)
		var mid := Vector3(e[0], 0.840, 0.184)
		var end := Vector3(e[0] + 0.004, e[1], 0.204)
		m.bar("rope", top, mid, 0.019, 0.016, Vector3.BACK, skirt_weights)
		m.bar("rope", mid, end, 0.018, 0.015, Vector3.BACK, skirt_weights)
		m.box("rope", end, Vector3(0.028, 0.022, 0.024), skirt_weights(end))
		var tail := []
		for r in [[0.0, 0.011], [-0.035, 0.016], [-0.070, 0.020]]:
			tail.append(Mesh_.ring(end + Vector3(0, r[0], 0), Vector3.RIGHT, Vector3.BACK, r[1], r[1] * 0.8, 6))
		m.loft("rope", tail, skirt_weights, {"cap_end": true})
