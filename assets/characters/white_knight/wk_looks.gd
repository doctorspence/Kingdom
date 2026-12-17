extends RefCounted
## The White Knights' other looks, after the owner's armor sheet (2026-12-15), so a squad isn't
## copies of one man. Each wears the parts of white_knight.gd it shares (mail, tabard, pauldrons,
## gauntlets), often in other materials (WK.remap), plus its own helm, plate, quilting or cloth from
## here. Built by tools/build_wk_looks.gd into WK_<look>.scn; who wears what, with which weapon, is
## in data/enemies/looks/ (see EnemyLook).
##
##   plate       full polished harness and visored helm, no cloth
##   brigandine  riveted red coat of plates, hound-nosed bascinet, plate arms and legs
##   checker     plate with the Order's white half-skirt, checkered edge and checkered shoulder
##   brown       nasal helm over mail, dark brown surcoat with a white cross
##   sergeant    mail hood, quilted coat over a red-and-ivory skirt
##   kettle      wide-brimmed iron hat, red-and-ivory tabard, quilted sleeves, one pauldron
##   mantle      mail from crown to knee, face veiled, under a black shoulder mantle
##   levy        the poorest: iron hat, brown padded jack with a torn white collar, breeches
##   fur         the sheet's northman variant: the white knight under a long fur cloak, sword at his hip

const WK := preload("res://assets/characters/white_knight/white_knight.gd")
const WMesh := preload("res://assets/characters/white_knight/wk_mesh.gd")

const LOOKS := ["plate", "brigandine", "checker", "brown", "sergeant", "kettle", "mantle", "levy", "fur"]
const FACE_FROM := "res://assets/characters/bandit/BD_brute.scn"

## name: [albedo, normal map, colour, metallic, roughness, alpha cut, uv kind, tile size (m)]
## uv kind: "sheet" = projected from the owner's sheet, "box", "wrap" = round the body or limb.
const MATS := {
	"wkv_brown": ["wkv_views_brown.webp", "", Color.WHITE, 0.0, 0.92, true, "sheet", 1.0],
	"wkv_parti": ["wkv_views_parti.webp", "", Color.WHITE, 0.0, 0.92, true, "sheet", 1.0],
	"wkv_armor": ["wkv_views_steel.webp", "", Color.WHITE, 0.45, 0.42, false, "sheet", 1.0],
	"wkv_steel": ["wkv_steel.png", "wkv_steel_n.png", Color(0.74, 0.73, 0.72), 0.7, 0.36, false, "box", 0.42],
	"wkv_iron": ["wkv_steel.png", "wkv_steel_n.png", Color(0.46, 0.44, 0.42), 0.6, 0.5, false, "box", 0.36],
	"wkv_mail": ["wkv_mail.png", "wk_chainmail_n.png", Color(0.78, 0.77, 0.76), 0.5, 0.5, false, "box", 0.11],
	"wkv_gambeson": ["wkv_gambeson.png", "wkv_gambeson_n.png", Color.WHITE, 0.0, 0.95, false, "wrap", 0.42],
	"wkv_jack": ["wkv_gambeson.png", "wkv_gambeson_n.png", Color(0.46, 0.35, 0.30), 0.0, 0.95, false, "wrap", 0.42],
	"wkv_brig": ["wkv_brigandine.png", "wkv_brigandine_n.png", Color.WHITE, 0.1, 0.75, false, "wrap", 0.30],
	"wkv_check": ["wkv_checker.png", "wkv_checker_n.png", Color.WHITE, 0.0, 0.9, false, "wrap", 0.26],
	"wkv_white": ["wkv_linen.png", "wkv_linen_n.png", Color(0.72, 0.675, 0.585), 0.0, 0.95, false, "wrap", 0.4],
	"wkv_black": ["wkv_linen.png", "wkv_linen_n.png", Color(0.085, 0.08, 0.085), 0.0, 0.95, false, "wrap", 0.4],
	"wkv_breech": ["wkv_linen.png", "wkv_linen_n.png", Color(0.42, 0.31, 0.21), 0.0, 0.95, false, "box", 0.35],
	"wkv_hose": ["wkv_linen.png", "wkv_linen_n.png", Color(0.15, 0.18, 0.25), 0.0, 0.95, false, "box", 0.35],
	"wkv_hide": ["wkv_hide.png", "wkv_hide_n.png", Color(0.21, 0.145, 0.10), 0.0, 0.75, false, "box", 0.3],
	"wkv_void": ["", "", Color(0.008, 0.008, 0.01), 0.0, 1.0, false, "box", 1.0],
	"wkv_fur": ["wkv_fur.png", "wkv_fur_n.png", Color.WHITE, 0.0, 0.96, false, "box", 0.34],
}


static func make_mat(n: String) -> StandardMaterial3D:
	var d: Array = MATS[n]
	var m := StandardMaterial3D.new()
	m.resource_name = n
	m.albedo_color = d[2]
	if d[0] != "":
		m.albedo_texture = load(WK.TEX + d[0])
	if d[1] != "":
		m.normal_enabled = true
		m.normal_texture = load(WK.TEX + d[1])
		m.normal_scale = 0.8
	m.metallic = d[3]
	m.roughness = d[4]
	m.metallic_specular = 0.5 if d[3] > 0.0 else 0.3
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if d[5]:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


static func _mat(n: String) -> StandardMaterial3D:
	return WK.mat(n)


# ------------------------------------------------------------------ the looks

static func build(look: String) -> Node3D:
	var m := WMesh.new()
	m.pose = WK.sheet_pose()
	var face := false
	WK.remap = {"wk_mail": "wkv_mail", "wk_metal": "wkv_steel", "wk_helm": "wkv_armor", "wk_leather": "wkv_hide"}
	match look:
		"plate":
			WK.hauberk(m)
			_skirt_halves(m, "wk_mail", 1.16, 0.66, -0.004, 0.005, 0.12)
			_coif(m, false)
			_breastplate(m, "wkv_steel")
			_fauld(m, "wkv_steel", 4)
			_gorget(m, "wkv_steel")
			_plate_arms(m, "wkv_steel")
			_plate_legs(m, "wkv_steel")
			_close_helm(m, "wkv_steel")
			_waist_belt(m)
		"brigandine":
			WK.hauberk(m)
			_skirt_halves(m, "wk_mail", 1.16, 0.66, -0.004, 0.005, 0.12)
			_torso(m, "wkv_brig", 0.040, 1.16)
			_skirt_halves(m, "wkv_brig", 1.18, 0.86, 0.0, 0.006)
			_plate_arms(m, "wkv_steel")
			_plate_legs(m, "wkv_steel")
			_coif(m, false)
			_bascinet(m, "wkv_steel")
			_waist_belt(m)
		"checker":
			WK.hauberk(m)
			_skirt_halves(m, "wk_mail", 1.16, 0.66, -0.004, 0.005, 0.12)
			_coif(m, false)
			_breastplate(m, "wkv_steel")
			_fauld(m, "wkv_steel", 2)
			_gorget(m, "wkv_steel")
			_plate_arms(m, "wkv_steel")
			_shoulder_cloth(m, "wkv_check", 1.0)
			_plate_legs(m, "wkv_steel")
			_half_skirt(m)
			_bascinet(m, "wkv_steel")
			_waist_belt(m)
		"brown":
			WK.remap.merge({"wk_cloth": "wkv_brown"})
			WK.hauberk(m)
			WK.chausses(m)
			WK.tabard(m)
			WK.belts(m)
			_gloves(m)
			WK.boots(m)
			_coif(m, true)
			_nasal_helm(m, "wkv_iron")
			face = true
		"sergeant":
			WK.remap.merge({"wk_cloth": "wkv_parti"})
			WK.hauberk(m)
			WK.chausses(m)
			_torso(m, "wkv_gambeson", 0.050, 1.16)
			_sleeves(m, "wkv_gambeson", 0.90)
			_tabard_skirt(m, 1.2)
			WK.belts(m)
			_gloves(m)
			WK.boots(m)
			_coif(m, true)
			_mantle(m, "wk_mail", 1.40, 0.0)
			face = true
		"kettle":
			WK.remap.merge({"wk_cloth": "wkv_parti"})
			WK.hauberk(m)
			WK.chausses(m)
			_sleeves(m, "wkv_gambeson", 0.90)
			WK.tabard(m)
			WK.belts(m)
			WK._pauldron(m, 1.0)
			_gloves(m)
			WK.boots(m)
			_coif(m, true)
			_kettle_hat(m, "wkv_steel")
			face = true
		"mantle":
			WK.hauberk(m)
			WK.chausses(m)
			_mail_skirt(m)
			_mantle(m, "wkv_black", 1.33, 0.035)
			WK.belts(m)
			WK.gauntlets(m)
			WK.boots(m)
			_coif(m, true, 1.688, 0.022, 0.060)
			_nasal_helm(m, "wkv_steel", false)
			face = true
		"levy":
			_torso(m, "wkv_jack", 0.050, 1.16)
			_sleeves(m, "wkv_jack", 0.93)
			_skirt_halves(m, "wkv_jack", 1.18, 0.88, 0.0, 0.008)
			_breeches(m)
			_mantle(m, "wkv_white", 1.40, 0.045)
			_gloves(m)
			WK.boots(m)
			_waist_belt(m)
			_coif(m, true)
			_kettle_hat(m, "wkv_iron")
			face = true
		"fur":
			WK.hauberk(m)
			WK.chausses(m)
			WK.tabard(m, false)
			WK.belts(m)
			WK.gauntlets(m)
			WK.boots(m)
			_coif(m, true)
			WK.helm(m)
			_fur_cloak(m)
			_scabbard(m)
	WK.remap = {}
	m.prepare()
	var maps: Dictionary = WK._depth_maps(m)
	for mat_: Material in m.materials():
		var n: String = mat_.resource_name
		var kind: String = "box"
		var tile := 0.3
		if MATS.has(n):
			kind = MATS[n][6]
			tile = MATS[n][7]
		elif n in WK.PROJECTED:
			kind = "sheet"
		match kind:
			"sheet":
				m.uv_fns[mat_] = func(_r: Array, posed: Array, _nr: Vector3, np_: Vector3) -> Array: return WK._proj_uv(maps, posed, np_)
			"wrap":
				m.uv_fns[mat_] = func(rest: Array, _p: Array, _nr: Vector3, _np: Vector3) -> Array: return _wrap_uv(rest, tile)
			_:
				m.uv_fns[mat_] = func(rest: Array, _p: Array, nr: Vector3, _np: Vector3) -> Array: return WK._box_uv(rest, nr, tile)
	var root := Node3D.new()
	root.name = "WK_" + look
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = m.finish()
	mi.skin = WK.make_skin()
	root.add_child(mi)
	if face:
		root.add_child(_face(1.652 if look == "mantle" else 1.575))
	root.set_meta("triangles", m.triangle_count())
	return root


## UVs that run round the trunk (or along and round an arm), so quilting and plates follow it.
static func _wrap_uv(rest: Array, tile: float) -> Array:
	var cen: Vector3 = (rest[0] + rest[1] + rest[2]) / 3.0
	var out: Array = []
	var arm := absf(cen.x) > 0.235 and cen.y > 1.3
	var first := 0.0
	# a whole number of tiles round, so the seam at the back doesn't show
	var turns := roundf(TAU * (0.085 if arm else 0.19) / tile)
	for i in 3:
		var p: Vector3 = rest[i]
		var a := atan2(p.y - 1.437, p.z + 0.066) if arm else atan2(p.x, p.z)
		if i == 0:
			first = a
		elif a - first > PI:
			a -= TAU
		elif a - first < -PI:
			a += TAU
		out.append(Vector2(a / TAU * turns, (absf(p.x) if arm else -p.y) / tile))
	return out


## A bare face for the open helms: the front of a bandit's head, cut out of his outfit.
static func _face(from_y := 1.575) -> MeshInstance3D:
	var inst: Node = (load(FACE_FROM) as PackedScene).instantiate()
	var out := MeshInstance3D.new()
	out.name = "Face"
	var mesh := ArrayMesh.new()
	for src: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		for s in src.mesh.get_surface_count():
			var arr := src.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			var keep := PackedInt32Array()
			for i in range(0, idx.size(), 3):
				var c := (v[idx[i]] + v[idx[i + 1]] + v[idx[i + 2]]) / 3.0
				if c.z > 0.028 and c.y > from_y and c.y < 1.765 and absf(c.x) < 0.07:
					keep.append_array([idx[i], idx[i + 1], idx[i + 2]])
			if keep.is_empty():
				continue
			arr[Mesh.ARRAY_INDEX] = keep
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mesh.surface_set_material(mesh.get_surface_count() - 1, src.mesh.surface_get_material(s))
			out.skin = src.skin
	out.mesh = mesh
	inst.free()
	return out


# ------------------------------------------------------------------ cloth and quilting

static func _trunk_bones(m) -> void:
	m.set_bones([WK.seg("pelvis", "spine_01"), WK.seg("spine_01", "spine_02"), WK.seg("spine_02", "spine_03"), WK.seg("spine_03", "neck_01"),
			WK.seg("clavicle_l", "upperarm_l"), WK.seg("clavicle_r", "upperarm_r")], 4.0, 2)


static func _leg_bones(m, s: float, power := 4.0, count := 2) -> void:
	m.set_bones([WK.seg(WK.sd("thigh", s), WK.sd("calf", s)), WK.seg(WK.sd("calf", s), WK.sd("foot", s))], power, count)


## A close coat over the trunk, `mg` over the body, from y0 up to the neck.
static func _torso(m, mat_: String, mg: float, y0: float) -> void:
	_trunk_bones(m)
	var rings: Array = []
	for i in 14:
		var y := lerpf(y0, 1.535, i / 13.0)
		var k := mg - 0.012 * smoothstep(1.42, 1.53, y)
		rings.append(WK._ring_at(y, WK._body(y, k), 36))
	m.loft(_mat(mat_), rings, true, false, false)
	# a soft standing collar
	m.loft(_mat(mat_), _rows([[1.50, 0.150, 0.118, 0.150], [1.545, 0.112, 0.104, 0.122], [1.59, 0.098, 0.102, 0.108]], 28), true, false, false)


static func _sleeves(m, mat_: String, t1: float) -> void:
	for s in [1.0, -1.0]:
		m.set_bones([WK.seg(WK.sd("clavicle", s), WK.sd("upperarm", s)), WK.seg(WK.sd("upperarm", s), WK.sd("lowerarm", s)), WK.seg(WK.sd("lowerarm", s), WK.sd("hand", s))], 4.0, 2)
		var r := func(t: float) -> float:
			return (lerpf(0.098, 0.078, t * 2.0) if t < 0.5 else lerpf(0.078, 0.062, (t - 0.5) * 2.0)) + 0.003 * sin(t * 60.0)
		WK._limb_tube(m, _mat(mat_), WK.ARM, s, -0.06, t1, r, 16, 20)


static func _skirt_dims(y: float) -> Array:
	return WK._cloth(minf(y, 1.199))


## A short skirt in two halves, each following its thigh.
static func _skirt_halves(m, mat_: String, y_top: float, y_hem: float, grow: float, ripple: float, gap := 0.10) -> void:
	var hem := func(_a: float, _k: int) -> float: return y_hem
	for side in [1.0, -1.0]:
		var c := 0.0 if side > 0.0 else PI
		WK._skirt(m, _mat(mat_), side, y_top, hem, [c - PI / 2 + 0.012, c + PI / 2 - 0.012], [c - PI / 2 + gap, c + PI / 2 - gap], _skirt_dims, grow - 0.004, ripple, 8, 24)


## The skirt of the tabard alone (the quilted coat covers the rest).
static func _tabard_skirt(m, y_top: float) -> void:
	var hem := func(a: float, k: int) -> float: return WK._tab_hem(a, k)
	for side in [1.0, -1.0]:
		var c := 0.0 if side > 0.0 else PI
		WK._skirt(m, _mat("wk_cloth"), side, y_top, hem, [c - PI / 2 + 0.015, c + PI / 2 - 0.015], [c - PI / 2 + 0.11, c + PI / 2 - 0.11], _skirt_dims, 0.0, 0.01, 14, 30)


## The long mail coat of the mantled knight.
static func _mail_skirt(m) -> void:
	_trunk_bones(m)
	var rings: Array = []
	for i in 9:
		var y := lerpf(1.19, 1.5, i / 8.0)
		rings.append(WK._ring_at(y, WK._body(y, 0.034), 28))
	m.loft(_mat("wk_mail"), rings, true, false, false)
	_skirt_halves(m, "wk_mail", 1.2, 0.56, -0.004, 0.008, 0.12)


## Cloth (or mail) round the shoulders, its hem torn into points `tooth` deep.
static func _mantle(m, mat_: String, y_hem: float, tooth: float) -> void:
	m.set_bones([WK.seg("spine_03", "neck_01"), WK.seg("neck_01", "Head"), WK.seg("spine_02", "spine_03"), WK.seg("clavicle_l", "upperarm_l"), WK.seg("clavicle_r", "upperarm_r")], 3.0, 2)
	var n := 48
	var rings: Array = []
	var prof := [[1.605, 0.105, 0.112, 0.120], [1.575, 0.140, 0.135, 0.150], [1.535, 0.195, 0.158, 0.185], [1.49, 0.232, 0.176, 0.208], [1.44, 0.246, 0.186, 0.216], [1.33, 0.250, 0.192, 0.212]]
	for i in 9:
		var t := i / 8.0
		var ring := PackedVector3Array()
		for k in n:
			var a := TAU * k / n
			var low := y_hem + tooth * (1.0 if k % 4 == 0 else (-1.0 if k % 4 == 2 else 0.0)) + 0.02 * sin(a * 3.0) + 0.05 * absf(cos(a))
			var y := lerpf(1.605, low, t)
			var d := _prof(prof, y)
			var rp := 0.006 * t * sin(a * 11.0)
			var q: Vector2 = WK._se(a, d[0] + rp, d[1] + rp, d[2] + rp, 2.3)
			ring.append(Vector3(q.x, y, q.y))
		rings.append(ring)
	m.loft(_mat(mat_), rings, true, false, false)


## The northman cloak of the owner's sheet: thick fur round the shoulders, falling long down the
## back to below the knees, short at the front so the tabard's cross shows. Ragged hem.
static func _fur_cloak(m) -> void:
	m.set_bones([WK.seg("spine_03", "neck_01"), WK.seg("neck_01", "Head"), WK.seg("spine_02", "spine_03"),
			WK.seg("pelvis", "spine_01"), WK.seg("clavicle_l", "upperarm_l"), WK.seg("clavicle_r", "upperarm_r")], 3.0, 2)
	var fur := _mat("wkv_fur")
	var n := 48
	var rings: Array = []
	for i in 15:
		var t := float(i) / 14.0
		var ring := PackedVector3Array()
		for k in n:
			var a := TAU * k / n
			var back := clampf((-sin(a) - 0.15) / 0.7, 0.0, 1.0)
			back = back * back * (3.0 - 2.0 * back)
			var hem := lerpf(1.30, 0.60, back)
			hem += 0.14 * clampf(sin(a), 0.0, 1.0) * clampf(1.0 - absf(cos(a)), 0.0, 1.0)
			hem += (0.035 if k % 4 == 0 else (-0.035 if k % 4 == 2 else 0.0)) * (0.3 + 0.7 * back)
			var y := lerpf(1.62, hem, pow(t, 0.9))
			var d: Array = WK._cloth(clampf(y, 0.45, 1.62))
			var grow := 0.028 + 0.05 * back * clampf((1.15 - y) / 0.53, 0.0, 1.0)
			var rp := grow + 0.008 * t * sin(a * 11.0)
			var q: Vector2 = WK._se(a, d[0] + rp, d[1] + rp, d[2] + rp, 2.3)
			ring.append(Vector3(q.x, y, q.y))
		rings.append(ring)
	m.loft(fur, rings, true, false, false)
	# a thick roll of fur round the neck, where the hood bunches on the white knight
	var pts: Array = []
	var radii: Array = []
	for i in 29:
		var th := TAU * i / 28
		var s := sin(th)
		pts.append(Vector3(cos(th) * 0.145, 1.60 - 0.05 * pow(maxf(0.0, s), 1.5), s * (0.125 if s > 0.0 else 0.145) + 0.005))
		radii.append(0.055 + 0.008 * sin(th * 3.0 + 0.4) + 0.006 * sin(th * 7.0 + 1.0))
	m.tube(fur, pts, radii, 9, true)


## A sword in its scabbard at the left hip: the sheath hangs from the belt down and back beside
## the thigh, the hilt showing above it. Worn with whatever is in the hand (a mace, say).
static func _scabbard(m) -> void:
	m.set_bones([WK.seg("pelvis", "spine_01"), WK.seg("spine_01", "spine_02"), WK.seg("thigh_l", "calf_l")], 4.0, 2)
	var hide := _mat("wkv_hide")
	var steel := _mat("wkv_steel")
	var pts := [Vector3(0.205, 1.10, 0.03), Vector3(0.235, 0.92, -0.01), Vector3(0.255, 0.72, -0.06), Vector3(0.26, 0.54, -0.10)]
	var radii := [0.034, 0.032, 0.026, 0.013]
	m.tube(hide, pts, radii, 10, true, true, true, Vector2(0.62, 1.0))
	m.box(hide, Vector3(0.20, 1.14, 0.02), Vector3(0.05, 0.09, 0.055))
	m.tube(hide, [Vector3(0.205, 1.10, 0.03), Vector3(0.195, 1.20, 0.045)], [0.016, 0.018], 8, true, true, true)
	m.box(steel, Vector3(0.198, 1.205, 0.047), Vector3(0.17, 0.022, 0.035))
	m.sphere(steel, Vector3(0.192, 1.238, 0.05), 0.028, 10, 6)


## [half width, front, back] at height y, from rows ordered top to bottom.
static func _prof(rows: Array, y: float) -> Array:
	for i in rows.size() - 1:
		if y >= rows[i + 1][0]:
			var t: float = clampf((rows[i][0] - y) / (rows[i][0] - rows[i + 1][0]), 0.0, 1.0)
			return [lerpf(rows[i][1], rows[i + 1][1], t), lerpf(rows[i][2], rows[i + 1][2], t), lerpf(rows[i][3], rows[i + 1][3], t)]
	return rows[rows.size() - 1].slice(1)


## The checkered knight's white half-skirt: front and back panels, a checkered band down one edge.
static func _half_skirt(m) -> void:
	var hem := func(a: float, _k: int) -> float: return 0.40 + 0.012 * sin(a * 23.0)
	for c in [PI / 2, -PI / 2]:
		for side in [1.0, -1.0]:
			var dir: float = -side * signf(c)   # from the middle out to the hip
			var parts := [["wkv_white", 0.02, 0.60], ["wkv_check", 0.60, 0.86]] if side < 0.0 else [["wkv_white", 0.02, 0.86]]
			for p in parts:
				var a0: float = c + dir * p[1]
				var a1: float = c + dir * p[2]
				WK._skirt(m, _mat(p[0]), side, 1.17, hem, [a0, a1], [a0 + dir * 0.06, a1 + dir * 0.06], _skirt_dims, 0.016, 0.006, 14, 10)


static func _breeches(m) -> void:
	var segs: Array = [WK.seg("pelvis", "spine_01")]
	for s in [1.0, -1.0]:
		segs.append(WK.seg(WK.sd("thigh", s), WK.sd("calf", s)))
		segs.append(WK.seg(WK.sd("calf", s), WK.sd("foot", s)))
	m.set_bones(segs, 4.0, 2)
	var rings: Array = []
	for y in [0.85, 0.92, 1.0, 1.1]:
		rings.append(WK._ring_at(y, WK._body(y, 0.02), 20))
	m.loft(_mat("wkv_breech"), rings, true, false, false)
	for s in [1.0, -1.0]:
		m.set_bones([WK.seg("pelvis", "spine_01"), WK.seg(WK.sd("thigh", s), WK.sd("calf", s)), WK.seg(WK.sd("calf", s), WK.sd("foot", s))], 4.0, 2)
		WK._limb_tube(m, _mat("wkv_breech"), WK.LEG, s, 0.0, 0.50, func(t: float) -> float:
			return 0.104 + 0.020 * sin(clampf(t / 0.5, 0.0, 1.0) * PI) - 0.026 * smoothstep(0.42, 0.5, t) + 0.003 * sin(t * 50.0), 16, 12)
		WK._limb_tube(m, _mat("wkv_hose"), WK.LEG, s, 0.44, 0.66, func(t: float) -> float: return lerpf(0.078, 0.068, (t - 0.44) / 0.22), 12, 5)


static func _gloves(m) -> void:
	var keep: Dictionary = WK.remap.duplicate()
	WK.remap["wk_metal"] = "wkv_hide"
	WK.gauntlets(m)
	WK.remap = keep


static func _waist_belt(m) -> void:
	m.set_bones([WK.seg("spine_01", "spine_02"), WK.seg("pelvis", "spine_01")], 4.0, 2)
	WK._band(m, _mat("wkv_hide"), func(_a: float) -> float: return 1.19, 0.024, 0.016)
	WK._buckle(m, _mat("wkv_steel"), WK._band_pt(1.19, PI / 2, 0.021), WK._out_basis(PI / 2), 0.06, 0.056, 0.01)


# ------------------------------------------------------------------ plate

static func _breast_pt(y: float, a: float, out: float) -> Vector3:
	var d: Array = WK._body(y, 0.040 + out)
	var chest := 0.034 * exp(-pow((y - 1.33) / 0.10, 2.0))
	var q: Vector2 = WK._se(a, d[0], d[1] + chest, d[2], 2.3)
	var z := q.y
	if sin(a) > 0.0:
		z += 0.010 * pow(maxf(0.0, 1.0 - absf(q.x) / 0.07), 1.5)
	return Vector3(q.x, y, z)


## A round breast and back plate, a ridge down the middle, rolled edges across the top.
static func _breastplate(m, mat_: String) -> void:
	_trunk_bones(m)
	var metal := _mat(mat_)
	var rings: Array = []
	for i in 14:
		var y := lerpf(1.165, 1.50, i / 13.0)
		var ring := PackedVector3Array()
		for k in 40:
			ring.append(_breast_pt(y, TAU * k / 40, 0.0))
		rings.append(ring)
	m.loft(metal, rings, true, false, false)
	for e in [[1.485, 0.007], [1.43, 0.0045]]:
		for c in [PI / 2, -PI / 2]:
			var pts: Array = []
			var rr: Array = []
			for k in 17:
				var t := lerpf(-1.0, 1.0, k / 16.0)
				pts.append(_breast_pt(e[0] - 0.035 * (1.0 - t * t), c + t * 0.95, 0.003))
				rr.append(e[1])
			m.tube(metal, pts, rr, 6, true, true, true)


## Hoops of plate below the waist, then (with 3 or more) two tassets over the thighs.
static func _fauld(m, mat_: String, hoops: int) -> void:
	var metal := _mat(mat_)
	m.set_bones([WK.seg("pelvis", "spine_01"), WK.seg("spine_01", "spine_02")], 4.0, 2)
	for i in hoops:
		var y0 := 1.18 - 0.048 * i
		var rings: Array = []
		for pr in [[y0, 0.004], [y0 - 0.028, 0.012], [y0 - 0.056, 0.020], [y0 - 0.058, 0.012]]:
			var d := _skirt_dims(pr[0])
			rings.append(WK._ring_at(pr[0], [d[0] - 0.006 + pr[1], d[1] - 0.006 + pr[1], d[2] - 0.006 + pr[1]], 32))
		m.loft(metal, rings, true, false, false)
	if hoops < 3:
		return
	var y_top := 1.18 - 0.048 * hoops + 0.012
	for side in [1.0, -1.0]:
		var a: float = PI / 2 - side * 0.72
		var hem := func(aa: float, _k: int) -> float: return y_top - 0.17 + 0.05 * pow(absf(aa - a) / 0.48, 2.0)
		WK._skirt(m, metal, side, y_top, hem, [a - 0.46, a + 0.46], [a - 0.44, a + 0.44], _skirt_dims, 0.020, 0.0, 6, 12)
		var edge: Array = []
		var er: Array = []
		for k in 13:
			var aa := lerpf(a - 0.44, a + 0.44, k / 12.0)
			var y: float = hem.call(aa, 0)
			var d: Array = WK._cloth(y)
			var q: Vector2 = WK._se(aa, d[0] + 0.021, d[1] + 0.021, d[2] + 0.021, 2.4)
			edge.append(Vector3(q.x, y, q.y))
			er.append(0.005)
		m.tube(metal, edge, er, 5, true, true, true)


static func _gorget(m, mat_: String) -> void:
	m.set_bones([WK.seg("spine_03", "neck_01"), WK.seg("neck_01", "Head")], 3.0, 2)
	m.loft(_mat(mat_), _rows([[1.47, 0.178, 0.150, 0.180], [1.505, 0.150, 0.138, 0.160], [1.53, 0.122, 0.124, 0.134], [1.532, 0.115, 0.118, 0.127], [1.575, 0.108, 0.116, 0.118], [1.61, 0.106, 0.114, 0.114]], 32), true, false, false)


## Layered shoulders and upper-arm plates, with the shared vambraces and gauntlets in steel.
static func _plate_arms(m, mat_: String) -> void:
	var metal := _mat(mat_)
	var keep: Dictionary = WK.remap.duplicate()
	WK.remap["wk_metal"] = mat_
	WK.remap["wk_leather"] = "wkv_hide"
	for s in [1.0, -1.0]:
		WK._pauldron(m, s)
		m.set_bones([WK.seg(WK.sd("upperarm", s), WK.sd("lowerarm", s))], 4.0, 1)
		WK._limb_tube(m, metal, WK.ARM, s, 0.18, 0.43, func(t: float) -> float: return lerpf(0.086, 0.074, (t - 0.18) / 0.25), 16, 5)
		WK._limb_tube(m, metal, WK.ARM, s, 0.42, 0.435, func(_t: float) -> float: return 0.078, 16, 1)
	WK.vambraces(m)
	WK.gauntlets(m)
	WK.remap = keep


## Cloth laid over one pauldron (the cap's own dome, a little bigger).
static func _shoulder_cloth(m, mat_: String, s: float) -> void:
	var ap: Transform3D = WK._arm_pose(s)
	var back := ap.affine_inverse()
	var sh: Vector3 = WK.bp(WK.sd("upperarm", s))
	m.set_bones([WK.seg(WK.sd("upperarm", s), WK.sd("lowerarm", s))], 4.0, 1)
	var c := sh + ap.basis * Vector3.UP * 0.012 + ap.basis * Vector3(s, 0, 0) * 0.012
	var d0 := Vector3(0.42 * s, 1.0, 0.0).normalized()
	var e1 := Vector3(0, 0, 1)
	var e2 := d0.cross(e1).normalized()
	var rings: Array = []
	for i in 9:
		var th := lerpf(0.04, deg_to_rad(66.0), i / 8.0)
		var ring := PackedVector3Array()
		for j in 32:
			var ph := TAU * j / 32
			ring.append(back * (c + (d0 * cos(th) + (e1 * cos(ph) * 1.12 + e2 * sin(ph)) * sin(th)) * 0.1225))
		rings.append(ring)
	m.loft(_mat(mat_), rings, true, true, false)


## Thigh plates, winged knees, greaves and plated shoes over mail.
static func _plate_legs(m, mat_: String) -> void:
	var keep: Dictionary = WK.remap.duplicate()
	WK.remap["wk_metal"] = mat_
	WK.chausses(m)
	WK.remap["wk_leather"] = mat_
	WK.boots(m)   # the boots' shapes in steel: greave, ankle and sole
	WK.remap = keep
	var metal := _mat(mat_)
	for s in [1.0, -1.0]:
		m.set_bones([WK.seg(WK.sd("thigh", s), WK.sd("calf", s))], 4.0, 1)
		WK._limb_tube(m, metal, WK.LEG, s, 0.20, 0.45, func(t: float) -> float: return lerpf(0.099, 0.083, (t - 0.20) / 0.25), 18, 7)
		WK._limb_tube(m, metal, WK.LEG, s, 0.435, 0.452, func(_t: float) -> float: return 0.087, 18, 1)
		# the knee: a swelling lame round it and a wing on the outside
		_leg_bones(m, s, 2.0)
		WK._limb_tube(m, metal, WK.LEG, s, 0.455, 0.545, func(t: float) -> float: return 0.082 + 0.008 * sin((t - 0.455) / 0.09 * PI), 18, 5)
		var k: Vector3 = WK.bp(WK.sd("calf", s)) + Vector3(0.088 * s, 0.0, 0.004)
		m.lathe(metal, Transform3D(Basis(Vector3.FORWARD, PI / 2 * s), k), [[0.052, 0.0], [0.047, 0.006], [0.020, 0.013], [0.0, 0.015]], 14, true, false)
		# a ridge down the shin
		m.set_bones([WK.seg(WK.sd("calf", s), WK.sd("foot", s))], 4.0, 1)
		var pts: Array = []
		var rr: Array = []
		for i in 6:
			pts.append(WK._limb(WK.LEG, s, lerpf(0.60, 0.94, i / 5.0)) + Vector3(0, 0, lerpf(0.083, 0.066, i / 5.0)))
			rr.append(0.006)
		m.tube(metal, pts, rr, 5, true, true, true)
		# lames over the foot
		var foot_i: int = WK.bi(WK.sd("foot", s))
		var ball_i: int = WK.bi(WK.sd("ball", s))
		m.set_skin_fn(func(p: Vector3) -> Array:
			var wb := smoothstep(0.085, 0.14, p.z)
			return WMesh.pack([[ball_i, wb], [foot_i, 1.0 - wb]]))
		for i in 6:
			var z := lerpf(0.035, 0.175, i / 5.0)
			var h := _foot_top(z)
			var arc: Array = []
			var ar: Array = []
			for j in 13:
				var a := lerpf(0.25, PI - 0.25, j / 12.0)
				arc.append(Vector3(h[2] * s + cos(a) * (h[0] + 0.003), 0.03 + sin(a) * (h[1] - 0.026), z))
				ar.append(0.006)
			m.tube(metal, arc, ar, 5, true, true, true, Vector2.ONE, Vector3.BACK)


## [half width, top height, centre x] of the foot at z.
static func _foot_top(z: float) -> Array:
	for i in WK.FOOT.size() - 1:
		if z <= WK.FOOT[i + 1][0]:
			var t: float = (z - WK.FOOT[i][0]) / (WK.FOOT[i + 1][0] - WK.FOOT[i][0])
			return [lerpf(WK.FOOT[i][1], WK.FOOT[i + 1][1], t), lerpf(WK.FOOT[i][2], WK.FOOT[i + 1][2], t), lerpf(WK.FOOT[i][3], WK.FOOT[i + 1][3], t)]
	return [0.03, 0.05, 0.098]


# ------------------------------------------------------------------ heads

static func _head_bones(m) -> void:
	m.set_bones([[WK.bi("Head"), WK.bp("Head"), Vector3(0, 1.84, 0)]], 4.0, 1)


static func _neck_bones(m) -> void:
	m.set_bones([WK.seg("spine_03", "neck_01"), WK.seg("neck_01", "Head"), [WK.bi("Head"), WK.bp("Head"), Vector3(0, 1.84, 0)]], 4.0, 2)


## Rings from rows [y, half width, front, back].
static func _rows(rows: Array, n: int, p := 2.2) -> Array:
	var out: Array = []
	for lv in rows:
		out.append(WK._ring_at(lv[0], [lv[1], lv[2], lv[3]], n, p))
	return out


const COIF := [[1.46, 0.205, 0.155, 0.190], [1.50, 0.165, 0.130, 0.160], [1.545, 0.108, 0.106, 0.118], [1.585, 0.088, 0.096, 0.102], [1.61, 0.084, 0.098, 0.102],
		[1.64, 0.085, 0.098, 0.107], [1.672, 0.087, 0.097, 0.112], [1.705, 0.088, 0.098, 0.115], [1.74, 0.087, 0.095, 0.115], [1.775, 0.079, 0.083, 0.106],
		[1.80, 0.063, 0.064, 0.086], [1.818, 0.034, 0.036, 0.050], [1.824, 0.004, 0.004, 0.006]]


## A mail hood. Open: an oval hole for the face (centre height, half height, half width), its
## edge bound in leather.
static func _coif(m, open: bool, cy := 1.672, hh := 0.066, hw := 0.056) -> void:
	var mail := _mat("wk_mail")
	_neck_bones(m)
	if not open:
		m.loft(mail, _rows(COIF.slice(2), 24), true, false, false)   # tucked into the plate collar
		return
	var rows := COIF.duplicate()
	rows.reverse()
	var ys: Array = []
	for i in 12:
		ys.append(lerpf(1.46, cy - hh, i / 12.0))
	for i in 15:
		ys.append(cy - hh * cos(PI * i / 14.0))
	for i in 9:
		ys.append(lerpf(cy + hh, 1.824, sin((i + 1) / 9.0 * PI / 2)))
	var n := 36
	var rings: Array = []
	var left: Array = []
	var right: Array = []
	# lofted round a fixed axis, or the open rings would light from the wrong middle
	var cents := PackedVector3Array()
	for y: float in ys:
		var d := _prof(rows, y)
		var gap := 0.0
		if absf(y - cy) < hh:
			gap = hw * sqrt(1.0 - pow((y - cy) / hh, 2.0))
		var g := asin(clampf(pow(gap / d[0], 1.1), 0.0, 1.0))
		var ring := PackedVector3Array()
		for k in n + 1:
			var q: Vector2 = WK._se(lerpf(PI / 2 + g, PI / 2 - g + TAU, float(k) / n), d[0], d[1], d[2], 2.2)
			ring.append(Vector3(q.x, y, q.y))
		rings.append(ring)
		cents.append(Vector3(0, minf(y, 1.78), -0.01))
		if absf(y - cy) <= hh + 0.0001:
			left.append(ring[0])
			right.append(ring[n])
	m.loft(mail, rings, true, false, false, false, cents)
	right.reverse()
	var edge: Array = left + right.slice(1)
	var er: Array = []
	for i in edge.size():
		er.append(0.0055)
	m.tube(_mat("wkv_hide"), edge, er, 6, true)


## The dark behind a visor's slits.
static func _dark(m) -> void:
	m.loft(_mat("wkv_void"), _rows([[1.60, 0.085, 0.100, 0.10], [1.70, 0.097, 0.114, 0.115], [1.76, 0.094, 0.110, 0.112]], 24), true, true, true)


static func _front_pt(y: float, hx: float, zf: float, a: float, prow: float) -> Vector3:
	var q: Vector2 = WK._se(PI / 2 - a, hx, zf, zf, 2.2)
	return Vector3(q.x, y, q.y + prow * pow(maxf(0.0, 1.0 - absf(q.x) / (hx * 0.95)), 1.2))


## Plates across the front of the head, `span` radians each side of the middle. Rows are
## [height, half width, front, prow]: prow = how far it is drawn forward to a ridge.
static func _front_plate(m, mat_: Material, rows: Array, span: float) -> void:
	var rings: Array = []
	var cents := PackedVector3Array()
	for lv in rows:
		var ring := PackedVector3Array()
		for k in 25:
			ring.append(_front_pt(lv[0], lv[1], lv[2], lerpf(-span, span, k / 24.0), lv[3]))
		rings.append(ring)
		cents.append(Vector3(0, lv[0], -0.02))
	m.loft(mat_, rings, true, false, false, false, cents)


## The back and cheeks of a helm, open across the face: rings wrap from k0 to k1 (of 40).
static func _back_plate(m, mat_: Material, rows: Array, k0: int, k1: int) -> void:
	var rings: Array = []
	var cents := PackedVector3Array()
	for lv in rows:
		var ring := PackedVector3Array()
		for k in range(k0, k1):
			var q: Vector2 = WK._se(TAU * k / 40.0, lv[1], lv[2], lv[3], 2.2)
			ring.append(Vector3(q.x, lv[0], q.y))
		rings.append(ring)
		cents.append(Vector3(0, lv[0], 0))
	m.loft(mat_, rings, true, false, false, false, cents)


## Breathing holes: small dark studs set flush in the visor, two rows.
static func _breaths(m, y: float, xs: Array, hx: float, zf: float, prow: float) -> void:
	for r in 2:
		for x: float in xs:
			for s in [1.0, -1.0]:
				var a := asin(clampf(x / hx, 0.0, 1.0)) * float(s)
				m.box(_mat("wkv_void"), _front_pt(y - r * 0.014, hx, zf, a, prow), Vector3(0.0055, 0.0055, 0.006), Basis(Vector3.UP, a * 0.8))


static func _pivots(m, metal: Material, x: float, y: float) -> void:
	for s in [1.0, -1.0]:
		m.lathe(metal, Transform3D(Basis(Vector3.FORWARD, PI / 2 * s), Vector3(x * s, y, 0.018)), [[0.015, -0.004], [0.014, 0.005], [0.006, 0.010], [0.0, 0.011]], 12, true, false)


## The round knightly helm of the sheet's first row: a close skull with a low comb, a brow
## plate, a slit for the eyes and a visor that comes to a ridge under them.
static func _close_helm(m, mat_: String) -> void:
	var metal := _mat(mat_)
	_head_bones(m)
	_dark(m)
	m.loft(metal, _rows([[1.700, 0.104, 0.122, 0.124], [1.74, 0.104, 0.121, 0.126], [1.78, 0.098, 0.112, 0.120], [1.815, 0.083, 0.094, 0.102], [1.842, 0.058, 0.066, 0.074], [1.858, 0.028, 0.032, 0.038], [1.862, 0.003, 0.003, 0.004]], 36), true, false, false)
	# the comb, front to back over the crown
	var pts: Array = []
	var rr: Array = []
	for i in 15:
		var a := lerpf(0.42, PI - 0.30, i / 14.0)
		pts.append(Vector3(0, 1.74 + sin(a) * 0.126, cos(a) * 0.124 - 0.002))
		rr.append(0.004 + 0.006 * sin(PI * i / 14.0))
	m.tube(metal, pts, rr, 6, true, true, true)
	_back_plate(m, metal, [[1.600, 0.098, 0.104, 0.112], [1.635, 0.099, 0.112, 0.116], [1.668, 0.102, 0.118, 0.122], [1.702, 0.104, 0.122, 0.124]], 17, 44)
	# brow plate, visor, bevor
	_front_plate(m, metal, [[1.703, 0.113, 0.129, 0.006], [1.722, 0.116, 0.132, 0.006], [1.744, 0.112, 0.128, 0.004], [1.750, 0.098, 0.112, 0.0]], 1.25)
	_front_plate(m, metal, [[1.686, 0.109, 0.125, 0.022], [1.676, 0.111, 0.128, 0.034], [1.655, 0.110, 0.126, 0.040], [1.632, 0.108, 0.124, 0.030], [1.612, 0.106, 0.122, 0.016]], 1.32)
	_front_plate(m, metal, [[1.634, 0.105, 0.118, 0.018], [1.606, 0.107, 0.120, 0.012], [1.580, 0.113, 0.126, 0.006], [1.572, 0.121, 0.134, 0.004]], 1.5)
	_breaths(m, 1.658, [0.018, 0.034, 0.050], 0.110, 0.1262, 0.040)
	_pivots(m, metal, 0.111, 1.712)


## The hound-nosed bascinet: a tall skull drawn back to a point, a long snout, mail at the neck.
static func _bascinet(m, mat_: String) -> void:
	var metal := _mat(mat_)
	_head_bones(m)
	_dark(m)
	var rings: Array = []
	for lv in [[1.70, 0.105, 0.121, 0.126, 0.0], [1.745, 0.103, 0.119, 0.126, -0.002], [1.79, 0.092, 0.102, 0.114, -0.008], [1.83, 0.071, 0.077, 0.088, -0.018], [1.866, 0.044, 0.046, 0.054, -0.031], [1.892, 0.018, 0.018, 0.021, -0.042], [1.903, 0.002, 0.002, 0.002, -0.047]]:
		var ring: PackedVector3Array = WK._ring_at(lv[0], [lv[1], lv[2], lv[3]], 36, 2.1)
		for k in ring.size():
			ring[k].z += lv[4]
		rings.append(ring)
	m.loft(metal, rings, true, false, false)
	_back_plate(m, metal, [[1.610, 0.100, 0.085, 0.114], [1.655, 0.102, 0.104, 0.121], [1.702, 0.105, 0.121, 0.126]], 17, 44)
	# brow above the slit, then the snout
	_front_plate(m, metal, [[1.706, 0.118, 0.134, 0.010], [1.724, 0.118, 0.134, 0.006], [1.752, 0.112, 0.128, 0.0], [1.758, 0.096, 0.110, 0.0]], 1.3)
	_front_plate(m, metal, [[1.692, 0.116, 0.122, 0.020], [1.682, 0.116, 0.122, 0.052], [1.664, 0.114, 0.120, 0.088], [1.648, 0.112, 0.118, 0.100], [1.632, 0.110, 0.116, 0.082], [1.612, 0.108, 0.114, 0.046], [1.592, 0.108, 0.114, 0.018]], 1.34)
	_breaths(m, 1.655, [0.016, 0.030, 0.044], 0.1125, 0.1188, 0.096)
	_pivots(m, metal, 0.115, 1.716)
	# mail from the helm's edge to the shoulders
	_neck_bones(m)
	m.loft(_mat("wk_mail"), _rows([[1.475, 0.222, 0.176, 0.205], [1.51, 0.190, 0.160, 0.185], [1.555, 0.132, 0.130, 0.140], [1.60, 0.106, 0.112, 0.118], [1.635, 0.102, 0.108, 0.118]], 32), true, false, false)


static func _rivets(m, metal: Material, count: int, y: float, hx: float, zf: float, zb: float) -> void:
	for i in count:
		var q: Vector2 = WK._se(TAU * (i + 0.5) / count, hx, zf, zb, 2.15)
		m.sphere(metal, Vector3(q.x, y, q.y), 0.0052, 6, 4)


## A pointed (tall) or rounder helm with a bar over the nose and a riveted band.
static func _nasal_helm(m, mat_: String, tall := true) -> void:
	var metal := _mat(mat_)
	_head_bones(m)
	var top := 1.915 if tall else 1.875
	var rings: Array = []
	for i in 11:
		var t := i / 10.0
		var k := pow(1.0 - pow(t, 1.7 if tall else 2.2), 0.62) if t < 1.0 else 0.02
		rings.append(WK._ring_at(lerpf(1.728, top, t), [0.101 * k, 0.112 * k, 0.126 * k], 32, 2.1))
	m.loft(metal, rings, true, false, false)
	var band: Array = []
	for pr in [[1.718, 0.002], [1.718, 0.007], [1.750, 0.006], [1.750, 0.0]]:
		band.append(WK._ring_at(pr[0], [0.101 + pr[1], 0.112 + pr[1], 0.126 + pr[1]], 32, 2.1))
	m.loft(metal, band, false, false, false)
	_rivets(m, metal, 14, 1.734, 0.1075, 0.1185, 0.1325)
	m.box(metal, Vector3(0, 1.690, 0.1185), Vector3(0.020, 0.082, 0.007), Basis(Vector3.RIGHT, 0.04))
	m.box(metal, Vector3(0, 1.650, 0.1180), Vector3(0.030, 0.016, 0.007), Basis(Vector3.RIGHT, 0.04))
	# a spine down the front and back
	for k in [8, 24]:
		var pts: Array = []
		var rr: Array = []
		for r: PackedVector3Array in rings.slice(0, 10):
			pts.append(r[k])
			rr.append(0.005)
		m.tube(metal, pts, rr, 5, true, true, true)


## The wide iron hat: a round bowl with a ridge, and a brim that slopes down all round.
static func _kettle_hat(m, mat_: String) -> void:
	var metal := _mat(mat_)
	_head_bones(m)
	var n := 40
	m.loft(metal, _rows([[1.735, 0.104, 0.116, 0.130], [1.775, 0.101, 0.113, 0.126], [1.815, 0.088, 0.098, 0.110], [1.846, 0.064, 0.072, 0.080], [1.864, 0.034, 0.038, 0.042], [1.870, 0.003, 0.003, 0.003]], n), true, false, false)
	var over: Array = []
	var under: Array = []
	for lv in [[1.744, 0.0], [1.738, 0.022], [1.724, 0.052], [1.706, 0.080]]:
		over.append(WK._ring_at(lv[0], [0.104 + lv[1], 0.116 + lv[1], 0.130 + lv[1]], n, 2.1))
		under.append(WK._ring_at(lv[0] - 0.005, [0.103 + lv[1], 0.115 + lv[1], 0.129 + lv[1]], n, 2.1))
	var below := PackedVector3Array()
	var above := PackedVector3Array()
	for i in 4:
		below.append(Vector3(0, 1.3, 0))
		above.append(Vector3(0, 2.1, 0))
	m.loft(metal, over, true, false, false, true, below)
	m.loft(metal, under, true, false, false, true, above)
	var rim: Array = []
	var rim_r: Array = []
	for p in over[3] + PackedVector3Array([over[3][0]]):
		rim.append(p - Vector3(0, 0.002, 0))
		rim_r.append(0.0045)
	m.tube(metal, rim, rim_r, 6, true)
	var band: Array = []
	for pr in [[1.742, 0.001], [1.744, 0.005], [1.764, 0.004], [1.765, -0.002]]:
		band.append(WK._ring_at(pr[0], [0.1035 + pr[1], 0.1155 + pr[1], 0.129 + pr[1]], n, 2.2))
	m.loft(metal, band, false, false, false)
	_rivets(m, metal, 12, 1.754, 0.107, 0.119, 0.1325)
	var pts: Array = []
	var rr: Array = []
	for i in 13:
		var a := lerpf(0.25, PI - 0.25, i / 12.0)
		pts.append(Vector3(0, 1.748 + sin(a) * 0.1235, cos(a) * 0.112 - 0.006))
		rr.append(0.0055)
	m.tube(metal, pts, rr, 6, true, true, true)
	# the chin strap
	var strap: Array = []
	var sr: Array = []
	for i in 15:
		var a := lerpf(0.0, PI, i / 14.0)
		strap.append(Vector3(cos(a) * 0.092, 1.735 - sin(a) * 0.145, 0.012 + sin(a) * 0.062))
		sr.append(0.006)
	m.tube(_mat("wkv_hide"), strap, sr, 5, true)
