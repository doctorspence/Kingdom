class_name GulletProps
extends RefCounted
## Starting-zone props (assets/props) placed in the Gullet: [scene, x, z, yaw degrees]. Local
## meters, floor at y = 0 (same frame as gullet.gd). Light and fire come with the props.
## Order of the story: travellers who never left the yard, the three men who refused to leave the
## sealed passage, bandit trophies in the camp, workers who died in the Excavation, and what
## Harl has left in the deep chamber.

const FIRE_BASKET := "lighting/LT01_fire_basket"
const LAMP_POST := "lighting/LT04_lantern_post"
const SHRINE_CANDLES := "lighting/LT07_shrine_candles"
const PACK := "camp/CM03_travel_pack"
const PACKS := "camp/CM04_pack_pile"
const SKIN := "camp/CM05_water_skin"
const SKELETON := "bones/BN01_skeleton_lying"
const SKULLS := "bones/BN02_skulls"
const BONES := "bones/BN03_scattered_bones"
const RIBS := "bones/BN04_rib_cage"
const BONE_PILE := "bones/BN05_bone_pile"
const STAG := "bones/BN06_stag_skull"
const BODY := "bones/BN07_body_under_cloth"
const SLUMPED := "bones/BN08_skeleton_slumped"

const ITEMS := [
	# 1 Entrance yard: what the bandits left of the travellers who vanished on the road.
	[BODY, -52.0, 29.5, 20.0],
	[PACKS, -47.5, 18.8, 200.0],
	[SKIN, -46.2, 19.6, 70.0],
	[SKULLS, -50.5, 20.0, 40.0],
	[FIRE_BASKET, -44.5, 20.5, 0.0],
	[FIRE_BASKET, -44.5, 31.0, 0.0],
	# 2 Old tunnels.
	[BONES, -35.0, 26.2, 10.0],
	[RIBS, -30.0, 23.8, 80.0],
	# Hidden chest room: one of the three men who refused to leave.
	[SLUMPED, -56.5, 4.2, 90.0],
	[SKULLS, -52.0, 5.6, 120.0],
	# 3 Bandit camp: trophies, packs, light.
	[BONE_PILE, -12.5, -15.5, 0.0],
	[BONES, -8.5, -16.0, 30.0],
	[STAG, 20.5, -16.3, 100.0],
	[PACK, -0.5, 7.6, 30.0],
	[PACKS, 13.5, 7.4, 190.0],
	[SKIN, 9.0, 3.0, 60.0],
	[FIRE_BASKET, -12.0, -8.0, 0.0],
	[FIRE_BASKET, 24.5, -4.5, 0.0],
	[LAMP_POST, 1.3, -11.2, 0.0],
	# 4 Shrine alcove.
	[SHRINE_CANDLES, 22.4, 17.2, 90.0],
	# 5 The Excavation: workers who died there.
	[SLUMPED, 55.0, 4.6, 180.0],
	[BODY, 50.0, -14.0, 25.0],
	[RIBS, 58.0, -2.0, 10.0],
	[SKULLS, 59.5, -6.0, 60.0],
	[FIRE_BASKET, 40.5, -1.0, 0.0],
	[FIRE_BASKET, 60.0, -12.5, 0.0],
	[LAMP_POST, 44.0, -8.0, 0.0],
	# The corridor to the fog gate: a warning.
	[BONES, 49.0, 12.0, 0.0],
	[SKULLS, 50.0, 18.5, 30.0],
	# 6 Deep chamber: Harl's leavings.
	[FIRE_BASKET, 46.2, 26.0, 0.0],
	[FIRE_BASKET, 51.8, 26.0, 0.0],
	[BONE_PILE, 10.5, 28.0, 0.0],
	[BONE_PILE, 56.0, 38.0, 90.0],
	[BONE_PILE, 33.0, 39.0, 0.0],
	[BODY, 24.0, 26.0, 70.0],
	[SKELETON, 44.0, 34.0, 15.0],
	[SLUMPED, 36.5, 40.7, 180.0],
]


static func place(parent: Node3D) -> void:
	var cache := {}
	for it in ITEMS:
		var path := "res://assets/props/%s.scn" % it[0]
		if not cache.has(path):
			cache[path] = load(path)
		var ps := cache[path] as PackedScene
		if ps == null:
			push_warning("GulletProps: missing %s" % path)
			continue
		var n := ps.instantiate() as Node3D
		n.position = Vector3(it[1], 0.0, it[2])
		n.rotation_degrees.y = it[3]
		parent.add_child(n)
	_camp_dressing(parent)
	# Low floor clutter casts no shadows: it barely shows one, and every fire's shadow map would redraw it (perf, round 3).
	var cd := parent.get_node_or_null(^"CampDressing")
	if cd != null:
		for gi in cd.find_children("*", "GeometryInstance3D", true, false):
			(gi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---- Bandit camp: lived-in floor dressing (round 3, area 4) ---------------------------------
# Everything here is LOOK only and NON-SOLID: scene props have their collision and lights
# stripped, and the hand-made bits are one merged vertex-coloured mesh with no body. Enemies
# steer against collision and there is no navmesh, so nothing may become solid.
# Crowded on the west (sleeping, stolen goods, weapons), sparse on the east.

const _P := "res://assets/props/"
const _H := "res://assets/hideout/"
const _BARRELS := [Vector2(-4.0, 0.0), Vector2(19.0, -9.5)]  # powder barrels: 2 m clear, knee-high only to 4.5 m
const _FIRE := Vector2(6.5, -3.0)  # fire and its seating: clear to 3.6 m
# Spawn spots, stair and ladder feet, shaft pools, the barricade gate: [x, z, radius].
const _KEEP := [
	[1.5, -4.0, 1.5], [11.5, -4.0, 1.5], [3.5, 2.5, 1.5], [10.0, 4.0, 1.5], [20.5, 0.0, 1.5], [-1.0, 7.0, 1.5],
	[-10.5, -6.0, 2.0], [23.2, -13.0, 2.0], [-4.0, -4.0, 3.0], [14.0, -10.0, 3.0], [-17.0, 5.4, 3.0],
]
# What gullet_camp.gd already places, so new things do not sit inside it: [x, z, radius].
const _EXISTING := [
	[0.2, -8.6, 2.2], [-11.5, -13.1, 1.5], [-3.0, 6.0, 2.6], [-0.6, 4.2, 1.0], [11.0, 6.2, 2.6], [13.4, 4.4, 1.0],
	[21.0, 4.8, 2.6], [23.4, 3.0, 1.0], [-8.0, 5.0, 1.5], [24.5, -9.5, 2.0], [-9.5, 3.5, 2.0], [25.0, 6.3, 2.0],
	[-13.2, 6.8, 1.0], [24.0, 2.0, 1.0], [-9.0, 2.6, 0.6], [23.2, -8.3, 0.6], [-12.6, -0.6, 1.0], [25.8, -7.0, 1.0],
	[-12.0, -8.0, 1.0], [24.5, -4.5, 1.0], [1.3, -11.2, 1.0], [-12.5, -15.5, 1.2], [-8.5, -16.0, 1.2],
	[-0.5, 7.6, 0.9], [13.5, 7.4, 1.0], [9.0, 3.0, 0.9], [20.5, -16.3, 1.0], [9.1, -1.8, 1.0], [2.9, -5.2, 1.2],
]
# Main walking lines (gullet_walk_check): 2 m wide, so 1 m plus the item's own size.
const _ROUTES := [
	[Vector2(-20, -5), Vector2(0, -5), Vector2(20, -5), Vector2(27, -2), Vector2(40, 0)],
	[Vector2(0, -5), Vector2(14, 2), Vector2(17, 14)],
]
const _RIVER := [Vector2(16, -18.8), Vector2(15.2, -13), Vector2(17.5, -8), Vector2(19, -3.5), Vector2(22.5, -1.2), Vector2(26, -0.7)]

# [scene, x, z, yaw degrees, tall]
const _CAMP_ASSETS := [
	# Cooking, north of the fire: pot, water, bowls, food.
	[_P + "camp/CM02_cauldron_tripod.scn", 9.8, -7.8, 0.0, true],
	[_H + "Camp_Equipment/utensils.scn", 11.4, -7.1, 30.0, false],
	[_H + "Storage_Containers/bucket_water.scn", 8.0, -7.1, 0.0, false],
	[_H + "Storage_Containers/basket_turnips.scn", 10.2, -9.3, 40.0, false],
	[_P + "bones/BN03_scattered_bones.scn", 6.8, 3.0, 0.0, false],
	# Water: barrels by the spring where the stream comes out of the wall.
	[_H + "Storage_Containers/barrel_water.scn", 9.6, -17.2, 0.0, true],
	[_H + "Storage_Containers/barrel_water.scn", 10.8, -16.5, 0.0, true],
	[_H + "Storage_Containers/barrel_water.scn", 9.9, -15.6, 0.0, true],
	[_H + "Storage_Containers/bucket_empty.scn", 12.0, -15.2, 0.0, false],
	# Sleeping, west and south-west: crowded. A single blanket on the east side.
	[_H + "Camp_Equipment/bedding_open.scn", -7.2, 7.5, 70.0, false],
	[_H + "Camp_Equipment/bedding_blanket.scn", -5.6, 8.0, 110.0, false],
	[_H + "Camp_Equipment/bedding_rolled.scn", -12.4, 3.6, 20.0, false],
	[_P + "camp/CM04_pack_pile.scn", -11.4, 8.2, 160.0, false],
	[_P + "camp/CM03_travel_pack.scn", -9.0, 8.3, -20.0, false],
	[_H + "Camp_Equipment/bedding_blanket.scn", 17.4, 7.6, 200.0, false],
	# Stolen goods, north-west under the walkway: opened crates, sacks, a strongbox, packs.
	[_H + "Storage_Containers/crate_open.scn", -4.4, -15.7, 15.0, true],
	[_H + "Storage_Containers/crate_broken.scn", -6.6, -15.4, 70.0, true],
	[_H + "Storage_Containers/sack_slumped.scn", -3.2, -15.0, 30.0, false],
	[_H + "Storage_Containers/sack_grain.scn", -2.4, -16.7, 0.0, false],
	[_H + "Storage_Containers/chest_closed.scn", -0.9, -16.3, 170.0, true],
	[_P + "camp/CM03_travel_pack.scn", -5.4, -13.4, 120.0, false],
]


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## True if something of size `r` (and knee-high or taller) may stand at (x, z).
static func _camp_ok(x: float, z: float, tall: bool, r: float) -> bool:
	var p := Vector2(x, z)
	for b in _BARRELS:
		var d := p.distance_to(b)
		if d < 2.0 + r or (tall and d < 4.5):
			return false
	if p.distance_to(_FIRE) < 3.6 + r:
		return false
	for k in _KEEP:
		if p.distance_to(Vector2(k[0], k[1])) < k[2] + r:
			return false
	for e in _EXISTING:
		if p.distance_to(Vector2(e[0], e[1])) < e[2] + r * 0.5:
			return false
	for route in _ROUTES:
		for i in route.size() - 1:
			if _seg_dist(p, route[i], route[i + 1]) < 1.0 + r:
				return false
	for i in _RIVER.size() - 1:
		if _seg_dist(p, _RIVER[i], _RIVER[i + 1]) < 1.3 + r:
			return false
	return true


static func _strip(n: Node) -> void:
	for c in n.get_children():
		if c is CollisionObject3D or c is CollisionShape3D or c is Light3D or c.name == "Collision":
			n.remove_child(c)
			c.free()
		else:
			_strip(c)


## Vertex-coloured merge of simple solids: one mesh, no collision.
class Acc:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	var rng := RandomNumberGenerator.new()

	func add(mesh: PrimitiveMesh, xf: Transform3D, col: Color) -> void:
		var a := mesh.get_mesh_arrays()
		var base := v.size()
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var k := 1.0 + rng.randf_range(-0.12, 0.12)
		var cc := Color(col.r * k, col.g * k, col.b * k)
		for j in vs.size():
			v.append(xf * vs[j])
			n.append((xf.basis * ns[j]).normalized())
			c.append(cc)
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for j in ix.size():
			i.append(base + ix[j])

	func box(center: Vector3, size: Vector3, basis: Basis, col: Color) -> void:
		var m := BoxMesh.new()
		m.size = size
		add(m, Transform3D(basis, center), col)

	## Round stick between two points.
	func rod(a: Vector3, b: Vector3, r: float, col: Color, r_top := -1.0) -> void:
		var d := b - a
		if d.length() < 0.001:
			return
		var m := CylinderMesh.new()
		m.height = d.length()
		m.bottom_radius = r
		m.top_radius = r if r_top < 0.0 else r_top
		m.radial_segments = 6
		m.rings = 1
		add(m, Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (a + b) * 0.5), col)

	func disc(center: Vector3, r: float, h: float, col: Color) -> void:
		var m := CylinderMesh.new()
		m.height = h
		m.top_radius = r
		m.bottom_radius = r
		m.radial_segments = 9
		m.rings = 1
		add(m, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), center), col)

	func build() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = i
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return am


const _WOOD := Color(0.27, 0.19, 0.12)
const _WOOD_PALE := Color(0.46, 0.35, 0.22)
const _IRON := Color(0.2, 0.2, 0.21)
const _STRAW := Color(0.5, 0.42, 0.2)
const _BONE := Color(0.62, 0.58, 0.48)


static func _camp_dressing(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "CampDressing"
	parent.add_child(root)
	for it in _CAMP_ASSETS:
		if not _camp_ok(it[1], it[2], it[4], 0.5):
			push_warning("GulletProps: camp item skipped (keep-out): %s at %s,%s" % [it[0], it[1], it[2]])
			continue
		var ps := load(it[0]) as PackedScene
		if ps == null:
			push_warning("GulletProps: missing %s" % it[0])
			continue
		var n := ps.instantiate() as Node3D
		_strip(n)
		if (it[0] as String).contains("cauldron"):
			_dim_glow(n)
		n.position = Vector3(it[1], 0.0, it[2])
		n.rotation_degrees.y = it[3]
		root.add_child(n)

	var a := Acc.new()
	a.rng.seed = 4401
	var rng := a.rng
	# Cut wood (textured bark, pale only on fresh cuts) goes in its own mesh.
	var w := Acc.new()
	w.rng.seed = 4402
	# Cut wood by the cooking corner: a stack, a chopping stump and split billets.
	if _camp_ok(7.2, -9.0, true, 0.9):
		_wood_stack(w, Vector3(7.2, 0.0, -9.0), 0.2)
	if _camp_ok(8.9, -9.6, false, 0.4):
		_stump(w, Vector3(8.9, 0.0, -9.6), 0.38, 0.25)
		_log(w, Vector3(9.55, 0.06, -9.3), Vector3(10.0, 0.07, -9.08), 0.07)
		_log(w, Vector3(9.35, 0.06, -9.95), Vector3(9.85, 0.07, -10.05), 0.065)
		_log(w, Vector3(9.15, 0.05, -9.0), Vector3(9.45, 0.06, -8.8), 0.05)
	# Bowls and a dropped spoon by the pot.
	for bw in [Vector2(10.5, -6.8), Vector2(10.9, -6.3), Vector2(9.0, -6.6)]:
		if _camp_ok(bw.x, bw.y, false, 0.2):
			a.disc(Vector3(bw.x, 0.03, bw.y), 0.1, 0.06, Color(0.25, 0.24, 0.23))
	# Trough under the spring, with its seep stain on the floor.
	if _camp_ok(13.2, -17.5, true, 1.0):
		_trough(a, Vector3(13.2, 0.0, -17.5), 0.0)
		a.disc(Vector3(14.4, 0.025, -17.2), 0.85, 0.05, Color(0.1, 0.1, 0.1))
		a.disc(Vector3(14.0, 0.03, -16.6), 0.5, 0.05, Color(0.12, 0.12, 0.11))
	# Stolen goods: cloth spilled from the opened crate, a broken cart wheel, loose sacks.
	var cloths := [Color(0.42, 0.33, 0.2), Color(0.3, 0.34, 0.4), Color(0.4, 0.38, 0.34), Color(0.36, 0.2, 0.17)]
	for k in 5:
		var cp := Vector3(-4.5 + rng.randf_range(-0.9, 0.7), 0.025, -14.6 + rng.randf_range(-0.5, 0.5))
		if _camp_ok(cp.x, cp.z, false, 0.2):
			a.box(cp, Vector3(rng.randf_range(0.4, 0.8), 0.04, rng.randf_range(0.3, 0.6)), Basis(Vector3.UP, rng.randf() * TAU), cloths[k % 4])
	if _camp_ok(-7.8, -16.7, true, 0.8):
		_wheel(a, Vector3(-7.8, 0.0, -16.7), 0.5, 0.35)
	# Weapons and tools: a stack of spears and shields (west, more) and one on the east wall.
	for spk in [[Vector3(-12.9, 0.0, 2.2), 0.4], [Vector3(26.4, 0.0, 3.9), 2.6]]:
		if _camp_ok(spk[0].x, spk[0].z, true, 0.6):
			_spear_stack(a, spk[0], spk[1])
	# Whetstone on a stump with two quivers.
	if _camp_ok(3.6, -8.0, true, 0.6):
		_stump(w, Vector3(3.6, 0.0, -8.0), 0.34, 0.22)
		a.box(Vector3(3.62, 0.4, -8.0), Vector3(0.36, 0.1, 0.16), Basis(Vector3.UP, 0.4), Color(0.4, 0.4, 0.38))
		for q in 2:
			var qb := Vector3(4.2 + q * 0.25, 0.0, -8.0 + q * 0.3)
			a.rod(qb, qb + Vector3(-0.2, 0.55, 0.0), 0.07, Color(0.26, 0.17, 0.1))
			for f in 3:
				a.rod(qb + Vector3(-0.2, 0.5, 0.0), qb + Vector3(-0.3 + f * 0.04, 0.85, 0.03 * f), 0.006, _WOOD_PALE)
	# Litter: spilled straw round the beds, scraps and bones in the trodden ring round the fire.
	for bed in [Vector3(-6.4, 0, 7.6), Vector3(-12.4, 0, 3.6), Vector3(17.4, 0, 7.6)]:
		var cnt := 7 if bed.x > 0.0 else 14
		for k in cnt:
			var st: Vector3 = bed + Vector3(rng.randf_range(-1.8, 1.8), 0.02, rng.randf_range(-1.4, 1.4))
			if _camp_ok(st.x, st.z, false, 0.1):
				a.box(st, Vector3(rng.randf_range(0.3, 0.6), 0.025, 0.03), Basis(Vector3.UP, rng.randf() * TAU), _STRAW)
	for k in 70:
		var ang := rng.randf() * TAU
		var rr := rng.randf_range(3.8, 6.5)
		var sp := Vector3(_FIRE.x + cos(ang) * rr, 0.02, _FIRE.y + sin(ang) * rr)
		if not _camp_ok(sp.x, sp.z, false, 0.1):
			continue
		match k % 4:
			0, 1:
				a.rod(sp, sp + Vector3(rng.randf_range(-0.14, 0.14), 0.01, rng.randf_range(-0.14, 0.14)), 0.016, _BONE)
			2:
				a.box(sp, Vector3(0.1, 0.03, 0.07), Basis(Vector3.UP, rng.randf() * TAU), Color(0.22, 0.14, 0.09))
			3:
				a.box(sp, Vector3(0.22, 0.02, 0.16), Basis(Vector3.UP, rng.randf() * TAU), Color(0.17, 0.13, 0.1))
	var mi := MeshInstance3D.new()
	mi.name = "CampLitter"
	mi.mesh = a.build()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var wm := MeshInstance3D.new()
	wm.name = "CampWood"
	wm.mesh = w.build()
	var wmat := StandardMaterial3D.new()
	wmat.vertex_color_use_as_albedo = true
	wmat.albedo_texture = load("res://assets/textures_painted/bark/color.png")
	wmat.uv1_triplanar = true
	wmat.uv1_scale = Vector3(1.6, 1.6, 1.6)
	wmat.roughness = 1.0
	wm.material_override = wmat
	wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(wm)


const _BARK := Color(0.5, 0.38, 0.27)
const _CUT := Color(0.8, 0.6, 0.38)
const _RING := Color(0.55, 0.38, 0.22)


## Dim any emissive material under `n` so the pot's embers glow faintly instead of looking like a light source.
static func _dim_glow(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
				if m != null and m.emission_enabled:
					var d := m.duplicate() as StandardMaterial3D
					d.emission_energy_multiplier = m.emission_energy_multiplier * 0.3
					d.emission = m.emission.darkened(0.35)
					mi.set_surface_override_material(s, d)
	for c in n.get_children():
		_dim_glow(c)


## Cylinder with a chosen facet count between two points, so logs are not all the same smooth hex.
static func _cyl(a: Acc, p: Vector3, q: Vector3, r: float, r2: float, segs: int, col: Color) -> void:
	var d := q - p
	if d.length() < 0.001:
		return
	var m := CylinderMesh.new()
	m.height = d.length()
	m.bottom_radius = r
	m.top_radius = r2
	m.radial_segments = segs
	m.rings = 1
	a.add(m, Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis(Vector3.UP, a.rng.randf() * TAU), (p + q) * 0.5), col)


## A split log: rough bark outside, warm pale fresh-cut ends with a darker heart ring.
static func _log(a: Acc, p: Vector3, q: Vector3, r: float) -> void:
	var d := (q - p).normalized()
	var wob := Vector3(a.rng.randf_range(-0.01, 0.01), a.rng.randf_range(-0.01, 0.01), a.rng.randf_range(-0.01, 0.01))
	_cyl(a, p, q + wob, r, r * a.rng.randf_range(0.85, 1.05), a.rng.randi_range(5, 7), _BARK * a.rng.randf_range(0.75, 1.0))
	for e in 2:
		var at := p - d * 0.004 if e == 0 else q + d * 0.004
		_cyl(a, at - d * 0.004, at + d * 0.004, r * 0.9, r * 0.9, 7, _CUT)
		var at2 := at + (d * 0.003 if e == 1 else -d * 0.003)
		_cyl(a, at2 - d * 0.003, at2 + d * 0.003, r * 0.4, r * 0.4, 6, _RING)


## Firewood: rows of irregular split logs, some with a flat pale split face showing.
static func _wood_stack(a: Acc, c: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var rows := [[5, 0.11], [4, 0.31], [3, 0.5], [2, 0.67]]
	for row in rows:
		for k in row[0]:
			var zo: float = (k - (row[0] - 1) * 0.5) * 0.23 + a.rng.randf_range(-0.03, 0.03)
			var yo: float = row[1] + a.rng.randf_range(-0.02, 0.03)
			var l := a.rng.randf_range(0.46, 0.6)
			var sh := a.rng.randf_range(-0.07, 0.07)
			var r := a.rng.randf_range(0.085, 0.125)
			var p0 := c + b * Vector3(-l + sh, yo, zo)
			var p1 := c + b * Vector3(l + sh, yo + a.rng.randf_range(-0.02, 0.02), zo + a.rng.randf_range(-0.03, 0.03))
			_log(a, p0, p1, r)
			if a.rng.randf() < 0.4:
				# A flat split face along the side, pale and fresh.
				a.box((p0 + p1) * 0.5 + Vector3(0, r * 0.55, 0), Vector3(l * 1.3, 0.012, r * 0.9), b, _CUT * 0.92)


## Chopping stump / block: irregular, flared at the root, bark sides, end-grain rings on a pale top, an axe notch.
static func _stump(a: Acc, c: Vector3, h: float, r: float) -> void:
	var rng := a.rng
	_cyl(a, c, c + Vector3(0, h, 0), r * 1.15, r, 11, _BARK * 0.85)
	_cyl(a, c + Vector3(0.02, 0.0, 0.01), c + Vector3(0.02, h * 0.97, 0.01), r * 1.0, r * 0.93, 7, _BARK * 0.7)
	# Root flares.
	for k in 4:
		var ang := rng.randf() * TAU
		var f := c + Vector3(cos(ang) * r * 0.95, 0.0, sin(ang) * r * 0.95)
		_cyl(a, f, f + Vector3(cos(ang) * 0.1, 0.06, sin(ang) * 0.1), 0.05, 0.02, 5, _BARK * 0.8)
	# Top face: pale cut with concentric rings.
	var top := c + Vector3(0, h, 0)
	_cyl(a, top + Vector3(0, -0.004, 0), top + Vector3(0, 0.006, 0), r * 0.97, r * 0.97, 12, _CUT)
	for k in 4:
		var rr := r * (0.78 - k * 0.18)
		var y := 0.008 + k * 0.0015
		_cyl(a, top + Vector3(0, y - 0.0015, 0), top + Vector3(0, y + 0.0015, 0), rr, rr, 12, _RING if k % 2 == 0 else _CUT)
	# Axe notch, and a cleaver bite across the top.
	a.box(top + Vector3(0.04, 0.014, 0.0), Vector3(r * 1.3, 0.012, 0.03), Basis(Vector3.UP, rng.randf() * TAU), Color(0.3, 0.2, 0.12))


static func _trough(a: Acc, c: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	a.box(c + b * Vector3(0, 0.1, 0), Vector3(1.8, 0.1, 0.55), b, _WOOD)
	a.box(c + b * Vector3(0, 0.3, 0.27), Vector3(1.8, 0.34, 0.07), b, _WOOD)
	a.box(c + b * Vector3(0, 0.3, -0.27), Vector3(1.8, 0.34, 0.07), b, _WOOD)
	a.box(c + b * Vector3(0.9, 0.3, 0), Vector3(0.07, 0.34, 0.55), b, _WOOD)
	a.box(c + b * Vector3(-0.9, 0.3, 0), Vector3(0.07, 0.34, 0.55), b, _WOOD)
	a.box(c + b * Vector3(0, 0.34, 0), Vector3(1.7, 0.02, 0.45), b, Color(0.13, 0.18, 0.2))
	for lx in [-0.7, 0.7]:
		a.box(c + b * Vector3(lx, 0.05, 0), Vector3(0.12, 0.1, 0.62), b, _WOOD_PALE)


## Broken cart wheel leaning on its side, a rim gap and two spokes gone.
static func _wheel(a: Acc, c: Vector3, yaw: float, lean: float) -> void:
	var o := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean), c + Vector3(0, 0.5, 0))
	var R := 0.5
	for k in 12:
		if k >= 4 and k <= 6:
			continue
		var th := TAU * k / 12.0
		var m := BoxMesh.new()
		m.size = Vector3(R * TAU / 12.0 * 1.05, 0.09, 0.08)
		a.add(m, o * Transform3D(Basis(Vector3.BACK, th + PI * 0.5), Vector3(cos(th) * R, sin(th) * R, 0)), _WOOD)
	for k in 6:
		if k == 2 or k == 4:
			continue
		var th := TAU * k / 6.0 + 0.2
		var m := BoxMesh.new()
		m.size = Vector3(R, 0.06, 0.06)
		a.add(m, o * Transform3D(Basis(Vector3.BACK, th), Vector3(cos(th) * R * 0.5, sin(th) * R * 0.5, 0)), _WOOD_PALE)
	var hub := CylinderMesh.new()
	hub.height = 0.14
	hub.top_radius = 0.09
	hub.bottom_radius = 0.09
	hub.radial_segments = 8
	a.add(hub, o * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), _IRON)


## Three spears stacked against each other, with two shields leaning on them.
static func _spear_stack(a: Acc, c: Vector3, yaw: float) -> void:
	var apex := c + Vector3(0, 1.55, 0)
	for k in 3:
		var ang := yaw + TAU * k / 3.0
		var base := c + Vector3(cos(ang) * 0.42, 0.02, sin(ang) * 0.42)
		var dir := (apex - base).normalized()
		a.rod(base, apex + dir * 0.35, 0.02, _WOOD_PALE)
		a.rod(apex + dir * 0.35, apex + dir * 0.6, 0.035, _IRON, 0.002)
	var cols := [Color(0.36, 0.17, 0.14), Color(0.3, 0.3, 0.26)]
	for k in 2:
		var ang := yaw + 0.9 + k * 2.2
		var sc := c + Vector3(cos(ang) * 0.62, 0.36, sin(ang) * 0.62)
		var m := CylinderMesh.new()
		m.height = 0.05
		m.top_radius = 0.38
		m.bottom_radius = 0.38
		m.radial_segments = 10
		# Axis points out and slightly up: the shield leans back against the spears.
		var out := Vector3(cos(ang), 0.0, sin(ang))
		var axis := (out + Vector3(0, 0.45, 0)).normalized()
		a.add(m, Transform3D(Basis(Quaternion(Vector3.UP, axis)), sc), cols[k])
		a.add(m, Transform3D(Basis(Quaternion(Vector3.UP, axis)), sc + axis * 0.03).scaled_local(Vector3(0.3, 1.0, 0.3)), _IRON)
