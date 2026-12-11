extends Node3D
## Tithelands overhaul round 4: perched crows on fence posts, wall tops, dead trees and the tipped cart, plus a few on
## the ground, that fly off when a player comes near (owner: crows, creature-enemy-artist; ROUND4_PLAN.md item A).
##
## Local-only visuals: no collision, no RPCs, nothing synced, NO sounds (the sound owner connects to `took_off` /
## `landed` through the group "ambient_crows"). ONE MultiMeshInstance3D holds every bird (the round-2 crow mesh from
## CrowKit, wings flapped by the vertex shader from per-instance custom data), so the node is one draw call.
##
## Placement (deterministic, fixed seed, all through KeepOut): SLOTS are single perches, grouped into SITES of 1-5
## slots. Sources: post tops of the fences in dressing_spawn/village (same maths as fence_run.gd), wall tops from
## StoneWalls.runs_of (visible height), branch and cart tops read from the meshes OverhaulDressing placed, and ground
## spots at wall feet outside the fields. About 60 % of the slots start occupied; the rest are landing places.
##
## Behaviour: idle (turn, shuffle, peck and hop on the ground, a hop to a free neighbour slot on a perch). Scare: the
## local camera or a local-authority player within SCARE_RADIUS (6 m near the intro corridor) lifts the whole site,
## staggered; the group then either migrates to a free site 20-60 m away (and lands there) or circles away from the
## watcher for 20-40 s and returns (it waits above its spot while someone still stands there). Night (night > 0.6):
## roost, almost still, no scares, no circling; the dark night look of round 3. Gullet (cave > 0.5) and headless: no
## visuals.

const CrowKit := preload("res://levels/tithelands/overhaul/r4_crows/crow_kit.gd")
const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const DressSpawn := preload("res://levels/tithelands/overhaul/dressing_spawn.gd")
const DressVillage := preload("res://levels/tithelands/overhaul/dressing_village.gd")

@export var terrain: ZoneTerrain

## Problems found by KeepOut.check for the final perches (read by tests/tithe_overhaul_check.gd).
var violations := PackedStringArray()
## Candidate perches that KeepOut or the extra rules turned away (information only).
var rejected := 0

## Sound hook (ROUND4_PLAN section 2): once per take-off event (a group lifting), `where` = the group's centre.
signal took_off(where: Vector3, birds: int)
## Optional: a group has finished landing.
signal landed(where: Vector3)

const SCARE_RADIUS := 9.0
const SCARE_CORRIDOR := 6.0
const FAR_ACTIVE := 120.0
const CHECK_EVERY := 0.25
const NIGHT_ROOST := 0.6
const DARK_LOOK := 0.35
const TARGET_BIRDS := 36
const SEED := 4417

const FENCE_INFO := {
	"CO07_garden_fence": {"pitch": 2.4, "top": 1.08},
	"ST13_horse_fence_section": {"pitch": 3.0, "top": 1.30},
}

enum { PERCHED, DELAY, FLY }
enum { IDLE, PECK, HOP, TURN, SHUFFLE, SLOTHOP }


class Slot:
	var pos := Vector3.ZERO
	var kind := ""
	var site := 0
	var owner := -1


class Site:
	var slots: Array[int] = []
	var center := Vector3.ZERO
	var corridor := false
	var kind := ""


class Grp:
	var pending := 0
	var dest := Vector3.ZERO


class Bird:
	var id := 0
	var slot := 0
	var pos := Vector3.ZERO
	var yaw := 0.0
	var state := PERCHED
	var act := IDLE
	var act_t := 0.0
	var act_len := 1.0
	var next_act := 1.0
	var turn_to := 0.0
	var hop_from := Vector3.ZERO
	var hop_to := Vector3.ZERO
	var phase := 0.0
	var delay := 0.0
	var delay0 := 0.1
	var seq: Array = []
	var st := 0.0
	var flap := 0.0
	var bank := 0.0
	var pitch := 0.0
	var wob := 0.0
	var live := false
	var dirty := true
	var grp: Grp


var slots: Array[Slot] = []
var sites: Array[Site] = []
var birds: Array[Bird] = []

var _rng := RandomNumberGenerator.new()
var _run_rng := RandomNumberGenerator.new()
var _mmi: MultiMeshInstance3D
var _mm: MultiMesh
var _night_mat: ShaderMaterial
var _dark := false
var _check := 0.0
var _watchers: Array[Vector3] = []
var _zone: Node3D


func _ready() -> void:
	add_to_group(&"ambient_crows")
	if terrain == null:
		set_process(false)
		return
	_zone = get_parent() as Node3D
	_rng.seed = SEED
	_run_rng.seed = SEED + 1
	_build_slots()
	_populate()
	_audit()
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_build_visuals()
	set_process(true)


# ------------------------------------------------------------------ placement

func _ground(x: float, z: float) -> float:
	return terrain.height_at(x, z)


static func _dist_rect(r: Rect2, p: Vector2) -> float:
	var dx := maxf(maxf(r.position.x - p.x, 0.0), p.x - r.end.x)
	var dy := maxf(maxf(r.position.y - p.y, 0.0), p.y - r.end.y)
	return sqrt(dx * dx + dy * dy)


## Distance from a point to the intro camera corridor (x -3..3, z -41..85; x -3..1, z 103..121).
static func _corridor_dist(p: Vector2) -> float:
	return minf(_dist_rect(Rect2(-3.0, -41.0, 6.0, 126.0), p), _dist_rect(Rect2(-3.0, 103.0, 4.0, 18.0), p))


## Is this a good place for a crow? KeepOut plus: away from roads, shrines, vendors, enemy posts.
func _ok(pos: Vector3, ground_slot: bool) -> bool:
	var g := _ground(pos.x, pos.z)
	var box := AABB(Vector3(pos.x - 0.25, g, pos.z - 0.25), Vector3(0.5, maxf(0.3, pos.y - g + 0.3), 0.5))
	if KeepOut.check(_zone, terrain, pos, box, false, "").size() > 0:
		return false
	var c := KeepOut.context(_zone, terrain)
	var p2 := Vector2(pos.x, pos.z)
	for s in c.shrines:
		if p2.distance_to(s) < 6.0:
			return false
	for s in c.vendors:
		if p2.distance_to(s) < 6.0:
			return false
	for s in c.enemies:
		if p2.distance_to(s) < 4.0:
			return false
	for s in c.spawns:
		if p2.distance_to(s) < 4.0:
			return false
	var rd := KeepOut.road_distances(terrain, Rect2(pos.x - 0.25, pos.z - 0.25, 0.5, 0.5))
	var lim := Vector3(4.5, 3.5, 2.5) if ground_slot else Vector3(3.0, 2.4, 1.2)
	if rd.x < lim.x or rd.y < lim.y or rd.z < lim.z:
		return false
	return true


func _new_site(kind: String) -> int:
	var s := Site.new()
	s.kind = kind
	sites.append(s)
	return sites.size() - 1


func _add_slot(site: int, pos: Vector3, kind: String) -> void:
	var sl := Slot.new()
	sl.pos = pos
	sl.kind = kind
	sl.site = site
	slots.append(sl)
	sites[site].slots.append(slots.size() - 1)


func _close_site(si: int) -> void:
	var s: Site = sites[si]
	if s.slots.is_empty():
		return
	var sum := Vector3.ZERO
	for i in s.slots:
		sum += slots[i].pos
	s.center = sum / float(s.slots.size())
	s.corridor = _corridor_dist(Vector2(s.center.x, s.center.z)) < 14.0


func _too_close_to_site(p: Vector3, d: float, skip: Site = null) -> bool:
	for s in sites:
		if s.slots.is_empty() or s == skip:
			continue
		if Vector2(s.center.x - p.x, s.center.z - p.z).length() < d:
			return true
	return false


func _build_slots() -> void:
	_fence_sites()
	for si in sites.size():
		_close_site(si)
	_wall_sites()
	_dressing_sites()
	for si in sites.size():
		_close_site(si)
	_ground_sites()
	for si in sites.size():
		_close_site(si)


func _fence_posts() -> Array:
	## [[Vector3 post top, ...] per run]
	var runs: Array = []
	for d in [DressSpawn, DressVillage]:
		for e in d.fences():
			var base := String(e[0]).get_file()
			if not FENCE_INFO.has(base):
				continue
			var info: Dictionary = FENCE_INFO[base]
			var pitch: float = info.pitch
			var top: float = info.top
			var corners: Array = e[1]
			var opts: Dictionary = e[2] if e.size() > 2 else {}
			var closed: bool = opts.get("closed", false)
			var gaps: Array = opts.get("gaps", [])
			var fallen: Array = opts.get("fallen", [])
			var lean: Dictionary = opts.get("lean", {})
			var nseg := corners.size() if closed else corners.size() - 1
			var run: Array = []
			for i in nseg:
				if i in gaps or i in fallen or lean.has(i):
					if run.size() > 0:
						runs.append(run)
						run = []
					continue
				var a: Vector2 = corners[i]
				var b: Vector2 = corners[(i + 1) % corners.size()]
				var seg_len := a.distance_to(b)
				if seg_len < 0.2:
					continue
				var dir := (b - a) / seg_len
				var yaw := atan2(-dir.y, dir.x)
				var n := maxi(1, roundi(seg_len / pitch))
				var q := seg_len / float(n)
				var s := q / pitch
				for k in n:
					var p0 := a + dir * (q * k)
					var p1 := a + dir * (q * (k + 1))
					var pm := (p0 + p1) * 0.5
					var h0 := _ground(p0.x, p0.y)
					var h1 := _ground(p1.x, p1.y)
					var slope := atan2(h1 - h0, q) * 0.5
					var basis := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), slope) * Basis.from_scale(Vector3(s, 1.0, 1.0))
					var xf := Transform3D(basis, Vector3(pm.x, (h0 + h1) * 0.5 - 0.03, pm.y))
					var ends := [-pitch * 0.5, pitch * 0.5] if k == n - 1 else [-pitch * 0.5]
					for sx in ends:
						var post: Vector3 = xf * Vector3(sx, top, 0.0)
						var dup := false
						for q2 in run:
							if (q2 as Vector3).distance_to(post) < 0.3:
								dup = true
						if not dup:
							run.append(post)
			if run.size() > 0:
				runs.append(run)
	return runs


func _fence_sites() -> void:
	for run in _fence_posts():
		var i := 0
		while i < run.size():
			var take := mini(_rng.randi_range(2, 3), run.size() - i)
			var si := _new_site("fence")
			for k in take:
				var p: Vector3 = run[i + k]
				p.y -= 0.01
				if _ok(p, false):
					_add_slot(si, p, "fence")
				else:
					rejected += 1
			i += take


func _wall_sites() -> void:
	var sculpt := terrain as SculptedTerrain
	if sculpt == null or sculpt.land == null:
		return
	terrain.height_at(0, 0)
	var anchors: Array = []  # [run points, index, top height]
	for w in StoneWalls.lines_of(sculpt.land):
		for r in StoneWalls.runs_of(sculpt, w):
			var pts: PackedVector2Array = r[0]
			var h: float = r[1]
			if h < 0.7 or pts.size() < 24:
				continue
			var i := 12
			while i < pts.size() - 12:
				var p := pts[i]
				var ok := true
				for sl in StoneWalls.SLUMPS:
					if p.distance_to(Vector2(sl[0], sl[1])) < float(sl[2]) + 2.0:
						ok = false
				if ok:
					anchors.append([pts, i, h])
				i += 28
	# deterministic shuffle
	for i in range(anchors.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t = anchors[i]
		anchors[i] = anchors[j]
		anchors[j] = t
	var made := 0
	for a in anchors:
		if made >= 9:
			break
		var pts: PackedVector2Array = a[0]
		var idx: int = a[1]
		var h: float = a[2]
		var p0 := pts[idx]
		if _too_close_to_site(Vector3(p0.x, 0.0, p0.y), 12.0):
			continue
		var si := _new_site("wall")
		var step := 4
		for k in _rng.randi_range(2, 3):
			var ii := idx + k * step + (k * 1)
			if ii >= pts.size() - 4:
				break
			var p := pts[ii]
			var pos := Vector3(p.x, _ground(p.x, p.y) + h - 0.02, p.y)
			if _ok(pos, false):
				_add_slot(si, pos, "wall")
			else:
				rejected += 1
		if sites[si].slots.is_empty():
			continue
		_close_site(si)
		made += 1


## Highest points of a placed prop's meshes (world space), spread at least `spacing` apart.
func _tops(n: Node3D, count: int, spacing: float, min_frac: float, avoid_peak: bool) -> Array:
	var verts := PackedVector3Array()
	var meshes: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		meshes.append(n)
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var gt := mi.global_transform
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for p in v:
				verts.append(gt * p)
	if verts.is_empty():
		return []
	var lo := INF
	var hi := -INF
	for p in verts:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	var order := range(verts.size())
	order.sort_custom(func(a, b): return verts[a].y > verts[b].y)
	var picked: Array = []
	for oi in order:
		var v: Vector3 = verts[oi]
		if v.y < lo + (hi - lo) * min_frac:
			break
		if avoid_peak and v.y > hi - 0.45:
			continue
		var fine := true
		for q in picked:
			if Vector2(q.x - v.x, q.z - v.z).length() < spacing:
				fine = false
				break
		if fine:
			picked.append(v)
			if picked.size() >= count:
				break
	return picked


func _dressing_sites() -> void:
	var dress := _zone.get_node_or_null("OverhaulDressing")
	if dress == null:
		return
	for c in dress.get_children():
		var n3 := c as Node3D
		if n3 == null:
			continue
		var f := String(n3.get_meta("ov_file", ""))
		var is_tree := f.contains("dead_tree_")
		var is_cart := f.contains("CR11_wooden_cart")
		if not (is_tree or is_cart):
			continue
		var gp := n3.global_position
		# the round-2 flock K2 already owns the tree at (-9.6, 90.4)
		if is_tree and Vector2(gp.x - -9.6, gp.z - 90.4).length() < 2.0:
			continue
		var framing := Vector2(gp.x, gp.z).distance_to(Vector2(-7.0, 86.0)) < 2.0 or Vector2(gp.x, gp.z).distance_to(Vector2(15.2, 79.0)) < 2.0
		var want := 3 if framing else (2 if is_tree else 2)
		var tops := _tops(n3, want + 3, 0.9 if is_tree else 0.8, 0.45 if is_tree else 0.35, is_tree)
		var si := _new_site("tree" if is_tree else "cart")
		for t in tops:
			if sites[si].slots.size() >= want:
				break
			var pos: Vector3 = t + Vector3(0.0, 0.07 if not is_tree else -0.03, 0.0)  # cart: feet clear of the tilted board
			if _ok(pos, false):
				_add_slot(si, pos, sites[si].kind)
			else:
				rejected += 1


func _inside_a_field(sculpt: SculptedTerrain, p: Vector2) -> bool:
	for f in sculpt.land.fields:
		if Geometry2D.is_point_in_polygon(p, f.poly):
			return true
		# a metre-wide margin, so no bird stands in the wall footing or the crop edge
		var poly: PackedVector2Array = f.poly
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			var cp := Geometry2D.get_closest_point_to_segment(p, a, b)
			if cp.distance_to(p) < 1.6:
				return true
	return false


func _ground_sites() -> void:
	var sculpt := terrain as SculptedTerrain
	if sculpt == null or sculpt.land == null:
		return
	var tries := 0
	var made := 0
	while made < 5 and tries < 400:
		tries += 1
		# anchor: near an existing wall or fence site, at the foot on the road-averse side
		var base: Site = sites[_rng.randi_range(0, sites.size() - 1)]
		if base.slots.is_empty() or base.center == Vector3.ZERO or (base.kind != "wall" and base.kind != "fence"):
			continue
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(2.2, 4.0)
		var c := Vector2(base.center.x + cos(a) * d, base.center.z + sin(a) * d)
		if _inside_a_field(sculpt, c) or _too_close_to_site(Vector3(c.x, 0.0, c.y), 6.0, base):
			continue
		var si := _new_site("ground")
		for k in 5:
			var aa := _rng.randf() * TAU
			var dd := sqrt(_rng.randf()) * 3.0
			var x := c.x + cos(aa) * dd
			var z := c.y + sin(aa) * dd
			if _inside_a_field(sculpt, Vector2(x, z)):
				continue
			var pos := Vector3(x, _ground(x, z), z)
			if _ok(pos, true):
				var near := false
				for i in sites[si].slots:
					if slots[i].pos.distance_to(pos) < 1.4:
						near = true
				if not near:
					_add_slot(si, pos, "ground")
		if sites[si].slots.size() < 3:
			rejected += sites[si].slots.size()
			sites[si].slots.clear()
			continue
		_close_site(si)
		made += 1


func _populate() -> void:
	for si in sites.size():
		_close_site(si)
	var order := range(sites.size())
	for i in range(order.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t = order[i]
		order[i] = order[j]
		order[j] = t
	for si in order:
		if birds.size() >= TARGET_BIRDS:
			break
		var s: Site = sites[si]
		if s.slots.is_empty():
			continue
		var cap := mini(s.slots.size(), 1 if s.corridor else (2 if s.kind == "ground" else 4))
		var n := mini(cap, _rng.randi_range(2 if s.slots.size() >= 3 else 1, 3 if s.slots.size() <= 3 else 4))
		# leave a landing place free in small sites
		if n >= s.slots.size() and s.slots.size() > 1:
			n = s.slots.size() - 1
		var free := s.slots.duplicate()
		for k in n:
			var pick := _rng.randi_range(0, free.size() - 1)
			var slot_i: int = free[pick]
			free.remove_at(pick)
			var b := Bird.new()
			b.id = birds.size()
			b.slot = slot_i
			b.pos = slots[slot_i].pos
			b.yaw = _rng.randf() * TAU
			b.phase = _rng.randf() * TAU
			b.next_act = _rng.randf_range(0.3, 4.0)
			slots[slot_i].owner = b.id
			birds.append(b)


func _audit() -> void:
	for b in birds:
		var p := slots[b.slot].pos
		var g := _ground(p.x, p.z)
		var box := AABB(Vector3(p.x - 0.25, g, p.z - 0.25), Vector3(0.5, maxf(0.3, p.y - g + 0.3), 0.5))
		for v in KeepOut.check(_zone, terrain, p, box, false, ""):
			violations.append("crow %d (%s) @(%.1f,%.1f): %s" % [b.id, slots[b.slot].kind, p.x, p.z, v])


# ------------------------------------------------------------------ visuals

func _build_visuals() -> void:
	var mat := CrowKit.material()
	_night_mat = CrowKit.night_material()
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = CrowKit.build_mesh(mat)
	_mm.instance_count = birds.size()
	_mm.custom_aabb = AABB(Vector3(-220, -10, -120), Vector3(440, 70, 420))
	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "PerchCrows"
	_mmi.multimesh = _mm
	_mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mmi)
	for b in birds:
		_write(b, 0.0, 0.0, 0.0, 0.0)


func _write(b: Bird, pitch: float, open: float, amp: float, bank := 0.0) -> void:
	var basis := Basis(Vector3.UP, b.yaw) * Basis(Vector3.BACK, bank) * Basis(Vector3.RIGHT, pitch)
	_mm.set_instance_transform(b.id, Transform3D(basis, b.pos))
	_mm.set_instance_custom_data(b.id, Color(b.phase, open, amp, 0.0))
	b.dirty = false


# ------------------------------------------------------------------ per frame

func _process(delta: float) -> void:
	if DayNight.cave > 0.5:
		visible = false
		return
	visible = true
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cpos := cam.global_position
	_check += delta
	var do_check := false
	if _check >= CHECK_EVERY:
		_check = 0.0
		do_check = true
	var night: float = DayNight.night
	var dark := night > DARK_LOOK
	if dark != _dark:
		_dark = dark
		_mmi.material_override = _night_mat if dark else null
	var calm := night > NIGHT_ROOST
	if do_check:
		_watchers.clear()
		_watchers.append(cpos)
		for p in get_tree().get_nodes_in_group(&"player"):
			var pn := p as Node3D
			if pn and pn.is_multiplayer_authority():
				_watchers.append(pn.global_position)
		var any := false
		for b in birds:
			b.live = b.state != PERCHED or Vector2(b.pos.x - cpos.x, b.pos.z - cpos.z).length() < FAR_ACTIVE
			any = any or b.live
		_mmi.visible = any
		if not calm:
			_check_scare()
		_check_holds(calm)
	for b in birds:
		if not b.live:
			continue
		if b.state == PERCHED:
			_idle(b, delta, calm)
		else:
			_fly(b, delta, calm)


func _radius(s: Site) -> float:
	return SCARE_CORRIDOR if s.corridor else SCARE_RADIUS


func _check_scare() -> void:
	var per_site := {}
	for b in birds:
		if b.state != PERCHED or not b.live:
			continue
		var si: int = slots[b.slot].site
		var s: Site = sites[si]
		var r := _radius(s)
		for w in _watchers:
			if Vector2(b.pos.x - w.x, b.pos.z - w.z).length() < r and absf(b.pos.y - w.y) < 10.0:
				per_site[si] = w
				break
	for si in per_site:
		_take_off(si, per_site[si])


func _near_watcher(p: Vector3, r: float) -> bool:
	for w in _watchers:
		if Vector2(p.x - w.x, p.z - w.z).length() < r and absf(p.y - w.y) < 10.0:
			return true
	return false


## A hovering group lands as soon as nobody stands under its spot any more; at night every orbit ends.
func _check_holds(calm: bool) -> void:
	for b in birds:
		if b.state != FLY or b.seq.is_empty():
			continue
		var s: Dictionary = b.seq[0]
		if s.t != "orbit":
			continue
		if s.get("hold", false):
			if not _near_watcher(slots[b.slot].pos, SCARE_RADIUS * 0.75):
				s["len"] = b.st
		elif calm and float(s.len) - b.st > 0.5:
			s["len"] = b.st + 0.5


func _pick_dest(site_i: int, n: int) -> Array:
	var from: Site = sites[site_i]
	var cands: Array = []
	for si in sites.size():
		var s: Site = sites[si]
		if si == site_i or s.corridor or s.slots.is_empty():
			continue
		var d := Vector2(s.center.x - from.center.x, s.center.z - from.center.z).length()
		if d < 20.0 or d > 60.0:
			continue
		var free: Array = []
		for i in s.slots:
			if slots[i].owner == -1:
				free.append(i)
		if free.size() < n:
			continue
		if _near_watcher(s.center, 16.0):
			continue
		cands.append(free)
	if cands.is_empty():
		return []
	var pick: Array = cands[_run_rng.randi_range(0, cands.size() - 1)]
	var out: Array = []
	while out.size() < n:
		var k := _run_rng.randi_range(0, pick.size() - 1)
		out.append(pick[k])
		pick.remove_at(k)
	return out


func _take_off(site_i: int, watcher: Vector3) -> void:
	var grp_birds: Array[Bird] = []
	for b in birds:
		if b.state == PERCHED and slots[b.slot].site == site_i:
			grp_birds.append(b)
	if grp_birds.is_empty():
		return
	var s: Site = sites[site_i]
	var sc := Vector3.ZERO
	for b in grp_birds:
		sc += b.pos
	sc /= float(grp_birds.size())
	var away := Vector2(sc.x - watcher.x, sc.z - watcher.z)
	if away.length() < 0.1:
		away = Vector2.from_angle(_run_rng.randf() * TAU)
	away = away.normalized()
	var g := Grp.new()
	g.pending = grp_birds.size()
	var dest: Array = []
	if _run_rng.randf() < 0.65 or s.corridor:
		dest = _pick_dest(site_i, grp_birds.size())
	var total := _run_rng.randf_range(20.0, 40.0)
	var rr := _run_rng.randf_range(6.0, 9.0)
	var dirn := 1.0 if _run_rng.randf() < 0.5 else -1.0
	var centre := Vector3(sc.x + away.x * (rr * 0.8 + 8.0), sc.y, sc.z + away.y * (rr * 0.8 + 8.0))
	var y0 := sc.y + 7.0 + _run_rng.randf_range(0.0, 3.0)
	for i in grp_birds.size():
		var b := grp_birds[i]
		b.grp = g
		b.state = DELAY
		var d := Vector2(b.pos.x - watcher.x, b.pos.z - watcher.z).length()
		b.delay0 = maxf(0.05, clampf(d * 0.06, 0.0, 0.5) + _run_rng.randf_range(0.0, 0.7))
		b.delay = b.delay0
		b.wob = _run_rng.randf_range(-2.5, 2.5)
		b.flap = 0.0
		b.live = true
		b.seq = []
		b.st = 0.0
		if not dest.is_empty():
			slots[b.slot].owner = -1
			b.slot = dest[i]
			slots[b.slot].owner = b.id
			var tp: Vector3 = slots[b.slot].pos
			g.dest = tp
			var dist := Vector2(tp.x - b.pos.x, tp.z - b.pos.z).length()
			b.seq.append({"t": "leg", "to": tp, "d": 2.5 + dist / 6.0 + _run_rng.randf_range(-0.3, 0.5), "h": 5.0 + _run_rng.randf_range(0.0, 3.0), "v": "smooth", "final": true, "checked": false})
		else:
			var ra := rr * _run_rng.randf_range(0.8, 1.15)
			var w := dirn * _run_rng.randf_range(0.28, 0.40)
			var a0 := atan2(b.pos.z - centre.z, b.pos.x - centre.x) + _run_rng.randf_range(-0.5, 0.5)
			var yy := y0 + _run_rng.randf_range(0.0, 2.5)
			var first := Vector3(centre.x + cos(a0) * ra, yy, centre.z + sin(a0) * ra)
			g.dest = slots[b.slot].pos
			b.seq.append({"t": "leg", "to": first, "d": 3.2, "h": 0.0, "v": "rise", "final": false})
			b.seq.append({"t": "orbit", "c": centre, "r": ra, "y0": yy, "w": w, "a0": a0, "len": total + _run_rng.randf_range(-3.0, 3.0), "ph": b.phase})
			b.seq.append({"t": "leg", "to": slots[b.slot].pos, "d": 5.5, "h": 0.0, "v": "drop", "final": true, "checked": false})
	took_off.emit(sc, grp_birds.size())


func _begin(b: Bird) -> void:
	var s: Dictionary = b.seq[0]
	s["s"] = b.pos
	s["y_start"] = b.pos.y
	b.st = 0.0
	if s.t == "orbit":
		s["r0"] = Vector2(b.pos.x - s.c.x, b.pos.z - s.c.z).length()


static func _hump(u: float) -> float:
	return smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.62, 1.0, u))


func _leg_pos(b: Bird, s: Dictionary, u: float) -> Vector3:
	var a: Vector3 = s.s
	var t: Vector3 = s.to
	var e := u * u * (3.0 - 2.0 * u)
	var p := a.lerp(t, e)
	var ev := e
	match String(s.v):
		"rise":
			ev = 1.0 - pow(1.0 - u, 2.0)
		"drop":
			ev = pow(u, 2.2)
	p.y = lerpf(a.y, t.y, ev)
	var h: float = s.h
	if h > 0.0:
		p.y += h * _hump(u)
		var dir := Vector2(t.x - a.x, t.z - a.z)
		if dir.length() > 0.1:
			var perp := Vector2(-dir.y, dir.x).normalized()
			var off := sin(u * PI) * b.wob
			p.x += perp.x * off
			p.z += perp.y * off
		if u > 0.1 and u < 0.9:
			p.y = maxf(p.y, _ground(p.x, p.z) + 1.8)
	return p


func _fly(b: Bird, delta: float, calm: bool) -> void:
	b.phase += delta * (24.0 if b.state == FLY else 6.0)
	if b.state == DELAY:
		b.delay -= delta
		var k := clampf(1.0 - b.delay / b.delay0, 0.0, 1.0)
		b.pitch = -0.2 * k
		_write(b, -0.2 * k, 0.5 * k, 0.0)
		if b.delay <= 0.0:
			b.state = FLY
			_begin(b)
		return
	var s: Dictionary = b.seq[0]
	b.st += delta
	var prev := b.pos
	var done := false
	var landing := false
	var pitch := 0.0
	var bank := 0.0
	var want := 1.0
	var p := prev
	if s.t == "leg":
		var u := clampf(b.st / float(s.d), 0.0, 1.0)
		p = _leg_pos(b, s, u)
		done = b.st >= float(s.d)
		# about to land on a perch someone stands near: hover above it until they leave
		if s.get("final", false) and not s.get("checked", true) == true and u > 0.7:
			s["checked"] = true
			var tp: Vector3 = s.to
			if _near_watcher(tp, SCARE_RADIUS * 0.75):
				var c := Vector3(tp.x, tp.y, tp.z)
				var ang := atan2(b.pos.z - c.z, b.pos.x - c.x)
				var yy := maxf(b.pos.y, tp.y + 6.0)
				b.seq = [
					{"t": "orbit", "c": c, "r": 5.0, "y0": yy, "w": 0.9, "a0": ang, "len": INF, "hold": true, "ph": b.phase},
					{"t": "leg", "to": tp, "d": 3.5, "h": 0.0, "v": "drop", "final": true, "checked": true},
				]
				_begin(b)
				s = b.seq[0]
				p = b.pos
				done = false
		var final: bool = s.get("final", false)
		if s.t == "leg":
			landing = final and u > 0.7
			if String(s.v) == "rise":
				pitch = -0.25
			elif landing:
				pitch = 0.25
			var glide := 0.5 + 0.5 * sin(b.st * 0.7 + float(b.id) * 1.7)
			want = 1.0 if (b.st < 4.0 or landing) else (0.55 if glide > 0.6 else 1.0)
	else:
		var t := b.st
		var w: float = s.w
		var a: float = float(s.a0) + w * t
		var ra: float = s.r
		if s.has("r0"):
			ra = lerpf(float(s.r0), ra, clampf(t / 2.0, 0.0, 1.0))
		var y: float = s.y0 + sin(t * 0.5 + float(s.ph)) * 1.0
		if s.get("hold", false):
			y = lerpf(float(s.y_start), float(s.y0), clampf(t, 0.0, 1.0))
		var c: Vector3 = s.c
		p = Vector3(c.x + cos(a) * ra, y, c.z + sin(a) * ra)
		done = t >= float(s.len)
		bank = clampf(-w * 0.9, -0.5, 0.5)
		var glide2 := 0.5 + 0.5 * sin(t * 0.7 + float(b.id) * 1.7)
		want = 0.55 if glide2 > 0.6 else 1.0
	var mv := p - prev
	if mv.length() > 0.001 and delta > 0.0:
		b.yaw = lerp_angle(b.yaw, atan2(mv.x, mv.z), minf(1.0, delta * 6.0))
	b.pos = p
	b.flap = move_toward(b.flap, want, delta * 3.0)
	_write(b, pitch, 1.0, b.flap, bank)
	if done:
		b.seq.pop_front()
		if b.seq.is_empty():
			_land(b)
		else:
			_begin(b)


func _land(b: Bird) -> void:
	b.state = PERCHED
	b.pos = slots[b.slot].pos
	b.yaw = _run_rng.randf() * TAU
	b.act = IDLE
	b.act_t = 0.0
	b.next_act = _run_rng.randf_range(0.5, 3.0)
	b.dirty = true
	_write(b, 0.0, 0.0, 0.0)
	var g := b.grp
	b.grp = null
	if g:
		g.pending -= 1
		if g.pending <= 0:
			landed.emit(b.pos)


# ------------------------------------------------------------------ idle

func _free_neighbour(b: Bird) -> int:
	var s: Site = sites[slots[b.slot].site]
	for i in s.slots:
		if slots[i].owner == -1 and slots[i].pos.distance_to(b.pos) < 3.2:
			return i
	return -1


func _idle(b: Bird, delta: float, calm: bool) -> void:
	b.act_t += delta
	var ground := slots[b.slot].kind == "ground"
	if b.act == IDLE:
		if b.act_t >= b.next_act:
			b.act_t = 0.0
			var r := _run_rng.randf()
			if calm:
				if r < 0.3:
					b.act = TURN
					b.act_len = 0.6
					b.turn_to = b.yaw + _run_rng.randf_range(-0.6, 0.6)
				b.next_act = _run_rng.randf_range(7.0, 16.0)
			elif r < 0.4 and ground:
				b.act = PECK
				b.act_len = _run_rng.randf_range(1.0, 1.8)
			elif r < 0.52 and ground:
				b.act = HOP
				b.act_len = 0.4
				b.hop_from = b.pos
				var a := _run_rng.randf() * TAU
				var stp := _run_rng.randf_range(0.25, 0.5)
				var to := b.pos + Vector3(cos(a) * stp, 0.0, sin(a) * stp)
				to.y = _ground(to.x, to.z)
				b.hop_to = to
				b.yaw = atan2(to.x - b.pos.x, to.z - b.pos.z)
			elif r < 0.60 and not ground and _free_neighbour(b) >= 0:
				var ni := _free_neighbour(b)
				slots[b.slot].owner = -1
				b.slot = ni
				slots[ni].owner = b.id
				b.act = SLOTHOP
				b.act_len = 0.6
				b.hop_from = b.pos
				b.hop_to = slots[ni].pos
				b.yaw = atan2(b.hop_to.x - b.pos.x, b.hop_to.z - b.pos.z)
			elif r < 0.88:
				b.act = TURN
				b.act_len = 0.45
				b.turn_to = b.yaw + _run_rng.randf_range(-2.2, 2.2)
			else:
				b.act = SHUFFLE
				b.act_len = 0.7
			if b.act == IDLE:
				b.next_act = _run_rng.randf_range(0.8, 4.5)
		else:
			if b.dirty:
				_write(b, 0.0, 0.0, 0.0)
			return
	elif b.act_t >= b.act_len:
		if b.act == HOP:
			b.pos = b.hop_to
		elif b.act == SLOTHOP:
			b.pos = b.hop_to
		b.act = IDLE
		b.act_t = 0.0
		b.next_act = _run_rng.randf_range(0.8, 4.5)
		_write(b, 0.0, 0.0, 0.0)
		return
	var pitch := 0.0
	var open := 0.0
	var amp := 0.0
	var s := b.act_t / maxf(b.act_len, 0.01)
	match b.act:
		PECK:
			pitch = 0.9 * pow(sin(s * PI * 2.0 * 1.5), 2.0) * (1.0 if s < 0.9 else 0.0)
		TURN:
			b.yaw = lerp_angle(b.yaw, b.turn_to, minf(1.0, delta * 9.0))
		SHUFFLE:
			b.phase += delta * 32.0
			open = 0.35 * sin(s * PI)
			amp = 0.25
		HOP:
			b.pos = b.hop_from.lerp(b.hop_to, s)
			b.pos.y += sin(s * PI) * 0.16
		SLOTHOP:
			b.pos = b.hop_from.lerp(b.hop_to, s)
			b.pos.y += sin(s * PI) * 0.35
			b.phase += delta * 28.0
			open = 0.8 * sin(s * PI)
			amp = 0.8
	_write(b, pitch, open, amp)
