extends Node
## QA (round 4 of the Tithelands overhaul), windowed (crows' visuals, life and sounds skip in headless):
##   Godot --path . --resolution 1600x900 --script res://tests/run.gd -- qa_tithe_r4
## 1. Load time: until every overhaul node incl. OverhaulVerges, OverhaulPerchCrows and OverhaulLife has built.
## 2. The three round-4 nodes: KeepOut violations, collision bodies, lights (shadowed?), shadow casters, draw nodes.
## 3. Crows: every perched bird's height over the terrain and over the first collider below it (walls/fences), the
##    nearest shrine (canon: none within 6 m), nearest road; the largest group (a "cluster over a body" guard).
## 4. Life: small-bird groups and hares vs roads and shrines; moths vs shrines and the shrine candles (canon); flies.
## 5. Day / night / Gullet switches: what is visible, which sound layers want to play, nothing in the Gullet.
## 6. Every AudioStreamPlayer* in the zone by bus (ambience must be on Ambience, music on Music).
## 7. Scares: walking at a crow site, a bird group and a hare fires took_off / flushed.
## Exit code = number of failures.

const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const LightsData := preload("res://levels/tithelands/overhaul/lights_data.gd")
const NODES := ["OverhaulDressing", "OverhaulLights", "OverhaulFields", "OverhaulWalls", "OverhaulCottages", "OverhaulCrows", "OverhaulBushes", "OverhaulVerges", "OverhaulPerchCrows", "OverhaulLife", "OverhaulSounds"]

var failures := 0
var scene: Node3D
var terrain: ZoneTerrain
var dn: Node
var shrines: Array = []
var took := []
var flushed := []


func _ready() -> void:
	_run.call_deferred()


func _fail(msg: String) -> void:
	failures += 1
	print("FAIL " + msg)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	scene = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	var built_at := -1
	var r3_at := -1
	for f in 2400:
		await get_tree().process_frame
		var v := scene.get_node_or_null("OverhaulVerges")
		var cot := scene.get_node_or_null("OverhaulCottages")
		var life := scene.get_node_or_null("OverhaulLife")
		var crows := scene.get_node_or_null("OverhaulPerchCrows")
		var r3_ok := (v == null or int(v.get("patch_count")) > 0) and (cot == null or cot.get_child_count() > 0)
		if r3_ok and r3_at < 0:
			r3_at = Time.get_ticks_msec() - t0
		if r3_ok and (life == null or bool(life.get("_built"))) and (crows == null or crows.get("_mmi") != null):
			built_at = Time.get_ticks_msec() - t0
			break
	print("LOADTIME every overhaul node built %d ms after the start (the round-3 nodes: %d ms)" % [built_at, r3_at])
	if built_at < 0 or built_at > 20000:
		_fail("load: not built within 20 s")
	await _frames(60)
	terrain = scene.get_node("Terrain")
	dn = scene.get_node_or_null("DayNight")
	shrines = KeepOut.context(scene, terrain).shrines
	print("SHRINES %d in the zone context" % shrines.size())
	_nodes()
	_crows()
	_life()
	_audio()
	await _scares()
	await _switches()
	print("QA_R4 %s: %d failure(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(failures)


func _nearest(p: Vector2, pts: Array) -> float:
	var best := INF
	for s in pts:
		best = minf(best, p.distance_to(s))
	return best


func _road(p: Vector3) -> float:
	var rd := KeepOut.road_distances(terrain, Rect2(p.x - 0.1, p.z - 0.1, 0.2, 0.2))
	return minf(rd.x, minf(rd.y, rd.z))


# ---- 2. nodes -----------------------------------------------------------------------------------

func _nodes() -> void:
	for nm in NODES:
		var node := scene.get_node_or_null(nm)
		if node == null:
			_fail("node %s missing" % nm)
			continue
		var viol: PackedStringArray = node.get("violations") if node.get("violations") != null else PackedStringArray()
		var bodies := node.find_children("*", "CollisionObject3D", true, false).size()
		var lights := node.find_children("*", "Light3D", true, false)
		var shadowed := 0
		for l in lights:
			if (l as Light3D).shadow_enabled:
				shadowed += 1
		var vis := node.find_children("*", "GeometryInstance3D", true, false)
		var casters := 0
		for g in vis:
			if (g as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and (g as GeometryInstance3D).visible:
				casters += 1
		print("NODE %s: %d violations, %d bodies, %d lights (%d shadowed), %d geometry nodes (%d cast shadows)" % [nm, viol.size(), bodies, lights.size(), shadowed, vis.size(), casters])
		for s in viol.slice(0, 5):
			print("    " + s)
		if viol.size() > 0:
			_fail("%s has %d keep-out violations" % [nm, viol.size()])
		if shadowed > 0:
			_fail("%s has %d shadowed lights" % [nm, shadowed])
		if nm in ["OverhaulPerchCrows", "OverhaulLife", "OverhaulSounds"] and bodies > 0:
			_fail("%s has collision bodies" % nm)


# ---- 3. crows -----------------------------------------------------------------------------------

func _crows() -> void:
	var c := scene.get_node_or_null("OverhaulPerchCrows")
	if c == null:
		return
	var space := scene.get_world_3d().direct_space_state
	var by_kind := {}
	var worst_float := ["", -INF]
	var worst_bury := ["", INF]
	var near_shrine := INF
	var per_site := {}
	var birds: Array = c.get("birds")
	var slots: Array = c.get("slots")
	for b in birds:
		if int(b.state) != 0:
			continue
		var sl = slots[b.slot]
		var p: Vector3 = b.pos
		var kind: String = sl.kind
		by_kind[kind] = int(by_kind.get(kind, 0)) + 1
		per_site[sl.site] = int(per_site.get(sl.site, 0)) + 1
		var g := terrain.height_at(p.x, p.z)
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 3.0)
		var hit := space.intersect_ray(q)
		var gap := p.y - g
		var col_gap := (p.y - (hit.position as Vector3).y) if hit else NAN
		var sd := _nearest(Vector2(p.x, p.z), shrines)
		near_shrine = minf(near_shrine, sd)
		var line := "CROW %-8s act %d (%.1f, %.2f, %.1f) over ground %.2f m, over collider %s, shrine %.1f m, road %.1f m" % [kind, int(b.act), p.x, p.y, p.z, gap, ("%.2f (%s)" % [col_gap, (hit.collider as Node).name]) if hit else "none", sd, _road(p)]
		print(line)
		if kind == "ground" and absf(gap) > 0.06 and not (int(b.act) in [2, 5]):  # (2 HOP, 5 SLOTHOP: mid-hop is in the air)
			_fail("ground crow off the ground: " + line)
		if hit and kind in ["wall", "fence"]:
			if col_gap > worst_float[1]:
				worst_float = [line, col_gap]
			if col_gap < worst_bury[1]:
				worst_bury = [line, col_gap]
	print("CROWS perched by kind %s; largest site %d birds; nearest shrine %.1f m" % [str(by_kind), per_site.values().max() if per_site.size() > 0 else 0, near_shrine])
	print("CROWS on walls/fences: highest over the collider %.2f m, lowest %.2f m" % [worst_float[1], worst_bury[1]])
	if near_shrine < 6.0:
		_fail("a crow within 6 m of a shrine (%.1f m)" % near_shrine)


# ---- 4. life ------------------------------------------------------------------------------------

func _life() -> void:
	var l := scene.get_node_or_null("OverhaulLife")
	if l == null:
		return
	var min_road := INF
	var min_shrine := INF
	for g in l.get("_groups"):
		for b in g.birds:
			var p: Vector3 = b.pos
			min_road = minf(min_road, _road(p))
			min_shrine = minf(min_shrine, _nearest(Vector2(p.x, p.z), shrines))
	print("LIFE small birds: nearest road %.1f m, nearest shrine %.1f m" % [min_road, min_shrine])
	var hr := INF
	var hs := INF
	for r in l.get("_rabbits"):
		hr = minf(hr, _road(r.pos))
		hs = minf(hs, _nearest(r.home, shrines))
		print("LIFE hare home (%.1f, %.1f) road %.1f m shrine %.1f m" % [r.home.x, r.home.y, _road(r.pos), _nearest(r.home, shrines)])
	if hr < 1.0:
		_fail("a hare on a road (%.1f m)" % hr)
	# moths: never at the shrine candles or a shrine (canon)
	var candles: Array = []
	for e in LightsData.LIGHTS:
		if String(e[0]).contains("candle"):
			candles.append(Vector2(e[1], e[2]))
	var mm: MultiMesh = (l.get("_moth_mi") as MultiMeshInstance3D).multimesh
	var ms := INF
	var mc := INF
	var spots := {}
	for i in mm.instance_count:
		var o := mm.get_instance_transform(i).origin
		ms = minf(ms, _nearest(Vector2(o.x, o.z), shrines))
		mc = minf(mc, _nearest(Vector2(o.x, o.z), candles))
		spots["%d,%d" % [roundi(o.x), roundi(o.z)]] = int(spots.get("%d,%d" % [roundi(o.x), roundi(o.z)], 0)) + 1
	print("LIFE moths %d at %s; nearest shrine %.1f m, nearest shrine candles %.1f m" % [mm.instance_count, str(spots), ms, mc])
	if ms < 4.0 or mc < 4.0:
		_fail("moths at a shrine or the shrine candles")
	var fm: MultiMesh = (l.get("_fly_mi") as MultiMeshInstance3D).multimesh
	var fspots := {}
	for i in fm.instance_count:
		var o := fm.get_instance_transform(i).origin
		fspots["%d,%d" % [roundi(o.x), roundi(o.z)]] = int(fspots.get("%d,%d" % [roundi(o.x), roundi(o.z)], 0)) + 1
	var fs := INF
	for i in fm.instance_count:
		var o := fm.get_instance_transform(i).origin
		fs = minf(fs, _nearest(Vector2(o.x, o.z), shrines))
	print("LIFE flies %d at %s; nearest shrine %.1f m" % [fm.instance_count, str(fspots), fs])
	if fs < 3.0:
		_fail("flies swirl at a shrine (%.1f m from it; canon: insects gathering at a shrine)" % fs)


# ---- 6. audio buses -----------------------------------------------------------------------------

func _audio() -> void:
	var per := {}
	for p in get_tree().root.find_children("*", "", true, false):
		if not (p is AudioStreamPlayer or p is AudioStreamPlayer3D or p is AudioStreamPlayer2D):
			continue
		var top: Node = p
		while top.get_parent() != scene and top.get_parent() != get_tree().root and top.get_parent() != null:
			top = top.get_parent()
		var key := "%s -> %s" % [top.name, String(p.get("bus"))]
		per[key] = int(per.get(key, 0)) + 1
	for k in per:
		print("AUDIO %s x%d" % [k, per[k]])
		if String(k).begins_with("OverhaulSounds") and not String(k).ends_with("Ambience"):
			_fail("OverhaulSounds player off the Ambience bus: " + k)


# ---- 5. day / night / Gullet ----------------------------------------------------------------------

func _state(tag: String) -> void:
	var c := scene.get_node("OverhaulPerchCrows")
	var l := scene.get_node("OverhaulLife")
	var s := scene.get_node("OverhaulSounds")
	var playing := 0
	var loud := -80.0
	for p in s.find_children("*", "AudioStreamPlayer3D", true, false):
		var a := p as AudioStreamPlayer3D
		if a.playing:
			playing += 1
			loud = maxf(loud, a.volume_db)
	print("STATE %s: night %.2f cave %.2f | crows visible %s mmi %s | life visible %s moths %s flies %s | sound targets %s levels %s, %d playing (loudest %.0f dB)" % [tag, DayNight.night, DayNight.cave,
		c.visible, (c.get("_mmi") as Node3D).visible if c.get("_mmi") else "-", l.visible,
		(l.get("_moth_mi") as Node3D).visible, (l.get("_fly_mi") as Node3D).visible, str(s.get("targets")), str(s.get("levels")), playing, loud])


func _switches() -> void:
	dn.call("set_time", 0.30)
	await _frames(240)
	_state("day")
	var s := scene.get_node("OverhaulSounds")
	var t: Dictionary = s.get("targets")
	if float(t[&"crickets"]) > 0.01:
		_fail("crickets by day")
	dn.call("set_time", 0.85)
	await _frames(240)
	_state("night")
	t = s.get("targets")
	if float(t[&"birds"]) > 0.01:
		_fail("birdsong at night")
	if float(t[&"crickets"]) < 0.1:
		_fail("no crickets at night")
	if not (scene.get_node("OverhaulLife").get("_moth_mi") as Node3D).visible:
		_fail("no moths at night")
	# The Gullet: DayNight works out `cave` from the camera every frame; hold it at 1.
	dn.set_process(false)
	DayNight.cave = 1.0
	await _frames(300)
	_state("gullet (night)")
	dn.call("set_time", 0.30)
	DayNight.cave = 1.0
	await _frames(300)
	_state("gullet (day)")
	var lv: Dictionary = s.get("levels")
	for k in lv:
		if float(lv[k]) > 0.01:
			_fail("sound layer %s still on in the Gullet (%.2f)" % [k, lv[k]])
	if scene.get_node("OverhaulLife").visible:
		_fail("life visible in the Gullet")
	var cm = scene.get_node("OverhaulPerchCrows").get("_mmi")
	if scene.get_node("OverhaulPerchCrows").visible and cm and (cm as Node3D).visible:
		_fail("perched crows visible in the Gullet")
	DayNight.cave = 0.0
	dn.set_process(true)
	await _frames(120)


# ---- 7. scares ----------------------------------------------------------------------------------

func _scares() -> void:
	var c := scene.get_node("OverhaulPerchCrows")
	var l := scene.get_node("OverhaulLife")
	c.connect(&"took_off", func(w: Vector3, n: int) -> void: took.append([w, n]))
	l.connect(&"flushed", func(w: Vector3, k: StringName) -> void: flushed.append([w, k]))
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	dn.call("set_time", 0.30)
	await _frames(60)
	# a crow site: the first perched bird
	var target := Vector3.INF
	for b in c.get("birds"):
		if int(b.state) == 0:
			target = b.pos
			break
	if target != Vector3.INF:
		player.global_position = Vector3(target.x + 3.0, terrain.height_at(target.x + 3.0, target.z) + 0.3, target.z)
		await _frames(150)
		print("SCARE crows: %d take-off event(s) after standing 3 m from (%.1f, %.1f): %s" % [took.size(), target.x, target.z, str(took)])
		if took.is_empty():
			_fail("no crow take-off when standing 3 m away")
	# a hare and a bird group
	var hare: Vector2 = (l.get("_rabbits") as Array)[0].home if (l.get("_rabbits") as Array).size() > 0 else Vector2.INF
	if hare != Vector2.INF:
		print("SCARE hare 0 state before: %d (0 graze, 1 sit, 2 bolt, 3 hidden, 4 return)" % int((l.get("_rabbits") as Array)[0].state))
		player.global_position = Vector3(hare.x + 4.0, terrain.height_at(hare.x + 4.0, hare.y) + 0.3, hare.y)
		await _frames(150)
	var grp: Vector2 = (l.get("_groups") as Array)[0].center if (l.get("_groups") as Array).size() > 0 else Vector2.INF
	if grp != Vector2.INF:
		player.global_position = Vector3(grp.x + 2.0, terrain.height_at(grp.x + 2.0, grp.y) + 0.3, grp.y)
		await _frames(150)
	var kinds := {}
	for f in flushed:
		kinds[f[1]] = int(kinds.get(f[1], 0)) + 1
	print("SCARE life: flushed %s" % str(kinds))
	if not kinds.has(&"rabbit"):
		_fail("no hare bolted when standing 4 m away")
	if not kinds.has(&"small_birds"):
		_fail("no small-bird flush when standing 2 m from a group")
