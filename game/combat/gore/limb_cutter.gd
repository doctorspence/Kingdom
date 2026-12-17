extends RefCounted
## Cuts a limb off a skinned character, for real: every triangle of every mesh it wears is split
## along the plane of the blow, so a sleeve, a vambrace and the arm inside all part at the same
## line. Gives back the body without the limb, the limb as a plain mesh frozen in the pose it
## was struck in, and the raw faces for both.
##
## gather() on the main thread, work() on a worker thread (a knight is 55,000 corners), then
## LimbGore puts the results in the world. The skeletons' rest pose is a T-pose and every mesh is
## built on it, so the cut is worked out there, where limbs are straight.

const SOAK := 0.17          # blood soaks this far from the cut (m, at rest size)
const RING := 26            # corners round a raw face
const NOT_LIMB := -9.0

## One cut: {bone (index), origin, normal (rest space, toward the limb's end), limit (radius), axis_up}
var cuts: Array[Dictionary] = []
var surfaces: Array[Dictionary] = []
var meshes: Array[MeshInstance3D] = []
var rest: Array[Transform3D] = []
var pose: Array[Transform3D] = []   # bone -> world
var below: Array = []               # per cut: PackedByteArray, 1 for bones that go with the limb
# Results
var bodies := {}                    # MeshInstance3D -> ArrayMesh
var stumps: Array[Dictionary] = []  # per cut: {mesh, centre, normal, radius} in rest space
var pieces: Array[Dictionary] = []  # per cut: {mesh, face, at (Transform3D), hull, cut_at, cut_out, radius}


func gather(sk: Skeleton3D) -> void:
	for i in sk.get_bone_count():
		rest.append(sk.get_bone_global_rest(i))
		pose.append(sk.global_transform * sk.get_bone_global_pose(i))
	for c in cuts:
		var flags := PackedByteArray()
		flags.resize(sk.get_bone_count())
		for i in sk.get_bone_count():
			var p := i
			while p >= 0 and p != c.bone:
				p = sk.get_bone_parent(p)
			flags[i] = 1 if p == c.bone else 0
		below.append(flags)
	for n in sk.get_children():
		var mi := n as MeshInstance3D
		if mi == null or mi.skin == null or mi.mesh == null or not mi.visible or mi.has_meta(&"gore"):
			continue
		meshes.append(mi)
		var bind_bone := PackedInt32Array()
		var bind_pose: Array[Transform3D] = []
		for b in mi.skin.get_bind_count():
			var bone := mi.skin.get_bind_bone(b)
			if mi.skin.get_bind_name(b) != &"":
				bone = sk.find_bone(mi.skin.get_bind_name(b))
			bind_bone.append(maxi(bone, 0))
			bind_pose.append(mi.skin.get_bind_pose(b))
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.material_override
			if mat == null:
				mat = mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			surfaces.append({"mi": mi, "arrays": mi.mesh.surface_get_arrays(s), "mat": mat, "bind_bone": bind_bone, "bind_pose": bind_pose})


func work() -> void:
	var rims: Array = []
	for c in cuts:
		rims.append(PackedVector3Array())
	var touched := {}
	for s in surfaces:
		_split(s, rims)
		if s.cut:
			touched[s.mi] = true
	for mi in touched:
		var m := ArrayMesh.new()
		for s in surfaces:
			if s.mi == mi and not (s.body as PackedInt32Array).is_empty():
				_add(m, s, s.arrays, s.body)
		bodies[mi] = m
	for i in cuts.size():
		var face := _face(cuts[i], rims[i])
		stumps.append(face)
		pieces.append(_piece(i, face))


## Sort one surface's triangles into the body and each limb, cutting those the plane crosses.
func _split(s: Dictionary, rims: Array) -> void:
	var arr: Array = s.arrays
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / maxi(verts.size(), 1)
	var index := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		index = arr[Mesh.ARRAY_INDEX]
	if index.is_empty():
		index.resize(verts.size())
		for i in verts.size():
			index[i] = i
	var soak := PackedFloat32Array()
	soak.resize(verts.size())
	s.cut = false
	s.limbs = []
	var bind_bone: PackedInt32Array = s.bind_bone
	for ci in cuts.size():
		var cut: Dictionary = cuts[ci]
		var flags: PackedByteArray = below[ci]
		var n: Vector3 = cut.normal
		var off := n.dot(cut.origin)
		var by_bind := PackedByteArray()
		for b in bind_bone:
			by_bind.append(flags[b])
		# How far past the cut each corner is (NOT_LIMB: it doesn't move with this limb).
		var side := PackedFloat32Array()
		side.resize(verts.size())
		var any := false
		for v in verts.size():
			var w := 0.0
			var o := v * per
			for k in per:
				if by_bind[bones[o + k]] == 1:
					w += weights[o + k]
			if w > 0.3:
				var d := n.dot(verts[v]) - off
				side[v] = d
				if d > 0.0:
					any = true
				var wet := 1.0 - absf(d) / SOAK
				if wet > soak[v]:
					soak[v] = wet
			else:
				side[v] = NOT_LIMB
		var limb := PackedInt32Array()
		if any:
			var body := PackedInt32Array()
			for t in range(0, index.size() - 2, 3):
				var a := index[t]
				var b := index[t + 1]
				var c := index[t + 2]
				var da := side[a]
				var db := side[b]
				var dc := side[c]
				if da <= 0.0 and db <= 0.0 and dc <= 0.0:
					body.append(a)
					body.append(b)
					body.append(c)
				elif da > 0.0 and db > 0.0 and dc > 0.0:
					limb.append(a)
					limb.append(b)
					limb.append(c)
				elif da == NOT_LIMB or db == NOT_LIMB or dc == NOT_LIMB:
					# a cape or hood hem half hung on the limb: whole, to the side it mostly follows
					var far := int(da > 0.0) + int(db > 0.0) + int(dc > 0.0)
					if far >= 2:
						limb.append_array([a, b, c])
					else:
						body.append_array([a, b, c])
				else:
					_cut_triangle(arr, per, side, soak, [a, b, c], body, limb, rims[ci], cut)
			index = body
			s.cut = true
		s.limbs.append(limb)
	s.body = index
	s.soak = soak


func _cut_triangle(arr: Array, per: int, side: PackedFloat32Array, soak: PackedFloat32Array, tri: Array,
		body: PackedInt32Array, limb: PackedInt32Array, rim: PackedVector3Array, cut: Dictionary) -> void:
	# Turn it so the corner alone on its side comes first.
	var up := [side[tri[0]] > 0.0, side[tri[1]] > 0.0, side[tri[2]] > 0.0]
	var lone := 0
	if up[0] == up[1]:
		lone = 2
	elif up[0] == up[2]:
		lone = 1
	var a: int = tri[lone]
	var b: int = tri[(lone + 1) % 3]
	var c: int = tri[(lone + 2) % 3]
	var ab := _between(arr, per, side, soak, a, b)
	var ac := _between(arr, per, side, soak, a, c)
	var one := limb if up[lone] else body
	var two := body if up[lone] else limb
	one.append_array([a, ab, ac])
	two.append_array([ab, b, c, ab, c, ac])
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	rim.append(verts[ab])
	rim.append(verts[ac])


## A new corner where the edge a-b meets the plane. Returns its number.
func _between(arr: Array, per: int, side: PackedFloat32Array, soak: PackedFloat32Array, a: int, b: int) -> int:
	var t := side[a] / (side[a] - side[b])
	var n := side.size()
	for ch in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
		if arr[ch] != null and arr[ch].size() > 0:
			var v: Variant = arr[ch][a].lerp(arr[ch][b], t)
			arr[ch].append(v)
	var near := a if t < 0.5 else b
	if arr[Mesh.ARRAY_TANGENT] != null and arr[Mesh.ARRAY_TANGENT].size() > 0:
		for k in 4:
			arr[Mesh.ARRAY_TANGENT].append(arr[Mesh.ARRAY_TANGENT][near * 4 + k])
	# Mix both corners' bones and keep the strongest.
	var mix_ := {}
	for pair in [[a, 1.0 - t], [b, t]]:
		for k in per:
			var w: float = arr[Mesh.ARRAY_WEIGHTS][pair[0] * per + k] * pair[1]
			if w > 0.0:
				var bone: int = arr[Mesh.ARRAY_BONES][pair[0] * per + k]
				mix_[bone] = mix_.get(bone, 0.0) + w
	var order := mix_.keys()
	order.sort_custom(func(x: int, y: int) -> bool: return mix_[x] > mix_[y])
	order.resize(mini(order.size(), per))
	var total := 0.0
	for bone in order:
		total += mix_[bone]
	for k in per:
		arr[Mesh.ARRAY_BONES].append(order[k] if k < order.size() else 0)
		arr[Mesh.ARRAY_WEIGHTS].append(mix_[order[k]] / total if k < order.size() else 0.0)
	side.append(0.0)
	soak.append(1.0)
	return n


func _add(m: ArrayMesh, s: Dictionary, arrays: Array, index: PackedInt32Array) -> void:
	var out := arrays.duplicate()
	out[Mesh.ARRAY_INDEX] = index
	out[Mesh.ARRAY_CUSTOM0] = s.soak
	var flags := Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if (arrays[Mesh.ARRAY_BONES] as PackedInt32Array).size() == (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 8:
		flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, flags)
	m.surface_set_material(m.get_surface_count() - 1, s.mat)


## The raw face of the cut (rest space): a ring as wide as what was cut through, a little domed,
## the bone standing proud in the middle.
func _face(cut: Dictionary, rim: PackedVector3Array) -> Dictionary:
	var n: Vector3 = cut.normal
	var x := n.cross(Vector3.UP if absf(n.y) < 0.8 else Vector3.BACK).normalized()
	var y := n.cross(x)
	var o: Vector3 = cut.origin
	var limit: float = cut.limit
	var reach := PackedFloat32Array()
	reach.resize(RING)
	# The outline is the widest layer that could still be the limb (skin, hose, a tight sleeve);
	# a skirt or cape cut by the same blow hangs outside it.
	for i in range(0, rim.size() - 1, 2):
		for j in 7:
			var d := rim[i].lerp(rim[i + 1], j / 6.0) - o
			var r := Vector2(d.dot(x), d.dot(y))
			if r.length() > limit:
				continue
			var k := posmod(roundi(r.angle() / TAU * RING), RING)
			reach[k] = maxf(reach[k], r.length())
	# Fur tufts and loose flaps stand out past the skin: hold them near the usual width.
	var widths := Array(reach).filter(func(w: float) -> bool: return w > 0.0)
	widths.sort()
	if not widths.is_empty():
		var most: float = widths[widths.size() / 3] * 1.3
		for k in RING:
			reach[k] = minf(reach[k], most)
	var sum := 0.0
	var seen := 0
	for r in reach:
		if r > 0.0:
			sum += r
			seen += 1
	var usual := sum / seen if seen > 0 else limit * 0.8
	for k in RING:
		if reach[k] <= 0.0:
			# nothing cut on this side: carry on from the nearest corner that was
			var near := usual
			for j in range(1, RING):
				var l := reach[posmod(k - j, RING)]
				var r := reach[(k + j) % RING]
				if l > 0.0 or r > 0.0:
					near = maxf(l, r)
					break
			reach[k] = -near
	for k in RING:
		reach[k] = absf(reach[k])
	for again in 3:  # no steps in the outline
		var was := reach.duplicate()
		for k in RING:
			reach[k] = was[k] * 0.5 + (was[posmod(k - 1, RING)] + was[(k + 1) % RING]) * 0.25
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var nor := PackedVector3Array()
	var idx := PackedInt32Array()
	var bone_r := clampf(usual * 0.25, 0.012, 0.024)
	var rings := [0.0, bone_r / usual, bone_r / usual, 0.55, 0.85, 1.0]
	var marks := [0.0, 0.232, 0.262, 0.6, 0.88, 1.0]
	var lift := [0.016, 0.018, 0.002, 0.007, 0.004, -0.001]
	for j in rings.size():
		for k in RING:
			var a := TAU * k / RING
			var d := Vector2.from_angle(a)
			var rag := sin(k * 5.1 + j * 2.3) * 0.0022 if j in [3, 4] else 0.0
			v.append(o + (x * d.x + y * d.y) * absf(reach[k]) * 0.995 * rings[j] + n * (lift[j] + rag))
			uv.append(d * marks[j])
			nor.append((n + (x * d.x + y * d.y) * (0.5 if j == 1 else 0.12)).normalized())
	for j in rings.size() - 1:
		for k in RING:
			var a := j * RING + k
			var b := j * RING + (k + 1) % RING
			idx.append_array([a, b, a + RING, b, b + RING, a + RING])
	return {"verts": v, "uv": uv, "normals": nor, "index": idx, "centre": o, "normal": n, "radius": usual}


## A face as a mesh: moved by `x`, or skinned to one bone when bind >= 0.
static func face_mesh(f: Dictionary, x := Transform3D.IDENTITY, flip := false) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var v: PackedVector3Array = (f.verts as PackedVector3Array).duplicate()
	var n: PackedVector3Array = (f.normals as PackedVector3Array).duplicate()
	var out: Vector3 = f.normal
	for i in v.size():
		if flip:
			# the limb's side looks back at the body: mirror it through the plane
			v[i] -= out * 2.0 * out.dot(v[i] - f.centre)
			n[i] -= out * 2.0 * out.dot(n[i])
		v[i] = x * v[i]
		n[i] = (x.basis * n[i]).normalized()
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = f.uv
	var idx: PackedInt32Array = (f.index as PackedInt32Array).duplicate()
	if flip:
		idx.reverse()
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## The limb on its own: each corner put where the pose had it, then measured from its middle.
func _piece(ci: int, face: Dictionary) -> Dictionary:
	var cut: Dictionary = cuts[ci]
	var to_world: Transform3D = pose[cut.bone] * rest[cut.bone].affine_inverse()
	var cut_at: Vector3 = to_world * (cut.origin as Vector3)
	var cut_out: Vector3 = (to_world.basis * (cut.normal as Vector3)).normalized()
	var parts: Array = []
	var middle := Vector3.ZERO
	var count := 0
	for s in surfaces:
		if s.limbs.size() <= ci or (s.limbs[ci] as PackedInt32Array).is_empty():
			continue
		var src: Array = s.arrays
		var idx: PackedInt32Array = s.limbs[ci]
		var verts: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var per: int = (src[Mesh.ARRAY_BONES] as PackedInt32Array).size() / verts.size()
		var moves: Array[Transform3D] = []
		for b in (s.bind_bone as PackedInt32Array).size():
			moves.append(pose[s.bind_bone[b]] * (s.bind_pose[b] as Transform3D))
		var bones: PackedInt32Array = src[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = src[Mesh.ARRAY_WEIGHTS]
		var normals: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var has_tan: bool = src[Mesh.ARRAY_TANGENT] != null and src[Mesh.ARRAY_TANGENT].size() > 0
		var slot := PackedInt32Array()
		slot.resize(verts.size())
		slot.fill(-1)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		var v := PackedVector3Array()
		var nn := PackedVector3Array()
		var tn := PackedFloat32Array()
		var sk := PackedFloat32Array()
		var out_idx := PackedInt32Array()
		var kept := PackedInt32Array()
		for i in idx:
			if slot[i] < 0:
				slot[i] = v.size()
				kept.append(i)
				var p := Vector3.ZERO
				var strongest := 0
				var most := -1.0
				for k in per:
					var w := weights[i * per + k]
					if w > 0.0:
						p += (moves[bones[i * per + k]] * verts[i]) * w
						if w > most:
							most = w
							strongest = bones[i * per + k]
				v.append(p)
				middle += p
				count += 1
				var turn := moves[strongest].basis
				nn.append((turn * normals[i]).normalized())
				if has_tan:
					var tt: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
					var td := (turn * Vector3(tt[i * 4], tt[i * 4 + 1], tt[i * 4 + 2])).normalized()
					tn.append_array([td.x, td.y, td.z, tt[i * 4 + 3]])
				sk.append(s.soak[i])
			out_idx.append(slot[i])
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nn
		if has_tan:
			arr[Mesh.ARRAY_TANGENT] = tn
		for ch in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
			if src[ch] != null and src[ch].size() > 0:
				var got: Variant = src[ch].duplicate()
				got.resize(kept.size())
				for j in kept.size():
					got[j] = src[ch][kept[j]]
				arr[ch] = got
		arr[Mesh.ARRAY_INDEX] = out_idx
		arr[Mesh.ARRAY_CUSTOM0] = sk
		parts.append([arr, s.mat])
	if count == 0:
		return {}
	middle /= count
	var mesh := ArrayMesh.new()
	var hull := PackedVector3Array()
	for p in parts:
		var v: PackedVector3Array = p[0][Mesh.ARRAY_VERTEX]
		for i in v.size():
			v[i] -= middle
		p[0][Mesh.ARRAY_VERTEX] = v
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p[0], [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		mesh.surface_set_material(mesh.get_surface_count() - 1, p[1])
		hull.append_array(v)
	var place := Transform3D(Basis.IDENTITY, middle)
	return {"mesh": mesh, "face": face_mesh(face, place.affine_inverse() * to_world, true), "at": place,
			"hull": _hull(hull), "cut_at": cut_at - middle, "cut_out": -cut_out, "radius": face.radius}


## The outermost points in 40-odd directions: enough shape for it to roll and lie like itself.
static func _hull(v: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 42:
		var y := 1.0 - 2.0 * (i + 0.5) / 42.0
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var best := v[0]
		var far := -INF
		for p in v:
			var k := p.dot(d)
			if k > far:
				far = k
				best = p
		if not best in out:
			out.append(best)
	return out
