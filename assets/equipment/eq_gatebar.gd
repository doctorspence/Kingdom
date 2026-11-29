extends RefCounted
## Odo Vane's Gatebar: the iron bar that barred the Great Gate of Highcrown during the Cleansing,
## beaten into a two-handed weapon. Same conventions as eq_weapons.gd: grip at the origin, the
## bar pointing up (+Y), width along X, thickness along Z. Built by tools/build_gatebar.gd into
## assets/equipment/Weapons/Bars/gatebar.scn.

const Mesh_ := preload("res://assets/equipment/eq_mesh.gd")
const Kit := preload("res://assets/equipment/eq_kit.gd")

const BOTTOM := -0.46
const TOP := 1.16
const SQ := 0.072


static func _soot(base: String, tint: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = Kit.get_mat(base).duplicate()
	m.albedo_color = tint
	return m


static func build() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("iron")
	var sooty := _soot("iron", Color(0.42, 0.4, 0.39))
	var black := _soot("iron", Color(0.2, 0.19, 0.19))
	var leather = Kit.get_mat("leather_dark")
	var lathe_leather = Kit.get_mat("leather")

	# the bar: square section, a little thicker toward the claw end
	m.box(iron, Vector3(0, (BOTTOM + 0.9) * 0.5, 0), Vector3(SQ, 0.9 - BOTTOM, SQ))
	m.frustum(iron, Vector3(0, 0.98, 0), Vector2(SQ, SQ), Vector2(0.094, 0.094), 0.16)
	# butt: a capped end with a ring (the eye it was hauled by)
	m.box(sooty, Vector3(0, BOTTOM - 0.012, 0), Vector3(0.096, 0.04, 0.096))
	m.lathe(black, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, BOTTOM - 0.07, 0)),
			_ring_profile(0.04, 0.012), 12, true, false)
	# leather-wrapped grip, long enough for both hands (flat strips round the square bar)
	m.box(leather, Vector3(0, -0.07, 0), Vector3(SQ + 0.016, 0.5, SQ + 0.016))
	for i in 11:
		var y := -0.31 + i * 0.047
		m.box(lathe_leather, Vector3(0, y, 0), Vector3(SQ + 0.024, 0.016, SQ + 0.024), Basis(Vector3.UP, 0.12))
	m.box(black, Vector3(0, 0.19, 0), Vector3(SQ + 0.03, 0.02, SQ + 0.03))
	m.box(black, Vector3(0, -0.33, 0), Vector3(SQ + 0.03, 0.02, SQ + 0.03))

	# riveted iron bands up the bar
	for y: float in [0.34, 0.62, 0.86]:
		m.box(sooty, Vector3(0, y, 0), Vector3(SQ + 0.03, 0.05, SQ + 0.03))
		m.box(black, Vector3(0, y + 0.03, 0), Vector3(SQ + 0.016, 0.008, SQ + 0.016))
		m.box(black, Vector3(0, y - 0.03, 0), Vector3(SQ + 0.016, 0.008, SQ + 0.016))
		for s in [-1.0, 1.0]:
			m.sphere(iron, Vector3(s * (SQ * 0.5 + 0.017), y, 0), 0.0105, 6, 4)
			m.sphere(iron, Vector3(0, y, s * (SQ * 0.5 + 0.017)), 0.0105, 6, 4)

	# the claw end, where the bar sat in the gate's brackets: a flanged block and two prongs
	m.box(sooty, Vector3(0, 1.075, 0), Vector3(0.13, 0.04, 0.112))
	m.frustum(sooty, Vector3(0, 1.14, 0), Vector2(0.13, 0.112), Vector2(0.17, 0.112), 0.1)
	# flanges: two iron plates standing out either side of the block
	for s in [-1.0, 1.0]:
		m.frustum(iron, Vector3(s * 0.11, 1.095, 0), Vector2(0.08, 0.03), Vector2(0.06, 0.026), 0.11,
				Basis(Vector3.BACK, s * 0.0))
		m.sphere(black, Vector3(s * 0.114, 1.105, 0.016), 0.011, 6, 4)
		# the prongs of the claw, curving outward a little
		var base := Vector3(s * 0.06, 1.185, 0)
		var mid := Vector3(s * 0.08, 1.265, 0)
		var tip := Vector3(s * 0.115, 1.345, 0)
		m.rod(iron, base, mid, 0.034, 0.027, 4)
		m.rod(iron, mid, tip, 0.027, 0.005, 4)
	m.box(sooty, Vector3(0, 1.2, 0), Vector3(0.094, 0.044, 0.096))

	# old soot: dark flecks and smears on the bar and the claw
	var flecks := [Vector3(0.037, 0.46, 0.0), Vector3(-0.037, 0.74, 0.0), Vector3(0.0, 0.5, 0.037),
			Vector3(0.0, 1.0, -0.048), Vector3(0.066, 1.13, 0.0), Vector3(-0.054, 1.16, 0.0), Vector3(0.0, 0.24, 0.044)]
	for f: Vector3 in flecks:
		var big := 0.014 if f.y > 0.9 else 0.01
		m.box(black, f, Vector3(big * 1.6 if absf(f.x) < 0.01 else 0.006, big * 2.4, big * 1.6 if absf(f.z) < 0.01 else 0.006))

	var root := Node3D.new()
	root.name = "OdoVaneGatebar"
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = m.finish()
	root.add_child(mi)
	var t := Marker3D.new()
	t.name = "Tip"
	t.position = Vector3(0, 1.36, 0)
	root.add_child(t)
	return root


## Profile of a small ring (torus section) for lathe(): big radius, tube radius.
static func _ring_profile(big: float, small: float) -> Array:
	var prof := []
	for i in 9:
		var a := -PI * 0.5 + TAU * i / 8.0
		prof.append([big + cos(a) * small, sin(a) * small])
	return prof
