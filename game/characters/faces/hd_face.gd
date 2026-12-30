extends RefCounted
## The sculpted head for looks marked HD_FACE (hero_martial.gd): the same face codes as face_kit.gd, but every
## part of the character creator moves a real sculpted head instead of picking flat facets. The head, its sliders,
## the hairstyles and the beards come from assets/characters/hero/martial/martial_face.res (tools/build_martial_head.gd).
## The creator offers a short list for this head (PICKS); every older code still gives a face, with the nearest hair.
## A character without a face code gets the Martial's own face and hair.

const Kit := preload("res://game/characters/faces/face_kit.gd")
const Parts := preload("res://game/characters/faces/face_parts.gd")
const DIR := "res://assets/characters/hero/martial/"
const DATA := DIR + "martial_face.res"
const SKIN_SHADER := preload("res://assets/characters/hero/martial/face_skin.gdshader")
const BODY_SHADER := preload("res://assets/characters/hero/martial/body_skin.gdshader")
const HAIR_SHADER := preload("res://assets/characters/hero/martial/hair_cards.gdshader")
const LASH_SHADER := preload("res://assets/characters/hero/martial/lashes.gdshader")
const TEAR_SHADER := preload("res://assets/characters/hero/martial/eye_tear.gdshader")
const LID_SHADER := preload("res://assets/characters/hero/martial/eye_shade.gdshader")
const EYE_SHADER := preload("res://assets/characters/hero/martial/eye.gdshader")
## The skin colour the texture is painted in: the fairest of face_parts.gd SKINS gives it back almost untouched.
const PAINTED := Color(0.930, 0.740, 0.622)
## Places in face_parts.gd's lists -> the hair, beard and eyebrows this head has.
const HAIRS := {0: 0, 2: 4, 3: 17, 4: 4, 5: 4, 6: 6, 7: 16, 8: 13, 9: 13, 10: 6, 11: 11, 12: 12, 13: 13, 14: 14, 15: 15, 16: 16, 17: 13}
const BEARDS := {2: 2, 3: 2, 4: 4, 5: 4, 6: 4, 7: 10, 8: 8, 9: 10, 10: 10}
const BROWS := [1, 2, 2, 5, 1, 4, 1, 3, 1, 5, 0, 6]
const CLOTH_HATS := [11, 12]

static var _cache := {}
static var _base_normals := PackedVector3Array()
static var _plain := {}
static var _parts := {}


static func ready() -> bool:
	return ResourceLoader.exists(DATA)


## The outfit's pieces with this head on them: kit_head, kit_helm (made to fit under a helmet) and kit_hair.
static func with_face(parts: Dictionary, code: String) -> Dictionary:
	var made := meshes(code)
	var out := parts.duplicate()
	var skin: Skin = Kit.bind_skin()
	out["head"] = []   # this outfit brings its own body (character_model.gd _show_body)
	out["kit_head"] = [[made.head, skin]]
	out["kit_helm"] = [[made.helm, skin]]
	if made.hair:
		out["kit_hair"] = [[made.hair, skin]]
	return out


static func meshes(code: String) -> Dictionary:
	if _cache.has(code):
		return _cache[code]
	var choice := Kit.decode(code)
	if choice.is_empty():
		choice = Kit.default_choice().merged({"hair": 14, "beard": 1}, true)
	var p := Kit.params(choice)
	var style := int(choice.hair)
	var look := _materials(p, {1: 0.45, 4: 0.7}.get(style, 1.5))
	var beard := "beard_%d" % BEARDS.get(int(choice.beard), -1)
	var brow := "brow_%d" % BROWS[int(choice.brow)]
	var open := _build(p, beard, brow, look, false)
	# the head to wear under a helmet is made when the first helmet goes on (make_helm)
	var helm := ArrayMesh.new()
	helm.set_meta(&"later", [p, beard, brow, look])
	var out := {"head": open.mesh, "helm": helm, "hair": _hair("hair_%d" % HAIRS.get(style, -1), open.moved, look)}
	if _cache.size() > 16:
		_cache.clear()
	_cache[code] = out
	return out


static func make_helm(mesh: Mesh) -> void:
	if not mesh.has_meta(&"later"):
		return
	var how: Array = mesh.get_meta(&"later")
	mesh.remove_meta(&"later")
	_build(Kit.under_helmet(how[0]), how[1], how[2], how[3], true, mesh)


## Face-kit numbers -> how far each sculpted slider goes.
static func sliders(p: Dictionary, helmet: bool) -> Dictionary:
	var open: float = (p.eH - 1.0) * 0.33 - (p.lid - 0.25) * 0.50 - 0.14
	var s := {
		"w": (p.w - 1.0) * 0.8, "d": p.d - 1.0, "crown": (p.crown - 1.0) * 0.55, "long": (p.long - 1.0) * 0.6, "jaw": (p.jaw - 1.0) * 0.7,
		"cheek": p.cheek * 0.6, "temple": p.temple * 0.55, "slope": p.slope * 0.8, "ridge": (p.ridge - 1.0) * 0.7, "fat": p.fat * 0.7, "dbl": p.dbl * 0.8,
		"chin": p.chin * 0.7, "chinW": p.chinW * 0.6, "drop": p.drop * 0.6, "cleft": p.cleft,
		"bIn": p.bIn - 0.4, "bMid": p.bMid - 0.9, "bOut": p.bOut - 0.4, "aB": p.aB * 0.8,
		"lidU": clampf(open, -0.30, 0.34), "lidL": clampf(-open * 0.4, -0.12, 0.16), "aE": clampf((1.0 - p.aE) * 0.55, 0.0, 0.36),
		"eW": (p.eW - 1.0) * 0.5, "eX": (p.eX - 3.2) * 0.6, "eT": p.eT, "bag": p.bag - 0.25,
		"nTop": p.nTop, "nLen": (p.nLen - 6.3) * 0.6, "nOut": (p.nOut - 2.0) * 0.6, "nW": (p.nW - 2.0) * 0.55, "nB": p.nB - 0.5, "hump": p.hump * 0.65,
		"tip": p.tip - 0.5, "nDrop": p.nDrop * 0.65, "bent": p.bent * 0.7,
		"mW": (p.mW - 2.5) * 0.2, "mC": p.mC * 0.8, "mS": p.mS * 0.8, "lU": p.lU - 0.5, "lL": p.lL - 0.65, "lOut": p.lOut - 0.45, "mO": p.mO - 0.07,
		"ear": p.ear - 1.0, "earOut": p.earOut * 0.6, "earBad": p.earBad, "tuck": 1.0 if helmet else 0.0,
	}
	# the numbers were made for flat facets; on a real face the same nose needs less
	for k: String in ["nTop", "nLen", "nOut", "nW", "nB", "hump", "tip", "nDrop", "bent"]:
		s[k] *= 0.62
	for k: String in ["bIn", "bMid", "bOut"]:
		s[k] = clampf(s[k] * 0.7, -0.6, 0.42)
	s.nLen = maxf(s.nLen, -0.48)
	var who := int(p.get("who", 0))
	if who > 0:   # a head shape is a person of their own (tools/martial/pipeline/scan.py); the old numbers only push it a little
		for k: String in ["w", "d", "crown", "long", "jaw", "cheek", "temple", "slope", "ridge", "fat"]:
			s[k] *= 0.35
		s["who%d" % who] = 1.0
	for k: String in s.keys():
		if absf(s[k]) < 0.004:
			s.erase(k)
	return s


## Kept once read: it is big, and every face and helmet needs it.
static func _data() -> Dictionary:
	if _parts.is_empty():
		_parts = (load(DATA) as Resource).parts
	return _parts


## How far every point of a part moves.
static func _moved(part: Dictionary, s: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize((part.arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	for k: String in part.shapes:
		if not s.has(k):
			continue
		var by: float = s[k]
		var at: PackedInt32Array = part.shapes[k][0]
		var d: PackedVector3Array = part.shapes[k][1]
		for i in at.size():
			out[at[i]] += d[i] * by
	return out


static func _add(a: PackedVector3Array, d: PackedVector3Array) -> PackedVector3Array:
	var out := a.duplicate()
	for i in out.size():
		out[i] += d[i]
	return out


## Smooth normals of the head's own shape, welded over the texture seams.
static func _normals(v: PackedVector3Array, tris: PackedInt32Array, weld: PackedInt32Array) -> PackedVector3Array:
	var sum := PackedVector3Array()
	sum.resize(v.size())
	for t in range(0, tris.size(), 3):
		var a := tris[t]
		var b := tris[t + 1]
		var c := tris[t + 2]
		var f := (v[c] - v[a]).cross(v[b] - v[a])
		sum[weld[a]] += f
		sum[weld[b]] += f
		sum[weld[c]] += f
	var out := PackedVector3Array()
	out.resize(v.size())
	for i in v.size():
		out[i] = sum[weld[i]].normalized()
	return out


static func _build(p: Dictionary, beard: String, brow: String, look: Dictionary, helmet: bool, mesh := ArrayMesh.new()) -> Dictionary:
	var data := _data()
	var s := sliders(p, helmet)
	var head: Dictionary = data["head"]
	var moved := _moved(head, s)
	var arr: Array = head.arrays.duplicate()
	var v0: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var tris: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	if _base_normals.is_empty():
		_base_normals = _normals(v0, tris, head.weld)
	var v := _add(v0, moved)
	var n := _normals(v, tris, head.weld)
	var made: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		n[i] = (made[i] + n[i] - _base_normals[i]).normalized()
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	_surface(mesh, arr, look.skin, head.lods)
	_part(mesh, data["eyes"], s, moved, look.eye)
	_part(mesh, data["lidshade"], s, moved, look.lidshade)
	_part(mesh, data["tear"], s, moved, look.tear)
	if p.dark < 0.5:
		_part(mesh, data["lashes"], s, moved, look.lashes)
	for hairs: String in [brow, beard]:
		if data.has(hairs):
			_part(mesh, data[hairs], s, moved, look["brow" if hairs == brow else data[hairs].mat])
	if p.mO > 0.12:
		_part(mesh, data["teeth_gap" if p.teeth == 2.0 else "teeth"], s, moved, look.teeth)
	if p.patch > 0.0:
		_part(mesh, data["patch"], s, moved, look.patch)
	if p.wart > 0.0:
		_part(mesh, data["wart"], s, moved, look.wart)
	return {"mesh": mesh, "moved": moved}


static func _hair(part: String, moved: PackedVector3Array, look: Dictionary) -> ArrayMesh:
	var data := _data()
	if not data.has(part):
		return null
	var mesh := ArrayMesh.new()
	_part(mesh, data[part], {}, moved, look[data[part].mat])
	return mesh


## Adds a part that rides on the skin: it moves with the skin points nearest to it, plus its own sliders.
static func _part(mesh: ArrayMesh, part: Dictionary, s: Dictionary, moved: PackedVector3Array, mat: Material) -> void:
	var arr: Array = part.arrays.duplicate()
	var v := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()   # packed arrays are shared, not copied
	var has_shapes := (part.shapes as Dictionary).keys().any(func(k: String) -> bool: return s.has(k))
	if has_shapes:
		v = _add(v, _moved(part, s))
	if part.has("follow"):
		var at: PackedInt32Array = part.follow[0]
		var w: PackedFloat32Array = part.follow[1]
		var per: int = part.get("per", 1)
		var i := 0
		for k in range(0, at.size(), 4):
			var by := moved[at[k]] * w[k] + moved[at[k + 1]] * w[k + 1] + moved[at[k + 2]] * w[k + 2] + moved[at[k + 3]] * w[k + 3]
			if by.length_squared() < 1e-9:
				i += per
				continue
			for j in per:
				v[i] += by
				i += 1
	arr[Mesh.ARRAY_VERTEX] = v
	_surface(mesh, arr, mat, part.lods)


static func _surface(mesh: ArrayMesh, arr: Array, mat: Material, lods: Dictionary) -> void:
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


static func _linear(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


## The swatches are for flat facets; on real strands, with their shine, the same colour has to be darker and duller.
static func _hair_color(c: Color) -> Vector3:
	var l := _linear(c)
	var grey := Vector3.ONE * (l.x * 0.30 + l.y * 0.59 + l.z * 0.11)
	return l.lerp(grey * Vector3(1.40, 0.92, 0.62), 0.38) * lerpf(0.85, 0.36, clampf(grey.x * 2.2, 0.0, 1.0))


## The texture's skin turned into this skin colour.
static func skin_ratio(c: Color) -> Vector3:
	var want := _linear(c)
	var have := _linear(PAINTED)
	return Vector3(want.x / have.x, want.y / have.y, want.z / have.z)


## The bare body's skin in the face's colour. Skin that runs in under collars and cuffs is drawn a little further back.
static func body_skin(piece: String, _painted: Material, code: String, look: String) -> Material:
	var said: Dictionary = (load(preload("res://assets/equipment/eq_outcast.gd").LOOKS[look][1]) as GDScript).get_script_constant_map()
	var depth: float = said.get("SKIN_TUCK", {}).get(piece, 0.0)
	var c := Kit.skin_color(code) if code != "" else Parts.SKINS[0]
	var key := "skin%s%.3f" % [c.to_html(), depth]
	if not _plain.has(key):
		var m := _shaded("martial_bare_skin", BODY_SHADER, {"tint": skin_ratio(c), "depth": depth})
		for t in ["albedo", "normal", "orm"]:
			m.set_shader_parameter("tex_" + t, load(DIR + "martial_skin_%s.png" % t))
		m.set_shader_parameter("tex_pores", load(DIR + "martial_pores.png"))
		_plain[key] = m
	return _plain[key]


static func _shaded(title: String, shader: Shader, values := {}, priority := 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = title
	m.shader = shader
	m.render_priority = priority
	for k: String in values:
		m.set_shader_parameter(k, values[k])
	return m


static func _materials(p: Dictionary, scalp: float) -> Dictionary:
	var skin := ShaderMaterial.new()
	skin.resource_name = "martial_face"
	skin.shader = SKIN_SHADER
	for t in ["albedo", "normal", "orm"]:
		skin.set_shader_parameter("tex_" + t, load(DIR + "martial_head_%s.png" % t))
	skin.set_shader_parameter("tex_pores", load(DIR + "martial_pores.png"))
	skin.set_shader_parameter("scalp", scalp)
	skin.set_shader_parameter("tex_marks_a", load(DIR + "martial_face_marks_a.png"))
	skin.set_shader_parameter("tex_marks_b", load(DIR + "martial_face_marks_b.png"))
	skin.set_shader_parameter("tint", skin_ratio(p.skin))
	skin.set_shader_parameter("hair", _hair_color(p.hc))
	skin.set_shader_parameter("ruddy", clampf((p.ruddy - 0.12) * 1.5, -0.3, 1.0))
	skin.set_shader_parameter("nose_red", clampf((p.nRed - 0.12) * 1.1, -0.3, 1.0))
	skin.set_shader_parameter("stubble", clampf(p.stub * 1.5 + (0.80 if p.beard != null else 0.0), 0.0, 0.85))
	skin.set_shader_parameter("wrinkles", maxf(p.wrink, 0.35))
	skin.set_shader_parameter("scar_eye", 1.0 if p.scar == 1.0 else 0.0)
	skin.set_shader_parameter("scar_cheek", 1.0 if p.scar == 2.0 else 0.0)
	skin.set_shader_parameter("freckles", p.freck)
	skin.set_shader_parameter("soot", p.soot)
	skin.set_shader_parameter("pale", p.pale)
	var eye := ShaderMaterial.new()
	eye.shader = EYE_SHADER
	eye.set_shader_parameter("tex_eye", load(DIR + "martial_eye.png"))
	# fair skin comes with grey-blue eyes, unless the eyes chosen have a colour of their own
	var fair: bool = p.skin == Parts.SKINS[0] and p.iris == Parts.BASE.iris
	eye.set_shader_parameter("iris", _linear(Color("48565c") if fair else p.iris))
	eye.set_shader_parameter("dark", p.dark)
	eye.set_shader_parameter("blind", p.blind)
	eye.set_shader_parameter("look_aside", p.look)
	return {"skin": skin, "eye": eye, "strands": _strands(_hair_color(p.hc), "locks"),
		"fine": _strands(_hair_color(p.hc) * 0.85, "locks_fine"), "brow": _strands(_hair_color(p.hc).lerp(Vector3(0.034, 0.020, 0.012), 0.5), "locks_fine"), "lidshade": _shaded("martial_lid_shade", LID_SHADER),
		"tear": _shaded("martial_tear", TEAR_SHADER, {}, 1),
		"lashes": _shaded("martial_lashes", LASH_SHADER, {"tint": Vector3(0.012, 0.008, 0.006), "tex_strands": load(DIR + "martial_lashes.png")}, 2),
		"cloth": _plain_material(p.cloth if p.cloth != null else Color.WHITE, 0.95),
		"teeth": _plain_material(Color.WHITE, 0.45), "patch": _plain_material(Color(0.115, 0.080, 0.058), 0.7),
		"wart": _plain_material((p.skin as Color).lerp(Color(0.45, 0.20, 0.16), 0.45), 0.6)}


## Hair, eyebrows and beards are all locks of single hairs (tools/martial/human/hairgen2.py).
static func _strands(c: Vector3, picture: String) -> ShaderMaterial:
	var key := picture + str(c)
	if not _plain.has(key):
		_plain[key] = _shaded("martial_strands", HAIR_SHADER, {"tint": c, "tex_strands": load(DIR + "martial_%s.png" % picture)}, 3)
	return _plain[key]


static func _plain_material(c: Color, rough: float) -> StandardMaterial3D:
	var key := "%s%.2f" % [c.to_html(), rough]
	if not _plain.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.vertex_color_use_as_albedo = true
		m.roughness = rough
		m.metallic_specular = 0.15 if rough > 0.6 else 0.4
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_plain[key] = m
	return _plain[key]
