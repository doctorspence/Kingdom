extends RefCounted
## Tier 2 weapons: three for each of the Martial's four paths (owner, 2026-12-28).
## Plain 12th-century arms (owner: "make the weapons more 12th century medieval. we doing low fantasy"):
## no spikes, fur, antlers, ring pommels or fancy guards. A path shows in the kind of weapon and one small thing:
##   Knight     "Unsworn"     sword, kite shield and war sword; the painted device is scraped off the shield
##   Barbarian  "Reaver's"    broad axe, bearded axe and siege maul: ash hafts, plain iron
##   Archer     "Hartshorn"   yew self bows and a winged spear, tipped with stag's horn
##   Assassin   "Blackened"   dagger, pruning hook and seax, darkened over a flame so they don't glint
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
	out.append(_entry("sootsteel_hooked_knife", "Blackened Pruning Hook", "Daggers", "subclass_rogue", MAIN, Vector2i(1, 2), 1.0, 170,
			"weapon_steel_dagger", 17.0, {"crit_chance": 0.1, "poise_damage": 5.0, "status": 2, "status_amount": 14.0},
			"It cut vines once. What is dried on it now is not sap."))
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


# --- Knight ---------------------------------------------------------------------------------------

## A pommel in the shape of a brazil nut: a flat-bellied half round, wide in the plane of the blade.
static func _nut(m, mat, y: float, r: float) -> void:
	m.lathe(mat, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.5)), Vector3(0, y, 0)),
			[[r * 0.45, 0.004], [r * 0.95, -0.002], [r, -r * 0.18], [r * 0.86, -r * 0.45], [r * 0.5, -r * 0.7], [0.0, -r * 0.78]], 16, true, true)


## A straight cross: a square bar, a little thinner toward the ends.
static func _cross(m, mat, y: float, half: float, h: float, d: float) -> void:
	_bar(m, mat, [Vector3(-half, y, 0), Vector3(-half * 0.5, y, 0), Vector3(0, y, 0), Vector3(half * 0.5, y, 0), Vector3(half, y, 0)],
			[h * 0.8, h * 0.9, h, h * 0.9, h * 0.8], [d * 0.72, d * 0.85, d, d * 0.85, d * 0.72])


## A knightly blade of the time: broad and flat, one long shallow fuller, a rounded cutting point.
static func _knight_blade(m, core, edge, y0: float, length: float, w: float, t: float) -> void:
	var st: Array = []
	for u: float in [0.0, 0.25, 0.5, 0.72, 0.8, 0.9]:
		var hw := w * (1.0 - 0.3 * u)
		st.append([y0 + length * u, -hw, hw, t * (1.0 - 0.3 * u), hw * 0.34, hw * 0.34, 0.55 if u < 0.7 else (0.3 if u < 0.75 else 0.0)])
	var end := w * 0.73
	for q: Array in [[0.945, 0.86], [0.972, 0.62], [0.99, 0.32]]:
		st.append([y0 + length * q[0], -end * q[1], end * q[1], t * 0.6 * q[1], end * q[1] * 0.4, end * q[1] * 0.4, 0.0])
	st.append([y0 + length, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	_blade(m, core, edge, st)


static func unsworn_longsword() -> Node3D:
	var m := Mesh_.new()
	var steel = Kit.get_mat("cold_steel")
	var iron = Kit.get_mat("dark_steel")
	_wrap(m, Kit.get_mat("leather_dark"), -0.075, 0.066, 0.0165, 6, 0.72)
	_nut(m, iron, -0.076, 0.036)
	_cross(m, iron, 0.075, 0.105, 0.0095, 0.0125)
	_knight_blade(m, steel, Kit.get_mat("honed_edge"), 0.083, 0.80, 0.0275, 0.0055)
	return _root("unsworn_longsword", m, Vector3(0, 0.883, 0))


static func unsworn_greatsword() -> Node3D:
	var m := Mesh_.new()
	var steel = Kit.get_mat("cold_steel")
	var iron = Kit.get_mat("dark_steel")
	_wrap(m, Kit.get_mat("leather_dark"), -0.215, 0.115, 0.0175, 12, 0.74)
	_band(m, Kit.get_mat("rawhide"), -0.05, 0.0195, 0.022)
	_nut(m, iron, -0.216, 0.044)
	_cross(m, iron, 0.125, 0.135, 0.011, 0.0145)
	_knight_blade(m, steel, Kit.get_mat("honed_edge"), 0.135, 1.02, 0.0315, 0.0062)
	return _root("unsworn_greatsword", m, Vector3(0, 1.155, 0))


## Half widths of the kite shield from its round top to its foot (y, half width).
const SHIELD_ROWS := [[0.335, 0.02], [0.33, 0.07], [0.312, 0.125], [0.28, 0.175], [0.23, 0.215], [0.16, 0.243], [0.07, 0.25], [-0.03, 0.238],
		[-0.15, 0.205], [-0.28, 0.158], [-0.41, 0.103], [-0.52, 0.052], [-0.575, 0.02], [-0.585, 0.004]]
## Held slanted, foot down past the elbow, as the straps of a kite shield let you.
const SHIELD_SLANT := -0.9


static func _swell(x: float, _y: float) -> float:
	return 0.045 - x * x * 1.35


## Shield design frame (x right, y up, z out of the face) to the held frame.
static func shield_frame() -> Transform3D:
	var zb := W.SHIELD_BASIS * Basis(Vector3.BACK, SHIELD_SLANT)
	return Transform3D(zb, zb * Vector3(0, 0, 0.075))


static func unsworn_shield() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	var wood = Kit.get_mat("wood_dark")
	var field = Kit.get_mat("shield_field")
	var bare = Kit.get_mat("wood_scraped")
	var hide = Kit.get_mat("rawhide")
	var xf := shield_frame()
	var cols := 10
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
			m.quad(field, front[j][i], front[j][i + 1], front[j + 1][i + 1], front[j + 1][i], ins)
			m.quad(wood, back[j][i], back[j][i + 1], back[j + 1][i + 1], back[j + 1][i], ins)
	# a rawhide edging, stitched on
	var edge_pts: Array = []
	for r: Array in SHIELD_ROWS:
		edge_pts.append(Vector2(r[1], r[0]))
	for j in range(SHIELD_ROWS.size() - 1, -1, -1):
		edge_pts.append(Vector2(-SHIELD_ROWS[j][1], SHIELD_ROWS[j][0]))
	var cen := Vector2(0, -0.05)
	var secs: Array = []
	for p: Vector2 in edge_pts:
		var o := p + (p - cen).normalized() * 0.005
		var q := p + (cen - p).normalized() * 0.013
		secs.append([xf * Vector3(o.x, o.y, _swell(p.x, p.y) - 0.017), xf * Vector3(o.x, o.y, _swell(p.x, p.y) + 0.003),
				xf * Vector3(q.x, q.y, _swell(q.x, q.y) + 0.005), xf * Vector3(q.x, q.y, _swell(q.x, q.y) - 0.017)])
	for i in secs.size():
		var a: Array = secs[i]
		var b: Array = secs[(i + 1) % secs.size()]
		var ins2: Vector3 = (a[0] + a[2] + b[0] + b[2]) * 0.25
		for k in 4:
			m.quad(hide, a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k], ins2)
	var run := 0.0
	for i in edge_pts.size():
		var from: Vector2 = edge_pts[i]
		var to: Vector2 = edge_pts[(i + 1) % edge_pts.size()]
		var d := from.distance_to(to)
		while run < d:
			var at := from.lerp(to, run / d)
			var n := (cen - at).normalized()
			var s1 := at + n * 0.008
			var s2 := at + n * 0.019
			m.rod(wood, xf * Vector3(s1.x, s1.y, _swell(s1.x, s1.y) + 0.005), xf * Vector3(s2.x, s2.y, _swell(s2.x, s2.y) + 0.004), 0.0022, 0.0022, 4)
			run += 0.045
		run -= d
	# where the painted device was: scraped back to the board in ragged knife strokes, below the boss
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 46:
		var a := rng.randf() * TAU
		var far := sqrt(rng.randf())
		var mid := Vector2(cos(a) * 0.088, sin(a) * 0.105) * far + Vector2(0, -0.165)
		var run_y := rng.randf_range(0.018, 0.05) * (1.15 - far * 0.6)
		var lean := rng.randf_range(0.05, 0.3)
		var w := rng.randf_range(0.0022, 0.0055)
		var c: Array = []
		for q3: Vector2 in [Vector2(-w * 0.3, -run_y), Vector2(w, -run_y * 0.2), Vector2(w * 0.4, run_y), Vector2(-w, run_y * 0.3)]:
			var at := mid + Vector2(q3.x + q3.y * lean, q3.y)
			c.append(xf * Vector3(at.x, at.y, _swell(at.x, at.y) + 0.0012 + i * 0.00002))
		m.quad(bare, c[0], c[1], c[2], c[3], xf * Vector3(0, -0.17, -0.2))
	# iron boss, nailed on
	var boss := Vector3(0, 0.06, _swell(0.0, 0.0) - 0.002)
	m.lathe(iron, Transform3D(xf.basis * Basis(Vector3.RIGHT, PI / 2), xf * boss), [[0.085, 0.0], [0.084, 0.005], [0.056, 0.008], [0.054, 0.022], [0.040, 0.040], [0.018, 0.050], [0.0, 0.052]], 18, true, false)
	for k in 6:
		var a3 := TAU * (k + 0.5) / 6.0
		m.sphere(iron, xf * (boss + Vector3(cos(a3) * 0.071, sin(a3) * 0.071, 0.007)), 0.006, 6, 4)
	# back: the strap for the forearm (the handle is made by shield_hold.gd)
	var plain := Transform3D(W.SHIELD_BASIS, W.SHIELD_BASIS * Vector3(0, 0, 0.075))
	m.box(Kit.get_mat("leather"), plain * Vector3(0, -0.16, -0.035), Vector3(0.07, 0.03, 0.05), plain.basis)
	return _root("shield_unsworn", m, Vector3.ZERO)


# --- Barbarian --------------------------------------------------------------------------------------

## A long-hafted broad axe: a wide, thin, crescent blade on plain ash. All reach and edge.
static func reaver_greataxe() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	_haft(m, Kit.get_mat("ash_wood"), -0.44, 0.965, 0.0175)
	_wrap(m, Kit.get_mat("leather_dark"), -0.24, -0.02, 0.0205, 8, 0.9)
	_bit(m, iron, Kit.get_mat("honed_edge"), [Vector2(0.01, 0.925), Vector2(0.10, 0.905), Vector2(0.185, 1.03)], [Vector2(0.01, 0.855), Vector2(0.10, 0.865), Vector2(0.185, 0.715)], 0.042, 0.0135, 0.86)
	_socket(m, iron, 0.89, 0.075, 0.027)
	m.box(Kit.get_mat("wood_dark"), Vector3(0, 0.966, 0), Vector3(0.007, 0.006, 0.026))
	return _root("reaver_greataxe", m, Vector3(0.2, 0.97, 0), true)


## The eye of an axe: iron folded round the haft, a flat poll behind.
static func _socket(m, mat, y: float, h: float, r: float) -> void:
	m.lathe(mat, Transform3D(Basis.from_scale(Vector3(1.15, 1, 0.86)), Vector3(0, y, 0)), [[r * 0.8, -h * 0.5], [r, -h * 0.44], [r * 1.04, 0.0], [r, h * 0.44], [r * 0.8, h * 0.5]], 12, true, true)
	m.box(mat, Vector3(-r * 0.95, y, 0), Vector3(r * 0.6, h * 0.86, r * 1.1))


static func reaver_axe() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	_haft(m, Kit.get_mat("ash_wood"), -0.17, 0.565, 0.0155)
	_wrap(m, Kit.get_mat("leather_dark"), -0.09, 0.09, 0.0185, 7, 0.9)
	# bearded: the blade drops well below the eye
	_bit(m, iron, Kit.get_mat("honed_edge"), [Vector2(0.01, 0.535), Vector2(0.08, 0.525), Vector2(0.145, 0.56)], [Vector2(0.01, 0.468), Vector2(0.085, 0.47), Vector2(0.125, 0.352)], 0.018, 0.0125, 0.84)
	_socket(m, iron, 0.502, 0.07, 0.0235)
	return _root("reaver_axe", m, Vector3(0.14, 0.5, 0), true)


## A stake maul off a siege line: an oak block with two iron hoops.
static func reaver_maul() -> Node3D:
	var m := Mesh_.new()
	var iron = Kit.get_mat("reaver_iron")
	var oak = Kit.get_mat("oak_block")
	var cy := 0.83
	_haft(m, Kit.get_mat("ash_wood"), -0.44, 0.955, 0.019)
	_wrap(m, Kit.get_mat("leather_dark"), -0.24, -0.02, 0.022, 8, 0.9)
	var side := Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0, cy, 0))
	m.lathe(oak, side, [[0.066, -0.155], [0.078, -0.147], [0.080, -0.10], [0.083, 0.0], [0.080, 0.10], [0.078, 0.147], [0.066, 0.155]], 14, true, true)
	for s: float in [-1.0, 1.0]:
		m.lathe(iron, Transform3D(side.basis, Vector3(s * 0.118, cy, 0)), [[0.078, -0.019], [0.0855, -0.018], [0.0865, 0.0], [0.0855, 0.018], [0.078, 0.019]], 14, true, false)
		for k in 3:
			var a := TAU * k / 3.0 + 0.5
			m.sphere(iron, Vector3(s * 0.118, cy + cos(a) * 0.086, sin(a) * 0.086), 0.0065, 6, 4)
	m.box(Kit.get_mat("wood_dark"), Vector3(0, 0.956, 0), Vector3(0.007, 0.006, 0.028))
	return _root("reaver_maul", m, Vector3(0, 0.93, 0), true)


# --- Archer --------------------------------------------------------------------------------------------

## Bow limbs from the grip to the tip (upper half; the lower is its mirror): pale sapwood in front (-X),
## darker heartwood on the string side, as a yew stave is cut.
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
			front.append(PackedVector3Array([p + z, p - nr * d * 0.5 + z * 0.8, p - nr * d * 0.5 - z * 0.8, p - z]))
			belly.append(PackedVector3Array([p + z, p + nr * d * 0.7 + z * 0.75, p + nr * d + z * 0.25, p + nr * d - z * 0.25, p + nr * d * 0.7 - z * 0.75, p - z]))
		m.loft(sap, front, false, true, true)
		m.loft(heart, belly, false, true, true)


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


## A cap of stag's horn on the end of a limb, grooved for the string.
static func _nock(m, p: Vector3, dir: Vector3, r: float) -> void:
	var xf := Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())), p)
	m.lathe(Kit.get_mat("antler"), xf, [[r, 0.0], [r * 1.08, 0.012], [r * 0.95, 0.022], [r * 0.7, 0.026], [r * 0.9, 0.031], [r * 0.7, 0.043], [0.0, 0.056]], 8, true, true)


static func _string(m, x: float, half: float) -> void:
	m.rod(Kit.get_mat("sinew"), Vector3(x, -half, 0), Vector3(x, half, 0), 0.0026, 0.0026, 5)
	m.rod(Kit.get_mat("leather_dark"), Vector3(x, -0.05, 0), Vector3(x, 0.05, 0), 0.0038, 0.0038, 6)


static func hartshorn_longbow() -> Node3D:
	var m := Mesh_.new()
	_limbs(m, [Vector3(0, 0, 0), Vector3(0.008, 0.2, 0), Vector3(0.044, 0.48, 0), Vector3(0.108, 0.74, 0), Vector3(0.158, 0.89, 0)], [0.0165, 0.008], [0.020, 0.009])
	_wrap(m, Kit.get_mat("leather_dark"), -0.06, 0.06, 0.0225, 6, 0.9)
	for s: float in [1.0, -1.0]:
		_binding(m, Vector3(0.0025, s * 0.069, 0), Vector3(0, 1, 0), 0.0225, 0.016)
		_binding(m, Vector3(0.079, s * 0.63, 0), Vector3(0.25, s, 0), 0.0155, 0.018)
		_nock(m, Vector3(0.158, s * 0.885, 0), Vector3(0.3, s, 0), 0.0115)
	_string(m, 0.17, 0.912)
	return _root("hartshorn_longbow", m, Vector3(0.17, 0.94, 0))


## The common bow of the time: short, flat, a single stave.
static func hartshorn_shortbow() -> Node3D:
	var m := Mesh_.new()
	_limbs(m, [Vector3(0, 0, 0), Vector3(0.006, 0.12, 0), Vector3(0.036, 0.32, 0), Vector3(0.09, 0.50, 0), Vector3(0.128, 0.59, 0)], [0.021, 0.0085], [0.016, 0.008])
	_wrap(m, Kit.get_mat("leather"), -0.055, 0.055, 0.0225, 5, 0.95)
	for s: float in [1.0, -1.0]:
		_binding(m, Vector3(0.03, s * 0.29, 0), Vector3(0.2, s, 0), 0.0195, 0.022)
		_nock(m, Vector3(0.128, s * 0.585, 0), Vector3(0.36, s, 0), 0.0115)
	_string(m, 0.14, 0.612)
	return _root("hartshorn_shortbow", m, Vector3(0.14, 0.63, 0))


## A winged hunting spear: ash shaft, a long iron socket with two short lugs, a leaf blade.
static func hartshorn_spear() -> Node3D:
	var m := Mesh_.new()
	var steel = Kit.get_mat("cold_steel")
	var iron = Kit.get_mat("reaver_iron")
	_haft(m, Kit.get_mat("ash_wood"), -0.72, 0.95, 0.0155)
	_wrap(m, Kit.get_mat("leather_dark"), -0.11, 0.13, 0.0185, 8, 0.95)
	m.lathe(Kit.get_mat("antler"), Transform3D.IDENTITY, [[0.0, -0.785], [0.011, -0.765], [0.0195, -0.715], [0.0205, -0.68], [0.017, -0.67]], 10, true, true)
	m.lathe(iron, Transform3D.IDENTITY, [[0.019, 0.84], [0.0235, 0.845], [0.0225, 0.87], [0.0195, 0.95], [0.0135, 1.04], [0.0115, 1.08]], 12, true, true)
	for s: float in [-1.0, 1.0]:
		_bar(m, iron, [Vector3(s * 0.016, 0.918, 0), Vector3(s * 0.045, 0.914, 0), Vector3(s * 0.068, 0.922, 0)], [0.014, 0.0085, 0.0125], [0.0075, 0.0055, 0.0045])
	m.sphere(iron, Vector3(0, 0.862, 0.021), 0.0055, 6, 4)
	_blade(m, steel, Kit.get_mat("honed_edge"), [[1.055, -0.010, 0.010, 0.010, 0.003, 0.003, 0.0], [1.085, -0.021, 0.021, 0.0085, 0.009, 0.009, -0.3], [1.14, -0.0305, 0.0305, 0.007, 0.011, 0.011, -0.5],
			[1.22, -0.027, 0.027, 0.0062, 0.010, 0.010, -0.5], [1.32, -0.016, 0.016, 0.005, 0.007, 0.007, -0.3], [1.385, -0.006, 0.006, 0.003, 0.003, 0.003, 0.0], [1.405, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]])
	return _root("hartshorn_spear", m, Vector3(0, 1.405, 0))


# --- Assassin --------------------------------------------------------------------------------------------

## A two-edged dagger made like a small sword, blackened over a flame.
static func sootsteel_dagger() -> Node3D:
	var m := Mesh_.new()
	var soot = Kit.get_mat("soot_steel")
	_wrap(m, Kit.get_mat("leather_dark"), -0.056, 0.05, 0.0145, 6, 0.75)
	_nut(m, soot, -0.057, 0.0235)
	_cross(m, soot, 0.056, 0.05, 0.007, 0.0105)
	_blade(m, soot, Kit.get_mat("worn_edge"), [[0.062, -0.0165, 0.0165, 0.005, 0.0045, 0.0045, 0.0], [0.17, -0.0145, 0.0145, 0.0048, 0.004, 0.004, 0.0], [0.27, -0.0105, 0.0105, 0.0042, 0.0035, 0.0035, 0.0],
			[0.33, -0.006, 0.006, 0.003, 0.0025, 0.0025, 0.0], [0.365, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]])
	return _root("sootsteel_dagger", m, Vector3(0, 0.365, 0))


## A pruning hook with a wooden handle: a farm tool, ground sharper than any vine needs.
static func sootsteel_hooked_knife() -> Node3D:
	var m := Mesh_.new()
	var soot = Kit.get_mat("soot_steel")
	var wood = Kit.get_mat("wood_dark")
	m.lathe(wood, Transform3D(Basis.from_scale(Vector3(1.1, 1, 0.8)), Vector3.ZERO), [[0.012, -0.072], [0.0185, -0.064], [0.0175, -0.03], [0.0155, 0.01], [0.0165, 0.042], [0.014, 0.054]], 10, true, true)
	_band(m, soot, 0.05, 0.0175, 0.014)
	for y in [-0.03, 0.012]:
		m.sphere(soot, Vector3(0, y, 0.0125), 0.0045, 6, 4)
		m.sphere(soot, Vector3(0, y, -0.0125), 0.0045, 6, 4)
	# sharp inside the curve (+X); dried poison darkens the flat
	_blade(m, soot, Kit.get_mat("worn_edge"), [[0.055, -0.012, 0.010, 0.0048, 0.002, 0.0035, 0.0], [0.10, -0.017, 0.013, 0.0046, 0.002, 0.005, 0.0], [0.155, -0.018, 0.017, 0.0044, 0.002, 0.006, 0.0],
			[0.195, -0.013, 0.025, 0.004, 0.002, 0.007, 0.0], [0.215, -0.005, 0.034, 0.0036, 0.002, 0.007, 0.0], [0.232, 0.007, 0.046, 0.003, 0.002, 0.006, 0.0], [0.246, 0.025, 0.058, 0.0024, 0.002, 0.005, 0.0], [0.255, 0.048, 0.067, 0.0016, 0.002, 0.003, 0.0], [0.257, 0.074, 0.074, 0.0, 0.0, 0.0, 0.0]])
	for z: float in [-1.0, 1.0]:
		var pts := _curve([Vector3(-0.004, 0.075, z * 0.0042), Vector3(-0.004, 0.125, z * 0.0042), Vector3(0.002, 0.175, z * 0.0038), Vector3(0.016, 0.212, z * 0.0032)], 3)
		_bar(m, Kit.get_mat("venom_stain"), pts, _taper(pts.size(), 0.003, 0.0065, 0.002), _taper(pts.size(), 0.0008, 0.0008, 0.0004))
	return _root("sootsteel_hooked_knife", m, Vector3(0.03, 0.24, 0), true)


## A long seax: one edge, a thick straight back that breaks down to the point, no guard at all.
static func sootsteel_shortsword() -> Node3D:
	var m := Mesh_.new()
	var soot = Kit.get_mat("soot_steel")
	var wood = Kit.get_mat("wood_dark")
	m.lathe(wood, Transform3D(Basis.from_scale(Vector3(1.2, 1, 0.78)), Vector3.ZERO), [[0.013, -0.10], [0.0185, -0.092], [0.0165, -0.06], [0.0145, 0.0], [0.0155, 0.06], [0.0165, 0.074]], 10, true, true)
	_band(m, Kit.get_mat("antler"), 0.078, 0.0195, 0.014)
	_band(m, Kit.get_mat("antler"), -0.099, 0.0195, 0.012)
	_binding(m, Vector3(0, 0.055, 0), Vector3.UP, 0.0178, 0.018)
	_blade(m, soot, Kit.get_mat("worn_edge"), [[0.083, -0.016, 0.017, 0.0062, 0.002, 0.005, 0.0], [0.10, -0.0175, 0.020, 0.0062, 0.002, 0.007, 0.35], [0.30, -0.0185, 0.0225, 0.0058, 0.002, 0.008, 0.35],
			[0.46, -0.020, 0.024, 0.0054, 0.002, 0.009, 0.3], [0.485, -0.020, 0.024, 0.0053, 0.002, 0.009, 0.0], [0.55, -0.005, 0.021, 0.0042, 0.003, 0.008, 0.0], [0.60, 0.007, 0.0165, 0.0028, 0.002, 0.005, 0.0], [0.625, 0.013, 0.013, 0.0, 0.0, 0.0, 0.0]])
	return _root("sootsteel_shortsword", m, Vector3(0.013, 0.625, 0), true)
