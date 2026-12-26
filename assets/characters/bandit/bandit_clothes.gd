extends RefCounted
## Cloth and footwear: the dirty tunic with its ragged, split skirt, short ragged grey-olive
## sleeves, baggy trousers, cuffed leather boots, and a ragged brown cowl with its hood down.

const Shape := preload("res://assets/characters/bandit/bandit_shape.gd")
const Mesh_ := preload("res://assets/characters/bandit/bandit_mesh.gd")
const Body := preload("res://assets/characters/bandit/bandit_body.gd")

## Boot foot cross-sections from heel to toe: [z, half width, height].
const FOOT := [
	[-0.118, 0.040, 0.078], [-0.092, 0.058, 0.118], [-0.040, 0.062, 0.146], [0.010, 0.062, 0.120],
	[0.062, 0.068, 0.090], [0.122, 0.066, 0.074], [0.178, 0.044, 0.052],
]
const FOOT_X := 0.094


static func build(m, o: Dictionary) -> void:
	m.group = "Clothing"
	m.density = 1.0
	_tunic(m, o.get("tunic_style", "tunic"))
	_skirt(m, o.get("skirt_style", "tunic_skirt"))
	_trousers(m)
	for s in [1.0, -1.0]:
		if s in o.get("sleeves", [1.0, -1.0]):
			_sleeve(m, s)
		_leg(m, s)
		_boot(m, s, o.get("boots", "cuffed"))
	# with the hood up, the hood's own cape (_hood) takes the cowl's place
	match "hood" if o.hood else o.cowl:
		"hood":
			pass
		"full":
			_cowl(m, false, true)
		"ragged":
			_cowl(m, true, true)
		_:
			_collar(m)
	if o.hood:
		_hood(m)
	if o.mask:
		_mask(m)
	if o.cloak:
		_cloak(m)
	if o.get("fur", false):
		_fur(m)
	if o.get("noose", false):
		_noose(m)
	if o.get("broad", false):
		broaden(m)
	if o.get("muscle", false):
		_shoulder_girdle(m)
	if o.get("sack_hood", false):
		_sack_hood(m)
	if o.get("torn_sleeves", false):
		_torn_sleeve(m, 1.0)
		_torn_sleeve(m, -1.0)
	if o.get("long_cloak", false):
		_long_cloak(m)
	if o.get("rags", false):
		_rags(m)
	if o.get("rope_belt", false):
		_rope_belt(m)


static func _tunic(m, style: String) -> void:
	var rings := []
	for y in [0.96, 1.05, 1.15, 1.24, 1.33, 1.41, 1.47, 1.52, 1.552]:
		rings.append(Shape.torso_ring(y, 0.0, 14))
	m.loft(style, rings, Shape.torso_weights)


## The tunic's hem: mid-thigh, jagged, split at the front so the legs can move.
static func _skirt(m, style: String) -> void:
	# [height, half width, front z, back z, front split (radians)]
	var rows := [
		[1.040, 0.160, 0.122, -0.128, 0.015], [0.955, 0.188, 0.134, -0.148, 0.035],
		[0.855, 0.204, 0.140, -0.158, 0.100], [0.755, 0.216, 0.148, -0.162, 0.170],
	]
	var jag := [-0.070, 0.030, -0.040, 0.020, -0.085, 0.012, -0.045, 0.035, -0.065, 0.018, -0.050,
			0.026, -0.078, 0.012, -0.038, 0.030, -0.062, 0.016, -0.072]
	var n := 19
	var rings := []
	for k in rows.size():
		var r: Array = rows[k]
		var cz: float = (r[2] + r[3]) * 0.5
		var hd: float = (r[2] - r[3]) * 0.5
		var ring := []
		for i in n:
			var a := lerpf(r[4], TAU - r[4], float(i) / (n - 1))
			var s := sin(a)
			var c := cos(a)
			var p := Vector3(signf(s) * pow(absf(s), 0.78) * r[1], r[0], cz + signf(c) * pow(absf(c), 0.78) * hd)
			if k == rows.size() - 1:
				p.y += jag[i]
			ring.append(p)
		rings.append(ring)
	m.loft(style, rings, skirt_weights, {"closed": false, "inside": Vector3(0, 0.9, -0.01)})


## The hem follows the pelvis at the top and each thigh more and more toward the bottom.
static func skirt_weights(p: Vector3) -> Dictionary:
	var legs := clampf((1.03 - p.y) / 0.22, 0.0, 1.0) * 0.82
	var left := clampf(0.5 + p.x / 0.11, 0.0, 1.0)
	return {"pelvis": 1.0 - legs, "thigh_l": legs * left, "thigh_r": legs * (1.0 - left)}


## Hips and crotch under the skirt.
static func _trousers(m) -> void:
	var rings := []
	for r in [[0.835, 0.070, 0.060, -0.080], [0.900, 0.150, 0.092, -0.118], [0.975, 0.152, 0.092, -0.114], [1.03, 0.140, 0.092, -0.106]]:
		var cz: float = (r[2] + r[3]) * 0.5
		var hd: float = (r[2] - r[3]) * 0.5
		var ring := []
		for i in 12:
			var a := PI + TAU * i / 12.0
			ring.append(Vector3(sin(a) * r[1], r[0], cz + cos(a) * hd))
		rings.append(ring)
	var w := func(p: Vector3) -> Dictionary:
		if p.y > 0.95:
			return {"pelvis": 1.0}
		return {"pelvis": 0.55, Shape.sided("thigh", p.x if absf(p.x) > 0.001 else 1.0): 0.45}
	m.loft("trousers", rings, w, {"cap_start": true})


static func _leg(m, s: float) -> void:
	var thigh: String = Shape.sided("thigh", s)
	var calf: String = Shape.sided("calf", s)
	# [height, |x|, centre z, half width, half depth]
	var rows := [
		[0.955, 0.086, -0.008, 0.086, 0.100], [0.840, 0.094, -0.006, 0.090, 0.096], [0.690, 0.095, -0.004, 0.078, 0.082],
		[0.590, 0.094, -0.004, 0.066, 0.068], [0.535, 0.094, -0.002, 0.064, 0.074], [0.485, 0.095, -0.014, 0.080, 0.086],
		[0.435, 0.094, -0.018, 0.074, 0.080], [0.395, 0.093, -0.020, 0.056, 0.060],
	]
	var ws := [{"pelvis": 0.5, thigh: 0.5}, {"pelvis": 0.12, thigh: 0.88}, {thigh: 1.0}, {thigh: 0.8, calf: 0.2},
			{thigh: 0.5, calf: 0.5}, {thigh: 0.15, calf: 0.85}, {calf: 1.0}, {calf: 1.0}]
	var rings := []
	for i in rows.size():
		var r: Array = rows[i]
		var ring := Mesh_.ring(Vector3(r[1] * s, r[0], r[2]), Vector3.RIGHT, Vector3.BACK, r[3] * 1.08, r[4] * 1.08, 9, 2.3, -PI * 0.5)
		# creases: the baggy cloth above the boot is uneven
		if i == 5 or i == 6:
			for j in ring.size():
				ring[j].y += 0.012 * sin(j * 2.4 + i)
		rings.append(ring)
	m.loft("trousers", rings, ws)


# ------------------------------------------------------------------ boots

## Boot styles: "cuffed" (a folded leather cuff and an ankle strap), "tall" (riding boots to below
## the knee, a rim and a buckled strap), "laced" (mid-calf, laced up the front over a tongue),
## "wrapped" (cloth wound round the shins over low shoes, cross-tied) and "fur" (a shaggy fur top).
const BOOT_LOOKS := ["cuffed", "tall", "laced", "wrapped", "fur"]

## Leather colours: [boot, cuff and rim, foot, leg wraps]. Kept less saturated than the cloth: the
## painter's classic-MMO pass lifts them (2026-11-29).
const BOOT_COLORS := {
	"tan": [Color(0.285, 0.212, 0.140), Color(0.320, 0.240, 0.160), Color(0.265, 0.196, 0.128), Color(0.420, 0.380, 0.300)],
	"dark": [Color(0.178, 0.126, 0.088), Color(0.205, 0.148, 0.102), Color(0.165, 0.118, 0.082), Color(0.255, 0.215, 0.165)],
	"black": [Color(0.105, 0.092, 0.084), Color(0.128, 0.110, 0.098), Color(0.098, 0.086, 0.080), Color(0.165, 0.150, 0.138)],
	"grey": [Color(0.212, 0.195, 0.172), Color(0.240, 0.222, 0.196), Color(0.198, 0.182, 0.160), Color(0.335, 0.322, 0.298)],
	"red": [Color(0.232, 0.122, 0.088), Color(0.262, 0.142, 0.100), Color(0.215, 0.115, 0.084), Color(0.330, 0.150, 0.105)],
	"pale": [Color(0.345, 0.318, 0.272), Color(0.380, 0.352, 0.302), Color(0.322, 0.298, 0.255), Color(0.540, 0.515, 0.455)],
}

## Who wears what: outfit -> [style, colour]. An outfit may also set "boots" and "boot_color" itself.
## Anyone not listed gets cuffed tan boots.
const BOOTS_OF := {
	"rough": ["cuffed", "tan"], "brute": ["tall", "dark"], "rogue": ["wrapped", "grey"], "marksman": ["laced", "tan"],
	"marauder": ["fur", "dark"], "marauder_b": ["wrapped", "red"], "captain": ["tall", "black"], "rook": ["tall", "red"],
	"hobb": ["wrapped", "grey"], "bleacher": ["wrapped", "pale"], "bellringer": ["laced", "black"],
	"drowned": ["wrapped", "grey"], "drowned_b": ["cuffed", "dark"], "mire_witch": ["wrapped", "dark"],
	"bog_brute": ["tall", "dark"], "bog_lantern": ["laced", "grey"], "wk_recruit": ["laced", "tan"],
	"wk_acolyte": ["laced", "dark"], "wk_executioner": ["tall", "black"], "wk_inquisitor": ["tall", "black"],
	"da_shaman": ["fur", "grey"], "da_blackguard": ["tall", "black"], "da_berserker": ["fur", "tan"],
	"da_blood_cultist": ["wrapped", "red"], "da_plague_brute": ["tall", "dark"], "harl": ["cuffed", "dark"],
}


## The boot style for an outfit (named `who`), and the paint colours it adds.
static func boot_look(who: String, o: Dictionary) -> String:
	return o.get("boots", BOOTS_OF.get(who, ["cuffed", "tan"])[0])


static func boot_colors(who: String, o: Dictionary) -> Dictionary:
	var c: Array = BOOT_COLORS[o.get("boot_color", BOOTS_OF.get(who, ["cuffed", "tan"])[1])]
	return {"boot": c[0], "boot_cuff": c[1], "boot_foot": c[2], "legwrap": c[3]}


## Weights down the shin: the top of a tall boot gives a little to the thigh at the knee.
static func shin_weights(s: float) -> Callable:
	var thigh: String = Shape.sided("thigh", s)
	var calf: String = Shape.sided("calf", s)
	var foot: String = Shape.sided("foot", s)
	return func(p: Vector3) -> Dictionary:
		if p.y > 0.49:
			var t := clampf((p.y - 0.49) / 0.06, 0.0, 1.0) * 0.3
			return {calf: 1.0 - t, thigh: t}
		if p.y > 0.13:
			return {calf: 1.0}
		if p.y > 0.10:
			return {calf: 0.5, foot: 0.5}
		return {foot: 1.0}


## A ring round the shin: [height, centre z, half width, half depth].
static func _shin(s: float, r: Array, n := 8) -> Array:
	return Mesh_.ring(Vector3(FOOT_X * 0.99 * s, r[0], r[1]), Vector3.RIGHT, Vector3.BACK, r[2], r[3], n, 2.4, PI / 8.0)


static func _boot(m, s: float, look := "cuffed") -> void:
	var w := shin_weights(s)
	match look:
		"tall":
			# up to just under the knee, wide enough at the top to swallow the trousers
			var rows := [[0.528, -0.012, 0.100, 0.104], [0.485, -0.015, 0.098, 0.102], [0.432, -0.018, 0.088, 0.092],
					[0.380, -0.020, 0.074, 0.078], [0.300, -0.024, 0.066, 0.071], [0.200, -0.032, 0.056, 0.060],
					[0.115, -0.040, 0.054, 0.062], [0.065, -0.040, 0.056, 0.064]]
			var rings := []
			for r in rows:
				rings.append(_shin(s, r))
			m.loft("boot", rings, w)
			# a stiff rim round the top
			var rim := []
			for r in [[0.506, -0.013, 0.106, 0.110], [0.512, -0.013, 0.108, 0.112], [0.536, -0.012, 0.106, 0.110], [0.540, -0.012, 0.100, 0.104]]:
				rim.append(_shin(s, r))
			m.loft("boot_cuff", rim, w, {"inside": Vector3(FOOT_X * s, 0.52, -0.012)})
			# a strap round the calf, buckled on the outside
			var strap := []
			for r in [[0.440, -0.018, 0.093, 0.097], [0.462, -0.017, 0.097, 0.101]]:
				strap.append(_shin(s, r))
			m.loft("strap", strap, w)
			var b := Vector3((FOOT_X + 0.098) * s, 0.451, -0.016)
			m.box("metal", b, Vector3(0.010, 0.030, 0.026), w)
			_ankle_strap(m, s, w)
		"laced":
			# mid-calf, the trousers bag over the top
			var rows := [[0.425, -0.019, 0.073, 0.077], [0.360, -0.022, 0.068, 0.073], [0.270, -0.026, 0.063, 0.068],
					[0.190, -0.032, 0.056, 0.061], [0.115, -0.040, 0.055, 0.063], [0.065, -0.040, 0.056, 0.064]]
			var rings := []
			for r in rows:
				rings.append(_shin(s, r))
			m.loft("boot", rings, w)
			var rim := []
			for r in [[0.402, -0.020, 0.077, 0.081], [0.432, -0.019, 0.078, 0.082]]:
				rim.append(_shin(s, r))
			m.loft("boot_cuff", rim, w)
			# the tongue and laces up the front of the shin
			var tongue_top := Vector3(FOOT_X * s, 0.440, -0.019 + 0.080)
			var tongue_low := Vector3(FOOT_X * s, 0.150, -0.036 + 0.064)
			m.bar("boot_cuff", tongue_low, tongue_top, 0.034, 0.008, Vector3.BACK, w)
			for i in 6:
				var y := 0.170 + i * 0.044
				var asc := rows.duplicate()
				asc.reverse()
				var k: Array = Shape.lerp_rows(asc, y)
				var z: float = k[0] + k[2] + 0.005   # on the front of the boot
				for d in [1.0, -1.0]:
					var a := Vector3((FOOT_X + 0.020 * d) * s, y, z)
					var c := Vector3((FOOT_X - 0.020 * d) * s, y + 0.030, z + 0.002)
					m.bar("lace", a, c, 0.006, 0.005, Vector3.BACK, w)
		"wrapped":
			# a low shoe
			var shoe := []
			for r in [[0.170, -0.034, 0.058, 0.064], [0.115, -0.040, 0.056, 0.064], [0.065, -0.040, 0.057, 0.065]]:
				shoe.append(_shin(s, r))
			m.loft("boot", shoe, w)
			# cloth wound from the ankle to below the knee, over the trousers
			var rows := [[0.505, -0.016, 0.096, 0.100], [0.455, -0.017, 0.090, 0.094], [0.400, -0.020, 0.074, 0.078],
					[0.320, -0.023, 0.066, 0.070], [0.240, -0.027, 0.060, 0.064], [0.150, -0.036, 0.058, 0.064]]
			var rings := []
			for r in rows:
				rings.append(_shin(s, r, 10))
			m.loft("legwrap", rings, w)
			# raised turns of the cloth, slanting round the leg
			var ordered := rows.duplicate()
			ordered.reverse()
			for i in 7:
				var y := 0.175 + i * 0.048
				var k: Array = Shape.lerp_rows(ordered, y)
				var turn := []
				for dy in [-0.010, 0.010]:
					var ring := _shin(s, [y + dy, k[0], k[1] + 0.005, k[2] + 0.005], 10)
					for j in ring.size():
						ring[j].y += 0.014 * sin(TAU * j / 10.0 + i)
					turn.append(ring)
				m.loft("legwrap", turn, w)
			# a leather thong crossing the wraps
			for d in [1.0, -1.0]:
				var a := Vector3((FOOT_X + 0.045 * d) * s, 0.190, 0.032)
				var b := Vector3((FOOT_X - 0.050 * d) * s, 0.420, 0.064)
				m.bar("strap", a, b, 0.008, 0.006, Vector3.BACK, w)
		"fur":
			_cuffed_shaft(m, s, w)
			# a shaggy fur top instead of the leather cuff
			var n := 10
			var top := _shin(s, [0.470, -0.018, 0.094, 0.098], n)
			var low := _shin(s, [0.370, -0.020, 0.090, 0.094], n)
			var inner := _shin(s, [0.360, -0.022, 0.070, 0.074], n)
			var lip := _shin(s, [0.480, -0.018, 0.084, 0.088], n)
			m.loft("fur", [inner, low, top, lip], w, {"inside": Vector3(FOOT_X * s, 0.42, -0.02)})
			for j in n:
				var a: Vector3 = low[j]
				var b: Vector3 = low[(j + 1) % n]
				var mid := (a + b) * 0.5
				var out := Vector3(mid.x - FOOT_X * s, 0.0, mid.z + 0.020).normalized()
				var tip := mid + out * 0.012 + Vector3.DOWN * (0.040 if j % 2 == 0 else 0.026)
				m.poly("fur", [a, b, tip], w, Vector3(FOOT_X * s, 0.40, -0.02))
			_ankle_strap(m, s, w)
		_:
			_cuffed_shaft(m, s, w)
			# the folded cuff at the top
			var cuff := []
			for r in [[0.352, -0.022, 0.076, 0.080], [0.365, -0.022, 0.089, 0.093], [0.445, -0.018, 0.083, 0.087], [0.440, -0.018, 0.062, 0.066]]:
				cuff.append(_shin(s, r))
			m.loft("boot_cuff", cuff, w, {"inside": Vector3(FOOT_X * s, 0.40, -0.02)})
			_ankle_strap(m, s, w)
	_foot(m, s)


static func _cuffed_shaft(m, s: float, w: Callable) -> void:
	var rows := [[0.405, -0.020, 0.068, 0.070], [0.300, -0.024, 0.065, 0.071], [0.200, -0.032, 0.056, 0.060], [0.115, -0.040, 0.054, 0.062], [0.065, -0.040, 0.056, 0.064]]
	var rings := []
	for r in rows:
		rings.append(_shin(s, r))
	m.loft("boot", rings, w)


static func _ankle_strap(m, s: float, w: Callable) -> void:
	var strap := []
	for r in [[0.150, -0.035, 0.061, 0.070], [0.182, -0.035, 0.060, 0.067]]:
		strap.append(_shin(s, r))
	m.loft("strap", strap, w)


## The foot: a thick sole ledge under a rounded upper, toe turned slightly out.
static func _foot(m, s: float) -> void:
	var foot: String = Shape.sided("foot", s)
	var ball: String = Shape.sided("ball", s)
	var frings := []
	var fws := []
	for r in FOOT:
		var z: float = r[0]
		var hw: float = r[1]
		var h: float = r[2]
		var cx := (FOOT_X + maxf(z, 0.0) * 0.12) * s
		var ring := []
		for q in [[-1.0, 0.0, 0.006], [1.0, 0.0, 0.006], [1.0, 0.024, 0.006], [0.93, 0.030, 0.0], [0.82, h * 0.74, 0.0],
				[0.40, h, 0.0], [-0.40, h, 0.0], [-0.82, h * 0.74, 0.0], [-0.93, 0.030, 0.0], [-1.0, 0.024, 0.006]]:
			var x: float = q[0] * hw + signf(q[0]) * q[2]
			ring.append(Vector3(cx + x, q[1], z))
		frings.append(ring)
		if z < 0.05:
			fws.append({foot: 1.0})
		elif z < 0.10:
			fws.append({foot: 0.55, ball: 0.45})
		else:
			fws.append({ball: 1.0})
	m.loft("boot_foot", frings, fws, {"cap_start": true, "cap_end": true})


static func _sleeve(m, s: float) -> void:
	# [|x|, y, z, radius up/down, radius front/back]
	var rows := [
		[0.125, 1.420, -0.040, 0.076, 0.082], [0.188, 1.436, -0.058, 0.092, 0.092], [0.250, 1.440, -0.065, 0.083, 0.085],
		[0.318, 1.440, -0.068, 0.076, 0.078], [0.372, 1.440, -0.069, 0.078, 0.081],
	]
	var rings := []
	for k in rows.size():
		var r: Array = rows[k]
		var ring := Shape.arm_ring(s, r[0], r[1], r[2], r[3], r[4], 10)
		if k == rows.size() - 1:
			var jag := [0.022, -0.020, 0.012, -0.028, 0.028, -0.010, 0.016, -0.024, 0.006, -0.016]
			for i in ring.size():
				ring[i].x += jag[i] * s
		rings.append(ring)
	m.loft("sleeve", rings, Shape.arm_weights)


## A plain turned collar for those who go without a cowl.
static func _collar(m) -> void:
	var rings := []
	for r in [[1.500, 0.122, 0.082, -0.126], [1.540, 0.092, 0.068, -0.102], [1.566, 0.070, 0.052, -0.084]]:
		rings.append(_cowl_ring(12, r[0], r[1], r[2], r[3], 0.006))
	m.loft("trim", rings, cowl_weights, {"inside": Vector3(0, 1.48, -0.02)})


## The cowl: a thick roll round the neck falling to ragged points on the chest and back.
## `ragged` = shorter in front and torn all round; `folded_hood` = its hood hangs down the back.
static func _cowl(m, ragged: bool, folded_hood: bool) -> void:
	var n := 16
	var neck := _cowl_ring(n, 1.545, 0.066, 0.056, -0.084, 0.012)
	var roll := _cowl_ring(n, 1.578, 0.102, 0.088, -0.122, 0.022)
	var fold := _cowl_ring(n, 1.536, 0.152, 0.128, -0.170, 0.010)
	# the outer edge, point by point from the front round the left side to the back and home
	var left := [
		Vector3(0.000, 1.265, 0.176), Vector3(0.056, 1.372, 0.172), Vector3(0.114, 1.388, 0.164), Vector3(0.162, 1.478, 0.116),
		Vector3(0.208, 1.522, -0.016), Vector3(0.172, 1.470, -0.134), Vector3(0.124, 1.396, -0.188), Vector3(0.066, 1.366, -0.194),
		Vector3(0.000, 1.282, -0.196),
	]
	var edge := []
	for i in n:
		var j := i if i <= 8 else n - i
		var p: Vector3 = left[j]
		if i > 8:
			p.x = -p.x
			p.y += [0.0, 0.024, -0.016, 0.006, -0.008, -0.020, 0.018, -0.014][j]
		if ragged:
			if j == 0:
				p.y = 1.372
			elif j == 8:
				p.y = 1.335
			p.y += 0.022 if i % 2 == 0 else -0.026
			p.x *= 1.07
			if p.z < 0.0:
				p.z -= 0.012
		edge.append(p)
	# a ragged inner crease between the fold and the edge keeps the drape outside the vest
	var drape := []
	for i in n:
		var d: Vector3 = (fold[i] as Vector3).lerp(edge[i], 0.55)
		d += Vector3(d.x * 0.10, 0.012 if i % 2 == 0 else -0.004, signf(d.z) * 0.018)
		drape.append(d)
	m.loft("cowl", [neck, roll, fold, drape, edge], cowl_weights, {"inside": Vector3(0, 1.38, -0.02)})
	if not folded_hood:
		return
	# the hood, folded down the back
	var top_l := Vector3(0.100, 1.560, -0.150)
	var top_r := Vector3(-0.100, 1.560, -0.150)
	var mid := Vector3(0.0, 1.500, -0.236)
	var low := Vector3(0.014, 1.352, -0.208)
	var side_l := Vector3(0.112, 1.462, -0.192)
	var side_r := Vector3(-0.106, 1.448, -0.192)
	var inside := Vector3(0, 1.47, -0.12)
	for tri in [[top_l, mid, top_r], [top_l, side_l, mid], [top_r, mid, side_r], [side_l, low, mid], [side_r, mid, low]]:
		m.poly("hood", tri, cowl_weights, inside)


## Hood styles to choose from (2026-11-30, owner: "make it better and more versions for me to choose").
## sc: hood size; opening: face opening (1 = as drawn, smaller = closer round the face); brim: how far
## the face edge stands forward; tip: where the point ends; tail: length of a liripipe down the back
## (0 = none); hem / cape_w: height and half width of the cape's hem; cape_open: half angle of the
## cape's front opening from the back (PI = closed); folds: depth of the pleats in the cape; clasp: a
## dull iron clasp at the throat instead of laces; dags: depth of the points cut into the cape's hem.
const HOOD_LOOKS := {
	"gugel": {"sc": 1.0, "opening": 1.0, "brim": 0.0, "tip": Vector3(0.0, 1.884, -0.150), "tail": 0.0,
			"hem": 1.29, "cape_w": 0.300, "cape_open": 2.92, "folds": 0.035, "clasp": false, "dags": 0.0},
	"liripipe": {"sc": 1.0, "opening": 1.0, "brim": 0.0, "tip": Vector3(0.0, 1.872, -0.172), "tail": 0.55,
			"hem": 1.32, "cape_w": 0.292, "cape_open": 2.92, "folds": 0.035, "clasp": false, "dags": 0.0},
	"deep": {"sc": 1.22, "opening": 0.72, "brim": 0.050, "tip": Vector3(0.0, 1.915, -0.190), "tail": 0.0,
			"hem": 1.20, "cape_w": 0.330, "cape_open": 3.10, "folds": 0.045, "clasp": true, "dags": 0.0},
	"close": {"sc": 0.84, "opening": 1.05, "brim": -0.010, "tip": Vector3(0.0, 1.846, -0.100), "tail": 0.0,
			"hem": 1.45, "cape_w": 0.250, "cape_open": 2.98, "folds": 0.015, "clasp": false, "dags": 0.0},
	"peaked": {"sc": 1.0, "opening": 0.92, "brim": 0.022, "tip": Vector3(0.0, 2.035, -0.050), "tail": 0.0,
			"hem": 1.40, "cape_w": 0.292, "cape_open": 2.95, "folds": 0.0, "clasp": true, "dags": 0.0},
	"dagged": {"sc": 1.04, "opening": 0.95, "brim": 0.012, "tip": Vector3(0.0, 1.890, -0.160), "tail": 0.0,
			"hem": 1.28, "cape_w": 0.305, "cape_open": 2.92, "folds": 0.030, "clasp": false, "dags": 0.055},
}## The style hooded characters wear until the owner picks one.
const HOOD_LOOK := "gugel"


## A hood and shoulder cape in one piece, like a medieval gugel (2026-11-30, owner: "needs to be way more
## natural ... look at other games' hoods"; the model they picked: sketchfab.com/3d-models/
## old-medieval-hood-00ebcf2b41ec45c2842f1b7b04760484). One surface runs from a point that falls back off
## the crown, round a tall oval face opening with a turned-back edge, closes under the chin (laces or a
## clasp at the throat), and falls in a pleated bell over the shoulders, open in front in two panels.
## Dark inside. The cape part is painted "cowl", the hood "hood_up", so each outfit keeps its colours; it
## replaces the cowl when the hood is up. `look` names a HOOD_LOOKS style. (`_cape` is kept for old callers.)
static func _hood(m, _cape := false, look := HOOD_LOOK) -> void:
	var L: Dictionary = HOOD_LOOKS[look]
	var n := 13
	var sc: float = L.sc
	var hem: float = L.hem
	var cw: float = L.cape_w
	# [height, half width, front depth, back depth, opening half angle from the back (rad), centre z, style]
	var rows := [
		[hem, cw, 0.172, 0.214, L.cape_open, -0.010, "cowl"],
		[lerpf(hem, 1.43, 0.5), lerpf(cw, 0.250, 0.5) + 0.008, 0.166, 0.206, lerpf(L.cape_open, 3.00, 0.5), -0.010, "cowl"],
		[1.430, 0.250, 0.158, 0.198, 3.00, -0.012, "cowl"], [1.490, 0.192, 0.138, 0.178, 3.04, -0.014, "cowl"],
		[1.540, 0.118, 0.112, 0.146, 3.08, -0.016, "hood_up"], [1.585, 0.112, 0.118, 0.158, 2.62, -0.018, "hood_up"],
		[1.640, 0.118, 0.130, 0.170, 2.26, -0.020, "hood_up"], [1.700, 0.121, 0.138, 0.178, 2.18, -0.024, "hood_up"],
		[1.760, 0.117, 0.142, 0.180, 2.30, -0.030, "hood_up"], [1.812, 0.101, 0.134, 0.176, 2.62, -0.038, "hood_up"],
		[1.852, 0.074, 0.104, 0.160, 2.98, -0.050, "hood_up"],
	]
	var rings := []
	for ri in rows.size():
		var r: Array = rows[ri]
		var head := ri >= 5
		var s2: float = sc if head else 1.0
		var amax: float = r[4]
		if head:
			amax = PI - (PI - amax) * float(L.opening)
		# pleats: deeper toward the hem of the cape
		var pleat: float = float(L.folds) * clampf((1.49 - r[0]) / (1.49 - hem), 0.0, 1.0) if ri < 4 else 0.0
		var ring := []
		for k in n:
			var a: float = lerpf(amax, -amax, float(k) / (n - 1))
			var c := cos(a)
			var bulge := 1.0 + (pleat if k % 2 == 0 else -pleat * 0.4)
			var q := Vector3(sin(a) * r[1] * s2 * bulge, r[0], r[5] - c * (r[2] if c < 0.0 else r[3]) * s2 * bulge)
			if ri == 0:
				q.y -= 0.045 * absf(c)   # the hem dips at the front and back, rides up over the arms
				q.y -= float(L.dags) if k % 2 == 1 else 0.0   # dagging: the hem cut into points
			ring.append(q)
		if head:
			# the brim stands forward (or tucks back) round the face
			ring[0].z += float(L.brim)
			ring[n - 1].z += float(L.brim)
		rings.append(ring)
	var w := func(q: Vector3) -> Dictionary:
		if q.y < 1.515:
			return cowl_weights(q)
		if q.y < 1.575:
			return {"spine_03": 0.35, "neck_01": 0.4, "Head": 0.25}
		return {"Head": 1.0}
	var inside := Vector3(0, 1.62, -0.03)
	m.loft("cowl", rings.slice(0, 5), w, {"closed": false, "inside": Vector3(0, 1.40, -0.02)})
	m.loft("hood_up", rings.slice(4), w, {"closed": false, "inside": inside})
	# the point, falling back off the crown (or standing up, for the peaked style)
	var top: Array = rings[rings.size() - 1]
	var tip: Vector3 = L.tip
	var mid := []
	for q: Vector3 in top:
		mid.append(q.lerp(tip, 0.45) + Vector3(0, 0.010, 0))
	m.loft("hood_up", [top, mid], w, {"closed": false, "inside": Vector3(0, 1.82, -0.07)})
	for i in mid.size() - 1:
		m.poly("hood_up", [mid[i], mid[i + 1], tip], w, Vector3(0, 1.82, -0.07))
	m.poly("hood_up", [mid[mid.size() - 1], mid[0], tip], w, Vector3(0, 1.82, -0.07))
	# a liripipe: the point carries on as a long tail of cloth down the back
	if float(L.tail) > 0.0:
		var tail := []
		var steps := 6
		for i in steps + 1:
			var f := float(i) / steps
			# out over the back of the hood and cape, so it hangs outside them
			var c := tip + Vector3(0.0, -float(L.tail) * f, -0.080 * sin(f * PI * 0.5) - 0.010 * f)
			var rad := lerpf(0.030, 0.016, f)
			tail.append(Mesh_.ring(c, Vector3.RIGHT, Vector3.BACK, rad, rad * 0.7, 6))
		var tw := func(q: Vector3) -> Dictionary:
			var down := clampf((tip.y - q.y) / 0.20, 0.0, 1.0)
			return {"Head": 1.0 - down * 0.8, "spine_03": down * 0.8}
		m.loft("hood_up", tail, tw, {"cap_end": true})
	# dark lining round the face, so the face sits in shadow
	var lining := []
	for i in range(5, rings.size()):
		var inner := []
		for q: Vector3 in rings[i]:
			inner.append(q.lerp(Vector3(0.0, q.y, -0.02), 0.08))
		lining.append(inner)
	m.loft("hood_lining", lining, w, {"closed": false, "inside": inside})
	# the turned-back edge round the face: a broad band
	var edge := []
	for i in range(4, rings.size()):
		edge.append(rings[i][0])
	for i in range(rings.size() - 1, 3, -1):
		edge.append(rings[i][n - 1])
	for i in edge.size() - 1:
		m.bar("hood_edge", edge[i], edge[i + 1], 0.024, 0.010, Vector3.BACK, w)
	# the cape's front edges and hem
	for side in [0, n - 1]:
		for i in 4:
			m.bar("hood_edge", rings[i][side], rings[i + 1][side], 0.014, 0.008, Vector3.BACK, w)
	var hem_ring: Array = rings[0]
	for i in n - 1:
		m.bar("hood_edge", hem_ring[i], hem_ring[i + 1], 0.016, 0.008, (hem_ring[i] as Vector3) - Vector3(0, hem_ring[i].y, 0.02), w)
	var l0: Vector3 = rings[3][0]
	var r0: Vector3 = rings[3][n - 1]
	var l1: Vector3 = rings[4][0]
	var r1: Vector3 = rings[4][n - 1]
	if L.clasp:
		# a dull iron clasp joining the two sides at the throat
		var c := (l0 + r0) * 0.5 + Vector3(0, 0, 0.012)
		var cw2 := {"spine_03": 1.0}
		for i in 8:
			var a := TAU * i / 8.0
			var b := TAU * (i + 1) / 8.0
			m.bar("iron", c + Vector3(cos(a), sin(a), 0.0) * 0.020, c + Vector3(cos(b), sin(b), 0.0) * 0.020, 0.010, 0.010, Vector3.BACK, cw2)
		m.box("iron", c + Vector3(0, 0, 0.004), Vector3(0.026, 0.026, 0.006), cw2)
	else:
		# laces crossing at the throat
		m.bar("lace", l0, r1, 0.006, 0.005, Vector3.BACK, w)
		m.bar("lace", r0, l1, 0.006, 0.005, Vector3.BACK, w)
		m.bar("lace", l1, r1, 0.006, 0.005, Vector3.BACK, w)

## A cloth tied over nose and mouth.
static func _mask(m) -> void:
	# [angle (degrees), height, distance out from the head] for the top, middle and bottom edges
	var rows := [
		[[-88.0, 1.690, 0.006], [-55.0, 1.674, 0.012], [-26.0, 1.672, 0.016], [0.0, 1.678, 0.030], [26.0, 1.672, 0.016], [55.0, 1.674, 0.012], [88.0, 1.690, 0.006]],
		[[-88.0, 1.650, 0.008], [-55.0, 1.628, 0.016], [-26.0, 1.622, 0.022], [0.0, 1.630, 0.046], [26.0, 1.622, 0.022], [55.0, 1.628, 0.016], [88.0, 1.650, 0.008]],
		[[-88.0, 1.612, 0.006], [-55.0, 1.580, 0.012], [-26.0, 1.550, 0.018], [0.0, 1.526, 0.022], [26.0, 1.550, 0.018], [55.0, 1.580, 0.012], [88.0, 1.612, 0.006]],
	]
	var rings := []
	for row: Array in rows:
		var ring := []
		for c: Array in row:
			var a := deg_to_rad(c[0])
			var head: Array = Body.head_ring(clampf(c[1], 1.570, 1.75), c[2])
			var rx := absf((head[3] as Vector3).x)
			var rz := (head[6] as Vector3).z - Body.HEAD_Z
			ring.append(Vector3(signf(sin(a)) * pow(absf(sin(a)), 0.8) * rx, c[1], Body.HEAD_Z + pow(maxf(cos(a), 0.0), 0.8) * rz))
		rings.append(ring)
	m.loft("mask", rings, {"Head": 1.0}, {"closed": false, "inside": Vector3(0, 1.62, -0.02)})


## A long torn cloak from the shoulders to the calves.
static func _cloak(m) -> void:
	# [height, half width, back z at the middle, z at the side edges]
	var rows := [
		[1.500, 0.150, -0.172, -0.140], [1.400, 0.212, -0.205, -0.140], [1.230, 0.220, -0.208, -0.135],
		[1.060, 0.232, -0.222, -0.140], [0.860, 0.258, -0.248, -0.152], [0.660, 0.278, -0.268, -0.165], [0.520, 0.290, -0.280, -0.175],
	]
	var jag := [-0.040, -0.120, 0.015, -0.085, -0.010, -0.140, 0.010, -0.070, -0.030, -0.105, 0.000]
	var n := 11
	var rings := []
	for k in rows.size():
		var r: Array = rows[k]
		var ring := []
		for i in n:
			var t := float(i) / (n - 1) * 2.0 - 1.0
			var p := Vector3(t * r[1], r[0], lerpf(r[2], r[3], pow(absf(t), 2.2)))
			# hanging folds
			if k > 0:
				p.z += (0.016 if i % 2 == 0 else -0.008) * minf(k / 3.0, 1.0)
			if k == rows.size() - 1:
				p.y += jag[i]
			ring.append(p)
		rings.append(ring)
	m.loft("cloak", rings, cloak_weights, {"closed": false, "inside": Vector3(0, 1.0, 0.1)})


## The cloak hangs from the shoulders; lower down it swings a little with each leg.
static func cloak_weights(p: Vector3) -> Dictionary:
	if p.y > 1.42:
		var side := smoothstep(0.08, 0.18, absf(p.x))
		return {"spine_03": 1.0 - side * 0.35, Shape.sided("clavicle", p.x): side * 0.35}
	if p.y > 1.20:
		return Shape.blend("spine_02", "spine_03", (p.y - 1.20) / 0.22)
	if p.y > 1.02:
		return Shape.blend("pelvis", "spine_02", (p.y - 1.02) / 0.18)
	var legs := clampf((1.02 - p.y) / 0.45, 0.0, 1.0) * 0.6
	var left := clampf(0.5 + p.x / 0.20, 0.0, 1.0)
	return {"pelvis": 1.0 - legs, "thigh_l": legs * left, "thigh_r": legs * (1.0 - left)}


## A shaggy fur mantle over the shoulders, its outline broken into pointed tufts.
static func _fur(m) -> void:
	var n := 18
	var neck := _cowl_ring(n, 1.556, 0.074, 0.058, -0.092, 0.010)
	var crest := _cowl_ring(n, 1.600, 0.150, 0.118, -0.168, 0.012)
	var shoulder := []
	var edge := []
	for i in n:
		var a := TAU * i / n
		var side := pow(sin(a), 2.0)
		var back := maxf(-cos(a), 0.0)
		# high over the shoulders, dipping to the chest and the back
		var rough := 0.012 if i % 2 == 0 else -0.012
		shoulder.append(Vector3(sin(a) * 0.236, lerpf(1.500, 1.566, side) + rough * 0.5,
				-0.025 + cos(a) * lerpf(0.200, 0.212, back)))
		edge.append(Vector3(sin(a) * 0.292, lerpf(lerpf(1.415, 1.385, back), 1.514, side) + rough * 1.6,
				-0.025 + cos(a) * lerpf(0.222, 0.235, back)))
	var inside := Vector3(0, 1.40, -0.02)
	m.loft("fur", [neck, crest, shoulder, edge], cowl_weights, {"inside": inside})
	# tufts hanging from the edge, and a few standing up along the crest
	for i in n:
		var a: Vector3 = edge[i]
		var b: Vector3 = edge[(i + 1) % n]
		var mid := (a + b) * 0.5
		var out := Vector3(mid.x, 0.0, mid.z + 0.025).normalized()
		var drop := 0.075 if i % 2 == 0 else 0.048
		var tip := mid + out * 0.016 + Vector3.DOWN * drop * (1.0 - smoothstep(0.14, 0.26, absf(mid.x)) * 0.55)
		m.poly("fur", [a, b, tip], cowl_weights, inside)
		var c: Vector3 = crest[i]
		var d: Vector3 = crest[(i + 1) % n]
		var up := (c + d) * 0.5
		up += Vector3(up.x * 0.10, 0.016 if i % 3 == 0 else 0.004, (up.z + 0.025) * 0.10)
		m.poly("fur", [c, d, up], cowl_weights, inside)


## Hobb's rope: two turns round the neck, a fat knot, and the cut end hanging down the chest.
static func _noose(m) -> void:
	var neck := {"neck_01": 0.35, "spine_03": 0.65}
	var n := 12
	for turn in 2:
		var radius := 0.092 - turn * 0.012
		var pts := []
		for i in n:
			var a := TAU * i / n
			pts.append(Vector3(sin(a) * radius, 1.552 + turn * 0.026 - cos(a) * 0.022, -0.016 + cos(a) * radius * 1.08))
		for i in n:
			var p: Vector3 = pts[i]
			var q: Vector3 = pts[(i + 1) % n]
			m.bar("rope", p, q + (q - p) * 0.12, 0.024, 0.024, Vector3.UP, neck)
	# the knot sits off-centre, where the loop meets the collar
	var knot := Shape.torso_face(0.036, 1.476, 1.0, 0.042)
	var rings := []
	for r in [[0.052, 0.014], [0.036, 0.030], [0.004, 0.026], [-0.004, 0.032], [-0.038, 0.029], [-0.050, 0.015]]:
		rings.append(Mesh_.ring(knot + Vector3(0, r[0], 0), Vector3.RIGHT, Vector3.BACK, r[1], r[1] * 0.85, 7))
	m.loft("rope", rings, Shape.torso_weights, {"cap_start": true, "cap_end": true})
	m.bar("rope", Vector3(0.050, 1.556, 0.070), knot + Vector3(0, 0.046, -0.006), 0.024, 0.024, Vector3.BACK, neck)
	var path := [knot + Vector3(0, -0.044, 0)]
	for q in [[0.050, 1.385], [0.058, 1.310], [0.052, 1.245]]:
		path.append(Shape.torso_face(q[0], q[1], 1.0, 0.040))
	for i in path.size() - 1:
		m.bar("rope", path[i], path[i + 1], 0.022, 0.022, Vector3.BACK, Shape.torso_weights)
	# frayed strands at the cut end
	var end: Vector3 = path[path.size() - 1]
	for x in [-0.018, 0.0, 0.017]:
		m.bar("rope", end, end + Vector3(x, -0.044 - absf(x) * 0.6, 0.004), 0.008, 0.008, Vector3.BACK, Shape.torso_weights)


static func _cowl_ring(n: int, y: float, hw: float, front: float, back: float, jitter: float) -> Array:
	var cz := (front + back) * 0.5
	var hd := (front - back) * 0.5
	var out := []
	for i in n:
		var a := TAU * i / n
		var p := Vector3(sin(a) * hw, y, cz + cos(a) * hd)
		# higher at the back, lower and uneven at the front
		p.y += -cos(a) * jitter + (0.006 if i % 3 == 0 else -0.003)
		out.append(p)
	return out


static func cowl_weights(p: Vector3) -> Dictionary:
	var neck := smoothstep(0.12, 0.07, absf(p.x)) * smoothstep(1.52, 1.58, p.y)
	var side := smoothstep(0.11, 0.23, absf(p.x))
	var w := {"spine_03": 1.0}
	if neck > 0.0:
		w = {"spine_03": 1.0 - neck * 0.45, "neck_01": neck * 0.45}
	elif side > 0.0:
		w = {"spine_03": 1.0 - side * 0.8, Shape.sided("clavicle", p.x): side * 0.45, Shape.sided("upperarm", p.x): side * 0.35}
	elif p.y < 1.36:
		w = {"spine_03": 0.7, "spine_02": 0.3}
	return w


## The executioner's hood (after the owner's engraving): a loose sack pulled over the whole head.
## It rises in a broad cone with swelling sides to a small blunt point a little behind the crown,
## falls straight past the face with no tie at the neck, and drapes over the collar in a V on the
## chest. Two ragged eye holes; a seam down the middle.
static func _sack_hood(m) -> void:
	# [height, half width, front z, back z]
	var rows := [
		[1.405, 0.170, 0.204, -0.190], [1.465, 0.150, 0.196, -0.188], [1.530, 0.122, 0.162, -0.160], [1.590, 0.112, 0.146, -0.142],
		[1.650, 0.112, 0.150, -0.142], [1.710, 0.117, 0.150, -0.150], [1.765, 0.113, 0.140, -0.154], [1.815, 0.098, 0.114, -0.148],
		[1.865, 0.068, 0.070, -0.132], [1.905, 0.040, 0.028, -0.112], [1.925, 0.024, 0.000, -0.096], [1.945, 0.031, 0.006, -0.104], [1.966, 0.020, -0.018, -0.092],
	]
	var n := 18
	var rings := []
	for i in rows.size():
		var r: Array = rows[i]
		var cz: float = (r[2] + r[3]) * 0.5
		var ring := []
		for k in n:
			var a := TAU * k / n
			# cloth folds: deep on the drape, faint up the cone
			var fold := 1.0 + (0.055 if k % 2 == 0 else -0.030) * (1.0 if i < 2 else (0.75 if i < 5 else 0.30))
			var p := Vector3(sin(a) * r[1] * fold, r[0], cz + cos(a) * (r[2] - cz) * fold)
			if i == 0:
				# the front falls to a point on the chest, the sides ride up over the shoulders
				p.y += -0.135 * pow(maxf(cos(a), 0.0), 6.0) + 0.035 * absf(sin(a)) + (-0.018 if k % 2 == 1 else 0.006)
			ring.append(p)
		rings.append(ring)
	var w := func(q: Vector3) -> Dictionary:
		if q.y < 1.50:
			return cowl_weights(q)
		if q.y < 1.60:
			return {"spine_03": 0.3, "neck_01": 0.4, "Head": 0.3}
		return {"Head": 1.0}
	m.loft("hood", rings, w, {"inside": Vector3(0, 1.62, -0.02)})
	var head := {"Head": 1.0}
	var tip := Vector3(0.018, 1.980, -0.056)   # the blunt knob at the point, leaning a little
	var top: Array = rings[rings.size() - 1]
	for k in n:
		m.poly("hood", [top[k], top[(k + 1) % n], tip], head, Vector3(0, 1.88, -0.05))
	for s in [1.0, -1.0]:
		var c := Vector3(s * 0.040, 1.692, 0.1545)
		var hole := []
		for k in 10:
			var a := TAU * k / 10
			hole.append(c + Vector3(cos(a) * 0.032, sin(a) * 0.022 + s * cos(a) * 0.008, -absf(cos(a)) * 0.008))
		m.poly("hood_lining", hole, head, c + Vector3.BACK * 0.05)
	for seg in [[Vector3(0.004, 1.905, 0.030), Vector3(0, 1.815, 0.116)], [Vector3(0, 1.815, 0.116), Vector3(0, 1.712, 0.153)],
			[Vector3(0, 1.662, 0.153), Vector3(0, 1.530, 0.162)]]:
		m.bar("hood_edge", seg[0], seg[1], 0.006, 0.004, Vector3.BACK, head if seg[0].y > 1.6 else {"spine_03": 1.0})


## The pale rags hanging out over the belt in the engraving.
static func _rags(m) -> void:
	var n := 20
	var a_ring := []
	var b_ring := []
	for k in n:
		var a := TAU * k / n
		a_ring.append(Vector3(sin(a) * 0.178, 1.035, -0.005 + cos(a) * 0.138))
		var drop := 0.075 + (0.055 if k % 2 == 0 else 0.0) + (0.03 if k % 5 == 0 else 0.0)
		b_ring.append(Vector3(sin(a) * 0.215, 1.035 - drop, -0.005 + cos(a) * 0.175))
	m.loft("wrap", [a_ring, b_ring], {"pelvis": 1.0}, {"inside": Vector3(0, 0.9, 0)})


## A rope wound twice round the waist and tied in a fat knot, its two ends hanging.
static func _rope_belt(m) -> void:
	var w := {"pelvis": 0.6, "spine_02": 0.4}
	var n := 16
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		for y in [1.064, 1.081]:
			m.bar("rope", Vector3(sin(a) * 0.175, y, -0.004 + cos(a) * 0.135), Vector3(sin(b) * 0.175, y, -0.004 + cos(b) * 0.135),
					0.015, 0.015, Vector3.UP, w)
	for x in [0.05, 0.085]:
		m.bar("rope", Vector3(x + 0.006, 1.06, 0.145), Vector3(x + 0.02, 0.74 + x, 0.175), 0.013, 0.013, Vector3.BACK, {"pelvis": 1.0})
	var knot := Vector3(0.062, 1.068, 0.150)
	var lump := []
	for r in [[0.025, 0.010], [0.014, 0.022], [0.0, 0.018], [-0.014, 0.023], [-0.025, 0.010]]:
		lump.append(Mesh_.ring(knot + Vector3(0, r[0], 0), Vector3.RIGHT, Vector3.BACK, r[1] * 1.15, r[1] * 0.8, 7))
	m.loft("rope", lump, {"pelvis": 0.6, "spine_02": 0.4}, {"cap_start": true, "cap_end": true})
	for end in [[0.05, 0.74], [0.11, 0.80]]:
		var low := Vector3(end[0], end[1], 0.185)
		m.bar("rope", low, low + Vector3(0, -0.050, 0), 0.021, 0.019, Vector3.BACK, {"pelvis": 1.0})


## A sleeve ripped off at the shoulder: only the torn armhole is left, its frayed tongues lying
## against the bare shoulder, with loose threads hanging from it.
static func _torn_sleeve(m, s: float) -> void:
	var bone := "upperarm_l" if s > 0.0 else "upperarm_r"
	var n := 14
	var hole := Mesh_.ring(Vector3(s * 0.140, 1.456, -0.062), Vector3.UP, Vector3.BACK, 0.084, 0.084, n)
	var seam := Mesh_.ring(Vector3(s * 0.172, 1.464, -0.063), Vector3.UP, Vector3.BACK, 0.100, 0.097, n)
	var torn := Mesh_.ring(Vector3(s * 0.196, 1.462, -0.064), Vector3.UP, Vector3.BACK, 0.106, 0.102, n)
	# deep ragged tongues and notches, so the rip reads from across the square
	var jag := [0.070, -0.034, 0.030, -0.040, 0.086, -0.012, -0.038, 0.055, -0.030, 0.078, 0.004, -0.040, 0.048, -0.026]
	for i in n:
		torn[i].x += s * jag[i] * 0.8
	var w := {bone: 0.75, ("clavicle_l" if s > 0.0 else "clavicle_r"): 0.25}
	m.loft("sleeve", [hole, seam, torn], w, {"inside": Vector3(s * 0.2, 1.46, -0.06)})
	# loose threads and a hanging flap
	for i in [0, 4, 7, 9, 12]:
		m.bar("sleeve", torn[i], torn[i] + Vector3(s * 0.008, -0.032, 0.004), 0.007, 0.004, Vector3.BACK, w)
	m.poly("sleeve", [torn[11], torn[12], torn[12] + Vector3(s * 0.022, -0.085, 0.020)], w, Vector3(s * 0.2, 1.46, -0.06))


## A heavy black cloak from the shoulders to the knees, wrapped round the back and sides and
## hanging open in front, its hem torn.
static func _long_cloak(m) -> void:
	# [height, half width, back depth, front depth, how far round it comes from the back (rad)]
	var rows := [
		# (narrow and well back at the top, so the bare shoulders stand clear of it)
		[1.515, 0.140, 0.185, 0.110, 1.25], [1.440, 0.180, 0.232, 0.120, 0.95], [1.300, 0.228, 0.228, 0.130, 1.20],
		[1.120, 0.225, 0.220, 0.150, 1.80], [0.920, 0.262, 0.248, 0.175, 2.05], [0.720, 0.292, 0.270, 0.190, 2.15],
		[0.500, 0.318, 0.292, 0.205, 2.20],
	]
	var jag := [-0.055, 0.020, -0.030, 0.012, -0.070, 0.0, -0.022, 0.030, -0.048, 0.010, -0.034, 0.022, -0.060, 0.0, -0.040]
	var n := 15
	var rings := []
	for k in rows.size():
		var r: Array = rows[k]
		var ring := []
		for i in n:
			var a: float = lerpf(float(r[4]), -float(r[4]), float(i) / (n - 1))
			var c := cos(a)
			var fold := 1.0 + (0.050 if i % 2 == 0 else -0.020) * minf(k / 3.0, 1.0)
			var p := Vector3(sin(a) * r[1] * fold, r[0], -0.010 - c * (r[2] if c > 0.0 else r[3]) * fold)
			if k == rows.size() - 1:
				p.y += jag[i]
			ring.append(p)
		rings.append(ring)
	m.loft("cloak", rings, cloak_weights, {"closed": false, "inside": Vector3(0, 1.0, 0.0)})


## A barrel chest and thick trapezius: widens what has been built so far above the waist.
static func broaden(m, width := 0.09, depth := 0.05) -> void:
	for c in m.charts:
		if c.group != "Clothing" or not c.style in ["tunic", "trim"]:
			continue
		var done := {}
		for tri in c.tris:
			for v in tri:
				if done.has(v):
					continue
				var t := smoothstep(1.10, 1.36, v.p.y) * (1.0 - smoothstep(1.50, 1.56, v.p.y))
				v.p = Vector3(v.p.x * (1.0 + width * t), v.p.y, v.p.z * (1.0 + depth * t))
				done[v] = true


## The muscles the arm hangs from: the trapezius sloping from the neck out to the point of each
## shoulder, and the two slabs of the chest stretching the shirt, running into the armpit.
static func _shoulder_girdle(m) -> void:
	for s: float in [1.0, -1.0]:
		var trap := []
		for r in [[0.040, 1.565, -0.070, 0.030, 0.040], [0.085, 1.535, -0.068, 0.040, 0.056], [0.135, 1.515, -0.066, 0.032, 0.052], [0.180, 1.512, -0.062, 0.016, 0.034]]:
			trap.append(Mesh_.ring(Vector3(s * r[0], r[1], r[2]), Vector3.UP, Vector3.BACK, r[3], r[4], 9))
		var w := func(q: Vector3) -> Dictionary:
			var out := clampf((absf(q.x) - 0.05) / 0.12, 0.0, 1.0)
			return {"spine_03": 1.0 - out * 0.7, ("clavicle_l" if s > 0.0 else "clavicle_r"): out * 0.7}
		m.loft("tunic", trap, w, {"cap_start": true, "cap_end": true})
		var pec := []
		for r in [[0.012, 1.375, 0.118, 0.055, 0.022], [0.070, 1.385, 0.122, 0.072, 0.038], [0.135, 1.405, 0.096, 0.062, 0.036], [0.190, 1.435, 0.040, 0.034, 0.028]]:
			pec.append(Mesh_.ring(Vector3(s * r[0], r[1], r[2]), Vector3.UP, Vector3.BACK, r[3], r[4], 9))
		m.loft("tunic", pec, Shape.torso_weights, {"cap_start": true, "cap_end": true})
