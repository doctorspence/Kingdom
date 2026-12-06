extends Node
## QA probe (Gullet overhaul areas 1-2, 2026-12-02): are the quarry walk lines, the quarry spawns
## and the Entrance Yard's walk line / fighting floor / roof shaft free of solid dressing, and do the
## hideout props placed as-is carry lights, particles or glass?
## Headless. Prints BLOCK lines (collider + where) and a PASS/FAIL summary.
##   Godot --headless --path . --script res://tests/run.gd -- qa_quarry_yard_probe [selftest=1]
## selftest=1 drops a 1 m box on the Mill Lane walk line first: the probe must then FAIL.

const CAP_R := 0.4
const CAP_H := 1.7
const LIFT := 0.45  # capsule bottom this far above the ground, so terrain bumps do not count

var _problems := 0
var _space: PhysicsDirectSpaceState3D
var _shape := CapsuleShape3D.new()
var _terrain: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_shape.radius = CAP_R
	_shape.height = CAP_H
	_props_check()
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 90:
		await get_tree().process_frame
	var selftest := OS.get_cmdline_user_args().has("selftest=1")
	if selftest:
		var b := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1, 1, 1)
		cs.shape = bs
		b.add_child(cs)
		b.name = "SELFTEST_BOX"
		scene.add_child(b)
		var p := Vector3(-155.0, 0, -99.0)
		b.global_position = Vector3(p.x, ZoneTerrain.at(get_tree(), p).ground_y(p) + 0.9, p.z)
	# Park the player far away so its own body is not counted.
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player:
		player.global_position = Vector3(0, 60, 150)
	for i in 20:
		await get_tree().physics_frame
	_space = get_viewport().world_3d.direct_space_state
	_terrain = scene.get_node_or_null("Terrain")
	# Quarry (world). Walk lines are 4 m wide: capsules at lateral offsets -1.6..1.6 (radius 0.4).
	_line("Mill Lane end -> adit mouth", Vector2(-144, -100), Vector2(-167.2, -98.0), 1.6, true)
	_line("ladder foot -> adit mouth", Vector2(-150, -86.5), Vector2(-167.2, -98.0), 1.6, true)
	_disc("QuarryFloor spawn r3", Vector2(-148, -98), 3.0, true)
	_disc("QuarryDeep spawn r3", Vector2(-163, -106), 3.0, true)
	_line("adit mouth -> 1 m inside", Vector2(-167.2, -98.0), Vector2(-171.0, -98.0), 0.8, true)
	# Entrance Yard (Gullet-local -> world).
	var g := scene.get_node("Gullet") as Node3D
	var o := g.global_position
	_yline("yard: west door -> east tunnel", o, Vector2(-62.0, 22.5), Vector2(-41.0, 25.0), 0.6)
	_ydisc("yard: B01 floor", o, Vector2(-52.8, 21.0), 2.0)
	_ydisc("yard: B02 floor", o, Vector2(-48.5, 30.0), 2.0)
	_yline("yard: B01 <-> B02 floor", o, Vector2(-52.8, 21.0), Vector2(-48.5, 30.0), 1.6)
	_ydisc("yard: roof shaft", o, Vector2(-51.0, 25.0), 2.0)
	_ydisc("yard: WayUp door", o, Vector2(-58.0, 22.5), 1.0)
	# Seating: every dressing mesh in QuarryWorks and the yard rectangle, bottom vs the support under it.
	for mi in scene.get_node("QuarryWorks").find_children("*", "MeshInstance3D", true, false):
		_seat("QuarryWorks", mi as MeshInstance3D)
	for mi in g.find_children("*", "MeshInstance3D", true, false):
		var c := (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		var lc := c.get_center() - o
		if lc.x > -59.5 and lc.x < -41.5 and lc.z > 15.5 and lc.z < 34.5 and c.size.y < 5.0:
			_seat("Yard", mi as MeshInstance3D)
	print("%s: %d problem(s)" % ["PASS" if _problems == 0 else "FAIL", _problems])
	get_tree().quit(0 if _problems == 0 else 1)


func _blockers(p: Vector3) -> Array:
	var t := Transform3D(Basis.IDENTITY, p + Vector3(0, LIFT + CAP_H * 0.5, 0))
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape
	q.transform = t
	var out: Array = []
	for r in _space.intersect_shape(q, 16):
		var c: Object = r.collider
		if c == null:
			continue
		var path := String((c as Node).get_path())
		if path.contains("/Terrain") or path.contains("/Edge") or (c is Area3D):
			continue
		var par := (c as Node).get_parent()
		out.append(path + " [" + (par.scene_file_path.get_file() if par else "") + "]")
	return out


func _report(label: String, seen: Dictionary) -> void:
	if seen.is_empty():
		print("ok   %s" % label)
		return
	for k in seen:
		print("BLOCK %s: %s at %s" % [label, k, seen[k]])
		_problems += 1


func _ground(x: float, z: float) -> float:
	var p := Vector3(x, 0, z)
	return ZoneTerrain.at(get_tree(), p).ground_y(p)


func _line(label: String, a: Vector2, b: Vector2, half: float, world: bool) -> void:
	var seen := {}
	var d := (b - a)
	var n := Vector2(-d.y, d.x).normalized()
	var steps := int(d.length() / 0.4)
	for i in steps + 1:
		var c := a + d * (float(i) / steps)
		var off := -half
		while off <= half + 0.001:
			var p2 := c + n * off
			var p := Vector3(p2.x, _ground(p2.x, p2.y), p2.y)
			for k in _blockers(p):
				if not seen.has(k):
					seen[k] = p
			off += 0.8
	_report(label, seen)


func _disc(label: String, c: Vector2, r: float, world: bool) -> void:
	var seen := {}
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			if Vector2(x, z).length() <= r:
				var p := Vector3(c.x + x, _ground(c.x + x, c.y + z), c.y + z)
				for k in _blockers(p):
					if not seen.has(k):
						seen[k] = p
			z += 0.5
		x += 0.5
	_report(label, seen)


func _yline(label: String, o: Vector3, a: Vector2, b: Vector2, half: float) -> void:
	var seen := {}
	var d := (b - a)
	var n := Vector2(-d.y, d.x).normalized()
	var steps := int(d.length() / 0.4)
	for i in steps + 1:
		var c := a + d * (float(i) / steps)
		var off := -half
		while off <= half + 0.001:
			var p2 := c + n * off
			var p := o + Vector3(p2.x, 0.0, p2.y)
			for k in _blockers(p):
				if not seen.has(k):
					seen[k] = p - o
			off += 0.6
	_report(label, seen)


func _ydisc(label: String, o: Vector3, c: Vector2, r: float) -> void:
	var seen := {}
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			if Vector2(x, z).length() <= r:
				var p := o + Vector3(c.x + x, 0.0, c.y + z)
				for k in _blockers(p):
					if not seen.has(k):
						seen[k] = p - o
			z += 0.5
		x += 0.5
	_report(label, seen)


## FLOAT when nothing is under the piece's bottom within 0.15 m at any of 5 points; SUNK (info only) when the
## support is more than 0.35 m above the bottom at every point.
func _seat(label: String, mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	var box := mi.global_transform * mi.get_aabb()
	if box.size.length() < 0.25:
		return
	var ex: Array[RID] = []
	var root: Node = mi.get_parent() if mi.name == "Mesh" else mi
	for b in root.find_children("*", "CollisionObject3D", true, false):
		ex.append((b as CollisionObject3D).get_rid())
	var bottom := box.position.y
	var hi := -INF
	var c := box.get_center()
	for o2: Vector2 in [Vector2.ZERO, Vector2(-0.3, -0.3), Vector2(0.3, -0.3), Vector2(-0.3, 0.3), Vector2(0.3, 0.3)]:
		var p := Vector3(c.x + o2.x * box.size.x, bottom + 0.6, c.z + o2.y * box.size.z)
		var q := PhysicsRayQueryParameters3D.create(p, p + Vector3(0, -4.0, 0))
		q.exclude = ex
		var hit := _space.intersect_ray(q)
		var y: float = hit.position.y if hit else -INF
		var tg := ZoneTerrain.at(get_tree(), p)
		if tg and label == "QuarryWorks":
			y = maxf(y, tg.ground_y(p))
		hi = maxf(hi, y)
	var who := "%s %s mesh=%s" % [label, mi.get_path(), mi.mesh.resource_name if mi.mesh.resource_name != "" else str(mi.mesh.get_aabb().size)]
	if bottom - hi > 0.15:
		print("FLOAT %s at %s gap %.2f" % [who, c, bottom - hi])
		_problems += 1
	elif hi - bottom > 0.35:
		print("SUNK  %s at %s by %.2f (info)" % [who, c, hi - bottom])


## The hideout pieces the yard / adit / descent place as-is: list lights, particles and glass-like materials.
func _props_check() -> void:
	for path in ["Mining_Equipment/rope_coil", "Camp_Equipment/bedding_open", "Storage_Containers/sack_slumped",
			"Storage_Containers/sack_grain", "Storage_Containers/barrel_water", "Storage_Containers/mining_box_tools",
			"Lighting_Props/lantern", "Mining_Equipment/rubble_small", "Wooden_Structures/barricade",
			"Storage_Containers/crate_large", "Storage_Containers/barrel_small", "Storage_Containers/crate_broken"]:
		var ps := load("res://assets/hideout/%s.scn" % path) as PackedScene
		if ps == null:
			print("PROP %s: MISSING" % path)
			_problems += 1
			continue
		var n := ps.instantiate()
		var notes: Array[String] = []
		for c in n.find_children("*", "", true, false):
			if c is Light3D:
				notes.append("LIGHT %s energy %.2f range %.1f" % [c.get_class(), (c as Light3D).light_energy, (c as OmniLight3D).omni_range if c is OmniLight3D else 0.0])
			elif c is GPUParticles3D or c is CPUParticles3D:
				notes.append("PARTICLES %s" % c.name)
			elif c is MeshInstance3D and (c as MeshInstance3D).mesh:
				var m := (c as MeshInstance3D).mesh
				for s in m.get_surface_count():
					var mat := m.surface_get_material(s)
					if mat is BaseMaterial3D:
						var bm := mat as BaseMaterial3D
						var nm := mat.resource_path.get_file() if mat.resource_path != "" else mat.resource_name
						if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or bm.metallic > 0.5 or bm.emission_enabled:
							notes.append("mat %s transp=%d metallic=%.2f emission=%s %s x%.2f albedo=%s tex=%s" % [nm, bm.transparency, bm.metallic, bm.emission_enabled, bm.emission, bm.emission_energy_multiplier, bm.albedo_color, bm.albedo_texture.resource_path.get_file() if bm.albedo_texture else "-"])
		print("PROP %s: %s" % [path, "plain" if notes.is_empty() else ", ".join(notes)])
		n.free()
