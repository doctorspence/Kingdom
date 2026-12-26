extends RefCounted
## The witch hunters of the Ashen Chapter, built from code (owner, 2026-12-23: leather-coat hunters,
## "helm or hat, pick one", from two reference pictures; the designs are our own):
##  - "hat":  a tall crushed hat roped round the brow, a pale linen scarf over a dark face cloth, a
##            two-layered leather capelet, a long ragged coat, stakes, vials and irons at the belt.
##  - "helm": a riveted bucket helm, a heavy waxed mantle hanging long on the left, a cloak and coat to
##            the calves, three belts, steel forearms, a bolt case and an iron seal on a chain.
## Both carry the red cross small: they are the White Knights' own. Also their buckler and crossbow.
##  - "keeper": the pyre-keeper: a soot-black hood and mask, bare of badges, a scorched leather apron.
##  - "handler": the men behind the hunters (hounds, bell): a brown hood, a short waxed cape, a leash.
##  - "scholar": the Old Keep's readers: plain grey robes and no badge at all (they hide what they are).
##  - "inquisitor": the Inquisitor: a dark red robe under black, the chapter's seal on a chain.
##  - "mother": the Coven Mother: antlers, a veil, layers of rotting shroud, bones on cords.
##  - "finder": the Witchfinder: black from hat to boots, a steel half-mask, the iron tools of his trade.
## Built on the shared skeleton (white_knight.gd has its measurements) by tools/build_hunters.gd.

const HMesh := preload("res://assets/characters/witch_hunter/hunter_mesh.gd")
const WK := preload("res://assets/characters/white_knight/white_knight.gd")
const Shape := preload("res://assets/characters/bandit/bandit_shape.gd")
const Body := preload("res://assets/characters/bandit/bandit_body.gd")
const DIR := "res://assets/characters/witch_hunter/"

## How far the arms hang in the pose the capelets are drawn in.
const ARM_DOWN := 70.0

## material: [texture, metallic, roughness, bump strength, metres one tile covers]
const MATS := {
	"wh_leather": ["wh_leather", 0.0, 0.72, 0.8, 0.34],
	"wh_cloth": ["wh_cloth", 0.0, 0.96, 0.8, 0.20],
	"wh_steel": ["wh_steel", 0.55, 0.50, 0.7, 0.30],
	"wh_plain": ["", 0.0, 0.62, 0.0, 0.3],
}

const LINEN := Color(0.80, 0.74, 0.62)
const RED := Color(0.52, 0.055, 0.04)
const IRON := Color(0.46, 0.45, 0.45)
const BRASS := Color(0.62, 0.47, 0.24)
const WOOD := Color(0.42, 0.29, 0.18)

static var _mats := {}
static var LE: Material
static var CL: Material
static var ST: Material
static var PL: Material


static func make_mat(n: String) -> StandardMaterial3D:
	var d: Array = MATS[n]
	var m := StandardMaterial3D.new()
	m.resource_name = n
	if d[0] != "":
		m.albedo_texture = load(DIR + "textures/%s.png" % d[0])
		m.normal_enabled = true
		m.normal_texture = load(DIR + "textures/%s_n.png" % d[0])
		m.normal_scale = d[3]
	m.metallic = d[1]
	m.roughness = d[2]
	m.metallic_specular = 0.3
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## A builder ready for one character or item. mats: {name: material}.
static func start(mats: Dictionary, worn := true):
	LE = mats.wh_leather
	CL = mats.wh_cloth
	ST = mats.wh_steel
	PL = mats.wh_plain
	var m := HMesh.new()
	for n: String in MATS:
		m.tile[mats[n]] = MATS[n][4]
	m.skinned = worn
	m.muddy = worn
	if worn:
		for s: float in [1.0, -1.0]:
			var suffix := "_l" if s > 0.0 else "_r"
			var sh := WK.bp(WK.sd("upperarm", s))
			var ra := Basis(Vector3(0, 0, 1), deg_to_rad(-ARM_DOWN * s))
			for b: String in WK.rig().keys():
				if not b.ends_with(suffix):
					continue
				for arm in ["upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb"]:
					if b.begins_with(arm):
						m.pose[WK.bi(b)] = Transform3D(ra, sh - ra * sh)
	return m


static func build(kind: String, mats: Dictionary) -> Node3D:
	var m = start(mats)
	match kind:
		"hat":
			_hat_hunter(m)
		"keeper":
			_pyre_keeper(m)
		"handler":
			_handler(m)
		"scholar":
			_scholar(m)
		"inquisitor":
			_inquisitor(m)
		"mother":
			_coven_mother(m)
		"finder":
			_witchfinder(m)
		"brother":
			_last_brother(m)
		"captive":
			_captive(m)
		"finder_hat":  # his hat alone, for a player to wear (item_witchfinders_hat)
			_black_hat(m, Color(0.115, 0.108, 0.105))
		_:
			_helm_hunter(m)
	return _scene("WH_" + kind, m, true)


static func _scene(name_: String, m, worn: bool) -> Node3D:
	var root := Node3D.new()
	root.name = name_
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = m.finish()
	if worn:
		mi.skin = WK.make_skin()
	root.add_child(mi)
	root.set_meta("triangles", m.triangle_count())
	return root


# ------------------------------------------------------------------ weights

static func _w(d: Dictionary) -> Array:
	var pairs := []
	for b: String in d:
		pairs.append([WK.bi(b), d[b]])
	return HMesh.pack(pairs)


static func _torso_w(p: Vector3) -> Array:
	return _w(Shape.torso_weights(p))


## Cloth over the shoulders: the chest in the middle, the upper arms at the sides.
static func _cape_w(p: Vector3) -> Array:
	var side := smoothstep(0.11, 0.27, absf(p.x)) * 0.86
	var low := smoothstep(1.30, 1.10, p.y)
	return _w({"spine_03": (1.0 - side) * (1.0 - low) * 0.8, "spine_02": (1.0 - side) * low,
			Shape.sided("clavicle", p.x): (1.0 - side) * (1.0 - low) * 0.2, Shape.sided("upperarm", p.x): side})


## The coat's skirt: from the waist onto the thighs.
static func _coat_w(p: Vector3) -> Array:
	if p.y > 1.08:
		return _torso_w(p)
	var legs := smoothstep(1.06, 0.72, p.y) * 0.84
	var left := clampf(0.5 + p.x / 0.16, 0.0, 1.0)
	return _w({"pelvis": 1.0 - legs, "thigh_l": legs * left, "thigh_r": legs * (1.0 - left)})


## A cloak behind: from the shoulders, swinging only a little with the legs.
static func _cloak_w(p: Vector3) -> Array:
	if p.y > 1.36:
		return _cape_w(p) if p.y > 1.42 else _w({"spine_03": 1.0})
	if p.y > 1.0:
		var t := smoothstep(1.0, 1.36, p.y)
		return _w({"spine_03": t, "spine_01": 1.0 - t})
	var legs := smoothstep(1.0, 0.5, p.y) * 0.55
	var left := clampf(0.5 + p.x / 0.3, 0.0, 1.0)
	return _w({"pelvis": 1.0 - legs, "thigh_l": legs * left, "thigh_r": legs * (1.0 - left)})


# ------------------------------------------------------------------ cloth

## A hanging sheet of cloth or leather round the body.
## rows: [height, half width, front, back, fold depth, half the front opening (radians)] top to bottom.
## hem: Callable(angle) -> metres the bottom edge is raised (+) or drops (-).
## opts: seg, folds (how many), phase, edge (colour of the worn bottom edge), trim (colour of a rolled
## edge down both fronts), from / to (angles, instead of all the way round from the opening).
static func _drape(m, mat: Material, c: Color, rows: Array, hem: Callable, opts := {}) -> void:
	var n: int = opts.get("seg", 56)
	var folds: float = opts.get("folds", 11.0)
	var ph: float = opts.get("phase", 0.0)
	var full := rows.duplicate()
	var last: Array = rows[-1].duplicate()
	last[0] -= 0.010
	full.append(last)
	var rings: Array = []
	for k in full.size():
		var r: Array = full[k]
		var t := clampf(float(k) / (rows.size() - 1), 0.0, 1.0)
		var a0: float = opts.get("from", PI * 0.5 + r[5])
		var a1: float = opts.get("to", PI * 2.5 - r[5])
		var ring := PackedVector3Array()
		for i in n + 1:
			var a := lerpf(a0, a1, float(i) / n)
			var q := WK._se(a, r[1], r[2], r[3], 2.25)
			var f: float = r[4] * (0.70 * sin(a * folds + ph + 0.9 * sin(a * 3.0 + ph)) + 0.42 * sin(a * folds * 2.3 + ph * 2.0 + 1.0))
			q += Vector2(cos(a), sin(a)) * f
			ring.append(Vector3(q.x, r[0] + hem.call(a) * t * t, q.y))
		rings.append(ring)
	var cents := PackedVector3Array()
	for ring: PackedVector3Array in rings:
		cents.append(Vector3(0, ring[0].y, 0))
	var k_last := rows.size() - 1
	m.loft(m.tint(mat, c), rings.slice(0, rows.size()), true, false, false, false, cents.slice(0, rows.size()))
	m.loft(m.tint(mat, opts.get("edge", c * 1.35)), rings.slice(k_last), true, false, false, false, cents.slice(k_last))
	if opts.has("stitch"):
		# [row, how many, colour]
		var st: Array = opts.stitch
		var line: PackedVector3Array = rings[st[0]]
		for j: int in st[1]:
			var i := int((j + 0.5) / st[1] * n)
			var along := (line[i + 1] - line[i]).normalized()
			var up: Vector3 = (rings[st[0] - 1][i] - line[i]).normalized()
			var face := along.cross(up).normalized()
			if face.dot(Vector3(line[i].x, 0, line[i].z)) < 0.0:
				face = -face
			var b := Basis(along, face.cross(along), face)
			m.box(m.tint(CL, st[2]), line[i] + face * 0.002, Vector3(0.017, 0.004, 0.004), b * Basis(Vector3.BACK, 0.5))
	if opts.has("trim"):
		for e in [0, n]:
			var pts := []
			var radii := []
			for k in rows.size():
				pts.append(rings[k][e])
				radii.append(opts.get("trim_r", 0.007))
			m.tube(m.tint(mat, opts.trim), pts, radii, 5, true)


## Torn points along a hem.
static func _ragged(depth: float, seed_ := 0.0) -> Callable:
	return func(a: float) -> float:
		return depth * (0.45 * sin(a * 13.0 + seed_) + 0.35 * sin(a * 29.0 + seed_ * 2.0) + 0.45 * sin(a * 5.0 + seed_ * 3.0))


## A loop of rolled cloth or rope: centre height by angle, radii, thickness.
static func _coil(m, mat: Material, c: Color, y: float, rx: float, zf: float, zb: float, r: float, dip := 0.0, tilt := 0.0, n := 26, sides := 7, lump := 0.0) -> void:
	var pts := []
	var radii := []
	for i in n + 1:
		var a := TAU * i / n
		var s := sin(a)
		pts.append(Vector3(cos(a) * rx, y - dip * pow(maxf(0.0, s), 1.5) + tilt * cos(a), s * (zf if s > 0.0 else zb)))
		radii.append(r * (1.0 + lump * (sin(a * 4.0 + y * 90.0) + 0.6 * sin(a * 9.0 + y * 40.0))))
	m.tube(m.tint(mat, c), pts, radii, sides, true)


# ------------------------------------------------------------------ the coat

## The coat's [half width, front, back] at height y.
const SKIRT := [[0.30, 0.292, 0.262, 0.282], [0.45, 0.270, 0.240, 0.256], [0.62, 0.248, 0.216, 0.226], [0.80, 0.228, 0.196, 0.202],
		[0.95, 0.212, 0.180, 0.184], [1.06, 0.192, 0.166, 0.164], [1.13, 0.172, 0.156, 0.142]]


static func _coat(y: float) -> Array:
	if y >= 1.13:
		var d := WK._body(y, 0.034)
		return d
	return WK._key(SKIRT, y)


static func _coat_row(y: float, fold: float, open: float, grow := 0.0) -> Array:
	var d := _coat(y)
	return [y, d[0] + grow, d[1] + grow, d[2] + grow, fold, open]


static func _coat_point(y: float, a: float, grow := 0.0) -> Vector3:
	var d := _coat(y)
	var q := WK._se(a, d[0] + grow, d[1] + grow, d[2] + grow, 2.25)
	return Vector3(q.x, y, q.y)


## The coat's body, closed over the chest, one front lapped over the other and strapped shut.
static func _coat_body(m, c: Color, edge: Color, straps: Array) -> void:
	m.set_skin_fn(_torso_w)
	var rows := []
	for y in [1.52, 1.47, 1.42, 1.36, 1.30, 1.24, 1.18, 1.12, 1.06]:
		rows.append(_coat_row(y, 0.0, 0.0))
	_drape(m, LE, c, rows, func(_a: float) -> float: return 0.0, {"seg": 36, "edge": c})
	var lap := []
	for y in [1.50, 1.40, 1.30, 1.20, 1.12, 1.06]:
		lap.append(_coat_row(y, 0.0, 0.0, 0.009))
	_drape(m, LE, c * 1.08, lap, func(_a: float) -> float: return 0.0, {"seg": 5, "from": PI * 0.5 - 0.42, "to": PI * 0.5 + 0.30, "edge": c, "trim": edge, "trim_r": 0.006})
	for y: float in straps:
		_strap(m, func(_a: float) -> float: return y, 0.013, 0.017, PI * 0.5 - 0.75, PI * 0.5 + 0.62, edge * 0.8)
		_buckle(m, _coat_point(y, PI * 0.5 + 0.36, 0.022), PI * 0.5 + 0.36, 0.040, 0.036, IRON)


## A leather strip lying on the coat from angle a0 to a1.
static func _strap(m, y_fn: Callable, half_h: float, grow: float, a0: float, a1: float, c: Color, n := 10) -> void:
	var rings := []
	var cents := PackedVector3Array()
	for prof in [[-half_h, -0.010], [-half_h, 0.0], [half_h, 0.0], [half_h, -0.010]]:
		var ring := PackedVector3Array()
		for i in n + 1:
			var a := lerpf(a0, a1, float(i) / n)
			ring.append(_coat_point(y_fn.call(a) + prof[0], a, grow + prof[1]))
		rings.append(ring)
		cents.append(Vector3(0, ring[0].y, 0))
	m.loft(m.tint(LE, c), rings, false, false, false, false, cents)


static func _buckle(m, p: Vector3, a: float, w: float, h: float, c: Color) -> void:
	WK._buckle(m, m.tint(ST, c), p, WK._out_basis(a), w, h, 0.008)


static func _belt(m, y_fn: Callable, half_h: float, grow: float, c: Color, buckle_a: float, bw := 0.062) -> void:
	_strap(m, y_fn, half_h, grow, 0.0, TAU, c, 32)
	var p := _coat_point(y_fn.call(buckle_a), buckle_a, grow + 0.007)
	_buckle(m, p, buckle_a, bw, half_h * 2.0 + 0.018, BRASS * 0.8)
	# the tongue, hanging past the buckle
	var b := WK._out_basis(buckle_a)
	m.box(m.tint(LE, c * 0.95), p + b * Vector3(-0.055, -0.060, 0.002), Vector3(half_h * 1.5, 0.13, 0.007), b * Basis(Vector3.BACK, 0.10))


# ------------------------------------------------------------------ arms and legs

static func _arm_bones(m) -> void:
	m.set_skin_fn(func(p: Vector3) -> Array: return _w(Shape.arm_weights(p)))


## A sleeve from the shoulder to the vambrace, bunched in rolls; slim where the capelet covers it.
static func _sleeves(m, mat: Material, c: Color, rolls: float) -> void:
	_arm_bones(m)
	for s: float in [1.0, -1.0]:
		WK._limb_tube(m, m.tint(mat, c), WK.ARM, s, -0.10, 0.62,
				func(t: float) -> float: return lerpf(0.060, 0.070, smoothstep(0.15, 0.55, t)) + rolls * smoothstep(0.1, 0.5, t) * (sin(t * 62.0) + 0.5 * sin(t * 27.0 + s)), 14, 26)


## White Knight parts in the hunters' own leather and steel.
static func _knight_part(part: Callable, m, plate: Material) -> void:
	var keep := WK._mats
	WK._mats = {"wk_leather": LE, "wk_metal": plate, "wk_mail": CL, "wk_cloth": CL}
	part.call(m)
	WK._mats = keep


## Trousers, then tall boots with loose folds at the ankle.
static func _legs(m, trousers: Color, boot: Color) -> void:
	m.set_skin_fn(func(p: Vector3) -> Array:
		var t := smoothstep(0.80, 0.96, p.y)
		var left := clampf(0.5 + p.x / 0.12, 0.0, 1.0)
		return _w({"pelvis": t, "thigh_l": (1.0 - t) * left, "thigh_r": (1.0 - t) * (1.0 - left)}))
	var hips := []
	for y in [0.85, 0.92, 1.0]:
		hips.append(WK._ring_at(y, WK._body(y, 0.012), 18))
	m.loft(m.tint(CL, trousers), hips, true, false, false)
	for s: float in [1.0, -1.0]:
		m.set_skin_fn(func(p: Vector3) -> Array:
			var t := smoothstep(0.80, 0.96, p.y)
			var k := smoothstep(0.57, 0.46, p.y)
			return _w({"pelvis": t, Shape.sided("thigh", s): (1.0 - t) * (1.0 - k), Shape.sided("calf", s): k}))
		WK._limb_tube(m, m.tint(CL, trousers), WK.LEG, s, 0.0, 0.66,
				func(t: float) -> float: return lerpf(0.102, 0.076, t / 0.66) + 0.004 * sin(t * 40.0 + s), 12, 14)
	m.tint(LE, boot)
	m.tint(ST, IRON * 0.8)
	_knight_part(WK.boots, m, ST)
	# slumped folds of the shaft, and straps with buckles up the outside
	for s: float in [1.0, -1.0]:
		m.set_skin_fn(func(_p: Vector3) -> Array: return _w({Shape.sided("calf", s): 1.0}))
		for t in [0.70, 0.78, 0.86]:
			WK._limb_tube(m, m.tint(LE, boot * 1.15), WK.LEG, s, t, t + 0.045,
					func(tt: float) -> float: return lerpf(0.086, 0.069, (tt - 0.55) / 0.435) + 0.010 * sin((tt - t) / 0.045 * PI), 14, 4)
		for t in [0.665, 0.755]:
			var p := WK._limb(WK.LEG, s, t)
			WK._limb_tube(m, m.tint(LE, boot * 0.75), WK.LEG, s, t, t + 0.024, func(_t: float) -> float: return 0.0875, 14, 1)
			m.box(m.tint(ST, IRON), p + Vector3(0.089 * s, -0.010, 0), Vector3(0.008, 0.026, 0.026))


## Strips of cloth wound round the knees.
static func _knee_wraps(m, c: Color) -> void:
	for s: float in [1.0, -1.0]:
		m.set_skin_fn(func(p: Vector3) -> Array:
			var k := smoothstep(0.58, 0.45, p.y)
			return _w({Shape.sided("thigh", s): 1.0 - k, Shape.sided("calf", s): k}))
		for i in 6:
			var t := 0.38 + i * 0.036
			var cen := WK._limb(WK.LEG, s, t)
			var pts := []
			var radii := []
			for k in 13:
				var a := TAU * k / 12.0
				var r := 0.083 - i * 0.0012
				pts.append(cen + Vector3(cos(a) * r, 0.012 * sin(a * 1.0 + i * 1.7), sin(a) * r + 0.004))
				radii.append(0.0165 + 0.003 * sin(a * 3.0 + i))
			m.tube(m.tint(CL, c * (0.88 + 0.12 * (i % 3))), pts, radii, 6, true, false, false, Vector2(0.62, 1.25))


# ------------------------------------------------------------------ things on the belt

static func _belt_bones(m, s: float) -> void:
	m.set_skin_fn(func(_p: Vector3) -> Array: return _w({"pelvis": 0.75, Shape.sided("thigh", s): 0.25}))


## Three stoppered vials in leather loops.
static func _vials(m, a0: float, y: float) -> void:
	var glass := [Color(0.09, 0.125, 0.06), Color(0.19, 0.105, 0.04), Color(0.16, 0.035, 0.03)]
	for i in 3:
		var a := a0 + i * 0.20
		var p := _coat_point(y, a, 0.040)
		var xf := Transform3D(WK._out_basis(a) * Basis(Vector3.BACK, 0.08 * (i - 1)), p)
		m.lathe(m.tint(PL, glass[i]), xf, [[0.004, -0.050], [0.016, -0.046], [0.0175, -0.030], [0.0170, 0.012], [0.008, 0.024], [0.008, 0.034]], 9)
		m.lathe(m.tint(LE, Color(0.55, 0.42, 0.28)), xf, [[0.0095, 0.030], [0.0095, 0.046]], 7, false)
		m.lathe(m.tint(LE, Color(0.22, 0.15, 0.10)), xf, [[0.0205, -0.026], [0.0205, 0.002]], 9, true, false)


## A bundle of sharpened ash stakes through a loop.
static func _stakes(m, a: float, y: float) -> void:
	var b := WK._out_basis(a)
	for i in 4:
		var p := _coat_point(y, a, 0.034 + 0.016 * (i % 2)) + b * Vector3((i - 1.5) * 0.021, 0.012 * (i % 3), 0)
		var lean := b * Basis(Vector3.BACK, 0.22 + 0.05 * (i - 1.5))
		m.lathe(m.tint(LE, WOOD * (1.15 + 0.14 * (i % 3))), Transform3D(lean, p), [[0.002, -0.150], [0.0115, -0.085], [0.0125, 0.075]], 6, false)
	m.box(m.tint(LE, Color(0.20, 0.13, 0.09)), _coat_point(y, a, 0.045), Vector3(0.102, 0.034, 0.052), b * Basis(Vector3.BACK, 0.22))


## Irons for the wrists of the accused: two cuffs and a chain.
static func _irons(m, a: float, y: float) -> void:
	var b := WK._out_basis(a)
	var p := _coat_point(y, a, 0.030)
	for i in 2:
		var c := p + b * Vector3(0.020 * (i * 2 - 1), -0.085 - i * 0.045, 0.012 + 0.010 * i)
		var pts := []
		var radii := []
		for k in 14:
			var t := TAU * k / 13.0
			pts.append(c + b * (Basis(Vector3.UP, 0.5 * (i * 2 - 1)) * Vector3(cos(t) * 0.040, sin(t) * 0.045, 0)))
			radii.append(0.0095)
		m.tube(m.tint(ST, IRON * 0.85), pts, radii, 5, false, false, false, Vector2(0.6, 1.3), b.z)
	_chain(m, [p + b * Vector3(0, 0.01, 0.008), p + b * Vector3(-0.012, -0.045, 0.014)], IRON * 0.9, 0.0065)


## Links from point to point, each turned across the last.
static func _chain(m, pts: Array, c: Color, r: float) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var n := maxi(1, roundi(a.distance_to(b) / (r * 2.6)))
		var up := (b - a).normalized()
		var side := up.cross(Vector3.BACK).normalized()
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			var w := side if k % 2 == 0 else (side * 0.35 + Vector3.BACK * 0.94)
			var loop := []
			var radii := []
			for j in 7:
				var t := TAU * j / 6.0
				loop.append(p + w * cos(t) * r * 0.75 + up * sin(t) * r * 1.6)
				radii.append(r * 0.30)
			m.tube(m.tint(ST, c), loop, radii, 3, false)


static func _pouch(m, a: float, y: float, c: Color, w := 0.105, h := 0.115) -> void:
	var b := WK._out_basis(a)
	var p := _coat_point(y, a, 0.036)
	var rings := []
	for r in [[-0.5, 0.40, 0.017], [-0.40, 0.50, 0.027], [0.30, 0.48, 0.025], [0.5, 0.42, 0.016]]:
		var ring := PackedVector3Array()
		for k in 12:
			var q := WK._se(TAU * k / 12, r[1] * w, r[2], r[2], 3.2)
			ring.append(p + b * Vector3(q.x, r[0] * h, q.y))
		rings.append(ring)
	m.loft(m.tint(LE, c), rings, true, true, true)
	var flap := []
	for r in [[0.53, 0.44, -0.006], [0.52, 0.50, 0.026], [0.10, 0.52, 0.034], [-0.08, 0.36, 0.033]]:
		flap.append(PackedVector3Array([p + b * Vector3(-r[1] * w, r[0] * h, r[2]), p + b * Vector3(0, r[0] * h - 0.004, r[2] + 0.003), p + b * Vector3(r[1] * w, r[0] * h, r[2])]))
	m.loft(m.tint(LE, c * 1.25), flap, false, false, false, false, PackedVector3Array([p, p, p, p]))
	m.box(m.tint(ST, BRASS), p + b * Vector3(0, -0.05 * h, 0.037), Vector3(0.016, 0.018, 0.007), b)


## The order's mark, no bigger than a coin purse: a red cross, flared at the ends. `on` = what it sits on.
static func _cross(m, xf: Transform3D, r: float, on: Color, disc_mat: Material) -> void:
	m.lathe(m.tint(disc_mat, on), xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), [[r, -0.006], [r, 0.003], [r * 0.92, 0.006]], 18, false)
	for i in 4:
		var t := Transform3D(Basis(Vector3.BACK, PI * 0.5 * i), Vector3(0, 0, 0.0085))
		var q := [t * Vector3(-r * 0.10, r * 0.06, 0), t * Vector3(r * 0.10, r * 0.06, 0), t * Vector3(r * 0.27, r * 0.76, 0), t * Vector3(-r * 0.27, r * 0.76, 0)]
		m.quad(m.tint(CL, RED * 1.5), xf * (q[0] as Vector3), xf * (q[1] as Vector3), xf * (q[2] as Vector3), xf * (q[3] as Vector3), xf.origin - xf.basis.z)
	m.box(m.tint(CL, RED * 1.5), xf * Vector3(0, 0, 0.0065), Vector3(r * 0.22, r * 0.22, 0.004), xf.basis)


# ------------------------------------------------------------------ the hunter in the hat

static func _head_bones(m) -> void:
	m.set_skin_fn(func(p: Vector3) -> Array:
		var t := smoothstep(1.52, 1.60, p.y)
		return _w({"spine_03": 1.0 - t, "neck_01": t * (1.0 - t) * 1.2, "Head": t}))


## A point of the bandits' head at its worn size.
static func _head(p: Vector3) -> Vector3:
	return Body.HEAD_PIVOT + (p - Body.HEAD_PIVOT) * 0.94


static func _head_ring(y: float, margin: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p: Vector3 in Body.head_ring(y, margin):
		out.append(_head(p))
	return out


static func _face(m) -> void:
	Body.set_face({})
	m.set_skin_fn(func(_p: Vector3) -> Array: return _w({"Head": 1.0}))
	var skin := Color(0.50, 0.35, 0.26)
	var rings := []
	for y in [1.612, 1.640, 1.668, 1.692, 1.712, 1.748, 1.780]:
		rings.append(_head_ring(y, 0.0))
	m.loft(m.tint(PL, skin), rings, true, false, false)
	for s: float in [1.0, -1.0]:
		# deep sockets, narrowed eyes, heavy brows
		var eye := []
		for q in [[0.014, 1.688], [0.028, 1.6965], [0.048, 1.694], [0.050, 1.690], [0.034, 1.683]]:
			eye.append(_head(Vector3(q[0] * s, q[1], Body.face_z(q[0], q[1]) + 0.0022)))
		for i in range(1, 4):
			m.tri(m.tint(PL, Color(0.09, 0.055, 0.045)), eye[0], eye[i], eye[i + 1], Vector3(0, 1.68, 0))
		var g := _head(Vector3(0.032 * s, 1.690, Body.face_z(0.032, 1.690) + 0.002))
		m.box(m.tint(PL, Color(0.72, 0.68, 0.60)), g, Vector3(0.013, 0.0045, 0.004))
		m.box(m.tint(PL, Color(0.05, 0.04, 0.035)), g + Vector3(0, 0, 0.0008), Vector3(0.0048, 0.0048, 0.0042))
		var i0 := _head(Vector3(0.010 * s, 1.700, Body.face_z(0.010, 1.700) + 0.003))
		var i1 := _head(Vector3(0.058 * s, 1.709, Body.face_z(0.058, 1.709) + 0.002))
		m.tube(m.tint(PL, Color(0.13, 0.09, 0.065)), [i0, i0.lerp(i1, 0.5) + Vector3(0, 0.002, 0.003), i1], [0.0055, 0.006, 0.003], 5, true, true, true)
	# the bridge of the nose, going down into the cloth
	m.tube(m.tint(PL, skin * 1.05), [_head(Vector3(0, 1.704, Body.face_z(0, 1.704) - 0.004)), _head(Vector3(0, 1.665, Body.face_z(0, 1.665) + 0.012))], [0.008, 0.013], 6, true)
	# a dark cloth over nose and mouth
	var cloth := Color(0.17, 0.115, 0.095)
	var mask := []
	for r in [[1.678, 0.008, 0.012], [1.668, 0.011, 0.020], [1.652, 0.013, 0.024], [1.625, 0.014, 0.012], [1.598, 0.014, 0.010], [1.570, 0.013, 0.004]]:
		var ring := _head_ring(r[0], r[1])
		ring[6].z += r[2]
		ring[5].z += r[2] * 0.25
		ring[7].z += r[2] * 0.25
		ring[6].y += 0.006 if r[0] > 1.67 else 0.0
		mask.append(ring)
	m.loft(m.tint(CL, cloth), mask, true, false, false)


## Cloth wound over the head and round the neck, its end thrown back over the shoulder.
static func _scarf(m, linen := LINEN) -> void:
	_head_bones(m)
	_drape(m, CL, linen, [[1.775, 0.086, 0.096, 0.116, 0.0, 0.62], [1.73, 0.093, 0.101, 0.124, 0.002, 0.74], [1.685, 0.096, 0.100, 0.126, 0.003, 0.80],
			[1.64, 0.099, 0.099, 0.124, 0.004, 0.74], [1.60, 0.104, 0.103, 0.122, 0.005, 0.50], [1.565, 0.118, 0.112, 0.126, 0.005, 0.12]],
			func(_a: float) -> float: return 0.0, {"seg": 30, "folds": 9.0, "trim": linen * 0.92, "trim_r": 0.0085})
	# the turns round the neck, each lying a little differently
	_coil(m, CL, linen * 0.96, 1.600, 0.106, 0.112, 0.122, 0.021, 0.018, 0.010, 26, 7, 0.10)
	_coil(m, CL, linen * 1.04, 1.574, 0.126, 0.128, 0.138, 0.025, 0.034, -0.012, 26, 7, 0.10)
	_coil(m, CL, linen * 0.90, 1.566, 0.150, 0.162, 0.160, 0.027, 0.024, 0.006, 30, 7, 0.06)
	m.set_skin_fn(_torso_w)
	# the loose end down the back
	var tail := []
	for k in 8:
		var y := 1.56 - k * 0.055
		var ring := PackedVector3Array()
		for i in 5:
			var x := -0.075 + (i - 2) * (0.034 + 0.003 * k) + 0.012 * sin(k * 1.1)
			ring.append(Vector3(x, y - 0.012 * (i % 2) * float(k) / 4.0, -0.186 - 0.020 * minf(k, 3) - 0.010 * ((i + 1) % 2)))
		tail.append(ring)
	var c := PackedVector3Array()
	for k in 8:
		c.append(Vector3(-0.075, 1.56 - k * 0.055, 0))
	m.loft(m.tint(CL, linen * 0.92), tail, true, false, false, false, c)


const HAT := Color(0.33, 0.255, 0.19)


## A tall leather hat, crushed into rolls by years of rain, tied round with cord.
static func _hat(m) -> void:
	m.set_skin_fn(func(_p: Vector3) -> Array: return _w({"Head": 1.0}))
	var base := Vector3(0, 1.752, -0.006)
	var tip := Basis(Vector3.RIGHT, deg_to_rad(-7.0)) * Basis(Vector3.BACK, deg_to_rad(-2.5))
	var n := 40
	var ring_of := func(y: float, rx: float, rz: float, droop: float, off: Vector3, crush: float) -> PackedVector3Array:
		var ring := PackedVector3Array()
		for i in n:
			var a := TAU * i / n
			# the brim sags front and back, curls at the sides, and waves all round
			var dy := droop * (0.42 * maxf(0.0, -sin(a)) + 0.10 * maxf(0.0, sin(a)) - 0.20 * absf(cos(a)) + 0.22 * sin(a * 3.0 + 0.9) + 0.13 * sin(a * 7.0 + 2.0))
			var rr := 1.0 + 0.05 * (droop / 0.10) * sin(a * 5.0 + 1.0) + crush * sin(a * 2.0 + y * 23.0) + crush * 0.6 * sin(a * 5.0 - y * 31.0)
			var yy := y + crush * 0.16 * sin(a * 2.0 + y * 17.0 + 1.0)
			ring.append(base + tip * (Vector3(cos(a) * rx * rr, yy - dy, sin(a) * rz * rr) + off))
		return ring
	# brim: top, worn edge, underside
	var brim := []
	for r in [[0.008, 0.100, 0.120, 0.0], [0.008, 0.150, 0.170, 0.018], [0.006, 0.195, 0.215, 0.052], [0.002, 0.238, 0.255, 0.100],
			[-0.004, 0.243, 0.260, 0.103], [-0.009, 0.237, 0.254, 0.100], [-0.005, 0.195, 0.215, 0.052], [-0.003, 0.150, 0.170, 0.018], [-0.003, 0.094, 0.112, 0.0]]:
		brim.append(ring_of.call(r[0], r[1], r[2], r[3], Vector3.ZERO, 0.0))
	for k in brim.size() - 1:
		var up := k < 3
		var c := Vector3(0, base.y + (-1.0 if up else 1.0), 0)
		var col := HAT if up else (HAT * 1.7 if k < 5 else HAT * 0.62)
		m.loft(m.tint(LE, col), [brim[k], brim[k + 1]], true, false, false, true, PackedVector3Array([c, c]))
	# crown: rolls stacked on rolls, leaning back, its top caved in
	var crown := []
	var steps := 34
	for k in steps + 1:
		var t := float(k) / steps
		var y := t * 0.300
		var roll := 0.0070 * sin(t * 34.0 + 0.6) + 0.0045 * sin(t * 61.0)
		var r := lerpf(0.101, 0.062, pow(t, 1.15)) + roll * smoothstep(0.10, 0.25, t)
		crown.append(ring_of.call(y, r, r * lerpf(1.18, 1.04, t), 0.0, Vector3(0.030 * t * t, 0, -0.058 * t * t), 0.055 * smoothstep(0.08, 0.35, t)))
	for r in [[0.306, 0.050], [0.296, 0.028], [0.284, 0.006]]:
		crown.append(ring_of.call(r[0], r[1], r[1] * 1.04, 0.0, Vector3(0.030, 0, -0.058), 0.05))
	var axis := PackedVector3Array()
	for k in crown.size():
		axis.append(base + tip * Vector3(0.030 * pow(minf(float(k) / steps, 1.0), 2.0), minf(k * 0.0088, 0.24) - 0.02, -0.058 * pow(minf(float(k) / steps, 1.0), 2.0)))
	m.loft(m.tint(LE, HAT * 1.05), crown, true, false, true, true, axis)
	# two turns of twisted cord, a knot, two frayed ends on the brim
	var cord := Color(0.60, 0.50, 0.33)
	for j in 2:
		for strand in 2:
			var pts := []
			var radii := []
			for i in 61:
				var a := TAU * i / 60.0
				var tw := a * 17.0 + PI * strand
				var r := 0.107 + 0.0042 * cos(tw)
				pts.append(base + tip * Vector3(cos(a) * r, 0.026 + j * 0.019 + 0.006 * sin(a + j * 2.0) + 0.0042 * sin(tw), sin(a) * r * 1.17))
				radii.append(0.0052)
			m.tube(m.tint(CL, cord), pts, radii, 4, true)
	var knot := base + tip * Vector3(0.098, 0.034, 0.062)
	m.sphere(m.tint(CL, cord * 0.95), knot, 0.015, 7, 4)
	for d in [[Vector3(0.050, -0.030, 0.052)], [Vector3(0.066, -0.026, 0.018)]]:
		m.tube(m.tint(CL, cord), [knot, knot + d[0] * 0.5 + Vector3(0, 0.012, 0), knot + d[0]], [0.0055, 0.0052, 0.0075], 5, true, true, true)


static func _hat_hunter(m) -> void:
	var coat := Color(0.255, 0.235, 0.195)
	var brown := Color(0.30, 0.22, 0.155)
	var dark := Color(0.20, 0.145, 0.105)
	_face(m)
	_scarf(m)
	_hat(m)
	_legs(m, Color(0.24, 0.205, 0.17), Color(0.225, 0.150, 0.110))
	_knee_wraps(m, Color(0.40, 0.33, 0.25))
	# a quilted apron shows where the coat hangs open
	m.set_skin_fn(func(p: Vector3) -> Array: return WK._skirt_w(p, 0.0))
	var apron := []
	for r in [[1.10, -0.014], [0.98, -0.018], [0.86, -0.022], [0.74, -0.026], [0.60, -0.030]]:
		apron.append(_coat_row(r[0], 0.004, 0.0, r[1]))
	_drape(m, CL, Color(0.34, 0.17, 0.12), apron, _ragged(0.030, 1.0), {"seg": 14, "from": PI * 0.5 - 0.62, "to": PI * 0.5 + 0.62, "folds": 14.0})
	_coat_body(m, coat, brown * 1.1, [1.232, 1.180])
	m.set_skin_fn(_coat_w)
	_drape(m, LE, coat, [_coat_row(1.12, 0.0, 0.03), _coat_row(1.04, 0.003, 0.07), _coat_row(0.94, 0.007, 0.14), _coat_row(0.84, 0.011, 0.22),
			_coat_row(0.74, 0.015, 0.30), _coat_row(0.64, 0.019, 0.37), _coat_row(0.55, 0.022, 0.43), _coat_row(0.46, 0.025, 0.48)],
			_ragged(0.050, 2.0), {"seg": 76, "folds": 10.0, "trim": brown, "edge": coat * 1.5})
	# belts, and the tools of the work
	m.set_skin_fn(_torso_w)
	_belt(m, func(_a: float) -> float: return 1.125, 0.029, 0.014, brown, PI * 0.5 + 0.02)
	m.set_skin_fn(func(_p: Vector3) -> Array: return _w({"pelvis": 1.0}))
	_belt(m, func(a: float) -> float: return 1.045 - 0.045 * cos(a) - 0.012 * sin(a), 0.019, 0.022, dark * 1.3, PI * 0.5 + 0.42, 0.05)
	_belt_bones(m, 1.0)
	_stakes(m, 0.95, 0.985)
	_pouch(m, 0.30, 0.955, Color(0.33, 0.20, 0.13))
	_belt_bones(m, -1.0)
	_vials(m, PI * 0.5 + 0.72, 1.030)
	_irons(m, PI - 0.02, 1.060)
	# sleeves, long gloves
	_sleeves(m, CL, Color(0.27, 0.265, 0.21), 0.0055)
	m.tint(LE, dark)
	m.tint(ST, IRON * 0.8)
	_vambraces(m, LE, dark * 1.15)
	_knight_part(WK.gauntlets, m, LE)
	# the capelet: a long layer to the elbows under a short, heavy one
	m.hang_fn(_cape_w)
	var points := func(a: float) -> float: return -0.030 * absf(sin(a * 8.0 + 0.4)) - 0.012 * sin(a * 5.0) + 0.050 * pow(maxf(0.0, sin(a)), 3.0)
	_drape(m, LE, brown * 0.72, [[1.49, 0.240, 0.148, 0.160, 0.0, 0.0], [1.445, 0.276, 0.162, 0.176, 0.003, 0.0], [1.39, 0.298, 0.172, 0.188, 0.007, 0.0],
			[1.33, 0.310, 0.180, 0.196, 0.011, 0.0], [1.27, 0.318, 0.186, 0.202, 0.015, 0.0], [1.215, 0.324, 0.190, 0.207, 0.018, 0.0]],
			points, {"seg": 72, "folds": 9.0, "phase": 1.3, "edge": brown * 1.3})
	var short := func(a: float) -> float: return -0.014 * absf(sin(a * 11.0)) + 0.030 * pow(maxf(0.0, sin(a)), 3.0) - 0.006 * sin(a * 3.0)
	_drape(m, LE, brown, [[1.575, 0.118, 0.118, 0.130, 0.0, 0.0], [1.552, 0.165, 0.142, 0.154, 0.001, 0.0], [1.520, 0.220, 0.160, 0.172, 0.003, 0.0], [1.482, 0.268, 0.173, 0.187, 0.005, 0.0],
			[1.440, 0.300, 0.184, 0.200, 0.008, 0.0], [1.395, 0.316, 0.192, 0.209, 0.011, 0.0], [1.350, 0.326, 0.198, 0.216, 0.014, 0.0]],
			short, {"seg": 72, "folds": 8.0, "phase": 0.2, "edge": brown * 1.45, "stitch": [5, 34, Color(0.42, 0.35, 0.25)]})
	# his badge, pinned on the left breast
	var ba := PI * 0.5 - 0.62
	var bq := WK._se(ba, 0.324, 0.202, 0.22, 2.25)
	_cross(m, Transform3D(WK._out_basis(ba) * Basis(Vector3.RIGHT, -0.12), Vector3(bq.x, 1.432, bq.y)), 0.036, Color(0.78, 0.73, 0.62), LE)


## Hard leather or steel forearms with straps, no elbow plate.
static func _vambraces(m, plate: Material, plate_c: Color) -> void:
	for s: float in [1.0, -1.0]:
		m.set_bones([WK.seg(WK.sd("lowerarm", s), WK.sd("hand", s))], 4.0, 1)
		var c: Color = m._tints[LE]
		var rv := func(t: float) -> float: return lerpf(0.079, 0.064, (t - 0.55) / 0.38)
		WK._limb_tube(m, m.tint(plate, plate_c), WK.ARM, s, 0.55, 0.93, rv, 14, 6)
		for t in [0.55, 0.905]:
			WK._limb_tube(m, m.tint(LE, c * 1.7), WK.ARM, s, t, t + 0.022, func(tt: float) -> float: return rv.call(tt) + 0.0045, 14, 1)
		for t in [0.65, 0.73, 0.81]:
			WK._limb_tube(m, m.tint(LE, c * 0.8), WK.ARM, s, t, t + 0.024, func(tt: float) -> float: return rv.call(tt) + 0.004, 14, 1)
			var p := WK._limb(WK.ARM, s, t + 0.012)
			m.box(m.tint(ST, IRON * 0.55), p + Vector3(0, rv.call(t) + 0.005, 0.0), Vector3(0.015, 0.006, 0.020))
		m.tint(LE, c)


# ------------------------------------------------------------------ the hunter in the helm

## The bucket helm: one skin of dark steel under riveted bands, a cross of iron over the face.
static func _helm(m) -> void:
	m.set_skin_fn(func(_p: Vector3) -> Array: return _w({"Head": 1.0}))
	var steel := Color(0.50, 0.49, 0.48)
	var n := 40
	var low := func(a: float) -> float: return 1.655 - 0.062 * pow(maxf(0.0, sin(a)), 1.6) - 0.022 * maxf(0.0, -sin(a))
	var ring_at := func(y: float, out: float) -> PackedVector3Array:
		var ring := PackedVector3Array()
		for i in n:
			ring.append(WK.helm_point(TAU * i / n, y, out))
		return ring
	var rings := []
	for f in [0.0, 0.3, 0.65]:
		var ring := PackedVector3Array()
		for i in n:
			var a := TAU * i / n
			ring.append(WK.helm_point(a, lerpf(low.call(a), 1.70, f)))
		rings.append(ring)
	for y in [1.70, 1.76, 1.82, 1.87, 1.893]:
		rings.append(ring_at.call(y, 0.0))
	m.loft(m.tint(ST, steel), rings, true, false, false)
	var top := [ring_at.call(1.893, 0.0)]
	for lv in [[0.90, 0.010], [0.6, 0.018], [0.25, 0.021]]:
		var ring := PackedVector3Array()
		for p: Vector3 in top[0]:
			ring.append(Vector3(p.x * lv[0], 1.893 + lv[1], p.z * lv[0]))
		top.append(ring)
	m.loft(m.tint(ST, steel * 0.9), top, true, false, true)
	# bands: round the crown, across the eyes, along the lower edge
	var band := func(y0: Callable, h: float, out: float, c: Color) -> void:
		var rr := []
		for pr in [[0.0, 0.0], [0.0, out], [h, out], [h, 0.0]]:
			var ring := PackedVector3Array()
			for i in n:
				var a := TAU * i / n
				ring.append(WK.helm_point(a, y0.call(a) + pr[0], pr[1]))
			rr.append(ring)
		m.loft(m.tint(ST, c), rr, false, false, false)
	band.call(func(_a: float) -> float: return 1.872, 0.026, 0.006, steel * 0.72)
	band.call(low, 0.018, 0.006, steel * 0.72)
	band.call(func(_a: float) -> float: return 1.728, 0.009, 0.007, steel * 0.72)
	band.call(func(_a: float) -> float: return 1.762, 0.020, 0.007, steel * 0.72)
	# the slits, black behind the bands
	for s: float in [1.0, -1.0]:
		var quad := []
		for q in [[0.012, 1.737], [0.092, 1.737], [0.092, 1.762], [0.012, 1.762]]:
			quad.append(q)
		for i in 5:
			var a0 := lerpf(PI * 0.5 - 0.16 * s, PI * 0.5 - 1.02 * s, i / 5.0)
			var a1 := lerpf(PI * 0.5 - 0.16 * s, PI * 0.5 - 1.02 * s, (i + 1) / 5.0)
			m.quad(m.tint(PL, Color(0.012, 0.010, 0.010)), WK.helm_point(a0, 1.7375, 0.002), WK.helm_point(a1, 1.7375, 0.002), WK.helm_point(a1, 1.7615, 0.002), WK.helm_point(a0, 1.7615, 0.002), Vector3(0, 1.75, 0))
		# breaths: three rows of punched slots, more on the right side
		for row in 3:
			for k in (4 if s < 0.0 else 2):
				var a := PI * 0.5 - s * (0.30 + k * 0.19)
				var p := WK.helm_point(a, 1.700 - row * 0.024, 0.0015)
				if p.y > low.call(a) + 0.030:
					m.box(m.tint(PL, Color(0.012, 0.010, 0.010)), p, Vector3(0.0065, 0.014, 0.003), WK._out_basis(a))
	# the upright of the cross, from the crown to the chin
	var bar := []
	for y in [1.880, 1.80, 1.745, 1.69, 1.64, 1.598]:
		var z := WK.helm_point(PI * 0.5, y, 0.0).z
		var w := 0.013 if y > 1.62 else 0.017
		bar.append(PackedVector3Array([Vector3(-w, y, z - 0.014), Vector3(-w, y, z + 0.007), Vector3(0, y, z + 0.011), Vector3(w, y, z + 0.007), Vector3(w, y, z - 0.014)]))
	m.loft(m.tint(ST, steel * 0.78), bar, false, true, true)
	# rivets
	for i in 18:
		var a := TAU * (i + 0.5) / 18.0
		for y in [1.885, low.call(a) + 0.009]:
			m.sphere(m.tint(ST, steel * 1.25), WK.helm_point(a, y, 0.006), 0.0042, 5, 3)
	for y in [1.85, 1.79, 1.715, 1.655]:
		m.sphere(m.tint(ST, steel * 1.25), Vector3(0, y, WK.helm_point(PI * 0.5, y, 0.0).z + 0.010), 0.0042, 5, 3)
	# padding and mail-dark cloth at the throat
	_head_bones(m)
	var neck := []
	for r in [[1.70, 0.082], [1.62, 0.080], [1.56, 0.090], [1.52, 0.125]]:
		neck.append(WK._ring_at(r[0], [r[1], r[1], r[1] + 0.012], 16, 2.0))
	m.loft(m.tint(CL, Color(0.10, 0.085, 0.075)), neck, true, false, false)


static func _helm_hunter(m) -> void:
	var coat := Color(0.205, 0.195, 0.175)
	var wax := Color(0.375, 0.315, 0.225)
	var brown := Color(0.33, 0.225, 0.150)
	_helm(m)
	_legs(m, Color(0.17, 0.155, 0.14), Color(0.205, 0.165, 0.125))
	# leather knee flaps, laced at the back over steel cops
	for s: float in [1.0, -1.0]:
		m.set_skin_fn(func(p: Vector3) -> Array:
			var k := smoothstep(0.60, 0.44, p.y)
			return _w({Shape.sided("thigh", s): 1.0 - k, Shape.sided("calf", s): k}))
		var x := WK._limb(WK.LEG, s, 0.5).x
		var flap := []
		for r in [[0.70, 0.096], [0.62, 0.094], [0.54, 0.098], [0.46, 0.100], [0.40, 0.098]]:
			var ring := PackedVector3Array()
			for i in 13:
				var a := lerpf(-0.45, PI + 0.45, i / 12.0)
				var dip := -0.055 * pow(maxf(0.0, sin(a)), 3.0) if r[0] < 0.42 else 0.0
				ring.append(Vector3(x + cos(a) * r[1], r[0] + dip, sin(a) * r[1] - 0.004))
			flap.append(ring)
		m.loft(m.tint(LE, brown * 0.85), flap, true, false, false, false)
		var hem := []
		var hr := []
		for p: Vector3 in flap[4]:
			hem.append(p)
			hr.append(0.0055)
		m.tube(m.tint(LE, wax * 1.35), hem, hr, 5, true)
		for t in [0.665, 0.575]:
			var tie := []
			var tr := []
			for i in 17:
				var a := TAU * i / 16.0
				tie.append(Vector3(x + cos(a) * 0.101, t + 0.004 * sin(a * 2.0), sin(a) * 0.101 - 0.004))
				tr.append(0.0048)
			m.tube(m.tint(CL, Color(0.52, 0.43, 0.29)), tie, tr, 4, true)
		m.lathe(m.tint(ST, IRON), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.525, 0.078)), [[0.060, -0.004], [0.055, 0.014], [0.036, 0.027], [0.0, 0.032]], 12, true, false)
	_coat_body(m, coat, brown, [])
	# the long coat: panels to the calf, and a shorter pair of tabs in front
	m.set_skin_fn(_coat_w)
	_drape(m, LE, coat, [_coat_row(1.12, 0.0, 0.05), _coat_row(1.02, 0.003, 0.12), _coat_row(0.90, 0.008, 0.24), _coat_row(0.78, 0.012, 0.36),
			_coat_row(0.66, 0.017, 0.47), _coat_row(0.55, 0.021, 0.56), _coat_row(0.44, 0.025, 0.63), _coat_row(0.35, 0.028, 0.68)],
			_ragged(0.020, 4.0), {"seg": 72, "folds": 9.0, "trim": coat * 1.5, "edge": coat * 1.5, "phase": 2.0})
	for s: float in [1.0, -1.0]:
		m.set_skin_fn(func(p: Vector3) -> Array: return WK._skirt_w(p, 1.0 if p.x > 0.0 else -1.0))
		var c := PI * 0.5 - 0.44 * s
		var rows := []
		for r in [[1.11, 0.010], [1.0, 0.014], [0.89, 0.016], [0.78, 0.018], [0.69, 0.020]]:
			rows.append(_coat_row(r[0], 0.002, 0.0, r[1]))
		_drape(m, LE, coat * 1.28, rows, _ragged(0.010, s), {"seg": 8, "from": c - 0.37, "to": c + 0.37, "trim": brown, "trim_r": 0.0055, "edge": brown * 1.2})
	# three belts wound round the waist, and the sling of the bolt case
	m.set_skin_fn(_torso_w)
	_belt(m, func(a: float) -> float: return 1.185 + 0.006 * sin(a * 2.0), 0.020, 0.014, brown * 0.9, PI * 0.5 - 0.30, 0.048)
	_belt(m, func(a: float) -> float: return 1.135 - 0.008 * cos(a), 0.023, 0.018, brown * 1.15, PI * 0.5 + 0.10, 0.056)
	_belt(m, func(a: float) -> float: return 1.080 - 0.030 * cos(a), 0.018, 0.024, brown * 0.75, PI * 0.5 + 0.46, 0.046)
	_sling(m, brown * 0.95)
	_belt_bones(m, -1.0)
	_bolt_case(m, brown)
	_vials(m, PI * 0.5 + 0.62, 1.045)
	_belt_bones(m, 1.0)
	_pouch(m, 0.62, 0.985, brown * 0.95, 0.12, 0.12)
	_irons(m, 0.12, 1.035)
	_sleeves(m, CL, Color(0.19, 0.18, 0.16), 0.0045)
	m.tint(LE, brown * 0.7)
	m.tint(ST, IRON * 1.1)
	_vambraces(m, ST, IRON * 1.1)
	m.tint(ST, IRON * 1.1)
	_knight_part(WK.gauntlets, m, ST)
	# the cloak behind, then the waxed mantle over it: short on the sword arm, long on the left
	m.hang_fn(_cloak_w)
	_drape(m, CL, wax * 0.55, [[1.50, 0.20, 0.13, 0.195, 0.0, 1.75], [1.40, 0.245, 0.15, 0.222, 0.006, 1.80], [1.28, 0.262, 0.17, 0.236, 0.011, 1.84], [1.14, 0.274, 0.18, 0.246, 0.015, 1.86],
			[1.0, 0.284, 0.19, 0.262, 0.019, 1.86], [0.85, 0.296, 0.20, 0.284, 0.023, 1.86], [0.70, 0.308, 0.21, 0.306, 0.027, 1.86], [0.55, 0.320, 0.22, 0.328, 0.031, 1.86], [0.40, 0.332, 0.23, 0.350, 0.034, 1.86], [0.28, 0.340, 0.24, 0.362, 0.036, 1.86]],
			_ragged(0.040, 5.0), {"seg": 48, "folds": 12.0, "edge": wax * 0.8, "trim": wax * 0.7})
	m.hang_fn(_cape_w)
	var fall := func(a: float) -> float:
		return -0.085 * smoothstep(-0.2, 0.9, cos(a)) - 0.075 * maxf(0.0, -sin(a)) + 0.010 * sin(a * 7.0) + 0.006 * sin(a * 17.0)
	_drape(m, CL, wax, [[1.592, 0.108, 0.108, 0.122, 0.0, 0.10], [1.566, 0.158, 0.146, 0.160, 0.002, 0.10], [1.535, 0.226, 0.176, 0.194, 0.003, 0.11], [1.500, 0.284, 0.198, 0.216, 0.005, 0.14],
			[1.455, 0.320, 0.212, 0.232, 0.008, 0.20], [1.40, 0.340, 0.222, 0.246, 0.011, 0.30], [1.34, 0.368, 0.232, 0.264, 0.014, 0.42], [1.27, 0.390, 0.240, 0.280, 0.017, 0.56], [1.20, 0.406, 0.248, 0.292, 0.019, 0.70]],
			fall, {"seg": 76, "folds": 8.0, "phase": 0.7, "edge": wax * 1.45, "trim": wax * 1.25, "trim_r": 0.008})
	# a second, shorter layer of the same cloth at the shoulders
	_drape(m, CL, wax * 1.14, [[1.598, 0.112, 0.112, 0.126, 0.0, 0.16], [1.572, 0.166, 0.153, 0.168, 0.001, 0.17], [1.540, 0.236, 0.184, 0.202, 0.003, 0.20], [1.504, 0.294, 0.206, 0.224, 0.005, 0.26],
			[1.460, 0.329, 0.220, 0.240, 0.008, 0.36], [1.415, 0.346, 0.229, 0.252, 0.010, 0.48]],
			func(a: float) -> float: return 0.012 * sin(a * 6.0 + 1.0) - 0.018 * maxf(0.0, -sin(a)), {"seg": 66, "folds": 7.0, "phase": 2.2, "edge": wax * 1.6, "trim": wax * 1.35, "trim_r": 0.007})
	# its rolled collar and the cord that ties it
	m.set_skin_fn(func(p: Vector3) -> Array: return _w({"spine_03": 0.75, "neck_01": 0.25}))
	_coil(m, CL, wax * 0.95, 1.596, 0.114, 0.118, 0.130, 0.024, 0.036, 0.004, 26, 7, 0.14)
	_coil(m, CL, wax * 0.85, 1.628, 0.100, 0.106, 0.114, 0.021, 0.056, -0.004, 26, 7, 0.14)
	m.set_skin_fn(_torso_w)
	var throat := Vector3(0, 1.545, 0.166)
	m.sphere(m.tint(CL, Color(0.52, 0.43, 0.29)), throat, 0.013, 7, 4)
	for s: float in [1.0, -1.0]:
		m.tube(m.tint(CL, Color(0.52, 0.43, 0.29)), [throat, throat + Vector3(0.012 * s, -0.06, 0.026), throat + Vector3(0.020 * s, -0.115 - 0.02 * s, 0.034)], [0.005, 0.0045, 0.0065], 5, true, true, true)
	# the iron seal of his office
	var seal := Vector3(0.012, 1.300, 0.208)
	for s: float in [1.0, -1.0]:
		_chain(m, [Vector3(0.078 * s, 1.535, 0.168), Vector3(0.056 * s + 0.006, 1.42, 0.200), seal + Vector3(0.004 * s, 0.046, 0.0)], IRON * 1.1, 0.0075)
	_cross(m, Transform3D(Basis.IDENTITY, seal), 0.044, IRON * 1.25, ST)


## The broad strap from the left shoulder to the bolt case on the right hip.
static func _sling(m, c: Color) -> void:
	for front: float in [1.0, -1.0]:
		var rings := []
		var cents := PackedVector3Array()
		for prof in [[-0.020, -0.008], [-0.020, 0.0], [0.020, 0.0], [0.020, -0.008]]:
			var ring := PackedVector3Array()
			for i in 13:
				var t := i / 12.0
				var y := lerpf(1.49, 1.07, t)
				var a := PI * 0.5 * front - front * lerpf(0.72, -0.92, t) 
				ring.append(_coat_point(y + prof[0], a, 0.028 + prof[1]))
			rings.append(ring)
			cents.append(Vector3(0, 1.28, 0))
		m.loft(m.tint(LE, c), rings, false, false, false, false, cents)
	_buckle(m, _coat_point(1.31, PI * 0.5 - 0.02, 0.034), PI * 0.5 - 0.02, 0.050, 0.050, BRASS * 0.8)


## Bolts in a hard leather case at the right hip.
static func _bolt_case(m, c: Color) -> void:
	var p := _coat_point(0.955, PI + 0.42, 0.062)
	var b := WK._out_basis(PI + 0.42) * Basis(Vector3.BACK, -0.16)
	var rings := []
	for r in [[-0.145, 0.034, 0.022], [-0.13, 0.044, 0.030], [0.10, 0.056, 0.036], [0.115, 0.060, 0.040]]:
		var ring := PackedVector3Array()
		for k in 14:
			var q := WK._se(TAU * k / 14, r[1], r[2], r[2], 2.6)
			ring.append(p + b * Vector3(q.x, r[0], q.y))
		rings.append(ring)
	m.loft(m.tint(LE, c * 0.8), rings, true, true, false)
	for y in [-0.09, 0.07]:
		var band := []
		for dy in [-0.012, 0.012]:
			var ring := PackedVector3Array()
			for k in 14:
				var g := lerpf(0.046, 0.055, (y + 0.13) / 0.23) + 0.005
				var q := WK._se(TAU * k / 14, g, g * 0.68, g * 0.68, 2.6)
				ring.append(p + b * Vector3(q.x, y + dy, q.y))
			band.append(ring)
		m.loft(m.tint(LE, c * 1.4), band, false, false, false)
	for i in 7:
		var q := p + b * Vector3(-0.036 + 0.012 * i, 0.10, 0.012 * ((i % 3) - 1))
		var up := (b * Vector3(0.05 * (i - 3) / 3.0, 1, 0.04 * ((i % 3) - 1))).normalized()
		var end := q + up * (0.095 + 0.012 * (i % 3))
		m.tube(m.tint(LE, WOOD * 1.3), [q, end], [0.0045, 0.0045], 4, false, false, true)
		for f in 2:
			var side := up.cross(b.z if f == 0 else b.x).normalized() * 0.013
			m.quad(m.tint(CL, Color(0.50, 0.46, 0.38) if i % 3 else RED), end - up * 0.008 - side, end - up * 0.008 + side, end - up * 0.052 + side * 0.8, end - up * 0.052 - side * 0.8, q - side.cross(up))


# ------------------------------------------------------------------ the chapter's other men

## The crown of a hood over the wound cloth, its edge pulled down over the brow.
static func _hood(m, c: Color) -> void:
	m.set_skin_fn(func(_p: Vector3) -> Array: return _w({"Head": 1.0}))
	var rings := []
	for r in [[1.722, 0.101, 0.124, 0.132, 0.0], [1.760, 0.103, 0.122, 0.138, 0.0], [1.800, 0.097, 0.108, 0.138, -0.004], [1.835, 0.080, 0.082, 0.126, -0.010], [1.860, 0.052, 0.048, 0.100, -0.018], [1.870, 0.018, 0.010, 0.060, -0.026]]:
		var ring := PackedVector3Array()
		for i in 28:
			var a := TAU * i / 28.0
			var q := WK._se(a, r[1], r[2], r[3], 2.1)
			var f := 0.003 * sin(a * 7.0 + r[0] * 40.0)
			ring.append(Vector3(q.x + cos(a) * f, r[0] - 0.030 * maxf(0.0, -sin(a)) * float(r[0] < 1.73), q.y + sin(a) * f + r[4]))
		rings.append(ring)
	m.loft(m.tint(CL, c), rings, true, false, true)
	var lip := []
	var rr := []
	for i in 13:
		var a := lerpf(0.25, PI - 0.25, i / 12.0)
		var q := WK._se(a, 0.102, 0.126, 0.132, 2.1)
		lip.append(Vector3(q.x, 1.722 - 0.022 * pow(absf(cos(a)), 2.0), q.y))
		rr.append(0.009)
	m.tube(m.tint(CL, c * 1.15), lip, rr, 6, true)


## The man who feeds the pyre: everything on him is black with it.
static func _pyre_keeper(m) -> void:
	var soot := Color(0.135, 0.125, 0.12)
	var hide := Color(0.205, 0.155, 0.12)
	_face(m)
	_scarf(m, Color(0.17, 0.155, 0.145))
	_hood(m, Color(0.17, 0.155, 0.145))
	_legs(m, Color(0.16, 0.145, 0.13), Color(0.16, 0.12, 0.095))
	_coat_body(m, soot * 1.15, hide, [])
	m.set_skin_fn(_coat_w)
	_drape(m, CL, soot * 1.2, [_coat_row(1.12, 0.0, 0.10), _coat_row(1.02, 0.004, 0.20), _coat_row(0.90, 0.009, 0.32), _coat_row(0.78, 0.014, 0.44),
			_coat_row(0.66, 0.018, 0.54), _coat_row(0.57, 0.021, 0.60)], _ragged(0.045, 3.0), {"seg": 64, "folds": 11.0, "edge": soot * 0.7})
	# the apron: bib, skirt, straps over the shoulders; its hem burned to rags
	m.set_skin_fn(_torso_w)
	var bib := []
	for r in [[1.46, 0.50], [1.38, 0.58], [1.28, 0.72], [1.18, 0.86], [1.08, 0.92]]:
		bib.append(_coat_row(r[0], 0.0, 0.0, 0.016))
	_drape(m, LE, hide, bib, func(_a: float) -> float: return 0.0, {"seg": 14, "from": PI * 0.5 - 0.72, "to": PI * 0.5 + 0.72, "edge": hide, "trim": hide * 0.7, "trim_r": 0.006})
	for s: float in [1.0, -1.0]:
		var strap := []
		var rr := []
		for q in [[1.45, 0.62], [1.50, 0.70]]:
			strap.append(_coat_point(q[0], PI * 0.5 - q[1] * s, 0.018))
			rr.append(0.012)
		strap.append(Vector3(0.115 * s, 1.560, 0.02))
		strap.append(Vector3(0.105 * s, 1.52, -0.13))
		rr.append_array([0.012, 0.012])
		m.tube(m.tint(LE, hide * 0.75), strap, rr, 5, true, false, false, Vector2(1.4, 0.5))
	m.set_skin_fn(func(p: Vector3) -> Array: return WK._skirt_w(p, 0.0))
	var skirt := []
	for r in [[1.10, 0.022], [0.98, 0.024], [0.84, 0.026], [0.70, 0.026], [0.56, 0.022], [0.47, 0.018]]:
		skirt.append(_coat_row(r[0], 0.005, 0.0, r[1]))
	_drape(m, LE, hide, skirt, _ragged(0.040, 6.0), {"seg": 22, "from": PI * 0.5 - 0.95, "to": PI * 0.5 + 0.95, "folds": 9.0, "edge": Color(0.05, 0.045, 0.04), "trim": hide * 0.7, "trim_r": 0.006})
	m.set_skin_fn(_torso_w)
	_belt(m, func(_a: float) -> float: return 1.120, 0.024, 0.030, hide * 1.2, PI * 0.5 + 0.12)
	_belt_bones(m, 1.0)
	_stakes(m, 0.45, 0.985)
	_belt_bones(m, -1.0)
	_pouch(m, PI - 0.35, 0.985, hide * 0.95, 0.12, 0.13)
	_sleeves(m, CL, soot * 1.35, 0.0055)
	_vambraces(m, LE, hide * 0.8)
	m.tint(LE, hide * 0.75)
	m.tint(ST, IRON * 0.6)
	_knight_part(WK.gauntlets, m, LE)
	# a short scorched mantle over the shoulders
	m.hang_fn(_cape_w)
	_drape(m, LE, hide * 0.62, [[1.575, 0.116, 0.116, 0.128, 0.0, 0.0], [1.550, 0.165, 0.142, 0.154, 0.001, 0.0], [1.516, 0.220, 0.160, 0.172, 0.003, 0.0], [1.476, 0.262, 0.172, 0.186, 0.005, 0.0],
			[1.430, 0.290, 0.180, 0.196, 0.008, 0.0]], _ragged(0.028, 8.0), {"seg": 60, "folds": 8.0, "edge": Color(0.06, 0.05, 0.045)})


## The dog handler and the bell-ringer: a hood, a waxed cape, a coiled leash at the hip.
static func _handler(m) -> void:
	var coat := Color(0.235, 0.20, 0.155)
	var wax := Color(0.27, 0.27, 0.205)
	var brown := Color(0.29, 0.205, 0.145)
	_face(m)
	_scarf(m, Color(0.33, 0.265, 0.195))
	_hood(m, Color(0.33, 0.265, 0.195))
	_legs(m, Color(0.21, 0.185, 0.155), Color(0.215, 0.155, 0.115))
	_knee_wraps(m, Color(0.33, 0.28, 0.215))
	_coat_body(m, coat, brown, [1.30, 1.22])
	m.set_skin_fn(_coat_w)
	_drape(m, LE, coat, [_coat_row(1.12, 0.0, 0.05), _coat_row(1.03, 0.003, 0.13), _coat_row(0.93, 0.008, 0.23), _coat_row(0.83, 0.012, 0.33),
			_coat_row(0.73, 0.016, 0.42), _coat_row(0.64, 0.019, 0.48)], _ragged(0.028, 1.5), {"seg": 66, "folds": 10.0, "trim": brown, "edge": coat * 1.45})
	m.set_skin_fn(_torso_w)
	_belt(m, func(_a: float) -> float: return 1.125, 0.026, 0.014, brown, PI * 0.5 + 0.02)
	_sling(m, brown * 1.1)
	_belt_bones(m, 1.0)
	# the leash: loops of plaited hide
	var hip := _coat_point(1.03, 0.42, 0.040)
	var hb := WK._out_basis(0.42)
	for i in 4:
		var loop := []
		var lr := []
		for k in 15:
			var t := TAU * k / 14.0
			loop.append(hip + hb * (Vector3(sin(t) * (0.045 + 0.006 * i), -0.075 + cos(t) * (0.085 + 0.010 * i), 0.008 * i)))
			lr.append(0.0065)
		m.tube(m.tint(LE, brown * (1.2 + 0.12 * (i % 2))), loop, lr, 5, true)
	_belt_bones(m, -1.0)
	_pouch(m, PI - 0.55, 1.0, Color(0.27, 0.18, 0.12), 0.13, 0.14)
	_sleeves(m, CL, Color(0.25, 0.235, 0.19), 0.0055)
	_vambraces(m, LE, brown * 0.85)
	m.tint(LE, brown * 0.7)
	m.tint(ST, IRON * 0.7)
	_knight_part(WK.gauntlets, m, LE)
	m.hang_fn(_cape_w)
	_drape(m, CL, wax, [[1.578, 0.116, 0.116, 0.128, 0.0, 0.10], [1.552, 0.166, 0.144, 0.158, 0.001, 0.12], [1.520, 0.222, 0.163, 0.180, 0.003, 0.15], [1.482, 0.270, 0.177, 0.198, 0.005, 0.20],
			[1.440, 0.304, 0.188, 0.212, 0.008, 0.28], [1.385, 0.324, 0.196, 0.224, 0.012, 0.38], [1.32, 0.336, 0.202, 0.234, 0.016, 0.50], [1.25, 0.346, 0.207, 0.242, 0.019, 0.62]],
			func(a: float) -> float: return 0.014 * sin(a * 7.0) - 0.05 * maxf(0.0, -sin(a)), {"seg": 70, "folds": 9.0, "phase": 1.1, "edge": wax * 1.45, "trim": wax * 1.3, "trim_r": 0.007})
	var bq := WK._se(PI * 0.5 - 0.72, 0.312, 0.196, 0.22, 2.25)
	_cross(m, Transform3D(WK._out_basis(PI * 0.5 - 0.72) * Basis(Vector3.RIGHT, -0.12), Vector3(bq.x, 1.425, bq.y)), 0.030, Color(0.70, 0.65, 0.55), LE)


## A robe from the shoulders to the ankles.
static func _robe(m, c: Color, hem_y: float, open_: float, hem: Callable, folds: float) -> void:
	_coat_body(m, c, c * 0.8, [])
	m.set_skin_fn(_coat_w)
	var rows := []
	for k in 10:
		var t := k / 9.0
		rows.append(_coat_row(lerpf(1.12, hem_y, t), 0.004 + 0.024 * t + 0.045 * t * t, open_ * t))
	_drape(m, CL, c, rows, hem, {"seg": 72, "folds": folds, "edge": c * 0.7})


## Wide sleeves hanging open at the wrist.
static func _wide_sleeves(m, c: Color, mouth: float) -> void:
	_arm_bones(m)
	for s: float in [1.0, -1.0]:
		WK._limb_tube(m, m.tint(CL, c), WK.ARM, s, -0.10, 0.90,
				func(t: float) -> float: return lerpf(0.060, mouth, smoothstep(0.35, 0.90, t)) + 0.004 * sin(t * 34.0 + s), 16, 18)


static func _scholar(m) -> void:
	var grey := Color(0.31, 0.305, 0.29)
	_face(m)
	_scarf(m, grey * 0.85)
	_hood(m, grey * 0.9)
	_legs(m, grey * 0.5, Color(0.17, 0.14, 0.115))
	_robe(m, grey, 0.16, 0.10, _ragged(0.012, 2.0), 9.0)
	m.set_skin_fn(_torso_w)
	var cord := Color(0.42, 0.36, 0.26)
	for k in 2:
		_coil(m, CL, cord, 1.115 - 0.026 * k, 0.190, 0.186, 0.170, 0.012, 0.010, 0.004, 28, 6, 0.05)
	m.set_skin_fn(func(p: Vector3) -> Array: return WK._skirt_w(p, 0.0))
	for s: float in [1.0, -1.0]:
		var top := _coat_point(1.10, PI * 0.5 + 0.10 * s, 0.022)
		m.tube(m.tint(CL, cord), [top, top + Vector3(0.012 * s, -0.17, 0.018), top + Vector3(0.020 * s, -0.36 - 0.03 * s, 0.030)], [0.007, 0.0065, 0.011], 5, true, true, true)
	# a book chained to the belt, a ring of keys
	_belt_bones(m, 1.0)
	var bk := _coat_point(0.93, 0.62, 0.045)
	var bb := WK._out_basis(0.62) * Basis(Vector3.BACK, 0.10)
	m.box(m.tint(LE, Color(0.23, 0.10, 0.075)), bk, Vector3(0.150, 0.200, 0.055), bb)
	m.box(m.tint(CL, Color(0.66, 0.60, 0.46)), bk + bb * Vector3(0.006, 0, 0), Vector3(0.150, 0.186, 0.040), bb)
	for q: float in [-0.055, 0.055]:
		m.box(m.tint(ST, BRASS * 0.7), bk + bb * Vector3(0.060, q, 0), Vector3(0.036, 0.018, 0.062), bb)
	_chain(m, [_coat_point(1.09, 0.62, 0.030), bk + bb * Vector3(0, 0.10, 0)], IRON, 0.0075)
	_belt_bones(m, -1.0)
	_irons(m, PI - 0.4, 1.09)
	_sleeves(m, CL, grey * 0.6, 0.003)
	_wide_sleeves(m, grey * 0.97, 0.115)
	m.tint(LE, Color(0.15, 0.115, 0.09))
	m.tint(ST, IRON * 0.5)
	_knight_part(WK.gauntlets, m, LE)
	m.hang_fn(_cape_w)
	_drape(m, CL, grey * 0.82, [[1.575, 0.116, 0.116, 0.128, 0.0, 0.0], [1.550, 0.165, 0.142, 0.154, 0.001, 0.0], [1.516, 0.220, 0.160, 0.172, 0.003, 0.0], [1.476, 0.266, 0.174, 0.188, 0.005, 0.0],
			[1.430, 0.296, 0.184, 0.200, 0.008, 0.0], [1.375, 0.312, 0.191, 0.209, 0.012, 0.0]], func(a: float) -> float: return 0.008 * sin(a * 6.0) - 0.05 * pow(maxf(0.0, sin(a)), 6.0), {"seg": 60, "folds": 8.0, "edge": grey * 0.6})


static func _inquisitor(m) -> void:
	var red := Color(0.30, 0.060, 0.050)
	var black := Color(0.115, 0.108, 0.105)
	_face(m)
	_scarf(m, black * 1.1)
	_hood(m, black * 1.2)
	_legs(m, black, Color(0.115, 0.085, 0.070))
	_robe(m, red, 0.13, 0.08, _ragged(0.010, 3.0), 10.0)
	# a black scapular down the front, hemmed in red
	m.set_skin_fn(_coat_w)
	var rows := []
	for k in 8:
		var t := k / 7.0
		rows.append(_coat_row(lerpf(1.12, 0.30, t), 0.014 + 0.026 * t + 0.045 * t * t, 0.0))
	_drape(m, CL, black, rows, _ragged(0.012, 6.0), {"seg": 16, "from": PI * 0.5 - 0.42, "to": PI * 0.5 + 0.42, "folds": 4.0, "edge": red * 1.4})
	m.set_skin_fn(_torso_w)
	_belt(m, func(_a: float) -> float: return 1.115, 0.036, 0.022, black * 1.7, PI * 0.5, 0.070)
	_belt_bones(m, 1.0)
	_irons(m, 0.45, 1.08)
	_vials(m, 0.95, 1.05)
	_belt_bones(m, -1.0)
	var bk := _coat_point(0.93, PI - 0.45, 0.050)
	var bb := WK._out_basis(PI - 0.45) * Basis(Vector3.BACK, -0.08)
	m.box(m.tint(LE, black * 1.5), bk, Vector3(0.150, 0.200, 0.055), bb)
	m.box(m.tint(CL, Color(0.62, 0.56, 0.43)), bk + bb * Vector3(-0.006, 0, 0), Vector3(0.150, 0.186, 0.040), bb)
	_sleeves(m, LE, black * 1.15, 0.0035)
	_wide_sleeves(m, red * 0.95, 0.120)
	m.tint(LE, black * 0.9)
	m.tint(ST, IRON * 0.8)
	_knight_part(WK.gauntlets, m, LE)
	m.hang_fn(_cloak_w)
	_drape(m, CL, black * 0.95, [[1.50, 0.20, 0.13, 0.195, 0.0, 1.65], [1.38, 0.250, 0.15, 0.225, 0.006, 1.70], [1.20, 0.270, 0.17, 0.242, 0.012, 1.74], [1.0, 0.288, 0.19, 0.266, 0.018, 1.76],
			[0.78, 0.304, 0.20, 0.296, 0.023, 1.78], [0.52, 0.324, 0.22, 0.334, 0.029, 1.78], [0.24, 0.342, 0.24, 0.368, 0.033, 1.78]], _ragged(0.022, 5.0), {"seg": 48, "folds": 10.0, "edge": red * 1.2, "trim": red * 1.2})
	m.hang_fn(_cape_w)
	_drape(m, CL, black, [[1.578, 0.118, 0.118, 0.130, 0.0, 0.0], [1.552, 0.168, 0.144, 0.156, 0.001, 0.04], [1.520, 0.224, 0.163, 0.176, 0.003, 0.08], [1.482, 0.272, 0.177, 0.192, 0.005, 0.12], [1.435, 0.306, 0.189, 0.206, 0.008, 0.17], [1.360, 0.326, 0.199, 0.218, 0.012, 0.25]],
			func(a: float) -> float: return 0.006 * sin(a * 9.0) - 0.04 * maxf(0.0, -sin(a)), {"seg": 66, "folds": 8.0, "phase": 0.4, "edge": red * 1.4, "trim": red * 1.3, "trim_r": 0.006})
	m.set_skin_fn(_torso_w)
	var seal := Vector3(0.0, 1.405, 0.208)
	for s: float in [1.0, -1.0]:
		_chain(m, [Vector3(0.095 * s, 1.545, 0.150), Vector3(0.060 * s, 1.47, 0.196), seal + Vector3(0.006 * s, 0.050, 0.0)], IRON * 1.3, 0.0085)
	_cross(m, Transform3D(Basis.IDENTITY, seal), 0.044, IRON * 1.3, ST)


## One antler: a curved beam with tines, r = thickness at the root.
## A deep monk's cowl: a pointed hood standing well forward of the face, falling onto the shoulders.
static func _cowl(m, c: Color) -> void:
	m.set_skin_fn(func(p: Vector3) -> Array:
		var up := smoothstep(1.50, 1.62, p.y)
		return _w({"Head": up, "neck_01": (1.0 - up) * 0.4, "spine_03": (1.0 - up) * 0.6}))
	# [y, half width, how far the edge stands forward, depth behind]: from the shoulders up to the crown
	var hoops := [[1.500, 0.190, 0.110, 0.170], [1.545, 0.150, 0.128, 0.150], [1.600, 0.128, 0.150, 0.146], [1.660, 0.124, 0.168, 0.150],
			[1.720, 0.122, 0.180, 0.154], [1.780, 0.114, 0.186, 0.152], [1.830, 0.094, 0.186, 0.140], [1.868, 0.062, 0.180, 0.116], [1.886, 0.024, 0.172, 0.088], [1.894, 0.0, 0.166, 0.080]]
	for layer in 2:  # the cloth, then its lining a little inside, near black
		var rings := []
		for h: Array in hoops:
			var ring := PackedVector3Array()
			for i in 25:
				var u := i / 24.0 * 2.0 - 1.0  # -1 the right edge, 0 behind the head, 1 the left edge
				var a := absf(u)
				var side := signf(u) * float(h[1]) * minf(1.0, sin(minf(a * 1.45, 1.0) * PI * 0.5)) * lerpf(1.0, 0.80 if float(h[0]) < 1.85 else 0.0, smoothstep(0.75, 1.0, a))
				var z := lerpf(-float(h[3]), float(h[2]), smoothstep(0.12, 1.0, a))
				var f := 0.004 * sin(u * 15.0 + float(h[0]) * 30.0)
				var k := 1.0 if layer == 0 else 0.93
				ring.append(Vector3((side + f) * k, float(h[0]) - 0.010 * layer, z * (1.0 if a > 0.9 else k) + f))
			rings.append(ring)
		if layer == 1:
			rings.reverse()  # faces inward
		m.loft(m.tint(CL, c if layer == 0 else c * 0.22), rings, false, false, false)
		if layer == 0:
			var lip := []
			var rr := []
			for k in rings.size():
				lip.append(rings[k][24])
				rr.append(0.011)
			for k in range(rings.size() - 1, -1, -1):
				lip.append(rings[k][0])
				rr.append(0.011)
			m.tube(m.tint(CL, c * 1.1), lip, rr, 6, true)


## The Last Brother: a monk's brown habit gone to rags, a deep hood with bandage where the face was, a rope
## belt with a torn length of bell rope, and grave earth up to the knees.
static func _last_brother(m) -> void:
	var brown := Color(0.205, 0.160, 0.120)
	var linen := Color(0.46, 0.41, 0.32)
	_face(m)
	m.set_skin_fn(func(_p: Vector3) -> Array: return _w({"Head": 1.0}))
	for k in 8:  # the wrappings, brow to chin, a slit left for the eyes
		var y: float = [1.560, 1.583, 1.606, 1.629, 1.655, 1.718, 1.742, 1.766][k]
		_coil(m, CL, linen * (0.62 + 0.05 * (k % 3)), y, 0.083, 0.106, 0.098, 0.0165, 0.004, 0.012 * (1.0 if k % 2 else -1.0), 26, 6, 0.12)
	_cowl(m, brown * 0.8)
	_legs(m, brown * 0.6, Color(0.115, 0.090, 0.072))
	_robe(m, brown, 0.10, 0.06, _ragged(0.060, 5.0), 10.0)
	m.set_skin_fn(_coat_w)  # the scapular, front and back, darker
	for from: float in [PI * 0.5, -PI * 0.5]:
		var rows := []
		for k in 8:
			var t := k / 7.0
			rows.append(_coat_row(lerpf(1.12, 0.36, t), 0.014 + 0.026 * t + 0.045 * t * t, 0.0))
		_drape(m, CL, brown * 0.55, rows, _ragged(0.050, 7.0 + from), {"seg": 16, "from": from - 0.40, "to": from + 0.40, "folds": 4.0, "edge": brown * 0.35})
	m.set_skin_fn(_torso_w)
	var rope := Color(0.40, 0.33, 0.22)
	for k in 3:
		_coil(m, CL, rope * (0.9 + 0.08 * k), 1.125 - 0.026 * k, 0.192, 0.188, 0.172, 0.0135, 0.010, 0.004, 28, 6, 0.07)
	m.set_skin_fn(func(p: Vector3) -> Array: return WK._skirt_w(p, 0.0))
	for s: float in [1.0, -1.0]:
		var top := _coat_point(1.08, PI * 0.5 + 0.55 + 0.10 * s, 0.030)
		m.tube(m.tint(CL, rope), [top, top + Vector3(-0.012, -0.25, 0.022), top + Vector3(-0.030 * s, -0.50 - 0.09 * s, 0.040)], [0.0135, 0.0130, 0.019], 6, true, true, true)
	_belt_bones(m, -1.0)
	_irons(m, PI - 0.4, 1.09)
	_sleeves(m, CL, brown * 0.6, 0.003)
	_wide_sleeves(m, brown * 0.92, 0.120)
	m.tint(LE, Color(0.15, 0.115, 0.09))
	m.tint(ST, IRON * 0.5)
	_knight_part(WK.gauntlets, m, LE)
	m.hang_fn(_cape_w)
	_drape(m, CL, brown * 0.72, [[1.575, 0.116, 0.116, 0.128, 0.0, 0.0], [1.550, 0.165, 0.142, 0.154, 0.001, 0.0], [1.516, 0.220, 0.160, 0.172, 0.003, 0.0], [1.476, 0.266, 0.174, 0.188, 0.005, 0.0],
			[1.430, 0.296, 0.184, 0.200, 0.008, 0.0], [1.375, 0.312, 0.191, 0.209, 0.012, 0.0], [1.310, 0.322, 0.196, 0.216, 0.016, 0.0]], _ragged(0.030, 9.0), {"seg": 60, "folds": 8.0, "edge": brown * 0.45})


## One of the villagers in the cages: sackcloth and a rag hood, nothing else left to them.
static func _captive(m) -> void:
	var sack := Color(0.37, 0.33, 0.265)
	_face(m)
	_scarf(m, sack * 0.7)
	_hood(m, sack * 0.62)
	_legs(m, sack * 0.55, Color(0.20, 0.16, 0.125))
	_robe(m, sack, 0.42, 0.10, _ragged(0.050, 4.0), 8.0)
	m.set_skin_fn(_torso_w)
	_coil(m, CL, sack * 0.6, 1.11, 0.190, 0.186, 0.170, 0.012, 0.010, 0.004, 28, 6, 0.05)
	_sleeves(m, CL, sack * 0.85, 0.004)


static func _antler(m, s: float, root: Vector3, c: Color) -> void:
	var beam := [root, root + Vector3(0.075 * s, 0.085, -0.045), root + Vector3(0.170 * s, 0.185, -0.055), root + Vector3(0.215 * s, 0.315, -0.010), root + Vector3(0.190 * s, 0.440, 0.055)]
	m.tube(m.tint(LE, c), beam, [0.021, 0.018, 0.015, 0.011, 0.003], 7, true, true, true)
	for t in [[1, Vector3(0.030 * s, 0.075, 0.105)], [2, Vector3(0.105 * s, 0.085, 0.060)], [2, Vector3(0.020 * s, 0.130, 0.085)], [3, Vector3(0.090 * s, 0.085, 0.020)]]:
		var a: Vector3 = beam[t[0]]
		var d: Vector3 = t[1]
		m.tube(m.tint(LE, c * 1.1), [a, a + d * 0.55 + Vector3(0, -0.012, 0), a + d], [0.012, 0.009, 0.0025], 6, true, true, true)


static func _coven_mother(m) -> void:
	var rot := Color(0.165, 0.180, 0.125)
	var black := Color(0.095, 0.095, 0.085)
	var bone := Color(0.56, 0.51, 0.40)
	_face(m)
	_scarf(m, black * 1.3)
	_hood(m, black * 1.3)
	m.set_skin_fn(func(_p: Vector3) -> Array: return _w({"Head": 1.0}))
	for s: float in [1.0, -1.0]:
		_antler(m, s, Vector3(0.062 * s, 1.835, -0.010), Color(0.36, 0.30, 0.22))
	# a crown of twisted roots, and grey hair hanging out from under it
	for k in 3:
		_coil(m, LE, Color(0.22, 0.17, 0.12) * (1.0 + 0.15 * k), 1.790 + 0.016 * k, 0.108, 0.124, 0.138, 0.011, 0.012 * (k - 1), 0.012 * (1 - k), 26, 5, 0.30)
	_head_bones(m)
	for i in 22:
		var a := lerpf(-0.30, PI + 0.30, i / 21.0)
		if absf(a - PI * 0.5) < 0.50:
			continue
		var q := WK._se(a, 0.106, 0.120, 0.134, 2.1)
		var l := 0.30 + 0.10 * sin(i * 2.7)
		m.tube(m.tint(CL, Color(0.42, 0.42, 0.38) * (0.8 + 0.2 * (i % 3))), [Vector3(q.x, 1.775, q.y), Vector3(q.x * 1.12, 1.66, q.y * 1.10), Vector3(q.x * 1.45, 1.775 - l, q.y * 1.35 + 0.02)], [0.009, 0.010, 0.003], 4, true)
	# a strip of veil over the eyes and brow, thin and torn
	m.set_skin_fn(func(_p: Vector3) -> Array: return _w({"Head": 1.0}))
	_drape(m, CL, black, [[1.760, 0.100, 0.128, 0.13, 0.0, 0.0], [1.710, 0.098, 0.130, 0.13, 0.002, 0.0], [1.655, 0.092, 0.132, 0.13, 0.003, 0.0]],
			_ragged(0.022, 7.0), {"seg": 18, "from": PI * 0.5 - 0.85, "to": PI * 0.5 + 0.85, "folds": 9.0, "edge": black * 0.7})
	_legs(m, black, Color(0.12, 0.10, 0.08))
	# shroud over shroud
	_robe(m, black * 1.15, 0.08, 0.05, _ragged(0.045, 1.0), 12.0)
	m.set_skin_fn(_coat_w)
	for lay in [[0.30, 0.020, 1.00, 4.0], [0.58, 0.034, 1.25, 9.0]]:
		var rows := []
		for k in 7:
			var t := k / 6.0
			rows.append(_coat_row(lerpf(1.115, lay[0], t), 0.005 + 0.024 * t + 0.045 * t * t, 0.30 * t + 0.12, lay[1] * (0.4 + 0.6 * t)))
		_drape(m, CL, rot * float(lay[2]), rows, _ragged(0.075, lay[3]), {"seg": 72, "folds": 11.0, "phase": lay[3], "edge": rot * 0.6})
	# cords of bones round the waist and hanging down the front
	m.set_skin_fn(_torso_w)
	for k in 3:
		_coil(m, CL, Color(0.30, 0.25, 0.17), 1.125 - 0.028 * k, 0.196, 0.192, 0.176, 0.010, 0.014 * k, 0.010 * (k - 1), 28, 5, 0.12)
	m.set_skin_fn(func(p: Vector3) -> Array: return WK._skirt_w(p, 0.0))
	for i in 7:
		var a := PI * 0.5 + (i - 3) * 0.20
		var top := _coat_point(1.075, a, 0.040)
		var len_ := 0.12 + 0.09 * absf(sin(i * 1.9))
		var out := WK._out_basis(a)
		m.tube(m.tint(CL, Color(0.30, 0.25, 0.17)), [top, top + Vector3(0, -len_, 0) + out.z * 0.02], [0.0035, 0.0035], 4, false)
		var p: Vector3 = top + Vector3(0, -len_ - 0.03, 0) + out.z * 0.02
		if i == 3:
			m.sphere(m.tint(LE, bone * 1.1), p, 0.042, 9, 6)
			for s: float in [1.0, -1.0]:
				m.sphere(m.tint(PL, Color(0.03, 0.025, 0.02)), p + out * Vector3(0.015 * s, 0.004, 0.034), 0.0115, 6, 4)
			m.box(m.tint(LE, bone), p + out * Vector3(0, -0.038, 0.012), Vector3(0.036, 0.026, 0.040), out)
		else:
			m.lathe(m.tint(LE, bone * (0.9 + 0.1 * (i % 3))), Transform3D(out * Basis(Vector3.BACK, 0.2 * sin(i * 3.0)), p), [[0.011, -0.055], [0.013, -0.046], [0.006, -0.034], [0.006, 0.030], [0.012, 0.042], [0.009, 0.050]], 6, false)
	_sleeves(m, CL, black * 1.2, 0.004)
	_wide_sleeves(m, rot * 0.95, 0.135)
	m.tint(LE, Color(0.20, 0.175, 0.135))
	m.tint(ST, IRON * 0.35)
	_knight_part(WK.gauntlets, m, LE)
	# a mantle of moss and hide
	m.hang_fn(_cloak_w)
	_drape(m, CL, rot * 0.8, [[1.50, 0.20, 0.13, 0.195, 0.0, 1.55], [1.38, 0.250, 0.15, 0.225, 0.008, 1.60], [1.20, 0.272, 0.17, 0.244, 0.014, 1.65], [1.0, 0.290, 0.19, 0.268, 0.020, 1.68],
			[0.78, 0.306, 0.20, 0.298, 0.026, 1.70], [0.52, 0.326, 0.22, 0.336, 0.033, 1.72], [0.26, 0.342, 0.24, 0.370, 0.038, 1.72]], _ragged(0.085, 5.0), {"seg": 48, "folds": 12.0, "edge": rot * 0.5})
	m.hang_fn(_cape_w)
	for lay in [[0.0, 1.0, 1.0], [0.055, 1.45, 5.0], [0.105, 0.85, 8.0]]:
		var u: float = lay[0]
		_drape(m, LE if u == 0.0 else CL, rot * float(lay[1]), [[1.578, 0.116, 0.116, 0.128, 0.0, 0.08], [1.550, 0.172 , 0.146, 0.160, 0.002, 0.10], [1.512, 0.232, 0.166, 0.180, 0.005, 0.12],
				[1.468, 0.284, 0.180 , 0.196, 0.009, 0.15], [1.41, 0.314, 0.190, 0.210, 0.013, 0.20], [1.33 , 0.334 - u * 0.2, 0.200 - u * 0.2, 0.226, 0.018, 0.28]].slice(0, 6 - int(u * 20.0)),
				_ragged(0.055, lay[2]), {"seg": 66, "folds": 10.0, "phase": lay[2], "edge": rot * 0.55})


## A low flat-crowned hat with a brim as wide as his shoulders.
static func _black_hat(m, c: Color) -> void:
	m.set_skin_fn(func(_p: Vector3) -> Array: return _w({"Head": 1.0}))
	var base := Vector3(0, 1.752, -0.004)
	var tip := Basis(Vector3.RIGHT, deg_to_rad(-3.0)) * Basis(Vector3.BACK, deg_to_rad(3.0))
	var ring_of := func(y: float, rx: float, rz: float, curl: float) -> PackedVector3Array:
		var ring := PackedVector3Array()
		for i in 44:
			var a := TAU * i / 44.0
			var dy := curl * (0.55 * absf(cos(a)) - 0.25 * absf(sin(a)) + 0.10 * sin(a * 3.0 + 0.6))
			ring.append(base + tip * Vector3(cos(a) * rx, y + dy, sin(a) * rz))
		return ring
	var brim := []
	for r in [[0.010, 0.102, 0.122, 0.0], [0.009, 0.165, 0.185, 0.012], [0.008, 0.225, 0.245, 0.045], [0.006, 0.282, 0.300, 0.095],
			[0.0, 0.287, 0.305, 0.098], [-0.006, 0.281, 0.299, 0.095], [-0.004, 0.225, 0.245, 0.045], [-0.003, 0.165, 0.185, 0.012], [-0.003, 0.096, 0.114, 0.0]]:
		brim.append(ring_of.call(r[0], r[1], r[2], r[3]))
	for k in brim.size() - 1:
		var up := k < 3
		var cc := Vector3(0, base.y + (-1.0 if up else 1.0), 0)
		m.loft(m.tint(LE, c if up else (c * 2.2 if k < 5 else c * 0.7)), [brim[k], brim[k + 1]], true, false, false, true, PackedVector3Array([cc, cc]))
	var crown := []
	for r in [[0.0, 0.103], [0.05, 0.102], [0.11, 0.098], [0.155, 0.095], [0.172, 0.090], [0.176, 0.076], [0.168, 0.050], [0.160, 0.010]]:
		crown.append(ring_of.call(r[0], r[1], r[1] * 1.17, 0.0))
	m.loft(m.tint(LE, c * 1.1), crown, true, false, true)
	# the band, its buckle, one black feather
	var band := [ring_of.call(0.014, 0.1055, 0.1235, 0.0), ring_of.call(0.050, 0.1050, 0.1228, 0.0)]
	m.loft(m.tint(LE, Color(0.26, 0.055, 0.045)), band, false, false, false)
	_buckle(m, base + tip * Vector3(0.0, 0.032, 0.126), PI * 0.5, 0.050, 0.044, IRON * 1.2)
	var f0 := base + tip * Vector3(-0.098, 0.040, 0.030)
	m.tube(m.tint(LE, c * 1.3), [f0, f0 + Vector3(-0.045, 0.075, -0.060), f0 + Vector3(-0.060, 0.110, -0.170), f0 + Vector3(-0.040, 0.085, -0.270)], [0.007, 0.024, 0.020, 0.003], 6, true, true, true, Vector2(0.25, 1.2))


static func _witchfinder(m) -> void:
	var black := Color(0.115, 0.108, 0.105)
	var oxblood := Color(0.24, 0.050, 0.042)
	var steel := Color(0.52, 0.51, 0.50)
	_face(m)
	# a steel mask over the lower face, riveted, with a grille to breathe
	m.set_skin_fn(func(_p: Vector3) -> Array: return _w({"Head": 1.0}))
	var mask := []
	for r in [[1.680, 0.014, 0.014], [1.664, 0.018, 0.028], [1.642, 0.019, 0.034], [1.618, 0.019, 0.024], [1.594, 0.018, 0.014]]:
		var ring := _head_ring(r[0], r[1])
		ring[6].z += r[2]
		ring[5].z += r[2] * 0.35
		ring[7].z += r[2] * 0.35
		mask.append(ring)
	m.loft(m.tint(ST, steel), mask, true, false, false)
	for k in 5:
		var z: float = mask[2][6].z - 0.004 * absf(k - 2.0)
		m.box(m.tint(PL, Color(0.012, 0.01, 0.01)), Vector3((k - 2) * 0.0105, 1.640, z + 0.001), Vector3(0.0042, 0.030, 0.006))
	_scarf(m, oxblood)
	_black_hat(m, black)
	_legs(m, black * 1.1, Color(0.115, 0.085, 0.070))
	_coat_body(m, black, oxblood * 0.9, [1.33, 1.265, 1.20])
	# the coat: nearly to the ground, slit in front, lined dark red
	m.set_skin_fn(_coat_w)
	var coat := []
	for k in 9:
		var t := k / 8.0
		coat.append(_coat_row(lerpf(1.12, 0.20, t), 0.003 + 0.024 * t, 0.04 + 0.52 * t))
	_drape(m, LE, black, coat, _ragged(0.012, 2.0), {"seg": 76, "folds": 9.0, "trim": oxblood * 1.2, "edge": black * 1.7})
	var lining := []
	for k in 7:
		var t := k / 6.0
		lining.append(_coat_row(lerpf(1.08, 0.26, t), 0.003 + 0.022 * t, 0.06 + 0.54 * t, -0.012))
	_drape(m, CL, oxblood, lining, _ragged(0.010, 2.0), {"seg": 60, "folds": 9.0})
	# belts, needles, irons, the ledger of names
	m.set_skin_fn(_torso_w)
	_belt(m, func(_a: float) -> float: return 1.125, 0.034, 0.014, black * 1.7, PI * 0.5, 0.072)
	_belt(m, func(a: float) -> float: return 1.050 - 0.040 * cos(a), 0.020, 0.022, black * 1.4, PI * 0.5 - 0.42, 0.05)
	_sling(m, black * 1.6)
	_belt_bones(m, 1.0)
	_irons(m, 0.35, 1.045)
	_stakes(m, 0.95, 0.985)
	_belt_bones(m, -1.0)
	_vials(m, PI * 0.5 + 0.66, 1.035)
	var bk := _coat_point(0.93, PI - 0.25, 0.045)
	var bb := WK._out_basis(PI - 0.25) * Basis(Vector3.BACK, -0.08)
	m.box(m.tint(LE, oxblood * 0.8), bk, Vector3(0.140, 0.190, 0.050), bb)
	m.box(m.tint(CL, Color(0.62, 0.56, 0.43)), bk + bb * Vector3(-0.006, 0, 0), Vector3(0.140, 0.176, 0.036), bb)
	_sleeves(m, LE, black * 1.15, 0.0045)
	_vambraces(m, ST, steel * 0.62)
	m.tint(LE, black * 0.9)
	m.tint(ST, steel * 0.62)
	_knight_part(WK.gauntlets, m, ST)
	# a high collar and two heavy capes
	m.hang_fn(_cloak_w)
	_drape(m, LE, black * 0.85, [[1.50, 0.20, 0.13, 0.195, 0.0, 1.70], [1.38, 0.250, 0.15, 0.225, 0.006, 1.75], [1.20, 0.270, 0.17, 0.242, 0.012, 1.80], [1.0, 0.286, 0.19, 0.264, 0.018, 1.82],
			[0.78, 0.300, 0.20, 0.292, 0.023, 1.84], [0.52, 0.318, 0.22, 0.326, 0.029, 1.84], [0.27, 0.332, 0.24, 0.354, 0.033, 1.84]], _ragged(0.030, 5.0), {"seg": 48, "folds": 11.0, "edge": black * 1.6, "trim": black * 1.5})
	m.hang_fn(_cape_w)
	_drape(m, LE, black * 1.05, [[1.49, 0.240, 0.148, 0.160, 0.0, 0.0], [1.445, 0.278, 0.163, 0.177, 0.003, 0.05], [1.39, 0.302, 0.174, 0.190, 0.007, 0.14], [1.33, 0.318, 0.183, 0.200, 0.011, 0.24], [1.25, 0.332, 0.191, 0.210, 0.015, 0.36], [1.17, 0.344, 0.198, 0.220, 0.019, 0.48]],
			func(a: float) -> float: return 0.008 * sin(a * 7.0) - 0.05 * maxf(0.0, -sin(a)), {"seg": 72, "folds": 9.0, "phase": 1.3, "edge": oxblood * 1.3, "trim": oxblood * 1.2, "trim_r": 0.006})
	_drape(m, LE, black * 1.25, [[1.578, 0.118, 0.118, 0.130, 0.0, 0.0], [1.552, 0.168, 0.144, 0.156, 0.001, 0.04], [1.520, 0.224, 0.163, 0.176, 0.003, 0.08], [1.482, 0.272, 0.177, 0.192, 0.005, 0.12], [1.435, 0.306, 0.189, 0.206, 0.008, 0.18], [1.385, 0.324, 0.198, 0.217, 0.011, 0.25]],
			func(a: float) -> float: return 0.006 * sin(a * 9.0), {"seg": 66, "folds": 8.0, "phase": 0.4, "edge": oxblood * 1.3, "trim": oxblood * 1.2, "trim_r": 0.006})
	m.set_skin_fn(func(p: Vector3) -> Array: return _w({"spine_03": 0.7, "neck_01": 0.3}))
	_drape(m, LE, black * 1.1, [[1.560, 0.120, 0.118, 0.130, 0.0, 0.62], [1.605, 0.124, 0.124, 0.140, 0.0, 0.72], [1.665, 0.138, 0.136, 0.158, 0.002, 0.92]], func(_a: float) -> float: return 0.0, {"seg": 30, "edge": oxblood * 1.3, "trim": black * 1.6})
	# the seal: the red cross on iron, larger than any of his men's
	m.set_skin_fn(_torso_w)
	var seal := Vector3(0.0, 1.405, 0.208)
	for s: float in [1.0, -1.0]:
		_chain(m, [Vector3(0.095 * s, 1.545, 0.150), Vector3(0.060 * s, 1.47, 0.196), seal + Vector3(0.006 * s, 0.050, 0.0)], IRON * 1.3, 0.0085)
	_cross(m, Transform3D(Basis.IDENTITY, seal), 0.052, IRON * 1.3, ST)


# ------------------------------------------------------------------ what they hold

## A bell's clapper torn off its hinge: an iron shaft, an eye at the bottom, the ball at the top. Grip at the
## origin, the head along +Y (like the maces).
static func clapper(mats: Dictionary) -> Node3D:
	var m = start(mats, false)
	var c := IRON * 1.25
	m.tube(m.tint(ST, c), [Vector3(0, -0.17, 0), Vector3(0, 0.10, 0), Vector3(0.004, 0.45, 0), Vector3(0, 0.70, 0)], [0.017, 0.018, 0.021, 0.027], 9, true, true, true)
	var eye := []
	var er := []
	for j in 13:
		var t := TAU * j / 12.0
		eye.append(Vector3(cos(t) * 0.042, -0.205 + sin(t) * 0.042, 0))
		er.append(0.012)
	m.tube(m.tint(ST, c * 0.85), eye, er, 7, true)
	for k in 6:
		_coil(m, LE, WOOD * 0.9, -0.09 + 0.035 * k, 0.022, 0.022, 0.022, 0.009, 0.0, 0.004, 12, 5, 0.1)
	m.lathe(m.tint(ST, c * 1.1), Transform3D(Basis.IDENTITY, Vector3(0, 0.78, 0)), [[0.026, -0.115], [0.062, -0.085], [0.092, -0.030], [0.096, 0.020], [0.076, 0.070], [0.046, 0.095], [0.036, 0.135], [0.0, 0.142]], 18, true, false)
	m.lathe(m.tint(ST, c * 1.5), Transform3D(Basis.IDENTITY, Vector3(0, 0.78, 0)), [[0.0965, -0.022], [0.101, -0.004], [0.0975, 0.014]], 18, true, false)
	return _scene("WH_clapper", m, false)


## An iron buckler: a dished plate, a heavy boss, scarred. Grip at the origin, face along -X.
static func buckler(mats: Dictionary) -> Node3D:
	var m = start(mats, false)
	var xf := Transform3D(WK.SHIELD_BASIS, WK.SHIELD_BASIS * Vector3(0, 0, 0.050)) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	var plate := Color(0.36, 0.35, 0.345)
	m.lathe(m.tint(ST, plate), xf, [[0.198, -0.012], [0.192, 0.002], [0.170, 0.006], [0.120, 0.014], [0.080, 0.018]], 36, true, false)
	m.lathe(m.tint(LE, WOOD * 0.6), xf, [[0.194, -0.014], [0.120, 0.004], [0.070, 0.008]], 28, true, false)
	m.lathe(m.tint(ST, plate * 1.25), xf, [[0.205, -0.014], [0.208, -0.004], [0.202, 0.007], [0.186, 0.010], [0.182, 0.002]], 36, true, false)
	m.lathe(m.tint(ST, plate * 1.15), xf, [[0.088, 0.015], [0.086, 0.022], [0.070, 0.027], [0.066, 0.046], [0.050, 0.066], [0.022, 0.078], [0.0, 0.080]], 26, true, false)
	for i in 8:
		var a := TAU * i / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		# ribs from boss to rim, and rivets
		m.tube(m.tint(ST, plate * 0.85), [xf * (out * 0.084 + Vector3(0, 0.019, 0)), xf * (out * 0.135 + Vector3(0, 0.014, 0)), xf * (out * 0.188 + Vector3(0, 0.007, 0))], [0.009, 0.007, 0.009], 5, false)
		m.sphere(m.tint(ST, plate * 1.5), xf * (out * 0.193 + Vector3(0, 0.011, 0)), 0.0065, 5, 3)
		m.sphere(m.tint(ST, plate * 1.5), xf * (Basis(Vector3.UP, PI / 8.0) * out * 0.079 + Vector3(0, 0.024, 0)), 0.0055, 5, 3)
	m.box(m.tint(LE, WOOD * 0.8), Vector3.ZERO, Vector3(0.028, 0.15, 0.026), WK.SHIELD_BASIS * Basis(Vector3.BACK, PI * 0.5))
	return _scene("WH_buckler", m, false)


## A heavy steel-bowed crossbow. Same hold as BD_crossbow.scn: grip at the origin, shoots along -Z.
static func crossbow(mats: Dictionary) -> Node3D:
	var m = start(mats, false)
	var wood := Color(0.235, 0.165, 0.115)
	var rings := []
	for r in [[0.215, 0.022, -0.020, 0.070], [0.190, 0.027, -0.022, 0.078], [0.130, 0.027, 0.004, 0.084], [0.060, 0.021, 0.028, 0.079], [-0.060, 0.025, 0.022, 0.079],
			[-0.150, 0.026, 0.020, 0.079], [-0.260, 0.023, 0.030, 0.077], [-0.350, 0.026, 0.026, 0.079], [-0.398, 0.024, 0.032, 0.078]]:
		var ring := PackedVector3Array()
		for k in 10:
			var q := WK._se(TAU * k / 10, r[1], (r[3] - r[2]) * 0.5, (r[3] - r[2]) * 0.5, 4.5)
			ring.append(Vector3(q.x, (r[2] + r[3]) * 0.5 + q.y, r[0]))
		rings.append(ring)
	m.loft(m.tint(LE, wood), rings, true, true, true)
	# iron cheek plates over the lock
	for s: float in [1.0, -1.0]:
		m.box(m.tint(ST, IRON * 0.8), Vector3(0.026 * s, 0.054, -0.095), Vector3(0.005, 0.034, 0.130))
		for z in [-0.045, -0.145]:
			m.sphere(m.tint(ST, IRON * 1.2), Vector3(0.029 * s, 0.054, z), 0.006, 5, 3)
	m.box(m.tint(LE, wood * 0.8), Vector3(0, -0.006, 0.012), Vector3(0.028, 0.096, 0.036), Basis(Vector3.RIGHT, -0.22))
	m.tube(m.tint(ST, IRON), [Vector3(0, 0.030, -0.038), Vector3(0, -0.012, -0.060), Vector3(0, -0.050, -0.040), Vector3(0, -0.052, 0.0)], [0.005, 0.005, 0.005, 0.004], 5, true, true, true)
	# the steel bow, thick in the middle, lashed on with cord
	var pts := [Vector3(0.0, 0.052, -0.362), Vector3(0.10, 0.052, -0.366), Vector3(0.20, 0.053, -0.340), Vector3(0.275, 0.055, -0.290), Vector3(0.310, 0.056, -0.250)]
	for s: float in [1.0, -1.0]:
		var limb := []
		var rr := [0.021, 0.019, 0.016, 0.012, 0.010]
		for p: Vector3 in pts:
			limb.append(Vector3(p.x * s, p.y, p.z))
		m.tube(m.tint(ST, IRON * 0.95), limb, rr, 8, true, false, true, Vector2(0.55, 1.1), Vector3.UP)
		var end: Vector3 = limb[4]
		m.sphere(m.tint(ST, IRON * 1.1), end, 0.013, 6, 4)
		m.tube(m.tint(CL, Color(0.62, 0.54, 0.40)), [end + Vector3(0, 0.004, 0.006), Vector3(0.010 * s, 0.085, -0.094)], [0.0036, 0.0036], 5, true)
		for k in 3:
			var x := (0.030 + k * 0.011) * s
			var loop := []
			var lr := []
			for j in 9:
				var t := TAU * j / 8.0
				loop.append(Vector3(x * 0.7 + cos(t) * 0.004, 0.054 + sin(t) * 0.034, -0.350 + cos(t) * 0.030))
				lr.append(0.0052)
			m.tube(m.tint(CL, Color(0.48, 0.40, 0.27)), loop, lr, 5, true)
	m.lathe(m.tint(LE, Color(0.62, 0.56, 0.44)), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.078, -0.096)), [[0.013, -0.014], [0.013, 0.014]], 10, false)
	# the stirrup, a bolt in the groove, a goat's-foot lever along the side
	m.tube(m.tint(ST, IRON), [Vector3(0.024, 0.054, -0.385), Vector3(0.050, 0.054, -0.425), Vector3(0.046, 0.054, -0.470), Vector3(0, 0.054, -0.486), Vector3(-0.046, 0.054, -0.470), Vector3(-0.050, 0.054, -0.425), Vector3(-0.024, 0.054, -0.385)],
			[0.006, 0.006, 0.006, 0.0065, 0.006, 0.006, 0.006], 6, true)
	m.tube(m.tint(LE, WOOD * 1.3), [Vector3(0, 0.088, -0.100), Vector3(0, 0.088, -0.385)], [0.0055, 0.0055], 6, true)
	m.lathe(m.tint(ST, IRON * 1.2), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.088, -0.380)), [[0.0065, 0.0], [0.011, 0.014], [0.0, 0.052]], 4, false)
	for s: float in [1.0, -1.0]:
		m.quad(m.tint(CL, RED), Vector3(0, 0.091, -0.104), Vector3(0.017 * s, 0.099, -0.098), Vector3(0.015 * s, 0.098, -0.146), Vector3(0, 0.091, -0.156), Vector3(0, 0.05, -0.12))
	m.tube(m.tint(ST, IRON * 0.9), [Vector3(0.036, 0.040, 0.14), Vector3(0.036, 0.050, 0.02), Vector3(0.036, 0.062, -0.17)], [0.0065, 0.0065, 0.005], 5, true, true, true)
	return _scene("WH_crossbow", m, false)
