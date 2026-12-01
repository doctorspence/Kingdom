extends RefCounted
## The Hollow Templar: a White Knight long dead. Bare bones on the mannequin's skeleton (UAL1, so every
## animation works), wearing what is left of the Order's kit, drawn from the owner's White Knight
## sheet exactly as white_knight.gd draws it: the bucket helm with its cross slit, the steel
## pauldrons, the mail coif, the belt, and the ivory tabard with its red cross, torn away below
## the chest so the ribs show. Everything is tarnished (tinted darker and rougher).
## No story is told here: nothing says why he stands (WORLD_BIBLE.md keeps the crypt's lore open).
## One skinned mesh, baked by tools/build_wk_skeleton.gd into WK_skeleton.scn.

const WK := preload("res://assets/characters/white_knight/white_knight.gd")
const WMesh := preload("res://assets/characters/white_knight/wk_mesh.gd")

const NAME := "WK_skeleton"
const DIR := "res://assets/characters/white_knight/"

## The kit's own materials, worn: [tint, roughness].
const WORN := {
	"wk_cloth": [Color(0.96, 0.93, 0.86), 0.97],
	"wk_helm": [Color(0.9, 0.88, 0.86), 0.62],
	"wk_metal": [Color(0.85, 0.83, 0.8), 0.65],
	"wk_leather": [Color(0.75, 0.7, 0.66), 0.9],
	"wk_mail": [Color(0.62, 0.6, 0.58), 0.7],
}

static var _bone: StandardMaterial3D
static var _glow: StandardMaterial3D


static func bone_mat() -> StandardMaterial3D:
	if _bone == null:
		_bone = StandardMaterial3D.new()
		_bone.resource_name = "wks_bone"
		_bone.albedo_color = Color(0.86, 0.8, 0.66)
		_bone.vertex_color_use_as_albedo = true
		_bone.roughness = 0.88
		_bone.metallic_specular = 0.25
	return _bone


static func glow_mat() -> StandardMaterial3D:
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.resource_name = "wks_glow"
		_glow.albedo_color = Color(0.1, 0.75, 0.25)
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.emission_enabled = true
		_glow.emission = Color(0.2, 1.0, 0.4)
		_glow.emission_energy_multiplier = 1.2
	return _glow


# ------------------------------------------------------------------ bone shapes

## An ellipsoid (radii r) at c, turned by rot.
static func _blob(m, mat: Material, c: Vector3, r: Vector3, rot := Basis.IDENTITY, seg := 8, rings := 5) -> void:
	var prof: Array = []
	for i in rings + 1:
		var a := PI * i / rings
		prof.append([maxf(sin(a), 0.0001), -cos(a)])
	m.lathe(mat, Transform3D(rot * Basis.from_scale(r), c), prof, seg, true, false)


## A long bone from a to b, thicker at the ends, with a knob at each.
static func _long(m, mat: Material, a: Vector3, b: Vector3, r: float, knob := 1.5) -> void:
	m.tube(mat, [a, a.lerp(b, 0.5), b], [r * 1.25, r * 0.8, r * 1.2], 6, true, true, true)
	_blob(m, mat, a, Vector3.ONE * r * knob)
	_blob(m, mat, b, Vector3.ONE * r * knob)


static func _thin(m, mat: Material, a: Vector3, b: Vector3, r0: float, r1: float) -> void:
	m.tube(mat, [a, b], [r0, r1], 5, true, true, true)


# ------------------------------------------------------------------ the skeleton

const CAGE := [[1.18, 0.12, 0.085, 0.115], [1.26, 0.136, 0.1, 0.124], [1.34, 0.142, 0.108, 0.128],
		[1.42, 0.128, 0.098, 0.12], [1.48, 0.09, 0.07, 0.095]]
const SPINE_Z := -0.095


static func spine(m, mat: Material) -> void:
	m.set_bones([WK.seg("pelvis", "spine_01"), WK.seg("spine_01", "spine_02"), WK.seg("spine_02", "spine_03"),
			WK.seg("spine_03", "neck_01"), WK.seg("neck_01", "Head")], 4.0, 2)
	var y := 0.99
	var i := 0
	while y < 1.66:
		var z := SPINE_Z if y < 1.5 else lerpf(SPINE_Z, -0.02, (y - 1.5) / 0.16)
		var sc := 1.0 if y < 1.5 else 0.7
		_blob(m, mat, Vector3(0, y, z), Vector3(0.026, 0.017, 0.021) * sc)
		m.box(mat, Vector3(0, y - 0.004, z - 0.026 * sc), Vector3(0.008, 0.02, 0.026) * sc)
		y += 0.034
		i += 1
	# the skull's neck end: a plain ball where the head bone is (the helm covers the rest)
	_blob(m, mat, Vector3(0, 1.7, 0.0), Vector3(0.05, 0.05, 0.06))


static func ribcage(m, mat: Material) -> void:
	m.set_bones([WK.seg("spine_01", "spine_02"), WK.seg("spine_02", "spine_03"), WK.seg("spine_03", "neck_01")], 3.0, 2)
	for k in 9:
		var y0 := 1.465 - k * 0.03
		for s in [1.0, -1.0]:
			var pts: Array = []
			var radii: Array = []
			for j in 9:
				var t := j / 8.0
				var y := y0 - 0.032 * t
				var d: Array = WK._key(CAGE, y)
				var a := lerpf(-PI / 2 + 0.2, PI / 2 - 0.13, t)
				if s < 0.0:
					a = PI - a
				var q: Vector2 = WK._se(a, d[0], d[1], d[2], 2.4)
				pts.append(Vector3(q.x, y, q.y))
				radii.append(lerpf(0.0095, 0.0075, t))
			m.tube(mat, pts, radii, 5, true, true, true)
			_thin(m, mat, Vector3(0, y0, SPINE_Z), pts[0], 0.007, 0.008)
	# the breastbone
	m.box(mat, Vector3(0, 1.468, 0.082), Vector3(0.06, 0.07, 0.014))
	m.box(mat, Vector3(0, 1.375, 0.1), Vector3(0.032, 0.18, 0.012))
	m.box(mat, Vector3(0, 1.265, 0.1), Vector3(0.016, 0.034, 0.01))
	# collarbones and shoulder blades
	for s in [1.0, -1.0]:
		m.set_bones([WK.seg(WK.sd("clavicle", s), WK.sd("upperarm", s)), WK.seg("spine_03", "neck_01")], 3.0, 2)
		_long(m, mat, Vector3(0.02 * s, 1.47, 0.06), WK.bp(WK.sd("upperarm", s)) + Vector3(-0.01 * s, 0.01, 0.01), 0.011)
		_blob(m, mat, Vector3(0.1 * s, 1.37, -0.13), Vector3(0.07, 0.085, 0.009), Basis(Vector3.UP, 0.25 * s))


static func pelvis(m, mat: Material) -> void:
	var segs: Array = [WK.seg("pelvis", "spine_01")]
	for s in [1.0, -1.0]:
		segs.append(WK.seg(WK.sd("thigh", s), WK.sd("calf", s)))
	m.set_bones(segs, 4.0, 2)
	_blob(m, mat, Vector3(0, 0.99, -0.085), Vector3(0.05, 0.06, 0.026))
	for s in [1.0, -1.0]:
		_blob(m, mat, Vector3(0.095 * s, 1.0, -0.03), Vector3(0.072, 0.062, 0.02), Basis(Vector3.UP, 0.6 * s))
		_blob(m, mat, Vector3(0.045 * s, 0.9, 0.05), Vector3(0.026, 0.045, 0.016))
		_blob(m, mat, WK.bp(WK.sd("thigh", s)) + Vector3(0.0, 0.0, 0.0), Vector3(0.04, 0.04, 0.04))
	m.box(mat, Vector3(0, 0.86, 0.06), Vector3(0.05, 0.02, 0.016))


static func arms(m, mat: Material) -> void:
	for s in [1.0, -1.0]:
		var sh := WK.bp(WK.sd("upperarm", s))
		var el := WK.bp(WK.sd("lowerarm", s))
		var wr := WK.bp(WK.sd("hand", s))
		m.set_bones([WK.seg(WK.sd("upperarm", s), WK.sd("lowerarm", s)), WK.seg(WK.sd("clavicle", s), WK.sd("upperarm", s))], 4.0, 1)
		_long(m, mat, sh, el, 0.016, 1.7)
		m.set_bones([WK.seg(WK.sd("lowerarm", s), WK.sd("hand", s)), WK.seg(WK.sd("upperarm", s), WK.sd("lowerarm", s))], 4.0, 1)
		# the two forearm bones, side by side
		_thin(m, mat, el + Vector3(0.0, 0.0, 0.014), wr + Vector3(0.0, 0.0, 0.012), 0.011, 0.01)
		_thin(m, mat, el + Vector3(0.0, 0.0, -0.014), wr + Vector3(0.0, 0.0, -0.008), 0.01, 0.012)
		m.set_bones([WK.seg(WK.sd("hand", s), WK.sd("middle_01", s))], 4.0, 1)
		_blob(m, mat, wr + Vector3(0.025 * s, 0.0, -0.01), Vector3(0.03, 0.02, 0.045))
		for fg in ["index", "middle", "ring", "pinky"]:
			var p1 := WK.bp(WK.sd(fg + "_01", s))
			_thin(m, mat, wr + Vector3(0.03 * s, 0.0, (p1.z - wr.z) * 0.8), p1, 0.007, 0.006)
		_thin(m, mat, wr + Vector3(0.01 * s, -0.01, 0.0), WK.bp(WK.sd("thumb_01", s)), 0.008, 0.007)
		for fg in ["index", "middle", "ring", "pinky", "thumb"]:
			var names: Array = []
			for k in ["01", "02", "03", "04_leaf"]:
				names.append(WK.sd("%s_%s" % [fg, k], s))
			for k in 3:
				var a := WK.bp(names[k])
				var b := WK.bp(names[k + 1])
				m.set_bones([[WK.bi(names[k]), a, b]], 4.0, 1)
				_thin(m, mat, a, b, 0.0058 - 0.0006 * k, 0.0048 - 0.0006 * k)


static func legs(m, mat: Material) -> void:
	for s in [1.0, -1.0]:
		var hip := WK.bp(WK.sd("thigh", s))
		var kn := WK.bp(WK.sd("calf", s))
		var an := WK.bp(WK.sd("foot", s))
		m.set_bones([WK.seg(WK.sd("thigh", s), WK.sd("calf", s)), WK.seg("pelvis", "spine_01")], 4.0, 1)
		_long(m, mat, hip + Vector3(-0.01 * s, -0.02, 0.0), kn + Vector3(0.0, 0.0, 0.0), 0.021, 1.6)
		m.set_bones([WK.seg(WK.sd("calf", s), WK.sd("foot", s)), WK.seg(WK.sd("thigh", s), WK.sd("calf", s))], 4.0, 1)
		_blob(m, mat, kn + Vector3(0.0, 0.012, 0.04), Vector3(0.028, 0.03, 0.014))   # the kneecap
		_long(m, mat, kn + Vector3(0.0, -0.02, 0.004), an + Vector3(0.0, 0.03, 0.0), 0.017, 1.5)
		_thin(m, mat, kn + Vector3(0.03 * s, -0.03, -0.012), an + Vector3(0.036 * s, 0.03, -0.012), 0.008, 0.01)
		# the foot
		m.set_bones([WK.seg(WK.sd("foot", s), WK.sd("ball", s))], 4.0, 1)
		_blob(m, mat, an + Vector3(0.0, -0.01, -0.012), Vector3(0.036, 0.03, 0.04))
		_blob(m, mat, an + Vector3(0.0, -0.045, -0.035), Vector3(0.028, 0.025, 0.04))
		var x := an.x
		for i in 5:
			var dx := (i - 2.0) * 0.015
			_thin(m, mat, Vector3(x + dx * 0.6, 0.05, 0.0), Vector3(x + dx * 1.3, 0.022, 0.118), 0.008, 0.007)
		m.set_bones([WK.seg(WK.sd("ball", s), WK.sd("ball_leaf", s))], 4.0, 1)
		for i in 5:
			var dx2 := (i - 2.0) * 0.015
			_thin(m, mat, Vector3(x + dx2 * 1.3, 0.02, 0.12), Vector3(x + dx2 * 1.5, 0.014, 0.17 - 0.006 * absf(i - 2.0)), 0.006, 0.0045)


# ------------------------------------------------------------------ what is left of the kit

## The kit's mail coif and a rust-brown stain of it at the neck only.
static func kit(m) -> void:
	WK.coif(m)
	WK.helm(m)
	WK.pauldrons(m)
	WK.belts(m)
	# one vambrace, on the left forearm only (the right is bare bone)
	var metal := WK.mat("wk_metal")
	var s := 1.0
	var la := WK.sd("lowerarm", s)
	var hd := WK.sd("hand", s)
	m.set_bones([WK.seg(la, hd)], 4.0, 1)
	var rv := func(t: float) -> float: return lerpf(0.072, 0.062, (t - 0.55) / 0.38)
	WK._limb_tube(m, metal, WK.ARM, s, 0.55, 0.93, rv, 14, 6)
	for t in [0.55, 0.915]:
		WK._limb_tube(m, metal, WK.ARM, s, t, t + 0.016, func(tt: float) -> float: return rv.call(tt) + 0.0035, 14, 1)


## The green glow in the helm's cross-shaped slit (the great helm's black slit, lit from inside).
static func glow(m) -> void:
	m.set_bones([[WK.bi("Head"), WK.bp("Head"), Vector3(0, 1.84, 0)]], 4.0, 1)
	var g := glow_mat()
	m.box(g, Vector3(0, 1.772, 0.1385), Vector3(0.011, 0.2, 0.006))
	m.box(g, Vector3(0, 1.752, 0.1385), Vector3(0.07, 0.011, 0.006))


## The tabard: the chest with its red cross and the skirt with its stripes, as on the sheet; the
## belly is gone, so the ribs show between the chest and the belt.
static func tabard_torn(m) -> void:
	var cloth := WK.mat("wk_cloth")
	m.set_bones([WK.seg("spine_02", "spine_03"), WK.seg("spine_03", "neck_01"), WK.seg("clavicle_l", "upperarm_l"), WK.seg("clavicle_r", "upperarm_r")], 4.0, 2)
	var n := 32
	var front: Array = []
	var back: Array = []
	for y in [1.4, 1.43, 1.47, 1.53]:
		front.append(WK._ring_at(y, WK._cloth(y), n, 2.4, 3, 14))
	for y in [1.27, 1.32, 1.37, 1.42, 1.47, 1.53]:
		back.append(WK._ring_at(y, WK._cloth(y), n, 2.4, 19, 30))
	m.loft(cloth, front, true, false, false, false)
	m.loft(cloth, back, true, false, false, false)
	var hem := func(a: float, k: int) -> float: return WK._tab_hem(a, k) - 0.05 * absf(sin(k * 1.7)) - 0.09 * float(k % 5 == 2)
	var dims := func(y: float) -> Array: return WK._cloth(y)
	for side in [1.0, -1.0]:
		var c := 0.0 if side > 0.0 else PI
		WK._skirt(m, cloth, side, 1.2, hem, [c - PI / 2 + 0.015, c + PI / 2 - 0.015], [c - PI / 2 + 0.11, c + PI / 2 - 0.11], dims, 0.0, 0.012, 14, 30)
	# the hood and capelet round the shoulders
	m.set_bones([WK.seg("spine_03", "neck_01"), WK.seg("neck_01", "Head"), WK.seg("clavicle_l", "upperarm_l"), WK.seg("clavicle_r", "upperarm_r")], 3.0, 2)
	var cape: Array = []
	for lv in [[1.6, 0.118, 0.12, 0.13], [1.56, 0.17, 0.145, 0.16], [1.51, 0.205, 0.16, 0.19], [1.46, 0.218, 0.168, 0.2]]:
		cape.append(WK._ring_at(lv[0], [lv[1], lv[2], lv[3]], 28, 2.3))
	m.loft(cloth, cape, true, false, false)


# ------------------------------------------------------------------ the whole thing

static func _worn(n: String) -> StandardMaterial3D:
	var mt: StandardMaterial3D = WK.make_mat(n)
	mt.resource_name = "wks_" + n.trim_prefix("wk_")
	mt.albedo_color = WORN[n][0]
	mt.roughness = WORN[n][1]
	return mt


static func build() -> Node3D:
	var saved: Dictionary = WK._mats.duplicate()
	for n in WORN:
		WK._mats[n] = _worn(n)
	var m := WMesh.new()
	m.pose = WK.sheet_pose()
	var bone := bone_mat()
	var noise := FastNoiseLite.new()
	noise.frequency = 22.0
	m.color_fns[bone] = func(p: Vector3) -> Color:
		var v := 0.82 + 0.18 * noise.get_noise_3dv(p * 4.0)
		var grime := 0.12 * clampf(1.0 - p.y, 0.0, 1.0)   # dirtier near the feet
		return Color(v - grime, v - grime * 1.2, v - grime * 2.0)
	spine(m, bone)
	ribcage(m, bone)
	pelvis(m, bone)
	arms(m, bone)
	legs(m, bone)
	kit(m)
	tabard_torn(m)
	glow(m)
	m.prepare()
	var maps: Dictionary = WK._depth_maps(m)
	for n in WK.PROJECTED:
		m.uv_fns[WK.mat(n)] = func(_rest: Array, posed: Array, _nr: Vector3, np_: Vector3) -> Array: return WK._proj_uv(maps, posed, np_)
	m.uv_fns[WK.mat("wk_helm")] = func(rest: Array, _posed: Array, nr: Vector3, _np: Vector3) -> Array: return WK._helm_tri_uv(rest, nr)
	for n in WK.TILE:
		var tile: float = WK.TILE[n]
		m.uv_fns[WK.mat(n)] = func(rest: Array, _posed: Array, nr: Vector3, _np: Vector3) -> Array: return WK._box_uv(rest, nr, tile)
	var root := Node3D.new()
	root.name = NAME
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = m.finish()
	mi.skin = WK.make_skin()
	root.add_child(mi)
	root.set_meta("triangles", m.triangle_count())
	WK._mats = saved
	return root
