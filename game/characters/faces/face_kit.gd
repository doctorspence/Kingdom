extends RefCounted
## Builds a simple low-poly head from the face kit (parts in face_parts.gd): flat facets, painted in
## vertex colours, on the game's shared head shape and the Head bone. Used by the player (character
## creation) and the bandits (bandit_faces.gd). The look comes from docs/faces/concept_kit/index.html.
##
## A face is saved and sent to friends as a short code: one number per part in Parts.ORDER, then the
## skin and the hair colour, joined by dots. "" = no kit face (characters made before the kit).

const Parts := preload("res://game/characters/faces/face_parts.gd")

## Where the head sits on the skeleton: same numbers as bandit_body.gd HEAD_Z, HEAD_PIVOT, HEAD_SCALE.
const EYE := Vector3(0.0, 1.70, -0.004)
const PIVOT := Vector3(0.0, 1.569, 0.0)
const SCALE := 0.9
## Parts that set the same number add up instead of the last one winning.
const SUMS := ["drop", "fat", "chin"]

static var _material: StandardMaterial3D
static var _cache := {}
static var _headless := {}


# ------------------------------------------------------------------ codes

static func default_choice() -> Dictionary:
	var o := {"skin": 0, "hair_color": 1}
	for k in Parts.ORDER:
		o[k] = 0
	return o


static func encode(choice: Dictionary) -> String:
	var out := PackedStringArray()
	for k in Parts.ORDER:
		out.append(str(int(choice.get(k, 0))))
	out.append(str(int(choice.get("skin", 0))))
	out.append(str(int(choice.get("hair_color", 0))))
	return ".".join(out)


## Codes come from saves and from other players, so every number is checked. {} = not a face.
static func decode(code: String) -> Dictionary:
	if code.length() > 64:
		return {}
	var bits := code.split(".")
	if bits.size() != Parts.ORDER.size() + 2:
		return {}
	for b in bits:
		if not b.is_valid_int():
			return {}
	var o := {}
	for i in Parts.ORDER.size():
		o[Parts.ORDER[i]] = clampi(bits[i].to_int(), 0, Parts.PARTS[Parts.ORDER[i]].size() - 1)
	o["skin"] = clampi(bits[-2].to_int(), 0, Parts.SKINS.size() - 1)
	o["hair_color"] = clampi(bits[-1].to_int(), 0, Parts.HAIRS.size() - 1)
	return o


static func skin_color(code: String) -> Color:
	var o := decode(code)
	return Parts.SKINS[o.skin] if not o.is_empty() else Parts.SKINS[1]


## Mostly quiet parts and one loud one: what gives a simple head its character.
static func random_choice() -> Dictionary:
	var o := {"skin": randi() % (Parts.SKINS.size() - 1), "hair_color": randi() % Parts.HAIRS.size()}
	var loud: String = Parts.ORDER[randi() % (Parts.ORDER.size() - 1)]
	for k in Parts.ORDER:
		var pool := []
		for i in Parts.PARTS[k].size():
			if Parts.PARTS[k][i][2] == (k == loud):
				pool.append(i)
		o[k] = pool.pick_random()
	o["mood"] = 0
	if loud != "marks" and randf() < 0.6:
		o["marks"] = 0
	return o


## A lucky face for the sculpted head: from its short list only, mostly without marks.
static func random_pick() -> Dictionary:
	var o := default_choice()
	for k: String in Parts.PICKS:
		o[k] = (Parts.PICKS[k] as Array).pick_random()[0]
	if randf() < 0.6:
		o["marks"] = 0
	o["skin"] = randi() % (Parts.SKINS.size() - 1)
	o["hair_color"] = randi() % Parts.HAIRS.size()
	return o


## The numbers build() reads, from a choice of parts.
static func params(choice: Dictionary) -> Dictionary:
	var p: Dictionary = Parts.BASE.duplicate()
	var jaw := 1.0
	var sums := {}
	for k: String in Parts.ORDER:
		if k == "mood":
			continue
		var d: Dictionary = Parts.PARTS[k][int(choice.get(k, 0))][1]
		p.merge(d, true)
		jaw *= float(d.get("jaw", 1.0))
		for s in SUMS:
			sums[s] = float(sums.get(s, 0.0)) + float(d.get(s, 0.0))
	p.jaw = jaw
	p.merge(sums, true)
	p.drop = maxf(p.drop, -1.0)
	p.skin = Parts.SKINS[int(choice.get("skin", 1))]
	p.hc = Parts.HAIRS[int(choice.get("hair_color", 1))]
	return with_mood(p, int(choice.get("mood", 0)))


static func with_mood(p: Dictionary, mood: int) -> Dictionary:
	var m: Dictionary = Parts.PARTS["mood"][mood][1]
	for k in m:
		if k == "e":
			p.eH *= m.e
		else:
			p[k] += m[k]
	p.lid = clampf(p.lid, 0.0, 1.0)
	p.mW = maxf(p.mW, 1.0)
	if m.get("e", 1.0) < 0.6:
		p.aE = 1.0
	return p


## The same face made to fit inside a helmet or hood: no tall crown, wide ears or hair to poke through.
static func under_helmet(p: Dictionary) -> Dictionary:
	var q := p.duplicate()
	q.crown = minf(q.crown, 0.95)
	q.w = minf(q.w, 1.0)
	q.temple = maxf(q.temple, 0.0)
	q.cheek = minf(q.cheek, 0.3)
	q.fat = minf(q.fat, 0.5)
	q.ear = minf(q.ear, 0.8)
	q.earOut = 0.0
	q.slope = maxf(q.slope, 0.0)
	q.bT = minf(q.bT, 0.8)
	return q


## Everything a worn face needs: {"head", "helm" (head under a helmet), "hair" (null if bald)}.
static func meshes(code: String, slender := false) -> Dictionary:
	var key := code + ("f" if slender else "")
	if _cache.has(key):
		return _cache[key]
	var choice := decode(code)
	if choice.is_empty():
		return {}
	var p := params(choice)
	var made := build(p, slender)
	var out := {"head": made.head, "hair": made.hair, "helm": build(under_helmet(p), slender).head}
	if _cache.size() > 24:
		_cache.clear()
	_cache[key] = out
	return out


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.resource_name = "face_kit"
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.96
		_material.metallic_specular = 0.08
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _material


## The skeleton's rest pose, so the head's bone numbers are the skeleton's own.
static func bind_skin() -> Skin:
	if not _headless.has("skin"):
		_headless["skin"] = preload("res://assets/equipment/eq_armor.gd").make_skin()
	return _headless["skin"]


## A painted body material tinted to the face's skin. The bodies are painted in bandit_paint.gd's "skin".
static func skin_material(painted: Material, code: String) -> Material:
	var src := painted as StandardMaterial3D
	if src == null:
		return painted
	var key := "%d/%s" % [src.get_instance_id(), skin_color(code).to_html()]
	if not _headless.has(key):
		var want := skin_color(code).srgb_to_linear()
		var have := Color(0.625, 0.450, 0.320).srgb_to_linear()
		var m := src.duplicate() as StandardMaterial3D
		m.albedo_color = Color(want.r / have.r, want.g / have.g, want.b / have.b).linear_to_srgb()
		_headless[key] = m
	return _headless[key]


## A copy of `mesh` without the triangles that follow the Head bone (the plain mannequin's own head).
static func without_head(mesh: Mesh, skin: Skin, sk: Skeleton3D) -> ArrayMesh:
	if _headless.has(mesh):
		return _headless[mesh]
	var head_binds := {}
	for b in skin.get_bind_count():
		var bone := skin.get_bind_bone(b)
		if skin.get_bind_name(b) != &"":
			bone = sk.find_bone(skin.get_bind_name(b))
		if bone >= 0 and sk.get_bone_name(bone) == "Head":
			head_binds[b] = true
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var per := bones.size() / n
		var on_head := PackedByteArray()
		on_head.resize(n)
		for v in n:
			var w := 0.0
			for k in per:
				if head_binds.has(bones[v * per + k]):
					w += weights[v * per + k]
			on_head[v] = 1 if w > 0.6 else 0
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			if on_head[idx[t]] + on_head[idx[t + 1]] + on_head[idx[t + 2]] < 3:
				keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
		if keep.is_empty():
			continue
		a[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	_headless[mesh] = out
	return out


# ------------------------------------------------------------------ building

## Builds the meshes for a set of numbers: {"head": ArrayMesh, "hair": ArrayMesh or null}.
static func build(p: Dictionary, slender := false) -> Dictionary:
	var b := Builder.new()
	b.p = p
	b.bones_at = _bone_numbers()
	b.mat = material()
	b.run()
	return {"head": b.mesh("head", slender), "hair": b.mesh("hair", slender)}


static func _bone_numbers() -> Vector2i:
	if not _headless.has("bones"):
		var rig: Node = (load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate()
		var sk: Skeleton3D = rig.find_children("*", "Skeleton3D", true, false)[0]
		_headless["bones"] = Vector2i(sk.find_bone("Head"), sk.find_bone("neck_01"))
		rig.free()
	return _headless["bones"]


class Builder:
	var p: Dictionary
	var bones_at: Vector2i   # Head, neck_01
	var mat: Material
	var out := {"head": [PackedVector3Array(), PackedColorArray()], "hair": [PackedVector3Array(), PackedColorArray()]}
	var part := "head"
	var rows: Array = []
	var skin: Color
	var hc: Color
	var count := 0

	func mesh(which: String, slender: bool) -> ArrayMesh:
		var src: PackedVector3Array = out[which][0]
		if src.is_empty():
			return null
		var n := src.size()
		var v := PackedVector3Array()
		var nor := PackedVector3Array()
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		v.resize(n)
		nor.resize(n)
		bones.resize(n * 4)
		weights.resize(n * 4)
		for i in n:
			var q := EYE + src[i] * 0.01
			q = PIVOT + (q - PIVOT) * SCALE
			if slender:
				q += Vector3(0.0, 0.0, 0.016)
			v[i] = q
			# long hair gives a little to the neck
			var neck := smoothstep(1.60, 1.50, q.y) * 0.35 if which == "hair" else 0.0
			bones[i * 4] = bones_at.x
			bones[i * 4 + 1] = bones_at.y
			weights[i * 4] = 1.0 - neck
			weights[i * 4 + 1] = neck
		for i in range(0, n, 3):
			var f := (v[i + 2] - v[i]).cross(v[i + 1] - v[i]).normalized()
			nor[i] = f
			nor[i + 1] = f
			nor[i + 2] = f
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = nor
		a[Mesh.ARRAY_COLOR] = out[which][1]
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, mat)
		return m

	## One triangle, turned to face away from `inside`.
	func tri(a: Vector3, b: Vector3, c: Vector3, k: Color, inside := Vector3(0, 0, -1)) -> void:
		var n := (b - a).cross(c - a)
		if n.length() < 1e-5:
			return
		count += 1
		if n.dot((a + b + c) / 3.0 - inside) > 0.0:   # Godot's front faces run clockwise
			var t := b
			b = c
			c = t
		var h := fposmod(absf(sin(count * 12.9898) * 43758.5), 1.0)
		k = shade(k, 0.97 + h * 0.06)
		out[part][0].append_array([a, b, c])
		out[part][1].append_array([k, k, k])

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, k: Color, inside := Vector3(0, 0, -1)) -> void:
		tri(a, b, c, k, inside)
		tri(a, c, d, k, inside)

	func shade(c: Color, k: float) -> Color:
		return Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0))

	func at(y: float) -> Array:
		y = clampf(y, rows[0][0], rows[11][0])
		var i := 0
		while i < 10 and rows[i + 1][0] < y:
			i += 1
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		var t: float = (y - a[0]) / (b[0] - a[0])
		return [y, lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t), lerpf(a[4], b[4], t)]

	## The 12 corners of the head at a height, from the back round his left side to the front and back.
	func ring(r: Array, m := 0.0) -> Array:
		var w: float = r[1] + m
		var f: float = r[2] + m
		var b: float = r[3] - m
		var fw: float = r[4] + m * 0.6
		return [Vector2(0, b), Vector2(w * 0.62, b * 0.88), Vector2(w * 0.94, b * 0.42), Vector2(w, f * 0.08), Vector2(w * 0.9, f * 0.6),
			Vector2(fw, f * 0.91), Vector2(0, f), Vector2(-fw, f * 0.91), Vector2(-w * 0.9, f * 0.6), Vector2(-w, f * 0.08),
			Vector2(-w * 0.94, b * 0.42), Vector2(-w * 0.62, b * 0.88)]

	func face_z(x: float, y: float) -> float:
		var r := at(y)
		var a := absf(x)
		var fw: float = r[4]
		var f: float = r[2]
		if a <= fw:
			return lerpf(f, f * 0.91, a / fw)
		return lerpf(f * 0.91, f * 0.6, clampf((a - fw) / (r[1] * 0.9 - fw), 0.0, 1.0))

	## A point on the face, `o` in front of it.
	func on(x: float, y: float, o: float) -> Vector3:
		return Vector3(x, y, face_z(x, y) + o)

	func patch(pts: Array, k: Color, o := 0.16) -> void:
		for i in range(1, pts.size() - 1):
			tri(on(pts[0].x, pts[0].y, o), on(pts[i].x, pts[i].y, o), on(pts[i + 1].x, pts[i + 1].y, o), k)

	func run() -> void:
		skin = (p.skin as Color).lerp(Color(0.83, 0.82, 0.76), p.pale)
		hc = p.hc
		_shape()
		_skull()
		for s: float in [1.0, -1.0]:
			_eye(s)
			_brow(s)
			_ear(s)
		_nose()
		_mouth()
		_beard()
		_marks()
		part = "hair"
		if not p.bald:
			_hair()

	func _shape() -> void:
		for h: Array in Parts.HEAD:
			var y: float = h[0]
			var w: float = h[1]
			var f: float = h[2]
			var b: float = h[3]
			var fw: float = h[4]
			var lo := 1.0 - smoothstep(-9.5, -2.0, y)
			var ch := 1.0 - smoothstep(-12.0, -6.5, y)
			var up := smoothstep(2.0, 12.0, y)
			var ck := exp(-pow((y + 3.4) / 3.2, 2.0))
			var tp := exp(-pow((y - 5.0) / 3.5, 2.0))
			var ft := 1.0 - smoothstep(-12.0, 1.0, y)
			var jaw := lerpf(1.0, p.jaw, lo)
			w = w * p.w * jaw + p.cheek * ck - p.temple * tp + p.fat * ft
			fw = fw * p.w * jaw + p.cheek * ck * 0.7 + p.chinW * ch + p.fat * ft * 0.4
			f = f * p.d + p.chin * ch - p.slope * up * 3.0 + p.fat * ft * 0.15
			if is_equal_approx(y, 1.2):
				f += (p.ridge - 1.0) * 0.9
			if is_equal_approx(y, -13.4):
				f += p.dbl * 2.0
				w += p.dbl * 1.6
				fw += p.dbl
			fw = maxf(fw, 0.3)
			w = maxf(w, fw + 0.2)
			y = y * p.crown if y > 0.0 else y * lerpf(1.0, p.long, smoothstep(0.0, 8.0, -y)) - (p.drop + p.mO * 0.55) * ch
			rows.append([y, w, f, b * p.d, fw])

	func _zone(i: int, y: float) -> Color:
		var k := skin
		if i >= 4 and i <= 7 and y > -3.5 and y < 1.0:
			k = shade(k, 0.9)
		if (i == 4 or i == 7) and y > -9.0 and y < -3.0:
			k = k.lerp(shade(skin, 0.78), 0.5)
		if i >= 4 and i <= 7 and y > -7.0 and y < -1.0:
			k = k.lerp(Color(0.72, 0.27, 0.2) * skin.v / 0.8, p.ruddy)
		if i >= 3 and i <= 8 and y < -5.5:
			k = k.lerp(shade(hc, 0.9), p.stub)
		if p.soot > 0.0 and (i * 7 + roundi(y) * 3) % 5 < 2:
			k = k.lerp(Color(0.16, 0.14, 0.12), p.soot)
		# the scalp is painted in the hair's colour, so no skin shows between the locks (or in a hood)
		if (not p.bald or p.get("scalp", false)) and p.band <= 0.0:
			var line := maxf(p.hair[mini(5, absi(i - 6))], p.hair[mini(5, absi((i + 1) % 12 - 6))])
			if y > line + 0.4:
				k = shade(p.cloth if p.cloth != null else hc, 0.85)
		k.a = 1.0
		return k

	func _skull() -> void:
		for j in 11:
			var a := ring(rows[j])
			var b := ring(rows[j + 1])
			var y0: float = rows[j][0]
			var y1: float = rows[j + 1][0]
			var paint_y: float = (Parts.HEAD[j][0] + Parts.HEAD[j + 1][0]) * 0.5
			for i in 12:
				var k := (i + 1) % 12
				quad(Vector3(a[i].x, y0, a[i].y), Vector3(a[k].x, y0, a[k].y), Vector3(b[k].x, y1, b[k].y), Vector3(b[i].x, y1, b[i].y),
						_zone(i, paint_y), Vector3(0, (y0 + y1) * 0.5, -1))
		var top := ring(rows[11])
		var under := ring(rows[0])
		var yt: float = rows[11][0]
		var yb: float = rows[0][0]
		for i in 12:
			var k := (i + 1) % 12
			tri(Vector3(top[i].x, yt, top[i].y), Vector3(top[k].x, yt, top[k].y), Vector3(0, yt + 0.2, -1), _zone(i, 13.0))
			tri(Vector3(under[i].x, yb, under[i].y), Vector3(under[k].x, yb, under[k].y), Vector3(0, yb - 0.05, 2), shade(skin, 0.7), Vector3(0, yb + 3.0, 2))

	## A raised strip through three points (a brow, half a moustache).
	func bar(pts: Array, widths: Array, thick: float, k: Color) -> void:
		var s := []
		for i in 3:
			var x: float = pts[i].x
			var y: float = pts[i].y
			var w: float = widths[i] * 0.5
			var z := face_z(x, y)
			s.append([Vector3(x, y + w, z - 0.4), Vector3(x, y + w, z + thick * 0.7), Vector3(x, y - w, z + thick), Vector3(x, y - w, z - 0.4)])
		for i in 2:
			var mid: Vector2 = (pts[i] + pts[i + 1]) * 0.5
			for j in 3:
				quad(s[i][j], s[i][j + 1], s[i + 1][j + 1], s[i + 1][j], k, Vector3(mid.x, mid.y, 0))
		for e: int in [0, 2]:
			quad(s[e][0], s[e][1], s[e][2], s[e][3], k, Vector3(pts[1].x, pts[1].y, s[e][0].z))

	func _brow(s: float) -> void:
		if p.bW <= 0.0:
			return
		var asy: float = p.aB if s > 0.0 else 0.0
		var g: float = p.bGap
		var l := minf(p.bLen, at(p.bOut)[4] + 0.7)
		bar([Vector2(s * g, p.bIn + asy), Vector2(s * ((g + l) * 0.5 + 0.4), p.bMid + asy), Vector2(s * l, p.bOut + asy * 0.6)],
				[p.bW, (p.bW + p.bW2) * 0.5 + 0.1, p.bW2 * 0.7], p.bT, shade(hc, 0.8))

	func _eye(s: float) -> void:
		var w: float = 1.55 * p.eW
		var h: float = 0.82 * p.eH * (p.aE if s > 0.0 else 1.0)
		var ex: float = p.eX
		var pt := func(x: float, y: float, o: float) -> Vector3: return on(s * (ex + x), -1.15 + y + x * p.eT, o)
		if p.patch > 0.0 and s > 0.0:
			var cloth := Color(0.12, 0.10, 0.09)
			var q := []
			for c: Vector2 in [Vector2(-2.1, 1.3), Vector2(2, 1.5), Vector2(2.2, -0.9), Vector2(0.2, -2.4), Vector2(-1.9, -1)]:
				q.append(on(ex + c.x, -1.15 + c.y, 0.75))
			for i in range(1, 4):
				tri(q[0], q[i], q[i + 1], cloth)
			quad(on(1.6, 0.4, 0.6), on(1.6, 1, 0.6), on(-3, 3.9, 0.6), on(-3, 3.2, 0.6), cloth)
			quad(on(-3, 3.2, 0.6), on(-3, 3.9, 0.6), on(-6.6, 6.2, 0.7), on(-6.6, 5.5, 0.7), cloth)
			return
		var white := Color(0.09, 0.07, 0.06) if p.dark > 0.0 else Color(0.78, 0.74, 0.64)
		var e := []
		for c: Vector2 in [Vector2(-w, -0.05), Vector2(-w * 0.45, h), Vector2(w * 0.4, h * 0.92), Vector2(w, 0.1), Vector2(w * 0.35, -h * 0.8), Vector2(-w * 0.5, -h * 0.75)]:
			e.append(pt.call(c.x, c.y, 0.18))
		for i in range(1, 5):
			tri(e[0], e[i], e[i + 1], white)
		if p.dark <= 0.0:
			var iw := minf(0.62, w * 0.42)
			var ih := minf(h, 0.95)
			var lx: float = p.look * s
			quad(pt.call(lx - iw, ih * 0.9, 0.27), pt.call(lx + iw, ih * 0.9, 0.27), pt.call(lx + iw * 0.9, -ih * 0.72, 0.27), pt.call(lx - iw * 0.9, -ih * 0.72, 0.27),
					Color(0.72, 0.76, 0.74) if p.blind > 0.0 and s > 0.0 else p.iris)
		# the upper lid hangs over the eye
		var hang: float = p.lid * h * 1.7
		var lo := [Vector2(-w * 1.08, -0.02), Vector2(-w * 0.45, h - hang), Vector2(w * 0.4, h * 0.92 - hang), Vector2(w * 1.12, 0.04)]
		var hi := [Vector2(-w * 1.08, 0.3), Vector2(-w * 0.45, h + 0.42), Vector2(w * 0.4, h * 0.92 + 0.42), Vector2(w * 1.12, 0.42)]
		for i in 3:
			quad(pt.call(lo[i].x, lo[i].y, 0.42), pt.call(lo[i + 1].x, lo[i + 1].y, 0.42), pt.call(hi[i + 1].x, hi[i + 1].y, 0.2), pt.call(hi[i].x, hi[i].y, 0.2), shade(skin, 0.74))
		var bag: float = p.bag
		if bag > 0.05:
			var k := skin.lerp(Color(0.38, 0.22, 0.22), minf(0.22 + bag * 0.3, 0.8))
			for q: Array in [[Vector2(-w * 0.9, -0.15), Vector2(-w * 0.4, -h * 0.8)], [Vector2(-w * 0.4, -h * 0.8), Vector2(w * 0.4, -h * 0.85)], [Vector2(w * 0.4, -h * 0.85), Vector2(w * 0.95, -0.05)]]:
				quad(pt.call(q[0].x, q[0].y, 0.2), pt.call(q[1].x, q[1].y, 0.2), pt.call(q[1].x, q[1].y - bag * 1.6, 0.12), pt.call(q[0].x, q[0].y - bag * 1.1, 0.12), k)

	func _ear(s: float) -> void:
		var bad: float = p.earBad
		var q: float = p.ear * (1.0 if s < 0.0 else 1.0 + bad * 0.25)
		var r: float = at(-2.6)[1] - 0.3
		var o: float = p.earOut
		var rim := []
		for c: Vector3 in [Vector3(0, 3, 1.2), Vector3(1.6 + o, 3.4, -1.6), Vector3(1.9 + o * 1.3, 0.8, -2.7), Vector3(1.0 - (0.9 if bad > 0.0 and s > 0.0 else 0.0) + o * 0.7, -1.4, -2.2), Vector3(0.2, -3, -0.2), Vector3(0, -1.2, 1.4)]:
			rim.append(Vector3(s * (r + c.x * q), -2.4 + c.y * q, -1.6 + c.z * q))
		var mid := Vector3(s * (r + 0.3 * q + o * 0.4), -2.2, -2)
		for i in 6:
			var k := (i + 1) % 6
			tri(rim[i], rim[k], mid, shade(skin, 0.92 if i < 3 else 0.78), Vector3(0, -2, -1))
			tri(rim[i], rim[k], Vector3(s * (r - 1.0), -2.4, -3), shade(skin, 0.75), Vector3(s * r, -2, 2))

	func _nose() -> void:
		var y0: float = 0.1 + p.nTop
		var y2: float = y0 - p.nLen
		var ys := [y0, lerpf(y0, y2, 0.45), y2 + 0.5]
		var zs := [-0.1, p.nOut * 0.55 + p.hump, p.nOut]
		var base := [0.7, lerpf(0.8, p.nW, 0.45), p.nW]
		var ridge := [p.nB * 0.7, p.nB, p.tip]
		var xs := [0.0, p.bent, p.bent * 0.35]
		var sec := []
		for i in 3:
			var y: float = ys[i]
			var z := face_z(0, y)
			var wing := y - (0.35 if i == 2 else 0.0)
			var top: float = y - (p.nDrop if i == 2 else 0.0)
			var side := face_z(base[i], y) - 0.15
			sec.append([Vector3(xs[i] * 0.5 - base[i], wing, side), Vector3(xs[i] - ridge[i], top, z + zs[i]), Vector3(xs[i] + ridge[i], top, z + zs[i]), Vector3(xs[i] * 0.5 + base[i], wing, side)])
		var red := skin.lerp(Color(0.68, 0.22, 0.17) * (skin.v / 0.8), p.nRed)
		red.a = 1.0
		for i in 2:
			for j in 3:
				quad(sec[i][j], sec[i][j + 1], sec[i + 1][j + 1], sec[i + 1][j], red if i == 1 else skin.lerp(red, 0.4), Vector3(0, (ys[i] + ys[i + 1]) * 0.5, 0))
		var u: float = y2 - 0.25 - p.nDrop * 0.6
		var uz: float = p.nOut * 0.62
		var un := [Vector3(sec[2][0].x * 0.8, u + 0.1, face_z(1, u) - 0.1), Vector3(xs[2] - p.tip * 0.8, u, face_z(0, u) + uz),
				Vector3(xs[2] + p.tip * 0.8, u, face_z(0, u) + uz), Vector3(sec[2][3].x * 0.8, u + 0.1, face_z(1, u) - 0.1)]
		for j in 3:
			quad(sec[2][j], sec[2][j + 1], un[j + 1], un[j], shade(red, 0.9), Vector3(0, u + 0.5, 0))
		quad(un[0], un[1], un[2], un[3], shade(red, 0.45), Vector3(0, u + 3.0, 4))

	func _mouth() -> void:
		var my: float = p.mY * lerpf(1.0, p.long, 0.8)
		var open: float = p.mO
		var x := func(t: float) -> float: return t * p.mW
		var line := func(t: float) -> float: return my + p.mC * pow(absf(t), 1.5) + p.mS * t
		var up := func(t: float) -> float: return line.call(t) + open * 0.45 * (1.0 - t * t)
		var dn := func(t: float) -> float: return line.call(t) - open * (1.0 - t * t)
		var o := func(t: float) -> float: return p.lOut * (1.0 - absf(t) * 0.6)
		var lip := skin.lerp(Color(0.5, 0.2, 0.17) * (0.5 + skin.v * 0.6), 0.45)
		lip.a = 1.0
		var deep := 0.35 if open > 0.2 else 1.08
		for i in 4:
			var a := -1.0 + i * 0.5
			var b := a + 0.5
			var xa: float = x.call(a)
			var xb: float = x.call(b)
			var ua: float = up.call(a)
			var ub: float = up.call(b)
			var da: float = dn.call(a)
			var db: float = dn.call(b)
			var oa: float = o.call(a)
			var ob: float = o.call(b)
			quad(on(xa, ua, oa), on(xb, ub, ob), on(xb, ub + p.lU * (1.0 - absf(b) * 0.75), 0.12), on(xa, ua + p.lU * (1.0 - absf(a) * 0.75), 0.12), shade(lip, 0.85))
			quad(on(xa, da, oa), on(xb, db, ob), on(xb, db - p.lL * (1.0 - absf(b) * 0.8), 0.12), on(xa, da - p.lL * (1.0 - absf(a) * 0.8), 0.12), lip)
			quad(on(xa, ua + 0.1, 0.05 + oa * deep), on(xb, ub + 0.1, 0.05 + ob * deep), on(xb, db - 0.1, 0.05 + ob * deep), on(xa, da - 0.1, 0.05 + oa * deep), Color(0.165, 0.075, 0.063))
			if open > 0.35 and not (p.teeth == 2.0 and i == 2):
				var h := minf(0.75, open * 0.55)
				var ta := a * 0.86
				var tb := b * 0.86 - 0.03
				var ta_y: float = up.call(ta)
				var tb_y: float = up.call(tb)
				quad(on(x.call(ta), ta_y, 0.34 + o.call(ta) * 0.5), on(x.call(tb), tb_y, 0.34 + o.call(tb) * 0.5),
						on(x.call(tb), maxf(tb_y - h, dn.call(tb)), 0.4 + o.call(tb) * 0.5), on(x.call(ta), maxf(ta_y - h, dn.call(ta)), 0.4 + o.call(ta) * 0.5), Color(0.74, 0.69, 0.54))
		if p.cleft > 0.0:
			var y: float = rows[1][0]
			tri(on(-0.4, y + 1.3, 0.1), on(0.4, y + 1.3, 0.1), on(0, y - 0.3, 0.12), shade(skin, 0.62))

	func _hair_at(i: int, k: int, top_y: float) -> Vector3:
		var jag: float = 0.0 if p.cloth != null else (1.0 if i % 2 == 1 else -1.0) * p.jag
		var bottom: float = p.hair[mini(5, absi(i - 6))] + jag
		var t := k / 4.0
		var y := lerpf(bottom, top_y, t)
		var m: float = 0.55 + 0.75 * p.vol * sin(minf(1.0, 0.25 + t * 0.75) * PI * 0.8) + (p.flare * (-4.0 - y) / 8.0 if y < -4.0 else 0.0)
		var q: Vector2 = ring(at(maxf(y, -4.0)), m)[i]
		return Vector3(q.x, y + (p.vol * 0.5 if k == 4 else 0.0), q.y)

	func _hair() -> void:
		var k0: Color = p.cloth if p.cloth != null else hc
		var band: bool = p.band > 0.0
		var top_y: float = p.band if band else 12.2 * p.crown
		var pts := []
		for i in 12:
			var col := []
			for k in 5:
				col.append(_hair_at(i, k, top_y))
			pts.append(col)
		for i in 12:
			var e := (i + 1) % 12
			for k in 4:
				quad(pts[i][k], pts[e][k], pts[e][k + 1], pts[i][k + 1], shade(k0, 0.86 if i % 3 == 0 else (1.1 if k == 3 else 1.0)), Vector3(0, minf(pts[i][k].y, 9.0), -1))
			var a: Vector3 = pts[i][0]
			var b: Vector3 = pts[e][0]
			var inn := func(v: Vector3) -> Vector3: return Vector3(v.x * 0.86, v.y + 0.3, v.z * 0.86)
			quad(a, b, inn.call(b), inn.call(a), shade(k0, 0.55), Vector3(0, a.y + 4.0, -1))
			var c: Vector3 = pts[i][4]
			var d: Vector3 = pts[e][4]
			if band:
				quad(c, d, Vector3(d.x * 0.8, d.y - 0.4, d.z * 0.8), Vector3(c.x * 0.8, c.y - 0.4, c.z * 0.8), shade(k0, 1.1))
			else:
				tri(c, d, Vector3(0, top_y + 1.1 + p.vol * 0.9 + p.peak, -1.0 - p.peak * 0.4), shade(k0, 1.12))
		if p.knot > 0.0:
			var y: float = top_y + 1.0 + p.vol
			var r: float = 1.9 * p.knot
			var g := func(a: float, rr: float, yy: float) -> Vector3: return Vector3(sin(a) * rr, yy, -3.0 + cos(a) * rr)
			for i in 5:
				var a := i * TAU / 5.0
				var b := a + TAU / 5.0
				quad(g.call(a, r * 0.6, y - 1.0), g.call(b, r * 0.6, y - 1.0), g.call(b, r, y + 1.5), g.call(a, r, y + 1.5), k0, Vector3(0, y, -3))
				tri(g.call(a, r, y + 1.5), g.call(b, r, y + 1.5), Vector3(0, y + 3.2 * p.knot, -3.6), shade(k0, 1.1), Vector3(0, y, -3))
		if p.braid > 0.0:
			for s: float in [1.0, -1.0]:
				for j in 5:
					var o := Vector3(s * (8.2 + j * 0.25), -6.0 - j * 2.7, 1.0 + j * 0.9)
					var r := 1.5 - j * 0.12
					var c := [o + Vector3(r, 0, 0), o + Vector3(0, 0, r), o - Vector3(r, 0, 0), o - Vector3(0, 0, r)]
					for i in 4:
						tri(c[i], c[(i + 1) % 4], o + Vector3(0, 1.7, 0), k0, o)
						tri(c[i], c[(i + 1) % 4], o - Vector3(0, 1.7, 0), shade(k0, 0.8), o)

	func _beard_at(i: int, k: int) -> Vector3:
		var c := absi(i - 6)
		var ends := []
		for list: Array in p.beard:
			var y: float = list[c]
			ends.append(y * p.long - p.drop * smoothstep(6.0, 12.0, -y) if y < -6.0 else y)
		var y := lerpf(ends[0], ends[1], k / 3.0)
		if c == 0 and k == 3:
			y += p.fork
		var chin: float = rows[1][0]
		var q: Vector2 = ring(at(maxf(y, chin + 0.3)), p.bdM * (0.18 if k == 0 else 1.0))[i]
		var over := clampf((chin - y) / 8.0, 0.0, 1.0)
		return Vector3(q.x * lerpf(1.0, p.taper, over), y, q.y - over * 1.2)

	func _beard() -> void:
		if p.beard != null:
			for i in range(3, 9):
				if p.beard[0][absi(i - 6)] == null or p.beard[0][absi(i - 5)] == null:
					continue
				for k in 3:
					quad(_beard_at(i, k), _beard_at(i + 1, k), _beard_at(i + 1, k + 1), _beard_at(i, k + 1),
							shade(hc, 0.92 + (i % 2) * 0.14 + (0.08 if k == 1 else 0.0)), Vector3(0, _beard_at(i, k).y, 0))
				tri(_beard_at(i, 3), _beard_at(i + 1, 3), Vector3(0, _beard_at(i, 3).y + 2.0, 3), shade(hc, 0.6), Vector3(0, 0, 3))
		if p.mous > 0.0:
			for s: float in [1.0, -1.0]:
				bar([Vector2(s * 0.1, -6.7 * p.long), Vector2(s * p.mLen * 0.55, -6.95 * p.long), Vector2(s * p.mLen, -7.3 * p.long - p.mDrop)],
						[p.mous, p.mous * 1.05, p.mous * 0.35], 1.0, shade(hc, 0.95))

	func _marks() -> void:
		if p.scar == 1.0:
			var k := skin.lerp(Color(0.85, 0.55, 0.5) * (0.35 + skin.v * 0.8), 0.6)
			k.a = 1.0
			patch([Vector2(-4.6, 3.6), Vector2(-4, 3.6), Vector2(-3.4, 1.4), Vector2(-3.9, 1.4)], k, 0.3)
			patch([Vector2(-3.5, -2.6), Vector2(-2.9, -2.6), Vector2(-2.6, -6), Vector2(-2.9, -6)], k)
		elif p.scar == 2.0:
			var k := skin.lerp(Color(0.55, 0.2, 0.18), 0.65)
			patch([Vector2(2.3, -7.2), Vector2(2.6, -7.9), Vector2(4.6, -5.2), Vector2(4.5, -4.5)], k)
			for x: float in [3.0, 3.8]:
				var d := x - 3.0
				patch([Vector2(x - 0.5, -5.9 + d), Vector2(x - 0.3, -5.7 + d), Vector2(x + 0.6, -7.0 + d * 1.1), Vector2(x + 0.4, -7.2 + d * 1.1)], shade(k, 0.7), 0.2)
		if p.wart > 0.0:
			var c := on(-3.3, -5.2, 0.0)
			for i in 4:
				var a := i * PI * 0.5
				tri(c + Vector3(cos(a), sin(a), 0) * 0.75, c + Vector3(cos(a + PI * 0.5), sin(a + PI * 0.5), 0) * 0.75, c + Vector3(0, 0, 0.95), skin.lerp(Color(0.45, 0.2, 0.16), 0.5), c - Vector3(0, 0, 1))
		if p.freck > 0.0:
			for c: Vector2 in [Vector2(2.4, -3.4), Vector2(3.4, -4), Vector2(4.3, -3.3), Vector2(3, -4.9), Vector2(-2.5, -3.5), Vector2(-3.5, -3.9), Vector2(-4.2, -3.2), Vector2(-3.1, -4.9)]:
				patch([c + Vector2(0, 0.25), c + Vector2(0.28, 0), c - Vector2(0, 0.25), c - Vector2(0.28, 0)], skin.lerp(Color(0.45, 0.22, 0.12), 0.6))
		if p.wrink > 0.0:
			var k := shade(skin, 0.76)
			for y: float in [3.4, 5.0]:
				patch([Vector2(-3.4, y - 0.3), Vector2(0, y + 0.18), Vector2(3.4, y - 0.3), Vector2(0, y - 0.1)], k, 0.12)
			for s: float in [1.0, -1.0]:
				patch([Vector2(s * 2.2, -5), Vector2(s * 2.55, -5), Vector2(s * 3.4, -7.6), Vector2(s * 3.1, -7.6)], k, 0.14)
