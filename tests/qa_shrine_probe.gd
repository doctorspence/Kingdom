extends Node
## QA probe (Gullet overhaul round 3, area 5 Halfway Shrine): the alcove dressing vs its guardrails,
## plus the hung-lantern ropes (built after a deferred raycast). Headless OK:
##   Godot --headless --path . --script res://tests/run.gd -- qa_shrine_probe
## Arg "standalone" loads gullet.tscn on its own (Gullet at the origin) instead of the Tithelands.
## Arg "selftest" adds a 0.5 m box in the corridor at knee height and one 1 m from the shrine (both must be reported).
## 1. Corridor (Gullet-local x 15.3..18.7, z 8..15.8): vertical rays on a 5 cm grid from 2.3 m down to the floor
##    against a trimesh copy of ShrineAlcoveDressing only (layer 20). Hits are bucketed by height above the floor.
## 2. Shrine ring (r < 1.8 m round (20, 17.6)): same, from 3 m down.
## 3. Candle lights: position, range, distance to the camp (z < 8) and deep chamber (z > 23.2).
## 4. Lantern ropes: each rope (0.025 m box from the lantern top) must end in rock, on a wall arm that ends in rock,
##    or on a post that stands on the floor.

const LAYER := 1 << 19
const SHRINE := Vector3(20.0, 0.0, 17.6)
const ALL := 0xFFFFFFFF & ~(1 << 19)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var selftest := "selftest" in OS.get_cmdline_user_args()
	var standalone := "standalone" in OS.get_cmdline_user_args()
	var scene: Node = load("res://levels/tithelands/props/gullet.tscn" if standalone else "res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	var gul := (scene if standalone else scene.get_node("Gullet")) as Node3D
	print("gullet global origin ", gul.global_position if gul.is_inside_tree() else Vector3.ZERO)
	var waited := 0
	while waited < 1500 and gul.get_node_or_null("ShrineAlcoveDressing") == null:
		await get_tree().physics_frame
		waited += 1
	for i in 60:
		await get_tree().physics_frame
	print("alcove built after physics frames: ", waited)
	var dress := gul.get_node_or_null("ShrineAlcoveDressing") as MeshInstance3D
	if dress == null:
		print("FAIL no ShrineAlcoveDressing")
		get_tree().quit(1)
		return
	print("dressing aabb (local) ", dress.get_aabb(), " surfaces ", dress.mesh.get_surface_count(), " cast_shadow ", dress.cast_shadow)
	var body := StaticBody3D.new()
	body.collision_layer = LAYER
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = dress.mesh.create_trimesh_shape()
	body.add_child(cs)
	dress.add_child(body)
	if selftest:
		for p: Vector3 in [Vector3(17.0, 0.5, 11.0), Vector3(20.0, 0.5, 18.6)]:
			var sb := StaticBody3D.new()
			sb.collision_layer = LAYER
			var c2 := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(0.5, 0.5, 0.5)
			c2.shape = bs
			sb.add_child(c2)
			sb.position = p
			gul.add_child(sb)
	for i in 4:
		await get_tree().physics_frame
	var space := gul.get_world_3d().direct_space_state
	# --- corridor: anything between 3 cm and 2.3 m above the floor, by x band ---
	var buckets := {}
	var left_max := 15.3
	var right_min := 18.7
	var x := 15.3
	while x <= 18.7001:
		var z := 8.0
		while z <= 15.8001:
			var f := _floor(gul, space, x, z)
			var h := _hit(gul, space, Vector3(x, 2.3, z), Vector3.DOWN, 2.3 - f + 0.2, LAYER)
			if h != Vector3.INF:
				var a := h.y - f
				var key := "flat<=2cm" if a <= 0.02 else ("2-3cm" if a <= 0.03 else ("3-10cm" if a <= 0.1 else ">10cm"))
				buckets[key] = buckets.get(key, 0) + 1
				if a > 0.03:
					if x < 17.0:
						left_max = maxf(left_max, x)
					else:
						right_min = minf(right_min, x)
					if x > 15.5 and x < 18.44:
						buckets["inner_count"] = buckets.get("inner_count", 0) + 1
						if a > buckets.get("inner_max", 0.0):
							buckets["inner_max"] = a
							buckets["inner_max_at"] = Vector3(x, h.y, z)
					if not buckets.has("ex_" + key) or (buckets["ex_" + key] as Vector4).w < a:
						buckets["ex_" + key] = Vector4(x, h.y, z, a)
			z += 0.05
		x += 0.05
	print("CORRIDOR hits by height above floor ", buckets)
	print("CORRIDOR clear width for anything > 3 cm tall: x ", left_max, " .. ", right_min)
	# Jamb faces exactly: horizontal rays at several heights from the corridor middle.
	for y: float in [0.3, 1.0, 1.8, 2.2]:
		var l := _hit(gul, space, Vector3(17.0, y, 13.7), Vector3.LEFT, 3.0, LAYER)
		var r := _hit(gul, space, Vector3(17.0, y, 13.7), Vector3.RIGHT, 3.0, LAYER)
		var lr := _hit(gul, space, Vector3(17.0, y, 13.7), Vector3.LEFT, 3.0, 1)
		var rr := _hit(gul, space, Vector3(17.0, y, 13.7), Vector3.RIGHT, 3.0, 1)
		print("JAMB y ", y, " dressing faces x ", snappedf(l.x, 0.001), " / ", snappedf(r.x, 0.001), "  rock collision x ", snappedf(lr.x, 0.001), " / ", snappedf(rr.x, 0.001))
	# Lowest dressing underside over the walking corridor around the frame (ignore the flags: start at 0.3 m).
	var low := 99.0
	var low_at := Vector3.ZERO
	x = 15.5
	while x <= 18.44:
		var z := 12.8
		while z <= 14.6:
			var f := _floor(gul, space, x, z)
			var h := _hit(gul, space, Vector3(x, f + 0.3, z), Vector3.UP, 4.0, LAYER)
			if h != Vector3.INF and h.y - f < low:
				low = h.y - f
				low_at = h
			z += 0.05
		x += 0.05
	print("FRAME lowest dressing underside over x15.5..18.44 (between the jambs) z12.8..14.6: ", snappedf(low, 0.001), " m above floor at ", low_at)
	# --- shrine ring ---
	buckets = {}
	x = SHRINE.x - 1.8
	while x <= SHRINE.x + 1.8:
		var z := SHRINE.z - 1.8
		while z <= SHRINE.z + 1.8:
			var d := Vector2(x - SHRINE.x, z - SHRINE.z).length()
			if d < 1.8:
				var f := _floor(gul, space, x, z)
				var h := _hit(gul, space, Vector3(x, 3.0, z), Vector3.DOWN, 3.0 - f + 0.2, LAYER)
				if h != Vector3.INF:
					var a := h.y - f
					var key := "<=2cm" if a <= 0.02 else ("2-5cm" if a <= 0.05 else ("5-12cm" if a <= 0.12 else ">12cm"))
					buckets[key] = buckets.get(key, 0) + 1
					if a > 0.02 and (not buckets.has("ex_" + key) or (buckets["ex_" + key] as Vector4).w < a):
						buckets["ex_" + key] = Vector4(x, h.y, z, a)
					if a > 0.02:
						buckets["nearest_raised"] = minf(buckets.get("nearest_raised", 9.0), d)
			z += 0.05
		x += 0.05
	print("SHRINE RING r<1.8 dressing hits by height above floor ", buckets)
	# --- candle lights ---
	for c in gul.get_children():
		if c is OmniLight3D and String(c.name).begins_with("ShrineAlcoveCandleLight"):
			var l := c as OmniLight3D
			print("CANDLE ", l.position, " energy ", snappedf(l.light_energy, 0.01), " range ", l.omni_range, " shadow ", l.shadow_enabled,
					" | to camp z<8: ", snappedf(l.position.z - 8.0, 0.01), " | to deep chamber z>23.2: ", snappedf(23.2 - l.position.z, 0.01))
	for c in gul.get_children():
		if c is OmniLight3D and not String(c.name).begins_with("ShrineAlcove"):
			var l := c as OmniLight3D
			var d := l.position.distance_to(Vector3(19.0, 1.0, 17.0))
			if d < l.omni_range + 4.0:
				print("NEAR-LIGHT ", l.position, " range ", l.omni_range, " energy ", snappedf(l.light_energy, 0.01), " shadow ", l.shadow_enabled, " dist to alcove centre ", snappedf(d, 0.01))
	# --- lantern ropes ---
	var panes := []
	var sticks := []
	for m in gul.get_children():
		if m is MeshInstance3D and (m as MeshInstance3D).mesh is BoxMesh:
			var mi := m as MeshInstance3D
			var bm := mi.mesh as BoxMesh
			if bm.size.is_equal_approx(Vector3(0.15, 0.28, 0.15)):
				panes.append(mi.position)
			elif is_equal_approx(bm.size.y, bm.size.z) and (is_equal_approx(bm.size.y, 0.025) or is_equal_approx(bm.size.y, 0.05)):
				var ax := mi.basis.x.normalized() * bm.size.x * 0.5
				sticks.append([mi.position - ax, mi.position + ax, bm.size.y])
	var floats := 0
	var kinds := {}
	for at: Vector3 in panes:
		var rope = null
		for s in sticks:
			if s[2] < 0.03 and ((s[0] as Vector3).distance_to(at + Vector3(0, 0.2, 0)) < 0.02 or (s[1] as Vector3).distance_to(at + Vector3(0, 0.2, 0)) < 0.02):
				rope = s
		if rope == null:
			print("ROPE lantern ", at, " NO ROPE FOUND  <-- FLOATING")
			floats += 1
			continue
		var top: Vector3 = rope[1] if (rope[1] as Vector3).y > (rope[0] as Vector3).y else rope[0]
		var kind := ""
		var detail := ""
		var up := _hit(gul, space, at + Vector3(0, 0.3, 0), Vector3.UP, top.y - at.y - 0.3 + 0.02, ALL)
		if up != Vector3.INF:
			kind = "into solid"
			detail = "first solid at %.2f, rope runs on to %.2f (%.2f m past it)" % [up.y, top.y, top.y - up.y]
			# Does the rope end poke out above an outside surface (hill)?
			var down := _hit(gul, space, top + Vector3(0, 2.0, 0), Vector3.DOWN, 2.0, ALL)
			if down == Vector3.INF:
				detail += " | top end in open air or inside rock"
			elif down.y < top.y:
				detail += " | TOP POKES %.2f m ABOVE A SURFACE at %.2f" % [top.y - down.y, down.y]
		else:
			detail = "nothing solid between lantern and rope top %.2f" % top.y
			for s in sticks:
				if s[2] < 0.04:
					continue
				var e0: Vector3 = s[0]
				var e1: Vector3 = s[1]
				var other := Vector3.INF
				if e0.distance_to(top) < 0.03:
					other = e1
				elif e1.distance_to(top) < 0.03:
					other = e0
				if other == Vector3.INF:
					continue
				var dir := (other - top)
				var reach := dir.length()
				var hit := _hit(gul, space, top, dir.normalized(), reach + 0.2, ALL)
				var lbl := "post" if dir.y < -0.5 else "wall arm"
				if hit != Vector3.INF and top.distance_to(hit) > reach - 0.2:
					kind = lbl
					detail = "%s %.2f m, solid at %.2f m" % [lbl, reach, top.distance_to(hit)]
				else:
					detail = "%s %.2f m, solid %s" % [lbl, reach, ("none" if hit == Vector3.INF else "at %.2f m" % top.distance_to(hit))]
		var ceil := _hit(gul, space, at + Vector3(0, 0.3, 0), Vector3.UP, 8.0, ALL)
		detail += " | rock above lantern now: " + ("none within 8 m" if ceil == Vector3.INF else "%.2f m" % (ceil.y - at.y))
		if kind == "":
			floats += 1
			print("ROPE lantern ", at, " ", detail, "  <-- FLOATING")
		else:
			kinds[kind] = kinds.get(kind, 0) + 1
			print("ROPE lantern ", at, " ", kind, ": ", detail)
	print("ROPES lanterns ", panes.size(), " anchored ", kinds, " floating ", floats)
	print("QA_SHRINE_PROBE DONE")
	get_tree().quit(0)


func _floor(gul: Node3D, space: PhysicsDirectSpaceState3D, x: float, z: float) -> float:
	var h := _hit(gul, space, Vector3(x, 1.5, z), Vector3.DOWN, 3.0, 1)
	return h.y if h != Vector3.INF else 0.0


func _hit(gul: Node3D, space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, len: float, mask: int) -> Vector3:
	var o := gul.to_global(from)
	var d := gul.global_transform.basis * dir
	var q := PhysicsRayQueryParameters3D.create(o, o + d * len, mask)
	var r := space.intersect_ray(q)
	if r.has("position"):
		return gul.to_local(r["position"] as Vector3)
	return Vector3.INF
