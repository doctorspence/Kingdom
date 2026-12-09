extends RefCounted
## MOCK-UPS ONLY (nothing in the game uses this yet): three versions of the player's permanent body,
## bare chest and shoulders over the same skeleton, head, hands, arms, trousers and boots as
## hero_parts.gd. The real hero has no skin under its shirt; this adds the torso and shoulders that
## the shirt used to hide. Pictures: tests/visual_body_options.gd -> docs/hero/body_options_*.png

const Shape := preload("res://assets/characters/bandit/bandit_shape.gd")
const Body := preload("res://assets/characters/bandit/bandit_body.gd")
const Hair := preload("res://assets/characters/bandit/bandit_hair.gd")
const Clothes := preload("res://assets/characters/bandit/bandit_clothes.gd")
const HeroHair := preload("res://assets/characters/hero/hero_hair.gd")
const Parts := preload("res://assets/characters/hero/hero_parts.gd")

## name -> numbers. All in meters (how far a shape stands out from the plain torso).
const OPTIONS := {
	"A_lean": {
		"title": "A  Lean wanderer",
		"width": 0.96, "pec": 0.011, "abs": 0.006, "belly": 0.0, "ribs": 0.005, "lats": 0.0,
		"traps": 0.003, "shoulder": 0.96, "arm": 0.96, "waist": "string",
	},
	"B_hardened": {
		"title": "B  Hardened labourer",
		"width": 1.03, "pec": 0.024, "abs": 0.012, "belly": 0.0, "ribs": 0.0, "lats": 0.018,
		"traps": 0.008, "shoulder": 1.06, "arm": 1.10, "waist": "rope",
	},
	"C_brawny": {
		"title": "C  Brawny and heavy",
		"width": 1.08, "pec": 0.018, "abs": 0.003, "belly": 0.040, "ribs": 0.0, "lats": 0.020,
		"traps": 0.012, "shoulder": 1.12, "arm": 1.20, "waist": "band",
	},
}


static func build(m, o: Dictionary) -> void:
	m.density = 1.0
	m.group = "body"
	Body._neck(m)
	for s in [1.0, -1.0]:
		_full_arm(m, s, o)
	_torso(m, o)
	_neck_detail(m, o)
	for s in [1.0, -1.0]:
		Body._hand(m, s)
	Body._head(m)
	Body._face(m, false)
	m.density = 1.2
	HeroHair.build(m)
	Hair._beard(m)
	m.density = 1.0
	# the permanent trousers: hips, legs, a waistband
	Clothes._trousers(m)
	for s in [1.0, -1.0]:
		Clothes._leg(m, s)
		Clothes._boot(m, s, "laced")
	_waist(m, o)


## A bump of height `amp` at (cx, cy), with half-sizes (rx, ry), 0 outside.
static func _bump(x: float, y: float, cx: float, cy: float, rx: float, ry: float, amp: float) -> float:
	var u := (x - cx) / rx
	var v := (y - cy) / ry
	return amp * exp(-(u * u + v * v) * 1.6)


## The chest, belly and back as one skin loft, a little inside where the shirt lay (so a shirt over
## it will not show skin through).
static func _torso(m, o: Dictionary) -> void:
	var rings := []
	var n := 32
	var ys := [0.94, 0.98, 1.02, 1.06, 1.10, 1.14, 1.18, 1.22, 1.26, 1.30, 1.34, 1.38, 1.42, 1.46, 1.50, 1.535, 1.556]
	for y in ys:
		var ring := []
		for i in n:
			var a := PI + TAU * i / n
			var p: Vector3 = Shape.torso_point(y, a, -0.004)
			var front := cos(a)               # +1 straight ahead, -1 behind
			var side := absf(sin(a))
			p.x *= lerpf(1.0, float(o.width), smoothstep(1.10, 1.30, y) * smoothstep(1.56, 1.40, y))
			var ax := absf(p.x)
			var f := maxf(front, 0.0)
			var dz := 0.0
			if front > 0.15:
				# pectorals (two lobes, a groove under them and between them)
				dz += _bump(ax, y, 0.085, 1.385, 0.075, 0.052, float(o.pec))
				dz -= _bump(ax, y, 0.085, 1.318, 0.090, 0.012, float(o.pec) * 0.55)
				dz -= _bump(ax, y, 0.0, 1.385, 0.010, 0.060, float(o.pec) * 0.5)
				# breastbone / collarbone line
				dz += _bump(ax, y, 0.085, 1.490, 0.090, 0.016, 0.004 + float(o.pec) * 0.4)
				# abs: three rows of two blocks and the groove between
				for ay in [1.250, 1.180, 1.110]:
					dz += _bump(ax, y, 0.037, ay, 0.030, 0.026, float(o.abs))
				dz -= _bump(ax, y, 0.0, 1.18, 0.008, 0.10, float(o.abs) * 0.6)
				# soft belly
				dz += _bump(ax, y, 0.0, 1.07, 0.150, 0.080, float(o.belly))
				# ribs on the sides of the chest
				if float(o.ribs) > 0.0:
					dz += float(o.ribs) * sin(y * 150.0) * smoothstep(0.08, 0.15, ax) * smoothstep(1.46, 1.40, y) * smoothstep(1.18, 1.24, y)
				dz *= f
			elif front < -0.15:
				# shoulder blades and the spine groove; lats widen the back
				dz -= _bump(ax, y, 0.095, 1.38, 0.070, 0.055, 0.012 + float(o.lats) * 0.5)
				dz += _bump(ax, y, 0.0, 1.30, 0.010, 0.12, 0.006)
				dz *= -front
				p.x += signf(p.x) * float(o.lats) * smoothstep(1.16, 1.30, y) * smoothstep(1.46, 1.38, y) * side
			p.z += dz
			ring.append(p)
		rings.append(ring)
	m.loft("skin", rings, Shape.torso_weights, {"cap_start": true})


## One smooth arm from the side of the neck to the wrist: the trapezius slopes down from the neck,
## over the shoulder cap (deltoid), into the upper arm, then the usual forearm and wrist rows. Built
## as one loft so there is no ledge where shoulder and arm meet.
static func _full_arm(m, s: float, o: Dictionary) -> void:
	var t: float = o.traps
	var sh: float = o.shoulder
	var k: float = o.arm
	# [|x|, y, z, radius up/down, radius front/back]
	var rows := [
		[0.000, 1.500, 0.000, 0.052, 0.080], [0.040, 1.503, 0.000, 0.058, 0.085], [0.085, 1.505 + t * 0.4, -0.004, 0.060 + t * 0.5, 0.090],
		[0.140, 1.497 + t * 0.4, -0.012, 0.056 + t * 0.4, 0.094], [0.195, 1.478, -0.030, 0.062 * sh, 0.094],
		[0.245, 1.458, -0.050, 0.076 * sh, 0.094 * sh], [0.285, 1.446, -0.064, 0.072 * sh, 0.084 * sh],
		[0.330, 1.441, -0.069, 0.063 * k, 0.066 * k], [0.375, 1.441, -0.069, 0.062 * k, 0.062 * k],
		[0.440, 1.441, -0.070, 0.051, 0.051], [0.466, 1.441, -0.070, 0.049, 0.049],
		[0.495, 1.441, -0.070, 0.054, 0.053], [0.560, 1.441, -0.068, 0.063, 0.064],
		[0.640, 1.441, -0.067, 0.050, 0.057], [0.710, 1.442, -0.067, 0.033, 0.044], [0.742, 1.443, -0.067, 0.029, 0.040],
	]
	var rings := []
	for r in rows:
		rings.append(Shape.arm_ring(s, r[0], r[1], r[2], r[3], r[4], 10, 2.6))
	m.loft("skin", rings, Shape.arm_weights)


## Collarbones, the neck's side tendons and the notch at the throat: the small shapes that make a neck
## and shoulder read as real.
static func _neck_detail(m, o: Dictionary) -> void:
	var w := Shape.torso_weights
	var c: float = 0.5 + float(o.pec) * 12.0     # stronger muscle, stronger lines
	for s in [1.0, -1.0]:
		# neck tendon (sternocleidomastoid): behind the ear down to the notch
		var top := Vector3(0.050 * s, 1.600, -0.018)
		var mid := Vector3(0.038 * s, 1.540, 0.020)
		var low := Vector3(0.022 * s, 1.490, 0.048)
		m.bar("skin", top, mid, 0.012 * c, 0.012, Vector3.BACK, {"neck_01": 0.5, "spine_03": 0.5})
		m.bar("skin", mid, low, 0.012 * c, 0.012, Vector3.BACK, {"neck_01": 0.2, "spine_03": 0.8})



## Waistband of the permanent trousers (style per option).
static func _waist(m, o: Dictionary) -> void:
	var w := Shape.torso_weights
	var rings := []
	for r in [[0.930, 0.004], [0.975, 0.010], [1.030, 0.010], [1.062, 0.005]]:
		rings.append(Shape.torso_ring(r[0], r[1], 24))
	m.loft("trousers", rings, w, {"cap_start": false})
	match String(o.waist):
		"string":
			# a drawstring knotted at the front
			var knot := Shape.torso_face(0.0, 1.030, 1.0, 0.016)
			for sgn in [1.0, -1.0]:
				m.bar("lace", knot, knot + Vector3(0.028 * sgn, -0.060, 0.004), 0.010, 0.006, Vector3.BACK, w)
				m.bar("lace", knot, knot + Vector3(0.050 * sgn, 0.004, -0.004), 0.010, 0.006, Vector3.BACK, w)
		"rope":
			# a thick rope tied at the hip over the waistband, ends hanging
			var r2 := []
			for y in [1.000, 1.030]:
				r2.append(Shape.torso_ring(y, 0.020, 24))
			m.loft("rope", r2, w, {})
			var hip := Shape.torso_face(0.080, 1.015, 1.0, 0.026)
			m.bar("rope", hip, hip + Vector3(0.020, -0.180, 0.010), 0.020, 0.016, Vector3.BACK, w)
			m.bar("rope", hip + Vector3(0.020, 0.0, 0.0), hip + Vector3(0.060, -0.140, 0.006), 0.020, 0.016, Vector3.BACK, w)
		"band":
			# a wide folded waistband
			var r3 := []
			for y in [0.960, 1.060]:
				r3.append(Shape.torso_ring(y, 0.016, 24))
			m.loft("trousers", r3, w, {})
