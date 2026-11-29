extends RefCounted
## Bones and remains, BN01-BN09 (see assets/props/MANIFEST.md). Real-world size, meters, +Y up.
## Origins: centre of the base on y = 0. Bones are meant to be walked over: no collision.
## Hand-painted look from the outpost kit (limestone texture tinted to old bone, dark sockets).

const HK := preload("res://assets/hideout/Materials/kit.gd")
const K := preload("res://assets/outpost/materials/outpost_kit.gd")
const CM := preload("res://assets/props/camp/camp.gd")


# ---------------------------------------------------------------- materials

static func bone() -> StandardMaterial3D:
	return K.painted("bone", "limestone", 0.4, {"rough": 0.9, "spec": 0.15, "tint": Color(1.05, 0.93, 0.72)})


## Older, browner bone (half buried, long dead).
static func bone_old() -> StandardMaterial3D:
	return K.painted("bone_old", "limestone", 0.4, {"rough": 0.95, "spec": 0.1, "tint": Color(0.82, 0.68, 0.48)})


static func hollow() -> StandardMaterial3D:
	return K.goods("socket", Color(0.05, 0.04, 0.03), 1.0)


static func rag() -> StandardMaterial3D:
	return K.cloth("rag", Color(0.3, 0.25, 0.19))


# ---------------------------------------------------------------- parts

## A long bone from a to c with a knob at each end.
static func long_bone(b: HK.MB, m: Material, a: Vector3, c: Vector3, r := 0.016) -> void:
	b.cyl(m, a, c, r, r * 0.8, 5, 0.12, true)
	K.knob(b, m, a, r * 1.7, 6)
	K.knob(b, m, c, r * 1.5, 6)


## A human skull at pos, facing +Z (up is +Y), scaled by s. Rotate it with `rot`.
static func skull(b: HK.MB, pos: Vector3, rot := Basis(), s := 1.0, seed_ := 1, m: Material = null) -> void:
	if m == null:
		m = bone()
	b.push(Transform3D(rot.scaled(Vector3(s, s, s)), pos))
	b.blob(m, Vector3(0, 0.085, -0.01), Vector3(0.078, 0.07, 0.092), seed_, 0.08, 1.5, 6, 10)
	b.blob(m, Vector3(0, 0.05, 0.07), Vector3(0.055, 0.05, 0.045), seed_ + 3, 0.1, 1.5, 5, 8)
	b.blob(m, Vector3(0, 0.014, 0.05), Vector3(0.05, 0.02, 0.058), seed_ + 5, 0.08, 1.5, 4, 8)
	for sx in [-1.0, 1.0]:
		b.blob(hollow(), Vector3(sx * 0.03, 0.075, 0.092), Vector3(0.022, 0.024, 0.014), seed_, 0.05, 1.5, 4, 7)
		b.blob(m, Vector3(sx * 0.058, 0.04, 0.015), Vector3(0.014, 0.034, 0.02), seed_ + 1, 0.1, 1.5, 3, 6)
	b.blob(hollow(), Vector3(0, 0.05, 0.1), Vector3(0.011, 0.016, 0.012), seed_, 0.05, 1.5, 3, 6)
	for i in 6:
		var x := (float(i) - 2.5) * 0.015
		b.box(m, Vector3(x, 0.032, 0.093 - absf(x) * 0.5), Vector3(0.011, 0.014, 0.01))
	b.pop()


## One rib: a half ellipse in the YZ plane rising from the spine point p, to side (-1 or +1).
## ry, rz: height and reach of the curve; arc: how far round it goes (fraction of a half turn).
static func rib(b: HK.MB, m: Material, p: Vector3, side: float, ry: float, rz: float, arc := 0.85, r := 0.011) -> void:
	var prev := p
	var n := 6
	for i in range(1, n + 1):
		var ph := PI * arc * float(i) / n
		var q := p + Vector3(0.0, ry * (1.0 - cos(ph)), side * rz * sin(ph))
		var rr := r * (1.0 - 0.4 * float(i) / n)
		b.cyl(m, prev, q, rr, rr * 0.92, 4, 0.0, i == n)
		prev = q


## A torso lying on its back along +X from x0: n vertebrae, n - 1 rib pairs, a pelvis at the end.
static func torso_lying(b: HK.MB, m: Material, x0: float, n: int, rng: RandomNumberGenerator, pelvis := true) -> float:
	var step := 0.052
	var x := x0
	for i in n:
		b.blob(m, Vector3(x, 0.03, 0), Vector3(0.026, 0.022, 0.024), 40 + i, 0.15, 1.5, 3, 6)
		if i > 0 and i < n - 1:
			var f := sin(PI * float(i) / (n - 1))
			var jig := rng.randf_range(-0.02, 0.02)
			for side in [-1.0, 1.0]:
				rib(b, m, Vector3(x, 0.035, side * 0.015), side, 0.055 + 0.07 * f, 0.07 + 0.09 * f, 0.8 + jig * 4.0)
		x += step
	if pelvis:
		b.blob(m, Vector3(x + 0.03, 0.04, 0.0), Vector3(0.05, 0.03, 0.045), 77, 0.1, 1.5, 4, 8)
		for side in [-1.0, 1.0]:
			b.blob(m, Vector3(x + 0.07, 0.05, side * 0.085), Vector3(0.06, 0.035, 0.05), 78, 0.12, 1.5, 4, 8, Basis(Vector3.UP, side * 0.5))
	return x


# ---------------------------------------------------------------- assets

## BN01: a whole skeleton lying on its back, head to -X, arms and legs loose. 1.8 m.
static func skeleton_lying() -> Node3D:
	var b := HK.MB.new(2001)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2001
	var m := bone()
	skull(b, Vector3(-0.9, 0.0, 0.01), Basis(Vector3.RIGHT, -PI * 0.5 + 0.1) * Basis(Vector3.UP, 0.3), 1.0, 11)
	b.cyl(m, Vector3(-0.82, 0.03, 0), Vector3(-0.78, 0.03, 0), 0.02, 0.02, 5)
	var hip := torso_lying(b, m, -0.74, 9, rng)
	# Arms: one bent up on the chest, one flung out.
	var sh := -0.66
	long_bone(b, m, Vector3(sh, 0.03, 0.15), Vector3(sh + 0.1, 0.025, 0.27), 0.017)
	long_bone(b, m, Vector3(sh + 0.1, 0.025, 0.27), Vector3(sh + 0.3, 0.02, 0.33), 0.013)
	long_bone(b, m, Vector3(sh, 0.03, -0.15), Vector3(sh + 0.22, 0.025, -0.3), 0.017)
	long_bone(b, m, Vector3(sh + 0.22, 0.025, -0.3), Vector3(sh + 0.1, 0.02, -0.58), 0.013)
	for side in [-1.0, 1.0]:
		var hand := Vector3(sh + 0.3, 0.02, 0.33) if side > 0.0 else Vector3(sh + 0.1, 0.02, -0.58)
		b.blob(m, hand, Vector3(0.03, 0.012, 0.025), 90, 0.15, 1.5, 3, 6)
		for f in 4:
			b.cyl(m, hand + Vector3(0.0, 0.0, 0.0), hand + Vector3(0.05 + 0.005 * f, 0.0, (f - 1.5) * 0.015) * Vector3(1, 1, side), 0.004, 0.003, 4)
	# Legs: one straight, one with the knee bent out.
	long_bone(b, m, Vector3(hip + 0.06, 0.04, 0.08), Vector3(hip + 0.52, 0.025, 0.1), 0.02)
	long_bone(b, m, Vector3(hip + 0.52, 0.025, 0.1), Vector3(hip + 0.92, 0.02, 0.07), 0.016)
	long_bone(b, m, Vector3(hip + 0.06, 0.04, -0.08), Vector3(hip + 0.4, 0.03, -0.3), 0.02)
	long_bone(b, m, Vector3(hip + 0.4, 0.03, -0.3), Vector3(hip + 0.72, 0.02, -0.12), 0.016)
	b.blob(m, Vector3(hip + 0.98, 0.015, 0.07), Vector3(0.05, 0.015, 0.025), 91, 0.15, 1.5, 3, 6)
	b.blob(m, Vector3(hip + 0.78, 0.015, -0.1), Vector3(0.05, 0.015, 0.025), 92, 0.15, 1.5, 3, 6, Basis(Vector3.UP, 0.5))
	# A rotted rag across the hips and a dark stain under the chest.
	b.blob(K.goods("stain", Color(0.12, 0.08, 0.06), 1.0), Vector3(-0.3, 0.0, 0.0), Vector3(0.5, 0.01, 0.3), 5, 0.3, 1.2, 3, 9, Basis(), false, 0.0)
	return K.asset("BN01_skeleton_lying", b, [])


## BN02: three skulls: human, a smaller one (child or woman), and a cracked one on its side.
static func skulls() -> Node3D:
	var b := HK.MB.new(2002)
	skull(b, Vector3(0.0, 0.0, 0.0), Basis(Vector3.UP, 0.4), 1.0, 21)
	skull(b, Vector3(0.28, 0.0, 0.1), Basis(Vector3.UP, -0.7), 0.82, 22, bone_old())
	# On its side, jaw missing.
	b.push(Transform3D(Basis(Vector3.UP, 2.2) * Basis(Vector3.BACK, PI * 0.5), Vector3(-0.22, 0.08, 0.16)))
	b.blob(bone_old(), Vector3(0, 0.085, -0.01), Vector3(0.078, 0.07, 0.092), 23, 0.08, 1.5, 6, 10)
	b.blob(bone_old(), Vector3(0, 0.05, 0.07), Vector3(0.055, 0.05, 0.045), 24, 0.1, 1.5, 5, 8)
	b.blob(hollow(), Vector3(0.03, 0.075, 0.092), Vector3(0.022, 0.024, 0.014), 25, 0.05, 1.5, 4, 7)
	b.blob(hollow(), Vector3(-0.03, 0.075, 0.092), Vector3(0.022, 0.024, 0.014), 25, 0.05, 1.5, 4, 7)
	b.pop()
	return K.asset("BN02_skulls", b, [])


## BN03: long bones scattered over about 1.4 m: femurs, a forearm, ribs, a jaw, vertebrae.
static func scattered_bones() -> Node3D:
	var b := HK.MB.new(2003)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2003
	var mats := [bone(), bone_old()]
	for i in 7:
		var c := Vector3(rng.randf_range(-0.6, 0.6), 0.02, rng.randf_range(-0.4, 0.4))
		var a := rng.randf() * TAU
		var l := rng.randf_range(0.18, 0.46)
		var d := Vector3(cos(a), rng.randf_range(0.0, 0.05), sin(a)) * l * 0.5
		long_bone(b, mats[i % 2], c - d, c + d, rng.randf_range(0.012, 0.02))
	for i in 4:
		var p := Vector3(rng.randf_range(-0.5, 0.5), 0.015, rng.randf_range(-0.35, 0.35))
		b.push(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -rng.randf_range(0.5, 1.1)), p))
		rib(b, mats[i % 2], Vector3.ZERO, 1.0, 0.07, 0.09, 0.7)
		b.pop()
	for i in 9:
		b.blob(mats[i % 2], Vector3(rng.randf_range(-0.6, 0.6), 0.012, rng.randf_range(-0.4, 0.4)), Vector3(0.02, 0.014, 0.018), 30 + i, 0.2, 1.5, 3, 6)
	# A lower jaw: a shallow U.
	var j := Vector3(0.3, 0.015, -0.2)
	for i in 6:
		var a0 := -0.9 + 0.36 * i
		var a1 := a0 + 0.36
		b.cyl(bone_old(), j + Vector3(sin(a0), 0, -cos(a0)) * 0.05, j + Vector3(sin(a1), 0, -cos(a1)) * 0.05, 0.008, 0.008, 4)
	return K.asset("BN03_scattered_bones", b, [])


## BN04: an open rib cage on its back with the spine and a few broken ribs. 0.7 m.
static func rib_cage() -> Node3D:
	var b := HK.MB.new(2004)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2004
	torso_lying(b, bone(), -0.3, 9, rng, true)
	return K.asset("BN04_rib_cage", b, [])


## BN05: a heap of bones, three skulls among them. About 1.1 m across, 0.35 m high.
static func bone_pile() -> Node3D:
	var b := HK.MB.new(2005)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2005
	b.blob(K.earth_floor(), Vector3(0, 0, 0), Vector3(0.62, 0.05, 0.62), 5, 0.2, 1.2, 3, 10, Basis(), false, 0.0)
	var mats := [bone(), bone_old()]
	for i in 22:
		var d := sqrt(rng.randf()) * 0.5
		var a := rng.randf() * TAU
		var y := 0.05 + 0.26 * (1.0 - d / 0.55) * rng.randf_range(0.5, 1.0)
		var c := Vector3(cos(a) * d, y, sin(a) * d)
		var h := rng.randf() * TAU
		var tilt := rng.randf_range(-0.3, 0.4)
		var l := rng.randf_range(0.14, 0.34)
		var dir := Vector3(cos(h) * cos(tilt), sin(tilt), sin(h) * cos(tilt)) * l * 0.5
		long_bone(b, mats[i % 2], c - dir, c + dir, rng.randf_range(0.012, 0.02))
	for i in 4:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.05, 0.35)
		b.push(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -rng.randf_range(0.3, 1.0)), Vector3(cos(a) * d, 0.1 + 0.15 * (1.0 - d / 0.5), sin(a) * d)))
		rib(b, mats[i % 2], Vector3.ZERO, 1.0, 0.07, 0.09, 0.7)
		b.pop()
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var d := 0.12 + 0.12 * i
		skull(b, Vector3(cos(a) * d, 0.12 + 0.12 * (1.0 - d / 0.5), sin(a) * d), Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.2)), 1.0 - 0.06 * i, 50 + i, mats[i % 2])
	return K.asset("BN05_bone_pile", b, [])


## BN06: a stag skull with its antlers, lying on its side. About 0.8 m across.
static func stag_skull() -> Node3D:
	var b := HK.MB.new(2006)
	var m := bone()
	var mo := bone_old()
	b.push(Transform3D((Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 1.25)).scaled(Vector3(1.15, 1.15, 1.15)), Vector3(0.0, 0.3, 0.0)))
	b.blob(m, Vector3(0, 0.06, 0.0), Vector3(0.058, 0.052, 0.08), 61, 0.08, 1.5, 6, 10)
	b.cyl(m, Vector3(0, 0.055, 0.06), Vector3(0, 0.04, 0.27), 0.04, 0.02, 7, 0.05)
	b.blob(m, Vector3(0, 0.035, 0.27), Vector3(0.025, 0.02, 0.025), 62, 0.1, 1.5, 3, 6)
	for sx in [-1.0, 1.0]:
		b.blob(hollow(), Vector3(sx * 0.045, 0.07, 0.05), Vector3(0.016, 0.02, 0.012), 63, 0.05, 1.5, 3, 6)
		var base := Vector3(sx * 0.035, 0.1, -0.03)
		var p1 := Vector3(sx * 0.12, 0.28, -0.07)
		var p2 := Vector3(sx * 0.2, 0.5, -0.03)
		var p3 := Vector3(sx * 0.15, 0.72, 0.07)
		b.cyl(mo, base, p1, 0.03, 0.022, 5, 0.1)
		b.cyl(mo, p1, p2, 0.022, 0.016, 5, 0.1)
		b.cyl(mo, p2, p3, 0.016, 0.008, 5, 0.1)
		b.cyl(mo, p1, Vector3(sx * 0.27, 0.34, 0.1), 0.012, 0.005, 5)
		b.cyl(mo, p2, Vector3(sx * 0.32, 0.62, 0.08), 0.01, 0.004, 5)
		b.cyl(mo, p2, Vector3(sx * 0.28, 0.58, -0.14), 0.01, 0.004, 5)
		b.cyl(mo, p3, Vector3(sx * 0.1, 0.84, 0.16), 0.006, 0.003, 4)
	b.pop()
	return K.asset("BN06_stag_skull", b, [])


## BN07: a body under a rotted rag: the shape of a person, a boot and a bony hand showing. 2 m.
static func body_under_cloth() -> Node3D:
	var b := HK.MB.new(2007)
	var nu := 24
	var nv := 11
	var pts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var lumps := [  # x, z, rx, rz, height
		[-0.78, 0.0, 0.13, 0.11, 0.13],
		[-0.62, 0.0, 0.1, 0.13, 0.08],
		[-0.28, 0.0, 0.3, 0.2, 0.2],
		[0.12, 0.0, 0.2, 0.19, 0.16],
		[0.5, 0.1, 0.32, 0.08, 0.12],
		[0.5, -0.1, 0.32, 0.08, 0.11],
		[0.85, 0.1, 0.12, 0.07, 0.08],
		[-0.3, 0.27, 0.22, 0.06, 0.08],
	]
	for j in nv:
		for i in nu:
			var u := lerpf(-1.0, 1.0, float(i) / (nu - 1))
			var v := lerpf(-1.0, 1.0, float(j) / (nv - 1))
			# Square grid folded onto an oval, with a ragged rim.
			var rag_ := 1.0 + 0.07 * sin(u * 7.0 + v * 5.0) * absf(v) * absf(u)
			var x := u * sqrt(1.0 - v * v * 0.5) * 1.08 * rag_
			var z := v * sqrt(1.0 - u * u * 0.5) * 0.46 * rag_
			var h := 0.0
			for l in lumps:
				var dx: float = (x - l[0]) / l[2]
				var dz: float = (z - l[1]) / l[3]
				h = maxf(h, l[4] * exp(-(dx * dx + dz * dz) * 1.2))
			var edge := clampf((1.0 - maxf(absf(u), absf(v))) * 5.0, 0.0, 1.0)
			h = h * 1.25 + 0.012 * sin(x * 9.0 + z * 7.0)
			h = lerpf(0.004, h + 0.004, edge)
			pts.append(Vector3(x, h, z))
			uvs.append(Vector2(x, z))
	K.sheet2(b, rag(), pts, uvs, nu, nv, Vector3.UP)
	b.blob(K.goods("stain", Color(0.12, 0.08, 0.06), 1.0), Vector3(-0.2, 0.0, 0.05), Vector3(0.55, 0.01, 0.35), 7, 0.3, 1.2, 3, 9, Basis(), false, 0.0)
	# A boot sticks out at the foot end, a hand at the side.
	b.box(CM.dark_leather(), Vector3(1.08, 0.05, 0.1), Vector3(0.2, 0.1, 0.09), Basis(Vector3.UP, 0.12))
	b.box(CM.dark_leather(), Vector3(1.0, 0.1, 0.1), Vector3(0.09, 0.14, 0.085), Basis(Vector3.UP, 0.12))
	b.blob(bone_old(), Vector3(-0.25, 0.015, 0.5), Vector3(0.04, 0.014, 0.035), 71, 0.15, 1.5, 3, 6)
	for f in 4:
		b.cyl(bone_old(), Vector3(-0.25, 0.012, 0.5), Vector3(-0.2 + 0.01 * f, 0.01, 0.56 + 0.012 * f), 0.005, 0.003, 4)
	return K.asset("BN07_body_under_cloth", b, [])


## BN08: a skeleton slumped against a wall (the wall is at z = 0, the bones sit in front of it,
## facing +Z). Sitting, head dropped, arms in the lap. 0.9 m high.
static func skeleton_slumped() -> Node3D:
	var b := HK.MB.new(2008)
	var m := bone_old()
	var mm := bone()
	# Pelvis and spine, leaning back and sideways.
	b.blob(m, Vector3(0, 0.05, 0.17), Vector3(0.1, 0.045, 0.07), 81, 0.1, 1.5, 4, 8)
	var spine_top := Vector3(0.05, 0.56, 0.1)
	var prev := Vector3(0, 0.08, 0.17)
	for i in 1 + 8:
		var t := float(i) / 8.0
		var q := Vector3(0, 0.08, 0.17).lerp(spine_top, t)
		b.blob(m, q, Vector3(0.025, 0.02, 0.022), 82 + i, 0.15, 1.5, 3, 6)
		if i > 1 and i < 8:
			var f := sin(PI * t)
			for side in [-1.0, 1.0]:
				# Ribs wrap round the front of the spine at this height.
				var pv := q + Vector3(side * 0.01, 0.0, 0.02)
				for k in 1 + 5:
					var ph := PI * 0.8 * float(k) / 5.0
					var qq := q + Vector3(side * (0.03 + 0.11 * f) * sin(ph), 0.0, 0.02 + (0.05 + 0.1 * f) * (1.0 - cos(ph)))
					b.cyl(mm, pv, qq, 0.009, 0.008, 4, 0.0, k == 5)
					pv = qq
		prev = q
	b.cyl(m, prev, prev + Vector3(0.01, 0.07, 0.01), 0.02, 0.02, 5)
	skull(b, Vector3(0.06, 0.62, 0.1), Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.UP, 0.35), 1.0, 85)
	for side in [-1.0, 1.0]:
		# Legs forward: femur to the knee, tibia down to the foot.
		var hip := Vector3(side * 0.08, 0.07, 0.19)
		var knee := Vector3(side * 0.1, 0.27, 0.62)
		var ankle := Vector3(side * 0.13, 0.04, 0.8)
		long_bone(b, m, hip, knee, 0.02)
		long_bone(b, m, knee, ankle, 0.016)
		b.blob(m, ankle + Vector3(0, 0.0, 0.05), Vector3(0.03, 0.015, 0.06), 86, 0.15, 1.5, 3, 6, Basis(Vector3.UP, side * 0.2))
		# Arms: down from the shoulder, forearms resting in the lap.
		var sh := Vector3(side * 0.17, 0.52, 0.1)
		var el := Vector3(side * 0.2, 0.3, 0.1)
		var wr := Vector3(side * 0.1, 0.12, 0.38)
		long_bone(b, mm, sh, el, 0.014)
		long_bone(b, mm, el, wr, 0.012)
		b.blob(mm, wr + Vector3(0, -0.01, 0.03), Vector3(0.028, 0.012, 0.03), 87, 0.15, 1.5, 3, 6)
	# A scrap of dark cloth across the lap and a rusted dagger on the floor.
	b.box(rag(), Vector3(0, 0.2, 0.42), Vector3(0.26, 0.012, 0.3), Basis(Vector3.RIGHT, 0.4) * Basis(Vector3.UP, 0.2))
	b.box(K.iron(), Vector3(0.25, 0.008, 0.45), Vector3(0.035, 0.012, 0.3), Basis(Vector3.UP, 0.4))
	return K.asset("BN08_skeleton_slumped", b, [])
