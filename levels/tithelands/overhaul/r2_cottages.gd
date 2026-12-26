extends Node3D
## Tithelands overhaul round 2, items 3 and 4 (cloth): what each of the six cottages has grown and lost, so every
## one reads differently in silhouette (ROUND2_PLAN.md 6.4). Additive: the baked buildings (assets/buildings) are not touched.
## Per cottage ONE merged mesh (a surface per material: wood, boards, thatch, moss, soot) plus ONE cloth mesh drawn by
## r2_arch/cloth_wind.gdshader (a vertex wind sway, no physics). Everything is in the cottage's own frame, attached to
## the wall planes of the baked variant (door, windows and chimney are read off PARAMS, which are the values the kit's
## seeded builder produced: see the table in building_kit.gd cottage()), so nothing floats and nothing covers a door or window.
## Nothing here is solid. Farm1's baked chimney smoke is switched off (the family fled, ROUND2_PLAN 6.6).
## Wall frames: u runs along the wall, v out from the wall's centre line, y up (front = the door wall, local +z).

const Kit := preload("res://assets/hideout/Materials/kit.gd")
const Arch := preload("res://levels/tithelands/overhaul/r2_arch/arch_kit.gd")
const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")

@export var terrain: ZoneTerrain

## Filled by the owner: problems found by KeepOut.check for this node's solid/placed pieces (read by tests).
var violations := PackedStringArray()
var cottage_count := 0
var piece_boxes := 0
var cloth_pieces := 0

## The numbers behind the four baked cottage variants (name-hash picks one; see building_kit.gd cottage(): seeds 11, 23, 37, 41).
## hx/hz: half length / half depth of the walls; door: x of the door's centre on the front wall (door is 1.1 wide, 2.1 high);
## chim: the chimney's centre (x, z). The plinth top and plate (where the thatch starts) are the heights of the wall.
const PARAMS := {
	0: {"hx": 2.888, "hz": 2.233, "plinth": 0.548, "plate": 2.898, "door": -0.666, "chim": Vector2(-3.618, -0.348)},
	1: {"hx": 3.007, "hz": 2.312, "plinth": 0.512, "plate": 2.862, "door": -0.577, "chim": Vector2(3.737, 0.366)},
	2: {"hx": 2.859, "hz": 2.255, "plinth": 0.573, "plate": 2.923, "door": -0.233, "chim": Vector2(3.589, -0.106)},
	3: {"hx": 3.055, "hz": 2.403, "plinth": 0.547, "plate": 2.897, "door": 0.577, "chim": Vector2(3.785, 0.113)},
}
## Window openings in wall frames [wall, u0, u1, y0, y1] (the kit's frame_wall holes); baked shutter state is random but fixed.
const WINDOWS := {
	0: [["front", 1.169, 2.009, 1.268, 1.948], ["right", -0.4, 0.4, 1.318, 1.918], ["back", -0.624, 0.136, 1.318, 1.918]],
	1: [["front", 1.234, 2.074, 1.232, 1.912], ["back", -1.328, -0.568, 1.282, 1.882], ["back", 0.5175, 1.2775, 1.282, 1.882], ["left", -0.4, 0.4, 1.232, 1.852]],
	2: [["front", 1.152, 1.992, 1.293, 1.973], ["back", -0.379, 0.381, 1.343, 1.943], ["left", -0.4, 0.4, 1.293, 1.913]],
	3: [["front", -2.1, -1.26, 1.267, 1.947], ["back", -1.341, -0.581, 1.317, 1.917], ["back", 0.744, 1.504, 1.317, 1.917], ["left", -0.4, 0.4, 1.267, 1.887]],
}
const PLACES := ["VillageW", "VillageE", "VillageS", "Farm1", "Farm2", "HamletCottage"]
const MOSS_AMOUNT := {"VillageW": 0.55, "VillageE": 0.35, "VillageS": 0.7, "Farm1": 1.0, "Farm2": 0.75, "HamletCottage": 1.7}

var _checks: Array = []  # [name, Place node, Rect2 in the cottage's x/z, top y (cottage frame), attached]


class Bld:
	extends RefCounted
	var mb: Kit.MB
	var st := SurfaceTool.new()
	var cloth_count := 0
	var p: Dictionary
	var xf: Transform3D        # the cottage's frame -> world (round 6: the Places node is scaled 1.3, so this has a scale)
	var sc := 1.0              # the uniform scale of xf: world metres per local metre
	var terrain: ZoneTerrain
	var hx: float
	var hz: float
	var frame := Transform3D.IDENTITY
	var wood: Material
	var boards: Material
	var thatch: Material
	var moss: Material
	var soot: Material
	var notes: Array = []

	func _init(par: Dictionary, x: Transform3D, t: ZoneTerrain, seed_: int) -> void:
		mb = Kit.MB.new(seed_)
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		p = par
		xf = x
		sc = x.basis.get_scale().x
		terrain = t
		hx = par.hx
		hz = par.hz
		wood = Arch.building_mat("oak_grey")
		boards = Arch.building_mat("planks_grey")
		thatch = Arch.building_mat("thatch_old")
		moss = Arch.moss()
		soot = Arch.building_mat("charred")

	# -- frames
	func wall_t(wall: String) -> Transform3D:
		match wall:
			"front":
				return Transform3D(Basis(), Vector3(0, 0, hz))
			"back":
				return Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -hz))
			"right":
				return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(hx, 0, 0))
			_:
				return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-hx, 0, 0))

	func enter(wall: String) -> void:
		frame = wall_t(wall)
		mb.push(frame)

	func leave() -> void:
		mb.pop()
		frame = Transform3D.IDENTITY

	## Cottage-frame point of a wall-frame point.
	func lp(v: Vector3) -> Vector3:
		return frame * v

	## Height of the ground (cottage frame y) under a wall-frame (u, v) point.
	func gnd(u: float, v: float) -> float:
		var l := frame * Vector3(u, 0, v)
		var w := xf * l
		return (terrain.height_at(w.x, w.z) - xf.origin.y) / sc   # local metres (the world drop divided by the scale)

	func gnd_local(l: Vector3) -> float:
		var w := xf * l
		return (terrain.height_at(w.x, w.z) - xf.origin.y) / sc

	## The ground's height above the cottage origin in WORLD metres under a cottage-frame point.
	func gnd_world(l: Vector3) -> float:
		var w := xf * l
		return terrain.height_at(w.x, w.z) - xf.origin.y

	func note(nm: String, wall: String, u0: float, u1: float, v0: float, v1: float, top: float, attached := true) -> void:
		var t := wall_t(wall)
		var pts := [t * Vector3(u0, 0, v0), t * Vector3(u1, 0, v0), t * Vector3(u0, 0, v1), t * Vector3(u1, 0, v1)]
		var r := Rect2(pts[0].x, pts[0].z, 0, 0)
		for q in pts:
			r = r.expand(Vector2(q.x, q.z))
		notes.append([nm, r, top, attached])

	func note_rect(nm: String, r: Rect2, top: float, attached := false) -> void:
		notes.append([nm, r, top, attached])

	# -- small parts
	func post(u: float, v: float, top: float, r := 0.075, base_lift := -0.06) -> void:
		var g := gnd(u, v)
		var a := Vector3(u, g + base_lift, v)
		var b := Vector3(u + mb.rng.randf_range(-0.012, 0.012), top, v + mb.rng.randf_range(-0.012, 0.012))
		Arch.pole(mb, wood, a, b, r, r * 0.9, 6)

	func beam_u(u0: float, u1: float, y: float, v: float, w := 0.11, h := 0.12) -> void:
		Arch.bar(mb, wood, Vector3(u0, y, v), Vector3(u1, y, v), w, h, Vector3.UP, 0.008)

	## A plank roof out from a wall over posts. Returns nothing; adds posts, plate, rafters, boards, fascia.
	func pentice(uc: float, width: float, v0: float, v1: float, y_in: float, y_out: float, with_posts := true, mossy := 0.0, thatched := false) -> void:
		var uL := uc - width * 0.5
		var uR := uc + width * 0.5
		var roof_mat: Material = thatch if thatched else boards
		beam_u(uL - 0.05, uR + 0.05, y_in - 0.06, v0 - 0.02, 0.1, 0.12)
		for k in 4:
			var u := lerpf(uL + 0.1, uR - 0.1, float(k) / 3.0)
			Arch.bar(mb, wood, Vector3(u, y_in - 0.1, v0 - 0.02), Vector3(u, y_out - 0.1, v1 + 0.1), 0.08, 0.1, Vector3.RIGHT, 0.005)
		beam_u(uL - 0.1, uR + 0.1, y_out - 0.1, v1 + 0.1, 0.12, 0.13)
		if thatched:
			Arch.board_roof(mb, boards, Vector3(uL, y_in - 0.02, v0), Vector3(uR, y_in - 0.02, v0), Vector3(uL, y_out - 0.03, v1 + 0.12), Vector3(uR, y_out - 0.03, v1 + 0.12), 0.3, 0.04)
			Arch.board_roof(mb, thatch, Vector3(uL - 0.08, y_in + 0.04, v0), Vector3(uR + 0.08, y_in + 0.04, v0), Vector3(uL - 0.08, y_out + 0.02, v1 + 0.2), Vector3(uR + 0.08, y_out + 0.02, v1 + 0.2), 0.34, 0.13)
		else:
			Arch.board_roof(mb, roof_mat, Vector3(uL - 0.06, y_in, v0), Vector3(uR + 0.06, y_in, v0), Vector3(uL - 0.06, y_out - 0.02, v1 + 0.14), Vector3(uR + 0.06, y_out - 0.02, v1 + 0.14), 0.22, 0.05)
			# a thicker lapped course along the lower edge
			Arch.bar(mb, roof_mat, Vector3(uL - 0.06, y_out + 0.03, v1 + 0.07), Vector3(uR + 0.06, y_out + 0.03, v1 + 0.07), 0.17, 0.045, Vector3.RIGHT, 0.004)
		if with_posts:
			post(uL + 0.05, v1 - 0.05, y_out - 0.1)
			post(uR - 0.05, v1 - 0.05, y_out - 0.1)
			for s in [-1.0, 1.0]:
				var u := (uL + 0.05) if s < 0.0 else (uR - 0.05)
				Arch.bar(mb, wood, Vector3(u, y_out - 0.62, v1 - 0.05), Vector3(u - s * 0.42, y_out - 0.1, v1 - 0.05), 0.07, 0.08, Vector3.RIGHT, 0.005)
		if mossy > 0.0:
			for k in int(2 + mossy * 3):
				var u := mb.rng.randf_range(uL, uR)
				var v := mb.rng.randf_range(v0 + 0.3, v1)
				var y := lerpf(y_in, y_out, (v - v0) / (v1 - v0)) + 0.05
				Arch.lump(mb, moss, Vector3(u, y, v), Vector3(mb.rng.randf_range(0.14, 0.28), 0.06, mb.rng.randf_range(0.12, 0.22)), mb.rng.randi(), mb.rng.randf() * PI)

	## A lean-to against a wall: posts out front, a board or thatch roof, a boarded side at each end.
	func lean_to(u0: float, u1: float, v0: float, v1: float, y_in: float, y_out: float, thatched := false, side_boards := true, mossy := 0.0) -> void:
		beam_u(u0, u1, y_in - 0.06, v0, 0.1, 0.12)
		var n := maxi(2, int((u1 - u0) / 0.8))
		for k in n + 1:
			var u := lerpf(u0 + 0.05, u1 - 0.05, float(k) / n)
			Arch.bar(mb, wood, Vector3(u, y_in - 0.1, v0), Vector3(u, y_out - 0.1, v1 + 0.1), 0.07, 0.09, Vector3.RIGHT, 0.005)
		beam_u(u0 - 0.05, u1 + 0.05, y_out - 0.1, v1 + 0.1, 0.1, 0.12)
		if thatched:
			Arch.board_roof(mb, thatch, Vector3(u0 - 0.1, y_in, v0), Vector3(u1 + 0.1, y_in, v0), Vector3(u0 - 0.1, y_out - 0.02, v1 + 0.22), Vector3(u1 + 0.1, y_out - 0.02, v1 + 0.22), 0.34, 0.15)
		else:
			Arch.board_roof(mb, boards, Vector3(u0 - 0.08, y_in, v0), Vector3(u1 + 0.08, y_in, v0), Vector3(u0 - 0.08, y_out - 0.02, v1 + 0.16), Vector3(u1 + 0.08, y_out - 0.02, v1 + 0.16), 0.2, 0.05)
		for u in [u0 + 0.06, u1 - 0.06]:
			post(u, v1 - 0.04, y_out - 0.1)
		if side_boards:
			for u in [u0 + 0.03, u1 - 0.03]:
				var count := int((v1 - v0) / 0.17)
				for k in count:
					var v := v0 + 0.1 + (v1 - v0 - 0.16) * (float(k) + 0.5) / count
					var top := lerpf(y_in, y_out, (v - v0) / (v1 - v0)) - 0.14
					var g := gnd(u, v)
					Arch.bar(mb, boards, Vector3(u, g - 0.03, v), Vector3(u, g + (top - g) * mb.rng.randf_range(0.92, 1.0) - 0.0, v), 0.15, 0.03, Vector3.BACK, 0.004)
		if mossy > 0.0:
			for k in int(2 + mossy * 3):
				var u := mb.rng.randf_range(u0, u1)
				var v := mb.rng.randf_range(v0 + 0.2, v1)
				var y := lerpf(y_in, y_out, (v - v0) / (v1 - v0)) + 0.04
				Arch.lump(mb, moss, Vector3(u, y, v), Vector3(mb.rng.randf_range(0.14, 0.26), 0.05, mb.rng.randf_range(0.12, 0.2)), mb.rng.randi(), mb.rng.randf() * PI)

	## Two closed plank leaves over a window, a little proud of the wall, with battens.
	func shutters_closed(u0: float, u1: float, y0: float, y1: float, v := 0.27) -> void:
		var h := y1 - y0 + 0.08
		var w := (u1 - u0) * 0.5 + 0.03
		for side in 2:
			var uc := u0 - 0.02 + w * 0.5 + side * (w - 0.02)
			var np := 3
			for i in np:
				var uu := uc - w * 0.5 + w * (i + 0.5) / np
				var yy := (y0 + y1) * 0.5
				mb.box(boards, Vector3(uu, yy, v), Vector3(w / np - 0.012, h, 0.04), Basis(Vector3.BACK, mb.rng.randf_range(-0.01, 0.01)), 0.004)
			for yy in [y0 + 0.14, y1 - 0.1]:
				mb.box(wood, Vector3(uc, yy, v + 0.03), Vector3(w - 0.02, 0.09, 0.03), Basis(), 0.003)

	## A bar of plank across a barred window.
	func plank_bar(u0: float, u1: float, y: float, v := 0.32, slant := 0.0) -> void:
		Arch.bar(mb, wood, Vector3(u0 - 0.12, y - slant, v), Vector3(u1 + 0.12, y + slant, v), 0.15, 0.04, Vector3.UP, 0.004)

	## Moss on the plinth and at the foot of a wall: u0..u1, skipping the door's span if `skip` is given.
	func moss_foot(u0: float, u1: float, amount: float, skip := Vector2.ZERO) -> void:
		var u := u0
		while u < u1:
			var step := mb.rng.randf_range(0.28, 0.6)
			u += step
			if skip.y > skip.x and u > skip.x and u < skip.y:
				continue
			if mb.rng.randf() > amount * 0.8:
				continue
			var big := mb.rng.randf() < 0.3
			var y := mb.rng.randf_range(-0.02, 0.42)
			var r := Vector3(mb.rng.randf_range(0.18, 0.34) * (1.4 if big else 1.0), mb.rng.randf_range(0.12, 0.2), 0.14)
			# A dome grows along local Y. Turn it onto the plinth and bed
			# its flat face inside the stone. Don't let the last step overshoot.
			var center := clampf(u, u0 + r.x, u1 - r.x)
			mb.push(Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(center, y, 0.16)))
			Arch.dome(mb, moss, Vector3.ZERO, Vector3(r.x, 0.11, r.y * 0.9), 0.0, 6)
			mb.pop()
			# a clump on the ground at the foot
			if mb.rng.randf() < 0.5:
				var g := gnd(center, 0.4)
				Arch.dome(mb, moss, Vector3(center, g - 0.01, 0.4), Vector3(mb.rng.randf_range(0.2, 0.38), 0.08, mb.rng.randf_range(0.16, 0.26)), mb.rng.randf() * PI, 6)

	## The ale-stake's bush: a drooping clump of dark leaf lumps hanging from `c`.
	func bush(c: Vector3, r: float) -> void:
		var leaf := Arch.leaf()
		for k in 8:
			var a := TAU * k / 8.0
			var off := Vector3(cos(a) * r * 0.5, -mb.rng.randf_range(0.0, 0.7) * r, sin(a) * r * 0.5)
			Arch.dome(mb, leaf, c + off, Vector3(r * 0.42, r * 0.6, r * 0.42), mb.rng.randf() * PI, 6, true)
		Arch.dome(mb, leaf, c + Vector3(0, r * 0.15, 0), Vector3(r * 0.6, r * 0.5, r * 0.6), 0.0, 6, true)

	# -- cloth
	func cloth_piece(a: Vector3, b: Vector3, drop: float, color: Color, tear := 0.0, sag := 0.03, out := Vector3.ZERO) -> void:
		Arch.add_cloth(st, a, b, drop, color, tear, sag, Vector3.DOWN, 5, 6, out)
		cloth_count += 1

	func cloth_wall(wall_u0: float, wall_u1: float, y_top: float, v: float, drop: float, color: Color, tear := 0.0, sag := 0.03) -> void:
		# in the CURRENT wall frame
		var a := frame * Vector3(wall_u0, y_top, v)
		var b := frame * Vector3(wall_u1, y_top, v)
		cloth_piece(a, b, drop, color, tear, sag, frame.basis * Vector3(0, 0, 1))


## Visual only (nothing here is solid): skipped in headless. Was switched off once while a build problem was hunted down.
const ENABLED := true

func _ready() -> void:
	if terrain == null or not ENABLED or DisplayServer.get_name() == "headless":
		return
	_build.call_deferred()


func _build() -> void:
	var zone := get_parent() as Node3D
	var places := zone.get_node_or_null("Places")
	if places == null:
		return
	var ctx := KeepOut.context(zone, terrain)
	for nm in PLACES:
		var pl := places.get_node_or_null(nm) as Node3D
		if pl == null:
			continue
		var variant := absi(hash(String(pl.name))) % 4
		var t0 := Time.get_ticks_msec()
		var par: Dictionary = PARAMS[variant]
		var xf := pl.global_transform
		var b := Bld.new(par, xf, terrain, hash("r2_" + nm))
		var cloth_node: Node3D = null
		match nm:
			"VillageW":
				_alehouse(b, variant)
			"VillageE":
				_smithy(b, variant)
			"VillageS":
				_harvest(b, variant)
			"Farm1":
				_farm1(b, variant)
				_cold_chimney(pl)
			"Farm2":
				_farm2(b, variant)
			"HamletCottage":
				_hamlet(b, variant)
		# Foundation moss: back on 2026-12-03 in a cheap form (own faceted domes, no Kit.MB.blob, so no
		# non-finite normals; about 60-120 six-sided domes per cottage).
		_weather(b, nm, variant)  # round 3 (T7): ivy, north-slope roof moss, sagging patched roofs
		_foundation_moss(b, variant, MOSS_AMOUNT.get(nm, 0.6), nm)
		var root := Node3D.new()
		root.name = "R2_" + nm
		root.transform = xf
		add_child(root)
		var mi := MeshInstance3D.new()
		mi.name = "Fittings"
		mi.mesh = b.mb.build()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 140.0
		root.add_child(mi)
		if b.cloth_count > 0:
			var cm := Arch.cloth_mesh(b.st)
			var cmi := MeshInstance3D.new()
			cmi.name = "Cloth"
			cmi.mesh = cm
			cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cmi.visibility_range_end = 90.0
			root.add_child(cmi)
			cloth_pieces += b.cloth_count
		cottage_count += 1
		if not _finite(mi.mesh):
			push_warning("OverhaulCottages: %s has non-finite vertices" % nm)
		print("OverhaulCottages: %s variant %d built in %d ms" % [nm, variant, Time.get_ticks_msec() - t0])
		piece_boxes += b.notes.size()
		# keep-out check of every freestanding addition
		if OS.is_debug_build():
			for n in b.notes:
				_check_note(zone, ctx, pl, xf, n)


func _check_note(zone: Node3D, ctx: Dictionary, pl: Node3D, xf: Transform3D, n: Array) -> void:
	var r: Rect2 = n[1]
	var wr := _world_rect(xf, r)
	var ground := terrain.height_at(wr.get_center().x, wr.get_center().y)
	var box := AABB(Vector3(wr.position.x, ground, wr.position.y), Vector3(wr.size.x, maxf(float(n[2]) * xf.basis.get_scale().x + xf.origin.y - ground, 0.05), wr.size.y))
	var pos := Vector3(wr.get_center().x, ground, wr.get_center().y)
	var own := Vector2(pl.position.x, pl.position.z)
	for v in KeepOut.check(zone, terrain, pos, box, false, ""):
		if String(v).begins_with("K9"):
			continue  # an addition built onto a house always overlaps that house's box; other houses are checked below
		violations.append("%s %s: %s" % [pl.name, n[0], v])
		push_warning("OVERHAUL keep-out: %s %s: %s" % [pl.name, n[0], v])
	for bld in ctx.buildings:
		if (bld[0] as Vector2).distance_to(own) < 3.0:
			continue
		var hits := 0
		for s in KeepOut._samples(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)):
			if KeepOut._in_building(bld, s, 0.3):
				hits += 1
		if hits > 0:
			violations.append("%s %s: overlaps another building" % [pl.name, n[0]])


## A cottage-frame x/z rect to the world axis-aligned rect around it.
func _world_rect(xf: Transform3D, r: Rect2) -> Rect2:
	var pts := [Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y)]
	var out := Rect2()
	var first := true
	for q in pts:
		var w := xf * Vector3(q.x, 0, q.y)
		if first:
			out = Rect2(w.x, w.z, 0, 0)
			first = false
		else:
			out = out.expand(Vector2(w.x, w.z))
	return out


func _cold_chimney(pl: Node3D) -> void:
	for s in pl.find_children("Smoke", "", true, false):
		if s is GPUParticles3D:
			(s as GPUParticles3D).emitting = false
		if s is Node3D:
			(s as Node3D).visible = false


# ---- round 3: weathering (ivy, roof moss, sag and patches) -----------------------------------------------

const SEEDS := [11, 23, 37, 41]
const WALL_N := {"front": Vector3(0, 0, 1), "back": Vector3(0, 0, -1), "right": Vector3(1, 0, 0), "left": Vector3(-1, 0, 0)}


## Roof numbers of a variant, replaying the kit's seeded draws (hx, hz, pitch): ridge height, slope length, pitch.
func _roof(p: Dictionary, variant: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(SEEDS[variant]) * 7919 + 13
	var hx := rng.randf_range(2.85, 3.2)
	var hz := rng.randf_range(2.2, 2.45)
	var pitch := deg_to_rad(rng.randf_range(48.0, 54.0))
	if absf(hx - float(p.hx)) > 0.01 or absf(hz - float(p.hz)) > 0.01:
		push_warning("OverhaulCottages: roof replay does not match PARAMS for variant %d" % variant)
	return {"p": pitch, "yr": float(p.plate) + hz * tan(pitch), "S": (hz + 0.6) / cos(pitch)}


## The wall (name) whose outward normal points most toward `dir` (world x/z), skipping `skip`.
func _wall_toward(xf: Transform3D, dir: Vector3, skip := "") -> String:
	var best := ""
	var bd := -2.0
	for w in WALL_N:
		if w == skip:
			continue
		var n: Vector3 = xf.basis * (WALL_N[w] as Vector3)
		var d := Vector3(n.x, 0, n.z).normalized().dot(dir.normalized())
		if d > bd:
			bd = d
			best = w
	return best


## The gable (left/right wall) facing most toward `dir`.
func _gable_toward(xf: Transform3D, dir: Vector3) -> String:
	var dl := Vector3(xf.basis * (WALL_N["left"] as Vector3)).dot(dir)
	var dr := Vector3(xf.basis * (WALL_N["right"] as Vector3)).dot(dir)
	return "left" if dl > dr else "right"


func _weather(b: Bld, nm: String, variant: int) -> void:
	var r := _roof(b.p, variant)
	# which roof slope faces north (world -z)
	var pitch: float = r.p
	var north := 1.0
	var zn1: float = (b.xf.basis * Vector3(0, cos(pitch), sin(pitch))).z
	var zn2: float = (b.xf.basis * Vector3(0, cos(pitch), -sin(pitch))).z
	if zn2 < zn1:
		north = -1.0
	var moss_n := {"VillageW": 20, "VillageE": 12, "VillageS": 22, "Farm1": 28, "Farm2": 24, "HamletCottage": 36}
	_roof_moss(b, r, north, int(moss_n.get(nm, 10)), true)
	if nm == "HamletCottage" or nm == "Farm1" or nm == "Farm2":
		_roof_moss(b, r, -north, 5 if nm != "Farm2" else 3, false)
	match nm:
		"VillageW":
			_ivy(b, _gable_toward(b.xf, Vector3(-1, 0, 0)), variant, 1.0, [])
		"Farm2":
			var w := _gable_toward(b.xf, Vector3(-1, 0, 0))
			# the round 2 tool shed on the right wall covers u 0.35..2.25 below 2.4
			_ivy(b, w, variant, 0.95, [Rect2(0.35, 0.0, 1.9, 2.4)] if w == "right" else [])
		"HamletCottage":
			var w1 := _wall_toward(b.xf, Vector3(-1, 0, -1))
			_ivy(b, w1, variant, 1.25, [])
			_ivy(b, _wall_toward(b.xf, Vector3(-1, 0, -1), w1), variant, 0.4, [])
		"VillageS":
			_ivy(b, "back", variant, 0.4, [])
	if nm == "Farm1":
		_roof_patch(b, r, north, -1.2, 0.9, 1.0, 1.9, true)
		_roof_patch(b, r, -north, 0.4, 0.8, 0.9, 1.7, false)
		_roof_tufts(b, r, -north, 7)
		_eave_prop(b, r, variant)
	elif nm == "HamletCottage":
		_roof_patch(b, r, north, 0.6, 1.0, 1.2, 2.2, false)
		_roof_patch(b, r, -north, -1.6, 0.9, 1.1, 1.9, true)
		_roof_tufts(b, r, north, 8)
		_roof_tufts(b, r, -north, 5)


func _roof_frame(r: Dictionary, sgn: float) -> Transform3D:
	var pitch: float = r.p
	var n := Vector3(0, cos(pitch), sgn * sin(pitch))
	var down := Vector3(0, -sin(pitch), sgn * cos(pitch))
	return Transform3D(Basis(n.cross(down), n, down), Vector3(0, float(r.yr), 0))


## Moss clumps on a roof slope, thicker toward the eave and in the middle of the run.
func _roof_moss(b: Bld, r: Dictionary, sgn: float, count: int, heavy: bool) -> void:
	var f := _roof_frame(r, sgn)
	var kx := f.basis.x.x
	b.mb.push(f)
	var S: float = r.S
	for k in count:
		var s := lerpf(0.7, S - 0.55, pow(b.mb.rng.randf(), 0.75))
		var x := b.mb.rng.randf_range(-b.hx + 0.5, b.hx - 0.5)
		var big := heavy and b.mb.rng.randf() < 0.45
		var rx := b.mb.rng.randf_range(0.22, 0.42) * (1.5 if big else 1.0)
		var rs := b.mb.rng.randf_range(0.15, 0.3) * (1.4 if big else 1.0)
		Arch.dome(b.mb, Arch.roof_moss(), Vector3(x * kx, 0.45, s), Vector3(rx, b.mb.rng.randf_range(0.05, 0.09), rs), b.mb.rng.randf() * PI, 7)
		if big:
			for j in 2:
				Arch.dome(b.mb, Arch.roof_moss(), Vector3((x + b.mb.rng.randf_range(-0.5, 0.5)) * kx, 0.45, s + b.mb.rng.randf_range(-0.3, 0.3)), Vector3(rx * 0.5, 0.06, rs * 0.6), b.mb.rng.randf() * PI, 6)
	b.mb.pop()


## A rectangle of fresher thatch laid over the old (ragged ends, lath ties); `hole` also leaves a torn gap showing rafters.
func _roof_patch(b: Bld, r: Dictionary, sgn: float, x_c: float, w: float, s0: float, s1: float, hole: bool) -> void:
	var f := _roof_frame(r, sgn)
	var kx := f.basis.x.x
	var mat: Material = Arch.fresh_thatch()
	b.mb.push(f)
	var n := maxi(3, int(w / 0.2))
	for i in n:
		var lx := (x_c + (i + 0.5) / n * w - w * 0.5) * kx
		var a := s0 + b.mb.rng.randf_range(-0.12, 0.15)
		var c := s1 + b.mb.rng.randf_range(-0.2, 0.12)
		b.mb.box(mat, Vector3(lx, 0.5, (a + c) * 0.5), Vector3(w / n - 0.012, 0.07, c - a), Basis(Vector3.UP, b.mb.rng.randf_range(-0.03, 0.03)), 0.006)
	for sl in [s0 + 0.15, s1 - 0.15]:
		b.mb.box(b.wood, Vector3(x_c * kx, 0.56, sl), Vector3(w + 0.08, 0.04, 0.06), Basis(), 0.004)
	if hole:
		var hs := (s0 + s1) * 0.5 + 1.25
		var hx := (x_c + w * 0.2) * kx
		b.mb.box(b.soot, Vector3(hx, 0.46, hs), Vector3(0.75, 0.05, 0.55), Basis(Vector3.UP, 0.2), 0.01)
		for k in 3:
			b.mb.box(b.wood, Vector3(hx + (k - 1) * 0.22, 0.53, hs), Vector3(0.07, 0.07, 0.8), Basis(Vector3.UP, 0.04 * (k - 1)), 0.004)
		var old: Material = Arch.building_mat("thatch_old")
		for k in 9:
			var a := TAU * k / 9.0 + b.mb.rng.randf_range(-0.2, 0.2)
			var rr := b.mb.rng.randf_range(0.42, 0.58)
			var p0 := Vector3(hx + cos(a) * 0.3, 0.6, hs + sin(a) * 0.24)
			var p1 := Vector3(hx + cos(a) * rr, 0.74, hs + sin(a) * rr * 0.8)
			Arch.bar(b.mb, old, p0, p1, 0.1, 0.06, Vector3.UP, 0.01)
	b.mb.pop()


## Straggling thatch hanging off the eave of a slope (a sagging, unkempt edge).
func _roof_tufts(b: Bld, r: Dictionary, sgn: float, count: int) -> void:
	var f := _roof_frame(r, sgn)
	var kx := f.basis.x.x
	var old: Material = Arch.building_mat("thatch_old")
	b.mb.push(f)
	var S: float = r.S
	for k in count:
		var x := b.mb.rng.randf_range(-b.hx + 0.4, b.hx - 0.4)
		var a := Vector3(x * kx, 0.3, S - 0.25)
		var c := Vector3((x + b.mb.rng.randf_range(-0.1, 0.1)) * kx, -0.3, S + b.mb.rng.randf_range(0.0, 0.22))
		Arch.bar(b.mb, old, a, c, b.mb.rng.randf_range(0.08, 0.15), 0.06, Vector3.UP, 0.01)
	b.mb.pop()


## A prop pole under the sagging eave, leaning in from the grass.
func _eave_prop(b: Bld, r: Dictionary, variant: int) -> void:
	var fw: Array = (WINDOWS[variant] as Array)[0]
	var wu := (float(fw[1]) + float(fw[2])) * 0.5
	var x := -signf(wu) * (b.hx - 0.45)
	var pitch: float = r.p
	var eave_z: float = float(r.S) * cos(pitch)
	var eave_y: float = float(r.yr) - float(r.S) * sin(pitch) + 0.02
	var gz := eave_z + 0.55
	var g := b.gnd_local(Vector3(x, 0, gz))
	Arch.pole(b.mb, b.wood, Vector3(x, g - 0.05, gz), Vector3(x, eave_y, eave_z - 0.12), 0.06, 0.05, 6)


## Ivy up a wall: stems from the ground and a mass of dark leaf clumps thinning with height, clear of windows, the door,
## the chimney and `extra` (Rect2 in wall frame u/y). Wall names are the cottage's own (front/back/left/right).
func _ivy(b: Bld, wall: String, variant: int, amount: float, extra: Array) -> void:
	var p: Dictionary = b.p
	var r := _roof(p, variant)
	var pitch: float = r.p
	var gable := wall == "left" or wall == "right"
	var half: float = b.hz if gable else b.hx
	var excl: Array = []
	for w in (WINDOWS[variant] as Array):
		if w[0] == wall:
			excl.append(Rect2(float(w[1]) - 0.28, float(w[3]) - 0.25, float(w[2]) - float(w[1]) + 0.56, float(w[4]) - float(w[3]) + 0.5))
	if wall == "front":
		excl.append(Rect2(float(p.door) - 0.8, -1.0, 1.6, 3.5))
	excl.append_array(extra)
	var ch: Vector2 = p.chim
	var cl := b.wall_t(wall).affine_inverse() * Vector3(ch.x, 0, ch.y)
	if cl.z > -0.3 and cl.z < 1.7:
		excl.append(Rect2(cl.x - 0.78, -1.0, 1.56, 9.0))
	b.enter(wall)
	var roots := 2 + int(amount * 1.6)
	var ru: Array = []
	var rh: Array = []
	for k in roots:
		ru.append(lerpf(-half + 0.5, half - 0.5, (k + b.mb.rng.randf_range(0.2, 0.8)) / roots))
		rh.append(b.mb.rng.randf_range(2.0, 3.0) * minf(amount, 1.3) + 0.5)
	# stems
	for k in roots:
		var u0: float = ru[k]
		if _blocked(excl, u0, 0.6):
			continue
		var g := b.gnd(u0, 0.22)
		var prev := Vector3(u0, g - 0.05, 0.215)
		for j in 3:
			var nxt := Vector3(u0 + b.mb.rng.randf_range(-0.12, 0.12), g + (float(rh[k]) * 0.6) * (j + 1) / 3.0, 0.215)
			if _blocked(excl, nxt.x, nxt.y):
				break
			Arch.pole(b.mb, b.wood, prev, nxt, 0.035, 0.028, 5)
			prev = nxt
	b.mb.push(Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3.ZERO))
	var leaf: Material = Arch.ivy()
	var count := int(170.0 * amount)
	var placed := 0
	for k in count * 2:
		if placed >= count:
			break
		var ri := b.mb.rng.randi() % roots
		var h: float = rh[ri]
		var yy := pow(b.mb.rng.randf(), 1.25) * h
		var spread := 0.22 + 0.16 * yy
		var u: float = float(ru[ri]) + (b.mb.rng.randf() + b.mb.rng.randf() - 1.0) * spread * 1.5
		if absf(u) > half - 0.12:
			continue
		var g := b.gnd(u, 0.22)
		var y := g + 0.1 + yy
		if gable:
			var top := float(p.plate) + (b.hz - absf(u)) * tan(pitch) - 0.3
			if y > top:
				continue
		elif y > float(p.plate) - 0.15:
			continue
		if _blocked(excl, u, y):
			continue
		var rr := b.mb.rng.randf_range(0.13, 0.27)
		Arch.dome(b.mb, leaf, Vector3(u, 0.215 + b.mb.rng.randf() * 0.04, -y), Vector3(rr * 1.15, b.mb.rng.randf_range(0.05, 0.09), rr * 0.9), b.mb.rng.randf() * PI, 6)
		placed += 1
	b.mb.pop()
	b.leave()


func _blocked(excl: Array, u: float, y: float) -> bool:
	for e in excl:
		if (e as Rect2).has_point(Vector2(u, y)):
			return true
	return false


# ---- foundations -----------------------------------------------------------------------------------

func _foundation_moss(b: Bld, variant: int, amount: float, nm: String) -> void:
	var p: Dictionary = b.p
	var a := clampf(amount, 0.0, 2.0)
	var door: float = p.door
	b.enter("front")
	b.moss_foot(-b.hx - 0.1, b.hx + 0.1, a, Vector2(door - 0.95, door + 0.95))
	b.leave()
	for w in ["back", "left", "right"]:
		b.enter(w)
		var half: float = b.hz if w != "back" else b.hx
		b.moss_foot(-half - 0.1, half + 0.1, a * (0.9 if w != "back" else 1.0))
		b.leave()


# ---- VillageW, the alehouse: still serves ----------------------------------------------------------

func _alehouse(b: Bld, variant: int) -> void:
	var p: Dictionary = b.p
	var door: float = p.door
	b.enter("front")
	# short plank pentice over the door (1.2 m deep from the thatch edge; the lamp L4 stands 3.4 m out)
	b.pentice(door, 2.3, 0.45, 1.7, 2.45, 2.12, true, 0.3)
	# the ale-stake: a plain pole up from the pentice's front beam, a bush of greenery at its tip (no sign, no words)
	var base := Vector3(door, 2.14, 1.66)
	var tip := Vector3(door, 3.2, 2.75)
	Arch.pole(b.mb, b.wood, base - Vector3(0, 0.1, 0.05), tip, 0.04, 0.03, 5)
	Arch.bar(b.mb, b.wood, Vector3(door, 2.56, 1.8), Vector3(door, 2.32, 1.66), 0.06, 0.07, Vector3.RIGHT)
	b.bush(tip + Vector3(0, -0.15, 0.1), 0.3)
	# a plain strip of cloth tied under the bush
	var f := b.frame
	b.cloth_piece(f * (tip + Vector3(-0.05, -0.38, 0.05)), f * (tip + Vector3(0.1, -0.4, 0.07)), 0.5, Color(0.62, 0.55, 0.42), 0.4, 0.0, f.basis * Vector3(0, 0, 1))
	b.note("pentice", "front", door - 1.15, door + 1.15, 0.45, 1.7, 2.5)
	b.note("ale-stake", "front", door - 0.4, door + 0.4, 1.7, 2.9, 3.6)
	b.leave()
	# a lean-to roof over the existing woodstack in the yard (round 1, world (-32.3, 96.5), 1.6 x 0.5 m, turned 100 degrees)
	_stack_roof(b, Vector3(-32.3, 0, 96.5), 100.0, Vector2(1.6, 0.5), 0.95)


## A lean-to over a stack standing in the open: two posts behind, two in front, a board roof that slopes to the front.
func _stack_roof(b: Bld, world_c: Vector3, yaw_deg: float, size: Vector2, stack_h: float) -> void:
	var inv := b.xf.affine_inverse()
	var yaw := deg_to_rad(yaw_deg)
	# the stack's own frame in the world (as OverhaulDressing places it): rotated by Basis(UP, yaw)
	var sb := Basis(Vector3.UP, yaw)
	var cl: Vector3 = inv * world_c
	var t_local := Transform3D(inv.basis * sb, Vector3(cl.x, 0, cl.z))
	# the stack stands in the world at its real size: t_local carries the cottage scale's inverse, so heights inside
	# this frame are world metres (ground heights come from gnd_world, not gnd_local)
	var g := b.gnd_world(Vector3(cl.x, 0, cl.z))
	b.mb.push(t_local)
	var hl := size.x * 0.5 + 0.35
	var d0 := -0.55   # back edge (toward -z of the stack's own frame)
	var d1 := 0.72    # front edge
	var y_back := g + stack_h + 0.58
	var y_front := g + stack_h + 0.22
	var yb := y_back
	for sx in [-hl, hl]:
		for sz in [d0 + 0.05, d1 - 0.05]:
			var gg := b.gnd_world(t_local * Vector3(sx, 0, sz))
			var top := yb if sz < 0 else y_front
			Arch.pole(b.mb, b.wood, Vector3(sx, gg - 0.06, sz), Vector3(sx, top - 0.08, sz), 0.06, 0.055, 6)
	Arch.bar(b.mb, b.wood, Vector3(-hl - 0.05, y_back - 0.08, d0), Vector3(hl + 0.05, y_back - 0.08, d0), 0.1, 0.11, Vector3.UP, 0.006)
	Arch.bar(b.mb, b.wood, Vector3(-hl - 0.05, y_front - 0.08, d1), Vector3(hl + 0.05, y_front - 0.08, d1), 0.1, 0.11, Vector3.UP, 0.006)
	for k in 4:
		var x := lerpf(-hl + 0.1, hl - 0.1, k / 3.0)
		Arch.bar(b.mb, b.wood, Vector3(x, y_back - 0.1, d0), Vector3(x, y_front - 0.1, d1 + 0.05), 0.07, 0.08, Vector3.RIGHT, 0.005)
	Arch.board_roof(b.mb, b.boards, Vector3(-hl - 0.1, y_back, d0 - 0.06), Vector3(hl + 0.1, y_back, d0 - 0.06), Vector3(-hl - 0.1, y_front - 0.02, d1 + 0.14), Vector3(hl + 0.1, y_front - 0.02, d1 + 0.14), 0.22, 0.05)
	for k in 3:
		Arch.lump(b.mb, b.moss, Vector3(b.mb.rng.randf_range(-hl, hl), lerpf(y_back, y_front, 0.5) + 0.05, b.mb.rng.randf_range(d0 + 0.2, d1 - 0.1)), Vector3(0.22, 0.06, 0.18), b.mb.rng.randi(), b.mb.rng.randf() * PI)
	b.mb.pop()
	var ctr := Vector2(cl.x, cl.z)
	b.note_rect("woodstack roof", Rect2(ctr.x - 1.3, ctr.y - 1.3, 2.6, 2.6), y_back - g + g, false)


# ---- VillageE, the smithy: working, sooty ---------------------------------------------------------

func _smithy(b: Bld, variant: int) -> void:
	# an open work shelter on the back (east-facing) wall over the anvil and coal: non-solid posts, a plank roof, a soot-black louvre on top
	b.enter("back")
	var u0 := -3.45
	var u1 := 1.7
	var v0 := 0.45
	var v1 := 3.1
	var y_in := 2.55
	var y_out := 2.12
	b.beam_u(u0, u1, y_in - 0.06, v0, 0.12, 0.14)
	for k in 7:
		var u := lerpf(u0 + 0.08, u1 - 0.08, k / 6.0)
		Arch.bar(b.mb, b.wood, Vector3(u, y_in - 0.1, v0), Vector3(u, y_out - 0.1, v1 + 0.1), 0.09, 0.1, Vector3.RIGHT, 0.006)
	b.beam_u(u0 - 0.1, u1 + 0.1, y_out - 0.1, v1 + 0.1, 0.14, 0.15)
	b.beam_u(u0 - 0.1, u1 + 0.1, y_out - 0.5, v1 - 0.06, 0.1, 0.1)
	Arch.board_roof(b.mb, b.boards, Vector3(u0 - 0.1, y_in, v0), Vector3(u1 + 0.1, y_in, v0), Vector3(u0 - 0.1, y_out - 0.02, v1 + 0.18), Vector3(u1 + 0.1, y_out - 0.02, v1 + 0.18), 0.23, 0.055)
	Arch.bar(b.mb, b.boards, Vector3(u0 - 0.1, y_out + 0.03, v1 + 0.1), Vector3(u1 + 0.1, y_out + 0.03, v1 + 0.1), 0.18, 0.05, Vector3.RIGHT, 0.004)
	var post_us := [u0 + 0.06, (u0 + u1) * 0.5, u1 - 0.06]
	for u in post_us:
		b.post(u, v1 - 0.05, y_out - 0.1, 0.085)
	for u in [u0 + 0.06]:  # the rear corner post, past the gable, stands on the ground too
		b.post(u, v0 + 0.1, y_in - 0.1, 0.085)
	for u in [u0 + 0.06, u1 - 0.06]:
		var s := 1.0 if u < 0 else -1.0
		Arch.bar(b.mb, b.wood, Vector3(u, y_out - 0.7, v1 - 0.05), Vector3(u + s * 0.55, y_out - 0.1, v1 - 0.05), 0.08, 0.09, Vector3.RIGHT, 0.005)
	# the louvre: a tapering plank stack for the coal's smoke, black with soot, taller than anything else here
	var lx := u0 + 0.6
	var lv := 1.75
	var yb := y_in - 0.25
	var ytop := 3.75
	for k in 4:
		var ang := PI * 0.5 * k + PI * 0.25
		var d := Vector3(cos(ang), 0, sin(ang))
		var a := Vector3(lx, yb, lv) + d * 0.42
		var tpt := Vector3(lx, ytop, lv) + d * 0.28
		Arch.bar(b.mb, b.soot, a, tpt, 0.8, 0.05, Vector3.UP.cross(d), 0.004)
	b.mb.box(b.soot, Vector3(lx, ytop + 0.08, lv), Vector3(0.95, 0.08, 0.95), Basis(Vector3.UP, 0.1), 0.01)
	b.mb.box(b.boards, Vector3(lx, ytop + 0.24, lv), Vector3(0.6, 0.18, 0.6), Basis(Vector3.UP, 0.1), 0.01)
	b.mb.box(b.soot, Vector3(lx, ytop + 0.4, lv), Vector3(0.8, 0.06, 0.8), Basis(Vector3.UP, -0.1), 0.01)
	# a canvas flap tied to the outer beam at the east end (plain cloth, no marks)
	b.cloth_wall(u1 - 0.9, u1 + 0.05, y_out - 0.45, v1 - 0.02, 1.15, Color(0.52, 0.46, 0.36), 0.7, 0.05)
	# moss only a little on the shelter's roof (a working house keeps its roof clean)
	for k in 3:
		Arch.lump(b.mb, b.moss, Vector3(b.mb.rng.randf_range(u0 + 1.0, u1 - 0.2), 2.3, b.mb.rng.randf_range(1.6, 2.8)), Vector3(0.2, 0.05, 0.16), b.mb.rng.randi(), b.mb.rng.randf() * PI)
	b.note("work shelter", "back", u0 - 0.1, u1 + 0.1, v0, v1 + 0.2, 3.9)
	b.leave()


# ---- VillageS, the harvest cottage: lived in, thin household -----------------------------------------

func _harvest(b: Bld, variant: int) -> void:
	var p: Dictionary = b.p
	var door: float = p.door
	b.enter("front")
	# a small hood over the door: a board roof on two struts from the wall, no posts
	var uL := door - 0.95
	var uR := door + 0.95
	Arch.board_roof(b.mb, b.boards, Vector3(uL, 2.5, 0.4), Vector3(uR, 2.5, 0.4), Vector3(uL, 2.18, 1.28), Vector3(uR, 2.18, 1.28), 0.2, 0.05)
	b.beam_u(uL - 0.05, uR + 0.05, 2.14, 1.2, 0.1, 0.1)
	for u in [uL + 0.1, uR - 0.1]:
		Arch.bar(b.mb, b.wood, Vector3(u, 2.14, 1.2), Vector3(u, 2.45, 0.35), 0.08, 0.09, Vector3.RIGHT, 0.005)
		Arch.bar(b.mb, b.wood, Vector3(u, 1.62, 0.16), Vector3(u, 2.1, 1.16), 0.07, 0.08, Vector3.RIGHT, 0.005)
	b.note("door hood", "front", uL, uR, 0.3, 1.3, 2.5)
	b.leave()
	# an open-fronted tool shed on the +x gable, a cart wheel leaning on it
	b.enter("right")
	var u0 := 0.95
	var u1 := 2.2
	b.lean_to(u0, u1, 0.38, 1.95, 2.3, 1.55, false, true, 0.8)
	# tools standing in it
	for k in 3:
		var u := lerpf(u0 + 0.2, u1 - 0.2, k / 2.0)
		var g := b.gnd(u, 0.55)
		Arch.pole(b.mb, b.wood, Vector3(u, g, 0.55), Vector3(u + 0.04, g + 1.45, 0.5), 0.022, 0.02, 4)
		if k != 1:
			b.mb.box(b.wood, Vector3(u + 0.04, g + 1.42, 0.5), Vector3(0.3, 0.025, 0.04), Basis(), 0.0)
	# the wheel: rim of short boards, hub, spokes (a plain cart wheel, leaning)
	var wc := Vector3(u1 + 0.5, 0.0, 1.9)
	wc.y = b.gnd(wc.x, wc.z) + 0.46
	b.mb.push(Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, -0.17), wc))
	for k in 10:
		var a0 := TAU * k / 10.0
		var a1 := TAU * (k + 1) / 10.0
		var pa := Vector3(cos(a0), sin(a0), 0) * 0.46
		var pb := Vector3(cos(a1), sin(a1), 0) * 0.46
		Arch.bar(b.mb, b.wood, pa, pb, 0.07, 0.06, Vector3.BACK, 0.004)
		if k % 2 == 0:
			Arch.bar(b.mb, b.wood, Vector3.ZERO, pa, 0.035, 0.04, Vector3.BACK, 0.003)
	b.mb.cyl(b.wood, Vector3(0, 0, -0.05), Vector3(0, 0, 0.05), 0.07, 0.07, 6)
	b.mb.pop()
	b.note("tool shed", "right", u0 - 0.1, u1 + 0.1, 0.38, 2.1, 2.4)
	b.note("cart wheel", "right", u1 + 0.1, u1 + 0.9, 1.4, 2.3, 1.0)
	b.leave()


# ---- Farm1: fled --------------------------------------------------------------------------------------

func _farm1(b: Bld, variant: int) -> void:
	var p: Dictionary = b.p
	var door: float = p.door
	b.enter("front")
	# the awning over the door, one post gone: the left corner sags to the ground
	var uL := door - 1.15
	var uR := door + 1.15
	var yl_out := 1.15
	b.beam_u(uL - 0.05, uR + 0.05, 2.39, 0.43, 0.1, 0.12)
	Arch.board_roof(b.mb, b.boards, Vector3(uL, 2.45, 0.45), Vector3(uR, 2.45, 0.45), Vector3(uL - 0.04, yl_out, 1.72), Vector3(uR, 2.1, 1.7), 0.22, 0.05)
	# rafters follow the tilt
	for k in 4:
		var t := k / 3.0
		var a := Vector3(lerpf(uL, uR, t), 2.35, 0.45)
		var bb := Vector3(lerpf(uL, uR, t), lerpf(yl_out, 2.1, t) - 0.08, 1.7)
		Arch.bar(b.mb, b.wood, a, bb, 0.07, 0.09, Vector3.RIGHT, 0.005)
	Arch.bar(b.mb, b.wood, Vector3(uL, yl_out - 0.1, 1.74), Vector3(uR, 2.0, 1.74), 0.11, 0.12, Vector3.UP, 0.006)
	b.post(uR - 0.05, 1.65, 2.02)
	# the fallen post leans from the grass up to the sagging corner, split at the top
	var g0 := b.gnd(uL + 0.1, 2.4)
	Arch.pole(b.mb, b.wood, Vector3(uL + 0.25, g0 + 0.03, 2.55), Vector3(uL + 0.04, yl_out - 0.14, 1.78), 0.07, 0.06, 6)
	# moss and a rag of old sacking tied to the sagging corner
	for k in 3:
		Arch.lump(b.mb, b.moss, Vector3(b.mb.rng.randf_range(uL + 0.3, uR - 0.3), 1.75, b.mb.rng.randf_range(0.8, 1.5)), Vector3(0.2, 0.05, 0.16), b.mb.rng.randi(), b.mb.rng.randf() * PI)
	var f := b.frame
	b.cloth_piece(f * Vector3(uL + 0.05, yl_out - 0.05, 1.78), f * Vector3(uL + 0.55, yl_out - 0.02, 1.8), 0.7, Color(0.46, 0.4, 0.3), 0.9, 0.0, f.basis * Vector3(0, 0, 1))
	b.note("sagging awning", "front", uL - 0.1, uR + 0.1, 0.4, 2.6, 2.5)
	# the front window: one shutter fell in the grass
	var fw: Array = (WINDOWS[variant] as Array)[0]
	var fu := (float(fw[1]) + float(fw[2])) * 0.5
	var gg := b.gnd(fu + 0.5, 1.1)
	b.mb.push(Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, -0.13), Vector3(fu + 0.55, gg + 0.04, 1.15)))
	for i in 3:
		b.mb.box(b.boards, Vector3((i - 1) * 0.152, 0, 0), Vector3(0.14, 0.04, 0.78), Basis(), 0.004)
	b.mb.box(b.wood, Vector3(0, 0.035, -0.2), Vector3(0.5, 0.03, 0.08), Basis(), 0.003)
	b.mb.box(b.wood, Vector3(0, 0.035, 0.22), Vector3(0.5, 0.03, 0.08), Basis(), 0.003)
	b.mb.pop()
	b.leave()
	# the side window (the +x wall): a shutter hangs askew from its top hinge, sacking caught on it
	b.enter("right")
	var rw: Array = (WINDOWS[variant] as Array)[1]
	var hu := float(rw[2]) + 0.02   # hinge at the window's far jamb
	var hy := float(rw[4]) + 0.03
	b.mb.push(Transform3D(Basis(Vector3.BACK, deg_to_rad(-52)) * Basis(Vector3.UP, deg_to_rad(-14)), Vector3(hu, hy, 0.3)))
	for i in 3:
		b.mb.box(b.boards, Vector3(-0.07 - 0.145 * i, -0.36, 0), Vector3(0.135, 0.76, 0.04), Basis(), 0.004)
	b.mb.box(b.wood, Vector3(-0.22, -0.12, 0.04), Vector3(0.5, 0.07, 0.03), Basis(), 0.003)
	b.mb.box(b.wood, Vector3(-0.22, -0.6, 0.04), Vector3(0.5, 0.07, 0.03), Basis(), 0.003)
	b.mb.pop()
	var f2 := b.frame
	b.cloth_piece(f2 * Vector3(hu - 0.05, hy - 0.04, 0.36), f2 * Vector3(hu - 0.62, hy - 0.2, 0.38), 0.95, Color(0.5, 0.43, 0.32), 0.85, 0.02, f2.basis * Vector3(0, 0, 1))
	# a lean-to log store, almost empty: a few logs left, one rolled out
	var u0 := -2.15
	var u1 := -0.8
	b.lean_to(u0, u1, 0.38, 1.7, 2.3, 1.7, false, true, 1.2)
	for k in 5:
		var u := lerpf(u0 + 0.25, u1 - 0.25, k / 4.0) + b.mb.rng.randf_range(-0.05, 0.05)
		var g := b.gnd(u, 0.7)
		b.mb.cyl(b.wood, Vector3(u, g + 0.1, 0.4), Vector3(u, g + 0.1, 0.4 + b.mb.rng.randf_range(0.5, 0.85)), 0.09, 0.09, 7, 0.05)
	var g2 := b.gnd(-1.5, 1.0)
	b.mb.cyl(b.wood, Vector3(-1.9, g2 + 0.09, 1.0), Vector3(-1.1, g2 + 0.09, 1.55), 0.09, 0.09, 7, 0.05)
	var g3 := b.gnd(-1.5, 1.0)
	b.mb.cyl(b.wood, Vector3(-1.5, g3 + 0.2, 0.55), Vector3(-1.1, g3 + 0.2, 0.9), 0.1, 0.1, 7, 0.05)
	b.note("log store", "right", u0 - 0.1, u1 + 0.1, 0.38, 1.9, 2.4)
	b.leave()


# ---- Farm2: holding on, wary ------------------------------------------------------------------------

func _farm2(b: Bld, variant: int) -> void:
	var p: Dictionary = b.p
	var door: float = p.door
	b.enter("front")
	b.pentice(door, 1.95, 0.45, 1.5, 2.4, 2.1, true, 0.5)
	b.note("pentice", "front", door - 1.05, door + 1.05, 0.45, 1.6, 2.5)
	b.leave()
	# the windows toward field C (the back wall here): shut, the first barred with a plank, a sack hung across the second
	b.enter("back")
	var ws: Array = []
	for w in (WINDOWS[variant] as Array):
		if w[0] == "back":
			ws.append(w)
	if ws.size() >= 2:
		var w0: Array = ws[0]
		var w1: Array = ws[1]
		for w in [w0, w1]:
			b.shutters_closed(float(w[1]), float(w[2]), float(w[3]), float(w[4]))
		b.plank_bar(float(w0[1]), float(w0[2]), (float(w0[3]) + float(w0[4])) * 0.5, 0.31, 0.12)
		b.plank_bar(float(w0[1]), float(w0[2]), (float(w0[3]) + float(w0[4])) * 0.5 - 0.22, 0.32, -0.12)
		b.cloth_wall(float(w1[1]) - 0.02, float(w1[2]) + 0.02, float(w1[4]) + 0.06, 0.34, 0.95, Color(0.5, 0.42, 0.3), 0.3, 0.03)
	b.leave()
	# a low shed on the +x gable (beside the chimney) for the barrow and tools
	b.enter("right")
	var u0 := 0.5
	var u1 := 2.1
	b.lean_to(u0, u1, 0.3, 2.0, 2.1, 1.5, false, true, 0.5)
	# a barrow: a tray, a wheel, two handles
	var bu := (u0 + u1) * 0.5
	var g := b.gnd(bu, 1.0)
	b.mb.push(Transform3D(Basis(Vector3.UP, 0.12), Vector3(bu, g, 1.0)))
	b.mb.box(b.boards, Vector3(0, 0.38, 0.0), Vector3(0.62, 0.05, 0.78), Basis(Vector3.RIGHT, 0.05), 0.005)
	for s in [-1.0, 1.0]:
		b.mb.box(b.boards, Vector3(s * 0.31, 0.5, 0.0), Vector3(0.04, 0.2, 0.78), Basis(Vector3.RIGHT, 0.05), 0.004)
		Arch.bar(b.mb, b.wood, Vector3(s * 0.26, 0.4, 0.3), Vector3(s * 0.22, 0.4, -0.78), 0.05, 0.05, Vector3.UP, 0.004)
		Arch.bar(b.mb, b.wood, Vector3(s * 0.26, 0.36, 0.28), Vector3(s * 0.26, 0.0, 0.05), 0.04, 0.05, Vector3.UP, 0.003)
	b.mb.cyl(b.wood, Vector3(-0.28, 0.17, 0.3), Vector3(0.28, 0.17, 0.3), 0.17, 0.17, 8, 0.03)
	b.mb.pop()
	# tools leaning on the back boards
	for k in 3:
		var u := lerpf(u0 + 0.25, u1 - 0.25, k / 2.0)
		var gg := b.gnd(u, 0.45)
		Arch.pole(b.mb, b.wood, Vector3(u, gg, 0.5), Vector3(u + 0.05, gg + 1.4, 0.38), 0.022, 0.02, 4)
		b.mb.box(b.wood, Vector3(u + 0.05, gg + 1.37, 0.38), Vector3(0.28, 0.03, 0.04), Basis(), 0.0)
	b.note("tool shed", "right", u0 - 0.1, u1 + 0.1, 0.3, 2.2, 2.2)
	b.leave()


# ---- HamletCottage: the one house left standing, cold ---------------------------------------------------

func _hamlet(b: Bld, variant: int) -> void:
	# one front window boarded up, the boards that came off lie at the foot of the wall
	b.enter("front")
	var fw: Array = (WINDOWS[variant] as Array)[0]
	var u0 := float(fw[1])
	var u1 := float(fw[2])
	var y0 := float(fw[3])
	var y1 := float(fw[4])
	for k in 4:
		var y := lerpf(y0 + 0.08, y1 - 0.06, k / 3.0)
		var tilt := b.mb.rng.randf_range(-0.07, 0.07)
		Arch.bar(b.mb, b.boards, Vector3(u0 - 0.14, y - tilt, 0.3), Vector3(u1 + 0.14 + b.mb.rng.randf_range(-0.05, 0.1), y + tilt, 0.3), 0.15, 0.035, Vector3.UP, 0.004)
	Arch.bar(b.mb, b.wood, Vector3(u0 + 0.05, y0 - 0.05, 0.33), Vector3(u1 - 0.1, y1 + 0.02, 0.33), 0.13, 0.03, Vector3.UP, 0.004)
	# a scorched rag tied to the boards
	var f := b.frame
	b.cloth_piece(f * Vector3(u1 - 0.1, y1 + 0.02, 0.36), f * Vector3(u1 + 0.3, y1 + 0.04, 0.37), 0.7, Color(0.16, 0.14, 0.12), 0.9, 0.0, f.basis * Vector3(0, 0, 1))
	# Keep the broken ends outside the stone plinth. Seat both ends in the
	# dirt instead of giving every board the same uphill tilt.
	for k in 3:
		var u := lerpf(u0 - 0.2, u1 + 0.5, (k + 0.3) / 3.0)
		var v := 0.69 + b.mb.rng.randf_range(0.0, 0.045)
		var ang := b.mb.rng.randf_range(-0.7, 0.7)
		var rot := Basis(Vector3.UP, ang)
		var half := rot.z * b.mb.rng.randf_range(0.4, 0.46)
		var a := Vector3(u, 0, v) - half
		var end := Vector3(u, 0, v) + half
		a.y = b.gnd(a.x, a.z) + 0.014
		end.y = b.gnd(end.x, end.z) + 0.014
		Arch.bar(b.mb, b.boards, a, end, 0.15, 0.035, rot.x, 0.004)
		var extent := half.abs() + rot.x.abs() * 0.075 + Vector3.ONE * 0.008
		b.note("fallen boards", "front", u - extent.x, u + extent.x, v - extent.z, v + extent.z, maxf(a.y, end.y) + 0.025)
	# Brace the remaining board against the window's right oak jamb.
	var foot := Vector3(u1 + 0.55, b.gnd(u1 + 0.55, 0.7) + 0.0015, 0.7)
	var jamb := Vector3(u1 + 0.11, foot.y + 1.15, 0.135)
	Arch.bar(b.mb, b.boards, foot, jamb, 0.15, 0.035, (jamb - foot).cross(Vector3.UP), 0.004)
	b.note("leaning board", "front", u1, u1 + 0.7, 0.05, 0.8, jamb.y + 0.05)
	b.leave()
	# soot on the gable that faced the burning (the -x wall, toward the burned houses): scorch sheets
	b.enter("left")
	for k in 4:
		var uc := lerpf(-b.hz + 0.5, b.hz - 0.5, (k + 0.5) / 4.0) + b.mb.rng.randf_range(-0.15, 0.15)
		var yc := b.mb.rng.randf_range(1.2, 2.2)
		_scorch(b, Vector3(uc, yc, 0.15), b.mb.rng.randf_range(0.5, 0.95), b.mb.rng.randf_range(0.45, 0.8))
	b.leave()
	# ...and the front's left corner
	b.enter("front")
	for k in 2:
		_scorch(b, Vector3(-b.hx + 0.5 + k * 0.7, b.mb.rng.randf_range(1.5, 2.2), 0.15), b.mb.rng.randf_range(0.5, 0.8), b.mb.rng.randf_range(0.4, 0.7))
	b.leave()


## A ragged sheet of soot against a wall (a fan of triangles with a jagged rim), in the current wall frame.
func _scorch(b: Bld, c: Vector3, w: float, h: float) -> void:
	var n := 9
	var rim: Array[Vector3] = []
	for k in n:
		var a := TAU * k / n
		var r := b.mb.rng.randf_range(0.55, 1.0)
		rim.append(c + Vector3(cos(a) * w * 0.5 * r, sin(a) * h * 0.5 * r, b.mb.rng.randf_range(-0.004, 0.004)))
	for k in n:
		b.mb.tri(b.soot, c, rim[k], rim[(k + 1) % n], Vector3(0, 0, 1), Vector2(c.x, c.y), Vector2(rim[k].x, rim[k].y), Vector2(rim[(k + 1) % n].x, rim[(k + 1) % n].y))


func _finite(m: Mesh) -> bool:
	for si in m.get_surface_count():
		var arr := m.surface_get_arrays(si)
		for v in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if not (is_finite(v.x) and is_finite(v.y) and is_finite(v.z)):
				return false
	return true
