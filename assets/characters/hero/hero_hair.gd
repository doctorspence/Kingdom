extends RefCounted
## The player's hair, after the Outcast sheet: thick, collar-length and a little wavy, parted on his
## left and swept back off the forehead, falling over the tops of the ears and down to the collar.
## Built the hand-painted MMO way: a full volume shell (painted darker, it reads as the shadow between
## the locks) under chunky three-dimensional locks that taper to points, each painted with strands
## along its length. Everything follows the head; the ends at the back give a little to the neck.

const Body := preload("res://assets/characters/bandit/bandit_body.gd")

## The head as an egg the hair wraps round: centre, half width, half height, front and back depth.
const C := Vector3(0.0, 1.690, -0.004)
const RX := 0.084
const RY := 0.132
const RZ_FRONT := 0.100
const RZ_BACK := 0.122
## Where the shell starts at the top, and how far it stands off the skull (more on top: volume).
const TOP := 1.842
const PART := 0.34   # the parting, on his left (radians round from the front)


static func build(m) -> void:
	_shell(m)
	_locks(m)


## A point on the hair surface: round the head at angle a (0 = front, +PI/2 = his left), height y,
## `margin` out from the skull. Below the widest line the hair hangs straight, flaring a little.
static func surf(a: float, y: float, margin: float) -> Vector3:
	var rz := RZ_FRONT if cos(a) > 0.0 else RZ_BACK
	if y >= C.y:
		var e := asin(clampf((y - C.y) / (RY + margin), -1.0, 1.0))
		var k := cos(e)
		return Vector3(sin(a) * (RX + margin) * k, y, C.z + cos(a) * (rz + margin) * k)
	var flare := (C.y - y) * 0.16
	return Vector3(sin(a) * (RX + margin + flare), y, C.z + cos(a) * (rz + margin + flare))


## `p` laid on the hair surface: straight out from the middle of the head above the widest line (so a
## lock can run over the crown), level with itself below it.
static func project(p: Vector3, margin: float) -> Vector3:
	var a := atan2(p.x, p.z - C.z)
	if p.y < C.y:
		return surf(a, p.y, margin)
	var rz := RZ_FRONT if p.z > C.z else RZ_BACK
	var q := Vector3(p.x / RX, (p.y - C.y) / RY, (p.z - C.z) / rz).normalized()
	return C + Vector3(q.x * (RX + margin), q.y * (RY + margin), q.z * (rz + margin))


## How far down the hair comes at each angle: the swept-back hairline over the forehead, the temples,
## over the ears, then down to the collar behind.
static func bottom(a: float) -> float:
	var x := absf(wrapf(a, -PI, PI))
	var keys := [[0.0, 1.802], [0.35, 1.790], [0.62, 1.794], [0.92, 1.744], [1.22, 1.692], [1.55, 1.640], [2.0, 1.600], [PI, 1.585]]
	for i in keys.size() - 1:
		if x <= keys[i + 1][0]:
			return lerpf(keys[i][1], keys[i + 1][1], (x - keys[i][0]) / (keys[i + 1][0] - keys[i][0]))
	return keys[keys.size() - 1][1]


static func weights(p: Vector3) -> Dictionary:
	var neck := smoothstep(1.64, 1.57, p.y) * 0.3
	if neck <= 0.0:
		return {"Head": 1.0}
	return {"Head": 1.0 - neck, "neck_01": neck}


## The volume: rings from the crown down, each ring reaching its own bottom edge at every angle.
static func _shell(m) -> void:
	var n := 22
	var rows := 9
	var rings := []
	for k in rows:
		var t := lerpf(0.03, 1.0, float(k) / (rows - 1))
		var ring := []
		for i in n:
			var a := PI + TAU * i / n   # the seam at the back, under the locks
			var y := lerpf(TOP, bottom(a), pow(t, 0.85))
			var margin := 0.012 + 0.014 * (1.0 - t) + 0.008 * maxf(-cos(a), 0.0)
			# the edge breaks into uneven points round the sides and back
			if k == rows - 1 and cos(a) < 0.5:
				y += 0.012 if i % 2 == 0 else -0.010
			ring.append(surf(a, y, margin))
		rings.append(ring)
	m.loft("fur", rings, weights, {"cap_start": true, "inside": C})


## One lock: a tapered, slightly flattened strand through `keys` ([angle, height] on the hair surface),
## `width` wide at the root, `lift` off the shell at its middle (rounder locks stand further out).
static func _lock(m, keys: Array, width: float, lift := 0.010, curl := 0.0, wave := 0.0) -> void:
	var pts := []
	for kp in keys:
		pts.append(surf(kp[0], kp[1], 0.03))
	# smooth it: three points per span (Catmull-Rom), then lay it back on the hair
	var path := []
	for i in pts.size() - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for s in 3:
			var t := s / 3.0
			var t2 := t * t
			var t3 := t2 * t
			path.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	path.append(pts[pts.size() - 1])
	var count := path.size()
	var rings := []
	for i in count:
		var f := float(i) / (count - 1)
		var base_t := 1.0 - f
		var margin: float = 0.015 + 0.012 * clampf(((path[i] as Vector3).y - 1.70) / 0.14, 0.0, 1.0) + lift * sin(f * PI) * 0.8
		# the root comes out of the scalp, then the lock lifts into the volume
		margin *= lerpf(0.3, 1.0, smoothstep(0.0, 0.3, f))
		var p := project(path[i], margin)
		# the tip lifts away from the head a little (a curl)
		if curl != 0.0:
			var out := Vector3(p.x, 0.0, p.z - C.z).normalized()
			p += out * curl * f * f
		rings.append(p)
	var out_rings := []
	for i in count:
		var p: Vector3 = rings[i]
		var ahead: Vector3 = rings[mini(i + 1, count - 1)]
		var behind: Vector3 = rings[maxi(i - 1, 0)]
		var along := (ahead - behind).normalized()
		var nrm := (p - C) if p.y > C.y else Vector3(p.x, 0.0, p.z - C.z)
		nrm = nrm.normalized()
		var side := along.cross(nrm).normalized()
		nrm = side.cross(along).normalized()
		var f := float(i) / (count - 1)
		var w := width * 0.5 * lerpf(1.0, 0.08, pow(f, 1.4)) * (1.0 + 0.25 * sin(f * PI))
		var th := 0.0085 * lerpf(1.0, 0.3, f)
		p += side * wave * sin(f * 7.0) * f
		out_rings.append([p + side * w, p + nrm * th, p - side * w, p - nrm * th * 0.6])
	m.loft("hair", out_rings, weights, {"cap_start": true, "cap_end": true})


static func _locks(m) -> void:
	# swept back from the forehead: right of the parting they go back over the crown, left of it
	# they fall away to his left side
	for a0: float in [-0.62, -0.42, -0.22, -0.02, 0.18]:
		var drift: float = -0.10 - a0 * 0.25
		_lock(m, [[a0, bottom(a0) - 0.004 + 0.010 * sin(a0 * 13.0)], [a0 + drift * 0.3, 1.818], [a0 + drift, 1.838], [PI - (a0 + drift) * 0.6, 1.80],
				[PI - (a0 + drift) * 0.8, 1.73]], 0.038, 0.008)
	for a0: float in [0.40, 0.56]:
		_lock(m, [[a0, bottom(a0) - 0.004], [a0 + 0.25, 1.815], [a0 + 0.75, 1.79], [a0 + 1.25, 1.72], [a0 + 1.55, 1.665]], 0.036, 0.008, 0.010)
	# a crown lock over the parting, so the part reads
	_lock(m, [[PART - 0.02, 1.835], [PART - 0.5, 1.840], [PI - 0.9, 1.815], [PI - 0.6, 1.76]], 0.030, 0.010)
	for s in [1.0, -1.0]:
		# over the temple and down over the top of the ear
		for q in [[0.85, 1.800, 1.672, 0.0], [1.10, 1.810, 1.650, 0.08], [1.35, 1.805, 1.625, 0.12]]:
			var a: float = q[0] * s
			var a_end: float = (q[0] + 0.30 + q[3]) * s
			_lock(m, [[a - 0.12 * s, q[1]], [a, (q[1] + q[2]) * 0.5 + 0.03], [a_end, q[2]]], 0.034, 0.010)
		# behind the ear, down to the collar, ends flicking out
		for q in [[1.75, 1.612], [2.10, 1.592], [2.45, 1.578]]:
			var a2: float = q[0] * s
			_lock(m, [[a2 - 0.25 * s, 1.815], [a2 - 0.08 * s, 1.73], [a2, 1.66], [a2 + 0.05 * s, q[1]]], 0.040, 0.014, 0.018, 0.007)
	# down the back
	for q in [[PI - 0.30, 1.572], [PI, 1.566], [PI + 0.30, 1.574]]:
		_lock(m, [[q[0], 1.835], [q[0], 1.78], [q[0] + 0.04, 1.68], [q[0] - 0.03, q[1]]], 0.046, 0.016, 0.016, 0.008)
	# the crown, from the parting back, so no shadow shows through on top
	for q in [[0.05, PI - 0.55], [-0.15, PI - 0.20], [0.25, PI + 0.15], [-0.35, PI + 0.50], [0.55, PI - 0.95]]:
		_lock(m, [[q[0], 1.832], [lerpf(q[0], q[1], 0.5), 1.842], [q[1], 1.805], [q[1], 1.745]], 0.044, 0.006)
