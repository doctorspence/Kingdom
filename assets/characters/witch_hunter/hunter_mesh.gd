extends "res://assets/characters/white_knight/wk_mesh.gd"
## The mesh builder for the witch hunters (hunter_outfits.gd): the White Knight's builder, plus
##  - a colour per part: tint(material, colour) colours whatever is built next in that material,
##  - parts drawn with the arms hanging (hang_fn): capelets are shaped the way they are worn, then
##    turned back into the T-pose the skeleton starts from,
##  - shadow where layers meet, dirt and mud, painted into the vertex colours,
##  - tangents, so the leather's and cloth's bumps catch the light.

const WK := preload("res://assets/characters/white_knight/white_knight.gd")
const EQ := preload("res://assets/equipment/eq_paint.gd")

const MUD := Color(0.20, 0.16, 0.115)

var tile := {}       # material -> size of one texture tile in metres
var muddy := true
var _tints := {}     # material -> the colour in use
var _cols := {}      # material -> Array[Color], one per triangle
var _hung := {}      # skin groups drawn with the arms hanging


## Colours what is built next in this material; returns the material.
func tint(mat: Material, c: Color) -> Material:
	_tints[mat] = c
	return mat


func tri(mat: Material, a: Vector3, b: Vector3, c: Vector3, inside: Vector3, na := Vector3.ZERO, nb := Vector3.ZERO, nc := Vector3.ZERO) -> void:
	super.tri(mat, a, b, c, inside, na, nb, nc)
	if not _cols.has(mat):
		_cols[mat] = []
	var g: Array = _s[mat].g if _s.has(mat) else []
	if g.size() > _cols[mat].size():
		_cols[mat].append(_tints.get(mat, Color.WHITE))


## Like set_skin_fn, for a part drawn with the arms hanging (`pose`).
func hang_fn(fn: Callable) -> void:
	set_skin_fn(fn)
	_hung[_group] = true


func _blend(w: Array) -> Transform3D:
	var o := Vector3.ZERO
	var x := Vector3.ZERO
	var y := Vector3.ZERO
	var z := Vector3.ZERO
	for k in 4:
		var f: float = w[1][k]
		if f > 0.0:
			var t: Transform3D = pose.get(w[0][k], Transform3D.IDENTITY)
			o += t.origin * f
			x += t.basis.x * f
			y += t.basis.y * f
			z += t.basis.z * f
	return Transform3D(Basis(x, y, z), o)


func finish() -> ArrayMesh:
	# every point where it sits with the arms hanging, and its weights
	var hang := {}
	var info := {}
	var all := PackedVector3Array()
	for mat in _s:
		var s: Dictionary = _s[mat]
		var hp := PackedVector3Array()
		var hn := PackedVector3Array()
		var rows := []
		for i in s.v.size():
			var p: Vector3 = s.v[i]
			var n: Vector3 = s.n[i]
			var grp: int = s.g[i / 3]
			var w: Array = pack([[0, 1.0]])
			if grp >= 0:
				w = _groups[grp].call(p) if _groups[grp] is Callable else nearest(p, _groups[grp][0], _groups[grp][1], _groups[grp][2])
			rows.append(w)
			var t := _blend(w) if skinned else Transform3D.IDENTITY
			if _hung.has(grp):
				hp.append(p)
				hn.append(n)
				s.v[i] = t.affine_inverse() * p
				s.n[i] = (t.basis.transposed() * n).normalized()
			else:
				hp.append(t * p)
				hn.append((t.basis.inverse().transposed() * n).normalized())
		hang[mat] = [hp, hn]
		info[mat] = rows
		all.append_array(hp)
	var ao = EQ._AO.new()
	ao.build(all, all.size() / 3)
	var broad := FastNoiseLite.new()
	broad.seed = 19
	broad.frequency = 7.0
	var fine := FastNoiseLite.new()
	fine.seed = 53
	fine.frequency = 24.0
	var mesh := ArrayMesh.new()
	for mat in _s:
		var s: Dictionary = _s[mat]
		if s.v.is_empty():
			continue
		var hp: PackedVector3Array = hang[mat][0]
		var hn: PackedVector3Array = hang[mat][1]
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		var size: float = tile.get(mat, 0.3)
		for i in s.v.size():
			if i % 3 == 0:
				var nr := (hp[i + 1] - hp[i]).cross(hp[i + 2] - hp[i]).normalized()
				uvs.append_array(PackedVector2Array(WK._box_uv([hp[i], hp[i + 1], hp[i + 2]], nr, size)))
			var p := hp[i]
			var c: Color = _cols[mat][i / 3]
			var shade := lerpf(0.30, 1.0, smoothstep(0.25, 1.0, ao.occlusion(p, hn[i])))
			shade *= 1.0 + 0.30 * broad.get_noise_3dv(p) + 0.22 * fine.get_noise_3dv(p)
			shade *= 0.90 + 0.14 * clampf(hn[i].y, -1.0, 1.0)
			c = Color(c.r * shade, c.g * shade, c.b * shade)
			if muddy:
				var mud := smoothstep(0.62, 0.05, p.y + 0.16 * broad.get_noise_3dv(p * 1.7)) * 0.62
				c = c.lerp(MUD * shade, mud)
			cols.append(c)
			if skinned:
				bones.append_array(info[mat][i][0])
				weights.append_array(info[mat][i][1])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = s.v
		arr[Mesh.ARRAY_NORMAL] = s.n
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_COLOR] = cols
		if skinned:
			arr[Mesh.ARRAY_BONES] = bones
			arr[Mesh.ARRAY_WEIGHTS] = weights
		var raw := ArrayMesh.new()
		raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var st := SurfaceTool.new()
		st.create_from(raw, 0)
		st.generate_tangents()
		st.index()
		st.set_material(mat)
		st.commit(mesh)
	return mesh
