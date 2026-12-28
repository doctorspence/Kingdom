extends RefCounted
## Tier 2 weapons: three for each of the Martial's four paths (owner, 2026-12-28).
## Same conventions as eq_weapons.gd: grip at the origin, blade / haft up (+Y), blade width along X,
## thickness along Z; an axe's cutting edge toward +X; a bow's string on the +X side.
## Each path has one look, so a weapon says whose it is from across a room:
##   Knight     "Unsworn"     long clean steel, wheel pommels, a torn strip of a dead lord's banner
##   Barbarian  "Reaver's"    huge dark iron with a bright ground edge, iron bands, hide and fur
##   Archer     "Hartshorn"   two-colored yew, antler nocks and tines, sinew binding
##   Assassin   "Sootsteel"   blackened steel that doesn't shine, cord grips; only the edge is bright
## Built into scenes, items and icons by tools/build_equipment.gd (entries() below).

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
			"The tines stop whatever is on the end of it from coming any closer."))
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


## A round pommel seen face-on (its axis along Z).
static func _wheel(m, mat, inset, y: float, r: float, half: float) -> void:
	var xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y, 0))
	m.lathe(mat, xf, [[r * 0.62, -half], [r * 0.94, -half * 0.62], [r, 0.0], [r * 0.94, half * 0.62], [r * 0.62, half]], 14, false, true)
	m.lathe(inset, xf, [[r * 0.4, -half * 1.15], [r * 0.46, -half * 0.9], [r * 0.46, half * 0.9], [r * 0.4, half * 1.15]], 10, false, true)


## A hanging strip of torn cloth. `pts` run down it; both sides are drawn.
static func _ribbon(m, mat, pts: Array, widths: Array, side := Vector3.RIGHT) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var wa: Vector3 = side * widths[i]
		var wb: Vector3 = side * widths[i + 1]
		var n := side.cross(b - a).normalized() * 0.003
		m.quad(mat, a - wa + n, a + wa + n, b + wb + n, b - wb + n, (a + b) * 0.5)
		m.quad(mat, a - wa - n, a + wa - n, b + wb - n, b - wb - n, (a + b) * 0.5)


## Fur: rows of short hanging tufts round the haft.
static func _fur(m, mat, y_top: float, r: float, rows: int, length: float, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	m.lathe(mat, Transform3D(Basis.IDENTITY, Vector3(0, y_top, 0)), [[r * 0.7, 0.012], [r, 0.0], [r * 1.05, -rows * 0.03], [r * 0.7, -rows * 0.03 - 0.02]], 8, false, true)
	for j in rows:
		for k in 9:
			var a := TAU * (k + 0.5 * (j % 2)) / 9.0 + rng.randf_range(-0.15, 0.15)
			var d := Vector3(cos(a), 0, sin(a))
			var top := Vector3(0, y_top - j * 0.03, 0) + d * r * 0.85
			m.cone(mat, top, top + d * rng.randf_range(0.012, 0.024) + Vector3.DOWN * length * rng.randf_range(0.75, 1.2), 0.014, 4)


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


# --- Knight ---------------------------------------------------------------------------------------

static func unsworn_longsword() -> Node3D:
	var m := Mesh_.new()
	var steel = Kit.get_mat("cold_steel")
	var edge = Kit.get_mat("honed_edge")
	var dark = Kit.get_mat("dark_steel")
	_wrap(m, Kit.get_mat("leather_dark"), -0.105, 0.092, 0.018, 7)
	_band(m, dark, -0.006, 0.0215, 0.014)
	_wheel(m, steel, dark, -0.143, 0.036, 0.017)
	m.box(steel, Vector3(0, -0.108, 0), Vector3(0.026, 0.012, 0.024))
	# guard: arms droop toward the blade and end in flared, squared tips
	for s: float in [-1.0, 1.0]:
		_bar(m, steel, [Vector3(0, 0.105, 0), Vector3(s * 0.05, 0.106, 0), Vector3(s * 0.095, 0.115, 0), Vector3(s * 0.128, 0.131, 0)],
				[0.015, 0.012, 0.0105, 0.017], [0.019, 0.015, 0.012, 0.0135])
	m.box(dark, Vector3(0, 0.106, 0), Vector3(0.042, 0.036, 0.046))
	# blade: a ricasso, a fuller two thirds up, then a long taper to a stiff point
	_blade(m, steel, edge, [[0.118, -0.024, 0.024, 0.0078, 0.004, 0.004, 0.3], [0.165, -0.024, 0.024, 0.0078, 0.004, 0.004, 0.55],
			[0.17, -0.0275, 0.0275, 0.0075, 0.012, 0.012, 0.6], [0.45, -0.025, 0.025, 0.007, 0.011, 0.011, 0.6], [0.70, -0.022, 0.022, 0.0066, 0.011, 0.011, 0.45],
			[0.76, -0.021, 0.021, 0.0066, 0.014, 0.014, 0.0], [0.93, -0.0155, 0.0155, 0.0055, 0.0125, 0.0125, 0.0], [1.02, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]])
	_banner_knot(m, Vector3(0.0, 0.085, 0.0), 0.2)
	return _root("unsworn_longsword", m, Vector3(0, 1.02, 0))


## A strip torn from a banner, knotted under the guard with two loose tails.
static func _banner_knot(m, at: Vector3, length: float) -> void:
	var red = Kit.get_mat("cloth_banner")
	_band(m, red, at.y, 0.025, 0.02, 8)
	m.sphere(red, at + Vector3(0.012, 0, 0.022), 0.012, 6, 4)
	_ribbon(m, red, [at + Vector3(0.012, 0, 0.024), at + Vector3(0.03, -length * 0.3, 0.034), at + Vector3(0.034, -length * 0.65, 0.026), at + Vector3(0.05, -length, 0.032)], [0.008, 0.015, 0.014, 0.004])
	_ribbon(m, red, [at + Vector3(0.01, 0, 0.025), at + Vector3(0.012, -length * 0.25, 0.04), at + Vector3(0.004, -length * 0.5, 0.036), at + Vector3(0.012, -length * 0.72, 0.042)], [0.008, 0.013, 0.012, 0.005])


static func unsworn_greatsword() -> Node3D:
	var m := Mesh_.new()
	var steel = Kit.get_mat("cold_steel")
	var edge = Kit.get_mat("honed_edge")
	var dark = Kit.get_mat("dark_steel")
	var leather = Kit.get_mat("leather_dark")
	_wrap(m, leather, -0.235, -0.055, 0.0185, 6)
	_wrap(m, leather, -0.04, 0.125, 0.0205, 5)
	_band(m, dark, -0.047, 0.025, 0.02)
	_wheel(m, steel, dark, -0.28, 0.042, 0.02)
	m.box(steel, Vector3(0, -0.24, 0), Vector3(0.03, 0.014, 0.028))
	for s: float in [-1.0, 1.0]:
		_bar(m, steel, [Vector3(0, 0.14, 0), Vector3(s * 0.07, 0.141, 0), Vector3(s * 0.14, 0.152, 0), Vector3(s * 0.19, 0.175, 0)],
				[0.018, 0.014, 0.0115, 0.02], [0.022, 0.017, 0.013, 0.015])
		# side ring of the guard, seen edge-on from the front
		_bar(m, dark, [Vector3(s * 0.052, 0.128, 0), Vector3(s * 0.06, 0.108, 0), Vector3(s * 0.042, 0.096, 0), Vector3(s * 0.02, 0.1, 0)], [0.006, 0.006, 0.006, 0.006], [0.007, 0.007, 0.007, 0.007])
	m.box(dark, Vector3(0, 0.141, 0), Vector3(0.05, 0.044, 0.054))
	# leather-bound ricasso and parrying lugs, then the long fullered blade
	m.frustum(leather, Vector3(0, 0.225, 0), Vector2(0.056, 0.026), Vector2(0.052, 0.024), 0.11)
	for y in [0.195, 0.222, 0.249]:
		m.box(dark, Vector3(0, y, 0), Vector3(0.058, 0.006, 0.029))
	for s: float in [-1.0, 1.0]:
		_bar(m, steel, [Vector3(s * 0.02, 0.292, 0), Vector3(s * 0.05, 0.302, 0), Vector3(s * 0.078, 0.332, 0)], [0.017, 0.013, 0.003], [0.008, 0.007, 0.003])
	_blade(m, steel, edge, [[0.155, -0.024, 0.024, 0.009, 0.004, 0.004, 0.2], [0.30, -0.025, 0.025, 0.009, 0.004, 0.004, 0.5],
			[0.315, -0.034, 0.034, 0.009, 0.014, 0.014, 0.6], [0.70, -0.031, 0.031, 0.0085, 0.013, 0.013, 0.6], [0.98, -0.0285, 0.0285, 0.008, 0.013, 0.013, 0.5],
			[1.05, -0.0275, 0.0275, 0.0078, 0.018, 0.018, 0.0], [1.29, -0.021, 0.021, 0.0065, 0.017, 0.017, 0.0], [1.40, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]])
	_banner_knot(m, Vector3(0.0, 0.115, 0.0), 0.3)
	return _root("unsworn_greatsword", m, Vector3(0, 1.4, 0))


const SHIELD_ROWS := [[0.37, 0.10], [0.355, 0.20], [0.30, 0.262], [0.18, 0.272], [0.04, 0.262], [-0.10, 0.232], [-0.24, 0.180], [-0.37, 0.110], [-0.46, 0.048], [-0.51, 0.004]]

## How far the face stands out at a point (it curves round the arm).
static func _swell(x: float, y: float) -> float:
	return 0.052 - x * x * 1.15 - (y + 0.04) * (y + 0.04) * 0.09


static func unsworn_shield() -> Node3D:
	var m := Mesh_.new()
	var steel = Kit.get_mat("cold_steel")
	var dark = Kit.get_mat("dark_steel")
	var wood = Kit.get_mat("wood_dark")
	var field = Kit.get_mat("shield_field")
	var bare = Kit.get_mat("wood_scraped")
	var leather = Kit.get_mat("leather")
	var zb := W.SHIELD_BASIS
	var xf := Transform3D(zb, zb * Vector3(0, 0, 0.075))
	var cols := 8
	var front: Array = []
	var back: Array = []
	for r: Array in SHIELD_ROWS:
		var fr: Array = []
		var bk: Array = []
		for i in range(cols + 1):
			var x: float = r[1] * (2.0 * i / cols - 1.0)
			fr.append(xf * Vector3(x, r[0], _swell(x, r[0])))
			bk.append(xf * Vector3(x, r[0], _swell(x, r[0]) - 0.022))
		front.append(fr)
		back.append(bk)
	for j in front.size() - 1:
		for i in cols:
			var ins: Vector3 = (front[j][i] + back[j + 1][i + 1]) * 0.5
			m.quad(field, front[j][i], front[j][i + 1], front[j + 1][i + 1], front[j + 1][i], ins)
			m.quad(wood, back[j][i], back[j][i + 1], back[j + 1][i + 1], back[j + 1][i], ins)
	# rim: a steel band folded over the edge
	var edge_pts: Array = []
	for i in range(cols / 2, cols + 1):
		edge_pts.append(Vector2(SHIELD_ROWS[0][1] * (2.0 * i / cols - 1.0), SHIELD_ROWS[0][0]))
	for j in range(1, SHIELD_ROWS.size()):
		edge_pts.append(Vector2(SHIELD_ROWS[j][1], SHIELD_ROWS[j][0]))
	for j in range(SHIELD_ROWS.size() - 1, 0, -1):
		edge_pts.append(Vector2(-SHIELD_ROWS[j][1], SHIELD_ROWS[j][0]))
	for i in cols / 2:
		edge_pts.append(Vector2(SHIELD_ROWS[0][1] * (2.0 * i / cols - 1.0), SHIELD_ROWS[0][0]))
	var cen := Vector2(0, -0.02)
	var secs: Array = []
	for p: Vector2 in edge_pts:
		var o := p + (p - cen).normalized() * 0.006
		var q := p + (cen - p).normalized() * 0.026
		secs.append([xf * Vector3(o.x, o.y, _swell(p.x, p.y) - 0.028), xf * Vector3(o.x, o.y, _swell(p.x, p.y) + 0.007),
				xf * Vector3(q.x, q.y, _swell(q.x, q.y) + 0.009), xf * Vector3(q.x, q.y, _swell(q.x, q.y) - 0.028)])
	for i in secs.size():
		var a: Array = secs[i]
		var b: Array = secs[(i + 1) % secs.size()]
		var ins2: Vector3 = (a[0] + a[2] + b[0] + b[2]) * 0.25
		for k in 4:
			m.quad(steel, a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k], ins2)
	var run := 0.0
	for i in edge_pts.size():
		var from: Vector2 = edge_pts[i]
		var to: Vector2 = edge_pts[(i + 1) % edge_pts.size()]
		var d := from.distance_to(to)
		while run < d:
			var at := from.lerp(to, run / d)
			var q2 := at + (cen - at).normalized() * 0.014
			m.sphere(dark, xf * Vector3(q2.x, q2.y, _swell(q2.x, q2.y) + 0.009), 0.0085, 6, 4)
			run += 0.115
		run -= d
	# where the arms were: a ragged patch scraped back to the wood, with knife scores across it
	var ragged := [0.155, 0.13, 0.15, 0.12, 0.14, 0.165, 0.135, 0.16, 0.125, 0.15, 0.17, 0.14, 0.13, 0.155]
	for ring in 3:
		for i in ragged.size():
			var q4: Array = []
			for c: Array in [[i, ring], [i + 1, ring], [i + 1, ring + 1], [i, ring + 1]]:
				var ang: float = TAU * float(c[0]) / ragged.size()
				var rad: float = ragged[c[0] % ragged.size()] * c[1] / 3.0
				var pt := Vector2(cos(ang) * rad * 0.95, sin(ang) * rad * 1.15 + 0.06)
				q4.append(xf * Vector3(pt.x, pt.y, _swell(pt.x, pt.y) + 0.0022))
			m.quad(bare, q4[0], q4[1], q4[2], q4[3], xf * Vector3(0, 0.06, -0.1))
	for sc: Array in [[Vector2(-0.10, 0.17), Vector2(0.085, 0.02)], [Vector2(-0.06, 0.2), Vector2(0.12, 0.07)], [Vector2(-0.12, 0.09), Vector2(0.04, -0.05)]]:
		var last := Vector3.ZERO
		for k in 6:
			var pt2: Vector2 = (sc[0] as Vector2).lerp(sc[1], k / 5.0)
			var here: Vector3 = xf * Vector3(pt2.x, pt2.y, _swell(pt2.x, pt2.y) + 0.002)
			if k > 0:
				m.rod(wood, last, here, 0.0035, 0.0035, 4)
			last = here
	# a split near the foot, mended with a riveted plate
	for k in 2:
		var y := -0.24 - k * 0.085
		var hw: float = 0.085 - k * 0.012
		for i in 4:
			var xa := lerpf(-hw, hw, i / 4.0)
			var xb := lerpf(-hw, hw, (i + 1) / 4.0)
			var za := _swell(xa, y)
			var zc := _swell(xb, y)
			m.box(Kit.get_mat("reaver_iron"), xf * Vector3((xa + xb) * 0.5, y, (za + zc) * 0.5 + 0.003), Vector3(xb - xa + 0.004, 0.034, 0.008), zb * Basis(Vector3.UP, -atan2(zc - za, xb - xa)))
		for s: float in [-1.0, 1.0]:
			m.sphere(steel, xf * Vector3(s * (hw - 0.014), y, _swell(hw - 0.014, y) + 0.008), 0.008, 6, 4)
	# back: bar to hold and a strap for the forearm
	m.box(wood, xf * Vector3(0, 0.0, -0.055), Vector3(0.03, 0.2, 0.025), zb)
	m.box(leather, xf * Vector3(0, 0.16, -0.045), Vector3(0.06, 0.04, 0.05), zb)
	return _root("shield_unsworn", m, Vector3.ZERO)


# --- Barbarian --------------------------------------------------------------------------------------

static func reaver_greataxe() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	var edge = Kit.get_mat("honed_edge")
	var dark = Kit.get_mat("dark_steel")
	_haft(m, Kit.get_mat("wood_dark"), -0.46, 1.02, 0.0215)
	_wrap(m, Kit.get_mat("leather"), -0.27, 0.2, 0.0255, 13, 0.9)
	_band(m, iron, -0.46, 0.036, 0.05, 8)
	_band(m, dark, 0.21, 0.031, 0.024)
	# the bit: a deep beard, horns above and below, a chipped edge
	_bit(m, iron, edge, [Vector2(0.0, 0.94), Vector2(0.16, 0.90), Vector2(0.30, 1.10)], [Vector2(0.0, 0.76), Vector2(0.14, 0.76), Vector2(0.245, 0.47)], 0.075, 0.03, 0.8, [4, 9])
	# eye block, back spike and top spike
	m.box(iron, Vector3(0, 0.85, 0), Vector3(0.078, 0.205, 0.074))
	for y in [0.765, 0.935]:
		m.box(dark, Vector3(0, y, 0), Vector3(0.09, 0.024, 0.086))
	_bar(m, iron, _curve([Vector3(-0.03, 0.86, 0), Vector3(-0.1, 0.862, 0), Vector3(-0.17, 0.835, 0), Vector3(-0.225, 0.775, 0)], 3), _taper(10, 0.045, 0.026, 0.002), _taper(10, 0.03, 0.017, 0.002))
	m.lathe(iron, Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0)), [[0.036, 0.0], [0.03, 0.04], [0.018, 0.08], [0.0, 0.17]], 4, false, true)
	# straps down the haft, and hide under the head
	for z: float in [-1.0, 1.0]:
		m.box(iron, Vector3(0, 0.62, z * 0.022), Vector3(0.022, 0.25, 0.009))
		for y in [0.54, 0.62, 0.70]:
			m.sphere(dark, Vector3(0, y, z * 0.028), 0.0085, 6, 4)
	_fur(m, Kit.get_mat("fur_dark"), 0.5, 0.034, 3, 0.085, 11)
	_band(m, Kit.get_mat("leather"), 0.505, 0.037, 0.026)
	return _root("reaver_greataxe", m, Vector3(0.3, 1.05, 0), true)


static func reaver_axe() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	var edge = Kit.get_mat("honed_edge")
	var dark = Kit.get_mat("dark_steel")
	_haft(m, Kit.get_mat("wood_dark"), -0.19, 0.61, 0.018)
	_wrap(m, Kit.get_mat("leather"), -0.12, 0.13, 0.0215, 8, 0.9)
	_band(m, iron, -0.185, 0.029, 0.03, 8)
	_bit(m, iron, edge, [Vector2(0.0, 0.575), Vector2(0.10, 0.555), Vector2(0.20, 0.625)], [Vector2(0.0, 0.47), Vector2(0.10, 0.475), Vector2(0.155, 0.285)], 0.038, 0.022, 0.78, [7])
	m.box(iron, Vector3(0, 0.523, 0), Vector3(0.058, 0.125, 0.054))
	# hammer poll behind
	m.frustum(iron, Vector3(-0.055, 0.525, 0), Vector2(0.05, 0.04), Vector2(0.066, 0.052), 0.05, Basis(Vector3.BACK, PI * 0.5))
	m.box(dark, Vector3(0, 0.463, 0), Vector3(0.066, 0.018, 0.062))
	m.box(dark, Vector3(0, 0.583, 0), Vector3(0.066, 0.018, 0.062))
	for z: float in [-1.0, 1.0]:
		m.box(iron, Vector3(0, 0.39, z * 0.0185), Vector3(0.018, 0.15, 0.007))
		for y in [0.345, 0.42]:
			m.sphere(dark, Vector3(0, y, z * 0.023), 0.007, 6, 4)
	_fur(m, Kit.get_mat("fur_dark"), 0.27, 0.026, 2, 0.06, 5)
	_band(m, Kit.get_mat("leather"), 0.274, 0.029, 0.02)
	return _root("reaver_axe", m, Vector3(0.2, 0.6, 0), true)


static func reaver_maul() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	var dark = Kit.get_mat("dark_steel")
	var stone = Kit.get_mat("river_stone")
	_haft(m, Kit.get_mat("wood_dark"), -0.46, 0.98, 0.0225)
	_wrap(m, Kit.get_mat("leather"), -0.27, 0.2, 0.0265, 13, 0.9)
	_band(m, iron, -0.46, 0.038, 0.05, 8)
	_band(m, dark, 0.21, 0.032, 0.024)
	# the stone, lying across the haft: a worn, uneven eight-sided block
	var cy := 0.83
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var rings: Array = []
	for st: Array in [[-0.185, 0.082], [-0.16, 0.106], [-0.06, 0.114], [0.06, 0.112], [0.16, 0.108], [0.185, 0.086]]:
		var ring := PackedVector3Array()
		for k in 8:
			var a := TAU * (k + 0.5) / 8.0
			var r: float = st[1] * rng.randf_range(0.94, 1.05)
			ring.append(Vector3(st[0], cy + cos(a) * r, sin(a) * r * 0.92))
		rings.append(ring)
	m.loft(stone, rings, false, true, true)
	# the harness: a hoop near each face, straps along the block, studs on the hoops
	for s: float in [-1.0, 1.0]:
		var hoop := Transform3D(Basis(Vector3.BACK, -PI * 0.5) * Basis(Vector3.UP, PI / 8.0), Vector3(s * 0.125, cy, 0))
		m.lathe(iron, hoop, [[0.10, -0.028], [0.124, -0.024], [0.127, 0.0], [0.124, 0.024], [0.10, 0.028]], 8, false, false)
		for k in 8:
			var a := TAU * k / 8.0
			var d := Vector3(0, cos(a), sin(a) * 0.96)
			m.cone(dark, Vector3(s * 0.125, cy, 0) + d * 0.112, Vector3(s * 0.125, cy, 0) + d * 0.15, 0.015, 4)
	for z: float in [-1.0, 1.0]:
		m.box(iron, Vector3(0, cy, z * 0.108), Vector3(0.26, 0.04, 0.014))
		m.box(iron, Vector3(0, cy - 0.13, z * 0.026), Vector3(0.05, 0.28, 0.012))
		m.sphere(dark, Vector3(0, cy, z * 0.115), 0.017, 8, 5)
		for y in [0.60, 0.68]:
			m.sphere(dark, Vector3(0, y, z * 0.034), 0.009, 6, 4)
	m.box(iron, Vector3(0, cy + 0.112, 0), Vector3(0.09, 0.022, 0.09))
	m.box(iron, Vector3(0, cy - 0.112, 0), Vector3(0.09, 0.022, 0.09))
	m.lathe(iron, Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0)), [[0.034, -0.01], [0.034, 0.025], [0.022, 0.045]], 8, false, true)
	_fur(m, Kit.get_mat("fur_dark"), 0.52, 0.035, 2, 0.08, 23)
	_band(m, Kit.get_mat("leather"), 0.525, 0.038, 0.026)
	return _root("reaver_maul", m, Vector3(0, 0.95, 0), true)


# --- Archer --------------------------------------------------------------------------------------------

## Bow limbs from the grip to the tip (upper half; the lower is its mirror): pale sapwood in front (-X),
## red heartwood on the string side.
static func _limbs(m, keys: Array, half_w: Array, depth: Array, per := 4) -> void:
	var sap = Kit.get_mat("yew_sap")
	var heart = Kit.get_mat("yew_heart")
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
			front.append(PackedVector3Array([p + z, p - nr * d * 0.55 + z * 0.8, p - nr * d * 0.55 - z * 0.8, p - z]))
			belly.append(PackedVector3Array([p + z, p + nr * d * 0.7 + z * 0.75, p + nr * d + z * 0.25, p + nr * d - z * 0.25, p + nr * d * 0.7 - z * 0.75, p - z]))
		m.loft(sap, front, false, true, true)
		m.loft(heart, belly, false, true, true)


## An antler tine: a bent, tapering horn.
static func _tine(m, keys: Array, r: float) -> void:
	var pts := _curve(keys, 3)
	_bar(m, Kit.get_mat("antler"), pts, _taper(pts.size(), r, r * 0.75, 0.001), _taper(pts.size(), r, r * 0.75, 0.001))


## Sinew wound round a limb at `p`, lying square to `dir`.
static func _binding(m, p: Vector3, dir: Vector3, r: float, h: float, mat_name := "sinew") -> void:
	var xf := Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())), p)
	var prof: Array = [[r * 0.85, -h * 0.5]]
	var turns := maxi(2, int(h / 0.008))
	for i in turns:
		var y := lerpf(-h * 0.5, h * 0.5, (i + 0.5) / turns)
		prof.append([r * 0.96, y - h / turns * 0.4])
		prof.append([r * 1.06, y])
	prof.append([r * 0.85, h * 0.5])
	m.lathe(Kit.get_mat(mat_name), xf, prof, 8, false, true)


static func hartshorn_longbow() -> Node3D:
	var m := Mesh_.new()
	var leather = Kit.get_mat("leather_dark")
	var keys := [Vector3(0, 0, 0), Vector3(0.006, 0.2, 0), Vector3(0.05, 0.48, 0), Vector3(0.125, 0.74, 0), Vector3(0.165, 0.9, 0)]
	_limbs(m, keys, [0.0175, 0.0085], [0.021, 0.010])
	_wrap(m, leather, -0.085, 0.085, 0.0245, 8, 0.95)
	for s: float in [1.0, -1.0]:
		_binding(m, Vector3(0.003, s * 0.1, 0), Vector3(0, 1, 0), 0.025, 0.03)
		_binding(m, Vector3(0.052, s * 0.49, 0), Vector3(0.24, s, 0), 0.019, 0.035)
		_binding(m, Vector3(0.115, s * 0.71, 0), Vector3(0.27, s, 0), 0.0165, 0.028)
		# horn nocks that curl forward, away from the archer
		_tine(m, [Vector3(0.158, s * 0.865, 0), Vector3(0.172, s * 0.925, 0), Vector3(0.158, s * 0.98, 0), Vector3(0.118, s * 1.01, 0)], 0.0145)
		_binding(m, Vector3(0.158, s * 0.862, 0), Vector3(0.24, s, 0), 0.0155, 0.022)
	# a single antler tine as the arrow rest, lashed above the grip
	_tine(m, [Vector3(0.0, 0.125, 0.014), Vector3(-0.012, 0.13, 0.034), Vector3(-0.02, 0.146, 0.052), Vector3(-0.022, 0.166, 0.058)], 0.0075)
	_string(m, [Vector3(0.18, 0.918, 0), Vector3(0.18, -0.918, 0)])
	# two owl feathers hung from the lower binding
	_feather(m, Vector3(0.0, -0.115, 0.024), 0.13, 0.03)
	_feather(m, Vector3(0.006, -0.115, 0.022), 0.10, -0.02)
	return _root("hartshorn_longbow", m, Vector3(0.16, 0.98, 0))


static func _string(m, pts: Array) -> void:
	for i in pts.size() - 1:
		m.rod(Kit.get_mat("sinew"), pts[i], pts[i + 1], 0.0032, 0.0032, 5)
	# the whipped middle, where the arrow sits
	m.rod(Kit.get_mat("leather_dark"), Vector3(pts[0].x if pts.size() == 2 else pts[1].x, -0.05, 0), Vector3(pts[0].x if pts.size() == 2 else pts[1].x, 0.05, 0), 0.0048, 0.0048, 6)


static func _feather(m, at: Vector3, length: float, lean: float) -> void:
	var d := Vector3(lean, -1, 0.12).normalized()
	_ribbon(m, Kit.get_mat("feather"), [at, at + d * length * 0.25, at + d * length * 0.7, at + d * length], [0.002, 0.013, 0.014, 0.001])
	m.rod(Kit.get_mat("antler"), at, at + d * length * 0.95, 0.0018, 0.001, 4)


static func hartshorn_shortbow() -> Node3D:
	var m := Mesh_.new()
	# a horn bow: set-back grip, deep working limbs, tips flicked forward
	var keys := [Vector3(0.012, 0, 0), Vector3(-0.012, 0.12, 0), Vector3(0.028, 0.29, 0), Vector3(0.112, 0.45, 0), Vector3(0.128, 0.55, 0), Vector3(0.082, 0.65, 0)]
	_limbs(m, keys, [0.021, 0.0115], [0.022, 0.010])
	_wrap(m, Kit.get_mat("leather"), -0.075, 0.075, 0.0255, 7, 0.95)
	for s: float in [1.0, -1.0]:
		_binding(m, Vector3(-0.007, s * 0.093, 0), Vector3(-0.12, s, 0), 0.0265, 0.03)
		_binding(m, Vector3(0.028, s * 0.29, 0), Vector3(0.42, s, 0), 0.023, 0.03)
		_binding(m, Vector3(0.108, s * 0.44, 0), Vector3(0.4, s, 0), 0.0195, 0.024)
		# antler plates along the back of the limbs, and tine tips
		_bar(m, Kit.get_mat("antler"), _curve([Vector3(-0.026, s * 0.135, 0), Vector3(-0.009, s * 0.205, 0), Vector3(0.012, s * 0.27, 0)], 3), _taper(7, 0.004, 0.006, 0.003), _taper(7, 0.013, 0.015, 0.010))
		_tine(m, [Vector3(0.095, s * 0.63, 0), Vector3(0.066, s * 0.68, 0), Vector3(0.022, s * 0.708, 0), Vector3(-0.026, s * 0.70, 0)], 0.0145)
		_binding(m, Vector3(0.094, s * 0.632, 0), Vector3(-0.5, s, 0), 0.0165, 0.018)
	_string(m, [Vector3(0.078, 0.665, 0), Vector3(0.143, 0.55, 0), Vector3(0.143, -0.55, 0), Vector3(0.078, -0.665, 0)])
	_feather(m, Vector3(-0.004, -0.108, 0.026), 0.10, -0.05)
	return _root("hartshorn_shortbow", m, Vector3(0.06, 0.68, 0))


static func hartshorn_spear() -> Node3D:
	var m := Mesh_.new()
	var steel = Kit.get_mat("cold_steel")
	var edge = Kit.get_mat("honed_edge")
	var dark = Kit.get_mat("dark_steel")
	_haft(m, Kit.get_mat("yew_heart"), -0.72, 0.98, 0.0165)
	_wrap(m, Kit.get_mat("leather_dark"), -0.13, 0.15, 0.0205, 9, 0.95)
	m.lathe(Kit.get_mat("antler"), Transform3D.IDENTITY, [[0.0, -0.83], [0.012, -0.80], [0.0225, -0.73], [0.023, -0.68], [0.018, -0.66]], 8, false, true)
	_binding(m, Vector3(0, -0.65, 0), Vector3.UP, 0.0205, 0.03)
	# socket with a ring at its mouth, then a leaf blade with a raised spine
	m.lathe(steel, Transform3D.IDENTITY, [[0.0235, 0.88], [0.0265, 0.89], [0.0265, 0.91], [0.0215, 0.925], [0.017, 1.04], [0.013, 1.10]], 10, false, true)
	m.sphere(dark, Vector3(0, 0.955, 0.0205), 0.006, 6, 4)
	_blade(m, steel, edge, [[1.06, -0.011, 0.011, 0.011, 0.003, 0.003, 0.0], [1.10, -0.026, 0.026, 0.0095, 0.012, 0.012, -0.3], [1.16, -0.037, 0.037, 0.008, 0.015, 0.015, -0.5],
			[1.26, -0.031, 0.031, 0.007, 0.014, 0.014, -0.5], [1.36, -0.018, 0.018, 0.006, 0.010, 0.010, -0.3], [1.44, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]])
	# two antler tines lashed on as the cross-piece
	for s: float in [-1.0, 1.0]:
		_tine(m, [Vector3(s * 0.01, 0.80, 0), Vector3(s * 0.06, 0.815, 0), Vector3(s * 0.105, 0.855, 0), Vector3(s * 0.118, 0.925, 0)], 0.0145)
		_tine(m, [Vector3(s * 0.062, 0.817, 0), Vector3(s * 0.085, 0.80, 0), Vector3(s * 0.112, 0.80, 0)], 0.009)
	_binding(m, Vector3(0, 0.80, 0), Vector3.UP, 0.0275, 0.06)
	_binding(m, Vector3(0, 0.70, 0), Vector3.UP, 0.0205, 0.02)
	_feather(m, Vector3(0.012, 0.69, 0.016), 0.13, 0.12)
	_feather(m, Vector3(-0.01, 0.69, 0.018), 0.10, -0.12)
	return _root("hartshorn_spear", m, Vector3(0, 1.44, 0))


# --- Assassin --------------------------------------------------------------------------------------------

static func sootsteel_dagger() -> Node3D:
	var m := Mesh_.new()
	var soot = Kit.get_mat("soot_steel")
	var edge = Kit.get_mat("honed_edge")
	_wrap(m, Kit.get_mat("cord_black"), -0.062, 0.05, 0.0155, 8, 0.85)
	# a ring to draw it by
	_ring(m, soot, Vector3(0, -0.092, 0), 0.02, 0.0055)
	_band(m, soot, -0.066, 0.019, 0.014, 8)
	for s: float in [-1.0, 1.0]:
		_bar(m, soot, [Vector3(0, 0.06, 0), Vector3(s * 0.026, 0.061, 0), Vector3(s * 0.05, 0.074, 0), Vector3(s * 0.058, 0.094, 0)], [0.010, 0.0085, 0.006, 0.0015], [0.015, 0.011, 0.007, 0.002])
	# narrow blade with a waist near the guard, wide shoulders, a needle point
	_blade(m, soot, edge, [[0.068, -0.0135, 0.0135, 0.0065, 0.003, 0.003, 0.2], [0.105, -0.0115, 0.0115, 0.0065, 0.003, 0.003, 0.5], [0.13, -0.021, 0.021, 0.0062, 0.0075, 0.0075, 0.55],
			[0.23, -0.0175, 0.0175, 0.0058, 0.0072, 0.0072, 0.5], [0.29, -0.013, 0.013, 0.0052, 0.0085, 0.0085, 0.0], [0.41, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]])
	return _root("sootsteel_dagger", m, Vector3(0, 0.41, 0))


## A ring in the XY plane.
static func _ring(m, mat, at: Vector3, r: float, t: float) -> void:
	var n := 12
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		m.rod(mat, at + Vector3(cos(a), sin(a), 0) * r, at + Vector3(cos(b), sin(b), 0) * r, t, t, 6)


static func sootsteel_hooked_knife() -> Node3D:
	var m := Mesh_.new()
	var soot = Kit.get_mat("soot_steel")
	var edge = Kit.get_mat("honed_edge")
	_wrap(m, Kit.get_mat("cord_black"), -0.06, 0.048, 0.016, 7, 0.8)
	_ring(m, soot, Vector3(-0.004, -0.088, 0), 0.021, 0.006)
	_band(m, soot, -0.063, 0.019, 0.014, 8)
	_bar(m, soot, [Vector3(-0.026, 0.05, 0), Vector3(0.0, 0.056, 0), Vector3(0.036, 0.058, 0), Vector3(0.05, 0.048, 0)], [0.004, 0.009, 0.008, 0.003], [0.009, 0.014, 0.011, 0.005])
	# the blade bends forward like a claw: sharp inside the curve (+X)
	_blade(m, soot, edge, [[0.06, -0.016, 0.014, 0.0065, 0.002, 0.007, 0.2], [0.11, -0.022, 0.017, 0.0064, 0.002, 0.012, 0.45], [0.17, -0.021, 0.021, 0.006, 0.002, 0.013, 0.5],
			[0.225, -0.008, 0.034, 0.0055, 0.002, 0.013, 0.45], [0.27, 0.018, 0.054, 0.0048, 0.002, 0.012, 0.3], [0.30, 0.05, 0.076, 0.0036, 0.002, 0.010, 0.0], [0.305, 0.104, 0.104, 0.0, 0.0, 0.0, 0.0]])
	# the stained groove
	for z: float in [-1.0, 1.0]:
		var pts := _curve([Vector3(-0.01, 0.085, z * 0.0052), Vector3(-0.0125, 0.135, z * 0.0052), Vector3(-0.007, 0.19, z * 0.005), Vector3(0.012, 0.24, z * 0.0042)], 3)
		_bar(m, Kit.get_mat("venom_stain"), pts, _taper(pts.size(), 0.0015, 0.0034, 0.001), _taper(pts.size(), 0.0014, 0.002, 0.001))
	return _root("sootsteel_hooked_knife", m, Vector3(0.05, 0.30, 0), true)


static func sootsteel_shortsword() -> Node3D:
	var m := Mesh_.new()
	var soot = Kit.get_mat("soot_steel")
	var edge = Kit.get_mat("honed_edge")
	var dark = Kit.get_mat("dark_steel")
	_wrap(m, Kit.get_mat("cord_black"), -0.09, 0.075, 0.017, 10, 0.8)
	m.lathe(soot, Transform3D(Basis.from_scale(Vector3(1.2, 1, 0.85)), Vector3(0, -0.105, 0)), [[0.012, -0.022], [0.021, -0.010], [0.021, 0.008], [0.015, 0.016]], 8, false, true)
	# short guard: one arm bent down over the fingers, one up to catch a blade
	_bar(m, soot, _curve([Vector3(0, 0.088, 0), Vector3(0.036, 0.086, 0), Vector3(0.06, 0.07, 0), Vector3(0.066, 0.044, 0)], 2), _taper(7, 0.011, 0.008, 0.004), _taper(7, 0.016, 0.011, 0.006))
	_bar(m, soot, _curve([Vector3(0, 0.088, 0), Vector3(-0.034, 0.09, 0), Vector3(-0.052, 0.106, 0), Vector3(-0.056, 0.13, 0)], 2), _taper(7, 0.011, 0.008, 0.002), _taper(7, 0.016, 0.010, 0.003))
	m.box(dark, Vector3(0, 0.089, 0), Vector3(0.034, 0.028, 0.038))
	# single edge (+X), straight back that is clipped to the point
	_blade(m, soot, edge, [[0.10, -0.017, 0.018, 0.0072, 0.002, 0.004, 0.2], [0.135, -0.017, 0.018, 0.0072, 0.002, 0.004, 0.5], [0.14, -0.018, 0.024, 0.007, 0.002, 0.012, 0.55],
			[0.36, -0.018, 0.024, 0.0066, 0.002, 0.013, 0.55], [0.53, -0.018, 0.028, 0.0062, 0.002, 0.016, 0.4], [0.58, -0.017, 0.0285, 0.006, 0.004, 0.018, 0.0],
			[0.66, -0.002, 0.024, 0.0048, 0.006, 0.014, 0.0], [0.735, 0.0165, 0.0165, 0.0, 0.0, 0.0, 0.0]])
	# teeth cut in the back, near the guard
	for i in 3:
		m.box(dark, Vector3(-0.0185, 0.175 + i * 0.024, 0), Vector3(0.007, 0.009, 0.011), Basis(Vector3.BACK, 0.5))
	return _root("sootsteel_shortsword", m, Vector3(0.0165, 0.735, 0), true)
