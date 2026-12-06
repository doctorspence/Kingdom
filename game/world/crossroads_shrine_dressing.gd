class_name CrossroadsShrineDressing
extends Node3D
## The Crossroads Shrine's stone housing and its clearing (Tithelands polish, iteration 2).
## A child of the shrine: everything here is built in the shrine's own frame (its +Z faces
## the south approach, the shrine's old pillar and flame stay in the middle).
## Stepped plinth, four stone piers under a slate-and-oak gable, a hung lantern, a cluster
## of weathered standing stones behind, a flagstone path out to the road junction, and a
## ring of edging stones that breaks where the path, the signpost and the spawn route are.
## Only meshes (no collision) except the four piers and the standing stones.

## World position the worn path runs out to (the road junction), in zone metres.
@export var path_target := Vector2(1.5, 113.5)
@export var path_stones := 12
@export var seed_value := 4116

var _stone: StandardMaterial3D
var _stone_dark: StandardMaterial3D
var _oak: StandardMaterial3D
var _slate: StandardMaterial3D
var _flag: StandardMaterial3D
var _terrain: Node3D


func _ready() -> void:
	# Wait a frame: the Places node snaps the shrine onto the ground after it is ready.
	await get_tree().process_frame
	_terrain = get_tree().get_first_node_in_group(&"zone_terrain") as Node3D
	_make_materials()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_plinth()
	_housing()
	_standing_stones(rng)
	_path(rng)
	_edging(rng)
	_lights()


func _tex(tex: String, tint: Color, uv: float, normal := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures_painted/%s/color.png" % tex)
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures_painted/%s/normal.png" % tex)
	m.normal_scale = normal
	m.roughness_texture = load("res://assets/textures_painted/%s/rough.png" % tex)
	m.uv1_scale = Vector3(uv, uv, uv)
	m.uv1_triplanar = true
	m.metallic_specular = 0.2
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _make_materials() -> void:
	_stone = _tex("cliff", Color(0.62, 0.6, 0.56), 0.7, 1.3)
	_stone_dark = _tex("cliff", Color(0.42, 0.41, 0.39), 0.7, 1.3)
	_oak = _tex("wood", Color(0.5, 0.4, 0.32), 0.8, 1.0)
	_slate = _tex("scree", Color(0.34, 0.34, 0.36), 0.6, 1.2)
	_flag = _tex("stonewall", Color(0.56, 0.55, 0.52), 0.8, 1.2)


## Ground height (relative to this node) under a point given in this node's local space.
func _gy(local: Vector3) -> float:
	if _terrain == null:
		return 0.0
	var w := to_global(local)
	return to_local(Vector3(w.x, _terrain.call(&"ground_y", w), w.z)).y


func _mesh(mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _box(size: Vector3, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(b, mat, pos, rot)


func _cyl(top: float, bottom: float, h: float, sides: int, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return _mesh(c, mat, pos, rot)


func _collider(shape: Shape3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	body.position = pos
	add_child(body)


# ---- the plinth: two wide, low octagonal steps (walk-over, no collision) -------------------

func _plinth() -> void:
	_cyl(2.75, 2.95, 0.2, 8, _stone_dark, Vector3(0, 0.1, 0), Vector3(0, deg_to_rad(11), 0))
	_cyl(2.2, 2.35, 0.2, 8, _stone, Vector3(0, 0.3, 0), Vector3(0, deg_to_rad(-6), 0))


# ---- the housing: four piers, two oak tie beams, a slate gable --------------------------------

func _housing() -> void:
	var py := 0.4
	var pier_h := 2.9
	var pxz := 1.45
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var p := Vector3(sx * pxz, py + pier_h * 0.5, sz * pxz)
			_box(Vector3(0.62, pier_h, 0.62), _stone, p, Vector3(0, deg_to_rad(sx * 4.0 + sz * 3.0), 0))
			# a chamfered cap stone, slightly wider, and a worn foot
			_box(Vector3(0.78, 0.2, 0.78), _stone_dark, Vector3(p.x, py + pier_h + 0.1, p.z))
			_box(Vector3(0.78, 0.26, 0.78), _stone_dark, Vector3(p.x, py + 0.13, p.z))
			_collider(_box_shape(Vector3(0.62, pier_h, 0.62)), p)
	var beam_y := py + pier_h + 0.32
	# Tie beams run across (X) on the two sides, one purlin along the ridge (Z).
	for sz in [-1.0, 1.0]:
		_box(Vector3(3.7, 0.24, 0.3), _oak, Vector3(0, beam_y, sz * pxz))
	_box(Vector3(0.28, 0.26, 3.5), _oak, Vector3(0, beam_y + 0.9, 0))
	# Gable: two slate slabs leaning against each other along X.
	var tilt := deg_to_rad(34.0)
	for s in [-1.0, 1.0]:
		_box(Vector3(2.25, 0.14, 3.9), _slate, Vector3(s * 0.95, beam_y + 0.62, 0), Vector3(0, 0, -s * tilt))
	_box(Vector3(0.3, 0.16, 4.0), _stone_dark, Vector3(0, beam_y + 1.1, 0))
	# Gable-end boards (oak) under the slate, front and back.
	for sz in [-1.0, 1.0]:
		var prism := PrismMesh.new()
		prism.size = Vector3(3.0, 0.95, 0.12)
		_mesh(prism, _oak, Vector3(0, beam_y + 0.45, sz * 1.85))
	# A hanging lantern iron and the lantern itself (the light is added in _lights).
	_box(Vector3(0.05, 0.5, 0.05), _stone_dark, Vector3(0.95, beam_y - 0.3, 0.6))
	var lantern := _box(Vector3(0.22, 0.3, 0.22), _oak, Vector3(0.95, beam_y - 0.7, 0.6))
	lantern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The old stone pillar's bowl sits in the middle; raise a little plinth beneath it so
	# it reads as an altar block rather than a stick.
	_box(Vector3(1.0, 0.5, 1.0), _stone, Vector3(0, 0.65, 0))


func _box_shape(size: Vector3) -> BoxShape3D:
	var s := BoxShape3D.new()
	s.size = size
	return s


# ---- weathered standing stones: a close, uneven cluster behind, one low one in front --------

func _standing_stones(rng: RandomNumberGenerator) -> void:
	# [x, z, height, width, lean degrees, yaw degrees] in the shrine's frame (back is -Z).
	var set := [
		[-3.1, -2.7, 2.5, 0.85, 5.0, 20.0],
		[-4.4, -1.4, 1.7, 0.7, -8.0, 70.0],
		[-2.0, -4.0, 1.35, 0.75, 7.0, -30.0],
		[-4.9, -3.3, 0.8, 0.9, -14.0, 10.0],
		[3.8, 2.5, 0.65, 0.7, 10.0, 40.0],
	]
	for s: Array in set:
		var pos := Vector3(s[0], 0.0, s[1])
		pos.y = _gy(pos)
		var h: float = s[2]
		var w: float = s[3]
		var rot := Vector3(deg_to_rad(float(s[4])) * 0.4, deg_to_rad(float(s[5])), deg_to_rad(float(s[4])))
		# A rough tapered monolith: five sides, narrower on top, sunk in the ground.
		var m := _cyl(w * 0.34, w * 0.58, h, 5, _stone_dark if rng.randf() < 0.5 else _stone, pos + Vector3(0, h * 0.5 - 0.15, 0), rot)
		m.scale = Vector3(1.0, 1.0, rng.randf_range(0.7, 0.9))
		if h > 1.2:
			_collider(_cyl_shape(w * 0.45, h), pos + Vector3(0, h * 0.5 - 0.15, 0))
	# A dropped capstone and a few fallen fragments against the largest stone.
	var cp := Vector3(-1.4, 0.0, -2.2)
	cp.y = _gy(cp)
	_box(Vector3(0.9, 0.3, 0.6), _stone, cp + Vector3(0, 0.1, 0), Vector3(0.05, deg_to_rad(35), 0.12))
	var fr := Vector3(-3.6, 0.0, -0.4)
	fr.y = _gy(fr)
	_box(Vector3(0.5, 0.22, 0.4), _stone_dark, fr + Vector3(0, 0.07, 0), Vector3(0, deg_to_rad(-20), 0.2))


func _cyl_shape(r: float, h: float) -> CylinderShape3D:
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	return s


# ---- the flagstone path out to the road junction ------------------------------------------------

func _path(rng: RandomNumberGenerator) -> void:
	var start := Vector2(global_position.x, global_position.z)
	var dir := path_target - start
	var total := dir.length()
	if total < 1.0:
		return
	dir /= total
	var side := Vector2(-dir.y, dir.x)
	var r0 := 3.0
	var run := maxf(total - r0, 1.0)
	for i in path_stones:
		var t := (float(i) + rng.randf_range(0.0, 0.5)) / float(path_stones)
		var dist := r0 + t * run
		# an S-curve and a little jitter so it reads as walked, not laid
		var sway := sin(t * 3.4 + 0.6) * 0.55 + rng.randf_range(-0.18, 0.18)
		var wp := start + dir * dist + side * sway
		var local := to_local(Vector3(wp.x, 0.0, wp.y))
		local.y = _gy(local) + 0.03
		var w := rng.randf_range(0.8, 1.35) * lerpf(1.0, 0.8, t)
		var d := rng.randf_range(0.6, 1.0)
		var yaw := atan2(dir.x, dir.y) + rng.randf_range(-0.5, 0.5)
		# Convert the world yaw into this node's frame.
		yaw -= rotation.y
		_box(Vector3(w, 0.09, d), _flag, local + Vector3(0, 0.0, 0), Vector3(0, yaw, 0))
		# Every third stone has a small neighbour chip: reads as broken flags.
		if i % 3 == 1:
			var off := side * rng.randf_range(0.7, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0)
			var lp2 := to_local(Vector3(wp.x + off.x, 0.0, wp.y + off.y))
			lp2.y = _gy(lp2) + 0.03
			_box(Vector3(0.45, 0.08, 0.4), _flag, lp2, Vector3(0, rng.randf() * TAU, 0))


# ---- edging stones round the clearing, left open at the path, signpost and spawn ----------------

func _edging(rng: RandomNumberGenerator) -> void:
	var start := Vector2(global_position.x, global_position.z)
	var to_path := (path_target - start).normalized()
	var a := rng.randf() * 0.3
	var radius := 5.3
	while a < TAU:
		var step := rng.randf_range(0.24, 0.5)
		a += step
		var r := radius + rng.randf_range(-0.5, 0.6)
		var wdir := Vector2(sin(a), cos(a))  # angle in the shrine's frame; Z forward
		var local := Vector3(wdir.x * r, 0.0, wdir.y * r)
		var w := to_global(local)
		var wxz := Vector2(w.x, w.z)
		# skip: along the path, near the signpost (-12, 114), on the road, or the spawn lane
		var wd := (wxz - start).normalized()
		if wd.dot(to_path) > 0.93:
			continue
		if wxz.distance_to(Vector2(-12.0, 114.0)) < 2.0:
			continue
		if wxz.x > -2.0 and wxz.y > 112.0:
			continue
		# leave the ring thin to the north (toward the oak) so it frames rather than fences
		if rng.randf() < 0.18:
			continue
		local.y = _gy(local)
		var sz := Vector3(rng.randf_range(0.45, 0.95), rng.randf_range(0.22, 0.42), rng.randf_range(0.4, 0.7))
		var mat := _stone_dark if rng.randf() < 0.4 else _stone
		_box(sz, mat, local + Vector3(0, sz.y * 0.3, 0), Vector3(rng.randf_range(-0.1, 0.1), rng.randf() * TAU, rng.randf_range(-0.12, 0.12)))


# ---- local light ------------------------------------------------------------------------------------

func _lights() -> void:
	# The hung lantern: warm, wide, casts the housing and standing-stone shadows on the ground.
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.95, 3.0, 0.6)
	lamp.light_color = Color(1.0, 0.68, 0.38)
	lamp.light_energy = 2.4
	lamp.omni_range = 12.0
	lamp.shadow_enabled = true
	lamp.light_volumetric_fog_energy = 1.2
	add_child(lamp)
	# A low ember-coloured fill by the standing stones so the cluster reads without a second shadow.
	var low := OmniLight3D.new()
	low.position = Vector3(-2.2, 0.8, -1.2)
	low.light_color = Color(1.0, 0.55, 0.28)
	low.light_energy = 0.9
	low.omni_range = 6.0
	low.shadow_enabled = false
	add_child(low)
