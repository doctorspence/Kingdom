extends RefCounted
## What the Ashen Chapter's witch hunters wear over the White Knight's kit: a long dark cloak
## and a tall, wide-brimmed hat jammed down over the great helm (owner, 2026-12-20: White
## Knights, "but like hard and evil"). Same skeleton and rest pose as white_knight.gd; put on by
## witch_hunter_model.gd. Baked to WH_hunter_gear.scn by tools/build_witch_hunter_gear.gd.

const WK := preload("res://assets/characters/white_knight/white_knight.gd")
const WMesh := preload("res://assets/characters/white_knight/wk_mesh.gd")
const NAME := "WH_hunter_gear"
const TEX := "res://assets/equipment/Materials/tex/"

## name: [texture, colour, roughness, metallic, size of one tile in metres]
const MATS := {
	"wh_cloak": ["cloth", Color(0.115, 0.095, 0.085), 0.95, 0.0, 0.3],
	"wh_hat": ["leather", Color(0.24, 0.19, 0.155), 0.9, 0.0, 0.4],
	"wh_band": ["leather", Color(0.30, 0.075, 0.06), 0.8, 0.0, 0.3],
}
## Where the hat sits: just over the helm's eye slits, tipped a little forward.
const HAT_Y := 1.845
const HAT_TIP := 5.0


static func make_mat(n: String) -> StandardMaterial3D:
	var d: Array = MATS[n]
	var m := StandardMaterial3D.new()
	m.resource_name = n
	m.albedo_color = d[1]
	m.albedo_texture = load(TEX + d[0] + "_color.png")
	m.normal_enabled = true
	m.normal_texture = load(TEX + d[0] + "_normal.png")
	m.roughness = d[2]
	m.metallic = d[3]
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func build() -> Node3D:
	var m := WMesh.new()
	var mats := {}
	for n: String in MATS:
		mats[n] = make_mat(n)
		var tile: float = MATS[n][4]
		m.uv_fns[mats[n]] = func(rest: Array, _p: Array, nr: Vector3, _np: Vector3) -> Array: return WK._box_uv(rest, nr, tile)
		m.color_fns[mats[n]] = _shade
	_cloak(m, mats.wh_cloak)
	_hat(m, mats)
	var root := Node3D.new()
	root.name = NAME
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = m.finish()
	mi.skin = WK.make_skin()
	root.add_child(mi)
	root.set_meta("triangles", m.triangle_count())
	return root


## Mud and ash up the cloak's hem, dust on top of the hat.
static func _shade(p: Vector3) -> Color:
	var mud := 1.0 - smoothstep(0.28, 0.75, p.y + 0.05 * sin(p.x * 31.0))
	var c := Color(1, 1, 1).lerp(Color(1.7, 1.55, 1.35), mud * 0.7)
	return c * (1.0 + 0.12 * sin(p.x * 23.0 + p.y * 9.0) * cos(p.z * 19.0))


# ------------------------------------------------------------------ cloak

const FOLDS := 26

## Round the back from shoulder to shoulder, over the tabard and down to the calves, with a
## standing collar. rows: [height, extra room over the tabard, opening half angle from the back, fold depth]
static func _cloak(m, cloth: Material) -> void:
	m.set_skin_fn(_cloak_weights)
	var rows := [[1.60, 0.0, 1.95, 0.0], [1.545, 0.0, 1.95, 0.004], [1.48, 0.030, 1.75, 0.006], [1.38, 0.040, 1.62, 0.010],
			[1.25, 0.046, 1.60, 0.014], [1.08, 0.056, 1.62, 0.018], [0.90, 0.066, 1.66, 0.022], [0.70, 0.078, 1.70, 0.026],
			[0.50, 0.090, 1.74, 0.030], [0.32, 0.100, 1.76, 0.034]]
	var rings: Array = []
	for k in rows.size():
		var r: Array = rows[k]
		var y: float = r[0]
		var dims: Array
		if k == 0:
			dims = [0.135, 0.13, 0.165]
		elif k == 1:
			dims = [0.140, 0.13, 0.185]
		else:
			var c := WK._cloth(maxf(y, 0.55))
			dims = [c[0] + r[1], c[1] + r[1], c[2] + r[1]]
		var ring := PackedVector3Array()
		for i in FOLDS * 2 + 1:
			var t := float(i) / (FOLDS * 2) * 2.0 - 1.0
			var a: float = -PI * 0.5 + t * r[2]
			var q := WK._se(a, dims[0], dims[1], dims[2], 2.2)
			var out := Vector2(cos(a), sin(a))
			q += out * r[3] * (sin(t * 21.0 + 0.5 * sin(t * 5.0)) + 0.35 * sin(t * 47.0))
			var py := y
			if k == rows.size() - 1:
				py += 0.035 * sin(t * 17.0) + 0.022 * sin(t * 41.0 + 1.0)   # a torn, uneven hem
			ring.append(Vector3(q.x, py, q.y))
		rings.append(ring)
	var cents := PackedVector3Array()
	for r in rows:
		cents.append(Vector3(0, r[0], 0))
	m.loft(cloth, rings, true, false, false, false, cents)


## Hangs from the shoulders; below the hips it swings a little with each leg.
static func _cloak_weights(p: Vector3) -> Array:
	var b := WK.bi
	if p.y > 1.42:
		return WMesh.pack([[b.call("spine_03"), 1.0]])
	if p.y > 1.18:
		var t := (p.y - 1.18) / 0.24
		return WMesh.pack([[b.call("spine_03"), t], [b.call("spine_02"), 1.0 - t]])
	if p.y > 1.0:
		var t := (p.y - 1.0) / 0.18
		return WMesh.pack([[b.call("spine_02"), t], [b.call("pelvis"), 1.0 - t]])
	var legs := clampf((1.0 - p.y) / 0.5, 0.0, 1.0) * 0.6
	var left := clampf(0.5 + p.x / 0.24, 0.0, 1.0)
	return WMesh.pack([[b.call("pelvis"), 1.0 - legs], [b.call("thigh_l"), legs * left], [b.call("thigh_r"), legs * (1.0 - left)]])


# ------------------------------------------------------------------ hat

static func _hat_ring(y: float, rx: float, rz: float, n: int, droop := 0.0) -> PackedVector3Array:
	var tip := Basis(Vector3.RIGHT, deg_to_rad(HAT_TIP))
	var ring := PackedVector3Array()
	for i in n:
		var a := TAU * i / n
		# the brim sags, most at the front and back, and is a little out of true
		var dy := droop * (0.40 * sin(a) * sin(a) + 0.10 * cos(a) * cos(a) + 0.16 * sin(a * 3.0 + 0.6))
		ring.append(Vector3(0, HAT_Y, 0) + tip * Vector3(cos(a) * rx, y - dy, sin(a) * rz + 0.003))
	return ring


static func _hat(m, mats: Dictionary) -> void:
	m.set_bones([[WK.bi("Head"), WK.bp("Head"), Vector3(0, 1.84, 0)]], 4.0, 1)
	var n := 32
	var felt: Material = mats.wh_hat
	# brim: top, rim and underside
	var brim: Array = []
	for r in [[0.006, 0.122, 0.140, 0.0], [0.005, 0.19, 0.205, 0.035], [0.004, 0.245, 0.262, 0.075], [-0.003, 0.250, 0.267, 0.078],
			[-0.010, 0.245, 0.262, 0.075], [-0.009, 0.19, 0.205, 0.035], [-0.008, 0.118, 0.136, 0.0]]:
		brim.append(_hat_ring(r[0], r[1], r[2], n, r[3]))
	for k in brim.size() - 1:
		var up := k < 3
		var inside := PackedVector3Array([Vector3(0, HAT_Y + (-1.0 if up else 1.0), 0), Vector3(0, HAT_Y + (-1.0 if up else 1.0), 0)])
		m.loft(felt, [brim[k], brim[k + 1]], true, false, false, true, inside)
	# crown: tall, narrowing, with a crushed top
	var crown: Array = []
	for r in [[0.0, 0.122, 0.140, 0.0], [0.05, 0.119, 0.136, 0.0], [0.12, 0.111, 0.125, 0.004], [0.19, 0.103, 0.114, 0.010],
			[0.242, 0.097, 0.106, 0.016], [0.253, 0.088, 0.096, 0.018], [0.247, 0.05, 0.056, 0.018]]:
		# straight-sided, knocked a little back and to one side
		var ring := _hat_ring(r[0], r[1], r[2], n)
		for i in n:
			ring[i] += Vector3(0.7, 0.35 * sin(TAU * i / n + 0.8), -1.4) * r[3]
		crown.append(ring)
	var low := PackedVector3Array()
	for r in crown:
		low.append(Vector3(0, HAT_Y - 0.1, 0))   # the shading sees every ring from below
	m.loft(felt, crown, true, false, false, true, low)
	m._cap(felt, crown[crown.size() - 1], Vector3(0, HAT_Y, 0))
	# the band: a strip of old red leather
	m.loft(mats.wh_band, [_hat_ring(0.006, 0.126, 0.144, n), _hat_ring(0.040, 0.1255, 0.1425, n)], true, false, false)
