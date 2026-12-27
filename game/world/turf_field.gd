class_name TurfField
extends Node3D
## What covers the ground close to you, made the way big open-world games do it (docs/tithelands_overhaul/ROUND7_PLAN.md,
## find 5): filler grass between the tall tufts of grass_field.gd, fallen leaves under the trees, small stones on the roads.
##
## For each of the three, the ground around the camera is covered with square patches that all share three meshes of
## loose pieces (many, fewer, fewest). The shaders (shaders/turf_ground.gdshaderinc) stand every piece on the ground,
## decide where it may lie from the terrain's own grid, and thin the pieces out with distance, so nothing pops. This
## script only lays the patches out and tells the grass who is standing in it. Looks only, nothing at all when headless.
##
## Needs a SculptedTerrain, or a ground that hands over its own grid with turf_ground() (Blackthorn Vale's Terrain3D:
## levels/witch_hunter/witch_hunter_zone.gd). The slow part is done on a worker thread: a zone may load while you walk.

@export var terrain: ZoneTerrain
## Pieces on a square metre close to you.
@export var blades := 680
@export var leaves := 34
@export var stones := 9
@export var seed_value := 11
## Shader values of the grass that differ in this zone (its colours).
@export var grass_look := {}

const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const GRASS := preload("res://game/world/shaders/turf.gdshader")
const LEAVES := preload("res://game/world/shaders/fallen_leaves.gdshader")
const STONES := preload("res://game/world/shaders/small_stones.gdshader")
const PATCH := 8.0             # metres, the side of one patch
const CLUMP := 0.34            # metres between the middles of the grass clumps
const SLACK := 1.5             # the camera may move this far before the patches are laid out again
const FEET := 8


## One kind of thing on the ground.
class Layer:
	var mat := ShaderMaterial.new()
	var thin: Vector4          # distances: all pieces, `share.x` of them, `share.y`, none
	var share: Vector2
	var grows: Callable        # func(ground: Color, litter: float) -> bool: could it lie on this grid point?
	var meshes: Array[ArrayMesh] = []
	var tiles := {}            # Vector2i -> MeshInstance3D
	var spare: Array[MeshInstance3D] = []
	var here := {}             # Vector2i -> any of it in this patch?


var patch_count := 0           # patches on the ground right now (tests read this)

var _layers: Array[Layer] = []
var _patches: Node3D           # holds them all: hidden in caves, while this node itself can be hidden by a test
var _span := {}                # Vector2i -> Vector2(lowest, highest ground)
var _ground: Image
var _extra: Image
var _heights: Image
var _shared := {}             # shader values all three layers read
var _last := Vector3(INF, 0.0, 0.0)
var _n := 0                    # grid points along one side of the ground, _cell metres apart
var _cell := 1.0
var _half := 0.0
var _task := -1                # the worker thread's job
var _longest := 0              # microseconds: the longest the finishing touches held up one frame


func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless" or terrain == null:
		return
	_start.call_deferred()


func _start() -> void:
	for i in 2:   # the buildings stand first
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var t0 := Time.get_ticks_usec()
	var made := terrain.has_method(&"turf_ground")
	if not (_take_ground(terrain.call(&"turf_ground")) if made else _read_ground()):
		push_warning("TurfField: no ground to read, nothing grows")
		return
	var closed := {} if made else _closed_places()
	var grass_share := Vector2(0.34, 0.1)
	var loose_share := Vector2(0.4, 0.14)
	var got := {}   # what the thread hands back
	_task = WorkerThreadPool.add_task(func() -> void:
		if not made:
			_fallen_from_landmarks(_n)
			got.keep = _open_ground(_n, closed)
		if blades > 0:
			got.blades = _blade_meshes(grass_share)
		if leaves > 0:
			got.leaves = _leaf_meshes(loose_share)
		if stones > 0:
			got.stones = _stone_meshes(loose_share), false, "TurfField")
	var t1 := Time.get_ticks_usec()
	while not WorkerThreadPool.is_task_completed(_task):
		await get_tree().process_frame
		if _task < 0:
			return   # the zone was let go meanwhile
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	var t2 := Time.get_ticks_usec()
	_share_ground(got.get("keep"))
	_longest = Time.get_ticks_usec() - t2
	if blades > 0:
		await _add_layer(GRASS, Vector4(9.0, 17.0, 34.0, 50.0), grass_share, got.blades,
				func(g: Color, _l: float) -> bool: return g.r > 0.2 or g.g > 0.4)
		if not is_inside_tree():
			return
		for p: StringName in grass_look:
			_layers[-1].mat.set_shader_parameter(p, grass_look[p])
	if leaves > 0:
		await _add_layer(LEAVES, Vector4(8.0, 16.0, 26.0, 38.0), loose_share, got.leaves,
				func(g: Color, l: float) -> bool: return l > 0.08 and g.a < 0.8)
	if stones > 0:
		await _add_layer(STONES, Vector4(8.0, 16.0, 26.0, 36.0), loose_share, got.stones,
				func(g: Color, _l: float) -> bool: return g.b > 0.05 or g.g > 0.4)
	if not is_inside_tree():
		return
	_patches = Node3D.new()
	add_child(_patches)
	set_process(true)
	print("TurfField: ready in %d ms (held the game up for %d ms, then %d at most)" % [(Time.get_ticks_usec() - t0) / 1000, (t1 - t0) / 1000, _longest / 1000])


func _exit_tree() -> void:
	if _task >= 0:   # the thread works on this node's own things: let it finish
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## A ground that hands its grid over ready-made: {n, cell, heights, ground, litter: Image; look: shader values}.
func _take_ground(g: Dictionary) -> bool:
	if g.is_empty():
		return false
	_n = g.n
	_cell = g.cell
	_half = (_n - 1) * _cell * 0.5
	_heights = g.heights
	_ground = g.ground
	_extra = g.litter
	_shared = g.look
	return true


## The terrain's own grid: the same numbers its mesh and shader use.
func _read_ground() -> bool:
	var sculpted := terrain as SculptedTerrain
	if sculpted == null:
		return false
	var n: int = sculpted._n
	var built := sculpted._built
	if n < 2 or built == null or sculpted._h.size() != n * n:
		return false
	_n = n
	_cell = sculpted.cell
	_half = sculpted._half
	_heights = Image.create_from_data(n, n, false, Image.FORMAT_RF, sculpted._h.to_byte_array())
	_ground = Image.create(n, n, false, Image.FORMAT_RGBAF)
	_extra = Image.create(n, n, false, Image.FORMAT_RGF)
	var got := 0
	for c in built.get_children():
		var mi := c as MeshInstance3D
		if mi == null or mi.visibility_range_begin > 0.0 or not (mi.mesh is ArrayMesh):
			continue
		var a := mi.mesh.surface_get_arrays(0)
		if a[Mesh.ARRAY_COLOR] == null or a[Mesh.ARRAY_TEX_UV2] == null:
			continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		# A full-detail chunk: rows of grid points, one cell apart.
		var w := roundi((v[v.size() - 1].x - v[0].x) / _cell) + 1
		var h := roundi((v[v.size() - 1].z - v[0].z) / _cell) + 1
		if w * h != v.size():
			continue
		var at := Vector2i(roundi((v[0].x + _half) / _cell), roundi((v[0].z + _half) / _cell))
		var whole := Rect2i(0, 0, w, h)
		_ground.blit_rect(Image.create_from_data(w, h, false, Image.FORMAT_RGBAF, (a[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array()), whole, at)
		_extra.blit_rect(Image.create_from_data(w, h, false, Image.FORMAT_RGF, (a[Mesh.ARRAY_TEX_UV] as PackedVector2Array).to_byte_array()), whole, at)
		got += v.size()
	if got < n * n:
		return false
	var soil := terrain.material as ShaderMaterial
	if soil:
		for p: StringName in [&"grass_c", &"moss_c", &"noise_tex", &"grass_scale", &"grass_tint"]:
			var value: Variant = soil.get_shader_parameter(p)
			if value != null:
				_shared[p] = value
	return true


## The grid as textures, for all three shaders.
func _share_ground(keep: Image) -> void:
	_shared.merge({
		&"height_tex": ImageTexture.create_from_image(_heights), &"ground_tex": ImageTexture.create_from_image(_ground),
		&"extra_tex": ImageTexture.create_from_image(_extra),
		&"cell": _cell, &"grid_n": float(_n), &"zone_at": terrain.global_position,
	})
	if keep:
		_shared[&"keep_tex"] = ImageTexture.create_from_image(keep)


## The big single trees drop leaves too (the terrain only knows about the woods).
func _fallen_from_landmarks(n: int) -> void:
	if terrain.land == null or terrain.land.get("landmark_trees") == null:
		return
	for t: Array in terrain.land.landmark_trees:
		if t[0] != "oak_ancient":
			continue
		var r := 11.0 * float(t[4])
		_paint(n, Vector2(t[1], t[2]), r, func(x: int, y: int, d: float) -> void:
			var c := _extra.get_pixel(x, y)
			c.r = maxf(c.r, 0.75 * (1.0 - smoothstep(r * 0.35, r, d)))
			_extra.set_pixel(x, y, c))


## Where nothing may lie, read from the zone's nodes: {rounds: [middle, radius], buildings: KeepOut's boxes}.
func _closed_places() -> Dictionary:
	var zone := get_parent()
	var places := zone.get_node_or_null(^"Places")
	if places == null:
		return {}
	var rounds := []
	for c in places.get_children():
		var n3 := c as Node3D
		if n3 == null:
			continue
		if "Paving" in String(c.name) or "Cobble" in String(c.name):
			rounds.append([Vector2(n3.position.x, n3.position.z), 7.3 * n3.scale.x])
		elif c.get("shrine_id") != null:
			rounds.append([Vector2(n3.position.x, n3.position.z), 2.2])
	return {"rounds": rounds, "buildings": KeepOut.context(zone, terrain).buildings}


## Red: 0 on cobbles, at the foot of every shrine and inside the buildings. Green: 0 also on ploughed land and in the river.
func _open_ground(n: int, closed: Dictionary) -> Image:
	var keep := Image.create(n, n, false, Image.FORMAT_RG8)
	var sculpted := terrain as SculptedTerrain
	var wide := sculpted._vw
	var away := sculpted._vd
	var ploughed := sculpted._fp
	for y in n:
		for x in n:
			var i := y * n + x
			var river := smoothstep(wide[i] * 1.1, wide[i] * 1.5 + 0.5, away[i])
			keep.set_pixel(x, y, Color(1.0, river * (1.0 - ploughed[i]), 0.0))
	for i in n:   # nothing past the edge of this zone's own ground (the shader reads the edge for everything beyond it)
		for e: Vector2i in [Vector2i(i, 0), Vector2i(i, n - 1), Vector2i(0, i), Vector2i(n - 1, i)]:
			keep.set_pixelv(e, Color(0.0, 0.0, 0.0))
	for c: Array in closed.get("rounds", []):
		var r: float = c[1]
		_paint(n, c[0], r + 1.0, func(x: int, y: int, d: float) -> void:
			var was := keep.get_pixel(x, y)
			keep.set_pixel(x, y, Color(minf(was.r, smoothstep(r - 0.2, r + 1.0, d)), was.g, 0.0)))
	for b: Array in closed.get("buildings", []):
		_paint(n, b[0], (b[2] as Vector2).length(), func(x: int, y: int, _d: float) -> void:
			if KeepOut._in_building(b, Vector2(x, y) * _cell - Vector2.ONE * _half, 0.0):
				keep.set_pixel(x, y, Color(0.0, 0.0, 0.0)))
	return keep


## Calls `dab(x, y, distance)` for every grid point within `r` metres of `at`.
func _paint(n: int, at: Vector2, r: float, dab: Callable) -> void:
	var mid := (at + Vector2.ONE * _half) / _cell
	var reach := ceili(r / _cell) + 1
	for y in range(maxi(int(mid.y) - reach, 0), mini(int(mid.y) + reach + 2, n)):
		for x in range(maxi(int(mid.x) - reach, 0), mini(int(mid.x) + reach + 2, n)):
			dab.call(x, y, mid.distance_to(Vector2(x, y)) * _cell)


# ---- the pieces ----------------------------------------------------------------

func _add_layer(shader: Shader, thin: Vector4, share: Vector2, pieces: Array, grows: Callable) -> void:
	var l := Layer.new()
	l.thin = thin
	l.share = share
	l.grows = grows
	l.mat.shader = shader
	for p: StringName in _shared:
		l.mat.set_shader_parameter(p, _shared[p])
	l.mat.set_shader_parameter(&"thin", thin)
	l.mat.set_shader_parameter(&"share", share)
	_layers.append(l)
	for arrays: Array in pieces:   # one a frame
		if not is_inside_tree():
			return
		await get_tree().process_frame
		var t := Time.get_ticks_usec()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		m.surface_set_material(0, l.mat)
		l.meshes.append(m)
		_longest = maxi(_longest, Time.get_ticks_usec() - t)


## Three meshes (their arrays) of the same blades: all of them, then the first `share.x` and `share.y` of them, the last with plainer blades.
func _blade_meshes(share: Vector2) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var count := int(blades * PATCH * PATCH)
	var per := int(PATCH / CLUMP)
	var mids := PackedVector2Array()
	var clump_tall := PackedFloat32Array()
	var clump_hue := PackedFloat32Array()
	for i in per * per:
		mids.append((Vector2(i % per, i / per) + Vector2(rng.randf(), rng.randf())) * (PATCH / per))
		clump_tall.append(rng.randf())
		clump_hue.append(rng.randf())
	var root := PackedVector2Array()
	var looks := PackedColorArray()
	for i in count:
		var k := rng.randi() % mids.size()
		var out := Vector2.from_angle(rng.randf() * TAU) * absf(rng.randfn(0.0, CLUMP * 0.42))
		var p := mids[k] + out
		if rng.randf() < 0.3:   # some stand between the clumps
			p = Vector2(rng.randf(), rng.randf()) * PATCH
		var facing := out.angle() + rng.randfn(0.0, 0.7)
		var spread := clampf(out.length() / CLUMP, 0.0, 1.0)
		root.append(Vector2(fposmod(p.x, PATCH), fposmod(p.y, PATCH)) - Vector2.ONE * PATCH * 0.5)
		looks.append(Color(fposmod(facing / TAU, 1.0), clampf(clump_tall[k] * 0.72 + rng.randf() * 0.42 - 0.3 * spread, 0.0, 1.0),
				clampf(clump_hue[k] * 0.6 + rng.randf() * 0.4, 0.0, 1.0), clampf(0.25 + 0.6 * spread + rng.randf_range(-0.2, 0.2), 0.0, 1.0)))
	return [_blades(root, looks, count, count, true), _blades(root, looks, int(count * share.x), count, true), _blades(root, looks, int(count * share.y), count, false)]


func _blades(root: PackedVector2Array, looks: PackedColorArray, use: int, count: int, bent: bool) -> Array:
	var rows: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(1.0, 0.0), Vector2(-0.8, 0.5), Vector2(0.8, 0.5), Vector2(0.0, 1.0)]
	var tris := PackedInt32Array([0, 1, 3, 0, 3, 2, 2, 3, 4])
	if not bent:
		rows = [Vector2(-1.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)]
		tris = PackedInt32Array([0, 1, 2])
	var vs := rows.size()
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	verts.resize(use * vs)
	uvs.resize(use * vs)
	cols.resize(use * vs)
	idx.resize(use * tris.size())
	for i in use:
		var rank := float(i) / count
		for k in vs:
			var j := i * vs + k
			verts[j] = Vector3(root[i].x, rows[k].y, root[i].y)
			uvs[j] = Vector2(rows[k].x, rank)
			cols[j] = looks[i]
		for k in tris.size():
			idx[i * tris.size() + k] = i * vs + tris[k]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	return arrays


## Leaves: a six-cornered outline, bent up along the middle by the shader.
func _leaf_meshes(share: Vector2) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 1
	var outline: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(-0.3, 0.3), Vector2(-0.24, 0.68), Vector2(0.0, 1.0), Vector2(0.24, 0.68), Vector2(0.3, 0.3)]
	return _loose_meshes(int(leaves * PATCH * PATCH), share, rng, func() -> Array:
		var pts := PackedVector3Array()
		var plump := rng.randf_range(0.8, 1.35)
		for o in outline:
			pts.append(Vector3(o.x * plump, 0.0, o.y))
		return pts, PackedInt32Array([0, 1, 3, 1, 2, 3, 0, 3, 5, 5, 3, 4]))


## Stones: two uneven rings and a top.
func _stone_meshes(share: Vector2) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 2
	var tris := PackedInt32Array()
	for i in 6:
		var j := (i + 1) % 6
		tris.append_array([i, j, 6 + i, j, 6 + j, 6 + i, 6 + i, 6 + j, 12])
	return _loose_meshes(int(stones * PATCH * PATCH), share, rng, func() -> Array:
		var pts := PackedVector3Array()
		var long := rng.randf_range(0.65, 1.0)
		for ring in 2:
			for i in 6:
				var r := rng.randf_range(0.82, 1.12) * (1.0 if ring == 0 else 0.74)
				var way := Vector2.from_angle((i + rng.randf_range(-0.25, 0.25)) * TAU / 6.0) * r
				pts.append(Vector3(way.x, -0.35 if ring == 0 else rng.randf_range(0.34, 0.6), way.y * long))
		pts.append(Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.55, 0.78), rng.randf_range(-0.2, 0.2)))
		return pts, tris)


## Scatters `count` loose pieces over a patch: `shape` gives the corners of the next one, `tris` joins them.
func _loose_meshes(count: int, share: Vector2, rng: RandomNumberGenerator, shape: Callable, tris: PackedInt32Array) -> Array:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var corners := 0
	for i in count:
		var pts: PackedVector3Array = shape.call()
		corners = pts.size()
		var root := (Vector2(rng.randf(), rng.randf()) - Vector2(0.5, 0.5)) * PATCH
		var look := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		for t in tris:
			idx.append(verts.size() + t)
		for p in pts:
			verts.append(Vector3(root.x, 0.0, root.y))
			uvs.append(Vector2(float(i) / count, p.y))
			uv2s.append(Vector2(p.x, p.z))
			cols.append(look)
	var out := []
	for part: float in [1.0, share.x, share.y]:
		var use := int(count * part)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts.slice(0, use * corners)
		arrays[Mesh.ARRAY_TEX_UV] = uvs.slice(0, use * corners)
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s.slice(0, use * corners)
		arrays[Mesh.ARRAY_COLOR] = cols.slice(0, use * corners)
		arrays[Mesh.ARRAY_INDEX] = idx.slice(0, use * tris.size())
		out.append(arrays)
	return out


# ---- laying the patches out ------------------------------------------------------

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_patches.visible = DayNight.cave < 0.9
	if not is_visible_in_tree() or not _patches.visible:
		return
	_tell_feet(cam.global_position)
	if cam.global_position.distance_to(_last) > SLACK:
		_last = cam.global_position
		patch_count = 0
		for l in _layers:
			_lay_out(l, Vector2(_last.x, _last.z))


func _lay_out(l: Layer, eye: Vector2) -> void:
	var mid_patch := Vector2i((eye / PATCH).floor())
	var reach := ceili((l.thin.w + SLACK) / PATCH)
	var wanted := {}
	for z in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var at := mid_patch + Vector2i(x, z)
			var mid := (Vector2(at) + Vector2(0.5, 0.5)) * PATCH
			var near := ((eye - mid).abs() - Vector2.ONE * PATCH * 0.5).max(Vector2.ZERO).length() - SLACK
			if near < l.thin.w and _any_here(l, at):
				wanted[at] = 0 if near < l.thin.y else (1 if near < l.thin.z else 2)
	for at: Vector2i in l.tiles.keys():
		if not wanted.has(at):
			var gone: MeshInstance3D = l.tiles[at]
			gone.visible = false
			l.spare.append(gone)
			l.tiles.erase(at)
	for at: Vector2i in wanted:
		var mi: MeshInstance3D = l.tiles.get(at)
		if mi == null:
			mi = l.spare.pop_back() if not l.spare.is_empty() else _new_patch()
			l.tiles[at] = mi
			var ground: Vector2 = _span[at]
			# A quarter turn at random, so no two neighbours are the same patch.
			mi.global_transform = Transform3D(Basis(Vector3.UP, (absi(hash(at)) % 4) * PI * 0.5), Vector3((at.x + 0.5) * PATCH, 0.0, (at.y + 0.5) * PATCH))
			mi.custom_aabb = AABB(Vector3(-PATCH * 0.5 - 0.3, ground.x - 0.2, -PATCH * 0.5 - 0.3), Vector3(PATCH + 0.6, ground.y - ground.x + 0.7, PATCH + 0.6))
			mi.visible = true
		mi.mesh = l.meshes[wanted[at]]
	patch_count += l.tiles.size()


func _new_patch() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_patches.add_child(mi)
	return mi


## Could any of this layer lie in this patch? Worked out once per patch, with the patch's lowest and highest ground.
func _any_here(l: Layer, at: Vector2i) -> bool:
	if l.here.has(at):
		return l.here[at]
	var zone := terrain.global_position
	var from := Vector2i(((Vector2(at) * PATCH - Vector2(zone.x, zone.z) + Vector2.ONE * _half) / _cell).floor())
	var span := ceili(PATCH / _cell) + 1
	var any := false
	var low := INF
	var high := -INF
	for z in range(maxi(from.y, 0), mini(from.y + span + 1, _n)):
		for x in range(maxi(from.x, 0), mini(from.x + span + 1, _n)):
			any = any or l.grows.call(_ground.get_pixel(x, z), _extra.get_pixel(x, z).r)
			var y := _heights.get_pixel(x, z).r + zone.y
			low = minf(low, y)
			high = maxf(high, y)
	_span[at] = Vector2(low, high)
	l.here[at] = any
	return any


## The nearest bodies standing in the grass press it down.
func _tell_feet(eye: Vector3) -> void:
	var near: Array = []
	for group: StringName in [&"player", &"players", &"enemies"]:
		for b in get_tree().get_nodes_in_group(group):
			var n3 := b as Node3D
			if n3 == null or not n3.is_visible_in_tree():
				continue
			var d := n3.global_position.distance_squared_to(eye)
			if d < 400.0 and not near.any(func(e: Array) -> bool: return e[1] == n3):
				near.append([d, n3])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var feet := PackedVector4Array()
	for e: Array in near.slice(0, FEET):
		var p: Vector3 = (e[1] as Node3D).global_position
		feet.append(Vector4(p.x, p.y, p.z, 0.55))
	if _layers.is_empty():
		return
	_layers[0].mat.set_shader_parameter(&"feet_count", feet.size())
	feet.resize(FEET)
	_layers[0].mat.set_shader_parameter(&"feet", feet)
