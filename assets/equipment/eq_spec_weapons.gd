extends RefCounted
## Tier 2 weapons: three for each of the Martial's four paths (owner, 2026-12-28).
## The owner picked the first set's shapes ("i like these more. just make them more 12th century and also make
## them higher detail"): strong outlines, dark iron with bright ground edges, warm leather, one accent per path.
## Built the way that century built them; the inlaid marks spell nothing.
##   Knight     "Unsworn"     wheel pommels, swept crosses, marks in the fuller, a torn red banner; arms cut off the shield
##   Barbarian  "Reaver's"    dark iron with silver plaits, ground edges, shaggy hide; a mason's block in a harness
##   Archer     "Hartshorn"   yew, sinew and stag's horn
##   Assassin   "Sootsteel"   blackened iron, black cord, bright edges
## Same conventions as eq_weapons.gd: grip at the origin, blade / haft up (+Y), blade width along X,
## thickness along Z; an axe's cutting edge toward +X; a bow's string on the +X side.
## Built by tools/build_equipment.gd; pictures by tools/item_icons (tier2.py) from these same models.

const Mesh_ := preload("res://assets/equipment/eq_mesh.gd")
const Kit := preload("res://assets/equipment/eq_kit.gd")
const W := preload("res://assets/equipment/eq_weapons.gd")

const LEVEL := 12
const MAIN := 10
const OFF := 11
const TWO := 12


## Extra fields next to those in eq_catalog.gd: `made_for` (the subclass id it is meant for) and
## `wd` (numbers set on the new WeaponData / ShieldData).
static func entries() -> Array:
	var out: Array = []
	# --- Knight
	out.append(_entry("unsworn_longsword", "Unsworn Longsword", "Swords", "subclass_knight", MAIN, Vector2i(1, 3), 4.2, 210,
			"weapon_steel_sword", 37.0, {"poise_damage": 15.0, "block_reduction": 0.7, "scaling_strength": 0.6, "scaling_agility": 0.5, "impact": 1.05},
			"The strip of banner on the hilt has no arms left on it. That was the point."))
	var sh := _entry("unsworn_shield", "Unsworn Shield", "Shields", "subclass_knight", OFF, Vector2i(2, 3), 6.8, 210, "shield_steel", 0.0,
			{"stamina_per_damage": 0.37}, "Someone scraped the arms off with a knife, and took their time.")
	sh.kind = "shield"
	out.append(sh)
	out.append(_entry("unsworn_greatsword", "Unsworn Greatsword", "TwoHandedSwords", "subclass_knight", TWO, Vector2i(1, 4), 7.0, 260,
			"weapon_steel_2h_sword", 40.0, {"poise_damage": 23.0, "block_reduction": 0.7, "scaling_strength": 0.7, "scaling_agility": 0.4},
			"Made to be carried behind a lord. It has not been behind anyone in years."))
	# --- Barbarian (the Warrior path)
	out.append(_entry("reaver_greataxe", "Reaver's Greataxe", "Axes", "subclass_warrior", TWO, Vector2i(1, 4), 9.0, 270,
			"weapon_executioners_axe", 43.0, {"poise_damage": 26.0, "status_amount": 16.0},
			"It was not made to be put down gently."))
	out.append(_entry("reaver_axe", "Reaver's Axe", "Axes", "subclass_warrior", MAIN, Vector2i(1, 3), 4.6, 200,
			"weapon_woodcutters_axe", 32.0, {"poise_damage": 17.0, "status_amount": 16.0, "scaling_strength": 0.8},
			"The beard is for pulling shields down. The rest is for what is behind them."))
	out.append(_entry("reaver_maul", "Reaver's Maul", "Mauls", "subclass_warrior", TWO, Vector2i(1, 4), 11.0, 270,
			"weapon_executioners_axe", 41.0, {"poise_damage": 36.0, "status": 0, "status_amount": 0.0, "armor_pierce": 0.35,
			"scaling_strength": 1.0, "scaling_agility": 0.0, "tempo": 0.92, "impact": 1.35, "tracking": 0.6},
			"A river stone in an iron harness. Plate only keeps the pieces together."))
	# --- Archer (the Ranger path)
	out.append(_entry("hartshorn_longbow", "Hartshorn Longbow", "Bows", "subclass_ranger", TWO, Vector2i(2, 4), 2.8, 220,
			"weapon_steel_bow", 23.0, {"poise_damage": 11.0, "crit_chance": 0.08, "scaling_strength": 0.2, "tempo": 0.94},
			"Yew for the pull, horn for the tips, and patience for the rest."))
	out.append(_entry("hartshorn_shortbow", "Hartshorn Shortbow", "Bows", "subclass_ranger", TWO, Vector2i(2, 3), 1.8, 200,
			"weapon_steel_bow", 18.0, {"poise_damage": 7.0, "crit_chance": 0.1, "scaling_strength": 0.0, "scaling_agility": 0.9, "tempo": 1.18},
			"Two arrows gone before the first one is noticed."))
	out.append(_entry("hartshorn_spear", "Hartshorn Spear", "Spears", "subclass_ranger", MAIN, Vector2i(1, 4), 3.4, 190,
			"weapon_boar_spear", 29.0, {"poise_damage": 13.0},
			"The horns stop whatever is on the end of it from coming any closer."))
	# --- Assassin (the Rogue path)
	out.append(_entry("sootsteel_dagger", "Sootsteel Dagger", "Daggers", "subclass_rogue", MAIN, Vector2i(1, 2), 1.1, 170,
			"weapon_steel_dagger", 20.0, {"crit_chance": 0.15, "poise_damage": 7.0},
			"Blackened over a candle, so nothing glints but the part that matters."))
	out.append(_entry("sootsteel_hooked_knife", "Sootsteel Hooked Knife", "Daggers", "subclass_rogue", MAIN, Vector2i(1, 2), 1.0, 170,
			"weapon_steel_dagger", 17.0, {"crit_chance": 0.1, "poise_damage": 5.0, "status": 2, "status_amount": 14.0},
			"The groove is stained green. It does not wash out."))
	out.append(_entry("sootsteel_shortsword", "Sootsteel Shortsword", "Swords", "subclass_rogue", MAIN, Vector2i(1, 3), 2.4, 190,
			"weapon_steel_sword", 31.0, {"crit_chance": 0.1, "sneak_multiplier": 2.5, "poise_damage": 10.0, "scaling_strength": 0.2, "scaling_agility": 0.8,
			"tempo": 1.08, "impact": 0.88, "tracking": 1.1, "drive": 1.08},
			"Long enough for a fight. Short enough to avoid one."))
	return out


static func _entry(id: String, name: String, cat: String, made_for: String, slot: int, grid: Vector2i, weight: float, value: int,
		template: String, dmg: float, wd: Dictionary, flavor: String) -> Dictionary:
	return {"id": "item_" + id, "name": name, "cat": cat, "folder": "Weapons", "kind": "weapon", "slot": slot, "tier": "tier_2",
			"build": id, "grid": grid, "weight": weight, "value": value, "level": LEVEL, "template": template, "base_dmg": dmg,
			"made_for": made_for, "wd": wd, "flavor": flavor}


## null when `id` isn't one of these.
static func build(id: String) -> Node3D:
	match id:
		"unsworn_longsword": return unsworn_longsword()
		"unsworn_shield": return unsworn_shield()
		"unsworn_greatsword": return unsworn_greatsword()
		"reaver_greataxe": return reaver_greataxe()
		"reaver_axe": return reaver_axe()
		"reaver_maul": return reaver_maul()
		"hartshorn_longbow": return hartshorn_longbow()
		"hartshorn_shortbow": return hartshorn_shortbow()
		"hartshorn_spear": return hartshorn_spear()
		"sootsteel_dagger": return sootsteel_dagger()
		"sootsteel_hooked_knife": return sootsteel_hooked_knife()
		"sootsteel_shortsword": return sootsteel_shortsword()
	return null


# --- Shared pieces ------------------------------------------------------------------------------

## Smooth points through `keys` (Catmull-Rom).
static func _curve(keys: Array, per := 4) -> Array:
	var out: Array = []
	for i in keys.size() - 1:
		var p0: Vector3 = keys[maxi(i - 1, 0)]
		var p3: Vector3 = keys[mini(i + 2, keys.size() - 1)]
		for k in per:
			out.append((keys[i] as Vector3).cubic_interpolate(keys[i + 1], p0, p3, float(k) / per))
	out.append(keys.back())
	return out


static func _bez(p: Array, t: float) -> Vector2:
	return (p[0] as Vector2).lerp(p[1], t).lerp((p[1] as Vector2).lerp(p[2], t), t)


static func _root(id: String, m, tip: Vector3, leads_with_edge := false) -> Node3D:
	var root := W._root("Weapon_" + id, m.finish(), tip)
	if leads_with_edge:
		root.set_meta(&"axe", true)   # CharacterModel turns the +X side into the swing
	return root


## One straight stroke of inlaid metal, let through the blade so it shows on both faces at height `z`.
static func _stroke(m, mat, a: Vector2, b: Vector2, w: float, z: float) -> void:
	var d := b - a
	m.box(mat, Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0), Vector3(w, d.length() + w * 0.6, z * 2.0), Basis(Vector3.BACK, d.angle() - PI * 0.5))


static func _inlay(m, mat, pts: Array, w: float, z: float) -> void:
	for i in pts.size() - 1:
		_stroke(m, mat, pts[i], pts[i + 1], w, z)


static func _circle(c: Vector2, r: float, n := 10) -> Array:
	var out: Array = []
	for i in range(n + 1):
		out.append(c + Vector2.from_angle(TAU * i / n) * r)
	return out


## Marks in the manner of the smiths' inlays of the time, running up the blade. They spell nothing.
const MARKS := {
	"+": [[Vector2(0, -1), Vector2(0, 1)], [Vector2(-1, 0), Vector2(1, 0)], [Vector2(-0.45, 1), Vector2(0.45, 1)], [Vector2(-0.45, -1), Vector2(0.45, -1)], [Vector2(1, -0.45), Vector2(1, 0.45)], [Vector2(-1, -0.45), Vector2(-1, 0.45)]],
	"N": [[Vector2(-1, -0.8), Vector2(1, -0.8), Vector2(-1, 0.8), Vector2(1, 0.8)]],
	"X": [[Vector2(-1, -0.8), Vector2(1, 0.8)], [Vector2(-1, 0.8), Vector2(1, -0.8)]],
	"I": [[Vector2(-1, 0), Vector2(1, 0)], [Vector2(-1, -0.4), Vector2(-1, 0.4)], [Vector2(1, -0.4), Vector2(1, 0.4)]],
	"V": [[Vector2(1, -0.8), Vector2(-1, 0), Vector2(1, 0.8)]],
	"S": [[Vector2(-0.7, -0.8), Vector2(-1, 0), Vector2(-0.5, 0.7), Vector2(0, 0), Vector2(0.5, -0.7), Vector2(1, 0), Vector2(0.7, 0.8)]],
}


static func _marks(m, mat, text: String, y: float, step: float, size: float, w: float, z: float) -> void:
	for i in text.length():
		var at := Vector2(0, y + i * step)
		if text[i] == "O":
			_inlay(m, mat, _circle(at, size * 0.85), w, z)
		elif MARKS.has(text[i]):
			for line: Array in MARKS[text[i]]:
				var pts: Array = []
				for p: Vector2 in line:
					pts.append(at + Vector2(-p.x, p.y) * size)
				_inlay(m, mat, pts, w, z)


# --- Fine work -----------------------------------------------------------------------------------
# These are the player's showpieces, seen up close: rounded sections, real windings, moulded fittings.

## A blade with a hollow-ground fuller. Keys up the blade: [y, left x, right x, half
## thickness, bevel width left and right, fuller depth 0-1 (below 0 a raised spine)]; the outline runs smoothly through them.
static func _fine_blade(m, core, edge, keys: Array, per := 6, seed_ := 3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st: Array = []
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		var z: Array = keys[maxi(i - 1, 0)]
		var c: Array = keys[mini(i + 2, keys.size() - 1)]
		for k in per:
			var t := float(k) / per
			var row: Array = []
			for j in 7:
				row.append(cubic_interpolate(a[j], b[j], z[j], c[j], t) if j == 1 or j == 2 else lerpf(a[j], b[j], t))
			if st.size() > 1:   # an edge that has been used and ground again
				row[1] += rng.randf_range(0.0, 0.0005)
				row[2] -= rng.randf_range(0.0, 0.0005)
			st.append(row)
	st.append(keys.back())
	var prev: Array = []
	for s: Array in st:
		var l: float = s[1]
		var r: float = s[2]
		var w := maxf(r - l, 0.0)
		var bl := minf(s[4], w * 0.5)
		var br := minf(s[5], w * 0.5)
		var fl := l + bl
		var fw := w - bl - br
		var d: float = s[6]
		var sec := [Vector3(l, s[0], 0), Vector3(fl, s[0], s[3])]
		for q: Array in [[0.18, 0.0], [0.26, 0.62], [0.5, 1.0], [0.74, 0.62], [0.82, 0.0]]:
			var deep: float = q[1] * d if d >= 0.0 else d * (1.0 - absf(q[0] - 0.5) * 2.0)
			sec.append(Vector3(fl + fw * q[0], s[0], s[3] * (1.0 - deep)))
		sec.append(Vector3(r - br, s[0], s[3]))
		sec.append(Vector3(r, s[0], 0))
		if prev.size() > 0:
			var ins: Vector3 = (prev[4] + sec[4]) * 0.5
			ins.z = 0.0
			for f: Vector3 in [Vector3.ONE, Vector3(1, 1, -1)]:
				for k in sec.size() - 1:
					m.quad(edge if k == 0 or k == sec.size() - 2 else core, prev[k] * f, prev[k + 1] * f, sec[k + 1] * f, sec[k] * f, ins)
		prev = sec


## A rounded bar along `keys`: half width in the XY plane and half depth in Z at each key.
static func _round_bar(m, mat, keys: Array, hw: Array, hz: Array, per := 5, square := 0.75, seg := 14) -> void:
	var pts := _curve(keys, per)
	var rings: Array = []
	for i in pts.size():
		var tan: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var n := Vector3(tan.y, -tan.x, 0)
		var t := minf(float(i) / per, keys.size() - 1.001)
		var a := lerpf(hw[int(t)], hw[int(t) + 1], smoothstep(0.0, 1.0, t - int(t)))
		var b := lerpf(hz[int(t)], hz[int(t) + 1], smoothstep(0.0, 1.0, t - int(t)))
		var ring := PackedVector3Array()
		for k in seg:
			var ang := TAU * k / seg
			var c := cos(ang)
			var s := sin(ang)
			ring.append(pts[i] + n * a * signf(c) * pow(absf(c), square) + Vector3(0, 0, b * signf(s) * pow(absf(s), square)))
		rings.append(ring)
	m.loft(mat, rings, true, true, true)


static func _basis_to(dir: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, dir.normalized()))


## Cord or thong wound tight round something at `xf` (its axis along Y).
static func _whip(m, mat, xf: Transform3D, y0: float, y1: float, r: float, cord: float, flat := 1.0) -> void:
	var turns := maxi(2, roundi((y1 - y0) / (cord * 1.85)))
	var n := turns * 9
	var rings: Array = []
	for i in range(n + 1):
		var t := float(i) / n
		var a := t * turns * TAU
		var out := Vector3(cos(a), 0, sin(a) * flat)
		var at := out * r + Vector3(0, lerpf(y0 + cord, y1 - cord, t), 0)
		var ring := PackedVector3Array()
		for q: Vector2 in [Vector2(-0.4, -0.95), Vector2(0.55, -0.75), Vector2(1, 0), Vector2(0.55, 0.75), Vector2(-0.4, 0.95)]:
			ring.append(xf * (at + out * q.x * cord + Vector3(0, q.y * cord, 0)))
		rings.append(ring)
	m.loft(mat, rings, true, true, true)


## A leather grip: a strip wound edge to edge over the wood, with a thin cord laid in the seam.
static func _grip(m, mat, cord_mat, y0: float, y1: float, r: float, turns: int, flat := 0.76, belly := 0.06) -> void:
	var pitch := (y1 - y0) / (turns + 1.0)
	for pass_ in 2:
		var n := turns * 16
		var rings: Array = []
		for i in range(n + 1):
			var t := float(i) / n
			var a := t * turns * TAU
			var y := lerpf(y0 + pitch * 0.5, y1 - pitch * 0.5, t) + (pitch * 0.5 if pass_ else 0.0)
			var rr := r * (1.0 + belly * sin(PI * t))
			var ring := PackedVector3Array()
			var sec: Array = [Vector2(-0.12, -0.52), Vector2(0.02, -0.46), Vector2(0.085, -0.2), Vector2(0.085, 0.2), Vector2(0.02, 0.46), Vector2(-0.12, 0.52)]
			if pass_:
				sec = [Vector2(-0.05, -0.09), Vector2(0.09, -0.06), Vector2(0.09, 0.06), Vector2(-0.05, 0.09)]
			for q: Vector2 in sec:
				var rad := rr * (1.0 + q.x)
				ring.append(Vector3(cos(a) * rad, clampf(y + q.y * pitch, y0, y1), sin(a) * rad * flat))
			rings.append(ring)
		m.loft(cord_mat if pass_ else mat, rings, true, true, true)
	m.lathe(mat, Transform3D(Basis.from_scale(Vector3(1, 1, flat)), Vector3.ZERO), [[r * 0.8, y0], [r * 0.93, y0 + 0.002], [r * 0.95, (y0 + y1) * 0.5], [r * 0.93, y1 - 0.002], [r * 0.8, y1]], 16, true, true)


## A moulded collar: three beads, the middle one proud.
static func _collar(m, mat, y: float, r: float, h: float, flat := 1.0) -> void:
	var prof: Array = []
	for q: Array in [[0.86, -0.5], [1.0, -0.47], [1.05, -0.36], [1.0, -0.25], [0.97, -0.22], [1.04, -0.17], [1.10, 0.0], [1.04, 0.17], [0.97, 0.22], [1.0, 0.25], [1.05, 0.36], [1.0, 0.47], [0.86, 0.5]]:
		prof.append([r * q[0], h * q[1]])
	m.lathe(mat, Transform3D(Basis.from_scale(Vector3(1, 1, flat)), Vector3(0, y, 0)), prof, 20, true, true)


## A hand-forged nail head standing on a face whose outside is `out`.
static func _nail(m, mat, at: Vector3, out: Vector3, r: float, high := 0.6) -> void:
	m.lathe(mat, Transform3D(_basis_to(out), at), [[r * 1.02, -r * 0.2], [r, r * high * 0.25], [r * 0.78, r * high * 0.7], [r * 0.4, r * high * 0.95], [0.0, r * high]], 9, false, true)


## Torn cloth hanging along `keys`, folded and frayed. `widths` are half widths at the keys.
static func _rag(m, mat, keys: Array, widths: Array, seed_: int, fold := 0.006) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var pts := _curve(keys, 6)
	var n := pts.size()
	var cols := 8
	var prev: Array = []
	for i in n:
		var t := minf(i / 6.0, keys.size() - 1.001)
		var w := lerpf(widths[int(t)], widths[int(t) + 1], t - int(t))
		var row: Array = []
		for k in range(cols + 1):
			var u := 2.0 * k / cols - 1.0
			var p: Vector3 = pts[i] + Vector3(u * w, 0, sin(u * 5.0 + i * 0.22) * fold * minf(1.0, i / 5.0))
			if k == 0 or k == cols:
				p.x -= signf(u) * rng.randf() * 0.0022
			if i == n - 1:
				p.y += rng.randf_range(-0.014, 0.008)
			row.append(p)
		if prev.size() > 0:
			for k in cols:
				var ins: Vector3 = (prev[k] + row[k + 1]) * 0.5
				for f: float in [0.0006, -0.0006]:
					var o := Vector3(0, 0, f)
					m.quad(mat, prev[k] + o, prev[k + 1] + o, row[k + 1] + o, row[k] + o, ins - o * 5.0)
		prev = row
	for k in range(cols + 1):   # loose threads
		m.rod(mat, prev[k], prev[k] + Vector3(rng.randf_range(-0.004, 0.004), -rng.randf_range(0.006, 0.02), rng.randf_range(-0.003, 0.003)), 0.0007, 0.0003, 3)


## A strip torn from a banner, tied under the guard, two tails hanging in front of the grip.
static func _banner_knot(m, y: float, r: float, length: float) -> void:
	var red = Kit.get_mat("cloth_banner")
	for k in 3:
		_round_ring(m, red, Vector3(0, y - 0.006 + k * 0.006, 0), r * (1.0 + 0.05 * (k % 2)), 0.0052, 0.86)
	m.lathe(red, Transform3D(Basis.from_scale(Vector3(1, 0.8, 0.8)) * Basis(Vector3.BACK, 0.4), Vector3(0.010, y, r * 0.86 + 0.006)), [[0.0, -0.013], [0.009, -0.010], [0.0125, 0.0], [0.009, 0.010], [0.0, 0.013]], 10, true, true)
	var z := r * 0.86 + 0.008
	_rag(m, red, [Vector3(0.012, y, z), Vector3(0.027, y - length * 0.28, z + 0.008), Vector3(0.034, y - length * 0.62, z + 0.002), Vector3(0.050, y - length, z + 0.006)], [0.005, 0.0145, 0.018, 0.015], 5)
	_rag(m, red, [Vector3(0.008, y, z + 0.002), Vector3(0.006, y - length * 0.22, z + 0.012), Vector3(0.0, y - length * 0.46, z + 0.009), Vector3(0.006, y - length * 0.7, z + 0.013)], [0.005, 0.013, 0.015, 0.012], 8)


## A ring round the Y axis.
static func _round_ring(m, mat, at: Vector3, r: float, thick: float, flat := 1.0) -> void:
	var prof: Array = []
	for i in 9:
		var a := TAU * i / 8.0
		prof.append([r + cos(a) * thick, sin(a) * thick])
	m.lathe(mat, Transform3D(Basis.from_scale(Vector3(1, 1, flat)), at), prof, 20, true, false)


## A ring in the XY plane, twisted like a rope of iron.
static func _twist_ring(m, mat, at: Vector3, r: float, t: float) -> void:
	var n := 40
	var rings: Array = []
	for i in range(n + 1):
		var a := TAU * i / n
		var out := Vector3(cos(a), sin(a), 0)
		var ring := PackedVector3Array()
		for k in 9:
			var b := TAU * k / 9.0
			var rad := t * (0.84 + 0.2 * cos(3.0 * b + a * 9.0))
			ring.append(at + out * (r + cos(b) * rad) + Vector3(0, 0, sin(b) * rad))
		rings.append(ring)
	m.loft(mat, rings, true, false, false)


## Shaggy hide tied round the haft: overlapping locks that hang and bend.
static func _hide(m, mat, y_top: float, r: float, rows: int, length: float, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	m.lathe(mat, Transform3D(Basis.IDENTITY, Vector3(0, y_top, 0)), [[r * 0.7, 0.012], [r * 1.02, 0.0], [r * 1.08, -rows * 0.017], [r * 0.7, -rows * 0.017 - 0.02]], 14, true, true)
	for j in rows:
		for k in 30:
			var a := TAU * (k + 0.5 * (j % 2)) / 30.0 + rng.randf_range(-0.12, 0.12)
			var d := Vector3(cos(a), 0, sin(a))
			var top := Vector3(0, y_top - j * 0.017, 0) + d * r * 0.9
			var l := length * rng.randf_range(0.55, 1.2)
			var sway := Vector3(-d.z, 0, d.x) * rng.randf_range(-0.014, 0.014)
			var mid := top + d * rng.randf_range(0.011, 0.019) + Vector3.DOWN * l * 0.5 + sway * 0.4
			var end := top + d * rng.randf_range(0.004, 0.016) + Vector3.DOWN * l + sway
			m.rod(mat, top, mid, 0.0036, 0.0030, 3)
			m.rod(mat, mid, end, 0.0030, 0.0002, 3)


## A haft with a hand-shaved, slightly uneven section.
static func _fine_haft(m, mat, y0: float, y1: float, r: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var rings: Array = []
	var n := 26
	for i in range(n + 1):
		var t := float(i) / n
		var ring := PackedVector3Array()
		var rr := r * (1.0 + 0.16 * smoothstep(0.12, 0.0, t) + rng.randf_range(-0.012, 0.012))
		for k in 14:
			var a := TAU * k / 14.0
			ring.append(Vector3(cos(a) * rr * 1.1, lerpf(y0, y1, t), sin(a) * rr * 0.94))
		rings.append(ring)
	m.loft(mat, rings, true, true, true)


## Iron shoe on the foot of a haft.
static func _shoe(m, mat, y: float, r: float) -> void:
	m.lathe(mat, Transform3D(Basis.from_scale(Vector3(1.1, 1, 0.94)), Vector3(0, y, 0)), [[0.0, -0.030], [r * 0.55, -0.028], [r * 0.95, -0.020], [r * 1.12, -0.006], [r * 1.14, 0.006], [r * 1.08, 0.012], [r * 1.08, 0.034], [r * 1.16, 0.038], [r * 1.16, 0.046], [r * 1.0, 0.050]], 18, true, true)


## An axe bit, finely stepped. `shape`: top and bottom, three points each of a bent line
## from the haft to the horn; how far the edge bulges; thickness; where the ground edge starts. `nicks`: [v, depth, half width].
static func _fine_bit(m, core, edge, shape: Array, nicks := []) -> void:
	var bevel: float = shape[4]
	var us: Array = []
	for i in 10:
		us.append(bevel * i / 9.0)
	us.append(lerpf(bevel, 1.0, 0.5))
	us.append(1.0)
	var nv := 40
	var grid: Array = []
	for u: float in us:
		var row: Array = []
		for j in range(nv + 1):
			var v := float(j) / nv
			var p := _on_bit(shape[0], shape[1], shape[2], shape[3], bevel, u, v)
			if u > bevel:
				p.z = shape[3] * 0.32 * (0.55 + 0.45 * sin(PI * clampf(v, 0.08, 0.92))) * (1.0 - u) / (1.0 - bevel)
				for n: Array in nicks:
					p.x -= n[1] * maxf(0.0, 1.0 - absf(v - n[0]) / n[2]) * (u - bevel) / (1.0 - bevel)
			row.append(p)
		grid.append(row)
	for i in us.size() - 1:
		var mat = edge if i >= 9 else core
		for j in nv:
			var ins: Vector3 = (grid[i][j] + grid[i + 1][j + 1]) * 0.5 * Vector3(1, 1, 0)
			for f: Vector3 in [Vector3.ONE, Vector3(1, 1, -1)]:
				m.quad(mat, grid[i][j] * f, grid[i + 1][j] * f, grid[i + 1][j + 1] * f, grid[i][j + 1] * f, ins)
		var mid: Vector3 = (grid[i][nv / 2] + grid[i + 1][nv / 2]) * 0.5 * Vector3(1, 1, 0)
		for j in [0, nv]:
			m.quad(mat, grid[i][j], grid[i + 1][j], grid[i + 1][j] * Vector3(1, 1, -1), grid[i][j] * Vector3(1, 1, -1), mid)


## The eye of an axe: an iron block folded round the haft with chamfered corners and moulded lips.
static func _eye(m, iron, dark, y: float, h: float, w: float, d: float) -> void:
	var rings: Array = []
	for q: Array in [[-0.5, 0.86], [-0.47, 1.0], [-0.2, 1.0], [0.0, 1.05], [0.2, 1.0], [0.47, 1.0], [0.5, 0.86]]:
		var ring := PackedVector3Array()
		for k in 20:
			var a := TAU * (k + 0.5) / 20.0
			ring.append(Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.45) * w * q[1], y + h * q[0], signf(sin(a)) * pow(absf(sin(a)), 0.45) * d * q[1]))
		rings.append(ring)
	m.loft(iron, rings, true, true, true)
	for s: float in [-1.0, 1.0]:
		for k in 2:
			var yy := y + s * h * (0.40 - k * 0.075)
			var ring2: Array = []
			for q: Array in [[-0.0045, 1.0], [-0.003, 1.09], [0.003, 1.09], [0.0045, 1.0]]:
				var r3 := PackedVector3Array()
				for k2 in 20:
					var a := TAU * (k2 + 0.5) / 20.0
					r3.append(Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.45) * w * q[1], yy + q[0], signf(sin(a)) * pow(absf(sin(a)), 0.45) * d * q[1]))
				ring2.append(r3)
			m.loft(dark, ring2, false, true, true)


## Straps of iron down both faces of a haft, nailed through, ending in a spear point.
static func _langets(m, iron, dark, y0: float, y1: float, w: float, z: float, nails: int) -> void:
	for f: float in [-1.0, 1.0]:
		var rings: Array = []
		for q: Array in [[y0 - 0.024, 0.05], [y0 - 0.008, 0.75], [y0, 1.15], [y0 + 0.008, 1.0], [y1, 1.0]]:
			var ring := PackedVector3Array()
			for c: Vector2 in [Vector2(-1, -0.003), Vector2(-1, 0.002), Vector2(-0.75, 0.0042), Vector2(0.75, 0.0042), Vector2(1, 0.002), Vector2(1, -0.003)]:
				ring.append(Vector3(c.x * w * q[1], q[0], f * (z + c.y)))
			rings.append(ring)
		m.loft(iron, rings, false, true, true)
		for k in nails:
			_nail(m, dark, Vector3(0, lerpf(y0 + 0.012, y1 - 0.02, k / maxf(nails - 1, 1)), f * (z + 0.004)), Vector3(0, 0, f), 0.0062)


# --- Knight ---------------------------------------------------------------------------------------

## A wheel pommel seen face-on: a chamfered disc, a turned rim, a sunk field with a small rayed boss.
static func _wheel(m, mat, dark, inlay, y: float, r: float, half: float) -> void:
	for s: float in [1.0, -1.0]:
		var xf := Transform3D(Basis(Vector3.RIGHT, s * PI * 0.5), Vector3(0, y, 0))
		m.lathe(mat, xf, [[r, 0.0], [r * 0.99, half * 0.35], [r * 0.90, half * 0.72], [r * 0.82, half * 0.80], [r * 0.76, half * 0.80], [r * 0.73, half * 0.66]], 36, true, false)
		m.lathe(dark, xf, [[r * 0.735, half * 0.67], [r * 0.40, half * 0.67]], 36, false, false)
		m.lathe(mat, xf, [[r * 0.42, half * 0.60], [r * 0.42, half * 1.0], [r * 0.34, half * 1.22], [r * 0.18, half * 1.32], [0.0, half * 1.35]], 28, true, false)
		m.lathe(inlay, xf, [[r * 0.60, half * 0.6], [r * 0.60, half * 0.75], [r * 0.55, half * 0.75], [r * 0.55, half * 0.6]], 36, false, false)
	for k in 16:
		var a := TAU * k / 16.0
		_stroke(m, inlay, Vector2(cos(a), sin(a)) * r * 0.62 + Vector2(0, y), Vector2(cos(a), sin(a)) * r * 0.71 + Vector2(0, y), r * 0.045, half * 0.74)
	m.lathe(mat, Transform3D(Basis.IDENTITY, Vector3(0, y - r, 0)), [[r * 0.24, 0.004], [r * 0.24, -0.003], [r * 0.16, -0.007], [0.0, -0.009]], 14, true, true)
	m.lathe(mat, Transform3D(Basis.from_scale(Vector3(1.1, 1, 0.8)), Vector3(0, y + r, 0)), [[r * 0.50, -0.010], [r * 0.44, 0.0], [r * 0.52, 0.007]], 18, true, true)


## The Unsworn cross: arms that sweep toward the blade and open into flared ends, engraved.
static func _unsworn_cross(m, mat, dark, inlay, y: float, half: float, rise: float, k: float) -> void:
	for s: float in [-1.0, 1.0]:
		_round_bar(m, mat, [Vector3(0, y, 0), Vector3(s * half * 0.4, y + rise * 0.05, 0), Vector3(s * half * 0.75, y + rise * 0.38, 0), Vector3(s * half * 0.93, y + rise * 0.80, 0), Vector3(s * half, y + rise, 0)],
				[0.0145 * k, 0.0118 * k, 0.0098 * k, 0.0132 * k, 0.0172 * k], [0.0175 * k, 0.0140 * k, 0.0110 * k, 0.0115 * k, 0.0128 * k], 6, 0.62, 16)
		for q: float in [0.30, 0.345]:
			_round_bar(m, inlay, [Vector3(s * half * q, y + rise * 0.03, 0), Vector3(s * half * (q + 0.022), y + rise * 0.04, 0)], [0.0131 * k, 0.0131 * k], [0.0155 * k, 0.0155 * k], 1, 0.62, 16)
	# the block in the middle, with a point down each side of the blade
	_round_bar(m, mat, [Vector3(0, y - 0.018 * k, 0), Vector3(0, y - 0.012 * k, 0), Vector3(0, y + 0.012 * k, 0), Vector3(0, y + 0.020 * k, 0)], [0.017 * k, 0.0205 * k, 0.0205 * k, 0.017 * k], [0.017 * k, 0.0215 * k, 0.0215 * k, 0.0175 * k], 2, 0.4, 20)
	for z: float in [1.0, -1.0]:
		_nail(m, dark, Vector3(0, y, z * 0.0212 * k), Vector3(0, 0, z), 0.0075 * k, 0.5)
		m.lathe(mat, Transform3D(Basis.from_scale(Vector3(1, 1, 0.42)), Vector3(0, y + 0.018 * k, z * 0.0095 * k)), [[0.0125 * k, 0.0], [0.0115 * k, 0.010 * k], [0.006 * k, 0.026 * k], [0.0, 0.040 * k]], 12, true, true)


static func unsworn_longsword() -> Node3D:
	var m := Mesh_.new()
	var steel = Kit.get_mat("cold_steel")
	var dark = Kit.get_mat("dark_steel")
	var inlay = Kit.get_mat("inlay")
	_grip(m, Kit.get_mat("leather_warm"), Kit.get_mat("leather_dark"), -0.098, 0.082, 0.0178, 9)
	_collar(m, steel, -0.100, 0.0185, 0.013, 0.8)
	_collar(m, steel, 0.082, 0.0190, 0.013, 0.8)
	_wheel(m, steel, dark, inlay, -0.146, 0.038, 0.0175)
	_unsworn_cross(m, steel, dark, inlay, 0.105, 0.128, 0.030, 1.0)
	_fine_blade(m, steel, Kit.get_mat("honed_edge"), [[0.112, -0.0275, 0.0275, 0.0072, 0.007, 0.007, 0.6], [0.30, -0.0272, 0.0272, 0.0070, 0.007, 0.007, 0.62], [0.50, -0.0255, 0.0255, 0.0067, 0.007, 0.007, 0.62], [0.68, -0.0232, 0.0232, 0.0063, 0.007, 0.007, 0.5],
			[0.76, -0.0218, 0.0218, 0.0060, 0.008, 0.008, -0.05], [0.88, -0.0180, 0.0180, 0.0053, 0.008, 0.008, -0.2], [0.96, -0.0120, 0.0120, 0.0043, 0.0058, 0.0058, -0.2], [1.005, -0.0050, 0.0050, 0.0026, 0.0024, 0.0024, 0.0], [1.02, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]])
	_marks(m, inlay, "+NXO V+", 0.215, 0.032, 0.0082, 0.0021, 0.0046)
	_banner_knot(m, 0.066, 0.0205, 0.19)
	return _root("unsworn_longsword", m, Vector3(0, 1.02, 0))


static func unsworn_greatsword() -> Node3D:
	var m := Mesh_.new()
	var steel = Kit.get_mat("cold_steel")
	var dark = Kit.get_mat("dark_steel")
	var inlay = Kit.get_mat("inlay")
	var hide = Kit.get_mat("leather_warm")
	var seam = Kit.get_mat("leather_dark")
	_grip(m, hide, seam, -0.232, -0.055, 0.0182, 8)
	_grip(m, hide, seam, -0.040, 0.112, 0.0200, 7)
	_collar(m, steel, -0.0475, 0.0212, 0.018, 0.8)
	_collar(m, steel, -0.235, 0.0192, 0.013, 0.8)
	_collar(m, steel, 0.113, 0.0212, 0.013, 0.8)
	_wheel(m, steel, dark, inlay, -0.287, 0.044, 0.0205)
	_unsworn_cross(m, steel, dark, inlay, 0.140, 0.190, 0.042, 1.18)
	# leather over the root of the blade, against rain, laced down the middle and cut to a point
	for z: float in [1.0, -1.0]:
		var prev: Array = []
		for i in 9:
			var t := i / 8.0
			var w := 0.0365 * (1.0 if t < 0.6 else 1.0 - (t - 0.6) * 1.9)
			var row: Array = []
			for k in 7:
				var u := k / 3.0 - 1.0
				row.append(Vector3(u * w, 0.155 + t * 0.13 - absf(u) * t * 0.012, z * (0.0125 - absf(pow(u, 4)) * 0.0105)))
			if prev.size() > 0:
				for k in 6:
					m.quad(hide, prev[k], prev[k + 1], row[k + 1], row[k], Vector3(0, 0.2, 0))
			if i in [2, 4, 6]:
				for s: float in [-1.0, 1.0]:
					m.rod(seam, Vector3(-0.007 * s, 0.155 + t * 0.13 - 0.006, z * 0.0130), Vector3(0.007 * s, 0.155 + t * 0.13 + 0.006, z * 0.0130), 0.0013, 0.0013, 5)
			prev = row
	_fine_blade(m, steel, Kit.get_mat("honed_edge"), [[0.152, -0.0345, 0.0345, 0.0088, 0.0085, 0.0085, 0.6], [0.40, -0.0338, 0.0338, 0.0086, 0.0085, 0.0085, 0.62], [0.70, -0.0312, 0.0312, 0.0082, 0.0085, 0.0085, 0.62], [0.94, -0.0288, 0.0288, 0.0077, 0.0085, 0.0085, 0.5],
			[1.03, -0.0275, 0.0275, 0.0074, 0.010, 0.010, -0.05], [1.20, -0.0230, 0.0230, 0.0065, 0.010, 0.010, -0.2], [1.32, -0.0148, 0.0148, 0.0052, 0.007, 0.007, -0.2], [1.38, -0.0060, 0.0060, 0.0030, 0.003, 0.003, 0.0], [1.40, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]])
	_marks(m, inlay, "+OSO IXV N+", 0.330, 0.038, 0.0105, 0.0026, 0.0056)
	_banner_knot(m, 0.092, 0.0225, 0.27)
	return _root("unsworn_greatsword", m, Vector3(0, 1.4, 0))


## The outline of the shield: a nearly flat top with soft corners and a long foot (y, half width).
const SHIELD_ROWS := [[0.352, 0.165], [0.346, 0.205], [0.330, 0.236], [0.300, 0.258], [0.24, 0.272], [0.16, 0.276], [0.06, 0.270], [-0.05, 0.250], [-0.16, 0.218], [-0.28, 0.170], [-0.40, 0.108], [-0.50, 0.050], [-0.555, 0.018], [-0.575, 0.003]]
## Held slanted, foot down past the elbow, as the straps of a long shield let you.
const SHIELD_SLANT := -0.9


static func _swell(x: float, y: float) -> float:
	return 0.058 - x * x * 1.35 - (y + 0.04) * (y + 0.04) * 0.07


## Shield design frame (x right, y up, z out of the face) to the held frame.
static func shield_frame() -> Transform3D:
	var zb := W.SHIELD_BASIS * Basis(Vector3.BACK, SHIELD_SLANT)
	return Transform3D(zb, zb * Vector3(0, 0, 0.075))


static func _on_face(xf: Transform3D, p: Vector2, up := 0.0) -> Vector3:
	return xf * Vector3(p.x, p.y, _swell(p.x, p.y) + up)


## Around the outline, evenly spaced, drawn in by `inset`.
static func _shield_loop(step: float, inset: float) -> Array:
	var raw: Array = [Vector2(0, SHIELD_ROWS[0][0] + 0.004)]
	for r: Array in SHIELD_ROWS:
		raw.append(Vector2(r[1], r[0]))
	for j in range(SHIELD_ROWS.size() - 1, -1, -1):
		raw.append(Vector2(-SHIELD_ROWS[j][1], SHIELD_ROWS[j][0]))
	raw.append(raw[0])
	var out: Array = []
	var run := 0.0
	for i in raw.size() - 1:
		var a: Vector2 = raw[i]
		var b: Vector2 = raw[i + 1]
		var d := a.distance_to(b)
		var n := (b - a).normalized().rotated(-PI * 0.5)
		while run < d:
			out.append(a.lerp(b, run / d) + n * inset)
			run += step
		run -= d
	return out


## A scored cut: a thin lens leaning by `lean`.
static func _scar(m, mat, xf: Transform3D, mid: Vector2, half: float, lean: float, w: float, up: float) -> void:
	var dir := Vector2.UP.rotated(lean)
	var side := dir.orthogonal()
	var prev: Array = []
	for i in 7:
		var t := i / 3.0 - 1.0
		var c := mid + dir * half * t
		var row := [c - side * w * (1.0 - t * t), c + side * w * (1.0 - t * t)]
		if prev.size() > 0:
			m.quad(mat, _on_face(xf, prev[0], up), _on_face(xf, prev[1], up), _on_face(xf, row[1], up), _on_face(xf, row[0], up), xf * Vector3(mid.x, mid.y, -0.2))
		prev = row


static func unsworn_shield() -> Node3D:
	var m := Mesh_.new()
	var steel = Kit.get_mat("cold_steel")
	var dark = Kit.get_mat("dark_steel")
	var iron = Kit.get_mat("reaver_iron")
	var wood = Kit.get_mat("wood_dark")
	var field = Kit.get_mat("shield_field")
	var pale = Kit.get_mat("shield_border")
	var bare = Kit.get_mat("wood_scraped")
	var xf := shield_frame()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	# the board, covered in painted linen
	var cols := 20
	var rows: Array = []
	for j in SHIELD_ROWS.size() - 1:
		for k in 2:
			rows.append([lerpf(SHIELD_ROWS[j][0], SHIELD_ROWS[j + 1][0], k * 0.5), lerpf(SHIELD_ROWS[j][1], SHIELD_ROWS[j + 1][1], k * 0.5)])
	rows.append(SHIELD_ROWS.back())
	var prev_f: Array = []
	var prev_b: Array = []
	for r: Array in rows:
		var fr: Array = []
		var bk: Array = []
		for i in range(cols + 1):
			var p := Vector2(r[1] * (2.0 * i / cols - 1.0), r[0])
			fr.append(_on_face(xf, p))
			bk.append(_on_face(xf, p, -0.016))
		if prev_f.size() > 0:
			for i in cols:
				var ins: Vector3 = (prev_f[i] + bk[i + 1]) * 0.5
				m.quad(field, prev_f[i], prev_f[i + 1], fr[i + 1], fr[i], ins)
				m.quad(wood, prev_b[i], prev_b[i + 1], bk[i + 1], bk[i], ins)
		prev_f = fr
		prev_b = bk
	# a painted border inside the rim, worn through here and there
	var b0 := _shield_loop(0.012, 0.040)
	var b1 := _shield_loop(0.012, 0.054)
	for i in b0.size():
		var j := (i + 1) % b0.size()
		if (rng.randf() < 0.05 or (i % 61) in [0, 1, 2]) or b0[i].y < -0.44 or b1[i].distance_to(b1[j]) > 0.03 or b0[i].distance_to(b0[j]) > 0.03:
			continue
		m.quad(pale, _on_face(xf, b0[i], 0.0009), _on_face(xf, b0[j], 0.0009), _on_face(xf, b1[j], 0.0009), _on_face(xf, b1[i], 0.0009), xf * Vector3(0, 0, -0.2))
	# rim: steel folded over the edge, a rolled lip, nails close together
	var loop := _shield_loop(0.016, 0.0)
	var cen := Vector2(0, -0.02)
	var secs: Array = []
	for i in loop.size():
		var p: Vector2 = loop[i]
		var n: Vector2 = (loop[(i + 1) % loop.size()] - loop[i - 1]).normalized().rotated(-PI * 0.5)
		var sec: Array = []
		for q: Array in [[-0.006, -0.020], [-0.008, -0.004], [-0.005, 0.006], [0.004, 0.0085], [0.017, 0.0065], [0.020, 0.0085], [0.0235, 0.0065], [0.024, -0.002], [0.024, -0.020]]:
			var at: Vector2 = p + n * q[0]
			sec.append(_on_face(xf, at if absf(at.x) < 0.29 else p, q[1]))
		secs.append(sec)
	for i in secs.size():
		var a: Array = secs[i]
		var b: Array = secs[(i + 1) % secs.size()]
		var ins2: Vector3 = (a[0] + a[8] + b[0] + b[8]) * 0.25
		for k in 8:
			m.quad(steel, a[k], a[k + 1], b[k + 1], b[k], ins2)
	for p: Vector2 in _shield_loop(0.062, 0.0105):
		_nail(m, dark, _on_face(xf, p, 0.0068), xf.basis * Vector3(p.x * 2.6, 0, 1), 0.0066, 0.75)
	# the arms are gone: linen cut away in a ragged patch, bare boards under it, knife scores across
	var edge_in: Array = []
	var edge_out: Array = []
	var n2 := 54
	for i in n2:
		var ang := TAU * i / n2
		var rad := 0.130 + 0.010 * sin(ang * 3.0 + 0.6) + 0.006 * sin(ang * 8.0) + rng.randf_range(-0.012, 0.012)
		var dir := Vector2(cos(ang) * 0.95, sin(ang) * 1.18)
		edge_in.append(dir * rad + Vector2(0, 0.075))
		edge_out.append(dir * (rad + rng.randf_range(0.004, 0.010)) + Vector2(0, 0.075))
	for i in n2:
		var j := (i + 1) % n2
		for ring in 4:
			var c := Vector2(0, 0.075)
			var q4: Array = []
			for w: Array in [[i, ring], [j, ring], [j, ring + 1], [i, ring + 1]]:
				q4.append(_on_face(xf, c.lerp(edge_in[w[0]], w[1] / 4.0), 0.0012))
			m.quad(bare, q4[0], q4[1], q4[2], q4[3], xf * Vector3(0, 0.07, -0.2))
		m.quad(pale, _on_face(xf, edge_in[i], 0.0014), _on_face(xf, edge_in[j], 0.0014), _on_face(xf, edge_out[j], 0.0034), _on_face(xf, edge_out[i], 0.0034), xf * Vector3(0, 0.07, -0.2))
		m.quad(field, _on_face(xf, edge_out[i], 0.0034), _on_face(xf, edge_out[j], 0.0034), _on_face(xf, edge_out[j] + (edge_out[j] - Vector2(0, 0.075)) * 0.04, 0.0002), _on_face(xf, edge_out[i] + (edge_out[i] - Vector2(0, 0.075)) * 0.04, 0.0002), xf * Vector3(0, 0.07, -0.2))
		if i % 2 == 0:
			var a2: Vector2 = edge_in[i]
			m.rod(pale, _on_face(xf, a2, 0.002), _on_face(xf, a2 - (a2 - Vector2(0, 0.075)).rotated(rng.randf_range(-0.6, 0.6)) * rng.randf_range(0.05, 0.14), 0.0016), 0.0008, 0.0004, 3)
	for x: float in [-0.066, -0.002, 0.062]:
		var top := 0.21 - absf(x) * 0.5
		_scar(m, wood, xf, Vector2(x, 0.075), top - 0.075, 0.0, 0.0012, 0.0016)
	for sc: Array in [[Vector2(-0.01, 0.125), 0.120, -0.95, 0.0030], [Vector2(0.02, 0.085), 0.128, -0.88, 0.0034], [Vector2(-0.025, 0.055), 0.105, -0.98, 0.0028], [Vector2(0.015, 0.020), 0.075, -0.80, 0.0022], [Vector2(0.035, 0.150), 0.060, -1.05, 0.0020], [Vector2(-0.045, 0.110), 0.045, -0.70, 0.0016], [Vector2(0.05, 0.05), 0.04, -1.2, 0.0016]]:
		_scar(m, wood, xf, sc[0], sc[1], sc[2], sc[3], 0.0019)
	# blows through the paint
	for sc: Array in [[Vector2(-0.185, 0.20), 0.055, 0.5, 0.0028], [Vector2(0.19, 0.08), 0.07, -0.6, 0.0034], [Vector2(-0.16, -0.06), 0.045, 1.1, 0.0026], [Vector2(0.10, -0.15), 0.05, 0.4, 0.0024], [Vector2(0.17, 0.25), 0.035, 1.2, 0.0022]]:
		_scar(m, pale, xf, sc[0], sc[1] * 1.06, sc[2], sc[3] * 2.0, 0.0010)
		_scar(m, wood, xf, sc[0], sc[1], sc[2], sc[3], 0.0014)
	# a split near the foot, held by two forged straps
	_scar(m, wood, xf, Vector2(0.006, -0.30), 0.115, 0.05, 0.0032, 0.0014)
	for k in 2:
		var y := -0.245 - k * 0.085
		var hw := 0.090 - k * 0.014
		var rings: Array = []
		for i in 13:
			var x := lerpf(-hw, hw, i / 12.0)
			var h := 0.0145 * (1.0 + 0.35 * pow(absf(x) / hw, 6.0))
			var ring := PackedVector3Array()
			for c: Vector2 in [Vector2(-1, -0.002), Vector2(-0.96, 0.0035), Vector2(-0.75, 0.0055), Vector2(0.75, 0.0055), Vector2(0.96, 0.0035), Vector2(1, -0.002)]:
				ring.append(_on_face(xf, Vector2(x, y + c.x * h + rng.randf_range(-0.0006, 0.0006)), c.y))
			rings.append(ring)
		m.loft(iron, rings, false, true, true)
		for x: float in [-hw * 0.82, -hw * 0.4, hw * 0.4, hw * 0.82]:
			_nail(m, dark, _on_face(xf, Vector2(x, y), 0.0052), xf.basis * Vector3(x * 2.6, 0, 1), 0.0070, 0.7)
	# back: the strap for the forearm (the handle is made by shield_hold.gd)
	var plain := Transform3D(W.SHIELD_BASIS, W.SHIELD_BASIS * Vector3(0, 0, 0.075))
	m.box(Kit.get_mat("leather"), plain * Vector3(0, -0.16, -0.035), Vector3(0.07, 0.03, 0.05), plain.basis)
	return _root("shield_unsworn", m, Vector3.ZERO)


# --- Barbarian --------------------------------------------------------------------------------------

## The point on an axe bit at `u` from the eye to the edge and `v` from its bottom to its top; z = how thick it is there.
static func _on_bit(top: Array, bottom: Array, bow: float, thick: float, bevel: float, u: float, v: float) -> Vector3:
	var p := _bez(bottom, u).lerp(_bez(top, u), v)
	return Vector3(p.x + bow * 4.0 * v * (1.0 - v) * u * u, p.y, lerpf(thick, thick * 0.32, pow(minf(u / bevel, 1.0), 0.7)) * (0.55 + 0.45 * sin(PI * clampf(v, 0.08, 0.92))))


## Silver laid into the flat of the bit: lines of (u, v).
static func _bit_inlay(m, mat, shape: Array, lines: Array, w: float) -> void:
	for line: Array in lines:
		for i in line.size() - 1:
			var a := _on_bit(shape[0], shape[1], shape[2], shape[3], shape[4], line[i].x, line[i].y)
			var b := _on_bit(shape[0], shape[1], shape[2], shape[3], shape[4], line[i + 1].x, line[i + 1].y)
			_stroke(m, mat, Vector2(a.x, a.y), Vector2(b.x, b.y), w, maxf(a.z, b.z) + 0.0005)


## A two-strand plait along the bit from v0 to v1 at `u`, between two lines.
static func _plait(u: float, v0: float, v1: float, du: float, turns: int) -> Array:
	var out: Array = []
	for s: float in [1.0, -1.0]:
		var l: Array = []
		for i in range(turns * 7 + 1):
			var t := float(i) / (turns * 7)
			l.append(Vector2(u + s * du * sin(t * turns * PI), lerpf(v0, v1, t)))
		out.append(l)
	for e: float in [-1.55, 1.55]:
		var l2: Array = []
		for i in range(19):
			l2.append(Vector2(u + e * du, lerpf(v0, v1, i / 18.0)))
		out.append(l2)
	return out


## A curling tendril from a to a tight spiral, in (u, v).
static func _curl(from: Vector2, eye: Vector2, r: Vector2, a0: float, sweep: float) -> Array:
	var out: Array = [from]
	for i in 15:
		var t := i / 14.0
		out.append(eye + Vector2(cos(a0 + sweep * t) * r.x, sin(a0 + sweep * t) * r.y) * (1.0 - 0.78 * t))
	return out


static func reaver_greataxe() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	var dark = Kit.get_mat("dark_steel")
	var inlay = Kit.get_mat("inlay")
	var hide = Kit.get_mat("leather_warm")
	_fine_haft(m, Kit.get_mat("wood_dark"), -0.44, 1.0, 0.0205)
	_grip(m, hide, Kit.get_mat("leather_dark"), -0.29, 0.20, 0.0238, 19, 0.92, 0.0)
	_collar(m, iron, -0.295, 0.0250, 0.018)
	_collar(m, iron, 0.205, 0.0250, 0.018)
	_shoe(m, iron, -0.44, 0.0235)
	var shape := [[Vector2(0.0, 0.945), Vector2(0.15, 0.905), Vector2(0.285, 1.115)], [Vector2(0.0, 0.775), Vector2(0.14, 0.785), Vector2(0.235, 0.485)], 0.075, 0.024, 0.83]
	_fine_bit(m, iron, Kit.get_mat("honed_edge"), shape, [[0.33, 0.011, 0.030], [0.74, 0.008, 0.024], [0.52, 0.004, 0.015]])
	_bit_inlay(m, inlay, shape, _plait(0.70, 0.07, 0.93, 0.040, 13), 0.0026)
	_bit_inlay(m, inlay, shape, [_curl(Vector2(0.20, 0.52), Vector2(0.44, 0.72), Vector2(0.105, 0.15), -2.4, -7.6), _curl(Vector2(0.20, 0.48), Vector2(0.44, 0.28), Vector2(0.105, 0.15), 2.4, 7.6),
			[Vector2(0.20, 0.5), Vector2(0.38, 0.5), Vector2(0.55, 0.5)], [Vector2(0.50, 0.55), Vector2(0.57, 0.5), Vector2(0.50, 0.45)]], 0.0028)
	_eye(m, iron, dark, 0.86, 0.200, 0.038, 0.034)
	# the beak behind
	_round_bar(m, iron, [Vector3(-0.026, 0.868, 0), Vector3(-0.075, 0.872, 0), Vector3(-0.130, 0.858, 0), Vector3(-0.178, 0.818, 0), Vector3(-0.205, 0.762, 0)], [0.044, 0.030, 0.0225, 0.0135, 0.0008], [0.026, 0.0185, 0.0145, 0.0095, 0.0008], 6, 0.85, 14)
	for x: float in [-0.056, -0.066]:
		_round_bar(m, inlay, [Vector3(x, 0.871, 0), Vector3(x - 0.0035, 0.871, 0)], [0.0365 + (x + 0.056) * 0.4, 0.0360 + (x + 0.056) * 0.4], [0.0222, 0.0218], 1, 0.85, 14)
	# the haft comes through and is wedged and capped
	m.lathe(iron, Transform3D(Basis.IDENTITY, Vector3(0, 0.955, 0)), [[0.0285, 0.0], [0.0275, 0.026], [0.0305, 0.030], [0.0305, 0.038], [0.022, 0.050], [0.010, 0.062], [0.0, 0.066]], 20, true, true)
	_langets(m, iron, dark, 0.555, 0.77, 0.0115, 0.0200, 4)
	_hide(m, Kit.get_mat("fur_dark"), 0.49, 0.0275, 4, 0.075, 11)
	_whip(m, hide, Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.478, 0.512, 0.0285, 0.0042)
	return _root("reaver_greataxe", m, Vector3(0.3, 1.02, 0), true)


static func reaver_axe() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	var dark = Kit.get_mat("dark_steel")
	var inlay = Kit.get_mat("inlay")
	var hide = Kit.get_mat("leather_warm")
	_fine_haft(m, Kit.get_mat("wood_dark"), -0.17, 0.615, 0.0175)
	_grip(m, hide, Kit.get_mat("leather_dark"), -0.115, 0.125, 0.0205, 11, 0.92, 0.0)
	_collar(m, iron, -0.118, 0.0215, 0.014)
	_collar(m, iron, 0.128, 0.0215, 0.014)
	_shoe(m, iron, -0.17, 0.0200)
	var shape := [[Vector2(0.0, 0.578), Vector2(0.10, 0.558), Vector2(0.200, 0.628)], [Vector2(0.0, 0.468), Vector2(0.105, 0.480), Vector2(0.155, 0.285)], 0.040, 0.0205, 0.81]
	_fine_bit(m, iron, Kit.get_mat("honed_edge"), shape, [[0.42, 0.007, 0.035], [0.80, 0.004, 0.025]])
	_bit_inlay(m, inlay, shape, _plait(0.68, 0.08, 0.92, 0.046, 11), 0.0022)
	_bit_inlay(m, inlay, shape, [_curl(Vector2(0.22, 0.60), Vector2(0.44, 0.62), Vector2(0.11, 0.22), -3.0, -7.4), [Vector2(0.22, 0.60), Vector2(0.34, 0.24), Vector2(0.52, 0.20)]], 0.0022)
	_eye(m, iron, dark, 0.523, 0.128, 0.0290, 0.0265)
	# hammer poll behind
	_round_bar(m, iron, [Vector3(-0.022, 0.525, 0), Vector3(-0.046, 0.525, 0), Vector3(-0.062, 0.525, 0), Vector3(-0.080, 0.525, 0), Vector3(-0.086, 0.525, 0)], [0.026, 0.021, 0.0245, 0.0300, 0.0265], [0.021, 0.0170, 0.0195, 0.0245, 0.0215], 4, 0.45, 20)
	_round_bar(m, dark, [Vector3(-0.050, 0.525, 0), Vector3(-0.055, 0.525, 0)], [0.0245, 0.0245], [0.0200, 0.0200], 1, 0.45, 20)
	m.lathe(iron, Transform3D(Basis.IDENTITY, Vector3(0, 0.585, 0)), [[0.0225, 0.0], [0.0218, 0.014], [0.0240, 0.017], [0.0240, 0.024], [0.016, 0.034], [0.0, 0.040]], 18, true, true)
	_langets(m, iron, dark, 0.335, 0.465, 0.0092, 0.0172, 3)
	_hide(m, Kit.get_mat("fur_dark"), 0.272, 0.0225, 3, 0.055, 5)
	_whip(m, hide, Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.262, 0.290, 0.0235, 0.0036)
	return _root("reaver_axe", m, Vector3(0.21, 0.58, 0), true)


## A mason's block in an iron harness, dressed with a chisel, its corners long since broken off.
static func reaver_maul() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	var dark = Kit.get_mat("dark_steel")
	var stone = Kit.get_mat("river_stone")
	var hide = Kit.get_mat("leather_warm")
	var cy := 0.83
	_fine_haft(m, Kit.get_mat("wood_dark"), -0.44, 0.975, 0.0215)
	_grip(m, hide, Kit.get_mat("leather_dark"), -0.29, 0.20, 0.0248, 19, 0.92, 0.0)
	_collar(m, iron, -0.295, 0.0260, 0.018)
	_collar(m, iron, 0.205, 0.0260, 0.018)
	_shoe(m, iron, -0.44, 0.0245)
	var noise := FastNoiseLite.new()
	noise.seed = 41
	noise.frequency = 9.0
	var rings: Array = []
	for i in 29:
		var t := i / 28.0
		var x := lerpf(-0.185, 0.185, t)
		var end := minf(t, 1.0 - t) * 28.0
		var r := 0.112 * (0.80 + 0.20 * minf(1.0, sqrt(end / 2.6)))
		var ring := PackedVector3Array()
		for k in 40:
			var a := TAU * k / 40.0
			var flat := 1.0 / maxf(maxf(absf(cos(a)), absf(sin(a))), (absf(cos(a)) + absf(sin(a))) / 1.30)
			var tool := 0.0011 * sin((x * 300.0) + a * 3.0)
			var rr := r * flat * 0.93 + noise.get_noise_3d(x * 1.4, cos(a) * 0.12, sin(a) * 0.12) * 0.012 + tool
			ring.append(Vector3(x, cy + cos(a) * rr, sin(a) * rr * 0.94))
		rings.append(ring)
	m.loft(stone, rings, false, true, true)
	# the harness: a hoop near each face with nails, bands along the four sides, straps down the haft
	for s: float in [-1.0, 1.0]:
		var hoop: Array = []
		for q: Array in [[-0.026, 0.94], [-0.024, 1.045], [-0.019, 1.075], [0.019, 1.075], [0.024, 1.045], [0.026, 0.94]]:
			var ring := PackedVector3Array()
			for k in 40:
				var a := TAU * k / 40.0
				var flat := 1.0 / maxf(maxf(absf(cos(a)), absf(sin(a))), (absf(cos(a)) + absf(sin(a))) / 1.30)
				ring.append(Vector3(s * 0.118 + q[0], cy + cos(a) * 0.110 * flat * q[1], sin(a) * 0.110 * flat * q[1] * 0.94))
			hoop.append(ring)
		m.loft(iron, hoop, false, true, true)
		for k in 16:
			var a := TAU * (k + 0.5) / 16.0
			var flat := 1.0 / maxf(maxf(absf(cos(a)), absf(sin(a))), (absf(cos(a)) + absf(sin(a))) / 1.30)
			_nail(m, dark, Vector3(s * 0.118, cy + cos(a) * 0.1175 * flat, sin(a) * 0.1175 * flat * 0.94), Vector3(0, cos(a), sin(a)), 0.0098, 0.95)
	for k in 4:
		var a := TAU * k / 4.0
		var out := Vector3(0, cos(a), sin(a))
		var far := 0.1135 if k % 2 == 0 else 0.1070
		var b := Basis(Vector3.RIGHT, out, Vector3.RIGHT.cross(out))
		m.box(iron, Vector3(0, cy, 0) + out * far, Vector3(0.20, 0.010, 0.036), b)
		m.box(iron, Vector3(0, cy, 0) + out * (far + 0.003), Vector3(0.19, 0.010, 0.026), b)
		for x: float in ([-0.062, 0.0, 0.062] if k % 2 else [-0.066, 0.066]):
			_nail(m, dark, Vector3(x, cy, 0) + out * (far + 0.0075), out, 0.0105 if x == 0.0 else 0.0080, 0.8)
	m.lathe(iron, Transform3D(Basis.IDENTITY, Vector3(0, cy + 0.116, 0)), [[0.040, 0.0], [0.040, 0.008], [0.030, 0.012], [0.0275, 0.024], [0.029, 0.028], [0.020, 0.040], [0.0, 0.046]], 20, true, true)
	m.lathe(iron, Transform3D(Basis.IDENTITY, Vector3(0, cy - 0.150, 0)), [[0.0265, 0.0], [0.0285, 0.003], [0.0285, 0.012], [0.0275, 0.016], [0.034, 0.030], [0.045, 0.036]], 20, true, true)
	_langets(m, iron, dark, 0.545, 0.69, 0.0125, 0.0212, 3)
	_hide(m, Kit.get_mat("fur_dark"), 0.485, 0.0285, 4, 0.070, 23)
	_whip(m, hide, Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.473, 0.507, 0.0295, 0.0042)
	return _root("reaver_maul", m, Vector3(0, 0.95, 0), true)


# --- Archer --------------------------------------------------------------------------------------------

## Bow limbs from the grip to the tip (upper half; the lower is its mirror): `back` faces the enemy (-X),
## `belly` the string side, deep and round.
static func _limbs(m, back, belly_mat, keys: Array, half_w: Array, depth: Array, per := 7) -> void:
	var pts := _curve(keys, per)
	var n := pts.size()
	for s: float in [1.0, -1.0]:
		var front: Array = []
		var belly: Array = []
		for i in n:
			var p: Vector3 = pts[i] * Vector3(1, s, 1)
			var tan: Vector3 = ((pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]) * Vector3(1, s, 1)).normalized() * s
			var nr := Vector3(tan.y, -tan.x, 0)   # toward the string
			var t := float(i) / (n - 1)
			var hz := lerpf(half_w[0], half_w[1], t)
			var d := lerpf(depth[0], depth[1], t)
			var f := PackedVector3Array()
			for k in 7:
				var a := PI * k / 6.0
				f.append(p + Vector3(0, 0, cos(a) * hz) - nr * sin(a) * d * 0.5)
			front.append(f)
			var b := PackedVector3Array()
			for k in 9:
				var a := PI * k / 8.0
				b.append(p + Vector3(0, 0, cos(a) * hz) + nr * sin(a) * d)
			belly.append(b)
		m.loft(back, front, false, true, true)
		m.loft(belly_mat, belly, false, true, true)


## Sinew wound round a limb at `p`, lying square to `dir`; the ends are tucked under a proud last turn.
static func _binding(m, p: Vector3, dir: Vector3, r: float, h: float, mat_name := "sinew", cord := 0.0021) -> void:
	var xf := Transform3D(_basis_to(dir), p)
	_whip(m, Kit.get_mat(mat_name), xf, -h * 0.5, h * 0.5, r, cord)
	for s: float in [-1.0, 1.0]:
		_whip(m, Kit.get_mat(mat_name), Transform3D(xf.basis, xf * Vector3(0, s * h * 0.5, 0)), -cord * 1.9, cord * 1.9, r + cord * 0.8, cord * 1.15)


## A piece of stag's horn: bent, tapering, ridged along its length, with cut rings at the root.
static func _tine(m, keys: Array, r: float, rings_cut := 2) -> void:
	var pts := _curve(keys, 7)
	var n := pts.size()
	var rings: Array = []
	for i in n:
		var tan: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var b := _basis_to(tan)
		var t := float(i) / (n - 1)
		var rad := r * (1.0 - 0.30 * t - 0.68 * pow(t, 5.0))
		var ring := PackedVector3Array()
		for k in 14:
			var a := TAU * k / 14.0
			ring.append(pts[i] + b * Vector3(cos(a), 0, sin(a)) * rad * (1.0 + 0.055 * sin(a * 5.0 + t * 3.0) * (1.0 - t)))
		rings.append(ring)
	m.loft(Kit.get_mat("antler"), rings, true, true, true)
	for k in rings_cut:
		var i := 7 + k * 2
		var tan2: Vector3 = (pts[i + 1] - pts[i - 1]).normalized()
		_round_ring_at(m, Kit.get_mat("horn_dark"), pts[i], tan2, r * (1.0 - 0.30 * i / (n - 1.0)) * 1.0, 0.0010)


static func _round_ring_at(m, mat, at: Vector3, dir: Vector3, r: float, thick: float) -> void:
	m.lathe(mat, Transform3D(_basis_to(dir), at), [[r * 0.9, -thick], [r + thick, -thick * 0.5], [r + thick, thick * 0.5], [r * 0.9, thick]], 16, true, false)


## The string: twisted strands, looped at the ends, served with thread in the middle.
static func _string(m, pts: Array) -> void:
	var mat = Kit.get_mat("sinew")
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var basis := _basis_to(b - a)
		var n := maxi(2, int(a.distance_to(b) / 0.02))
		var rings: Array = []
		for j in range(n + 1):
			var ring := PackedVector3Array()
			for k in 6:
				var ang := TAU * k / 6.0
				var rad := 0.0022 * (1.0 + 0.25 * cos(3.0 * ang + j * 1.3))
				ring.append(a.lerp(b, float(j) / n) + basis * Vector3(cos(ang) * rad, 0, sin(ang) * rad))
			rings.append(ring)
		m.loft(mat, rings, true, true, true)
	var x: float = pts[pts.size() / 2].x
	_whip(m, Kit.get_mat("leather_dark"), Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), -0.055, 0.055, 0.0024, 0.0015)


## A feather hung on a thread: a quill and two vanes made of separate barbs.
static func _feather(m, at: Vector3, length: float, lean: float) -> void:
	var d := Vector3(lean, -1, 0.10).normalized()
	var side := d.cross(Vector3.BACK).normalized()
	var mat = Kit.get_mat("feather")
	var n := 20
	for s: float in [-1.0, 1.0]:
		var prev: Array = []
		for i in range(n + 1):
			var t := lerpf(0.2, 1.0, float(i) / n)
			var w := 0.0165 * sin(PI * pow((t - 0.2) / 0.8, 0.62)) * (0.75 if s < 0.0 else 1.0) * (0.8 if i == 13 else 1.0)
			var mid := at + d * length * t
			var out := mid + side * s * w + d * w * 0.6 - Vector3(0, 0, 0.003) * (w / 0.0165)
			if prev.size() > 0:
				for f: float in [0.0004, -0.0004]:
					var o := Vector3(0, 0, f)
					m.quad(mat if i < 15 else Kit.get_mat("horn_dark"), prev[0] + o, mid + o, out + o, prev[1] + o, (prev[0] + out) * 0.5 - o * 6.0)
			prev = [mid, out]
	m.rod(Kit.get_mat("antler"), at, at + d * length * 0.97, 0.0015, 0.0005, 5)


static func hartshorn_longbow() -> Node3D:
	var m := Mesh_.new()
	var hide = Kit.get_mat("leather_dark")
	_limbs(m, Kit.get_mat("yew_sap"), Kit.get_mat("yew_heart"), [Vector3(0, 0, 0), Vector3(0.006, 0.2, 0), Vector3(0.05, 0.48, 0), Vector3(0.125, 0.74, 0), Vector3(0.165, 0.9, 0)], [0.0185, 0.0095], [0.023, 0.0115])
	_grip(m, hide, Kit.get_mat("sinew"), -0.085, 0.085, 0.0245, 8, 0.92, 0.04)
	for s: float in [1.0, -1.0]:
		_binding(m, Vector3(0.0035, s * 0.102, 0), Vector3(0.02, s, 0), 0.0218, 0.030)
		_binding(m, Vector3(0.024, s * 0.335, 0), Vector3(0.14, s, 0), 0.0182, 0.014)
		_binding(m, Vector3(0.0545, s * 0.49, 0), Vector3(0.24, s, 0), 0.0168, 0.036)
		_binding(m, Vector3(0.119, s * 0.71, 0), Vector3(0.27, s, 0), 0.0140, 0.030)
		# horn nocks that curl forward, away from the archer
		_tine(m, [Vector3(0.152, s * 0.850, 0), Vector3(0.172, s * 0.920, 0), Vector3(0.162, s * 0.982, 0), Vector3(0.122, s * 1.018, 0), Vector3(0.090, s * 1.016, 0)], 0.0145, 3)
		_binding(m, Vector3(0.1555, s * 0.860, 0), Vector3(0.28, s, 0), 0.0138, 0.026)
	# a tine as the arrow rest, lashed above the grip
	_tine(m, [Vector3(0.0, 0.108, 0.016), Vector3(-0.010, 0.124, 0.034), Vector3(-0.018, 0.142, 0.048), Vector3(-0.020, 0.162, 0.054)], 0.0078, 1)
	_string(m, [Vector3(0.172, -0.935, 0), Vector3(0.1845, -0.90, 0), Vector3(0.1845, 0, 0), Vector3(0.1845, 0.90, 0), Vector3(0.172, 0.935, 0)])
	_feather(m, Vector3(0.0, -0.118, 0.024), 0.17, 0.10)
	_feather(m, Vector3(-0.004, -0.118, 0.022), 0.13, -0.22)
	return _root("hartshorn_longbow", m, Vector3(0.16, 0.98, 0))


## A horn bow of the eastern kind: horn, wood and sinew glued in one, set-back grip, tips flicked forward.
static func hartshorn_shortbow() -> Node3D:
	var m := Mesh_.new()
	_limbs(m, Kit.get_mat("yew_sap"), Kit.get_mat("yew_heart"), [Vector3(0.012, 0, 0), Vector3(-0.012, 0.12, 0), Vector3(0.028, 0.29, 0), Vector3(0.112, 0.45, 0), Vector3(0.128, 0.55, 0), Vector3(0.095, 0.63, 0)], [0.0225, 0.0125], [0.024, 0.0125])
	_grip(m, Kit.get_mat("leather_warm"), Kit.get_mat("leather_dark"), -0.075, 0.075, 0.0262, 7, 0.92, 0.04)
	for s: float in [1.0, -1.0]:
		_binding(m, Vector3(-0.006, s * 0.095, 0), Vector3(-0.12, s, 0), 0.0245, 0.032)
		_binding(m, Vector3(0.032, s * 0.29, 0), Vector3(0.42, s, 0), 0.0215, 0.032)
		_binding(m, Vector3(0.1125, s * 0.44, 0), Vector3(0.40, s, 0), 0.0180, 0.026)
		# plates of horn along the back of the limbs, pinned
		_round_bar(m, Kit.get_mat("antler"), [Vector3(-0.024, s * 0.125, 0), Vector3(-0.012, s * 0.200, 0), Vector3(0.012, s * 0.262, 0)], [0.0035, 0.0068, 0.0035], [0.012, 0.0165, 0.010], 7, 0.7, 14)
		for q: Vector2 in [Vector2(-0.0255, 0.15), Vector2(-0.0175, 0.20), Vector2(-0.0005, 0.243)]:
			_nail(m, Kit.get_mat("horn_dark"), Vector3(q.x, s * q.y, 0), Vector3(-1, s * 0.25, 0), 0.0034, 0.5)
		_tine(m, [Vector3(0.108, s * 0.605, 0), Vector3(0.080, s * 0.665, 0), Vector3(0.034, s * 0.700, 0), Vector3(-0.012, s * 0.705, 0), Vector3(-0.046, s * 0.690, 0)], 0.0158, 3)
		_binding(m, Vector3(0.104, s * 0.612, 0), Vector3(-0.42, s, 0), 0.0152, 0.024)
	_string(m, [Vector3(0.080, -0.672, 0), Vector3(0.1485, -0.55, 0), Vector3(0.1485, 0, 0), Vector3(0.1485, 0.55, 0), Vector3(0.080, 0.672, 0)])
	_feather(m, Vector3(-0.004, -0.112, 0.026), 0.15, -0.20)
	return _root("hartshorn_shortbow", m, Vector3(0.06, 0.68, 0))


static func hartshorn_spear() -> Node3D:
	var m := Mesh_.new()
	var steel = Kit.get_mat("cold_steel")
	var dark = Kit.get_mat("dark_steel")
	var inlay = Kit.get_mat("inlay")
	_fine_haft(m, Kit.get_mat("yew_heart"), -0.70, 0.95, 0.0162)
	_grip(m, Kit.get_mat("leather_dark"), Kit.get_mat("sinew"), -0.14, 0.16, 0.0192, 13, 0.94, 0.0)
	_binding(m, Vector3(0, -0.148, 0), Vector3.UP, 0.0186, 0.014)
	_binding(m, Vector3(0, 0.168, 0), Vector3.UP, 0.0186, 0.014)
	_tine(m, [Vector3(0, -0.665, 0), Vector3(0.001, -0.72, 0), Vector3(0.0, -0.78, 0), Vector3(-0.004, -0.84, 0)], 0.0225, 3)
	_binding(m, Vector3(0, -0.655, 0), Vector3.UP, 0.0205, 0.030)
	# an eight-sided socket with moulded mouth and neck, then a long leaf blade with a raised spine
	m.lathe(steel, Transform3D.IDENTITY, [[0.0225, 0.868], [0.0265, 0.870], [0.0275, 0.876], [0.0265, 0.882], [0.0238, 0.885]], 24, true, true)
	m.lathe(steel, Transform3D(Basis(Vector3.UP, PI / 8.0), Vector3.ZERO), [[0.0245, 0.884], [0.0235, 0.92], [0.0190, 1.02], [0.0150, 1.075]], 8, false, true)
	for y: float in [0.905, 0.914]:
		_round_ring(m, inlay, Vector3(0, y, 0), 0.0238, 0.0014)
	m.lathe(steel, Transform3D.IDENTITY, [[0.0150, 1.066], [0.0185, 1.070], [0.0190, 1.077], [0.0170, 1.083], [0.0190, 1.089], [0.0185, 1.096], [0.0125, 1.102]], 20, true, true)
	for z: float in [1.0, -1.0]:
		_nail(m, dark, Vector3(0, 0.945, z * 0.0205), Vector3(0, 0, z), 0.0062)
	_fine_blade(m, steel, Kit.get_mat("honed_edge"), [[1.092, -0.0125, 0.0125, 0.0100, 0.003, 0.003, 0.0], [1.115, -0.0230, 0.0230, 0.0082, 0.007, 0.007, -0.45], [1.155, -0.0365, 0.0365, 0.0068, 0.0095, 0.0095, -0.75], [1.20, -0.0385, 0.0385, 0.0064, 0.0100, 0.0100, -0.8],
			[1.28, -0.0325, 0.0325, 0.0060, 0.0095, 0.0095, -0.8], [1.37, -0.0215, 0.0215, 0.0053, 0.0075, 0.0075, -0.7], [1.44, -0.0110, 0.0110, 0.0040, 0.0045, 0.0045, -0.5], [1.475, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]])
	for s: float in [-1.0, 1.0]:
		_inlay(m, inlay, [Vector2(s * 0.0065, 1.135), Vector2(s * 0.0135, 1.165), Vector2(s * 0.0140, 1.20), Vector2(s * 0.0110, 1.25), Vector2(s * 0.0060, 1.32)], 0.0015, 0.0112)
		# tines lashed on as the wings
		_tine(m, [Vector3(s * 0.004, 0.795, 0), Vector3(s * 0.055, 0.806, 0), Vector3(s * 0.100, 0.846, 0), Vector3(s * 0.112, 0.905, 0), Vector3(s * 0.100, 0.945, 0)], 0.0145, 2)
		_tine(m, [Vector3(s * 0.060, 0.812, 0), Vector3(s * 0.084, 0.797, 0), Vector3(s * 0.110, 0.794, 0), Vector3(s * 0.126, 0.802, 0)], 0.0088, 0)
	_binding(m, Vector3(0, 0.812, 0), Vector3.UP, 0.0245, 0.026, "sinew", 0.0026)
	_binding(m, Vector3(0, 0.780, 0), Vector3.UP, 0.0245, 0.026, "sinew", 0.0026)
	for s: float in [-1.0, 1.0]:
		m.rod(Kit.get_mat("sinew"), Vector3(-0.022 * s, 0.772, 0.0225), Vector3(0.022 * s, 0.822, 0.0225), 0.0026, 0.0026, 6)
	_binding(m, Vector3(0, 0.70, 0), Vector3.UP, 0.0185, 0.020)
	_feather(m, Vector3(0.012, 0.692, 0.016), 0.18, 0.22)
	_feather(m, Vector3(-0.010, 0.692, 0.018), 0.14, -0.26)
	return _root("hartshorn_spear", m, Vector3(0, 1.475, 0))


# --- Assassin --------------------------------------------------------------------------------------------

## A crescent of blackened iron for a guard: `tips` rise toward the blade.
static func _horned_guard(m, mat, y: float, half: float, rise: float, k: float) -> void:
	for s: float in [-1.0, 1.0]:
		_round_bar(m, mat, [Vector3(0, y, 0), Vector3(s * half * 0.45, y + rise * 0.06, 0), Vector3(s * half * 0.85, y + rise * 0.42, 0), Vector3(s * half, y + rise, 0)], [0.0100 * k, 0.0088 * k, 0.0062 * k, 0.0008], [0.0150 * k, 0.0115 * k, 0.0075 * k, 0.0010], 7, 0.75, 14)
		_round_bar(m, Kit.get_mat("worn_edge"), [Vector3(s * half * 0.36, y + rise * 0.045, 0), Vector3(s * half * 0.40, y + rise * 0.052, 0)], [0.0097 * k, 0.0096 * k], [0.0131 * k, 0.0129 * k], 1, 0.75, 14)
	_round_bar(m, mat, [Vector3(0, y - 0.012 * k, 0), Vector3(0, y - 0.008 * k, 0), Vector3(0, y + 0.008 * k, 0), Vector3(0, y + 0.013 * k, 0)], [0.0135 * k, 0.0165 * k, 0.0165 * k, 0.0140 * k], [0.0135 * k, 0.0165 * k, 0.0165 * k, 0.0125 * k], 2, 0.45, 18)


static func sootsteel_dagger() -> Node3D:
	var m := Mesh_.new()
	var soot = Kit.get_mat("soot_steel")
	var inlay = Kit.get_mat("inlay")
	_whip(m, Kit.get_mat("cord_black"), Transform3D(Basis.from_scale(Vector3(1, 1, 0.82)), Vector3.ZERO), -0.060, 0.044, 0.0142, 0.0026)
	m.lathe(Kit.get_mat("cord_black"), Transform3D(Basis.from_scale(Vector3(1, 1, 0.82)), Vector3.ZERO), [[0.013, -0.062], [0.0145, -0.01], [0.013, 0.046]], 14, true, true)
	# a ring to draw it by
	_twist_ring(m, soot, Vector3(0, -0.096, 0), 0.0205, 0.0062)
	_collar(m, soot, -0.066, 0.0165, 0.016, 0.85)
	_horned_guard(m, soot, 0.058, 0.060, 0.038, 1.0)
	_fine_blade(m, soot, Kit.get_mat("honed_edge"), [[0.066, -0.0195, 0.0195, 0.0062, 0.0055, 0.0055, 0.55], [0.12, -0.0205, 0.0205, 0.0061, 0.0060, 0.0060, 0.6], [0.19, -0.0192, 0.0192, 0.0058, 0.0060, 0.0060, 0.6], [0.245, -0.0170, 0.0170, 0.0055, 0.0062, 0.0062, 0.4],
			[0.275, -0.0152, 0.0152, 0.0053, 0.0065, 0.0065, -0.2], [0.34, -0.0098, 0.0098, 0.0045, 0.0046, 0.0046, -0.35], [0.39, -0.0044, 0.0044, 0.0030, 0.0021, 0.0021, -0.2], [0.415, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]])
	_marks(m, inlay, "VXV", 0.115, 0.019, 0.0050, 0.0013, 0.0040)
	return _root("sootsteel_dagger", m, Vector3(0, 0.415, 0))


static func sootsteel_hooked_knife() -> Node3D:
	var m := Mesh_.new()
	var soot = Kit.get_mat("soot_steel")
	_whip(m, Kit.get_mat("cord_black"), Transform3D(Basis.from_scale(Vector3(1.05, 1, 0.80)), Vector3.ZERO), -0.058, 0.040, 0.0150, 0.0027)
	m.lathe(Kit.get_mat("cord_black"), Transform3D(Basis.from_scale(Vector3(1.05, 1, 0.80)), Vector3.ZERO), [[0.0135, -0.060], [0.0152, -0.01], [0.0135, 0.042]], 14, true, true)
	_twist_ring(m, soot, Vector3(-0.003, -0.096, 0), 0.0215, 0.0066)
	_collar(m, soot, -0.065, 0.0175, 0.016, 0.85)
	_round_bar(m, soot, [Vector3(-0.034, 0.047, 0), Vector3(-0.020, 0.053, 0), Vector3(0.0, 0.056, 0), Vector3(0.030, 0.056, 0), Vector3(0.050, 0.046, 0), Vector3(0.056, 0.036, 0)], [0.0015, 0.0075, 0.0098, 0.0088, 0.0060, 0.0010], [0.0025, 0.0110, 0.0155, 0.0125, 0.0075, 0.0015], 5, 0.75, 14)
	_collar(m, soot, 0.045, 0.0165, 0.008, 0.85)
	# the blade bends forward like a claw: sharp inside the curve (+X), a hollow along the back
	var spine := _curve([Vector3(-0.001, 0.060, 0), Vector3(-0.004, 0.115, 0), Vector3(-0.001, 0.170, 0), Vector3(0.014, 0.224, 0), Vector3(0.042, 0.266, 0), Vector3(0.078, 0.290, 0), Vector3(0.120, 0.292, 0)], 6)
	var half := [0.0150, 0.0195, 0.0212, 0.0208, 0.0178, 0.0112, 0.0]
	var prev: Array = []
	for i in spine.size():
		var t := i / 6.0
		var hw := lerpf(half[int(t)], half[mini(int(t) + 1, 6)], t - int(t))
		var tan: Vector3 = (spine[mini(i + 1, spine.size() - 1)] - spine[maxi(i - 1, 0)]).normalized()
		var n := Vector3(tan.y, -tan.x, 0) * hw
		var up := Vector3(0, 0, lerpf(0.0064, 0.0010, i / float(spine.size() - 1)))
		var g := 0.26 * sqrt(clampf(minf(i - 3.0, 30.0 - i) / 7.0, 0.02, 1.0))   # the hollow narrows to both ends
		var row := [spine[i] - n, spine[i] - n * 0.93 + up * 0.75, spine[i] - n * 0.72 + up, spine[i] - n * (0.40 + g) + up * 0.70, spine[i] - n * 0.40 + up * 0.58, spine[i] - n * (0.40 - g) + up * 0.70, spine[i] + up, spine[i] + n * 0.30 + up * 0.92, spine[i] + n]
		if prev.size() > 0:
			var mid: Vector3 = (prev[0] + prev[8] + row[0] + row[8]) * 0.25
			for f: Vector3 in [Vector3.ONE, Vector3(1, 1, -1)]:
				for k in 8:
					var mat = Kit.get_mat("honed_edge") if k == 7 else (Kit.get_mat("venom_stain") if k in [3, 4] and i > 3 and i < 30 else soot)
					m.quad(mat, prev[k] * f, prev[k + 1] * f, row[k + 1] * f, row[k] * f, mid)
		prev = row
	return _root("sootsteel_hooked_knife", m, Vector3(0.06, 0.29, 0), true)


## A short falchion: one edge, a straight back clipped to the point, file work along the spine.
static func sootsteel_shortsword() -> Node3D:
	var m := Mesh_.new()
	var soot = Kit.get_mat("soot_steel")
	var inlay = Kit.get_mat("inlay")
	_whip(m, Kit.get_mat("cord_black"), Transform3D(Basis.from_scale(Vector3(1.06, 1, 0.78)), Vector3.ZERO), -0.088, 0.070, 0.0158, 0.0027)
	m.lathe(Kit.get_mat("cord_black"), Transform3D(Basis.from_scale(Vector3(1.06, 1, 0.78)), Vector3.ZERO), [[0.0145, -0.090], [0.0162, -0.01], [0.0145, 0.072]], 14, true, true)
	_collar(m, soot, 0.073, 0.0178, 0.010, 0.82)
	# a faceted pommel with a peened button
	m.lathe(soot, Transform3D(Basis.from_scale(Vector3(1.22, 1, 0.86)) * Basis(Vector3.UP, PI / 8.0), Vector3(0, -0.110, 0)), [[0.0, -0.030], [0.0055, -0.029], [0.0060, -0.024], [0.0125, -0.021], [0.0225, -0.009], [0.0225, 0.006], [0.0160, 0.017], [0.0165, 0.022]], 8, false, true)
	_round_ring(m, inlay, Vector3(0, -0.090, 0), 0.0172, 0.0013, 0.82)
	_horned_guard(m, soot, 0.090, 0.066, 0.040, 1.12)
	_fine_blade(m, soot, Kit.get_mat("honed_edge"), [[0.100, -0.0185, 0.0225, 0.0072, 0.003, 0.008, 0.55], [0.22, -0.0185, 0.0232, 0.0070, 0.003, 0.0085, 0.6], [0.38, -0.0185, 0.0248, 0.0067, 0.003, 0.0095, 0.6], [0.51, -0.0185, 0.0275, 0.0063, 0.003, 0.0110, 0.5],
			[0.565, -0.0175, 0.0285, 0.0060, 0.003, 0.0120, 0.0], [0.61, -0.0105, 0.0275, 0.0054, 0.004, 0.0120, 0.0], [0.67, 0.0015, 0.0235, 0.0042, 0.005, 0.0100, 0.0], [0.715, 0.0110, 0.0185, 0.0026, 0.003, 0.0040, 0.0], [0.735, 0.0165, 0.0165, 0.0, 0.0, 0.0, 0.0]], 6, 9)
	# file work on the spine near the guard: pairs of nicks filled with silver
	for i in 7:
		m.box(inlay if i % 2 else soot, Vector3(-0.0182, 0.125 + i * 0.0105, 0), Vector3(0.0032, 0.0045, 0.0088 if i % 2 else 0.0115))
	_marks(m, inlay, "X O X", 0.175, 0.026, 0.0052, 0.0014, 0.0046)
	return _root("sootsteel_shortsword", m, Vector3(0.0165, 0.735, 0), true)
