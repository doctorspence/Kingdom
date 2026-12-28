extends RefCounted
## Tier 2 weapons: three for each of the Martial's four paths (owner, 2026-12-28).
## 12th-century, low fantasy, but the showpieces of the time (owner: "make the weapons more 12th century
## medieval", then "you can make them more cool"). Every feature is one that century had. Inlay marks spell nothing.
##   Knight     "Unsworn"     wheel pommels, marks inlaid in the blade; a kite shield with iron rays, its device scraped off
##   Barbarian  "Reaver's"    broad and bearded axes with silver plaits, a siege maul caged in iron
##   Archer     "Hartshorn"   yew bow with curling horn tips, an eastern horn bow, a winged spear with a torn pennon
##   Assassin   "Blackened"   crescent-hilted dagger, billhook and inlaid seax, darkened over a flame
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
	out.append(_entry("unsworn_longsword", "Unsworn Sword", "Swords", "subclass_knight", MAIN, Vector2i(1, 3), 3.4, 210,
			"weapon_steel_sword", 37.0, {"poise_damage": 15.0, "block_reduction": 0.7, "scaling_strength": 0.6, "scaling_agility": 0.5, "impact": 1.05},
			"There were arms cut in the pommel once. A file took care of that."))
	var sh := _entry("unsworn_shield", "Unsworn Kite Shield", "Shields", "subclass_knight", OFF, Vector2i(2, 3), 6.8, 210, "shield_steel", 0.0,
			{"stamina_per_damage": 0.37}, "Someone scraped the device off with a knife, and took their time.")
	sh.kind = "shield"
	out.append(sh)
	out.append(_entry("unsworn_greatsword", "Unsworn War Sword", "TwoHandedSwords", "subclass_knight", TWO, Vector2i(1, 4), 7.0, 260,
			"weapon_steel_2h_sword", 40.0, {"poise_damage": 23.0, "block_reduction": 0.7, "scaling_strength": 0.7, "scaling_agility": 0.4},
			"Made to be carried behind a lord. It has not been behind anyone in years."))
	# --- Barbarian (the Warrior path)
	out.append(_entry("reaver_greataxe", "Reaver's Broad Axe", "Axes", "subclass_warrior", TWO, Vector2i(1, 4), 9.0, 270,
			"weapon_executioners_axe", 43.0, {"poise_damage": 26.0, "status_amount": 16.0},
			"A thin blade on a long haft. It goes through a horse if it has to."))
	out.append(_entry("reaver_axe", "Reaver's Bearded Axe", "Axes", "subclass_warrior", MAIN, Vector2i(1, 3), 4.6, 200,
			"weapon_woodcutters_axe", 32.0, {"poise_damage": 17.0, "status_amount": 16.0, "scaling_strength": 0.8},
			"The beard is for pulling shields down. The rest is for what is behind them."))
	out.append(_entry("reaver_maul", "Reaver's Maul", "Mauls", "subclass_warrior", TWO, Vector2i(1, 4), 11.0, 270,
			"weapon_executioners_axe", 41.0, {"poise_damage": 36.0, "status": 0, "status_amount": 0.0, "armor_pierce": 0.35,
			"scaling_strength": 1.0, "scaling_agility": 0.0, "tempo": 0.92, "impact": 1.35, "tracking": 0.6},
			"Made for driving stakes. Mail does not help much against it."))
	# --- Archer (the Ranger path)
	out.append(_entry("hartshorn_longbow", "Hartshorn Longbow", "Bows", "subclass_ranger", TWO, Vector2i(2, 4), 2.0, 220,
			"weapon_steel_bow", 23.0, {"poise_damage": 11.0, "crit_chance": 0.08, "scaling_strength": 0.2, "tempo": 0.94},
			"Yew for the pull, horn for the tips, and patience for the rest."))
	out.append(_entry("hartshorn_shortbow", "Hartshorn Shortbow", "Bows", "subclass_ranger", TWO, Vector2i(2, 3), 1.8, 200,
			"weapon_steel_bow", 18.0, {"poise_damage": 7.0, "crit_chance": 0.1, "scaling_strength": 0.0, "scaling_agility": 0.9, "tempo": 1.18},
			"Two arrows gone before the first one is noticed."))
	out.append(_entry("hartshorn_spear", "Hartshorn Spear", "Spears", "subclass_ranger", MAIN, Vector2i(1, 4), 3.4, 190,
			"weapon_boar_spear", 29.0, {"poise_damage": 13.0},
			"The lugs stop whatever is on the end of it from coming any closer."))
	# --- Assassin (the Rogue path)
	out.append(_entry("sootsteel_dagger", "Blackened Dagger", "Daggers", "subclass_rogue", MAIN, Vector2i(1, 2), 1.1, 170,
			"weapon_steel_dagger", 20.0, {"crit_chance": 0.15, "poise_damage": 7.0},
			"Blackened over a candle, so nothing glints but the part that matters."))
	out.append(_entry("sootsteel_hooked_knife", "Blackened Billhook", "Daggers", "subclass_rogue", MAIN, Vector2i(1, 2), 1.0, 170,
			"weapon_steel_dagger", 17.0, {"crit_chance": 0.1, "poise_damage": 5.0, "status": 2, "status_amount": 14.0},
			"It cut hedges once. What is dried on it now is not sap."))
	out.append(_entry("sootsteel_shortsword", "Blackened Seax", "Swords", "subclass_rogue", MAIN, Vector2i(1, 3), 2.4, 190,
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

## A blade with a separately colored ground edge. Stations up the blade: [y, left x, right x,
## half thickness, bevel width left, bevel width right, fuller depth 0-1]. Ends in a point when left == right.
static func _blade(m, core, edge, st: Array) -> void:
	for i in st.size() - 1:
		var a := _section(st[i])
		var b := _section(st[i + 1])
		var ins: Vector3 = (a[2] + b[2]) * 0.5
		ins.z = 0.0
		for z: float in [1.0, -1.0]:
			var f := Vector3(1, 1, z)
			for k in 4:
				m.quad(edge if k == 0 or k == 3 else core, a[k] * f, a[k + 1] * f, b[k + 1] * f, b[k] * f, ins)
	var base := _section(st[0])
	var ring := PackedVector3Array()
	for p in base:
		ring.append(p)
	for k in [3, 2, 1]:
		ring.append(base[k] * Vector3(1, 1, -1))
	m._cap(core, ring, base[2] * Vector3(1, 1, 0) + Vector3.UP * 0.05)


static func _section(s: Array) -> Array:
	var y: float = s[0]
	var l: float = s[1]
	var r: float = s[2]
	var t: float = s[3]
	var w := r - l
	var bl: float = minf(s[4], w * 0.5)
	var br: float = minf(s[5], w * 0.5)
	return [Vector3(l, y, 0), Vector3(l + bl, y, t), Vector3((l + bl + r - br) * 0.5, y, t * (1.0 - float(s[6]))), Vector3(r - br, y, t), Vector3(r, y, 0)]


## A bar along points in the XY plane, rectangular with cut corners: half width in the plane, half depth in Z.
static func _bar(m, mat, pts: Array, hw: Array, hz: Array) -> void:
	var rings: Array = []
	for i in pts.size():
		var tan: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var n := Vector3(tan.y, -tan.x, 0)
		var a: float = hw[i]
		var b: float = hz[i]
		var ring := PackedVector3Array()
		for c: Vector2 in [Vector2(1, 0.5), Vector2(0.5, 1), Vector2(-0.5, 1), Vector2(-1, 0.5), Vector2(-1, -0.5), Vector2(-0.5, -1), Vector2(0.5, -1), Vector2(1, -0.5)]:
			ring.append(pts[i] + n * a * c.x + Vector3(0, 0, b * c.y))
		rings.append(ring)
	m.loft(mat, rings, false, true, true)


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


static func _taper(n: int, a: float, b: float, c := -1.0) -> Array:
	var out: Array = []
	for i in n:
		var t := float(i) / (n - 1)
		if c < 0.0:
			out.append(lerpf(a, b, t))
		else:
			out.append(lerpf(a, b, t * 2.0) if t < 0.5 else lerpf(b, c, t * 2.0 - 1.0))
	return out


## Wrapped grip: strips wound round it as raised slanted turns, on an oval handle.
static func _wrap(m, mat, y0: float, y1: float, r: float, turns: int, flat := 0.8) -> void:
	var rings: Array = []
	var n := 10
	var steps := turns * 4
	for i in range(steps + 1):
		var y := lerpf(y0, y1, float(i) / steps)
		var bump: float = [0.90, 1.04, 1.07, 1.0][i % 4]
		var ring := PackedVector3Array()
		for k in n:
			var a := TAU * k / n
			ring.append(Vector3(cos(a) * r * bump, y + sin(a) * r * 0.25, sin(a) * r * bump * flat))
		rings.append(ring)
	m.loft(mat, rings, false, true, true)


static func _band(m, mat, y: float, r: float, h: float, seg := 10) -> void:
	m.lathe(mat, Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), [[r * 0.8, -h * 0.5], [r, -h * 0.38], [r * 1.05, 0.0], [r, h * 0.38], [r * 0.8, h * 0.5]], seg, false, true)


## An axe bit from the eye (u = 0) to the edge (u = 1). top / bottom: three points each of a bent line
## from the haft to the horn; `bow` how far the edge bulges. The last part is the bright ground edge.
static func _bit(m, core, edge, top: Array, bottom: Array, bow: float, thick: float, bevel := 0.8, nicks := []) -> void:
	var us: Array = [0.0, 0.2, 0.4, 0.6, bevel, 1.0]
	var nv := 12
	var grid: Array = []
	for u: float in us:
		var lo := _bez(bottom, u)
		var hi := _bez(top, u)
		var row: Array = []
		var th := lerpf(thick, thick * 0.32, pow(u / bevel, 0.7)) if u < 1.0 else 0.0
		for j in range(nv + 1):
			var v := float(j) / nv
			var p := lo.lerp(hi, v)
			p.x += bow * 4.0 * v * (1.0 - v) * u * u
			if u == 1.0 and j in nicks:
				p.x -= 0.012
			row.append(Vector3(p.x, p.y, th * (0.55 + 0.45 * sin(PI * clampf(v, 0.08, 0.92)))))
		grid.append(row)
	for i in us.size() - 1:
		var mat = edge if i == us.size() - 2 else core
		for j in nv:
			for z: float in [1.0, -1.0]:
				var f := Vector3(1, 1, z)
				var a: Vector3 = grid[i][j]
				var b: Vector3 = grid[i + 1][j]
				var c: Vector3 = grid[i + 1][j + 1]
				var d: Vector3 = grid[i][j + 1]
				m.quad(mat, a * f, b * f, c * f, d * f, (a + c) * 0.5 * Vector3(1, 1, 0))
		var mid: Vector3 = (grid[i][nv / 2] + grid[i + 1][nv / 2]) * 0.5 * Vector3(1, 1, 0)
		for j in [0, nv]:
			var a2: Vector3 = grid[i][j]
			var b2: Vector3 = grid[i + 1][j]
			m.quad(mat, a2, b2, b2 * Vector3(1, 1, -1), a2 * Vector3(1, 1, -1), mid)


static func _bez(p: Array, t: float) -> Vector2:
	return (p[0] as Vector2).lerp(p[1], t).lerp((p[1] as Vector2).lerp(p[2], t), t)


## A wooden haft with a slight swell at the foot, so it doesn't leave the hand.
static func _haft(m, mat, y0: float, y1: float, r: float) -> void:
	m.lathe(mat, Transform3D(Basis.from_scale(Vector3(1.12, 1, 0.92)), Vector3.ZERO), [[r * 0.9, y0], [r * 1.25, y0 + 0.015], [r * 1.2, y0 + 0.05], [r, y0 + 0.12],
			[r * 0.97, lerpf(y0, y1, 0.5)], [r * 1.04, y1 - 0.02], [r * 0.95, y1]], 10, true, true)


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


# --- Knight ---------------------------------------------------------------------------------------

## A wheel pommel facing the viewer: a thick disc with a raised middle, ringed with inlay.
static func _wheel_pommel(m, mat, inlay, y: float, r: float, half: float) -> void:
	for s: float in [1.0, -1.0]:
		var xf := Transform3D(Basis(Vector3.RIGHT, s * PI * 0.5), Vector3(0, y, 0))
		m.lathe(mat, xf, [[r, 0.0], [r, half * 0.55], [r * 0.86, half * 0.8], [r * 0.62, half * 0.8], [r * 0.56, half * 1.25], [0.0, half * 1.3]], 20, false, false)
		m.lathe(inlay, xf, [[r * 0.80, half * 0.7], [r * 0.79, half * 0.87], [r * 0.69, half * 0.87], [r * 0.68, half * 0.7]], 20, false, false)
	m.box(mat, Vector3(0, y - r, 0), Vector3(r * 0.32, r * 0.22, half * 0.8))


## A cross that sweeps toward the blade and widens at the ends.
static func _swept_cross(m, mat, y: float, half: float, rise: float, h: float, d: float) -> void:
	var pts := _curve([Vector3(-half, y + rise, 0), Vector3(-half * 0.55, y + rise * 0.22, 0), Vector3(0, y, 0), Vector3(half * 0.55, y + rise * 0.22, 0), Vector3(half, y + rise, 0)], 4)
	var hw: Array = []
	var hz: Array = []
	for i in pts.size():
		var t := absf(float(i) / (pts.size() - 1) * 2.0 - 1.0)
		hw.append(h * (1.25 - 0.75 * t if t < 0.6 else 0.8 + (t - 0.6) * 2.0))
		hz.append(d * (1.2 - 0.6 * t))
	_bar(m, mat, pts, hw, hz)
	m.frustum(mat, Vector3(0, y + h * 1.3, 0), Vector2(h * 5.2, d * 2.1), Vector2(h * 3.0, d * 1.5), h * 1.6)


## A knightly blade of the time: broad and flat, one long fuller, drawn in to a real point.
static func _knight_blade(m, core, edge, y0: float, length: float, w: float, t: float) -> void:
	var st: Array = []
	for u: float in [0.0, 0.25, 0.5, 0.66, 0.74, 0.86]:
		var hw := w * (1.0 - 0.36 * u)
		st.append([y0 + length * u, -hw, hw, t * (1.0 - 0.3 * u), hw * 0.3, hw * 0.3, 0.6 if u < 0.65 else (0.35 if u < 0.7 else -0.1)])
	for q: Array in [[0.925, 0.56], [0.965, 0.35], [0.988, 0.15]]:
		st.append([y0 + length * q[0], -w * q[1], w * q[1], t * 0.75 * sqrt(q[1]), w * q[1] * 0.4, w * q[1] * 0.4, -0.1])
	st.append([y0 + length, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	_blade(m, core, edge, st)


static func unsworn_longsword() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("dark_steel")
	var inlay = Kit.get_mat("inlay")
	_wrap(m, Kit.get_mat("leather_dark"), -0.07, 0.062, 0.0185, 7, 0.74)
	for y: float in [-0.062, 0.056]:
		_band(m, inlay, y, 0.0192, 0.007)
	_wheel_pommel(m, iron, inlay, -0.108, 0.041, 0.0165)
	_swept_cross(m, iron, 0.072, 0.125, 0.024, 0.0105, 0.0135)
	_knight_blade(m, Kit.get_mat("cold_steel"), Kit.get_mat("honed_edge"), 0.084, 0.82, 0.035, 0.0065)
	_marks(m, inlay, "+NXO V+", 0.185, 0.034, 0.0115, 0.0030, 0.0049)
	return _root("unsworn_longsword", m, Vector3(0, 0.904, 0))


static func unsworn_greatsword() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("dark_steel")
	var inlay = Kit.get_mat("inlay")
	var hide = Kit.get_mat("leather_dark")
	_wrap(m, hide, -0.205, -0.055, 0.0185, 7, 0.76)
	_wrap(m, hide, -0.045, 0.110, 0.0205, 7, 0.76)
	for y: float in [-0.198, -0.05, 0.106]:
		_band(m, inlay, y, 0.022, 0.009)
	_wheel_pommel(m, iron, inlay, -0.25, 0.051, 0.0195)
	_swept_cross(m, iron, 0.122, 0.165, 0.034, 0.0125, 0.016)
	_knight_blade(m, Kit.get_mat("cold_steel"), Kit.get_mat("honed_edge"), 0.136, 1.06, 0.0415, 0.0075)
	# the leather rain guard over the root of the blade, cut to a point
	for z: float in [1.0, -1.0]:
		var a := Vector3(-0.030, 0.142, z * 0.0105)
		var b := Vector3(0.030, 0.142, z * 0.0105)
		var c := Vector3(0.026, 0.205, z * 0.0092)
		var d := Vector3(-0.026, 0.205, z * 0.0092)
		var tip := Vector3(0, 0.258, z * 0.0085)
		m.quad(hide, a, b, c, d, Vector3(0, 0.18, 0))
		m.tri(hide, d, c, tip, Vector3(0, 0.18, 0))
		for e: Array in [[a, d], [b, c], [c, tip], [d, tip]]:
			m.rod(hide, e[0], e[1], 0.0022, 0.0022, 5)
	_marks(m, inlay, "+OSO IXV+", 0.305, 0.043, 0.0145, 0.0036, 0.0057)
	return _root("unsworn_greatsword", m, Vector3(0, 1.196, 0))


## Half widths of the kite shield from its round top to its foot (y, half width).
const SHIELD_ROWS := [[0.345, 0.02], [0.34, 0.08], [0.322, 0.142], [0.288, 0.195], [0.235, 0.235], [0.16, 0.262], [0.07, 0.268], [-0.03, 0.252],
		[-0.15, 0.215], [-0.28, 0.163], [-0.41, 0.105], [-0.52, 0.053], [-0.585, 0.02], [-0.60, 0.004]]
## Held slanted, foot down past the elbow, as the straps of a kite shield let you.
const SHIELD_SLANT := -0.9


static func _swell(x: float, _y: float) -> float:
	return 0.058 - x * x * 1.45


static func _shield_half(y: float) -> float:
	for j in SHIELD_ROWS.size() - 1:
		if y <= SHIELD_ROWS[j][0] and y >= SHIELD_ROWS[j + 1][0]:
			return lerpf(SHIELD_ROWS[j][1], SHIELD_ROWS[j + 1][1], (SHIELD_ROWS[j][0] - y) / (SHIELD_ROWS[j][0] - SHIELD_ROWS[j + 1][0]))
	return 0.0


## Shield design frame (x right, y up, z out of the face) to the held frame.
static func shield_frame() -> Transform3D:
	var zb := W.SHIELD_BASIS * Basis(Vector3.BACK, SHIELD_SLANT)
	return Transform3D(zb, zb * Vector3(0, 0, 0.075))


## A strap of iron lying on the face of the shield along `pts`.
static func _face_strap(m, mat, xf: Transform3D, pts: Array, hw: Array, high := 0.007) -> void:
	var rings: Array = []
	for i in pts.size():
		var p: Vector2 = pts[i]
		var tan: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var n := Vector2(-tan.y, tan.x) * float(hw[i])
		var ring := PackedVector3Array()
		for c: Vector2 in [Vector2(-1, -0.004), Vector2(-0.8, high * 0.75), Vector2(0, high), Vector2(0.8, high * 0.75), Vector2(1, -0.004)]:
			var q := p + n * c.x
			ring.append(xf * Vector3(q.x, q.y, _swell(q.x, q.y) + c.y))
		rings.append(ring)
	m.loft(mat, rings, false, true, true)


static func unsworn_shield() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	var wood = Kit.get_mat("wood_dark")
	var bare = Kit.get_mat("wood_scraped")
	var fields := [Kit.get_mat("shield_field"), Kit.get_mat("shield_field_pale")]
	var xf := shield_frame()
	var cols := 12
	var front: Array = []
	var back: Array = []
	for r: Array in SHIELD_ROWS:
		var fr: Array = []
		var bk: Array = []
		for i in range(cols + 1):
			var x: float = r[1] * (2.0 * i / cols - 1.0)
			fr.append(xf * Vector3(x, r[0], _swell(x, r[0])))
			bk.append(xf * Vector3(x, r[0], _swell(x, r[0]) - 0.014))
		front.append(fr)
		back.append(bk)
	for j in front.size() - 1:
		for i in cols:
			var ins: Vector3 = (front[j][i] + back[j + 1][i + 1]) * 0.5
			m.quad(fields[1 if i >= cols / 2 else 0], front[j][i], front[j][i + 1], front[j + 1][i + 1], front[j + 1][i], ins)
			m.quad(wood, back[j][i], back[j][i + 1], back[j + 1][i + 1], back[j + 1][i], ins)
	# iron rim, nailed
	var edge_pts: Array = []
	for r: Array in SHIELD_ROWS:
		edge_pts.append(Vector2(r[1], r[0]))
	for j in range(SHIELD_ROWS.size() - 1, -1, -1):
		edge_pts.append(Vector2(-SHIELD_ROWS[j][1], SHIELD_ROWS[j][0]))
	var cen := Vector2(0, -0.05)
	var secs: Array = []
	for p: Vector2 in edge_pts:
		var o := p + (p - cen).normalized() * 0.007
		var q := p + (cen - p).normalized() * 0.017
		secs.append([xf * Vector3(o.x, o.y, _swell(p.x, p.y) - 0.018), xf * Vector3(o.x, o.y, _swell(p.x, p.y) + 0.005),
				xf * Vector3(q.x, q.y, _swell(q.x, q.y) + 0.007), xf * Vector3(q.x, q.y, _swell(q.x, q.y) - 0.018)])
	for i in secs.size():
		var a: Array = secs[i]
		var b: Array = secs[(i + 1) % secs.size()]
		var ins2: Vector3 = (a[0] + a[2] + b[0] + b[2]) * 0.25
		for k in 4:
			m.quad(iron, a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k], ins2)
	var run := 0.03
	for i in edge_pts.size():
		var from: Vector2 = edge_pts[i]
		var to: Vector2 = edge_pts[(i + 1) % edge_pts.size()]
		var d := from.distance_to(to)
		while run < d:
			var at := from.lerp(to, run / d)
			at += (cen - at).normalized() * 0.006
			m.sphere(iron, xf * Vector3(at.x, at.y, _swell(at.x, at.y) + 0.006), 0.0055, 6, 4)
			run += 0.085
		run -= d
	# the rays: eight iron bands from the boss, each ending in a split tip
	var hub := Vector2(0, 0.075)
	for k in 8:
		var dir := Vector2.from_angle(PI * 0.5 + TAU * k / 8.0)
		var reach := 0.10
		while reach < 0.62 and absf(hub.x + dir.x * (reach + 0.045)) < _shield_half(hub.y + dir.y * (reach + 0.045)):
			reach += 0.01
		var pts: Array = []
		var hw: Array = []
		for i in 9:
			var t := i / 8.0
			pts.append(hub + dir * lerpf(0.05, reach, t))
			hw.append(lerpf(0.013, 0.0075, t))
		_face_strap(m, iron, xf, pts, hw)
		var end: Vector2 = pts.back()
		for s: float in [1.0, -1.0]:
			var side := dir.rotated(s * PI * 0.5)
			_face_strap(m, iron, xf, [end - dir * 0.026, end - dir * 0.004 + side * 0.009, end + dir * 0.004 + side * 0.024, end - dir * 0.012 + side * 0.034], [0.006, 0.0065, 0.0055, 0.002], 0.006)
		_face_strap(m, iron, xf, [end - dir * 0.01, end + dir * 0.012, end + dir * 0.03], [0.007, 0.009, 0.0015], 0.006)
		var mid := hub + dir * reach * 0.6
		m.sphere(iron, xf * Vector3(mid.x, mid.y, _swell(mid.x, mid.y) + 0.006), 0.0065, 6, 4)
	# the painted device, scraped off with a knife, and blows that got as far as the wood
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 60:
		var a := rng.randf() * TAU
		var far := sqrt(rng.randf())
		_scar(m, bare, xf, Vector2(cos(a) * 0.105, sin(a) * 0.115) * far + Vector2(0, -0.16), rng.randf_range(0.018, 0.05) * (1.15 - far * 0.6), rng.randf_range(0.05, 0.3), rng.randf_range(0.002, 0.005), i)
	for c: Array in [[Vector2(-0.15, 0.17), 0.075, -0.9, 0.006], [Vector2(0.165, 0.02), 0.09, 0.75, 0.007], [Vector2(0.10, 0.25), 0.05, 1.3, 0.005], [Vector2(-0.13, -0.12), 0.06, 1.1, 0.0055]]:
		_scar(m, bare, xf, c[0], c[1], c[2], c[3], 70)
	# boss: a deep iron bowl drawn out to a blunt point
	var boss := Vector3(hub.x, hub.y, _swell(0.0, 0.0) - 0.002)
	var bx := Transform3D(xf.basis * Basis(Vector3.RIGHT, PI / 2), xf * boss)
	m.lathe(iron, bx, [[0.092, 0.0], [0.091, 0.008], [0.064, 0.012], [0.062, 0.028], [0.049, 0.048], [0.027, 0.062], [0.014, 0.076], [0.011, 0.094], [0.0, 0.102]], 20, true, false)
	m.lathe(Kit.get_mat("inlay"), bx, [[0.0645, 0.012], [0.066, 0.018], [0.0635, 0.024]], 20, true, false)
	for k in 8:
		var a3 := TAU * (k + 0.5) / 8.0
		m.sphere(iron, xf * (boss + Vector3(cos(a3) * 0.078, sin(a3) * 0.078, 0.010)), 0.0065, 6, 4)
	# back: the strap for the forearm (the handle is made by shield_hold.gd)
	var plain := Transform3D(W.SHIELD_BASIS, W.SHIELD_BASIS * Vector3(0, 0, 0.075))
	m.box(Kit.get_mat("leather"), plain * Vector3(0, -0.16, -0.035), Vector3(0.07, 0.03, 0.05), plain.basis)
	return _root("shield_unsworn", m, Vector3.ZERO)


## A cut through the paint: a thin lens leaning by `lean`.
static func _scar(m, mat, xf: Transform3D, mid: Vector2, half: float, lean: float, w: float, n: int) -> void:
	var c: Array = []
	for q: Vector2 in [Vector2(-w * 0.3, -half), Vector2(w, -half * 0.2), Vector2(w * 0.4, half), Vector2(-w, half * 0.3)]:
		var at := mid + Vector2(q.x + q.y * lean, q.y)
		c.append(xf * Vector3(at.x, at.y, _swell(at.x, at.y) + 0.0014 + n * 0.00002))
	m.quad(mat, c[0], c[1], c[2], c[3], xf * Vector3(0, -0.17, -0.2))


# --- Barbarian --------------------------------------------------------------------------------------

## The point on an axe bit at `u` from the eye to the edge and `v` from its bottom to its top (see _bit); z = how thick it is there.
static func _on_bit(top: Array, bottom: Array, bow: float, thick: float, bevel: float, u: float, v: float) -> Vector3:
	var p := _bez(bottom, u).lerp(_bez(top, u), v)
	return Vector3(p.x + bow * 4.0 * v * (1.0 - v) * u * u, p.y, lerpf(thick, thick * 0.32, pow(u / bevel, 0.7)) * (0.55 + 0.45 * sin(PI * clampf(v, 0.08, 0.92))))


## Silver laid into the flat of the bit: lines of (u, v).
static func _bit_inlay(m, mat, shape: Array, lines: Array, w: float) -> void:
	for line: Array in lines:
		for i in line.size() - 1:
			var a := _on_bit(shape[0], shape[1], shape[2], shape[3], shape[4], line[i].x, line[i].y)
			var b := _on_bit(shape[0], shape[1], shape[2], shape[3], shape[4], line[i + 1].x, line[i + 1].y)
			_stroke(m, mat, Vector2(a.x, a.y), Vector2(b.x, b.y), w, maxf(a.z, b.z) + 0.0007)


## A two-strand plait along the bit from v0 to v1 at `u`, between two lines.
static func _plait(u: float, v0: float, v1: float, du: float, turns: int) -> Array:
	var out: Array = []
	for s: float in [1.0, -1.0]:
		var l: Array = []
		for i in range(turns * 6 + 1):
			var t := float(i) / (turns * 6)
			l.append(Vector2(u + s * du * sin(t * turns * PI), lerpf(v0, v1, t)))
		out.append(l)
	for e: float in [-1.5, 1.5]:
		var l2: Array = []
		for i in range(13):
			l2.append(Vector2(u + e * du, lerpf(v0, v1, i / 12.0)))
		out.append(l2)
	return out


## The eye of an axe: iron folded round the haft, ears above and below, a flat poll behind.
static func _socket(m, mat, y: float, h: float, r: float) -> void:
	m.lathe(mat, Transform3D(Basis.from_scale(Vector3(1.15, 1, 0.86)), Vector3(0, y, 0)), [[r * 0.8, -h * 0.5], [r, -h * 0.44], [r * 1.06, 0.0], [r, h * 0.44], [r * 0.8, h * 0.5]], 12, true, true)
	m.box(mat, Vector3(-r * 1.15, y, 0), Vector3(r * 0.9, h * 0.72, r * 1.25))
	m.box(mat, Vector3(-r * 1.62, y, 0), Vector3(r * 0.22, h * 0.9, r * 1.5))
	for z: float in [1.0, -1.0]:
		m.box(mat, Vector3(0, y - h * 0.78, z * r * 0.72), Vector3(r * 0.7, h * 0.75, 0.005))
		m.sphere(mat, Vector3(0, y - h * 0.98, z * (r * 0.72 + 0.002)), 0.0048, 6, 4)


## A long-hafted broad axe: a great thin crescent with silver laid into it, on a haft sheathed in latten below the head.
static func reaver_greataxe() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	var inlay = Kit.get_mat("inlay")
	_haft(m, Kit.get_mat("ash_wood"), -0.44, 1.0, 0.019)
	_wrap(m, Kit.get_mat("leather_dark"), -0.27, 0.02, 0.0225, 11, 0.9)
	for y: float in [-0.275, 0.025]:
		_band(m, iron, y, 0.0235, 0.012)
	var shape := [[Vector2(0.01, 0.935), Vector2(0.115, 0.90), Vector2(0.20, 1.125)], [Vector2(0.01, 0.845), Vector2(0.115, 0.875), Vector2(0.20, 0.625)], 0.062, 0.016, 0.87]
	_bit(m, iron, Kit.get_mat("honed_edge"), shape[0], shape[1], shape[2], shape[3], shape[4])
	_bit_inlay(m, inlay, shape, _plait(0.70, 0.08, 0.92, 0.035, 9), 0.0032)
	_bit_inlay(m, inlay, shape, [
			[Vector2(0.18, 0.5), Vector2(0.30, 0.72), Vector2(0.44, 0.80), Vector2(0.54, 0.68), Vector2(0.48, 0.58), Vector2(0.40, 0.62)],
			[Vector2(0.18, 0.5), Vector2(0.30, 0.28), Vector2(0.44, 0.20), Vector2(0.54, 0.32), Vector2(0.48, 0.42), Vector2(0.40, 0.38)],
			[Vector2(0.24, 0.5), Vector2(0.56, 0.5)]], 0.0034)
	_socket(m, iron, 0.89, 0.09, 0.030)
	# latten sheath, as on the best of these
	m.lathe(Kit.get_mat("latten"), Transform3D(Basis.from_scale(Vector3(1.12, 1, 0.92)), Vector3.ZERO), [[0.0195, 0.655], [0.0212, 0.66], [0.0208, 0.67], [0.0208, 0.765], [0.0215, 0.772], [0.0195, 0.778]], 10, true, false)
	for i in 5:
		_band(m, iron, 0.672 + i * 0.022, 0.0216, 0.0045)
	m.lathe(iron, Transform3D(Basis.from_scale(Vector3(1.12, 1, 0.92)), Vector3.ZERO), [[0.0, -0.475], [0.012, -0.465], [0.0245, -0.435], [0.0245, -0.405], [0.021, -0.40]], 10, true, false)
	m.box(Kit.get_mat("wood_dark"), Vector3(0, 1.001, 0), Vector3(0.007, 0.006, 0.026))
	return _root("reaver_greataxe", m, Vector3(0.24, 0.98, 0), true)


static func reaver_axe() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	var inlay = Kit.get_mat("inlay")
	_haft(m, Kit.get_mat("ash_wood"), -0.17, 0.60, 0.017)
	_wrap(m, Kit.get_mat("leather_dark"), -0.10, 0.10, 0.0205, 8, 0.9)
	for y: float in [-0.104, 0.104]:
		_band(m, iron, y, 0.0215, 0.010)
	# bearded: the blade drops far below the eye
	var shape := [[Vector2(0.01, 0.560), Vector2(0.095, 0.545), Vector2(0.172, 0.618)], [Vector2(0.01, 0.475), Vector2(0.100, 0.470), Vector2(0.138, 0.285)], 0.026, 0.0145, 0.85]
	_bit(m, iron, Kit.get_mat("honed_edge"), shape[0], shape[1], shape[2], shape[3], shape[4])
	_bit_inlay(m, inlay, shape, _plait(0.70, 0.10, 0.92, 0.045, 8), 0.0028)
	_bit_inlay(m, inlay, shape, [[Vector2(0.16, 0.3), Vector2(0.50, 0.62), Vector2(0.16, 0.8)], [Vector2(0.16, 0.55), Vector2(0.36, 0.58)]], 0.0028)
	_socket(m, iron, 0.517, 0.085, 0.0265)
	# lines cut in the haft, and a thong for the wrist
	for y: float in [0.33, 0.345, 0.375, 0.39]:
		_band(m, Kit.get_mat("wood_dark"), y, 0.0176, 0.005)
	var loop := _curve([Vector3(0.0, -0.150, 0.012), Vector3(0.035, -0.19, 0.008), Vector3(0.028, -0.25, 0.0), Vector3(-0.012, -0.26, -0.004), Vector3(-0.026, -0.205, -0.008), Vector3(0.0, -0.150, -0.012)], 4)
	for i in loop.size() - 1:
		m.rod(Kit.get_mat("leather"), loop[i], loop[i + 1], 0.0032, 0.0032, 5)
	return _root("reaver_axe", m, Vector3(0.17, 0.48, 0), true)


## A siege maul: an oak block caged in iron, its faces thick with nail heads.
static func reaver_maul() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	var cy := 0.84
	_haft(m, Kit.get_mat("ash_wood"), -0.44, 0.985, 0.0205)
	_wrap(m, Kit.get_mat("leather_dark"), -0.27, 0.02, 0.024, 11, 0.9)
	for y: float in [-0.275, 0.025]:
		_band(m, iron, y, 0.025, 0.012)
	var side := Basis(Vector3.BACK, -PI * 0.5)
	m.lathe(Kit.get_mat("oak_block"), Transform3D(side, Vector3(0, cy, 0)), [[0.082, -0.165], [0.086, -0.08], [0.088, 0.0], [0.086, 0.08], [0.082, 0.165]], 16, true, true)
	for s: float in [-1.0, 1.0]:
		# iron cap, a second hoop, nails
		m.lathe(iron, Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), Vector3(0, cy, 0)), [[0.086, 0.112], [0.0945, 0.114], [0.096, 0.14], [0.0945, 0.172], [0.084, 0.182], [0.0, 0.184]], 16, false, false)
		m.lathe(iron, Transform3D(side, Vector3(s * 0.062, cy, 0)), [[0.085, -0.012], [0.0925, -0.011], [0.0925, 0.011], [0.085, 0.012]], 16, false, false)
		for ring: Array in [[0.0, 1], [0.034, 6], [0.066, 12]]:
			for k in ring[1]:
				var a: float = TAU * k / float(ring[1])
				var at := Vector3(s * 0.183, cy + cos(a) * ring[0], sin(a) * ring[0])
				m.lathe(iron, Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), at), [[0.0115, 0.0], [0.0095, 0.007], [0.0, 0.013]], 6, false, false)
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		var out := Vector3(0, cos(a), sin(a))
		m.box(iron, Vector3(0, cy, 0) + out * 0.0885, Vector3(0.25, 0.007, 0.021), Basis(Vector3.RIGHT, out, Vector3.RIGHT.cross(out)))
		for x: float in [-0.062, 0.062]:
			m.sphere(iron, Vector3(x, cy, 0) + out * 0.0935, 0.0068, 6, 4)
	# straps down the haft
	for z: float in [1.0, -1.0]:
		m.box(iron, Vector3(0, 0.685, z * 0.0205), Vector3(0.018, 0.16, 0.005))
		for y: float in [0.625, 0.68]:
			m.sphere(iron, Vector3(0, y, z * 0.0225), 0.0052, 6, 4)
	_band(m, iron, 0.612, 0.0245, 0.014)
	m.lathe(iron, Transform3D(Basis.from_scale(Vector3(1.12, 1, 0.92)), Vector3.ZERO), [[0.0, -0.475], [0.013, -0.465], [0.0262, -0.435], [0.0262, -0.405], [0.0225, -0.40]], 10, true, false)
	return _root("reaver_maul", m, Vector3(0, 0.94, 0), true)


# --- Archer --------------------------------------------------------------------------------------------

## Bow limbs from the grip to the tip (upper half; the lower is its mirror): `back` faces the enemy (-X),
## `belly` the string.
static func _limbs(m, back, belly_mat, keys: Array, half_w: Array, depth: Array, per := 4) -> void:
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
			var z := Vector3(0, 0, hz)
			front.append(PackedVector3Array([p + z, p - nr * d * 0.5 + z * 0.8, p - nr * d * 0.5 - z * 0.8, p - z]))
			belly.append(PackedVector3Array([p + z, p + nr * d * 0.7 + z * 0.75, p + nr * d + z * 0.25, p + nr * d - z * 0.25, p + nr * d * 0.7 - z * 0.75, p - z]))
		m.loft(back, front, false, true, true)
		m.loft(belly_mat, belly, false, true, true)


## Thread wound round a limb at `p`, lying square to `dir`.
static func _binding(m, p: Vector3, dir: Vector3, r: float, h: float, mat_name := "sinew") -> void:
	var xf := Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())), p)
	var prof: Array = [[r * 0.85, -h * 0.5]]
	var turns := maxi(2, int(h / 0.008))
	for i in turns:
		var y := lerpf(-h * 0.5, h * 0.5, (i + 0.5) / turns)
		prof.append([r * 0.96, y - h / turns * 0.4])
		prof.append([r * 1.04, y])
	prof.append([r * 0.85, h * 0.5])
	m.lathe(Kit.get_mat(mat_name), xf, prof, 8, false, true)


static func _string(m, pts: Array) -> void:
	for i in pts.size() - 1:
		m.rod(Kit.get_mat("sinew"), pts[i], pts[i + 1], 0.0028, 0.0028, 5)
	var x: float = pts[pts.size() / 2].x
	m.rod(Kit.get_mat("leather_dark"), Vector3(x, -0.055, 0), Vector3(x, 0.055, 0), 0.0042, 0.0042, 6)


## Yew, taller than most archers, its tips two long pieces of stag's horn that curl away from the string.
static func hartshorn_longbow() -> Node3D:
	var m := Mesh_.new()
	var horn = Kit.get_mat("antler")
	var keys := [Vector3(-0.004, 0, 0), Vector3(0.006, 0.2, 0), Vector3(0.050, 0.48, 0), Vector3(0.118, 0.72, 0), Vector3(0.158, 0.85, 0)]
	_limbs(m, Kit.get_mat("yew_sap"), Kit.get_mat("yew_heart"), keys, [0.0195, 0.011], [0.024, 0.012])
	_wrap(m, Kit.get_mat("leather_dark"), -0.075, 0.075, 0.026, 8, 0.9)
	for s: float in [1.0, -1.0]:
		var f := Vector3(1, s, 1)
		_binding(m, Vector3(0.0, s * 0.092, 0), Vector3(0, 1, 0), 0.0255, 0.026, "cloth_faded")
		for q: Array in [[Vector3(0.034, 0.40, 0), 0.24, 0.0205, 0.045], [Vector3(0.090, 0.625, 0), 0.32, 0.0175, 0.036]]:
			_binding(m, q[0] * f + Vector3(0.002, 0, 0), Vector3(q[1], s, 0), q[2], q[3], "cloth_faded")
			for e: float in [-1.0, 1.0]:
				var dir := Vector3(q[1], s, 0).normalized()
				_binding(m, q[0] * f + Vector3(0.002, 0, 0) + dir * e * (q[3] * 0.5 + 0.008), dir, q[2] * 1.04, 0.012)
		var tip := _curve([Vector3(0.146, s * 0.81, 0), Vector3(0.168, s * 0.875, 0), Vector3(0.166, s * 0.935, 0), Vector3(0.138, s * 0.975, 0), Vector3(0.106, s * 0.978, 0)], 4)
		_bar(m, horn, tip, _taper(tip.size(), 0.0155, 0.0125, 0.002), _taper(tip.size(), 0.0145, 0.0115, 0.002))
		_binding(m, Vector3(0.150, s * 0.822, 0), Vector3(0.32, s, 0), 0.0185, 0.022)
	_string(m, [Vector3(0.172, -0.905, 0), Vector3(0.182, -0.86, 0), Vector3(0.182, 0, 0), Vector3(0.182, 0.86, 0), Vector3(0.172, 0.905, 0)])
	return _root("hartshorn_longbow", m, Vector3(0.17, 0.98, 0))


## A horn bow of the eastern kind: horn, wood and sinew glued in one, short, with stiff ears that bend away from the string.
static func hartshorn_shortbow() -> Node3D:
	var m := Mesh_.new()
	var horn = Kit.get_mat("antler")
	_limbs(m, Kit.get_mat("bark_red"), Kit.get_mat("horn_dark"), [Vector3(0.012, 0, 0), Vector3(-0.004, 0.09, 0), Vector3(0.022, 0.22, 0), Vector3(0.088, 0.35, 0), Vector3(0.142, 0.44, 0)], [0.024, 0.017], [0.020, 0.013])
	_wrap(m, Kit.get_mat("leather"), -0.06, 0.06, 0.0265, 6, 0.9)
	for s: float in [1.0, -1.0]:
		_binding(m, Vector3(0.002, s * 0.078, 0), Vector3(-0.1, s, 0), 0.0275, 0.022)
		_binding(m, Vector3(0.050, s * 0.28, 0), Vector3(0.42, s, 0), 0.0235, 0.018)
		var ear := _curve([Vector3(0.128, s * 0.415, 0), Vector3(0.158, s * 0.475, 0), Vector3(0.152, s * 0.535, 0), Vector3(0.112, s * 0.59, 0), Vector3(0.058, s * 0.612, 0)], 4)
		_bar(m, horn, ear, _taper(ear.size(), 0.0165, 0.014, 0.005), _taper(ear.size(), 0.0155, 0.011, 0.006))
		_binding(m, Vector3(0.134, s * 0.428, 0), Vector3(0.55, s, 0), 0.0215, 0.026)
	_string(m, [Vector3(0.088, -0.612, 0), Vector3(0.174, -0.49, 0), Vector3(0.174, 0, 0), Vector3(0.174, 0.49, 0), Vector3(0.088, 0.612, 0)])
	return _root("hartshorn_shortbow", m, Vector3(0.12, 0.62, 0))


## A winged war spear: a long leaf blade with a silver line, two swept wings, and what is left of a pennon.
static func hartshorn_spear() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	var inlay = Kit.get_mat("inlay")
	_haft(m, Kit.get_mat("ash_wood"), -0.72, 0.95, 0.0165)
	_wrap(m, Kit.get_mat("leather_dark"), -0.14, 0.16, 0.020, 11, 0.95)
	m.lathe(Kit.get_mat("antler"), Transform3D.IDENTITY, [[0.0, -0.80], [0.011, -0.775], [0.0205, -0.715], [0.022, -0.68], [0.018, -0.665]], 10, true, true)
	_binding(m, Vector3(0, -0.66, 0), Vector3.UP, 0.021, 0.018)
	m.lathe(iron, Transform3D.IDENTITY, [[0.020, 0.82], [0.026, 0.825], [0.0245, 0.86], [0.021, 0.96], [0.0155, 1.05], [0.014, 1.10]], 8, false, true)
	for y: float in [0.845, 0.985]:
		_band(m, inlay, y, 0.0268 if y < 0.9 else 0.0215, 0.007, 12)
	for s: float in [-1.0, 1.0]:
		var wing := _curve([Vector3(s * 0.012, 0.905, 0), Vector3(s * 0.048, 0.908, 0), Vector3(s * 0.082, 0.935, 0), Vector3(s * 0.096, 0.985, 0)], 3)
		_bar(m, iron, wing, _taper(wing.size(), 0.021, 0.0125, 0.0015), _taper(wing.size(), 0.0085, 0.006, 0.0015))
	_blade(m, Kit.get_mat("cold_steel"), Kit.get_mat("honed_edge"), [[1.055, -0.013, 0.013, 0.012, 0.004, 0.004, 0.0], [1.085, -0.028, 0.028, 0.0095, 0.012, 0.012, -0.35], [1.135, -0.0405, 0.0405, 0.008, 0.014, 0.014, -0.6],
			[1.22, -0.036, 0.036, 0.0072, 0.013, 0.013, -0.6], [1.35, -0.0225, 0.0225, 0.006, 0.009, 0.009, -0.4], [1.44, -0.010, 0.010, 0.004, 0.004, 0.004, 0.0], [1.48, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]])
	for s: float in [-1.0, 1.0]:
		_inlay(m, inlay, [Vector2(0, 1.10), Vector2(s * 0.0135, 1.15), Vector2(s * 0.004, 1.20), Vector2(s * 0.0105, 1.25), Vector2(0, 1.32)], 0.0026, 0.0112)
	# pennon: cloth tied on under the head, split into two ragged tails
	var cloth = Kit.get_mat("cloth_faded")
	for y: float in [0.80, 0.725, 0.65]:
		_binding(m, Vector3(0, y, 0), Vector3.UP, 0.0205, 0.012)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for tail: Array in [[0.80, 0.725, 0.30, 0.0], [0.725, 0.65, 0.27, 0.035]]:
		var prev: Array = []
		for i in 13:
			var t := i / 12.0
			var gap: float = maxf(t - 0.55, 0.0) * 0.05   # the split between the tails
			var hi: float = tail[0] - (gap if tail[3] > 0.0 else t * 0.004)
			var lo: float = tail[1] + (gap if tail[3] == 0.0 else t * 0.004)
			if i > 5:
				hi -= rng.randf() * 0.004
				lo += rng.randf() * 0.004
			var x: float = -0.014 - tail[2] * t
			var sag: float = -0.045 * t * t
			var z := 0.017 * sin(t * 8.0) * t
			var row := [Vector3(x, hi + sag, z), Vector3(x - (rng.randf() * 0.02 if i == 12 else 0.0), lo + sag, z)]
			if prev.size() > 0:
				for k: float in [1.0, -1.0]:
					var o := Vector3(0, 0, k * 0.0008)
					m.quad(cloth, prev[0] + o, row[0] + o, row[1] + o, prev[1] + o, (prev[0] + row[1]) * 0.5 - o * 4.0)
			prev = row
	return _root("hartshorn_spear", m, Vector3(0, 1.48, 0))


# --- Assassin --------------------------------------------------------------------------------------------

## A dagger with a crescent at both ends of the grip, blackened over a flame.
static func sootsteel_dagger() -> Node3D:
	var m := Mesh_.new()
	var soot = Kit.get_mat("soot_steel")
	var inlay = Kit.get_mat("inlay")
	_wrap(m, Kit.get_mat("leather_dark"), -0.052, 0.048, 0.0165, 7, 0.78)
	for y: float in [-0.05, 0.047]:
		_band(m, inlay, y, 0.0172, 0.006)
	var horns := _curve([Vector3(-0.042, -0.098, 0), Vector3(-0.033, -0.071, 0), Vector3(0, -0.060, 0), Vector3(0.033, -0.071, 0), Vector3(0.042, -0.098, 0)], 4)
	_bar(m, soot, horns, _taper(horns.size(), 0.0025, 0.0105, 0.0025), _taper(horns.size(), 0.004, 0.0125, 0.004))
	m.sphere(soot, Vector3(0, -0.076, 0), 0.0095, 8, 5)
	var guard := _curve([Vector3(-0.060, 0.088, 0), Vector3(-0.043, 0.064, 0), Vector3(0, 0.055, 0), Vector3(0.043, 0.064, 0), Vector3(0.060, 0.088, 0)], 4)
	_bar(m, soot, guard, _taper(guard.size(), 0.0025, 0.0105, 0.0025), _taper(guard.size(), 0.004, 0.0135, 0.004))
	_blade(m, soot, Kit.get_mat("worn_edge"), [[0.060, -0.0215, 0.0215, 0.0055, 0.006, 0.006, 0.5], [0.13, -0.0205, 0.0205, 0.0054, 0.006, 0.006, 0.5], [0.20, -0.0185, 0.0185, 0.0052, 0.0055, 0.0055, 0.4], [0.215, -0.018, 0.018, 0.0052, 0.0055, 0.0055, -0.25],
			[0.30, -0.0130, 0.0130, 0.0046, 0.0045, 0.0045, -0.35], [0.375, -0.0065, 0.0065, 0.0034, 0.0028, 0.0028, -0.3], [0.42, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]])
	_marks(m, inlay, "VXV", 0.095, 0.021, 0.0068, 0.0019, 0.0044)
	return _root("sootsteel_dagger", m, Vector3(0, 0.42, 0))


## A hedger's billhook: a farm tool with a beak in front and a spur behind, ground sharper than any hedge needs.
static func sootsteel_hooked_knife() -> Node3D:
	var m := Mesh_.new()
	var soot = Kit.get_mat("soot_steel")
	var wood = Kit.get_mat("wood_dark")
	m.lathe(wood, Transform3D(Basis.from_scale(Vector3(1.15, 1, 0.82)), Vector3.ZERO), [[0.012, -0.088], [0.0225, -0.080], [0.0235, -0.068], [0.0185, -0.04], [0.017, 0.0], [0.0185, 0.042], [0.016, 0.056]], 10, true, true)
	_binding(m, Vector3(0, -0.012, 0), Vector3.UP, 0.0205, 0.052)
	_band(m, soot, 0.052, 0.0205, 0.018)
	# sharp inside the curve (+X); dried poison darkens the flat
	var spine := _curve([Vector3(0, 0.056, 0), Vector3(-0.005, 0.12, 0), Vector3(-0.002, 0.18, 0), Vector3(0.020, 0.236, 0), Vector3(0.060, 0.264, 0), Vector3(0.100, 0.250, 0), Vector3(0.120, 0.205, 0)], 4)
	var half := [0.013, 0.0215, 0.028, 0.030, 0.0245, 0.0145, 0.0]
	var prev: Array = []
	for i in spine.size():
		var t := i / 4.0
		var hw := lerpf(half[int(t)], half[mini(int(t) + 1, 6)], smoothstep(0.0, 1.0, t - int(t)))
		var tan: Vector3 = (spine[mini(i + 1, spine.size() - 1)] - spine[maxi(i - 1, 0)]).normalized()
		var n := Vector3(tan.y, -tan.x, 0) * hw
		var up := Vector3(0, 0, lerpf(0.0062, 0.0012, i / float(spine.size() - 1)))
		var row := [spine[i] - n, spine[i] - n * 0.9 + up, spine[i] + n * 0.45 + up * 0.85, spine[i] + n]
		if prev.size() > 0:
			var mid: Vector3 = (prev[0] + prev[3] + row[0] + row[3]) * 0.25
			for z: float in [1.0, -1.0]:
				var f := Vector3(1, 1, z)
				for k in 3:
					m.quad(Kit.get_mat("worn_edge") if k == 2 else soot, prev[k] * f, prev[k + 1] * f, row[k + 1] * f, row[k] * f, mid)
		prev = row
	_bar(m, soot, [Vector3(-0.014, 0.176, 0), Vector3(-0.036, 0.186, 0), Vector3(-0.053, 0.203, 0), Vector3(-0.062, 0.232, 0)], [0.024, 0.014, 0.008, 0.0006], [0.005, 0.004, 0.0026, 0.0004])
	for z: float in [-1.0, 1.0]:
		var pts := _curve([Vector3(-0.008, 0.075, z * 0.0050), Vector3(-0.012, 0.14, z * 0.0052), Vector3(-0.007, 0.195, z * 0.0046), Vector3(0.016, 0.243, z * 0.004), Vector3(0.050, 0.268, z * 0.0033)], 3)
		_bar(m, Kit.get_mat("venom_stain"), pts, _taper(pts.size(), 0.003, 0.0075, 0.002), _taper(pts.size(), 0.0010, 0.0010, 0.0005))
		m.sphere(soot, Vector3(0, 0.03, z * 0.0145), 0.005, 6, 4)
		m.sphere(soot, Vector3(0, -0.055, z * 0.0155), 0.005, 6, 4)
	return _root("sootsteel_hooked_knife", m, Vector3(0.06, 0.28, 0), true)


## A long seax: one edge, a thick back that breaks down to the point, old silver laid along the flat, a carved horn grip.
static func sootsteel_shortsword() -> Node3D:
	var m := Mesh_.new()
	var soot = Kit.get_mat("soot_steel")
	var inlay = Kit.get_mat("inlay")
	var horn = Kit.get_mat("antler")
	m.lathe(horn, Transform3D(Basis.from_scale(Vector3(1.25, 1, 0.8)), Vector3.ZERO), [[0.012, -0.118], [0.0225, -0.108], [0.0235, -0.092], [0.0175, -0.066], [0.0160, -0.01], [0.0175, 0.045], [0.0205, 0.068], [0.0205, 0.076]], 12, true, true)
	for y: float in [-0.098, -0.078, 0.050]:
		_band(m, Kit.get_mat("horn_dark"), y, 0.0262 if y < -0.09 else 0.0232, 0.0045, 14)
	_wrap(m, Kit.get_mat("leather_dark"), -0.062, 0.040, 0.0205, 7, 0.74)
	_band(m, soot, 0.081, 0.0262, 0.014, 14)
	_blade(m, soot, Kit.get_mat("worn_edge"), [[0.086, -0.021, 0.022, 0.0078, 0.002, 0.006, 0.0], [0.10, -0.024, 0.027, 0.0078, 0.002, 0.010, 0.0], [0.30, -0.026, 0.0305, 0.0072, 0.002, 0.011, 0.0],
			[0.455, -0.0285, 0.0325, 0.0066, 0.002, 0.012, 0.0], [0.475, -0.0285, 0.0325, 0.0065, 0.002, 0.012, 0.0], [0.54, -0.010, 0.0290, 0.0052, 0.003, 0.011, 0.0], [0.61, 0.007, 0.0225, 0.0034, 0.003, 0.007, 0.0], [0.65, 0.0165, 0.0165, 0.0, 0.0, 0.0, 0.0]])
	# two lines along the back with a running zigzag between, then marks nobody can read
	_inlay(m, inlay, [Vector2(-0.020, 0.115), Vector2(-0.024, 0.455)], 0.0018, 0.0080)
	_inlay(m, inlay, [Vector2(-0.007, 0.115), Vector2(-0.010, 0.455)], 0.0018, 0.0080)
	var zig: Array = []
	for i in 29:
		zig.append(Vector2(-0.0135 - i * 0.00013 + (0.0050 if i % 2 else -0.0050), 0.118 + i * 0.012))
	_inlay(m, inlay, zig, 0.0018, 0.0080)
	for i in 5:
		_inlay(m, inlay, _circle(Vector2(0.004, 0.16 + i * 0.066), 0.0045, 8), 0.0016, 0.0080)
	return _root("sootsteel_shortsword", m, Vector3(0.0165, 0.65, 0), true)
