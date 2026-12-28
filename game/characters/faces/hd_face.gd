extends RefCounted
## The sculpted head for looks marked HD_FACE (hero_martial.gd): the same face codes as face_kit.gd, but every
## part of the character creator moves a real sculpted head instead of picking flat facets. The head, its sliders,
## the hairstyles and the beards come from assets/characters/hero/martial/martial_face.res (tools/build_martial.gd).
## A character without a face code gets the Martial's own face and hair.

const Kit := preload("res://game/characters/faces/face_kit.gd")
const Parts := preload("res://game/characters/faces/face_parts.gd")
const DIR := "res://assets/characters/hero/martial/"
const DATA := DIR + "martial_face.res"
const SKIN_SHADER := preload("res://assets/characters/hero/martial/face_skin.gdshader")
const STRANDS_SHADER := preload("res://assets/characters/hero/martial/strands.gdshader")
const HAIR_SHADER := preload("res://assets/characters/hero/martial/hair.gdshader")
const EYE_SHADER := preload("res://assets/characters/hero/martial/eye.gdshader")
## The skin colour the texture is painted in (same as face_kit.gd skin_material).
const PAINTED := Color(0.625, 0.450, 0.320)

static var _cache := {}
static var _base_normals := PackedVector3Array()
static var _plain := {}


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
	var look := _materials(p)
	var hair := "hero" if int(choice.hair) == 13 else str(int(choice.hair))
	var beard := "hero" if int(choice.beard) == 10 else str(int(choice.beard))
	var open := _build(p, beard, look, false, "")
	var bald := int(choice.hair) == 1
	# the head to wear under a helmet is made when the first helmet goes on (make_helm)
	var helm := ArrayMesh.new()
	helm.set_meta(&"later", [p, beard, look, "" if bald else "cap"])
	var out := {"head": open.mesh, "helm": helm, "hair": _hair("hair_" + hair, open.moved, look)}
	if _cache.size() > 16:
		_cache.clear()
	_cache[code] = out
	return out


static func make_helm(mesh: Mesh) -> void:
	if not mesh.has_meta(&"later"):
		return
	var how: Array = mesh.get_meta(&"later")
	mesh.remove_meta(&"later")
	_build(Kit.under_helmet(how[0]), how[1], how[2], true, how[3], mesh)


## Face-kit numbers -> how far each sculpted slider goes.
static func sliders(p: Dictionary, helmet: bool) -> Dictionary:
	var open: float = (p.eH - 1.0) * 0.33 - (p.lid - 0.25) * 0.50 - 0.19
	var s := {
		"w": (p.w - 1.0) * 0.8, "d": p.d - 1.0, "crown": (p.crown - 1.0) * 0.55, "long": (p.long - 1.0) * 0.6, "jaw": (p.jaw - 1.0) * 0.7,
		"cheek": p.cheek * 0.6, "temple": p.temple * 0.55, "slope": p.slope * 0.8, "ridge": (p.ridge - 1.0) * 0.7, "fat": p.fat * 0.7, "dbl": p.dbl * 0.8,
		"chin": p.chin * 0.7, "chinW": p.chinW * 0.6, "drop": p.drop * 0.6, "cleft": p.cleft,
		"bIn": p.bIn - 0.4, "bMid": p.bMid - 0.9, "bOut": p.bOut - 0.4, "aB": p.aB * 0.8,
		"lidU": clampf(open, -0.42, 0.34), "lidL": clampf(-open * 0.4, -0.12, 0.16), "aE": clampf((1.0 - p.aE) * 0.55, 0.0, 0.36),
		"eW": (p.eW - 1.0) * 0.5, "eX": (p.eX - 3.2) * 0.6, "eT": p.eT, "bag": p.bag - 0.25,
		"nTop": p.nTop, "nLen": (p.nLen - 6.3) * 0.6, "nOut": (p.nOut - 2.0) * 0.6, "nW": (p.nW - 2.0) * 0.55, "nB": p.nB - 0.5, "hump": p.hump * 0.65,
		"tip": p.tip - 0.5, "nDrop": p.nDrop * 0.65, "bent": p.bent * 0.7,
		"mW": (p.mW - 2.5) * 0.2, "mC": p.mC * 0.8, "mS": p.mS * 0.8, "lU": p.lU - 0.5, "lL": p.lL - 0.65, "lOut": p.lOut - 0.45, "mO": p.mO - 0.07,
		"ear": p.ear - 1.0, "earOut": p.earOut * 0.6, "earBad": p.earBad, "tuck": 1.0 if helmet else 0.0,
		# only the eyebrow hair has these
		"bW": p.bW - 1.0, "bW2": p.bW2 - 0.7, "bLen": (p.bLen - 6.0) * 0.8, "bGap": p.bGap - 0.9, "bT": p.bT - 0.7,
	}
	var who := int(p.get("who", 0))
	if who > 0:   # a head shape is a person of their own (tools/martial/pipeline/scan.py); the old numbers only push it a little
		for k: String in ["w", "d", "crown", "long", "jaw", "cheek", "temple", "slope", "ridge", "fat"]:
			s[k] *= 0.35
		s["who%d" % who] = 1.0
	for k: String in s.keys():
		if absf(s[k]) < 0.004:
			s.erase(k)
	return s


static func _data() -> Dictionary:
	return (load(DATA) as Resource).parts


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


static func _build(p: Dictionary, beard: String, look: Dictionary, helmet: bool, cap: String, mesh := ArrayMesh.new()) -> Dictionary:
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
	var colors := PackedColorArray()
	colors.resize(v.size())
	for i in v.size():
		n[i] = (made[i] + n[i] - _base_normals[i]).normalized()
		colors[i] = Color(smoothstep(1.530, 1.590, v0[i].y), 0.0, 0.0)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = colors
	_surface(mesh, arr, look.skin)
	_part(mesh, data["eyes"], s, moved, look.eye)
	if data.has("lashes") and p.dark < 0.5:
		_part(mesh, data["lashes"], s, moved, look.patch)
	if p.bW > 0.0:
		_part(mesh, data["brow"], s, moved, look.brow)
	if data.has("beard_" + beard):
		_part(mesh, data["beard_" + beard], s, moved, look[data["beard_" + beard].mat])
	if cap != "" and data.has(cap):
		_part(mesh, data[cap], s, moved, look.hair)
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
	if (data[part].mat as String).begins_with("strands"):   # dark scalp under the strands
		_part(mesh, data["cap"], {}, moved, look.hair)
	_part(mesh, data[part], {}, moved, look[data[part].mat])
	return mesh


## Adds a part that rides on the skin: it moves with the skin points nearest to it, plus its own sliders.
static func _part(mesh: ArrayMesh, part: Dictionary, s: Dictionary, moved: PackedVector3Array, mat: Material) -> void:
	var arr: Array = part.arrays.duplicate()
	var d := _moved(part, s)
	if part.has("follow"):
		var at: PackedInt32Array = part.follow[0]
		var w: PackedFloat32Array = part.follow[1]
		for i in d.size():
			var k := i * 4
			d[i] += moved[at[k]] * w[k] + moved[at[k + 1]] * w[k + 1] + moved[at[k + 2]] * w[k + 2] + moved[at[k + 3]] * w[k + 3]
	arr[Mesh.ARRAY_VERTEX] = _add(arr[Mesh.ARRAY_VERTEX], d)
	_surface(mesh, arr, mat)


static func _surface(mesh: ArrayMesh, arr: Array, mat: Material) -> void:
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


static func _linear(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


## The texture's skin turned into this skin colour.
static func skin_ratio(c: Color) -> Vector3:
	var want := _linear(c)
	var have := _linear(PAINTED)
	return Vector3(want.x / have.x, want.y / have.y, want.z / have.z)


## The bare body's skin in the face's colour. Skin that runs in under collars and cuffs is drawn a little further back.
static func body_skin(piece: String, painted: Material, code: String, look: String) -> Material:
	var said: Dictionary = (load(preload("res://assets/equipment/eq_outcast.gd").LOOKS[look][1]) as GDScript).get_script_constant_map()
	var depth: float = said.get("SKIN_TUCK", {}).get(piece, 0.0)
	if depth <= 0.0:
		return Kit.skin_material(painted, code)
	var c := Kit.skin_color(code)
	var key := "skin%s%.3f" % [c.to_html(), depth]
	if not _plain.has(key):
		var m := ShaderMaterial.new()
		m.resource_name = "martial_skin_tucked"
		m.shader = load(DIR + "tucked.gdshader")
		for t in ["albedo", "normal", "orm"]:
			m.set_shader_parameter("tex_" + t, load(DIR + "martial_skin_%s.png" % t))
		m.set_shader_parameter("tint", skin_ratio(c))
		m.set_shader_parameter("shine", 0.32)
		m.set_shader_parameter("depth", depth)
		_plain[key] = m
	return _plain[key]


static func _materials(p: Dictionary) -> Dictionary:
	var skin := ShaderMaterial.new()
	skin.resource_name = "martial_face"
	skin.shader = SKIN_SHADER
	for t in ["albedo", "normal", "orm"]:
		skin.set_shader_parameter("tex_" + t, load(DIR + "martial_skin_%s.png" % t))
	skin.set_shader_parameter("tex_marks_a", load(DIR + "martial_face_marks_a.png"))
	skin.set_shader_parameter("tex_marks_b", load(DIR + "martial_face_marks_b.png"))
	skin.set_shader_parameter("tint", skin_ratio(p.skin))
	skin.set_shader_parameter("hair", _linear(p.hc))
	skin.set_shader_parameter("ruddy", clampf((p.ruddy - 0.12) * 1.5, -0.3, 1.0))
	skin.set_shader_parameter("nose_red", clampf((p.nRed - 0.12) * 1.1, -0.3, 1.0))
	skin.set_shader_parameter("stubble", clampf(p.stub * 1.5 + (0.50 if p.beard != null else 0.0), 0.0, 0.75))
	skin.set_shader_parameter("wrinkles", p.wrink)
	skin.set_shader_parameter("scar_eye", 1.0 if p.scar == 1.0 else 0.0)
	skin.set_shader_parameter("scar_cheek", 1.0 if p.scar == 2.0 else 0.0)
	skin.set_shader_parameter("freckles", p.freck)
	skin.set_shader_parameter("soot", p.soot)
	skin.set_shader_parameter("pale", p.pale)
	var eye := ShaderMaterial.new()
	eye.shader = EYE_SHADER
	# fair skin comes with grey-blue eyes, unless the eyes chosen have a colour of their own
	var fair: bool = p.skin == Parts.SKINS[0] and p.iris == Parts.BASE.iris
	eye.set_shader_parameter("iris", _linear(Color("48565c") if fair else p.iris))
	eye.set_shader_parameter("dark", p.dark)
	eye.set_shader_parameter("blind", p.blind)
	eye.set_shader_parameter("look_aside", p.look)
	return {"skin": skin, "eye": eye, "hair": _hair_material(p.hc),
		"strands1": _strands_material(p.hc, "strands1"), "strands2": _strands_material(p.hc, "strands2"),
		"strands3": _strands_material(p.hc, "strands3"), "strands4": _strands_material(p.hc, "strands4"),
		"brow": _strands_material(p.hc, "brow"), "beard": _strands_material(p.hc, "beard"), "cloth": _plain_material(p.cloth if p.cloth != null else Color.WHITE, 0.95),
		"teeth": _plain_material(Color.WHITE, 0.45), "patch": _plain_material(Color(0.115, 0.080, 0.058), 0.7),
		"wart": _plain_material((p.skin as Color).lerp(Color(0.45, 0.20, 0.16), 0.45), 0.6)}


static func _hair_material(c: Color) -> ShaderMaterial:
	var key := "hair" + c.to_html()
	if not _plain.has(key):
		var m := ShaderMaterial.new()
		m.resource_name = "martial_hair"
		m.shader = HAIR_SHADER
		m.set_shader_parameter("tex_strands", load(DIR + "martial_hair.png"))
		m.set_shader_parameter("tex_normal", load(DIR + "martial_hair_n.png"))
		m.set_shader_parameter("tint", _linear(c))
		_plain[key] = m
	return _plain[key]


## Single hairs with soft ends: the ready-made hair and eyebrows (tools/martial/pipeline/mhair.py) and the beards.
static func _strands_material(c: Color, set_name: String) -> ShaderMaterial:
	var key := set_name + c.to_html()
	if not _plain.has(key):
		var m := ShaderMaterial.new()
		m.resource_name = "martial_" + set_name
		m.shader = STRANDS_SHADER
		m.set_shader_parameter("tex_strands", load(DIR + "martial_%s.png" % set_name))
		if set_name == "beard":
			m.set_shader_parameter("tex_normal", load(DIR + "martial_beard_n.png"))
			m.set_shader_parameter("relief", 0.8)
			m.set_shader_parameter("solid", 1.0)
		m.set_shader_parameter("tint", _linear(c))
		_plain[key] = m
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
