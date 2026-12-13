extends RefCounted
## The keep-out rules of the Tithelands overhaul (docs/tithelands_overhaul/PLAN.md 1.4).
## One place for the rules: the dressing node, the lights node and tests/tithe_overhaul_check.gd
## all read it. The layout (spawns, shrines, vendors, buildings, field gates) is read from the
## scene at run time, so the rules cannot drift from the real zone.
##
## check(zone, terrain, pos, box, solid, file) -> a list of violations (empty = fine).
##   pos  = where the thing stands (zone metres, ground level)
##   box  = its world AABB (position + size); the footprint is the box seen from above
##   file = the scene it came from (for the K5 list of forbidden scenes)

const FORBIDDEN := ["log_seat.tscn", "crate.tscn", "barrel.tscn", "cart.tscn", "campfire.tscn"]
const HEARTH := Vector2(40.0, 128.0)
const BANNER := Vector2(43.0, 126.0)

static var _ctx := {}


static func forbidden(file: String) -> bool:
	if file.begins_with("res://levels/tithelands/props/") and file.get_file() in FORBIDDEN:
		return true
	return false


## The layout facts of a zone, read once from the scene.
static func context(zone: Node, terrain: ZoneTerrain) -> Dictionary:
	var key := zone.get_instance_id()
	if _ctx.has(key):
		return _ctx[key]
	var c := {"spawns": [], "enemies": [], "shrines": [], "vendors": [], "signs": [], "buildings": [], "gates": []}
	var sp := zone.get_node_or_null("SpawnPoints")
	if sp:
		for m in sp.get_children():
			var m3 := m as Node3D
			if m3:
				c.spawns.append(Vector2(m3.position.x, m3.position.z))
	var es := zone.get_node_or_null("EnemySpawns")
	if es:
		for m in es.get_children():
			var m3 := m as Node3D
			if m3:
				c.enemies.append(Vector2(m3.position.x, m3.position.z))
	var places := zone.get_node_or_null("Places")
	if places:
		for n in places.get_children():
			var n3 := n as Node3D
			if n3 == null:
				continue
			var p := Vector2(n3.position.x, n3.position.z)
			var nm := String(n3.name)
			if nm in ["CrossroadsShrine", "Camp", "MillShrine", "QuarryShrine", "Gallows", "HamletGallows"]:
				c.shrines.append(p)
			elif nm in ["OldWenna", "SoulBroker"]:
				c.vendors.append(p)
			elif nm.begins_with("Signpost") or nm.begins_with("ForkSign"):
				c.signs.append(p)
			elif nm.begins_with("Village") or nm.begins_with("Farm") and nm != "FarmCart" and not nm.begins_with("FarmFence") or nm.begins_with("Burned") or nm == "HamletCottage" or nm in ["TitheBarn", "Mill", "Chapel", "Barn"]:
				c.buildings.append(_building_box(n3))
	if terrain.land and terrain.land.get("fields") != null:
		for f in terrain.land.fields:
			var poly: PackedVector2Array = f.poly
			var g := int(f.get("gate", 0))
			c.gates.append(poly[g % poly.size()].lerp(poly[(g + 1) % poly.size()], 0.5))
	_ctx[key] = c
	return c


## A building as an oriented box: [centre, yaw, half extents] from its meshes (the pad as a fallback).
static func _building_box(n: Node3D) -> Array:
	var inv := n.transform.affine_inverse()
	var have := false
	var box := AABB()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var t: Transform3D = inv * (n.transform * _rel(n, m))
		var b: AABB = t * m.mesh.get_aabb()
		box = b if not have else box.merge(b)
		have = true
	var half := Vector2(3.0, 3.0)
	var off := Vector2.ZERO
	if have and box.size.x > 1.0 and box.size.z > 1.0:
		# Round 6: cottages and the chapel are scaled 1.3 on their Places node (their bakes are shared with the Sallow
		# Mire); `inv * n.transform` above cancels that scale, so put it back here (the pad is already scaled).
		half = Vector2(box.size.x, box.size.z) * 0.5 * n.scale.x
		off = Vector2(box.get_center().x, box.get_center().z) * n.scale.x
	elif n.has_meta("pad"):
		half = (n.get_meta("pad") as Vector2) * 0.5
	var yaw := n.rotation.y
	var c := Vector2(n.position.x, n.position.z) + off.rotated(-yaw)
	return [c, yaw, half]


## The transform of `m` relative to `n` (both inside the same scene; n's own transform excluded).
static func _rel(n: Node3D, m: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = m
	while cur != null and cur != n:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


## Is the point inside an oriented building box shrunk by `shrink` metres?
static func _in_building(b: Array, p: Vector2, shrink: float) -> bool:
	var q: Vector2 = (p - (b[0] as Vector2)).rotated(float(b[1]))
	var h: Vector2 = b[2]
	return absf(q.x) < h.x - shrink and absf(q.y) < h.y - shrink


static func _footprint(box: AABB) -> Rect2:
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)


static func _dist_to_rect(r: Rect2, p: Vector2) -> float:
	var dx := maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0)
	var dy := maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0.0)
	return sqrt(dx * dx + dy * dy)


static func _samples(r: Rect2) -> Array:
	var c := r.get_center()
	return [c, r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y),
		Vector2(c.x, r.position.y), Vector2(c.x, r.end.y), Vector2(r.position.x, c.y), Vector2(r.end.x, c.y)]


## Smallest distance from any sample of the footprint to the roads: [tithe, lane, track].
static func road_distances(terrain: ZoneTerrain, r: Rect2) -> Vector3:
	var best := Vector3(INF, INF, INF)
	for s in _samples(r):
		var p: Vector2 = s
		if terrain.roads.size() > 0:
			best.x = minf(best.x, terrain._distance_to_lines([terrain.roads[0]] as Array[PackedVector2Array], p))
		if terrain.roads.size() > 1:
			best.y = minf(best.y, terrain._distance_to_lines(terrain.roads.slice(1) as Array[PackedVector2Array], p))
		best.z = minf(best.z, terrain._distance_to_lines(terrain.tracks, p))
	return best


static func check(zone: Node3D, terrain: ZoneTerrain, pos: Vector3, box: AABB, solid: bool, file: String) -> PackedStringArray:
	var out := PackedStringArray()
	var c := context(zone, terrain)
	var fp := _footprint(box)
	var p2 := Vector2(pos.x, pos.z)
	var ground := terrain.height_at(pos.x, pos.z)
	var tall := box.end.y - ground
	if forbidden(file):
		out.append("K5 forbidden scene %s" % file.get_file())
	# K1 spawn
	for s in c.spawns:
		if _dist_to_rect(fp, s) < 3.0:
			out.append("K1 within 3 m of a spawn")
			break
	# K2 corridors
	if solid and fp.intersects(Rect2(-5.0, 96.0, 10.0, 30.0)):
		out.append("K2 solid in the first-view corridor")
	if tall > 0.6 and fp.intersects(Rect2(-5.0, 96.0, 10.0, 30.0)):
		out.append("K2 taller than 0.6 m in the first-view corridor (%.2f)" % tall)
	if tall > 1.4 and fp.intersects(Rect2(5.0, 100.0, 3.0, 24.0)):
		out.append("K2 taller than 1.4 m beside the first-view corridor (%.2f)" % tall)
	var rd := road_distances(terrain, fp)
	if tall > 1.5 and fp.position.y < 96.0 and fp.end.y > -45.0 and rd.x < 4.5:
		out.append("K2 taller than 1.5 m beside the road fly-through (%.2f)" % tall)
	# K3 roads and tracks
	if solid:
		if rd.x < 3.5 or rd.y < 2.75 or rd.z < 1.5:
			out.append("K3 solid too close to a road/lane/track (%.1f/%.1f/%.1f)" % [rd.x, rd.y, rd.z])
	elif tall > 0.3:
		if rd.x < 3.0 or rd.y < 2.4 or rd.z < 1.2:
			out.append("K3 too close to a road/lane/track (%.1f/%.1f/%.1f)" % [rd.x, rd.y, rd.z])
	# K4 interactables (flat things under 0.15 m, like worn flags, stop nothing and may lie closer)
	var flat := tall < 0.15 and not solid
	for s in (c.shrines if not flat else []):
		if _dist_to_rect(fp, s) < 3.0:
			out.append("K4 within 3 m of a shrine/gallows")
			break
	for s in (c.vendors if not flat else []):
		if _dist_to_rect(fp, s) < 3.0:
			out.append("K4 within 3 m of a vendor")
			break
	for s in (c.signs if not flat else []):
		if _dist_to_rect(fp, s) < 1.2:
			out.append("K4 within 1.2 m of a signpost")
			break
	# K5 enemies
	if solid:
		for s in c.enemies:
			if _dist_to_rect(fp, s) < 6.0:
				out.append("K5 solid within 6 m of an enemy spawn")
				break
	# K6 camp rings (only near the hearth)
	if p2.distance_to(HEARTH) < 30.0:
		out.append_array(_camp(fp, p2, solid))
	# K8 field gates
	if solid:
		for g in c.gates:
			if _dist_to_rect(fp, g) < 4.3:
				out.append("K8 solid at a field gate")
				break
	# K9 buildings
	for b in c.buildings:
		if _in_building(b, p2, 0.0):
			out.append("K9 origin inside a building")
			break
		var inside := 0
		for s in _samples(fp):
			if _in_building(b, s, 0.3):
				inside += 1
		if inside > 0:
			out.append("K9 overlaps a building by more than 0.3 m")
			break
	return out


static func _camp(fp: Rect2, p2: Vector2, solid: bool) -> PackedStringArray:
	var out := PackedStringArray()
	var near := INF
	var far := 0.0
	for s in _samples(fp):
		var d := (s as Vector2).distance_to(HEARTH)
		near = minf(near, d)
		far = maxf(far, d)
	if near < 2.5:
		out.append("K6 inside the hearth ring")
	if _span(near, far, 3.8, 5.2):
		out.append("K6 on the store-crate ring")
	if _span(near, far, 9.0, 11.0):
		out.append("K6 on the palisade ring")
	if _span(near, far, 13.2, 14.8):
		out.append("K6 on the watchfire ring")
	if _dist_to_rect(fp, BANNER) < 1.5:
		out.append("K6 at the banner")
	if solid and near < 5.5:
		out.append("K6 solid within 5.5 m of the hearth")
	# The west gate arc: bearing 157.5-202.5 degrees from the hearth, out to r 25.
	var rel := p2 - HEARTH
	var ang := fposmod(rad_to_deg(atan2(rel.y, rel.x)), 360.0)
	if rel.length() < 25.0 and ang > 157.5 and ang < 202.5:
		out.append("K6 in the west gate arc")
	# The lane from the hearth to the East Lane at (30, 118), 4 m wide.
	var a := HEARTH
	var b := Vector2(30.0, 118.0)
	var t := clampf((p2 - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	if p2.distance_to(a.lerp(b, t)) < 2.0:
		out.append("K6 in the hearth lane")
	return out


static func _span(near: float, far: float, lo: float, hi: float) -> bool:
	return near < hi and far > lo


## Everything under the dressing node against the building and ground rules (windowed audit).
static func audit(zone: Node3D, terrain: ZoneTerrain, dress: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for n in dress.get_children():
		var n3 := n as Node3D
		if n3 == null or n3 is MultiMeshInstance3D or n3 is Decal or n3.has_meta("ov_skip"):
			continue
		var box := world_box(n3)
		if box.size == Vector3.ZERO:
			continue
		var c := context(zone, terrain)
		for b in c.buildings:
			var hits := 0
			for s in _samples(_footprint(box)):
				if _in_building(b, s, 0.3):
					hits += 1
			if hits > 0:
				out.append("%s inside a building at (%.1f, %.1f)" % [n3.name, n3.position.x, n3.position.z])
		if n3.has_meta("ov_free"):
			continue
		var rect := _footprint(box)
		var low := INF
		var high := -INF
		for s in _samples(rect):
			var g := terrain.height_at((s as Vector2).x, (s as Vector2).y)
			low = minf(low, g)
			high = maxf(high, g)
		if box.position.y - low > 0.35 and not n3.has_meta("ov_lift"):
			out.append("%s FLOATS %.2f m at (%.1f, %.1f)" % [n3.name, box.position.y - low, n3.position.x, n3.position.z])
		if high - box.position.y > 0.5 and not n3.has_meta("ov_lift"):
			out.append("%s BURIED %.2f m at (%.1f, %.1f)" % [n3.name, high - box.position.y, n3.position.x, n3.position.z])
	return out


## The AABB of everything visible under a node, in world (zone) metres.
static func world_box(n: Node3D) -> AABB:
	var have := false
	var box := AABB()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var b: AABB = m.global_transform * m.mesh.get_aabb()
		box = b if not have else box.merge(b)
		have = true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var b2: AABB = n.global_transform * (n as MeshInstance3D).mesh.get_aabb()
		box = b2 if not have else box.merge(b2)
		have = true
	return box if have else AABB(n.global_position, Vector3.ZERO)
