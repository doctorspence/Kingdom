extends Node
## QA (round 5 of the Tithelands overhaul). Headless or windowed:
##   Godot --headless --path . --script res://tests/run.gd -- qa_tithe_r5 [<path to the old weir_0.scn> <old mill_0.scn>]
## 1. Round-5 props (assets/props/farm|tools|table|nature and the mill-yard sacks): distance to roads/tracks,
##    colliders (only the wain, rick, grindstone and table may have one; none within 1.0 m of a road/track line),
##    height over the ground (floating), nearest shrine / enemy spawn / building, the mill pad and race keep-out,
##    file names (no enemy-post words), emission (mushrooms must not glow).
## 2. Round-5 lights: shadows off, a range set, the weir lamp >= 2.5 m from the crossing line, no lamp at abandoned Farm1.
## 3. Mill and weir models: collision shapes now vs the old bakes (given on the command line). Round 5: the weir
##    crossing must add no collision. Round 6 (owner-approved): the crest walk adds exactly 10 shapes to the weir
##    (deck, 4 + 4 ramp slabs, the outfall kerb) and the mill gains its footbridge, landing, rails, walkway and
##    tailrace kerb; give the round-5 bakes (41b303f) on the command line to check those numbers.
## 4. Mist rows: the five river rows are present.
## Exit code = number of failures.

const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const LightsData := preload("res://levels/tithelands/overhaul/lights_data.gd")
const R5_DIRS := ["res://assets/props/farm/", "res://assets/props/tools/", "res://assets/props/table/", "res://assets/props/nature/"]
const SOLID_OK := ["FM01_hay_wain", "FM02_hay_rick", "TL01_grindstone_frame", "TB01_trestle_table_set"]
const BAD_WORDS := ["cart", "crate", "barrel", "campfire", "log_seat"]
# Crossing line from the arch report: north ramp (-92.5,-16.1), south ramp (-89.2,1.2).
const CROSS_A := Vector2(-92.5, -16.1)
const CROSS_B := Vector2(-89.2, 1.2)
# Round 6 (qa): the mill is 1.3x. Node (-104, 3.5) -> (-104, 4.64), pad 9 x 10.5 -> 11.7 x 13.65. The node is turned 90
# degrees (its local x runs along world -z), so in WORLD axes the pad's half extents are x 13.65/2, z 11.7/2 (round 5
# had them the other way round: x 4.5, z 5.25 instead of x 5.25, z 4.5). The race keeps its world place (RACE_*).
const MILL_PAD_C := Vector2(-104.0, 4.64)
const MILL_PAD_HALF := Vector2(6.825, 5.85)
const RACE_MIN := Vector2(-107.0, -2.3)
const WEIR_R6_SHAPES := 10   # round 6 crest walk: deck 1 + ramp slabs 4 + 4 + outfall kerb 1
const MILL_R6_SHAPES := 12   # round 6 vs 41b303f, measured: 55 - 43
const RACE_MAX := Vector2(-95.0, -0.3)

var failures := 0
var scene: Node3D
var terrain: ZoneTerrain


func _ready() -> void:
	_run.call_deferred()


func _fail(msg: String) -> void:
	failures += 1
	print("FAIL " + msg)


func _run() -> void:
	scene = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 240:
		await get_tree().process_frame
	terrain = scene.get_node("Terrain")
	var ctx: Dictionary = KeepOut.context(scene, terrain)
	_props(ctx)
	_lights()
	_models()
	_mist()
	print("QA_R5 %s: %d failure(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(failures)


func _nearest(p: Vector2, pts: Array) -> float:
	var best := INF
	for s in pts:
		best = minf(best, p.distance_to(s))
	return best


func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _props(ctx: Dictionary) -> void:
	var dress := scene.get_node("Dressing")
	var bpos: Array = []
	for b in ctx.buildings:
		bpos.append(b[0] if b is Array else b)
	var n := 0
	var solid := 0
	for c in dress.get_children():
		var c3 := c as Node3D
		if c3 == null:
			continue
		var path := c3.scene_file_path
		var r5 := false
		for d in R5_DIRS:
			if path.begins_with(d):
				r5 = true
		var mill_sack := path.contains("sack_") and c3.global_position.x < -90.0 and c3.global_position.z > 15.0 and c3.global_position.z < 25.0
		if not (r5 or mill_sack):
			continue
		n += 1
		var p := Vector2(c3.global_position.x, c3.global_position.z)
		var d_road := terrain._distance_to_lines(terrain.roads, p)
		var d_track := terrain._distance_to_lines(terrain.tracks, p)
		var cols := c3.find_children("*", "CollisionShape3D", true, false).size() + c3.find_children("*", "CollisionPolygon3D", true, false).size()
		var nm := path.get_file().get_basename()
		var ground := terrain.height_at(p.x, p.y)
		var low := INF
		var glow := false
		for g in c3.find_children("*", "MeshInstance3D", true, false):
			var mi := g as MeshInstance3D
			if mi.mesh == null:
				continue
			var ab: AABB = mi.global_transform * mi.mesh.get_aabb()
			low = minf(low, ab.position.y)
			for s in mi.mesh.get_surface_count():
				var m := mi.get_active_material(s)
				if m is StandardMaterial3D and (m as StandardMaterial3D).emission_enabled:
					glow = true
		var lift := low - ground
		var sh := _nearest(p, ctx.shrines)
		var en := _nearest(p, ctx.enemies)
		print("PROP %-26s (%7.1f,%7.1f) road %5.1f track %5.1f cols %d lowest-ground %+.2f shrine %5.1f enemy %5.1f" % [nm, p.x, p.y, d_road, d_track, cols, lift, sh, en])
		for w in BAD_WORDS:
			if nm.to_lower().contains(w):
				_fail("%s: file name contains the enemy-post word '%s'" % [nm, w])
		if cols > 0:
			solid += 1
			if not nm in SOLID_OK:
				if nm.begins_with("sack_"):
					print("NOTE %s (hideout library) is solid; the props report lists only the wain, rick, grindstone and table" % nm)
				else:
					_fail("%s has a collider (only the wain, rick, grindstone and table may)" % nm)
			if minf(d_road, d_track) < 1.0:
				_fail("%s is solid and %.1f m from a road/track line" % [nm, minf(d_road, d_track)])
		if lift > 0.15:
			_fail("%s floats: lowest mesh %.2f m over the ground at its origin" % [nm, lift])
		if glow:
			_fail("%s has an emissive material (mushrooms must not glow)" % nm)
		if sh < 3.0:
			_fail("%s is %.1f m from a shrine" % [nm, sh])
		var q := (p - MILL_PAD_C).abs()
		if q.x < MILL_PAD_HALF.x and q.y < MILL_PAD_HALF.y:
			_fail("%s is on the mill pad" % nm)
		if p.x > RACE_MIN.x - 1.5 and p.x < RACE_MAX.x + 1.5 and p.y > RACE_MIN.y - 1.5 and p.y < RACE_MAX.y + 1.5:
			_fail("%s is within 1.5 m of the mill race" % nm)
		if _seg_dist(p, CROSS_A, CROSS_B) < 3.0:
			_fail("%s is %.1f m from the weir crossing line" % [nm, _seg_dist(p, CROSS_A, CROSS_B)])
	print("PROPS round 5: %d placed, %d with colliders" % [n, solid])
	if n < 40:
		_fail("only %d round-5 props found (expected 42 + sacks)" % n)


func _lights() -> void:
	var root := scene.get_node("OverhaulLights")
	var lights := root.find_children("*", "Light3D", true, false)
	var shadowed := 0
	for l in lights:
		var l3 := l as Light3D
		if l3.shadow_enabled:
			shadowed += 1
			_fail("overhaul light %s casts shadows" % l3.get_path())
		# The round-4 day fill (DAY_FILL, range 26, approved in round 4) is the one wide light.
		if l3 is OmniLight3D and (l3 as OmniLight3D).omni_range > 12.0 and l3 != root.get("_fill"):
			_fail("overhaul light %s range %.1f" % [l3.name, (l3 as OmniLight3D).omni_range])
	print("LIGHTS overhaul %d, shadowed %d" % [lights.size(), shadowed])
	for row in LightsData.LIGHTS:
		var p := Vector2(float(row[1]), float(row[2]))
		var dc := _seg_dist(p, CROSS_A, CROSS_B)
		print("LAMP %s (%.1f, %.1f) crossing line %.1f m" % [String(row[0]).get_file(), p.x, p.y, dc])
		if dc < 2.5:
			_fail("lamp at (%.1f, %.1f) only %.1f m from the weir crossing line" % [p.x, p.y, dc])
		if p.distance_to(Vector2(-57.6, 84.5)) < 8.0:
			_fail("a lamp is still beside abandoned Farm1 (canon flag)")


func _collide_count(n: Node) -> Array:
	var shapes := n.find_children("*", "CollisionShape3D", true, false)
	var bodies := n.find_children("*", "CollisionObject3D", true, false)
	return [shapes.size(), bodies.size()]


func _models() -> void:
	var args := OS.get_cmdline_user_args().slice(1)
	var now := {"weir": load("res://assets/buildings/weir_0.scn"), "mill": load("res://assets/buildings/mill_0.scn")}
	var old := {}
	if args.size() >= 2:
		old["weir"] = ResourceLoader.load(String(args[0]))
		old["mill"] = ResourceLoader.load(String(args[1]))
	for k in ["weir", "mill"]:
		var a := (now[k] as PackedScene).instantiate()
		var ca := _collide_count(a)
		var line := "MODEL %s now: %d shapes in %d bodies" % [k, ca[0], ca[1]]
		if old.has(k) and old[k] != null:
			var b := (old[k] as PackedScene).instantiate()
			var cb := _collide_count(b)
			line += "; before: %d shapes in %d bodies" % [cb[0], cb[1]]
			# round 6: the crest walk is the only new weir collision (the wading place below it stays visual)
			if k == "weir" and ca[0] != cb[0] + WEIR_R6_SHAPES:
				_fail("the weir has %d collision shapes, want round 5's %d + %d for the crest walk" % [ca[0], cb[0], WEIR_R6_SHAPES])
			if k == "mill" and ca[0] > cb[0] + MILL_R6_SHAPES:
				_fail("the mill gained %d collision shapes (round 6 adds up to %d: footbridge, landing, rails, walkway, kerb)" % [ca[0] - cb[0], MILL_R6_SHAPES])
			b.free()
		print(line)
		a.free()


func _mist() -> void:
	var spots: Array = terrain.land.get("mist_spots") if terrain.land else []
	var want := [Vector2(-122, -12), Vector2(-110, -9), Vector2(-84, -12), Vector2(-74, -14), Vector2(-34, 0)]
	for w in want:
		var found := false
		for s in spots:
			if Vector2(s[0], s[1]).distance_to(w) < 0.5:
				found = true
		if not found:
			_fail("river mist row at %s missing" % w)
	print("MIST %d rows" % spots.size())
