class_name HighcrownArt
extends Node3D
## The Highcrown backdrop seen from the Tithelands: a cheap model of the rebuilt fortress
## (levels/highcrown/highcrown_layout.gd) with the same silhouette. Backdrop only, no collision.
##
## The wall runs along x at z = 0 and faces south (+z), where the road arrives. The instance is
## scaled 1.6 in the zone, so heights here are the real ones over the Siege Lines (y 6) divided by
## 1.6: H(y) = (y - 6) / 1.6. Sideways the fortress is squeezed to 0.52 (x) and 0.4 (z, counted from
## the south curtain at z 84.6), which keeps every landmark in line: the south curtain and its
## Great Gate; the bailey; the Rule Wall; the inner castle with the Great Hall, Chapel, Noble Wing,
## Commandery and the keep (roof terrace 78 m, spire 108 m, above every tower, which top out at 76).
## Everything shares a handful of materials; merlons and windows are one MultiMesh each.
##
## From far off the fog would hide all of it, so castle_skyline.gd draws it as a dark shape in the mist instead
## (docs/tithelands_overhaul/ROUND7_PLAN.md); the walls below are only drawn while that shape is fading out.

const ASHLAR := preload("res://assets/castle/materials/ashlar.tres")
const ASHLAR_DARK := preload("res://assets/castle/materials/ashlar_dark.tres")
const SLATE := preload("res://assets/castle/materials/slate.tres")
const CLOTH := preload("res://levels/common/materials/cloth_white.tres")
const IRON := preload("res://levels/common/materials/iron.tres")
const DARK_WOOD := preload("res://levels/common/materials/dark_wood.tres")
const PLASTER := preload("res://levels/common/materials/plaster.tres")
const THATCH := preload("res://levels/common/materials/thatch.tres")
const WOOD := preload("res://levels/common/materials/wood.tres")
const SKYLINE := preload("res://game/world/castle_skyline.gd")

const WALL_HALF := 70.0
const WALL_H := 18.0
const FRONT_Z := 3.0
const BAILEY_Y := 3.75    # the outer bailey (real 12)
const WARD_Y := 11.0      # the inner castle's ground (real 24)
const RULE_Z := -36.0     # the Rule Wall
const NORTH_Z := -75.0    # the inner castle's north wall
const INNER_X := 52.0     # the inner castle's east and west walls
const KEEP_Z := -64.0
const KEEP_TOP := 45.0    # roof terrace, real 78
const SPIRE_TOP := 64.5   # real 108

var _rng := RandomNumberGenerator.new()
var _merlons: Array[Transform3D] = []
var _windows: Array[Transform3D] = []
var _slits: Array[Transform3D] = []
var _lit: Array[Material] = []   # the materials that are lights (windows, beacons, torches)


func _ready() -> void:
	# The scene's old blocks (towers, cones, keep, spire) are replaced below; only the wall stays.
	for c in get_children():
		if c.name == &"Wall":
			(c as MeshInstance3D).material_override = ASHLAR
		else:
			c.queue_free()
	_south_front()
	_curtains()
	_towers()
	_inner_castle()
	_keep()
	_bailey()
	_banners()
	_torches()
	_flush_merlons()
	_flush_windows()
	_beacons()
	_exempt_from_fog()
	_raise_skyline()


# --- helpers ----------------------------------------------------------------------

func _mat_emit(color: Color, energy: float, fogless := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.disable_fog = fogless
	if energy >= 1.0:
		_lit.append(m)
	return m


func _add_box(pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


## A block standing on y0 up to y1, centred on (x, z).
func _block(x: float, z: float, y0: float, y1: float, w: float, d: float, mat: Material = ASHLAR) -> MeshInstance3D:
	return _add_box(Vector3(x, (y0 + y1) * 0.5, z), Vector3(w, y1 - y0, d), mat)


func _cyl(x: float, z: float, y0: float, y1: float, r0: float, r1: float, mat: Material = ASHLAR, segs := 10) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r0
	cm.top_radius = r1
	cm.height = y1 - y0
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = Vector3(x, (y0 + y1) * 0.5, z)
	add_child(mi)
	return mi


## A gabled roof (a prism whose ridge runs along x), sitting on y.
func _gable(x: float, z: float, y: float, w: float, h: float, d: float, mat: Material = SLATE) -> void:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(w, h, d)
	mi.mesh = pm
	mi.material_override = mat
	mi.position = Vector3(x, y + h * 0.5, z)
	add_child(mi)


## Merlons along a line at height y (two corners a and b given as x, z).
func _merlon_line(a: Vector2, b: Vector2, y: float, step := 2.6) -> void:
	var d := b - a
	var n := maxi(int(d.length() / step), 1)
	var basis := Basis(Vector3.UP, atan2(-d.y, d.x))
	for i in n:
		var p := a + d * ((i + 0.5) / n)
		_merlons.append(Transform3D(basis, Vector3(p.x, y + 0.7, p.y)))


func _merlon_rect(cx: float, cz: float, w: float, d: float, y: float) -> void:
	var x0 := cx - w * 0.5
	var x1 := cx + w * 0.5
	var z0 := cz - d * 0.5
	var z1 := cz + d * 0.5
	_merlon_line(Vector2(x0, z1), Vector2(x1, z1), y)
	_merlon_line(Vector2(x1, z0), Vector2(x1, z1), y)
	_merlon_line(Vector2(x0, z0), Vector2(x1, z0), y)
	_merlon_line(Vector2(x0, z0), Vector2(x0, z1), y)


func _merlon_ring(cx: float, cz: float, r: float, y: float) -> void:
	var n := maxi(int(TAU * r / 2.4), 6)
	for i in n:
		var a := TAU * (i + 0.5) / n
		_merlons.append(Transform3D(Basis(Vector3.UP, -a - PI * 0.5),
				Vector3(cx + cos(a) * r, y + 0.7, cz + sin(a) * r)))


func _flush_merlons() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(1.5, 1.4, 1.0)
	mm.mesh = bm
	mm.instance_count = _merlons.size()
	for i in _merlons.size():
		mm.set_instance_transform(i, _merlons[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = ASHLAR
	add_child(mmi)


## A lit window on a south face (the face is at z).
func _window(x: float, y: float, z: float) -> void:
	_windows.append(Transform3D(Basis(), Vector3(x, y, z + 0.08)))


func _slit(x: float, y: float, z: float) -> void:
	_slits.append(Transform3D(Basis(), Vector3(x, y, z + 0.08)))


func _flush_windows() -> void:
	# Lit windows ignore fog: a glowing grid is how the keep reads on a misty night.
	var glow := _mat_emit(Color(1.0, 0.62, 0.26), 2.4, true)
	_multi(_windows, Vector3(1.0, 2.4, 0.2), glow)
	_multi(_slits, Vector3(0.45, 1.5, 0.2), _mat_emit(Color(1.0, 0.55, 0.22), 1.3, true))


func _multi(list: Array[Transform3D], size: Vector3, mat: Material) -> void:
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = size
	mm.mesh = bm
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)


# --- the south front: the 140 m curtain, its Great Gate and four towers --------------

func _south_front() -> void:
	_merlon_line(Vector2(-WALL_HALF, FRONT_Z - 0.4), Vector2(WALL_HALF, FRONT_Z - 0.4), WALL_H, 3.2)
	_merlon_line(Vector2(-WALL_HALF, -FRONT_Z + 0.4), Vector2(WALL_HALF, -FRONT_Z + 0.4), WALL_H, 3.2)
	# The Great Gate: two flanking blocks and a lintel; the arch is a dark recess.
	for sx in [-1.0, 1.0]:
		_block(sx * 11.0, FRONT_Z + 3.0, 0.0, 26.0, 9.0, 8.0)
		_merlon_rect(sx * 11.0, FRONT_Z + 3.0, 8.4, 7.4, 26.0)
		_slit(sx * 11.0, 20.0, FRONT_Z + 7.0)
		_slit(sx * 11.0 - 2.4, 20.0, FRONT_Z + 7.0)
		_slit(sx * 11.0 + 2.4, 20.0, FRONT_Z + 7.0)
	_block(0.0, FRONT_Z + 3.0, 14.0, 26.0, 14.0, 8.0)
	_merlon_line(Vector2(-6.5, FRONT_Z + 6.6), Vector2(6.5, FRONT_Z + 6.6), 26.0, 2.6)
	var hollow := StandardMaterial3D.new()
	hollow.albedo_color = Color(0.015, 0.012, 0.01)
	hollow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add_box(Vector3(0, 7.0, FRONT_Z + 7.05), Vector3(10, 14, 0.2), hollow)
	for i in range(-4, 5):
		_add_box(Vector3(i * 1.1, 11.0, FRONT_Z + 7.2), Vector3(0.14, 6.0, 0.14), IRON)
	_add_box(Vector3(0, 8.1, FRONT_Z + 7.2), Vector3(10, 0.2, 0.2), IRON)
	_add_box(Vector3(0, 11.0, FRONT_Z + 7.2), Vector3(10, 0.2, 0.2), IRON)
	# Mid towers on the curtain (real: square, top 46) and the round corner towers (turret top 62).
	for sx in [-1.0, 1.0]:
		_block(sx * 35.0, 0.5, 0.0, 25.0, 6.5, 7.0)
		_merlon_rect(sx * 35.0, 0.5, 6.0, 6.5, 25.0)
		_slit(sx * 35.0, 20.0, 4.0)
		_slit(sx * 35.0, 12.0, 4.0)
		_round_tower(sx * WALL_HALF, 0.0, 5.5, 17.5, 35.0, 3.6)


## A round tower: a shaft to the wall walk (platform), then a narrower turret above it.
func _round_tower(x: float, z: float, r: float, platform: float, top: float, turret_r: float) -> void:
	_cyl(x, z, 0.0, platform, r * 1.12, r)
	_merlon_ring(x, z, r - 0.3, platform)
	_cyl(x, z, platform, top, turret_r * 1.06, turret_r, ASHLAR, 8)
	_merlon_ring(x, z, turret_r - 0.2, top)
	_slit(x, platform * 0.6, z + r * 1.0)


func _square_tower(x: float, z: float, w: float, top: float) -> void:
	_block(x, z, 0.0, top, w, w)
	_merlon_rect(x, z, w - 0.5, w - 0.5, top)


# --- the curtain walls ---------------------------------------------------------------

func _curtains() -> void:
	# The bailey: its ground, the east and west curtains and the Rule Wall across the back.
	_block(0.0, (RULE_Z - 3.0) * 0.5, 0.0, BAILEY_Y, 136.0, absf(RULE_Z) - 3.0 + 0.0, ASHLAR_DARK)
	for sx in [-1.0, 1.0]:
		_block(sx * WALL_HALF, RULE_Z * 0.5, 0.0, 17.5, 4.0, absf(RULE_Z))
		_merlon_line(Vector2(sx * (WALL_HALF + 1.6), 0.0), Vector2(sx * (WALL_HALF + 1.6), RULE_Z), 17.5, 3.2)
		_merlon_line(Vector2(sx * (WALL_HALF - 1.6), 0.0), Vector2(sx * (WALL_HALF - 1.6), RULE_Z), 17.5, 3.2)
	# The Rule Wall (real 44) with the Rule Gate in its middle.
	_block(0.0, RULE_Z, 0.0, 23.75, 140.0, 3.0)
	_merlon_line(Vector2(-WALL_HALF, RULE_Z + 1.2), Vector2(WALL_HALF, RULE_Z + 1.2), 23.75, 3.2)
	var hollow := StandardMaterial3D.new()
	hollow.albedo_color = Color(0.015, 0.012, 0.01)
	hollow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add_box(Vector3(0, 14.0, RULE_Z + 1.55), Vector3(4.0, 6.0, 0.2), hollow)
	# The inner castle: its ground (real 24), the east and west walls and the north wall (real 46).
	_block(0.0, (RULE_Z + NORTH_Z) * 0.5, 0.0, WARD_Y, INNER_X * 2.0, absf(NORTH_Z - RULE_Z), ASHLAR_DARK)
	for sx in [-1.0, 1.0]:
		_block(sx * INNER_X, (RULE_Z + NORTH_Z) * 0.5, 0.0, 25.0, 3.0, absf(NORTH_Z - RULE_Z))
		_merlon_line(Vector2(sx * (INNER_X + 1.0), RULE_Z), Vector2(sx * (INNER_X + 1.0), NORTH_Z), 25.0, 3.2)
	_block(0.0, NORTH_Z, 0.0, 25.0, INNER_X * 2.0, 3.0)
	_merlon_line(Vector2(-INNER_X, NORTH_Z + 1.0), Vector2(INNER_X, NORTH_Z + 1.0), 25.0, 3.2)


func _towers() -> void:
	# The Rule Wall's round corner towers (top 66) and its square towers (the Armoury Tower is the east one).
	for sx in [-1.0, 1.0]:
		_round_tower(sx * WALL_HALF, RULE_Z, 4.6, 23.75, 37.5, 2.9)
		_square_tower(sx * INNER_X, RULE_Z, 6.0, 23.75)
		# The Gorge Tower on the east cliff and its twin on the west curtain (top 48).
		_square_tower(sx * (WALL_HALF + 1.0), (-23.4 if sx > 0.0 else -7.4), 6.0, 26.0)
		# The inner castle's towers: round at the north corners (top 76), square halfway (top 58).
		_round_tower(sx * INNER_X, NORTH_Z, 5.0, 25.0, 44.0, 3.3)
		_square_tower(sx * INNER_X, -55.4, 5.5, 32.5)
	_square_tower(-18.7, NORTH_Z, 5.5, 33.75)
	# The Noble Tower, beside the Noble Wing (top 46, the Sky Bridge leaves it).
	_square_tower(39.5, -56.0, 5.4, 25.0)


# --- the inner castle: hall, chapel, noble wing, commandery and the rest ---------------

func _inner_castle() -> void:
	# The Great Hall (wall 20 on the ward ground, a gabled slate roof) and the forebuilding bridge.
	_block(0.0, -49.0, WARD_Y, 23.75, 14.0, 10.0)
	_gable(0.0, -49.0, 23.75, 15.0, 5.5, 11.0)
	for col in [-4.5, -1.5, 1.5, 4.5]:
		_window(col, 17.0, -44.0)
		_window(col, 20.5, -44.0)
	_block(0.0, -56.0, 16.0, 18.5, 3.0, 4.0, DARK_WOOD)   # the Forebuilding Bridge into the keep
	# The Chapel, west: a tall nave and a bell-cote.
	_block(-31.0, -48.0, WARD_Y, 19.4, 7.5, 9.0)
	_gable(-31.0, -48.0, 19.4, 8.2, 4.5, 9.8)
	_block(-31.0, -43.5, 19.4, 24.0, 1.6, 1.6)
	_window(-31.0, 16.5, -43.5)
	# The Noble Wing, east, a flat roof with a parapet (36.4), and the Commandery (31.4).
	_block(32.0, -50.0, WARD_Y, 19.0, 8.4, 11.0)
	_merlon_rect(32.0, -50.0, 8.0, 10.5, 19.0)
	for col in [-2.6, 0.0, 2.6]:
		_window(32.0 + col, 15.5, -44.5)
	_block(17.0, -42.0, WARD_Y, 15.9, 6.2, 4.0)
	_merlon_rect(17.0, -42.0, 5.8, 3.6, 15.9)
	_window(17.0, 14.0, -40.0)
	# The Guard Quarters and the Archive (flat roofs, west).
	_block(-17.0, -61.0, WARD_Y, 16.25, 6.2, 8.0)
	_merlon_rect(-17.0, -61.0, 5.8, 7.6, 16.25)
	_block(-30.0, -67.6, WARD_Y, 15.6, 10.0, 5.0)
	_merlon_rect(-30.0, -67.6, 9.6, 4.6, 15.6)


func _keep() -> void:
	# The keep: four floors and a roof terrace at 78 m, corner turrets, then the spire to 108 m. Same outline as
	# the real keep (castle_works.gd, "Keep look overhaul"): battered plinth, pale string courses at the floor
	# lines, a corbel table and stone machicolation lip, slate-capped turrets, a belfry stage under the spire.
	var kz := KEEP_Z
	var pale := ASHLAR.duplicate() as StandardMaterial3D
	pale.albedo_color = Color(1.18, 1.14, 1.06)
	_block(0.0, kz, 11.25, 14.0, 13.7, 12.7, ASHLAR_DARK)   # the battered plinth
	_block(0.0, kz, 0.0, KEEP_TOP, 13.0, 12.0)
	for y: float in [17.8, 24.7, 31.6]:   # the string courses, just under each floor
		_block(0.0, kz, y - 0.18, y + 0.18, 13.3, 12.3, pale)
	_block(0.0, kz, KEEP_TOP - 1.7, KEEP_TOP - 0.6, 13.3, 12.3, ASHLAR_DARK)   # the corbel table
	_block(0.0, kz, KEEP_TOP - 0.6, KEEP_TOP + 0.5, 13.9, 12.9, pale)   # the machicolation lip
	_merlon_rect(0.0, kz, 13.4, 12.4, KEEP_TOP + 0.5)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var top := 50.0 if (sx < 0.0 and sz > 0.0) else 48.0   # the south-west turret holds the spire stair
			var tx: float = sx * 6.5
			var tzz: float = kz + sz * 6.0
			_cyl(tx, tzz, KEEP_TOP - 6.0, top, 1.9, 1.7, ASHLAR, 8)
			_cyl(tx, tzz, top - 0.7, top, 2.25, 2.25, pale, 8)
			_cyl(tx, tzz, top, top + 5.0, 2.3, 0.0, SLATE, 8)   # the slate cone
			_add_box(Vector3(tx, top + 5.4, tzz), Vector3(0.12, 0.9, 0.12), IRON)
	# The spire: a square belfry stage with dark louvred openings, a corbel table, and a slate cone.
	_block(0.0, kz, KEEP_TOP + 0.5, 53.75, 4.9, 3.9, ASHLAR)
	_block(0.0, kz, 53.2, 53.75, 5.5, 4.5, pale)
	_block(0.0, kz, 47.2, 47.5, 5.1, 4.1, pale)
	var dark := _mat_emit(Color(0.03, 0.03, 0.035), 0.0)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(sx * 0.8, 50.4, kz + 1.97), Vector3(0.55, 2.0, 0.1), dark)
	_cyl(0.0, kz, 53.75, SPIRE_TOP, 3.4, 0.0, SLATE, 8)
	_add_box(Vector3(0, SPIRE_TOP + 0.6, kz), Vector3(0.16, 1.4, 0.16), _mat_emit(Color(0.76, 0.64, 0.36), 0.2))
	_add_box(Vector3(0, SPIRE_TOP + 0.9, kz), Vector3(0.6, 0.14, 0.14), _mat_emit(Color(0.76, 0.64, 0.36), 0.2))
	# Lit windows on the keep's south face (z kz + 6): slits low, small lights on K2, two-lights on K3.
	var face := kz + 6.0
	for x in [-1.9, 1.9]:
		_slit(x, 14.0, face)
		_slit(x, 21.0, face)
		_window(x * 0.85, 28.0, face)


# --- the bailey: barracks, stables and the rest, mostly hidden behind the curtain -------

func _bailey() -> void:
	_rng.seed = 4242
	var z := -9.0
	while z > RULE_Z + 5.0:
		var x := -62.0
		while x < 62.0:
			var w := _rng.randf_range(6.0, 9.0)
			var d := _rng.randf_range(5.0, 7.0)
			if absf(x) > 6.0 and _rng.randf() < 0.8:
				_house(Vector3(x + w * 0.5, BAILEY_Y, z), w, d)
			x += w + _rng.randf_range(2.0, 4.0)
		z -= 9.0


func _house(pos: Vector3, w: float, d: float) -> void:
	var h := _rng.randf_range(4.5, 7.5)
	_add_box(pos + Vector3(0, h * 0.5, 0), Vector3(w, h, d), PLASTER)
	_gable(pos.x, pos.z, pos.y + h, w + 0.8, _rng.randf_range(3.0, 4.6), d + 0.8, THATCH)
	if _rng.randf() < 0.5:
		_add_box(pos + Vector3(-w * 0.2, h * 0.55, d * 0.5 + 0.06), Vector3(0.9, 1.0, 0.1),
				_house_glow())


var _glow_mat: StandardMaterial3D


func _house_glow() -> StandardMaterial3D:
	if _glow_mat == null:
		_glow_mat = _mat_emit(Color(1.0, 0.6, 0.25), 1.8)
	return _glow_mat


# --- banners, torches, beacons ---------------------------------------------------------

## The White Knights' banners: the outpost's ivory banners with the red cross (one emblem everywhere).
func _banners() -> void:
	var big := load("res://assets/outpost/white_knights/WK01_large_white_knights_banner.scn") as PackedScene
	var narrow := load("res://assets/outpost/white_knights/WK02_narrow_hanging_banner.scn") as PackedScene
	for x in [-60.0, -48.0, -36.0, -26.0, 26.0, 36.0, 48.0, 60.0]:
		_hang(big, Vector3(x, 16.5, FRONT_Z + 0.12))
	for sx in [-1.0, 1.0]:
		_hang(narrow, Vector3(sx * 11.0, 22.5, FRONT_Z + 7.12))
		# On the Rule Wall and the keep's face, seen over the bailey and the hall.
		_hang(big, Vector3(sx * 24.0, 22.0, RULE_Z + 1.62))
		_hang(big, Vector3(sx * 4.2, KEEP_TOP - 1.5, KEEP_Z + 6.12))
		_hang(narrow, Vector3(sx * 8.0, KEEP_TOP - 1.0, KEEP_Z + 6.12))


func _hang(scene: PackedScene, p: Vector3) -> void:
	var n := scene.instantiate() as Node3D
	n.position = p
	add_child(n)


func _torches() -> void:
	var flame := _mat_emit(Color(1.0, 0.55, 0.2), 4.0)
	for sx in [-1.0, 1.0]:
		_add_box(Vector3(sx * 5.8, 3.4, FRONT_Z + 7.0), Vector3(0.12, 1.2, 0.12), DARK_WOOD)
		_add_box(Vector3(sx * 5.8, 4.2, FRONT_Z + 7.0), Vector3(0.3, 0.4, 0.3), flame)
		var l := OmniLight3D.new()
		l.position = Vector3(sx * 5.8, 4.8, FRONT_Z + 8.0)
		l.light_color = Color(1.0, 0.6, 0.3)
		l.light_energy = 2.2
		l.omni_range = 18.0
		add_child(l)


# Highcrown is 350 m from the start altar, far beyond where the zone fog hides things: the fog
# leaves a hazy shape, and a beacon on each landmark tower (ignoring fog) shows the skyline.
func _beacons() -> void:
	var flame := _mat_emit(Color(1.0, 0.55, 0.2), 6.0, true)
	var list: Array[Transform3D] = []
	for p in [Vector3(-WALL_HALF, 36.0, 0.0), Vector3(WALL_HALF, 36.0, 0.0),
			Vector3(-WALL_HALF, 38.5, RULE_Z), Vector3(WALL_HALF, 38.5, RULE_Z),
			Vector3(-INNER_X, 45.0, NORTH_Z), Vector3(INNER_X, 45.0, NORTH_Z),
			Vector3(71.0, 27.0, -23.4), Vector3(-6.5, 51.0, KEEP_Z + 6.0),
			Vector3(0.0, SPIRE_TOP + 2.4, KEEP_Z)]:
		list.append(Transform3D(Basis(), p))
	_multi(list, Vector3(2.0, 1.3, 2.0), flame)


func _exempt_from_fog() -> void:
	# Hundreds of small meshes: none of them cast shadows.
	for c in get_children():
		var mi := c as GeometryInstance3D
		if mi != null:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The far-off view. The walls move under one node, which the skyline switches on only while it fades; the
## skyline itself hangs under a plain Node, so it stays up when realm.gd hides this stand-in for the real castle.
func _raise_skyline() -> void:
	var walls := Node3D.new()
	walls.name = "Walls"
	for c in get_children():
		if c.is_queued_for_deletion():
			continue
		remove_child(c)
		walls.add_child(c)
	add_child(walls)
	var apart := Node.new()
	apart.name = "Apart"
	add_child(apart)
	var sky := SKYLINE.new()
	sky.name = "Skyline"
	apart.add_child(sky)
	sky.build(walls, global_transform, _lit)
