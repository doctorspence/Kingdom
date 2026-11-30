extends Node
## Highcrown routes R1 to R8 (docs/highcrown/MASTER_PLAN.md section 3) as data, and a check that
## walks them with a real body (capsule r 0.35, 1.8 m, the player's size, 45 degree floor angle).
##
## Each route is a list of LEGS (ordered waypoints, one per stair, door or bend; coordinates come
## from levels/highcrown/highcrown_layout.gd, the plan's C-numbers are in the names). A waypoint
## with y = NAN is "on the ground there". status:
##   "built"   the leg exists today; the check walks it (and back, when two_way) and any
##             fall, stuck or wrong floor level is a problem;
##   "planned" not built yet ("stage" says which): skipped with a note. When its stage lands,
##             change status to "built" (and fix its waypoints if the build differs: the numbers
##             here come from the plan). `all` on the command line walks the planned legs too and
##             reports them as information only.
## The locks (fog gates, shortcut gates, secret walls) are taken out first: this is about the
## building. tests/highcrown_locks_check.gd tests the locks themselves.
##   Godot_console --headless --path . --script res://tests/run.gd -- highcrown_routes [all] [only:R3] [noback]

const L := preload("res://levels/highcrown/highcrown_layout.gd")
const N := NAN
const SCENE := "res://levels/highcrown/highcrown.tscn"
const RADIUS := 0.35
const HEIGHT := 1.8
const SPEED := 5.0
const GRAVITY := 22.0
const DT := 1.0 / 60.0

var scene: Node
var terrain: ZoneTerrain
var space: PhysicsDirectSpaceState3D
var body: CharacterBody3D
var problems: Array[String] = []
var info_problems: Array[String] = []
var walked := 0
var skipped := 0


# ==== the data =====================================================================================

static func _leg(name_: String, pts: Array, status := "built", stage := 0, two_way := true, note := "") -> Dictionary:
	return {"name": name_, "pts": pts, "status": status, "stage": stage, "two_way": two_way, "note": note}


static func _planned(name_: String, stage: int, pts: Array, note := "") -> Dictionary:
	return _leg(name_, pts, "planned", stage, true, note)


static func gate_pos(name_: String) -> Vector2:
	for g: Array in L.GATES:
		if g[0] == name_:
			return Vector2(g[1], g[2])
	return Vector2.ZERO


static func hall(name_: String) -> Array:
	for h: Array in L.HALLS:
		if h[0] == name_:
			return h
	return []


static func room(name_: String) -> Array:
	for r: Array in L.ROOMS:
		if r[0] == name_:
			return r
	return []


static func tunnel(name_: String) -> Array:
	for t: Array in L.TUNNELS:
		if t[0] == name_:
			return t[1]
	return []


static func stair_at(x: float, z: float, y: float) -> Array:
	for s: Array in L.STAIRS:
		var a: Vector3 = s[0]
		if absf(a.x - x) < 0.6 and absf(a.z - z) < 0.6 and absf(a.y - y) < 0.6:
			return s
	return []


## Where a stair's top lands on the wall walk beside it (the closest point of a wall run at that height).
static func beside(top: Vector3, width: float) -> Variant:
	var best: Variant = null
	var best_d := INF
	for w: Array in L.WALLS:
		if absf(float(w[2]) - top.y) > 1.0:
			continue
		var a: Vector2 = w[0]
		var b: Vector2 = w[1]
		var p := Vector2(top.x, top.z)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var foot := a.lerp(b, t)
		var d := foot.distance_to(p)
		if d < float(w[3]) * 0.5 + width * 0.5 + 0.8 and d < best_d:
			best_d = d
			best = Vector3(foot.x, w[2], foot.y)
	return best


## Up a stair: 2.5 m before its foot, the foot, near its top, then onto the walk beside it (or its exit).
static func stair_up(s: Array) -> Array:
	var a: Vector3 = s[0]
	var b: Vector3 = s[1]
	var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var o: Dictionary = s[3] if s.size() > 3 else {}
	var off: Variant = o.get("exit", null)
	if off == null:
		off = beside(b, s[2])
	return [a - dir * 2.5, a + dir * 0.3, b - dir * 0.8, off if off != null else b + dir * 1.5]


## Where a hall's door is: [outside point, inside point] (xz).
static func door(h: Array, side: String, offset: float, out := 2.5, inside := 2.5) -> Array:
	var c := Vector2(h[1], h[2])
	var w: float = h[4]
	var d: float = h[5]
	match side:
		"n": return [Vector2(c.x + offset, c.y - d * 0.5 - out), Vector2(c.x + offset, c.y - d * 0.5 + inside)]
		"s": return [Vector2(c.x + offset, c.y + d * 0.5 + out), Vector2(c.x + offset, c.y + d * 0.5 - inside)]
		"e": return [Vector2(c.x + w * 0.5 + out, c.y + offset), Vector2(c.x + w * 0.5 - inside, c.y + offset)]
		_: return [Vector2(c.x - w * 0.5 - out, c.y + offset), Vector2(c.x - w * 0.5 + inside, c.y + offset)]


## Points on a circle round `c` (radius r) from angle a to b degrees (phi runs from +x toward +z), the
## height going linearly from ya to yb. For walking a spiral stair (stage 2/3 legs).
static func arc(c: Vector2, r: float, a: float, b: float, ya: float, yb: float, step := 12.0) -> Array:
	var out: Array = []
	var n := maxi(1, ceili(absf(b - a) / step))
	for i in n + 1:
		var f := float(i) / n
		var phi := deg_to_rad(lerpf(a, b, f))
		out.append(Vector3(c.x + r * cos(phi), lerpf(ya, yb, f), c.y + r * sin(phi)))
	return out


## Up a spiral stair of CastleWorks._spiral (spec `sp` round `c`): the walking line at radius `r`, from
## the foot to the top (after `turns_frac` of its turns, 1.0 = all of them).
static func helix(c: Vector2, sp: Dictionary, r: float, step := 12.0) -> Array:
	var phi0 := float(sp.get("phi0", 0.0))
	var dirn := float(sp.get("turn", 1))
	var total := float(sp.turns) * 360.0
	return arc(c, r, phi0, phi0 + dirn * total, float(sp.from), float(sp.to), step)


static func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _hall_floor(h: Array, terrain_y: float) -> float:
	return terrain_y


## The routes. `terrain_y(x, z)` is only used for the few waypoints that need a number (hall floors),
## so the data can also be read without a scene (a callable returning NAN is fine).
static func routes() -> Array:
	var db0: Vector3 = L.DRAWBRIDGE[0]
	var db1: Vector3 = L.DRAWBRIDGE[1]
	var great := gate_pos("GreatGate")
	var yard := gate_pos("YardGate")
	var rule := gate_pos("RuleGate")
	var ramp0: Array = L.RAMPS[0]
	var c7 := stair_up(stair_at(-45.0, -1.9, 12.0))
	var c8 := stair_up(stair_at(-56.0, -8.9, 24.0))
	var gh := hall("GreatHall")
	var gh_s := door(gh, "s", 0.0)
	var in_ward: Vector3 = c8[0]   # the foot of C8 in the inner ward
	var out: Array = []
	# The Spire Stair (stage 3) in the keep's south-west turret: in through the Throne Hall door (315 degrees), round
	# the floor ring to the foot (0 degrees), up (radius 2.1: the stair runs from the post, 1.0, to the wall, 3.2), then
	# out of the top door onto the roof terrace.
	var kt: Dictionary = L.KEEP_TURRET
	var kc := Vector2(float(L.KEEP.x) - float(L.KEEP_SIZE.x) * 0.5, float(L.KEEP.y) + float(L.KEEP_SIZE.z) * 0.5)
	var kphi_end := fposmod(float(kt.phi0) + float(kt.turn) * float(kt.turns) * 360.0, 360.0)
	var r1h: Array = [Vector3(0.0, 57.0, -88.0), Vector3(-5.0, 57.0, -79.0), Vector3(-8.6, 57.0, -76.0)]
	r1h.append_array(arc(kc, 2.1, 315.0, 360.0, 57.0, 57.0))
	r1h.append_array(helix(kc, kt, 2.1))
	r1h.append_array(arc(kc, 2.1, kphi_end, 315.0, 78.0, 78.0))
	r1h.append_array([Vector3(kc.x + 3.6 * cos(deg_to_rad(315.0)), 78.0, kc.y + 3.6 * sin(deg_to_rad(315.0))), Vector3(-6.0, 78.0, -78.0), Vector3(0.0, 78.0, -76.0)])

	# ---- R1: the main route ----
	out.append({"id": "R1", "name": "Main route: Siege Lines to the Spire Walk", "legs": [
		_leg("R1a Siege Lines, drawbridge, Great Gate, Gate Yard, ramp, Outer Bailey (C1-C3)", [
			Vector3(db0.x, N, db0.z + 8.0), Vector3(db0.x, N, db0.z + 1.0), db0 + Vector3(0, 0, -1.0), db1,
			Vector3(great.x, N, great.y - 9.0), Vector3(yard.x, N, (great.y + yard.y) * 0.5), Vector3(yard.x, N, yard.y + 2.0),
			Vector3(yard.x, N, yard.y - 3.0), Vector3(0, N, float(ramp0[1]) - 3.0), Vector3(0, N, float(ramp0[1]) - 14.0)]),
		_leg("R1b Outer Bailey, Rule Wall stair, Rule Wall walk, down into the inner ward (C7, C8)",
			c7 + [c8[3], c8[2], c8[1], c8[0]]),
		_leg("R1c Inner ward to the Great Hall door and floor (C24)", [
			in_ward, Vector3(-35.0, in_ward.y, -20.0), Vector3(-8.0, in_ward.y, gh_s[0].y), _v(gh_s[0], in_ward.y),
			_v(gh_s[1], in_ward.y), Vector3(0.0, in_ward.y, gh[2] + 4.0)], "built", 0, true,
			"stage 3 changes the hall (grand stair, galleries): re-check the floor"),
		# Stage 3: the keep. The grand stair up the west wall (C25, 24 to 35), the west and north galleries, the
		# Forebuilding Bridge over the forecourt into K2 (C26, C27), the east stair to K3 (C31, with the Keep
		# Shrine's spot), the west stair to the Throne Hall (C32), the Spire Stair in the south-west turret (C33).
		_leg("R1d Great Hall, grand stair (C25), west gallery, north gallery", [
			Vector3(-11.5, 24.0, -27.5), Vector3(-11.5, 24.0, -29.2), Vector3(-11.5, 35.0, -45.0), Vector3(-11.5, 35.0, -52.0),
			Vector3(-11.5, 35.0, -62.0), Vector3(-9.0, 35.0, -65.5), Vector3(0.0, 35.0, -65.5)]),
		_leg("R1e North gallery, Forebuilding Bridge (C26, C27), Knights' Quarters K2", [
			Vector3(0.0, 35.0, -65.5), Vector3(0.0, 35.0, -67.5), Vector3(0.0, 35.0, -70.0), Vector3(0.0, 35.0, -72.0), Vector3(0.0, 35.0, -76.0)]),
		_leg("R1f K2 to K3 (C31), the Keep Shrine's spot", [
			Vector3(0.0, 35.0, -76.0), Vector3(0.0, 35.0, -94.5), Vector3(8.6, 35.0, -94.5), Vector3(8.6, 35.0, -92.2),
			Vector3(8.6, 46.0, -77.5), Vector3(8.6, 46.0, -75.0), Vector3(3.0, 46.0, -75.5), Vector3(3.0, 46.0, -84.0)]),
		_leg("R1g K3 to the Throne Hall K4 (C32; the Throne fog is stage 9)", [
			Vector3(3.0, 46.0, -84.0), Vector3(-3.0, 46.0, -75.0), Vector3(-8.6, 46.0, -74.8), Vector3(-8.6, 46.0, -76.8),
			Vector3(-8.6, 57.0, -92.0), Vector3(-8.6, 57.0, -94.2), Vector3(0.0, 57.0, -88.0)]),
		_leg("R1h Throne Hall to the Spire Walk: the Spire Stair (C33)", r1h, "built", 3, true,
			"the stair is walked at radius 2.1 on its centre line"),
		# The keep's ground floor (stage 3): the Great Hall's back door (C28) to the forecourt, the Keep Gate (C29) into K1,
		# the west stair (C30) up to K2 (the locks are taken out for the walk).
		_leg("R1i Great Hall back door, forecourt, Keep Gate (C29), Guardroom K1, stair to K2 (C28, C29, C30)", [
			Vector3(10.0, 24.0, -64.0), Vector3(10.0, 24.0, -67.7), Vector3(10.0, 24.0, -70.0), Vector3(0.0, 24.0, -70.0), Vector3(0.0, 24.0, -71.9),
			Vector3(0.0, 24.0, -75.0), Vector3(-8.6, 24.0, -75.0), Vector3(-8.6, 24.0, -76.8), Vector3(-8.6, 35.0, -92.0), Vector3(-8.6, 35.0, -94.2)]),
	]})

	# ---- R2: the East Cliff Path ----
	var l0: Vector3 = L.LEDGES[0][0]
	var cliff: Array = [Vector3(l0.x, N, l0.z + 4.0)]
	cliff.append_array(L.LEDGES[0])
	var br: Array = L.BREACHES[0]
	cliff.append(Vector3(float(br[0]) - 8.0, N, br[1]))
	var c6 := stair_up(stair_at(131.5, 73.5, 12.0))
	# The Gorge Tower (stage 2): its door on the Cliff Path landing, the floor ring to the stair's foot, up the
	# spiral at radius 3.4 (the stair runs from the post, radius 2.5, to the wall, 4.3) to the platform, round
	# the platform's east side (the opening is the west), out onto the east walk's north end.
	var gt: Dictionary = L.HOLLOW_TOWERS[0]
	var gc := Vector2(float(L.TOWERS[gt.tower][0]), float(L.TOWERS[gt.tower][1]))
	var gsp: Dictionary = gt.spiral
	var gphi_end := float(gsp.phi0) + float(gsp.turn) * float(gsp.turns) * 360.0
	var g_in: Array = [Vector3(141.7, 12.0, 23.0), Vector3(141.7, 12.0, 26.0), Vector3(139.8, 12.0, 26.0)]
	g_in.append_array(arc(gc, 3.4, 0.0, float(gsp.phi0), 12.0, 12.0))
	g_in.append_array(helix(gc, gsp, 3.4))
	g_in.append_array(arc(gc, 3.4, fposmod(gphi_end, 360.0), 270.0, 34.0, 34.0))
	g_in.append_array([Vector3(135.0, 34.0, 21.0), Vector3(135.0, 34.0, 18.0)])
	var g_out: Array = [Vector3(135.0 - 3.4, 12.0, 26.0), Vector3(129.5, 12.0, 26.0), Vector3(126.0, 12.0, 26.0)]
	out.append({"id": "R2", "name": "East Cliff Path (and the Gorge Tower)", "legs": [
		_leg("R2a Cliff ledges to the breach and into the bailey (C18)", cliff),
		_leg("R2b Bailey up the east stair to the east walk (C6)", c6),
		_leg("R2c Cliff Path landing, Gorge Tower east door, spiral 12 to 34, east walk (C19, C21)", g_in, "built", 2, true,
			"the stair is walked at radius 3.4 on its centre line"),
		_leg("R2d Gorge Tower to the bailey by its west door (C20)", g_out, "built", 2),
	]})

	# ---- R3: the West Cliff Route ----
	# Stage 7. The Scarp Tower (towers[15]): the Gorge Tower's twin. In by the west door at 24 (the ledges' end), round the
	# floor ring to the stair's foot (205 degrees), up the spiral (radius 3.4), round the platform's east side (the opening is
	# the west) and out onto the inner west wall's walk, north of the tower. Out by the east door: round the ring the other
	# way (south), because the stair is only 1.4 m over the ring from the foot to 80 degrees on.
	var sc_spec: Dictionary = {}
	for ht: Dictionary in L.HOLLOW_TOWERS:
		if ht.name == "ScarpTower":
			sc_spec = ht
	var sc_c := Vector2(float(L.TOWERS[sc_spec.tower][0]), float(L.TOWERS[sc_spec.tower][1]))
	var sc_sp: Dictionary = sc_spec.spiral
	var sc_end := fposmod(float(sc_sp.phi0) + float(sc_sp.turn) * float(sc_sp.turns) * 360.0, 360.0)
	var sc_in: Array = [Vector3(-107.4, 24.0, -79.2), Vector3(-105.8, 24.0, -79.2)]
	sc_in.append_array(arc(sc_c, 3.4, 180.0, float(sc_sp.phi0), 24.0, 24.0))
	sc_in.append_array(helix(sc_c, sc_sp, 3.4))
	sc_in.append_array(arc(sc_c, 3.4, sc_end, 270.0, 46.0, 46.0))
	sc_in.append_array([Vector3(sc_c.x, 46.0, sc_c.y - 6.5), Vector3(sc_c.x, 46.0, sc_c.y - 9.0)])
	var sc_out: Array = [Vector3(sc_c.x - 3.4, 24.0, sc_c.y)]
	sc_out.append_array(arc(sc_c, 3.4, 180.0, 0.0, 24.0, 24.0))
	sc_out.append_array([Vector3(-95.3, 24.0, -79.2), Vector3(-90.0, 24.0, -79.2)])
	out.append({"id": "R3", "name": "West Cliff Route: Westfoot, Midden, Scarp Ledges, Scarp Tower", "legs": [
		_leg("R3a Siege Lines, Westfoot, round the Rule Wall's NW tower, the Midden (C50, C51)", [
			Vector3(-143.0, N, 100.0), Vector3(-145.0, N, 60.0), Vector3(-145.0, N, 20.0), Vector3(-146.0, N, -5.0),
			Vector3(-145.0, N, -16.0), Vector3(-130.0, N, -20.0), Vector3(-124.0, N, -16.0)], "built", 1),
		_leg("R3b Midden to the Scarp Ledges (C52)", [
			Vector3(-124.0, 8.0, -16.0), Vector3(-110.0, 8.0, -8.0), Vector3(-110.0, 8.0, -12.0), Vector3(-108.0, 11.0, -28.0), Vector3(-108.0, 15.0, -44.0),
			Vector3(-108.0, 19.0, -62.0), Vector3(-108.0, 22.5, -72.0), Vector3(-107.4, 24.0, -79.2)], "built", 7),
		_leg("R3c Scarp Tower west door, spiral 24 to 46, the inner west walk north of the tower (C53, C54)", sc_in, "built", 7, true,
			"the stair is walked at radius 3.4 on its centre line"),
		_leg("R3d Scarp Tower out into the inner ward by its east door (C55)", sc_out, "built", 7),
	]})

	# ---- R4: the rooftop route (east) ----
	# Stage 4. The Noble Tower (towers[16]): in by its west door at 36.4, round the floor ring to the stair's foot, up
	# the spiral (radius 2.5: the stair runs from the post, 1.6, to the wall, 3.4), out on the platform's east side.
	var nt_spec: Dictionary = {}
	for ht: Dictionary in L.HOLLOW_TOWERS:
		if ht.name == "NobleTower":
			nt_spec = ht
	var nt_c := Vector2(float(L.TOWERS[nt_spec.tower][0]), float(L.TOWERS[nt_spec.tower][1]))
	var nt_sp: Dictionary = nt_spec.spiral
	var nt_end := fposmod(float(nt_sp.phi0) + float(nt_sp.turn) * float(nt_sp.turns) * 360.0, 360.0)
	var r4c: Array = [Vector3(60.0, 36.4, -40.0), Vector3(68.0, 36.4, -57.0), Vector3(69.6, 36.4, -57.0), Vector3(71.8, 36.4, -57.0)]
	r4c.append_array(arc(nt_c, 2.5, 180.0, float(nt_sp.phi0), 36.4, 36.4))
	r4c.append_array(helix(nt_c, nt_sp, 2.5))
	r4c.append_array(arc(nt_c, 2.5, nt_end, 360.0, 46.0, 46.0))
	r4c.append_array([Vector3(78.0, 46.0, -56.0), Vector3(79.6, 46.0, -55.0)])
	out.append({"id": "R4", "name": "Rooftop route: Commandery roof, Noble roof, Noble Tower, Sky Bridge, ring North", "legs": [
		_leg("R4a Inner ward up the Commandery stair to the roof (C38; the stair is 4.6 m south of the plan's)", [
			Vector3(37.5, 24.0, -8.4), Vector3(40.8, 24.0, -8.4), Vector3(40.8, 31.43, -21.8), Vector3(38.0, 31.4, -21.9)], "built", 4),
		_leg("R4b Commandery roof to the Noble Wing roof (C41)", [
			Vector3(38.0, 31.4, -21.9), Vector3(38.0, 31.4, -25.0), Vector3(38.4, 31.4, -25.4), Vector3(52.8, 36.4, -31.5),
			Vector3(56.0, 36.4, -33.0), Vector3(60.0, 36.4, -40.0)], "built", 4),
		_leg("R4c Noble roof, Noble Tower door, spiral (C42, C43)", r4c, "built", 4, true, "the stair is walked at radius 2.5 on its centre line"),
		_leg("R4d Sky Bridge to the east mid tower (C44), round its turret to the north wall walk", [
			Vector3(77.0, 46.0, -57.0), Vector3(79.6, 46.0, -55.0), Vector3(95.3, 46.0, -54.0), Vector3(97.0, 46.0, -58.0), Vector3(100.8, 46.0, -58.5)], "built", 4),
		_leg("R4e Ring North up the east walk, round the NE tower's turret, along the north walk to the Keep North Bridge (C34)", [
			Vector3(100.8, 46.0, -58.5), Vector3(100.8, 46.0, -96.6), Vector3(96.5, 46.0, -98.4), Vector3(94.8, 46.0, -102.6),
			Vector3(36.0, 46.0, -102.6), Vector3(0.0, 46.0, -102.6), Vector3(0.0, 46.0, -100.6),
			Vector3(0.0, 46.0, -97.2), Vector3(0.0, 46.0, -86.0)], "built", 4),
		_leg("R4g Noble Wing east door into the Herald's Strongroom (C45; the secret wall is taken out)", [
			Vector3(63.0, 24.0, -57.0), Vector3(69.3, 24.0, -57.0), Vector3(72.0, 24.0, -57.0), Vector3(76.5, 24.0, -57.0)], "built", 4),
		_leg("R4f Keep North Bridge: Command Chambers K3 to the north wall walk (C34)", [
			Vector3(0.0, 46.0, -86.0), Vector3(0.0, 46.0, -94.0), Vector3(0.0, 46.0, -97.2), Vector3(0.0, 46.0, -99.5),
			Vector3(0.0, 46.0, -102.0), Vector3(-6.0, 46.0, -102.6), Vector3(6.0, 46.0, -102.6)], "built", 3),
	]})

	# ---- R5: the sewer route ----
	var ca := tunnel("CulvertsA")
	var ca0: Vector3 = ca[0]
	var ca1: Vector3 = ca[1]
	var sew: Array = [Vector3(ca0.x, N, ca0.z) + (ca0 - ca1).normalized() * Vector3(1, 0, 1) * 3.0]
	sew.append_array(ca)
	var cc := room("CulvertChamber")
	sew.append(Vector3(cc[1], cc[3], cc[2]))
	sew.append_array(tunnel("CulvertsB"))
	var shaft := room("StablesShaft")
	sew.append(Vector3(shaft[1], shaft[3], shaft[2]))
	out.append({"id": "R5", "name": "Sewer route: gorge, culverts, Cistern, Undercroft, Gaol, Experiment Hall", "legs": [
		_leg("R5a Gorge mouth, Culverts A, the Culvert Chamber, Culverts B to the Stables shaft (C58, C59)", sew, "built", 0, true,
			"the ladder up is walked by fortress_walk_check"),
		_leg("R5b Culvert Chamber north door, Culverts C, the Cistern (C61)", [
			Vector3(104.0, -1.0, 42.0), Vector3(104.0, -1.0, 39.6), Vector3(104.0, -1.0, 22.0), Vector3(88.0, -1.0, 22.0), Vector3(80.0, -1.0, 22.0)]),
		_leg("R5c Cistern, Undercroft Stair, Gaol (C62, C63)", [
			Vector3(80.0, -1.0, 22.0), Vector3(80.0, -1.0, 15.0), Vector3(80.0, -1.0, 10.0), Vector3(80.0, -6.0, -4.0), Vector3(80.0, -6.0, -12.0),
			Vector3(61.0, -6.0, -12.0), Vector3(52.0, -6.0, -12.0)]),
		_leg("R5d Gaol, Cell-Block Gate, Gaol Passage, Experiment Hall south door (C65)", [
			Vector3(52.0, -6.0, -12.0), Vector3(43.0, -6.0, -12.0), Vector3(30.0, -6.0, -12.0), Vector3(30.0, -6.0, -20.7), Vector3(30.0, -6.0, -24.0)]),
	]})

	# ---- R6: the old depths route ----
	var ch := hall("Chapel")
	var chd: Array = ch[7][0]
	var chd_pts := door(ch, chd[0], chd[1])
	var cs := tunnel("CryptStair")
	var cs0: Vector3 = cs[0]
	var cs1: Vector3 = cs[1]
	var dep: Array = [_v(chd_pts[0], N), _v(chd_pts[1], cs0.y), Vector3(ch[1], cs0.y, chd_pts[1].y)]
	dep.append(cs0 - (cs1 - cs0).normalized() * 1.5)
	dep.append_array(cs)
	var crypt := room("CryptHall")
	dep.append(Vector3(crypt[1], crypt[3], crypt[2]))
	dep.append_array(tunnel("DepthsWest"))
	var vault := room("Vault")
	dep.append(Vector3(vault[1], vault[3], vault[2]))
	var dm := tunnel("DepthsMid")
	dep.append_array(dm)
	var ex := room("ExperimentHall")
	var dm_end: Vector3 = dm[dm.size() - 1]
	dep.append(Vector3(dm_end.x + 3.0, ex[3], dm_end.z))
	var ds := tunnel("DepthsSouth")
	var ds0: Vector3 = ds[0]
	dep.append(Vector3(ds0.x, ex[3], ds0.z + 3.0))
	dep.append_array(ds)
	var rel := room("Reliquary")
	dep.append(Vector3(rel[1], rel[3], rel[2]))
	var rs := tunnel("ReliquaryStair")
	dep.append_array(rs)
	var rs_end: Vector3 = rs[rs.size() - 1]
	var rs_prev: Vector3 = rs[rs.size() - 2]
	dep.append(Vector3(rs_end.x, N, rs_end.z) + (rs_end - rs_prev).normalized() * 3.0)
	out.append({"id": "R6", "name": "Old depths route: chapel, crypt, vault, experiments, Reliquary, back stair", "legs": [
		_leg("R6a Chapel door, crypt stair, Crypt Hall, Depths West, Vault, Depths Mid, Experiment Hall, Processional, Reliquary, Reliquary Stair up (C66, C69, C36)", dep, "built", 0, true,
			"stage 6 adds doors and the Ritual archway; stage 3 moves the stair top to (18, 24, -84.5)"),
		# Stage 3: the stair's top is at (18, 24, -84.5); the Keep East Postern (C35, in the keep's east wall at z -84.5) is
		# five metres west of it, over the keep yard.
		_leg("R6b Reliquary Stair top to the Keep East Postern (C35) and into the Guardroom K1", [
			Vector3(18.0, 24.0, -89.1), Vector3(18.0, 24.0, -84.5), Vector3(18.0, 24.0, -82.0), Vector3(14.5, 24.0, -82.0), Vector3(14.5, 24.0, -84.5),
			Vector3(12.6, 24.0, -84.5), Vector3(9.0, 24.0, -84.5)], "built", 3),
		# Stage 6: C68 the Ritual archway off the Processional; C67 the Ossuary (the secret wall is taken out for the walk);
		# C56 + C57 the Midden Drain from the Midden floor to the Crypt Hall (the grate is taken out for the walk).
		_leg("R6c Processional, Ritual Chamber archway (C68)", [Vector3(18.8, -6.0, -54.0), Vector3(18.8, -6.0, -56.3), Vector3(18.8, -6.0, -60.9), Vector3(18.8, -6.0, -63.0)], "built", 6),
		_leg("R6d Depths West, Ossuary Cut, Ossuary (C67)", [Vector3(-43.0, -6.0, -27.0), Vector3(-43.0, -6.0, -29.3), Vector3(-43.0, -6.0, -31.0), Vector3(-43.0, -6.0, -36.0), Vector3(-43.0, -6.0, -38.5)], "built", 6),
		_leg("R6e Midden floor, Midden Drain, Midden Grate, Crypt Hall (C56, C57)", [Vector3(-124.0, N, -27.0), Vector3(-118.0, 8.0, -27.0), Vector3(-86.0, -6.0, -27.0), Vector3(-76.2, -6.0, -27.0), Vector3(-70.0, -6.0, -27.0)], "built", 6),
	]})

	# ---- R7: the Armoury loop ----
	# Stage 5. The Armoury Tower (towers[12]): in by the ward door (west face, z -8.6, at 24), over the upper room's floor
	# to the stair's top, down the spiral (radius 2.9: post 2.0 to wall 3.8) to the floor ring, out of the south door.
	var at_spec: Dictionary = {}
	for ht: Dictionary in L.HOLLOW_TOWERS:
		if ht.name == "ArmouryTower":
			at_spec = ht
	var at_c := Vector2(float(L.TOWERS[at_spec.tower][0]), float(L.TOWERS[at_spec.tower][1]))
	var at_sp: Dictionary = at_spec.spiral
	var at_end := fposmod(float(at_sp.phi0) + float(at_sp.turn) * float(at_sp.turns) * 360.0, 360.0)
	var door_ang := fposmod(rad_to_deg(atan2(-3.2, -5.0)), 360.0)   # the ward door's own angle round the centre
	var r7a: Array = [Vector3(90.0, 24.0, -8.6), Vector3(95.3, 24.0, -8.6), Vector3(97.0, 24.0, -8.6)]
	r7a.append_array(arc(at_c, 2.9, door_ang, at_end, 24.0, 24.0))
	var down: Array = helix(at_c, at_sp, 2.9)
	down.reverse()
	r7a.append_array(down)
	r7a.append_array(arc(at_c, 2.9, float(at_sp.phi0), 90.0, 12.0, 12.0))
	r7a.append_array([Vector3(100.8, 12.0, 0.1), Vector3(100.8, 12.0, 2.5)])
	out.append({"id": "R7", "name": "Armoury loop: inner ward, Armoury Tower, armoury yard, Stables Shrine", "legs": [
		_leg("R7a Inner ward, Armoury Tower ward door, spiral down (C23, C22)", r7a, "built", 5, true, "the stair is walked at radius 2.9 on its centre line"),
		_leg("R7b Armoury yard to the Stables Shrine", [
			Vector3(100.8, 12.0, 2.5), Vector3(100.8, 12.0, 6.0), Vector3(98.5, 12.0, 22.0), Vector3(98.5, 12.0, 56.0), Vector3(82.0, 12.0, 56.0), Vector3(79.8, 12.0, 50.4)], "built", 5),
	]})

	# ---- R8: the rooftop route in the west ----
	var roof := stair_at(-118.3, 30.0, 12.0)
	var scaf := stair_at(-131.8, 31.0, 20.4)
	var wall_top := stair_at(-135.0, 21.5, 34.0)
	var c8_up := stair_up(stair_at(-56.0, -8.9, 24.0))
	var rf := stair_up(roof)
	var sc := stair_up(scaf)
	var wt := stair_up(wall_top)
	var c8top: Vector3 = c8_up[2]
	var r8: Array = []
	r8.append_array(rf)
	var bridge: Array = L.BRIDGES[0]
	var b0: Vector3 = bridge[0]
	var b1: Vector3 = bridge[1]
	r8.append_array([Vector3(b0.x, 20.4, 36.0), b0 + Vector3(0, 0, 2.0), b1 - Vector3(0, 0, 2.0)])
	r8.append_array([b0 + Vector3(0, 0, 2.0), Vector3(b0.x, 20.4, 36.0), Vector3(-128.0, 20.4, 28.0)])
	r8.append_array(sc)
	r8.append_array(wt)
	r8.append_array([Vector3(-135.0, 44.0, -1.0), Vector3(-130.0, 44.0, -5.4), Vector3(-93.0, 44.0, -5.4)])
	r8.append(c8top + Vector3(0, 0, 0))
	out.append({"id": "R8", "name": "West rooftop route: barracks roof, granary roof, scaffold, west walk, Rule Wall walk", "legs": [
		_leg("R8a Barracks yard, roof, granary bridge, scaffold, west walk, wall-top stair, Rule Wall walk (C10-C13)", r8, "built", 0, true,
			"the C8 stair down into the ward is walked by R1b"),
	]})
	return out


# ==== the check ====================================================================================

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	print("highcrown_routes")
	var args := OS.get_cmdline_user_args()
	Net.world_scene = SCENE
	scene = load(SCENE).instantiate()
	scene.get_node(^"SpawnDirector").free()
	get_tree().root.add_child(scene)
	for i in 10:
		await get_tree().physics_frame
	terrain = scene.get_node(^"Terrain")
	var shut: Array = []
	for n in scene.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s and s.resource_path.get_file() in ["fog_gate.gd", "shortcut_gate.gd", "secret_wall.gd"]:
			shut.append(String(n.name))
			n.queue_free()
	for p in get_tree().get_nodes_in_group(&"player"):
		(p as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
		(p as Node3D).global_position = Vector3(0, 400, 0)
	for i in 5:
		await get_tree().physics_frame
	space = (scene.get_node(^"Castle") as Node3D).get_world_3d().direct_space_state
	_make_body()
	var only := ""
	for a in args:
		if String(a).begins_with("only:"):
			only = String(a).substr(5)
	var summary: Array[String] = []
	for r: Dictionary in routes():
		if only != "" and r.id != only:
			continue
		var built := 0
		var plan := 0
		var bad := 0
		print("  %s %s" % [r.id, r.name])
		for leg: Dictionary in r.legs:
			if leg.status != "built":
				plan += 1
				if "all" in args:
					var before := problems.size()
					var res := _walk_leg(leg, not "noback" in args, true)
					print("    planned (stage %d), tried anyway: %s  %s" % [leg.stage, "walks" if res == 0 else "does not walk yet (%d problem(s))" % res, leg.name])
					problems.resize(before)
				else:
					skipped += 1
					print("    SKIP planned (stage %d): %s" % [leg.stage, leg.name])
				continue
			built += 1
			var n0 := problems.size()
			var res2 := _walk_leg(leg, not "noback" in args, false)
			bad += res2
			print("    %s %s%s" % ["ok  " if res2 == 0 else "FAIL", leg.name, "" if leg.note == "" else "   [" + leg.note + "]"])
			walked += 1
			if n0 != problems.size():
				pass
		summary.append("%s: %d built leg(s)%s, %d planned" % [r.id, built, " with %d problem(s)" % bad if bad > 0 else " walk", plan])
	print("  locks taken out for the walk: ", ", ".join(shut))
	for s in summary:
		print("  ", s)
	for p in problems:
		print("  PROBLEM: ", p)
	print("  %d built legs walked, %d planned legs skipped" % [walked, skipped])
	print("PASS: 0 problem(s)" if problems.is_empty() else "FAIL: %d problem(s)" % problems.size())
	get_tree().quit(0 if problems.is_empty() else 1)


func _make_body() -> void:
	body = CharacterBody3D.new()
	body.name = "RouteBody"
	body.collision_layer = 0
	body.collision_mask = 5
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = RADIUS
	cap.height = HEIGHT
	cs.shape = cap
	cs.position = Vector3(0, HEIGHT * 0.5, 0)
	body.add_child(cs)
	body.floor_snap_length = 0.5
	body.floor_max_angle = deg_to_rad(45.0)
	scene.add_child(body)


func _at(p: Vector3) -> Vector3:
	return Vector3(p.x, terrain.height_at(p.x, p.z), p.z) if is_nan(p.y) else p


func _pt(p: Vector3) -> String:
	return "(%.0f, %.1f, %.0f)" % [p.x, p.y, p.z]


func _step(dir: Vector3) -> void:
	body.velocity.x = dir.x * SPEED
	body.velocity.z = dir.z * SPEED
	if body.is_on_floor():
		body.velocity.y = minf(body.velocity.y, 0.0)
	else:
		body.velocity.y -= GRAVITY * DT
	body.move_and_slide()


func _place(p: Vector3) -> void:
	body.global_position = p + Vector3.UP * 0.05
	body.velocity = Vector3(0, -1.0, 0)
	body.move_and_slide()


## Walks a leg (and back). Returns the number of problems found.
func _walk_leg(leg: Dictionary, back: bool, quiet: bool) -> int:
	var n := 0
	var pts: Array = leg.pts
	n += _walk(String(leg.name), pts, quiet)
	if back and leg.two_way:
		var rev := pts.duplicate()
		rev.reverse()
		n += _walk(String(leg.name) + " (back)", rev, quiet)
	return n


func _walk(name_: String, pts: Array, quiet: bool) -> int:
	var found := 0
	_place(_at(pts[0]))
	for i in 10:
		_step(Vector3.ZERO)
	for i in range(1, pts.size()):
		var goal := _at(pts[i])
		var prev := _at(pts[i - 1])
		var seg := Vector2(goal.x - prev.x, goal.z - prev.z).length()
		var limit := int((seg / SPEED * 2.0 + 4.0) * 60.0)
		var best := INF
		var since := 0
		var fail := ""
		var f := 0
		while f < limit:
			var to := goal - body.global_position
			to.y = 0.0
			if to.length() < 0.45:
				break
			_step(to.normalized())
			var k := clampf(1.0 - to.length() / maxf(seg, 0.01), 0.0, 1.0)
			if body.global_position.y < lerpf(prev.y, goal.y, k) - 2.5:
				fail = "fell"
				break
			if to.length() < best - 0.25:
				best = to.length()
				since = 0
			else:
				since += 1
			if since > 90:
				fail = "stuck"
				break
			f += 1
		if fail == "" and f >= limit:
			fail = "stuck"
		var at := body.global_position
		var msg := ""
		if fail == "fell":
			msg = "%s: fell %.1f m between %s and %s" % [name_, prev.y - at.y, _pt(prev), _pt(goal)]
		elif fail == "stuck":
			msg = "%s: stuck at %s on the way from %s to %s%s" % [name_, _pt(at), _pt(prev), _pt(goal), _what_blocks()]
		elif absf(at.y - goal.y) > 1.2:
			msg = "%s: arrived at %s %.1f m %s the floor there" % [name_, _pt(goal), absf(at.y - goal.y), "above" if at.y > goal.y else "below"]
			fail = "level"
		if fail != "":
			found += 1
			problems.append(msg)
			_place(goal)
			for j in 10:
				_step(Vector3.ZERO)
	return found


func _what_blocks() -> String:
	var s := ""
	for i in body.get_slide_collision_count():
		var c := body.get_slide_collision(i)
		if c.get_normal().y > 0.7:
			continue
		var col := c.get_collider() as CollisionObject3D
		s = " (blocked at %s by %s)" % [c.get_position().snapped(Vector3.ONE * 0.1), col.name if col else "?"]
	return s
