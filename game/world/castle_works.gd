class_name CastleWorks
extends Node3D
## Builds the fortress of HIGHCROWN_FORTRESS_PLAN.md from a layout script: curtain walls with
## flat **walkable wall walks** and merlons, towers whose platforms are level with the walks
## (some with a tall turret), gatehouses, breaches, **stairs**, **interiors** (halls with doors,
## pillars, an upper floor), the keep, **underground rooms and tunnels** (open to the sky
## where they come up through the ground), cliff **ledges**, the drawbridge, the siege camp
## (palisades, stakes, ballistae, trebuchets, tents), graves, props, lights and smoke.
## Built in code the same way on every machine, merged into a few meshes per material, with
## collision. Interiors and tunnels are registered as indoor for DayNight. Positions are in
## this node's space, which must match the terrain's (both at the zone origin).

@export var layout: Script
@export var terrain: ZoneTerrain

# Rough stones in mortar for whole walls, plain dressed blocks for corners, corbels and steps, dressed courses (with
# joints) for long bands (tools/paint_castle_stone.gd).
const STONE := preload("res://assets/castle/stone/rubble.tres")
const DARK_STONE := preload("res://assets/castle/stone/rubble_dark.tres")
const TRIM := preload("res://assets/castle/stone/dressed.tres")
const TRIM_DARK := preload("res://assets/castle/stone/dressed_dark.tres")
const BAND := preload("res://assets/castle/stone/band.tres")
const BAND_DARK := preload("res://assets/castle/stone/band_dark.tres")
## The same stone mapped round a tower instead of along a wall (_round_side).
const ROUND := {
	STONE: preload("res://assets/castle/stone/rubble_round.tres"),
	DARK_STONE: preload("res://assets/castle/stone/rubble_dark_round.tres"),
	K_ASHLAR: preload("res://assets/castle/stone/keep_rubble_round.tres"),
}
const SLATE := preload("res://assets/castle/stone/slates.tres")
const FLAG := preload("res://assets/castle/stone/flags.tres")
## The Great Hall's own walls and windows from inside (tools/paint_great_hall.gd).
const LIMEWASH: Material = preload("res://assets/castle/hall/limewash.tres")
const DADO: Material = preload("res://assets/castle/hall/dado.tres")
const DADO_NOBLE: Material = preload("res://assets/castle/noble/dado.tres")
const DADO_COMMANDERY: Material = preload("res://assets/castle/commandery/dado.tres")
const CHAPEL_FIELD: Material = preload("res://assets/castle/chapel/field.tres")
const CHAPEL_GABLE := [-3.4, 0.0, 3.4]   # the tall windows in both its end walls
const GLASS_IN: Material = preload("res://assets/castle/hall/glass.tres")
const GLASS: Material = preload("res://assets/castle/stone/leaded.tres")
const GLASS_DIM: Material = preload("res://assets/castle/stone/leaded_dim.tres")
const GLASS_BRIGHT: Material = preload("res://assets/castle/stone/leaded_bright.tres")
const IRON := preload("res://levels/common/materials/iron.tres")
const WOOD := preload("res://levels/common/materials/dark_wood.tres")
const PLANK := preload("res://levels/common/materials/wood.tres")
const CLOTH := preload("res://levels/common/materials/cloth_white.tres")
const CRAFT := preload("res://game/world/oak_craft.gd")
const RED := preload("res://levels/common/materials/cloth_red.tres")
const PLASTER := preload("res://levels/common/materials/plaster.tres")
const CANVAS := preload("res://levels/common/materials/canvas.tres")

const PROP_SCENES := {
	"barricade": "res://levels/tithelands/props/barricade.tscn",
	"cart": "res://levels/tithelands/props/cart.tscn",
	"brazier": "res://assets/outpost/castle_approach/CP05_standing_iron_brazier.scn",
	"barrels": "res://assets/outpost/castle_approach/CP14_supply_barrels.scn",
	"crates": "res://assets/outpost/castle_approach/CP15_supply_crates.scn",
	"banner": "res://assets/outpost/castle_approach/CP03_banner_pole.scn",
	"spears": "res://assets/outpost/castle_approach/CP11_spear_rack.scn",
	"lantern": "res://assets/outpost/castle_approach/CP17_iron_lantern.scn",
	"tent": "res://levels/tithelands/props/tent.tscn",
}

var L: Script
var _batches := {}     # district key -> {Material -> SurfaceTool}
## True while the underground rooms and tunnels are built: their meshes go in "underground"
## batches, hidden while the camera is above ground and not near a stairwell.
var _ug := false
var _ug_nodes: Array = []
var _ug_shown := true
var _ug_timer := 0.0
## Cell size (m) of the per-district mesh grid.
const DISTRICT := 60.0
## The height of a door gap in a wall (m).
const DOOR_H := 4.2
## Group of every underground mesh (also the Dressing node's), toggled together.
const UG_GROUP := &"highcrown_underground"
## The camera counts as "near a stairwell" within this distance (m) of an open well.
const WELL_SHOW := 90.0
var _body: StaticBody3D
## Set by the open world before this node is added: its saved pieces are then left for stream_steps, a few a frame.
var streamed := false
var _steps: Array[Callable] = []
var _unseen := false
var _indoor: Array = []
## Where a stair arrives beside a wall walk: [wall index, t from, t to, side (+1/-1)].
var _walk_openings: Array = []
## Open stairwells and shafts (tunnels and rooms coming up through the ground): [Rect2 in xz,
## floor y]. Hall floors are cut there, and furniture is kept out of them.
var _wells: Array = []
## Hollow towers (K3): tower index in L.TOWERS -> its spec in L.HOLLOW_TOWERS.
var _hollow := {}


## Stairwell walls stand at least this far above the bank beside them.
const BANK_LIP := 0.35
## How far the stone sill runs past a tunnel end that comes out at ground level.
const SILL := 1.1


func _ready() -> void:
	if layout == null or terrain == null:
		return
	L = layout
	_find_openings()
	_find_wells()
	# Built before with the same layout, ground and scripts: load that (BakeScene), not 13 s of building.
	var ck := _bake_key()
	if ck != "" and _load_baked(ck):
		return
	_body = StaticBody3D.new()
	_body.name = "Collision"
	add_child(_body)
	_build()
	if ck != "" and BakeScene.save_pieces(self, scene_kind(), ck, {&"indoor": _indoor.duplicate(true), &"keep_fixtures": keep_fixtures.duplicate(true)}):
		_load_baked(ck)
	else:
		_finish()


func _build() -> void:
	for i in L.WALLS.size():
		var w: Array = L.WALLS[i]
		_wall_run(i, w[0], w[1], w[2], w[3])
	for ht: Dictionary in _list("HOLLOW_TOWERS"):
		_hollow[int(ht.tower)] = ht
	for ti in L.TOWERS.size():
		_tower(L.TOWERS[ti], ti)
	for g: Array in L.GATES:
		_gate(g)
	for b: Array in L.BREACHES:
		_breach(b)
	for s: Array in L.STAIRS:
		_layout_stair(s)
	for b: Array in L.BRIDGES:
		_bridge(b[0], b[1], b[2])
	for h: Array in L.HALLS:
		_hall(h)
	_keep()
	_ug = true
	for r: Array in L.ROOMS:
		_room(r)
	for t: Array in L.TUNNELS:
		_tunnel(t[1], t[2], t[3], t[4] if t.size() > 4 else {})
	_ug = false
	var ledge_opts := _list("LEDGE_OPTS")
	for i in L.LEDGES.size():
		_ledge(L.LEDGES[i], ledge_opts[i] if i < ledge_opts.size() else {})
	_drawbridge()
	_siege()
	for c: Array in L.COVER:
		_unseen = c.size() > 5   # its look is the yards' (levels/highcrown/highcrown_yards.gd); here only its solid shape
		_cover(c)
	_unseen = false
	for w: Array in _list("RAMP_WALLS"):
		_ramp_wall(w)
	for p: Vector2 in L.GRAVES:
		_grave(p)
	_commit()
	_props()
	_smoke()
	_ladders()
	_water()


## After building or loading: the indoor boxes for DayNight and the lights' fading.
func _finish() -> void:
	# DayNight tests the camera's world position; these boxes were gathered in this node's
	# space, and the open world puts the zone away from the origin.
	for b: Array in _indoor:
		b[0] = global_transform * (b[0] as AABB)
	DayNight.indoor_boxes = _indoor
	# Lights fade out with distance (there are hundreds), and never cast shadows.
	for c in find_children("*", "OmniLight3D", true, false):
		var l := c as OmniLight3D
		if l:
			l.distance_fade_enabled = true
			l.distance_fade_begin = 38.0
			l.distance_fade_length = 12.0
			l.shadow_enabled = false
	_ug_nodes.clear()
	for n in find_children("*", "MeshInstance3D", true, false):
		if n.is_in_group(UG_GROUP):
			_ug_nodes.append(n)
	set_process(not _ug_nodes.is_empty())


## Underground pieces that arrived after the castle (CastleDressing): shown or hidden as the castle's own are now.
func match_underground(from: Node) -> void:
	for n in get_tree().get_nodes_in_group(UG_GROUP):
		if from.is_ancestor_of(n):
			(n as Node3D).visible = _ug_shown


## Underground meshes are drawn only while the camera is below the ground, or within
## WELL_SHOW metres of an open stairwell or shaft (the only places you can see them from above).
func _process(delta: float) -> void:
	_ug_timer -= delta
	if _ug_timer > 0.0:
		return
	_ug_timer = 0.2
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	# In this node's space, like the ground and the wells: the open world places the zone
	# away from the origin (Net.ZONE_ORIGINS).
	var p := to_local(cam.global_position)
	var show_ug := p.y < _h(p.x, p.z) - 0.3
	if not show_ug:
		var q := Vector2(p.x, p.z)
		for w: Array in _wells:
			var r: Rect2 = w[0]
			var near := Vector2(clampf(q.x, r.position.x, r.end.x), clampf(q.y, r.position.y, r.end.y))
			if Vector3(near.x, _h(near.x, near.y), near.y).distance_to(p) < WELL_SHOW:
				show_ug = true
				break
	if show_ug != _ug_shown:
		_ug_shown = show_ug
		for n in get_tree().get_nodes_in_group(UG_GROUP):
			(n as Node3D).visible = show_ug


# ---- the baked copy -------------------------------------------------------------
# Building the fortress takes about 13 s. What it builds depends only on the layout, the
# ground (the terrain's own cache key) and these scripts, so the result is saved once as a
# scene in user://bake_cache/ and loaded after that. (Exported games have no script source:
# BakeCache gives no key there and the fortress is built every time.)

func _bake_key() -> String:
	var tk: String = terrain.call(&"_cache_key") if terrain.has_method(&"_cache_key") else ""
	if tk == "":
		return ""
	return BakeCache.key(["res://game/world/castle_works.gd", "res://game/world/bake_scene.gd", "res://game/world/oak_craft.gd", "res://game/world/chest_models.gd", "res://game/world/gullet_timbers.gd", (L as Script).resource_path if L is Script else ""], [tk, name])


func scene_kind() -> String:
	return "castle_%s" % name


## Where wagon k of a row of n stands along the row: nose to tail, not through each other (they are 3.4 m long).
static func wagon_place(k: int, n: int) -> float:
	return (k - (n - 1) * 0.5) * 3.75


func scene_key() -> String:
	if L == null:
		L = layout
	return _bake_key() if L and terrain else ""


func _load_baked(ck: String) -> bool:
	var saved := BakeScene.read_pieces(scene_kind(), ck)
	if saved == null:
		return false
	_indoor = (saved.get_meta(&"indoor", []) as Array).duplicate(true)   # _finish moves them into the world
	keep_fixtures = saved.get_meta(&"keep_fixtures", [])   # the keep's outside fires, for the light pass in CastleDressing
	set_process(false)   # until _finish
	for piece: PackedScene in saved.get_meta(&"pieces"):
		_steps.append(BakeScene.add_piece.bind(piece, self))
	_steps.append(_finish)
	if not streamed:
		for step in stream_steps():
			step.call()
	return true


## What is left to do to put the castle up (each a few milliseconds), when `streamed`.
func stream_steps() -> Array[Callable]:
	var out := _steps
	_steps = []
	return out


func _exit_tree() -> void:
	if DayNight.indoor_boxes == _indoor:
		DayNight.indoor_boxes = []


# ---- ground --------------------------------------------------------------------

func _h(x: float, z: float) -> float:
	return terrain.height_at(x, z)


func _ground_range(c: Vector2, dir: Vector2, half_len: float, half_w: float) -> Vector2:
	var lo := INF
	var hi := -INF
	var side := Vector2(-dir.y, dir.x)
	for i in 5:
		for j in 3:
			var p := c + dir * lerpf(-half_len, half_len, i / 4.0) + side * lerpf(-half_w, half_w, j / 2.0)
			var y := _h(p.x, p.y)
			lo = minf(lo, y)
			hi = maxf(hi, y)
	return Vector2(lo, hi)


# ---- walls ---------------------------------------------------------------------

func _on_run(p: Vector2, a: Vector2, dir: Vector2, total: float) -> float:
	var t := (p - a).dot(dir)
	if t < -1.0 or t > total + 1.0 or absf((p - a).cross(dir)) > 1.0:
		return NAN
	return t


## A list from the layout that older layouts may not have.
func _list(name_: String) -> Array:
	var v: Variant = L.get(name_)
	return v if v is Array else []


## Options of a layout stair (its 4th entry, if any).
func _stair_opts(s: Array) -> Dictionary:
	return s[3] if s.size() > 3 and s[3] is Dictionary else {}


## The wall walk a stair's top arrives beside: [wall index, t along it, side] or [] (a stair
## standing on the wall itself, or not near one).
func _stair_wall(top: Vector3, width: float) -> Array:
	for i in L.WALLS.size():
		var w: Array = L.WALLS[i]
		if absf(float(w[2]) - top.y) > 0.6:
			continue
		var a: Vector2 = w[0]
		var b: Vector2 = w[1]
		var dir := (b - a).normalized()
		var p := Vector2(top.x, top.z)
		var t := (p - a).dot(dir)
		var off := (p - a).cross(dir)
		if t < -1.0 or t > a.distance_to(b) + 1.0:
			continue
		if absf(off) > 0.5 and absf(off) < float(w[3]) * 0.5 + width * 0.5 + 0.6:
			return [i, t, -signf(off)]
	return []


func _find_openings() -> void:
	for s: Array in L.STAIRS:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var sw := _stair_wall(b, s[2])
		if sw.is_empty():
			continue
		var w: Array = L.WALLS[sw[0]]
		var dir := ((w[1] as Vector2) - (w[0] as Vector2)).normalized()
		var sdir := Vector2(b.x - a.x, b.z - a.z).normalized()
		# Open over the stair's last 2.6 m (where you step across) and a little past its top.
		var t_top: float = sw[1]
		var t_low := t_top - sdir.dot(dir) * 2.6
		# (It ends just short of the top: the end rail across the stair closes the rest.)
		var sg := signf(t_top - t_low)
		var t_end := t_top - sg * 0.05
		var t_start := t_low - sg * 0.3
		_walk_openings.append([sw[0], minf(t_start, t_end), maxf(t_start, t_end), sw[2]])
	# A bridge that arrives on a wall walk opens the parapet on the side it comes from.
	for b: Array in L.BRIDGES:
		for e in 2:
			var end: Vector3 = b[e]
			var other: Vector3 = b[1 - e]
			for i in L.WALLS.size():
				var w: Array = L.WALLS[i]
				if absf(float(w[2]) - end.y) > 0.6:
					continue
				var wa: Vector2 = w[0]
				var dir := ((w[1] as Vector2) - wa).normalized()
				var t := (Vector2(end.x, end.z) - wa).dot(dir)
				var off := (Vector2(end.x, end.z) - wa).cross(dir)
				if t < -1.0 or t > wa.distance_to(w[1]) + 1.0 or absf(off) > float(w[3]) * 0.5 + 1.5:
					continue
				var half := float(b[2]) * 0.5 + 0.3
				var side := -signf((Vector2(other.x, other.z) - wa).cross(dir))
				_walk_openings.append([i, t - half, t + half, side])
	# Openings the layout lists by hand: [wall index, t from, t to, side].
	for o: Array in _list("WALK_OPENINGS"):
		_walk_openings.append(o)


## Is wall `wi`'s parapet on `side` open at t (a stair arrives there)?
func _opening_at(wi: int, t: float, side: float) -> bool:
	for o: Array in _walk_openings:
		if o[0] == wi and o[3] == side and t >= o[1] and t <= o[2]:
			return true
	return false


func _find_wells() -> void:
	for t: Array in L.TUNNELS:
		# The same pieces _tunnel builds: a piece with no ceiling that is below the ground is open.
		var pts: Array = t[1]
		var width: float = t[2]
		var hw := width * 0.5
		var height: float = t[3]
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var len_ := Vector2(b.x - a.x, b.z - a.z).length()
			if len_ < 0.01:
				continue
			var d2 := Vector2(b.x - a.x, b.z - a.z) / len_
			var side := Vector2(-d2.y, d2.x) * hw
			var s0 := hw if i > 0 else 0.0
			var s1 := len_ - (hw if i < pts.size() - 2 else 0.0)
			if s1 - s0 < 0.05:
				continue
			var pa := a.lerp(b, s0 / len_)
			var pb := a.lerp(b, s1 / len_)
			pa.y = a.y
			pb.y = b.y
			var pieces := maxi(1, ceili((s1 - s0) / 1.5))
			for k in pieces:
				var q0 := pa.lerp(pb, float(k) / pieces)
				var q1 := pa.lerp(pb, float(k + 1) / pieces)
				var m := (q0 + q1) * 0.5
				var lo := minf(q0.y, q1.y)
				var hi := maxf(q0.y, q1.y) + height
				var ground := minf(_h(m.x, m.z), minf(_h(q0.x, q0.z), _h(q1.x, q1.z)))  # the lowest ground over the piece
				if not (hi < ground - 0.3) and lo < ground - 0.1:
					var c0 := Vector2(q0.x, q0.z)
					var c1 := Vector2(q1.x, q1.z)
					_wells.append([Rect2(c0 + side, Vector2.ZERO).expand(c0 - side).expand(c1 + side).expand(c1 - side), lo])
		for i in range(1, pts.size() - 1):
			var p: Vector3 = pts[i]
			var ground := _h(p.x, p.z)
			if not (p.y + height < ground - 0.3) and p.y < ground - 0.1:
				_wells.append([Rect2(p.x - hw, p.z - hw, width, width), p.y])
	for r: Array in L.ROOMS:
		var g := _h(r[1], r[2])
		if r[3] < g - 0.2 and r[3] + r[6] > g - 0.5:
			_wells.append([Rect2(r[1] - r[4] * 0.5, r[2] - r[5] * 0.5, r[4], r[5]), r[3]])


## Is (x, z) within `margin` of an open stairwell or shaft whose floor is below `below_y`?
func _in_well(x: float, z: float, margin: float, below_y := INF) -> bool:
	for w: Array in _wells:
		var r: Rect2 = w[0]
		if float(w[1]) < below_y and r.grow(margin).has_point(Vector2(x, z)):
			return true
	return false


## The doors of a hall or room as points (xz), to keep furniture out of doorways.
func _door_points(c: Vector2, w: float, d: float, doors: Array) -> Array:
	var out: Array = []
	for dr: Array in doors:
		match dr[0]:
			"n": out.append(Vector2(c.x + dr[1], c.y - d * 0.5))
			"s": out.append(Vector2(c.x + dr[1], c.y + d * 0.5))
			"e": out.append(Vector2(c.x + w * 0.5, c.y + dr[1]))
			_: out.append(Vector2(c.x - w * 0.5, c.y + dr[1]))
	return out


func _near_any(p: Vector2, pts: Array, r: float) -> bool:
	for q: Vector2 in pts:
		if p.distance_to(q) < r:
			return true
	return false


func _wall_run(wi: int, a: Vector2, b: Vector2, top: float, thick: float) -> void:
	var dir := (b - a).normalized()
	var total := a.distance_to(b)
	var gaps: Array = []
	for g: Array in L.GATES:
		var t := _on_run(Vector2(g[1], g[2]), a, dir, total)
		if not is_nan(t):
			var half: float = g[4] * 0.5 + (7.0 if g[5] == "great" else (1.4 if g[5] == "gate" else 0.0))
			gaps.append(Vector2(t - half, t + half))
	for tw: Array in L.TOWERS:
		var t := _on_run(Vector2(tw[0], tw[1]), a, dir, total)
		if not is_nan(t):
			gaps.append(Vector2(t - tw[2] + 0.5, t + tw[2] - 0.5))
	for br: Array in L.BREACHES:
		var t := _on_run(Vector2(br[0], br[1]), a, dir, total)
		if not is_nan(t):
			gaps.append(Vector2(t - br[2] * 0.5, t + br[2] * 0.5))
	# Stairs standing on the wall top: no merlons where they climb.
	var on_top: Array = []
	for s: Array in L.STAIRS:
		var sa: Vector3 = s[0]
		var sb: Vector3 = s[1]
		if absf(sa.y - top) < 0.6 and absf((Vector2(sa.x, sa.z) - a).cross(dir)) < 0.5 and absf((Vector2(sb.x, sb.z) - a).cross(dir)) < 0.5:
			var t0 := (Vector2(sa.x, sa.z) - a).dot(dir)
			var t1 := (Vector2(sb.x, sb.z) - a).dot(dir)
			on_top.append(Vector2(minf(t0, t1), maxf(t0, t1)))
	# The run reaches half its thickness past both ends, so corners close.
	var spans := [Vector2(-thick * 0.5, total + thick * 0.5)]
	for gap: Vector2 in gaps:
		var next := []
		for s: Vector2 in spans:
			if gap.y <= s.x or gap.x >= s.y:
				next.append(s)
				continue
			if gap.x > s.x:
				next.append(Vector2(s.x, gap.x))
			if gap.y < s.y:
				next.append(Vector2(gap.y, s.y))
		spans = next
	for s: Vector2 in spans:
		var n := maxi(1, ceili((s.y - s.x) / 10.0))
		var step := (s.y - s.x) / n
		for i in n:
			var c := a + dir * (s.x + step * (i + 0.5))
			_wall_piece(wi, s.x + step * (i + 0.5), c, dir, step, top, thick, on_top)
	# A breach: a heap of broken stone closes the walk at both sides of it.
	for br: Array in L.BREACHES:
		var t := _on_run(Vector2(br[0], br[1]), a, dir, total)
		if is_nan(t):
			continue
		var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
		for sgn: float in [-1.0, 1.0]:
			var c: Vector2 = a + dir * (t + sgn * (float(br[2]) * 0.5 + 0.5))
			_box(STONE, Transform3D(basis.rotated(Vector3.UP, sgn * 0.2), Vector3(c.x, top + 0.6, c.y)), Vector3(thick - 0.2, 1.2, 1.0), true)


func _wall_piece(wi: int, tc: float, c: Vector2, dir: Vector2, length: float, top: float, thick: float, on_top: Array) -> void:
	var gr := _ground_range(c, dir, length * 0.5, thick * 0.5)
	var base := gr.x - 2.5
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
	_box(STONE, Transform3D(basis, Vector3(c.x, (base + top) * 0.5, c.y)), Vector3(thick, top - base, length + 0.04), true)
	_box(DARK_STONE, Transform3D(basis, Vector3(c.x, gr.x + 0.8, c.y)), Vector3(thick + 1.0, 3.6, length + 0.04), false)
	_box(BAND, Transform3D(basis, Vector3(c.x, top - 0.3, c.y)), Vector3(thick + 0.8, 0.6, length + 0.04), false)
	# Merlons and a low parapet on both sides of the walk, left open on the side where a
	# stair arrives, and no merlons where a stair climbs the wall top itself.
	for s: float in [-1.0, 1.0]:
		# _stair_wall's side sign is the opposite of basis.x's.
		var side := -s
		var off := basis.x * s * (thick * 0.5 - 0.3)
		var count := maxi(1, int(length / 2.6))
		for k in count:
			var f := lerpf(-length * 0.5 + 1.3, length * 0.5 - 1.3, (k + 0.5) / count if count > 1 else 0.5)
			var t := tc + f
			if _opening_at(wi, t, side) or _opening_at(wi, t - 0.75, side) or _opening_at(wi, t + 0.75, side) or _in_spans(t, on_top, 0.8):
				continue
			var at := Vector3(c.x, top + 0.75, c.y) + off + basis.z * f
			_box(STONE, Transform3D(basis, at), Vector3(0.6, 1.5, 1.4), true)
			_box(TRIM, Transform3D(basis, at + Vector3.UP * 0.78), Vector3(0.74, 0.1, 1.54), false)
		var t0 := tc - length * 0.5
		var seg_from := t0
		var steps := maxi(1, ceili(length / 0.5))
		for k in steps + 1:
			var t := t0 + length * k / steps
			var open := k < steps and _opening_at(wi, t + length / steps * 0.5, side)
			if open or k == steps:
				if t - seg_from > 0.05:
					var m := (seg_from + t) * 0.5 - tc
					_box(STONE, Transform3D(basis, Vector3(c.x, top + 0.3, c.y) + off + basis.z * m), Vector3(0.6, 0.6, t - seg_from + 0.02), true)
				seg_from = t + length / steps

		# Corbels under the walk's edge, arrow slits lower down, a banner on every third piece.
		var face := basis.x * s * (thick * 0.5)
		var nc := maxi(1, int(length / 1.8))
		for k in nc:
			var along := basis.z * lerpf(-length * 0.5 + 0.9, length * 0.5 - 0.9, (k + 0.5) / nc if nc > 1 else 0.5)
			_corbel(basis.rotated(Vector3.UP, PI * 0.5 * s), Vector3(c.x, top - 0.6, c.y) + face + along)
		var slit_y := top - 6.0
		var hung := int(absf(c.x * 0.37 + c.y * 0.61)) % 3 == 0 and top - gr.y > 12.0   # a banner hangs over that spot
		if slit_y > gr.y + 2.5 and not hung:
			_slit(basis.rotated(Vector3.UP, PI * 0.5 * s), Vector3(c.x, slit_y, c.y) + face, 1.7, int(absf(c.x + c.y)) % 2 == 0)
		if hung:
			_banner(basis.rotated(Vector3.UP, PI * 0.5 * s), Vector3(c.x, top - 1.8, c.y) + face * 1.03, 2.0, 7.0)


func _in_spans(t: float, spans: Array, margin: float) -> bool:
	for s: Vector2 in spans:
		if t > s.x - margin and t < s.y + margin:
			return true
	return false


# ---- towers --------------------------------------------------------------------

func _tower(t: Array, idx := -1) -> void:
	var p := Vector2(t[0], t[1])
	var r: float = t[2]
	var top: float = t[3]
	var turret: float = t[4]
	var gr := _ground_range(p, Vector2(0, 1), r, r)
	var base := gr.x - 3.0
	var spec: Dictionary = _hollow.get(idx, {})
	var ways := _tower_ways(p, r, top)
	if t[5] == "round":
		_cylinder(STONE, Vector3(p.x, base, p.y), r, top - base, 32, true)
		_cylinder(DARK_STONE, Vector3(p.x, gr.x - 0.5, p.y), r + 0.6, 3.2, 32, false)
		_cylinder(BAND, Vector3(p.x, top - 0.6, p.y), r + 0.45, 0.7, 32, false)
		var nc := int(TAU * r / 1.2)
		for k in nc:
			var ca := TAU * k / nc
			_corbel(Basis(Vector3.UP, PI * 0.5 - ca), Vector3(p.x + cos(ca) * (r - 0.03), top - 0.6, p.y + sin(ca) * (r - 0.03)))
		# A low parapet ring, merlons on every other piece, open where a walk or a stair comes in.
		var count := int(TAU * r / 1.1)
		for k in count:
			var a := TAU * (k + 0.5) / count
			var q := Vector2(cos(a), sin(a)) * (r - 0.3)
			if _tower_way_at(ways, q, 0.4):
				continue
			var xf := Transform3D(Basis(Vector3.UP, -a), Vector3(p.x + q.x, top + 0.3, p.y + q.y))
			_box(STONE, xf, Vector3(0.6, 0.6, TAU * (r - 0.3) / count + 0.08), true)
			if k % 4 == 0:
				_box(STONE, xf.translated(Vector3.UP * 0.5), Vector3(0.6, 1.6, 1.2), true)
				_box(TRIM, xf.translated(Vector3.UP * 1.33), Vector3(0.74, 0.1, 1.34), false)
	else:
		var s := r * 2.0
		if spec.is_empty():
			_box(STONE, Transform3D(Basis(), Vector3(p.x, (base + top) * 0.5, p.y)), Vector3(s, top - base, s), true)
		else:
			_hollow_tower(p, r, top, base, spec)
		if spec.is_empty():
			_box(DARK_STONE, Transform3D(Basis(), Vector3(p.x, gr.x + 0.8, p.y)), Vector3(s + 1.0, 3.6, s + 1.0), false)
		else:
			_open_plinth(p, r, gr.x - 1.0, gr.x + 2.6, spec.get("doors", []))
		_box(BAND, Transform3D(Basis(), Vector3(p.x, top - 0.3, p.y)), Vector3(s + 0.8, 0.6, s + 0.8), false)
		_quoins(Basis(), Vector3(p.x, 0, p.y), Vector2(r, r), gr.x + 2.6, top - 0.6)
		var nc := maxi(2, int(s / 1.3))
		for side: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			for k in nc:
				var q := side * r + Vector2(-side.y, side.x) * lerpf(-r + 0.45, r - 0.45, k / float(nc - 1))
				_corbel(Basis(Vector3.UP, atan2(side.x, side.y)), Vector3(p.x + q.x, top - 0.6, p.y + q.y))
		var n := int(s / 0.55)
		for side: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var along := Vector2(-side.y, side.x)
			for k in n:
				var f := lerpf(-s * 0.5 + 0.3, s * 0.5 - 0.3, (k + 0.5) / n)
				var q := side * (s * 0.5 - 0.3) + along * f
				if _tower_way_at(ways, q, 0.4):
					continue
				var basis := Basis(Vector3.UP, atan2(along.x, along.y))
				var xf := Transform3D(basis, Vector3(p.x + q.x, top + 0.3, p.y + q.y))
				_box(STONE, xf, Vector3(0.6, 0.6, (s - 0.6) / n + 0.06), true)
				if k % 4 == 1:
					_box(STONE, xf.translated(Vector3.UP * 0.5), Vector3(0.6, 1.6, 1.1), true)
					_box(TRIM, xf.translated(Vector3.UP * 1.33), Vector3(0.74, 0.1, 1.24), false)
	if turret > top:
		var tr := r * 0.45
		_cylinder(STONE, Vector3(p.x, top, p.y), tr, turret - top, 16, true)
		_cylinder(BAND, Vector3(p.x, turret - 0.5, p.y), tr + 0.4, 0.6, 16, false)
		_cone(SLATE, Vector3(p.x, turret, p.y), tr + 0.7, tr * 2.6, 16)
		_banner(Basis(), Vector3(p.x, turret - 1.0, p.y + tr + 0.08), 1.6, 6.0)
		for k in 3:
			_window(_kface("s", p, Vector3(tr, 0, tr) * 2.0), p.x, top + 2.4 + k * 4.0, 0.5, 1.3)
	for k in 3:
		var y := gr.y + 4.0 + k * 6.0
		if y > top - 2.0:
			break
		for d: Vector2 in [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)]:
			var side: String = {Vector2(0, 1): "s", Vector2(1, 0): "e", Vector2(0, -1): "n", Vector2(-1, 0): "w"}[d]
			if (spec.get("doors", []) as Array).any(func(dr: Array) -> bool: return dr[0] == side and absf(dr[1]) < 2.0 and y + 1.4 > float(dr[3]) and y - 1.4 < float(dr[3]) + DOOR_H + 0.4):
				continue   # a door stands there
			_slit(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(p.x + d.x * r, y, p.y + d.y * r), 1.7, k == 1)


## Where you can walk onto a tower's top: [direction from its center, half width] for every
## wall walk of the same height running into it and every stair arriving on it.
func _tower_ways(p: Vector2, r: float, top: float) -> Array:
	var ways: Array = []
	for w: Array in L.WALLS:
		if absf(float(w[2]) - top) > 0.6:
			continue
		var a: Vector2 = w[0]
		var b: Vector2 = w[1]
		var dir := (b - a).normalized()
		if absf((p - a).cross(dir)) > 1.0:
			continue
		var t := (p - a).dot(dir)
		var total := a.distance_to(b)
		# Open between the walk's own parapets only (they run on into the tower).
		if t > 1.0 and t < total + 1.0:
			ways.append([-dir, float(w[3]) * 0.5 - 0.95])
		if t < total - 1.0 and t > -1.0:
			ways.append([dir, float(w[3]) * 0.5 - 0.95])
	for s: Array in L.STAIRS:
		for end: Vector3 in [s[1], s[0]]:
			var q := Vector2(end.x, end.z) - p
			if absf(end.y - top) < 0.6 and q.length() < r + 1.5 and q.length() > 0.5:
				ways.append([q.normalized(), float(s[2]) * 0.5 + 0.3])
	# A bridge that lands on the tower top, from either end.
	for b: Array in L.BRIDGES:
		for end: Vector3 in [b[0], b[1]]:
			var q := Vector2(end.x, end.z) - p
			if absf(end.y - top) < 0.6 and q.length() < r + 1.5 and q.length() > 0.5:
				# (Narrower than a stair's opening: _tower_way_at adds 0.4 m to each side, so with this the
				# parapet stops 0.1 m from the bridge's rail and nobody steps off the tower beside the plank.)
				ways.append([q.normalized(), float(b[2]) * 0.5 - 0.3])
	return ways


func _tower_way_at(ways: Array, q: Vector2, margin: float) -> bool:
	for w: Array in ways:
		var d: Vector2 = w[0]
		if q.dot(d) > 0.0 and absf(q.cross(d)) < float(w[1]) + margin:
			return true
	return false


## A hollow tower's dark footing, half a metre proud of its walls, left open where a door goes through (a whole box
## there drew stone across the doorway and flickered against a secret wall in it). `y0` and `y1`: its foot and top.
func _open_plinth(p: Vector2, r: float, y0: float, y1: float, doors: Array) -> void:
	for side: String in ["n", "s", "e", "w"]:
		var along_x := side == "n" or side == "s"
		var sgn := 1.0 if (side == "s" or side == "e") else -1.0
		var half := r + (0.5 if along_x else 0.0)
		var edges: Array = [-half, half]
		var gaps: Array = []
		for dr: Array in doors:
			if dr[0] == side and float(dr[3]) < y1 and float(dr[3]) + DOOR_H > y0:
				gaps.append(dr)
				edges.append(float(dr[1]) - float(dr[2]) * 0.5)
				edges.append(float(dr[1]) + float(dr[2]) * 0.5)
		edges.sort()
		for i in edges.size() - 1:
			var a: float = edges[i]
			var b: float = edges[i + 1]
			var top := y1
			for dr: Array in gaps:
				if absf((a + b) * 0.5 - float(dr[1])) < float(dr[2]) * 0.5:
					top = minf(top, float(dr[3]) - 0.012)
			if b - a < 0.01 or top <= y0:
				continue
			var m := (a + b) * 0.5
			var off := (r + 0.24) * sgn
			_box(DARK_STONE, Transform3D(Basis(), Vector3(p.x + (m if along_x else off), (y0 + top) * 0.5, p.y + (off if along_x else m))),
				Vector3(b - a if along_x else 0.52, top - y0, 0.52 if along_x else b - a), false)


# ---- hollow towers and spiral stairs (K3, K4) --------------------------------------------

## A square tower made hollow: a solid plinth up to its floor, four shell walls (with the doors of
## `spec`), a spiral stair inside (_spiral) and the platform at `top` (the wall walk's level) with an
## opening over the stair's top turn. The caller adds the parapet, turret and trim as for a solid tower.
func _hollow_tower(p: Vector2, r: float, top: float, base: float, spec: Dictionary) -> void:
	var wall: float = spec.get("wall", 1.0)
	var floor_y: float = spec.get("floor", 12.0)
	var s := r * 2.0
	_box(STONE, Transform3D(Basis(), Vector3(p.x, (base + floor_y) * 0.5, p.y)), Vector3(s, floor_y - base, s), true)
	var doors: Array = spec.get("doors", [])
	var ring_doors: Array = []
	for side: String in ["n", "s", "e", "w"]:
		var along_x := side == "n" or side == "s"
		var length := s if along_x else s - wall * 2.0 + 0.04
		var sgn := 1.0 if (side == "s" or side == "e") else -1.0
		var line := Vector2(p.x, p.y + (r - wall * 0.5) * sgn) if along_x else Vector2(p.x + (r - wall * 0.5) * sgn, p.y)
		var gaps: Array = []
		for dr: Array in doors:
			if dr[0] == side:
				var sill: float = float(dr[3]) - floor_y
				gaps.append([dr[1] - dr[2] * 0.5, dr[1] + dr[2] * 0.5, sill, sill + DOOR_H])
				# The same door through the stair's own wall: the angle of the side (east 0, south 90, west 180, north 270).
				# (Doors are on the middle of a side: an offset is not turned into an angle.)
				# An offset door (the Armoury Tower's ward door) faces the angle of its own centre.
				var mid_r := r - wall * 0.5
				var off: float = dr[1]
				var ang := 0.0
				match side:
					"e": ang = rad_to_deg(atan2(off, mid_r))
					"s": ang = rad_to_deg(atan2(mid_r, off))
					"w": ang = rad_to_deg(atan2(off, -mid_r))
					_: ang = rad_to_deg(atan2(-mid_r, off))
				ring_doors.append([fposmod(ang, 360.0), dr[2], dr[3], DOOR_H])
		_wall_with_gaps(line, along_x, length, wall, floor_y, top - floor_y, gaps, STONE)
	var sp: Dictionary = (spec.spiral as Dictionary).duplicate()
	sp.doors = ring_doors
	_spiral(p, sp)
	# The platform outside the stair's wall: everything in the room's square beyond the stair's circle.
	var inner := r - wall
	# The platform is level with the stair's top (the tower's top for most towers).
	_grid_fill(Rect2(p.x - inner, p.y - inner, inner * 2.0, inner * 2.0), float(sp.to), float(sp.get("slab", 0.6)), p, float(sp.bore) + float(sp.get("ring", 0.5)), STONE)
	# Solid stone inside the shell (stage 4/5): "fills" [[y from, y to]] over the whole inside, "blocks"
	# [[x0, z0, x1, z1, y from, y to]] in world metres (a stair's stone column, a buttress).
	for fl: Array in spec.get("fills", []):
		_box(STONE, Transform3D(Basis(), Vector3(p.x, (float(fl[0]) + float(fl[1])) * 0.5, p.y)), Vector3(inner * 2.0, float(fl[1]) - float(fl[0]), inner * 2.0), true)
	for bl: Array in spec.get("blocks", []):
		_box(STONE, Transform3D(Basis(), Vector3((float(bl[0]) + float(bl[2])) * 0.5, (float(bl[4]) + float(bl[5])) * 0.5, (float(bl[1]) + float(bl[3])) * 0.5)),
			Vector3(float(bl[2]) - float(bl[0]), float(bl[5]) - float(bl[4]), float(bl[3]) - float(bl[1])), true)
	_indoor.append([AABB(Vector3(p.x - inner, floor_y - 0.5, p.y - inner), Vector3(inner * 2.0, top - floor_y + 0.5, inner * 2.0)), 0.8])


## Seen from above: angle phi runs from +x toward +z (x east, z south), radius r from the centre c.
func _pol(c: Vector2, r: float, phi: float, y: float) -> Vector3:
	return Vector3(c.x + r * cos(phi), y, c.y + r * sin(phi))


## A wedge of a ring (radii r0 to r1, angles a to b with a < b, bottom and top heights at each end):
## its stone and (as a convex shape) its collision.
func _wedge(mat: Material, c: Vector2, r0: float, r1: float, a: float, b: float, yb_a: float, yt_a: float, yb_b: float, yt_b: float, collide: bool) -> void:
	var q: Array = [
		_pol(c, r0, a, yb_a), _pol(c, r1, a, yb_a), _pol(c, r1, a, yt_a), _pol(c, r0, a, yt_a),
		_pol(c, r0, b, yb_b), _pol(c, r1, b, yb_b), _pol(c, r1, b, yt_b), _pol(c, r0, b, yt_b),
	]
	if mat != null:
		var st := _st(mat, q[0])
		_quad(st, q[4], q[5], q[6], q[7])
		_quad(st, q[1], q[0], q[3], q[2])
		_quad(st, q[5], q[1], q[2], q[6])
		_quad(st, q[0], q[4], q[7], q[3])
		_quad(st, q[7], q[6], q[2], q[3])
		_quad(st, q[0], q[1], q[5], q[4])
	if collide:
		var cs := CollisionShape3D.new()
		var sh := ConvexPolygonShape3D.new()
		sh.points = PackedVector3Array(q)
		cs.shape = sh
		_body.add_child(cs)


## A spiral stair round a central post, inside a round wall (K4). Keys of `sp`: from, to (y of the
## floor at its foot and of the platform at its top), post (radius of the central post), bore (the
## radius of the room: the stair runs from the post out to it), ring (thickness of the outer wall),
## turns (how many turns from foot to top; the pitch is (to - from) / turns), phi0 (degrees: the angle
## of the foot, from +x toward +z), turn (+1 the angle grows going up, -1 it shrinks), head (clear
## height to keep under the platform), slab (the platform's thickness), floor (lay a floor disc at
## `from`), wall_top (top of the outer wall, default `to`), collar (height above `to` of the wall where
## it borders the opening in the platform), doors: [[angle deg, width, floor y, height]] gaps in the
## outer wall. The walkable surface is a helical slope (convex wedges), the steps are the picture.
## The platform ring (post to bore) covers every angle except the last turn's stretch where the stair
## is closer than `head` + `slab` under it; a 1.1 m wall stands on the platform at that stretch's far end.
func _spiral(c: Vector2, sp: Dictionary) -> void:
	var y0: float = sp.from
	var y1: float = sp.to
	var rp: float = sp.post
	var ro: float = sp.bore
	var ring: float = sp.get("ring", 0.5)
	var dirn := float(sp.get("turn", 1))
	var phi0 := deg_to_rad(float(sp.get("phi0", 0.0)))
	var turns: float = sp.turns
	var total := turns * TAU
	var rise := y1 - y0
	var pitch := rise / turns
	var slab: float = sp.get("slab", 0.6)
	var head: float = sp.get("head", 2.0)
	var n_steps := maxi(8, ceili(rise / 0.27))
	var dth := total / n_steps
	# The post, and a floor disc under the foot.
	_cylinder(TRIM, Vector3(c.x, y0 - 0.1, c.y), rp, rise + 0.1, 20, true)
	if sp.get("floor", false):
		_cylinder(FLAG, Vector3(c.x, y0 - 0.6, c.y), ro + 0.05, 0.6, 28, true)
	# The steps (a picture).
	for i in n_steps:
		var top_i := y0 + rise * (i + 1) / n_steps
		var a := phi0 + dirn * dth * i
		var b := phi0 + dirn * dth * (i + 1)
		_wedge(TRIM, c, rp - 0.05, ro + 0.05, minf(a, b), maxf(a, b), top_i - 0.6, top_i, top_i - 0.6, top_i, false)
	# The walking surface: a slope along the step noses (it starts one step before the foot, flush with
	# the floor, and is level for the last step), as the straight stairs do.
	var nc := ceili((total + dth) / deg_to_rad(7.5))
	for k in nc:
		var t0 := -dth + (total + dth) * k / nc
		var t1 := -dth + (total + dth) * (k + 1) / nc
		var h0 := y0 + rise * clampf((t0 + dth) / total, 0.0, 1.0)
		var h1 := y0 + rise * clampf((t1 + dth) / total, 0.0, 1.0)
		var a := phi0 + dirn * t0
		var b := phi0 + dirn * t1
		if b > a:
			_wedge(null, c, rp, ro, a, b, h0 - 0.4, h0, h1 - 0.4, h1, true)
		else:
			_wedge(null, c, rp, ro, b, a, h1 - 0.4, h1, h0 - 0.4, h0, true)
	# The platform over the post and the stair, open over the last stretch of the stair.
	var open_arc := (slab + head + rise / n_steps) / pitch * TAU   # (the walking line leads the steps by one rise)
	var plat_to := total + (TAU - open_arc)
	var np := ceili((plat_to - total) / deg_to_rad(7.5))
	for k in np:
		var t0 := total + (plat_to - total) * k / np
		var t1 := total + (plat_to - total) * (k + 1) / np
		var a := phi0 + dirn * t0
		var b := phi0 + dirn * t1
		_wedge(STONE, c, rp, ro, minf(a, b), maxf(a, b), y1 - slab, y1, y1 - slab, y1, true)
	var rm := (rp + ro) * 0.5
	var cut := phi0 + dirn * plat_to - dirn * 0.15 / rm
	_box(STONE, Transform3D(Basis(Vector3.UP, -cut), _pol(c, rm, cut, y1 + 0.55)), Vector3(ro - rp, 1.1, 0.3), true)
	# The outer wall: 48 segments, a gap for each door, taller (the collar) along the opening.
	var seg := 48
	var rc := ro + ring * 0.5
	var arc_len := 2.0 * rc * tan(PI / seg) + 0.08
	var wtop: float = sp.get("wall_top", y1)
	var collar: float = sp.get("collar", 0.0)
	var y_end := phi0 + dirn * total
	var doors: Array = sp.get("doors", [])
	var wbot: float = sp.get("wall_bottom", y0 - 0.5)
	for k in seg:
		var phi := TAU * (k + 0.5) / seg
		var top_k := wtop
		if collar > 0.0 and wtop <= y1 + 0.01 and fposmod(dirn * (y_end - phi), TAU) <= open_arc + 0.12:
			top_k = y1 + collar
		var cuts: Array = []
		for dr: Array in doors:
			if absf(wrapf(phi - deg_to_rad(float(dr[0])), -PI, PI)) <= float(dr[1]) * 0.5 / rc + PI / seg - 0.001:
				cuts.append(Vector2(dr[2], float(dr[2]) + float(dr[3])))
		cuts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		var cur := wbot
		var pieces: Array = []
		for cu: Vector2 in cuts:
			if cu.x > cur:
				pieces.append(Vector2(cur, cu.x))
			cur = maxf(cur, cu.y)
		if cur < top_k:
			pieces.append(Vector2(cur, top_k))
		for pc: Vector2 in pieces:
			_box(STONE, Transform3D(Basis(Vector3.UP, -phi), _pol(c, rc, phi, (pc.x + pc.y) * 0.5)), Vector3(ring, pc.y - pc.x, arc_len), true)


## Fill a rectangle with a platform slab of thickness `thick` (top at y_top) except the disc of radius
## `r_excl` round `c`: small cells, merged along x. (The stair's own platform ring covers the disc.)
func _grid_fill(rect: Rect2, y_top: float, thick: float, c: Vector2, r_excl: float, mat: Material) -> void:
	var cell := 0.25
	var nx := ceili(rect.size.x / cell)
	var nz := ceili(rect.size.y / cell)
	for iz in nz:
		var z := rect.position.y + (iz + 0.5) * cell
		var start := -1
		for ix in nx + 1:
			var inc := false
			if ix < nx:
				inc = Vector2(rect.position.x + (ix + 0.5) * cell, z).distance_to(c) >= r_excl - 0.18
			if inc and start < 0:
				start = ix
			elif not inc and start >= 0:
				var x0 := rect.position.x + start * cell
				var x1 := minf(rect.position.x + ix * cell, rect.end.x)
				_box(mat, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, y_top - thick * 0.5, z)), Vector3(x1 - x0, thick, cell + 0.02), true)
				start = -1


## A stone rail (a balustrade) from `a` to `b` (the floor's height at both), 1.1 m high.
func _rail(a: Vector3, b: Vector3, mat: Material = STONE) -> void:
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var dir := flat.normalized()
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
	_box(mat, Transform3D(basis, (a + b) * 0.5 + Vector3.UP * 0.55), Vector3(0.3, 1.1, flat.length() + 0.3), true)


## A timber partition: {"from", "to" (Vector2), "y" (the floor), "h", "gaps": [[t0, t1]] (metres from "from"), "thick"}.
func _partition(pt: Dictionary) -> void:
	var a: Vector2 = pt["from"]
	var b: Vector2 = pt["to"]
	var len_ := a.distance_to(b)
	var dir := (b - a) / len_
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
	var edges: Array = [0.0, len_]
	for g: Array in pt.get("gaps", []):
		edges.append(clampf(g[0], 0.0, len_))
		edges.append(clampf(g[1], 0.0, len_))
	edges.sort()
	for i in edges.size() - 1:
		var t0: float = edges[i]
		var t1: float = edges[i + 1]
		if t1 - t0 < 0.01:
			continue
		var gap := false
		var lintel := -1.0
		for g: Array in pt.get("gaps", []):
			if (t0 + t1) * 0.5 > g[0] and (t0 + t1) * 0.5 < g[1]:
				gap = true
				# A third entry is the height of the opening: timber stands over it up to the partition's top.
				if g.size() > 2:
					lintel = float(g[2])
		if gap:
			if lintel > 0.0 and lintel < float(pt.h):
				var lm := a + dir * ((t0 + t1) * 0.5)
				_box(WOOD, Transform3D(basis, Vector3(lm.x, float(pt.y) + (lintel + float(pt.h)) * 0.5, lm.y)), Vector3(float(pt.get("thick", 0.2)), float(pt.h) - lintel, t1 - t0), true)
			continue
		var m := a + dir * ((t0 + t1) * 0.5)
		_box(WOOD, Transform3D(basis, Vector3(m.x, float(pt.y) + float(pt.h) * 0.5, m.y)), Vector3(float(pt.get("thick", 0.2)), float(pt.h), t1 - t0), true)


# ---- gates and breaches ------------------------------------------------------------------

func _gate(g: Array) -> void:
	var p := Vector2(g[1], g[2])
	var basis := Basis(Vector3.UP, deg_to_rad(g[3]))
	var w: float = g[4]
	var kind: String = g[5]
	var ground := _h(p.x, p.y)
	var run_top := ground + 10.0
	var run_thick := 4.0
	for wl: Array in L.WALLS:
		var a: Vector2 = wl[0]
		var b: Vector2 = wl[1]
		if not is_nan(_on_run(p, a, (b - a).normalized(), a.distance_to(b))):
			run_top = wl[2]
			run_thick = wl[3]
	var thick := 4.6
	if kind != "great":
		# The walk goes on over the arch: its parapets (and a merlon each side) go on too.
		var span: float = w + (2.8 if kind == "gate" else 0.0) + 0.1
		for s: float in [-1.0, 1.0]:
			var off := basis.z * s * (run_thick * 0.5 - 0.3)
			_box(STONE, Transform3D(basis, Vector3(p.x, run_top + 0.3, p.y) + off), Vector3(span, 0.6, 0.6), true)
			_box(STONE, Transform3D(basis, Vector3(p.x, run_top + 0.75, p.y) + off), Vector3(1.4, 1.5, 0.6), true)
	match kind:
		"great":
			var plat := run_top + 4.0
			for s: float in [-1.0, 1.0]:
				var c := Vector3(p.x, 0, p.y) + basis.x * s * (w * 0.5 + 3.4)
				var cg := _ground_range(Vector2(c.x, c.z), Vector2(0, 1), 3.4, 7.0)
				_box(STONE, Transform3D(basis, Vector3(c.x, (cg.x - 3.0 + plat) * 0.5, c.z)), Vector3(6.8, plat - cg.x + 3.0, 14.0), true)
				_box(BAND, Transform3D(basis, Vector3(c.x, plat - 0.3, c.z)), Vector3(7.3, 0.6, 14.5), false)
				_quoins(basis, c, Vector2(3.4, 7.0), cg.x - 0.5, plat - 0.6)
				for k in 4:
					var along := basis.z * lerpf(-6.0, 6.0, k / 3.0)
					_box(STONE, Transform3D(basis, Vector3(c.x, plat + 0.8, c.z) + along + basis.x * s * 3.1), Vector3(0.6, 1.6, 1.4), true)
					_box(TRIM, Transform3D(basis, Vector3(c.x, plat + 1.63, c.z) + along + basis.x * s * 3.1), Vector3(0.74, 0.1, 1.54), false)
				_banner(basis, Vector3(c.x, plat - 2.0, c.z) + basis.z * 7.05, 2.4, 10.0)
				for k in 3:
					_slit(basis, Vector3(c.x, ground + 6.0 + k * 6.0, c.z) + basis.z * 7.0, 1.8, k == 1)
			# The arch, with a projecting gallery over the gate (murder holes underneath).
			var clear := 7.0
			_box(STONE, Transform3D(basis, Vector3(p.x, (ground + clear + plat) * 0.5, p.y)), Vector3(w + 0.2, plat - ground - clear, 14.0), true)
			_box(BAND, Transform3D(basis, Vector3(p.x, ground + clear + 0.3, p.y) + basis.z * 7.0), Vector3(w + 1.0, 0.7, 0.6), false)
			_box(STONE, Transform3D(basis, Vector3(p.x, run_top - 2.0, p.y) + basis.z * 7.8), Vector3(w + 10.0, 3.0, 1.8), false)
			for k in 7:
				_box(_dark_mat(), Transform3D(basis, Vector3(p.x - (w + 8.0) * 0.5 + k * (w + 8.0) / 6.0, run_top - 3.52, p.y) + basis.z * 7.8), Vector3(0.8, 0.05, 1.2), false)
			# The raised portcullis showing under the arch, and the open doors folded back.
			_portcullis(basis, Vector3(p.x, ground + clear - 1.6, p.y) + basis.z * 4.0, w, 1.6, false)
			for s: float in [-1.0, 1.0]:
				var leaf := CRAFT.made("door_of", CRAFT.door_of, [w * 0.5, clear * 0.84, false, false, int(s)])
				add_child(CRAFT.node(leaf, Transform3D(basis.rotated(Vector3.UP, s * 1.4 + PI), Vector3(p.x, ground + clear * 0.42, p.y) + basis.x * s * (w * 0.5 - 0.3) - basis.z * 5.0), 0.0))
		"gate":
			var clear := 5.4
			for s: float in [-1.0, 1.0]:
				var c := Vector3(p.x, 0, p.y) + basis.x * s * (w * 0.5 + 0.7)
				var cg := _ground_range(Vector2(c.x, c.z), Vector2(0, 1), 1.0, 2.4)
				_box(DARK_STONE, Transform3D(basis, Vector3(c.x, (cg.x - 2.0 + run_top) * 0.5, c.z)), Vector3(1.4, run_top - cg.x + 2.0, thick + 0.6), true)
			_box(STONE, Transform3D(basis, Vector3(p.x, (ground + clear + run_top) * 0.5, p.y)), Vector3(w + 0.2, run_top - ground - clear, thick), true)
			_box(BAND, Transform3D(basis, Vector3(p.x, ground + clear + 0.3, p.y)), Vector3(w + 1.6, 0.6, thick + 0.4), false)
			_banner(basis, Vector3(p.x, ground + clear + 4.0, p.y) + basis.z * (thick * 0.5 + 0.1), 1.8, 3.4)
		"door":
			var clear := 3.4
			_box(STONE, Transform3D(basis, Vector3(p.x, (ground + clear + run_top) * 0.5, p.y)), Vector3(w + 0.2, run_top - ground - clear, thick), true)
			_box(BAND, Transform3D(basis, Vector3(p.x, ground + clear + 0.2, p.y)), Vector3(w + 0.8, 0.4, thick + 0.3), false)


func _breach(b: Array) -> void:
	var p := Vector2(b[0], b[1])
	var y := _h(p.x, p.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.x * 13.0 + p.y * 7.0)
	for k in 16:
		var off := Vector3(rng.randf_range(-3.0, 3.0), 0, rng.randf_range(-b[2] * 0.6, b[2] * 0.6))
		var s := rng.randf_range(0.5, 1.5)
		_box(TRIM, Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.6, rng.randf() * TAU, rng.randf() * 0.6)), Vector3(p.x, y + s * 0.2, p.y) + off), Vector3(s * 1.4, s, s * 1.1), false)


func _portcullis(basis: Basis, foot: Vector3, w: float, h: float, collide: bool) -> void:
	var bars := int(w / 0.5)
	for i in bars:
		var x := lerpf(-w * 0.5 + 0.25, w * 0.5 - 0.25, float(i) / maxf(bars - 1, 1))
		_box(IRON, Transform3D(basis, foot + basis.x * x + Vector3.UP * (h * 0.5)), Vector3(0.09, h, 0.09), false)
	for k in 2:
		_box(IRON, Transform3D(basis, foot + Vector3.UP * (0.3 + k * (h - 0.6))), Vector3(w, 0.1, 0.1), false)
	if collide:
		_collision_box(Transform3D(basis, foot + Vector3.UP * (h * 0.5)), Vector3(w, h, 0.4))


# ---- stairs ----------------------------------------------------------------------

var _stair_stone: Material = TRIM   # the stone of the flight being built (the keep's inner stairs set the keep's own)


## A stair of the layout: rails on its open sides, an end rail past its top unless you walk
## straight on there.
func _layout_stair(s: Array) -> void:
	var a: Vector3 = s[0]
	var b: Vector3 = s[1]
	var width: float = s[2]
	var o := _stair_opts(s)
	if o.get("keep", false):
		# Inside the keep (K5): open under, balustrades on both sides, walk straight on at the top.
		# Keep look overhaul: the keep's own worn stair stone (blocks 0.35 m high) instead of the fortress ashlar.
		_stair_stone = K_STAIR
		_stairs(a, b, width, false, [-1.0, 1.0], false, false, 0.0, true)
		_stair_stone = TRIM
		return
	var dir := Vector2(b.x - a.x, b.z - a.z).normalized()
	var right := Vector2(dir.y, -dir.x)   # the stair basis' x (see _stairs)
	var sides: Array = [-1.0, 1.0]
	var cap := false
	var sw := _stair_wall(b, width)
	if not sw.is_empty():
		# Beside a wall walk: the wall is on one side; you step across onto the walk at the top.
		var w: Array = L.WALLS[sw[0]]
		var wa: Vector2 = w[0]
		var wdir := ((w[1] as Vector2) - wa).normalized()
		var foot := wa + wdir * float(sw[1])
		var to_wall := foot - Vector2(b.x, b.z)
		sides = [-signf(to_wall.dot(right))]
		cap = true
	elif o.has("exit"):
		var ex: Vector3 = o.exit
		var lat := (Vector2(ex.x, ex.z) - Vector2(b.x, b.z)).dot(right)
		if absf(lat) > width * 0.5:
			sides = [-signf(lat)]
			cap = true
	# Where you step off sideways, the top is a flat landing 1.8 m long (no slope beside the walk or roof edge).
	var landing := 1.8 if cap else 0.0
	_stairs(a, b, width, not o.get("wood", false), sides, cap, o.get("wood", false), landing, false, o.get("flight_rails", []))


## A straight flight from `a` (bottom) to `b` (top): steps you see, a smooth slope you walk
## on along the step noses, a flat landing at the top, and a stone side under it. `support`
## fills the space under it down to the ground (stone), else timber posts hold it up (`wood`)
## or it is a tunnel's floor. `rails`: the sides (-1 left, +1 right of the climb) that get a
## balustrade; `cap`: a rail across past the top.
func _stairs(a: Vector3, b: Vector3, width: float, support: bool, rails: Array = [], cap := false, wood := false, landing := 0.0, top_open := false, flight_rails: Array = []) -> void:
	if landing > 0.0:
		# A flat top landing, then the flight below it ends where the landing starts.
		var d3 := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var b2 := b - d3 * landing
		var lb := Basis(Vector3.UP, atan2(d3.x, d3.z))
		var mid := (b2 + b) * 0.5
		var low := (_h(mid.x, mid.z) - 0.5) if support else b.y - (0.12 if wood else 0.6)
		_box(PLANK if wood else _stair_stone, Transform3D(lb, Vector3(mid.x, (b.y + low) * 0.5, mid.z)), Vector3(width, b.y - low, landing + 0.02), false)
		_collision_box(Transform3D(lb, mid - Vector3.UP * 0.15), Vector3(width, 0.3, landing + 0.02))
		if wood:
			for sx: float in [-1.0, 1.0]:
				var pc := mid + lb.x * sx * (width * 0.5 - 0.1)
				var g := _ground_under(pc)
				if b.y - g > 0.3:
					_box(WOOD, Transform3D(Basis(), Vector3(pc.x, (b.y + g) * 0.5 - 0.1, pc.z)), Vector3(0.2, b.y - g, 0.2), false)
		var rail_mat2: Material = WOOD if wood else _stair_stone
		for side: float in rails:
			_box(rail_mat2, Transform3D(lb, mid + lb.x * side * (width * 0.5 + 0.15) + Vector3.UP * 0.55), Vector3(0.324 if not wood else 0.12, 1.112, landing + 0.3), true)
			if wood:
				_collision_box(Transform3D(lb, mid + lb.x * side * (width * 0.5 + 0.15) + Vector3.UP * 0.55), Vector3(0.3, 1.1, landing + 0.3))
		if cap:
			_box(rail_mat2, Transform3D(lb, b + d3 * 0.15 + Vector3.UP * 0.55), Vector3(width + 0.6, 1.1, 0.3), true)
		_stairs(a, b2, width, support, rails + flight_rails, false, wood, 0.0)
		return
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var run := flat.length()
	var rise := b.y - a.y
	var dir := flat / run
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
	var steps := maxi(2, int(absf(rise) / 0.28))
	var tread := run / steps
	var mat: Material = PLANK if wood else _stair_stone
	for i in steps:
		var c := Vector2(a.x, a.z) + dir * (tread * (i + 0.5))
		var y := a.y + rise * (i + 1) / steps
		var bottom := (_h(c.x, c.y) - 0.5) if support else y - (0.12 if wood else 0.6)
		bottom = minf(bottom, y - 0.1)
		_box(mat, Transform3D(basis, Vector3(c.x, (y + bottom) * 0.5, c.y)), Vector3(width, y - bottom, tread + 0.02), false)
	if wood:
		# Stringers and posts down to the ground.
		for sx: float in [-1.0, 1.0]:
			var k := 0.0
			while k <= run:
				var c := Vector2(a.x, a.z) + dir * k + Vector2(basis.x.x, basis.x.z) * sx * (width * 0.5 - 0.1)
				var y := a.y + rise * k / run
				var g := _ground_under(Vector3(c.x, y, c.y))
				if y - g > 0.3:
					_box(WOOD, Transform3D(Basis(), Vector3(c.x, (y + g) * 0.5 - 0.1, c.y)), Vector3(0.2, y - g, 0.2), false)
				k += 2.5
	# The walking surface: a slope along the step noses (one tread back from the steps'
	# fronts, so it starts on the floor in front of the first step and meets the top floor
	# exactly where the last step is), then the flat top landing. Nothing sticks up at either end.
	var a0 := a - Vector3(dir.x, 0, dir.y) * tread
	var b0 := b - Vector3(dir.x, 0, dir.y) * tread
	var slope := basis * Basis(Vector3.RIGHT, -atan2(rise, run))
	var hyp := sqrt(run * run + rise * rise)
	var ext := 0.4  # buried below the bottom floor
	var along := slope.z
	var center := (a0 + b0) * 0.5 - along * (ext * 0.5) - slope.y * 0.15
	FootLock.mark_treads(_collision_box(Transform3D(slope, center), Vector3(width, 0.3, hyp + ext)), a, b, steps)
	if wood:   # a side board under the steps' ends, both sides: it closes the open gaps the solid slope showed through
		for sx: float in [-1.0, 1.0]:
			_box(WOOD, Transform3D(slope, center + basis.x * sx * (width * 0.5 + 0.005)), Vector3(0.05, 0.32, hyp + ext), false)
	_collision_box(Transform3D(basis, (b0 + b) * 0.5 + Vector3(dir.x, 0, dir.y) * 0.05 - Vector3.UP * 0.15), Vector3(width, 0.3, tread + 0.12))
	# Balustrades on the open sides, a rail across past the top.
	var rail_mat: Material = WOOD if wood else _stair_stone
	for side: float in rails:
		var off := basis.x * side * (width * 0.5 + 0.15)
		var c := (a0 + b) * 0.5 + off + Vector3.UP * 0.55
		var len_ := sqrt((run + tread) * (run + tread) + rise * rise)
		var rb := basis * Basis(Vector3.RIGHT, -atan2(rise, run + tread))
		# top_open: the rails stop short of the top (their tilted ends would stick out past the top step), so you can turn off the stair there.
		var trim := 0.9 if top_open else 0.0
		var rc := c - rb.z * (trim * 0.5)
		_box(rail_mat, Transform3D(rb, rc), Vector3(0.3 if not wood else 0.12, 1.1, len_ + 0.2 - trim), true)
		if wood:
			# (The collider is the drawn 0.12 m rail: a 0.3 m one stood 9 cm proud of the timber each side.)
			_collision_box(Transform3D(rb, rc), Vector3(0.12, 1.1, len_ + 0.2 - trim))
	if cap:
		_box(rail_mat, Transform3D(basis, b + Vector3(dir.x, 0, dir.y) * 0.15 + Vector3.UP * 0.55), Vector3(width + 0.6, 1.1, 0.3), true)


## The highest floor under a point (the ground, a roof...), for posts.
func _ground_under(p: Vector3) -> float:
	var g := _h(p.x, p.z)
	for h: Array in L.HALLS:
		if (h[8] as Array).has("flatroof"):
			var top := _h(h[1], h[2]) + float(h[6]) + 0.4
			if top < p.y + 0.05 and Rect2(h[1] - h[4] * 0.5 - 0.4, h[2] - h[5] * 0.5 - 0.4, h[4] + 0.8, h[5] + 0.8).has_point(Vector2(p.x, p.z)):
				g = maxf(g, top)
	return g


## A plank bridge from `a` to `b` (both ends on a roof or a walk), rails both sides.
func _bridge(a: Vector3, b: Vector3, width: float) -> void:
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var run := flat.length()
	var dir := flat / run
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y)) * Basis(Vector3.RIGHT, -atan2(b.y - a.y, run))
	var mid := (a + b) * 0.5
	var len_ := sqrt(run * run + (b.y - a.y) * (b.y - a.y))
	if absf(b.y - a.y) > 0.05:
		# A sloping bridge: the plank runs exactly from end to end, and a level pad 0.7 m long at each end's own
		# height goes on into the roof or walk (a plank that went on up past the high end would stand above the
		# roof there, and the low end's would be buried).
		_box(PLANK, Transform3D(basis, mid - basis.y * 0.1), Vector3(width, 0.2, len_ + 0.1), true)
		var fd := Basis(Vector3.UP, atan2(dir.x, dir.y))
		var d3 := Vector3(dir.x, 0, dir.y)
		_box(PLANK, Transform3D(fd, a - d3 * 0.35 - Vector3.UP * 0.1), Vector3(width, 0.2, 0.7), true)
		_box(PLANK, Transform3D(fd, b + d3 * 0.35 - Vector3.UP * 0.1), Vector3(width, 0.2, 0.7), true)
	else:
		_box(PLANK, Transform3D(basis, mid - basis.y * 0.1), Vector3(width, 0.2, len_ + 1.2), true)
	for s: float in [-1.0, 1.0]:
		var off := basis.x * s * (width * 0.5 - 0.06)
		_box(WOOD, Transform3D(basis, mid + off + Vector3.UP * 1.0), Vector3(0.1, 0.1, len_ + 1.2), false)
		_box(WOOD, Transform3D(basis, mid + off + Vector3.UP * 0.55), Vector3(0.12, 1.1, len_), true)
		for k in 3:
			_box(WOOD, Transform3D(basis, a.lerp(b, k / 2.0) + off + Vector3.UP * 0.5), Vector3(0.1, 1.0, 0.1), false)
	for k in 4:
		_box(WOOD, Transform3D(basis, a.lerp(b, k / 3.0) - Vector3.UP * 0.25), Vector3(width + 0.2, 0.12, 0.2), false)


# ---- halls (interiors) -------------------------------------------------------------------

func _hall(h: Array) -> void:
	var name_: String = h[0]
	var c := Vector2(h[1], h[2])
	var w: float = h[4]
	var d: float = h[5]
	var hh: float = h[6]
	var doors: Array = h[7]
	var extras: Array = h[8]
	## K6 options (the 10th entry): upper_doors, galleries, stairs, partitions, hatch, upper_y.
	var opts: Dictionary = h[9] if h.size() > 9 else {}
	var floor_y := _h(c.x, c.y)
	var basis := Basis()
	var open := extras.has("open")
	var great := name_ == "GreatHall"
	var noble := name_ == "NobleWing"
	var chapel := name_ == "Chapel"
	var war := name_ == "Commandery"   # all four are finished in CastleDressing
	var door_pts := _door_points(c, w, d, doors)
	if open:
		# A shed: posts every few meters and a roof.
		for sx: float in [-1.0, 1.0]:
			var count := maxi(2, int(d / 5.0) + 1)
			for k in count:
				var z := lerpf(-d * 0.5, d * 0.5, float(k) / (count - 1))
				_box(WOOD, Transform3D(basis, Vector3(c.x + sx * w * 0.5, floor_y + hh * 0.5, c.y + z)), Vector3(0.35, hh, 0.35), true)
		_roof(WOOD, basis, Vector3(c.x, floor_y + hh, c.y), w + 1.4, d + 1.0, w * 0.35, false)
	else:
		var t := 1.0
		for side: String in ["n", "s", "e", "w"]:
			var along_x := side == "n" or side == "s"
			# The north and south walls run on over the corners, so no slit is left there.
			var length := (w + t) if along_x else d
			var line := Vector2(c.x, c.y + (d * 0.5 if side == "s" else -d * 0.5)) if along_x else Vector2(c.x + (w * 0.5 if side == "e" else -w * 0.5), c.y)
			var gaps: Array = []
			for dr: Array in doors:
				if dr[0] == side:
					gaps.append(Vector2(dr[1] - dr[2] * 0.5, dr[1] + dr[2] * 0.5))
			# Upper doors (K6): a gap above a sill at the given floor y.
			for ud: Array in opts.get("upper_doors", []):
				if ud[0] == side:
					var sill: float = float(ud[3]) - floor_y
					gaps.append([ud[1] - ud[2] * 0.5, ud[1] + ud[2] * 0.5, sill, sill + DOOR_H])
			_wall_with_gaps(line, along_x, length, t, floor_y, hh, gaps, STONE, LIMEWASH if great or noble or chapel or war else PLASTER,
					{"n": Vector3.BACK, "s": Vector3.FORWARD, "e": Vector3.LEFT, "w": Vector3.RIGHT}[side], DADO if great else (DADO_NOBLE if noble else (CHAPEL_FIELD if chapel else (DADO_COMMANDERY if war else null))))
		_quoins(basis, Vector3(c.x, 0, c.y), Vector2(w + t, d + t) * 0.5, floor_y, floor_y + hh)
		# A ceiling you see from inside, a pitched roof outside (or a flat roof you can walk on).
		# A hatch (K6) is a hole in it: [Rect2] in the option "hatch".
		var ceil_rects := [Rect2(c.x - (w + 0.8) * 0.5, c.y - (d + 0.8) * 0.5, w + 0.8, d + 0.8)]
		for hatch: Rect2 in opts.get("hatch", []):
			ceil_rects = _rects_minus(ceil_rects, hatch)
		for cr: Rect2 in ceil_rects:
			_box(BAND_DARK, Transform3D(basis, Vector3(cr.get_center().x, floor_y + hh + 0.2, cr.get_center().y)), Vector3(cr.size.x, 0.4, cr.size.y), true)
		if extras.has("flatroof"):
			var roof_y := floor_y + hh + 0.4
			_flat_roof(c, w + 0.8, d + 0.8, roof_y, opts.get("roof_ways", []))
			# A roof hatch gets a timber coaming 0.6 m high: nobody walks into it by accident
			# (you jump in on purpose), and it shows where it is.
			for hatch: Rect2 in opts.get("hatch", []):
				for sd: Array in [[Vector3(hatch.position.x + hatch.size.x * 0.5, 0, hatch.position.y - 0.1), Vector3(hatch.size.x + 0.4, 0.6, 0.2)],
						[Vector3(hatch.position.x + hatch.size.x * 0.5, 0, hatch.end.y + 0.1), Vector3(hatch.size.x + 0.4, 0.6, 0.2)],
						[Vector3(hatch.position.x - 0.1, 0, hatch.position.y + hatch.size.y * 0.5), Vector3(0.2, 0.6, hatch.size.y)],
						[Vector3(hatch.end.x + 0.1, 0, hatch.position.y + hatch.size.y * 0.5), Vector3(0.2, 0.6, hatch.size.y)]]:
					var hc: Vector3 = sd[0]
					_box(WOOD, Transform3D(basis, Vector3(hc.x, roof_y + 0.3, hc.z)), sd[1], true)
		else:
			_roof(SLATE, basis, Vector3(c.x, floor_y + hh + 0.4, c.y), w + 1.6, d + 1.4, minf(w, d) * 0.45, w > d)
		# The floor: flagstones laid flush with the ground (the land keeps it flat here), cut
		# open over a stairwell going down from inside the hall.
		var slab := [Rect2(c.x - w * 0.5 + 0.1, c.y - d * 0.5 + 0.1, w - 0.2, d - 0.2)]
		for wl: Array in _wells:
			if float(wl[1]) < floor_y - 0.5:
				var r: Rect2 = wl[0]
				slab = _rects_minus(slab, r)
		for r: Rect2 in slab:
			if r.size.x > 0.05 and r.size.y > 0.05:
				_box(FLAG, Transform3D(basis, Vector3(r.get_center().x, floor_y - 0.05, r.get_center().y)), Vector3(r.size.x + 0.024, 0.16, r.size.y + 0.024), true)
		_indoor.append([AABB(Vector3(c.x - w * 0.5 + 0.6, floor_y - 1.0, c.y - d * 0.5 + 0.6), Vector3(w - 1.2, hh + 0.8, d - 1.2)), 0.75])
		for s: float in [-1.0, 1.0]:
			for k in maxi(2, int(d / 6.0)):
				var z := lerpf(-d * 0.38, d * 0.38, float(k) / maxf(int(d / 6.0) - 1, 1))
				# Beside a door, not across its lintel.
				var sill := hh * 0.62 - 1.1
				for dr: Array in doors + opts.get("upper_doors", []):
					var low := 0.0 if dr.size() < 4 else float(dr[3]) - floor_y
					var room := float(dr[2]) * 0.5 + 1.0
					if dr[0] == ("e" if s > 0.0 else "w") and absf(z - float(dr[1])) < room and sill < low + DOOR_H + 0.8 and sill + 2.6 > low:
						z = float(dr[1]) + (room if z >= float(dr[1]) else -room)
				_window(_kface("e" if s > 0.0 else "w", c, Vector3(w + 1.0, 0, d + 1.0)), c.y + z, floor_y + sill, 0.8, 2.3)
				if great or noble or chapel or war:   # and the same window from inside
					_window(_kface("w" if s > 0.0 else "e", c, Vector3(1.0 - w, 0, 1.0 - d)), c.y + z, floor_y + sill, 0.8, 2.3, GLASS_IN)
		if chapel:
			for wx: float in CHAPEL_GABLE:
				for side: String in ["n", "s"]:
					_window(_kface(side, c, Vector3(w + 1.0, 0, d + 1.0)), c.x + wx, floor_y + 5.3, 1.1, 3.5)
					_window(_kface("s" if side == "n" else "n", c, Vector3(1.0 - w, 0, 1.0 - d)), c.x + wx, floor_y + 5.3, 1.1, 3.5, GLASS_IN)
	for e: String in extras:
		match e:
			"pillars":
				_unseen = great   # that hall's are carved in CastleDressing; here only what stops a body
				for sx: float in [-1.0, 1.0]:
					for k in int(d / 7.0):
						var z := lerpf(-d * 0.4, d * 0.4, float(k) / maxf(int(d / 7.0) - 1, 1))
						_cylinder(TRIM, Vector3(c.x + sx * w * 0.27, floor_y, c.y + z), 0.7, hh, 10, true)
				_unseen = false
			"upper":
				# A floor over the back (north) half, reached by a stair along the west wall;
				# a rail along its open edge, up to the stair.
				var up := float(opts.get("upper_y", floor_y + 6.0))
				_box(PLANK, Transform3D(basis, Vector3(c.x, up - 0.2, c.y - d * 0.25)), Vector3(w - 1.0, 0.4, d * 0.5 - 1.0), true)
				_unseen = noble   # its stair, rail and posts are carved ones (CastleDressing)
				_box(WOOD, Transform3D(basis, Vector3(c.x + 1.4, up + 0.55, c.y - 0.6)), Vector3(w - 3.8, 1.1, 0.12), true)
				_stairs(Vector3(c.x - w * 0.5 + 2.0, floor_y, c.y + 10.0), Vector3(c.x - w * 0.5 + 2.0, up, c.y - 0.4), 2.4, false, [-1.0], false, true)
				for k in 4:
					_cylinder(WOOD, Vector3(c.x + lerpf(-w * 0.35, w * 0.35, k / 3.0), floor_y, c.y - 0.8), 0.25, up - floor_y, 8, true)
				_unseen = false
	# Galleries (K6): plank floors along the walls with stone rails on their open edges.
	for g: Dictionary in opts.get("galleries", []):
		var gr: Rect2 = g.rect
		var gy: float = g.y
		_box(PLANK, Transform3D(basis, Vector3(gr.get_center().x, gy - 0.25, gr.get_center().y)), Vector3(gr.size.x, 0.5, gr.size.y), true)
		if not great:   # that hall's stand on oak joists (CastleDressing)
			_box(DARK_STONE, Transform3D(basis, Vector3(gr.get_center().x, gy - 0.75, gr.get_center().y)), Vector3(gr.size.x - 0.2, 0.5, gr.size.y - 0.2), false)
		for rl: Array in g.get("rails", []):
			_rail(Vector3(rl[0], gy, rl[1]), Vector3(rl[2], gy, rl[3]))
	# The hall's own stairs (K6): [bottom, top, width, {"landing", "rails"}].
	for hs: Array in opts.get("stairs", []):
		var so: Dictionary = hs[3]
		_stairs(hs[0], hs[1], hs[2], false, so.get("rails", []), false, false, float(so.get("landing", 0.0)))
	# Partitions (K6): a timber wall on a line with gaps: {"from", "to" (Vector2), "y" (floor), "h", "gaps": [[t0, t1]], "thick"}.
	for pt: Dictionary in opts.get("partitions", []):
		_partition(pt)


## Rectangles minus a rectangle (each one split into up to four around it).
func _rects_minus(rects: Array, hole: Rect2) -> Array:
	var out: Array = []
	for r: Rect2 in rects:
		if not r.intersects(hole):
			out.append(r)
			continue
		var i := r.intersection(hole)
		if i.position.y > r.position.y + 0.001:
			out.append(Rect2(r.position.x, r.position.y, r.size.x, i.position.y - r.position.y))
		if i.end.y < r.end.y - 0.001:
			out.append(Rect2(r.position.x, i.end.y, r.size.x, r.end.y - i.end.y))
		if i.position.x > r.position.x + 0.001:
			out.append(Rect2(r.position.x, i.position.y, i.position.x - r.position.x, i.size.y))
		if i.end.x < r.end.x - 0.001:
			out.append(Rect2(i.end.x, i.position.y, r.end.x - i.end.x, i.size.y))
	return out


## A flat roof you can walk on (the ceiling slab is its floor): a parapet round it, open
## where a stair or a bridge arrives, and left off along a higher wall it leans on.
func _flat_roof(c: Vector2, w: float, d: float, top: float, extra_ways: Array = []) -> void:
	# Openings: [from, to, half width] segments; a parapet piece within that of one is left out.
	# `extra_ways` (the hall option "roof_ways": [[x0, z0, x1, z1, half width]]) are doors onto the roof
	# from a tower or a stair that the roof cannot find by itself.
	var ways: Array = []
	for ew: Array in extra_ways:
		ways.append([Vector2(ew[0], ew[1]), Vector2(ew[2], ew[3]), float(ew[4])])
	for s: Array in L.STAIRS:
		var o := _stair_opts(s)
		var sb: Vector3 = s[1]
		if absf(sb.y - top) < 0.6 and o.has("exit"):
			# A stair arriving beside the roof: open along its top landing.
			var d3 := (sb - Vector3(s[0])) * Vector3(1, 0, 1)
			d3 = d3.normalized()
			var lo := sb - d3 * 1.8
			ways.append([Vector2(lo.x, lo.z), Vector2(sb.x, sb.z), float(s[2]) * 0.5 + 0.7])
	for b: Array in L.BRIDGES:
		var ba: Vector3 = b[0]
		var bb: Vector3 = b[1]
		# Open at whichever end rests on this roof (the far end may be higher or lower).
		if absf(ba.y - top) < 0.6:
			ways.append([Vector2(ba.x, ba.z), Vector2(bb.x, bb.z), float(b[2]) * 0.5 - 0.1])
		elif absf(bb.y - top) < 0.6:
			ways.append([Vector2(bb.x, bb.z), Vector2(ba.x, ba.z), float(b[2]) * 0.5 - 0.1])
	var corners := [Vector2(c.x - w * 0.5, c.y - d * 0.5), Vector2(c.x + w * 0.5, c.y - d * 0.5), Vector2(c.x + w * 0.5, c.y + d * 0.5), Vector2(c.x - w * 0.5, c.y + d * 0.5)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var dir := (b - a).normalized()
		var inward := Vector2(-dir.y, dir.x)
		if (c - a).dot(inward) < 0.0:
			inward = -inward
		var leans := false
		for wl: Array in L.WALLS:
			var wa: Vector2 = wl[0]
			var wb: Vector2 = wl[1]
			var wd := (wb - wa).normalized()
			if float(wl[2]) > top + 1.0 and absf(wd.dot(dir)) > 0.95 and absf((a.lerp(b, 0.5) - wa).cross(wd)) < float(wl[3]) * 0.5 + 1.5:
				leans = true
		if leans:
			continue
		var len_ := a.distance_to(b)
		var n := maxi(1, ceili(len_ / 0.5))
		var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
		for k in n:
			var m := a + dir * (len_ * (k + 0.5) / n) + inward * 0.15
			var open := false
			for wy: Array in ways:
				var s0: Vector2 = wy[0]
				var s1: Vector2 = wy[1]
				var tt := (m - s0).dot(s1 - s0) / maxf((s1 - s0).length_squared(), 0.001)
				if tt > -0.05 and tt < 1.05 and (s0 + (s1 - s0) * tt).distance_to(m) < float(wy[2]):
					open = true
			if open:
				continue
			_box(STONE, Transform3D(basis, Vector3(m.x, top + 0.5, m.y)), Vector3(0.3, 1.0, len_ / n + 0.02), true)


## A straight wall (thickness t) from floor_y up hh, along x or z, centered on `line`, with
## door gaps [from, to] along it (relative to its center). Lintels over the doors.
## A gap is a Vector2 (from, to: a door from the floor, DOOR_H high) or [from, to, sill, top] with the
## heights above `floor_y` (an upper door has a sill; the keep's turret bore has a very high top).
func _wall_with_gaps(line: Vector2, along_x: bool, length: float, t: float, floor_y: float, hh: float, gaps: Array, mat: Material, lining: Material = null, inward := Vector3.ZERO, dado: Material = null) -> void:
	var g4: Array = []
	for g: Variant in gaps:
		if g is Vector2:
			g4.append([g.x, g.y, 0.0, DOOR_H])
		else:
			g4.append(g)
	var xs: Array = [-length * 0.5, length * 0.5]
	for g: Array in g4:
		xs.append(clampf(g[0], -length * 0.5, length * 0.5))
		xs.append(clampf(g[1], -length * 0.5, length * 0.5))
	xs.sort()
	var basis := Basis() if along_x else Basis(Vector3.UP, PI * 0.5)
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		if x1 - x0 < 0.001:
			continue
		var mid := (x0 + x1) * 0.5
		# The heights blocked by gaps over this stretch; the wall stands in what is left.
		var cuts: Array = []
		for g: Array in g4:
			if mid > g[0] and mid < g[1]:
				cuts.append(Vector2(g[2], g[3]))
		cuts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		var cur := -1.0
		var pieces: Array = []
		for cu: Vector2 in cuts:
			if cu.x > cur:
				pieces.append(Vector2(cur, cu.x))
			cur = maxf(cur, cu.y)
		if cur < hh:
			pieces.append(Vector2(cur, hh))
		for pc: Vector2 in pieces:
			var at := Vector3(line.x + (mid if along_x else 0.0), floor_y + (pc.x + pc.y) * 0.5, line.y + (0.0 if along_x else mid))
			var lip := 0.012 if pc.y < hh else 0.0   # under a doorway: just over the ground and floors that meet it, so they never flicker
			if lining == null:
				_box(mat, Transform3D(basis, at + Vector3.UP * lip), Vector3(x1 - x0 + 0.02, pc.y - pc.x, t), false)
				_collision_box(Transform3D(basis, at), Vector3(x1 - x0 + 0.02, pc.y - pc.x, t))
				continue
			# Bare stone outside, a coat of plaster on the inside.
			var coat := 0.06
			_box(mat, Transform3D(basis, at - inward * coat * 0.5 + Vector3.UP * lip), Vector3(x1 - x0 + 0.02, pc.y - pc.x, t - coat + 0.01), false)
			_box(lining, Transform3D(basis, at + inward * (t - coat) * 0.5 + Vector3.UP * lip), Vector3(x1 - x0 + 0.02, pc.y - pc.x, coat), false)
			if dado and pc.x < 2.0:   # its painted foot, 2 m high
				_box(dado, Transform3D(basis, Vector3(at.x, floor_y + 0.5 * (maxf(pc.x, -0.1) + minf(pc.y, 2.0)), at.z) + inward * (t * 0.5 + 0.005)), Vector3(x1 - x0 + 0.02, minf(pc.y, 2.0) - maxf(pc.x, -0.1), 0.02), false)
			_collision_box(Transform3D(basis, at), Vector3(x1 - x0 + 0.02, pc.y - pc.x, t))
	for g: Array in g4:
		if g[3] >= hh - 0.1:
			continue
		var mid: float = (g[0] + g[1]) * 0.5
		var at := Vector3(line.x + (mid if along_x else 0.0), floor_y + g[3] + 0.188, line.y + (0.0 if along_x else mid))
		_box(BAND_DARK, Transform3D(basis, at), Vector3(g[1] - g[0] + 0.6, 0.4, t + 0.2), false)


# ---- the keep -----------------------------------------------------------------------

func _keep() -> void:
	var p: Vector2 = L.KEEP
	var s: Vector3 = L.KEEP_SIZE
	var wt: float = L.KEEP_WALL
	var gr := _ground_range(p, Vector2(0, 1), s.x * 0.5, s.z * 0.5)
	var base := gr.x - 3.0
	var top := gr.y + s.y
	var basis := Basis()
	var floors: Array = L.KEEP_FLOORS
	var f0: float = floors[0][0]
	var x0 := p.x - s.x * 0.5
	var x1 := p.x + s.x * 0.5
	var z0 := p.y - s.z * 0.5
	var z1 := p.y + s.z * 0.5
	var interior := Rect2(x0 + wt, z0 + wt, s.x - wt * 2.0, s.z - wt * 2.0)
	var tspec: Dictionary = L.KEEP_TURRET
	var tc := Vector2(x0, z1)   # the south-west turret is centred on the keep's corner
	var t_bore: float = tspec.bore
	var t_out: float = t_bore + float(tspec.ring)
	var t_floor: float = tspec.from
	# The plinth, then the four walls (the south-west turret's bore cuts the south and west walls above
	# its floor) with the doors of every floor.
	_box(K_ASHLAR, Transform3D(basis, Vector3(p.x, (base + f0 - 0.2) * 0.5, p.y)), Vector3(s.x, f0 - 0.2 - base, s.z), true)
	for side: String in ["n", "s", "e", "w"]:
		var along_x := side == "n" or side == "s"
		var line := Vector2(p.x, z0 + wt * 0.5) if side == "n" else (Vector2(p.x, z1 - wt * 0.5) if side == "s" else (Vector2(x1 - wt * 0.5, p.y) if side == "e" else Vector2(x0 + wt * 0.5, p.y)))
		var gaps: Array = []
		for fl: Array in floors:
			for dr: Array in fl[1]:
				if dr[0] == side:
					var sill: float = float(fl[0]) - f0
					gaps.append([dr[1] - dr[2] * 0.5, dr[1] + dr[2] * 0.5, sill, sill + DOOR_H])
		if side == "s":
			gaps.append([x0 - 0.1 - p.x, tc.x + t_bore - p.x, t_floor - f0, 1000.0])
		elif side == "w":
			gaps.append([tc.y - t_bore - p.y, z1 + 0.1 - p.y, t_floor - f0, 1000.0])
		_wall_with_gaps(line, along_x, s.x if along_x else s.z, wt, f0, top - f0, gaps, K_ASHLAR_N if side == "n" else (K_ASHLAR_S if side == "s" else K_ASHLAR))
	# Floors: a flagstone floor on the ground, then 1 m slabs, each cut over the top of the stair that
	# comes up through it (a wall 1.1 m high stands round the cut, open where you step off).
	var holes := _keep_holes()
	for i in floors.size():
		var fy: float = floors[i][0]
		var thick := 0.2 if i == 0 else 1.0
		var rects: Array = [interior]
		for hd: Dictionary in holes:
			if absf(float(hd.y) - fy) < 0.1:
				rects = _rects_minus(rects, hd.rect)
		for r: Rect2 in rects:
			if r.size.x > 0.05 and r.size.y > 0.05:
				_box(FLAG, Transform3D(basis, Vector3(r.get_center().x, fy - thick * 0.5, r.get_center().y)), Vector3(r.size.x, thick, r.size.y), true)
		var ceil_y: float = (float(floors[i + 1][0]) - 1.0) if i + 1 < floors.size() else top - 3.0
		_indoor.append([AABB(Vector3(interior.position.x, fy - 0.5, interior.position.y), Vector3(interior.size.x, ceil_y - fy + 0.5, interior.size.y)), 0.9])
	for hd: Dictionary in holes:
		var d3 := Vector3(hd.dir.x, 0, hd.dir.y)
		var hb := Basis(Vector3.UP, atan2(hd.dir.x, hd.dir.y))
		var mid: Vector2 = (hd.lo + hd.end) * 0.5
		var fy: float = hd.y
		var w: float = hd.w
		for sgn: float in [-1.0, 1.0]:
			_box(K_STAIR, Transform3D(hb, Vector3(mid.x, fy + 0.55, mid.y) + hb.x * sgn * (w * 0.5 + 0.15)), Vector3(0.3, 1.1, float(hd.len) + 0.3), true)
		_box(K_STAIR, Transform3D(hb, Vector3(hd.lo.x, fy + 0.55, hd.lo.y) - d3 * 0.15), Vector3(w + 0.6, 1.1, 0.3), true)
	# The roof terrace (the Spire Walk): a 3 m slab over the Throne Hall, except the turret's corner.
	var corner := Rect2(x0, z1 - t_out, t_out, t_out)
	for r: Rect2 in _rects_minus([Rect2(x0, z0, s.x, s.z)], corner):
		_box(STONE, Transform3D(basis, Vector3(r.get_center().x, top - 1.5, r.get_center().y)), Vector3(r.size.x, 3.0, r.size.y), true)
	_grid_fill(corner, top, 3.0, tc, t_out, STONE)
	# The terrace's edge: a continuous low wall (merlons stand on it), clear of the turret.
	var pe := t_out + 0.4
	_box(STONE, Transform3D(basis, Vector3(p.x, top + 0.5, z0 + 0.3)), Vector3(s.x, 1.0, 0.6), true)
	_box(STONE, Transform3D(basis, Vector3((x0 + pe + x1) * 0.5, top + 0.5, z1 - 0.3)), Vector3(x1 - x0 - pe, 1.0, 0.6), true)
	_box(STONE, Transform3D(basis, Vector3(x1 - 0.3, top + 0.5, p.y)), Vector3(0.6, 1.0, s.z), true)
	_box(STONE, Transform3D(basis, Vector3(x0 + 0.3, top + 0.5, (z0 + z1 - pe) * 0.5)), Vector3(0.6, 1.0, z1 - z0 - pe), true)
	# The outside of the keep (Keep look overhaul): string courses, quoins, plinth, windows, machicolations,
	# turret caps, the spire, banners and weathering. See the "Keep look overhaul" block below.
	# The corner turrets: three solid, the south-west one hollow (the Spire Stair).
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(p.x + sx * s.x * 0.5, 0, p.y + sz * s.z * 0.5)
			if sx < 0.0 and sz > 0.0:
				_keep_turret(tc, base, top, tspec)
				continue
			_cylinder(K_ASHLAR, Vector3(c.x, base, c.z), 3.2, top + 8.0 - base, 16, true)
			_keep_cap(Vector2(c.x, c.z), 3.2, top, sx > 0.0 or sz < 0.0)
	for s2: float in [-1.0, 1.0]:
		for k in 8:
			var t := lerpf(-0.42, 0.42, k / 7.0)
			var m1 := Vector3(p.x + t * s.x, top + 0.8, p.y + s2 * (s.z * 0.5 - 0.3))
			if Vector2(m1.x, m1.z).distance_to(tc) > t_out + 0.8:
				_box(STONE, Transform3D(basis, m1), Vector3(1.4, 1.6, 0.6), true)
			var m2 := Vector3(p.x + s2 * (s.x * 0.5 - 0.3), top + 0.8, p.y + t * s.z)
			if Vector2(m2.x, m2.z).distance_to(tc) > t_out + 0.8:
				_box(STONE, Transform3D(basis, m2), Vector3(0.6, 1.6, 1.4), true)
	# A tall spire tower on top: the landmark seen from the Tithelands.
	_box(K_ASHLAR, Transform3D(basis, Vector3(p.x, top + 7.0, p.y)), Vector3(9.0, 14.0, 9.0), true)
	_keep_outside(p, s, f0, top, tc, t_out, floors)


## The south-west turret: a solid pier up to the Throne Hall's floor, then the Spire Stair inside a
## round wall up to the roof terrace and a little above it (a doorway to the terrace), a cap and a cone.
func _keep_turret(tc: Vector2, base: float, top: float, spec: Dictionary) -> void:
	var r_out: float = float(spec.bore) + float(spec.ring)
	var t_floor: float = spec.from
	_cylinder(K_ASHLAR, Vector3(tc.x, base, tc.y), r_out, t_floor - base, 24, true)
	_spiral(tc, spec)
	_keep_turret_dress(tc, r_out, top, spec)
	_indoor.append([AABB(Vector3(tc.x - spec.bore, t_floor - 0.5, tc.y - spec.bore), Vector3(float(spec.bore) * 2.0, float(spec.wall_top) - t_floor, float(spec.bore) * 2.0)), 1.0])


## The cuts in the keep's floors over the tops of its inner stairs: [{rect, y (the floor cut), dir (xz,
## up the stair), lo (the low end of the cut), end (the stair's top), len, w}]. A stair passes under the
## 1 m slab with 2.2 m to spare; the cut covers the stretch where it does not (and a little more).
func _keep_holes() -> Array:
	var out: Array = []
	for st: Array in L.STAIRS:
		if not _stair_opts(st).get("keep", false):
			continue
		var a: Vector3 = st[0]
		var b: Vector3 = st[1]
		var w: float = st[2]
		var flat := Vector2(b.x - a.x, b.z - a.z)
		var run := flat.length()
		var dir := flat / run
		var frac := clampf((b.y - 1.0 - 2.2 - a.y) / (b.y - a.y), 0.0, 1.0)
		var len_ := run * (1.0 - frac) + 0.3
		var end := Vector2(b.x, b.z)
		var lo := end - dir * len_
		var perp := Vector2(-dir.y, dir.x) * w * 0.5
		var rect := Rect2(lo + perp, Vector2.ZERO).expand(lo - perp).expand(end + perp).expand(end - perp)
		out.append({"rect": rect, "y": b.y, "dir": dir, "lo": lo, "end": end, "len": len_, "w": w})
	return out


## Four strips round the keep's outside (a band of stone): centre y, height, how far they stand out.
func _edge_strips(p: Vector2, s: Vector3, y: float, h: float, out: float, mat: Material = BAND_DARK) -> void:
	_box(mat, Transform3D(Basis(), Vector3(p.x, y, p.y - s.z * 0.5 - out * 0.5 + 0.02)), Vector3(s.x + out * 2.0, h, out), false)
	_box(mat, Transform3D(Basis(), Vector3(p.x, y, p.y + s.z * 0.5 + out * 0.5 - 0.02)), Vector3(s.x + out * 2.0, h, out), false)
	_box(mat, Transform3D(Basis(), Vector3(p.x - s.x * 0.5 - out * 0.5 + 0.02, y, p.y)), Vector3(out, h, s.z), false)
	_box(mat, Transform3D(Basis(), Vector3(p.x + s.x * 0.5 + out * 0.5 - 0.02, y, p.y)), Vector3(out, h, s.z), false)


# ---- Keep look overhaul (2026-12): outside ------------------------------------------------
# The keep's outside as a real coursed-stone great tower: keep-specific masonry (assets/castle/keep, painted
# by tools/paint_keep_textures.gd), a battered plinth, quoins, flat pilasters, string courses at the floor
# lines, real windows per floor (drawn only: no collision, no holes in the walls), stone machicolations,
# corbelled turret caps with slate cones, a belfry stage on the spire, the Order's banners and weathering.
# Everything is visual: the only collision of the keep is still the walls, floors, turrets, terrace and parapet.
# A face is {n (outward), plane, ax (runs along x), c (the face's centre along it), su (+-1: the way the
# viewer's right runs along it), basis}. Positions along a face are `a` (x on the north and south faces, z
# on the east and west ones), v is the height, d the distance out of the wall plane.

const K_ASHLAR := preload("res://assets/castle/stone/keep_rubble.tres")
const K_ASHLAR_N := preload("res://assets/castle/stone/keep_rubble_north.tres")
const K_ASHLAR_S := preload("res://assets/castle/stone/keep_rubble_south.tres")
const K_STAIR := preload("res://assets/castle/stone/dressed.tres")
const K_DRESSED := preload("res://assets/castle/stone/keep_dressed.tres")
const K_PLINTH := preload("res://assets/castle/stone/keep_foot.tres")
const K_RAIN := preload("res://assets/castle/keep/keep_rain.tres")
const K_SOOT := preload("res://assets/castle/keep/keep_soot.tres")
const K_STAIN := preload("res://assets/castle/keep/keep_stain.tres")
const K_GUANO := preload("res://assets/castle/keep/keep_guano.tres")

var _k_mats := {}


func _kmat(key: String) -> Material:
	if key == "glass2" or key == "glass3":
		return GLASS_DIM if key == "glass2" else GLASS_BRIGHT
	if not _k_mats.has(key):
		var m := StandardMaterial3D.new()
		match key:
			"lead":
				m.albedo_color = Color(0.45, 0.47, 0.5)
				m.roughness = 0.6
				m.metallic = 0.3
			"gold":
				m.albedo_color = Color(0.76, 0.64, 0.36)
				m.roughness = 0.4
				m.metallic = 0.6
			"flame":
				m.albedo_color = Color(1.0, 0.45, 0.1)
				m.emission_enabled = true
				m.emission = Color(1.0, 0.5, 0.12)
				m.emission_energy_multiplier = 3.0
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
			"flamecore":
				m.albedo_color = Color(1.0, 0.85, 0.5)
				m.emission_enabled = true
				m.emission = Color(1.0, 0.82, 0.45)
				m.emission_energy_multiplier = 4.0
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
			"ember":
				m.albedo_color = Color(0.25, 0.08, 0.03)
				m.emission_enabled = true
				m.emission = Color(1.0, 0.32, 0.06)
				m.emission_energy_multiplier = 1.6
			"glass0":
				m.albedo_color = Color(0.035, 0.04, 0.045)
				m.roughness = 0.35
		_k_mats[key] = m
	return _k_mats[key]


func _kface(side: String, p: Vector2, s: Vector3) -> Dictionary:
	var n := Vector3.ZERO
	var plane := 0.0
	match side:
		"n":
			n = Vector3(0, 0, -1)
			plane = p.y - s.z * 0.5
		"s":
			n = Vector3(0, 0, 1)
			plane = p.y + s.z * 0.5
		"e":
			n = Vector3(1, 0, 0)
			plane = p.x + s.x * 0.5
		_:
			n = Vector3(-1, 0, 0)
			plane = p.x - s.x * 0.5
	var ux := (-n).cross(Vector3.UP)
	var ax := side == "n" or side == "s"
	return {"n": n, "plane": plane, "ax": ax, "c": p.x if ax else p.y, "su": ux.x if ax else ux.z, "basis": Basis(Vector3.UP, atan2(n.x, n.z))}


func _kp(f: Dictionary, a: float, v: float, d: float) -> Vector3:
	var n: Vector3 = f.n
	var plane: float = f.plane
	if bool(f.ax):
		return Vector3(a, v, plane + n.z * d)
	return Vector3(plane + n.x * d, v, a)


## A box on a face: centre along the face, centre height, centre distance out, sizes along / up / out.
func _fbox(mat: Material, f: Dictionary, a: float, v: float, d: float, wa: float, hv: float, dd: float) -> void:
	_box(mat, Transform3D(f.basis, _kp(f, a, v, d)), Vector3(wa, hv, dd), false)


## A triangle drawn on the side `want` points to, whatever the order of its corners.
func _ktri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, want: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-9:
		return
	if n.dot(want) >= 0.0:
		_tri(st, a, b, c)
	else:
		_tri(st, a, c, b)


func _kqf(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, want: Vector3) -> void:
	_ktri(st, a, b, c, want)
	_ktri(st, a, c, d, want)


func _ktri_uv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, want: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-9:
		return
	if n.dot(want) < 0.0:
		n = -n
		var t := b
		b = c
		c = t
		var tu := ub
		ub = uc
		uc = tu
	n = n.normalized()
	st.set_normal(n)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_normal(n)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_normal(n)
	st.set_uv(ub)
	st.add_vertex(b)


## A square-section beam from a to b (ridge rolls, finials).
func _kbeam(mat: Material, a: Vector3, b: Vector3, w: float) -> void:
	var dv := b - a
	var l := dv.length()
	var y := dv / l
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD).normalized()
	var z := x.cross(y)
	_box(mat, Transform3D(Basis(x, y, z), (a + b) * 0.5), Vector3(w, l, w), false)


## A picture quad (alpha stain) hung on a face: its top edge at height v_top, `d` out of the wall.
func _kuvquad(mat: Material, f: Dictionary, a: float, v_top: float, w: float, h: float, d: float) -> void:
	var su: float = f.su
	var n: Vector3 = f.n
	var tl := _kp(f, a - su * w * 0.5, v_top, d)
	var tr := _kp(f, a + su * w * 0.5, v_top, d)
	var br := _kp(f, a + su * w * 0.5, v_top - h, d)
	var bl := _kp(f, a - su * w * 0.5, v_top - h, d)
	var st := _st(mat, tl)
	_ktri_uv(st, tl, tr, br, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), n)
	_ktri_uv(st, tl, br, bl, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), n)


## The outline of an opening (u from the centre, v up from the sill), bottom left, round the head, bottom right.
## kind: "rect", "round" (semicircular head) or "point" (equilateral pointed head); g grows it for the surround.
func _kout(w: float, h: float, kind: String, g: float) -> PackedVector2Array:
	var hw := w * 0.5
	var pts := PackedVector2Array()
	if kind == "rect":
		pts.append(Vector2(-hw - g, 0.0))
		pts.append(Vector2(-hw - g, h))
		pts.append(Vector2(hw + g, h))
		pts.append(Vector2(hw + g, 0.0))
		return pts
	pts.append(Vector2(-hw - g, 0.0))
	if kind == "round":
		var vs := h - hw
		for i in 7:
			var th := PI - PI * float(i) / 6.0
			pts.append(Vector2(cos(th) * (hw + g), vs + sin(th) * (hw + g)))
	else:
		var vs2 := h - w * 0.8660254
		var rr := w + g
		var th_a := acos(-hw / rr)
		var left: Array[Vector2] = []
		for i in 5:
			var th2 := lerpf(PI, th_a, float(i) / 4.0)
			left.append(Vector2(hw + cos(th2) * rr, vs2 + sin(th2) * rr))
		for q: Vector2 in left:
			pts.append(q)
		for i in range(left.size() - 2, -1, -1):
			pts.append(Vector2(-left[i].x, left[i].y))
	pts.append(Vector2(hw + g, 0.0))
	return pts


func _kw(f: Dictionary, a: float, v0: float, pt: Vector2, d: float) -> Vector3:
	var su: float = f.su
	return _kp(f, a + pt.x * su, v0 + pt.y, d)


## One window on a face: dark glass at the back of a dressed surround that stands `dd` out of the wall,
## its reveals, a sill, and (plate_from > 0) a mullion up to that height with a pierced tracery plate above.
func _kwin(f: Dictionary, a: float, v0: float, w: float, h: float, kind: String, glass: String, jamb: float, dd: float, plate_from: float) -> void:
	var n: Vector3 = f.n
	var inner := _kout(w, h, kind, 0.0)
	var outer := _kout(w, h, kind, jamb)
	var c0 := _kw(f, a, v0, Vector2(0.0, h * 0.5), 0.0)
	var st_g := _st(_kmat(glass), c0)
	var st_d := _st(K_DRESSED, c0)
	var gd := 0.03
	var org := Vector2.ZERO
	for i in inner.size() - 1:
		_ktri(st_g, _kw(f, a, v0, org, gd), _kw(f, a, v0, inner[i], gd), _kw(f, a, v0, inner[i + 1], gd), n)
		_kqf(st_d, _kw(f, a, v0, inner[i], dd), _kw(f, a, v0, inner[i + 1], dd), _kw(f, a, v0, outer[i + 1], dd), _kw(f, a, v0, outer[i], dd), n)
		var om := (outer[i] + outer[i + 1]) * 0.5
		_kqf(st_d, _kw(f, a, v0, outer[i], 0.0), _kw(f, a, v0, outer[i + 1], 0.0), _kw(f, a, v0, outer[i + 1], dd), _kw(f, a, v0, outer[i], dd), _kw(f, a, v0, om, 0.0) - c0)
		var im := (inner[i] + inner[i + 1]) * 0.5
		_kqf(st_d, _kw(f, a, v0, inner[i], gd), _kw(f, a, v0, inner[i + 1], gd), _kw(f, a, v0, inner[i + 1], dd), _kw(f, a, v0, inner[i], dd), c0 - _kw(f, a, v0, im, 0.0))
	var last := inner.size() - 1
	_kqf(st_d, _kw(f, a, v0, inner[0], gd), _kw(f, a, v0, inner[last], gd), _kw(f, a, v0, inner[last], dd), _kw(f, a, v0, inner[0], dd), Vector3.UP)
	var hw := w * 0.5
	if plate_from > 0.0:
		_fbox(K_DRESSED, f, a, v0 + plate_from * 0.5, (gd + dd) * 0.5, 0.14, plate_from, dd - gd)
		var poly: Array[Vector2] = [Vector2(-hw, plate_from)]
		for q: Vector2 in inner:
			if q.y > plate_from + 0.001:
				poly.append(q)
		poly.append(Vector2(hw, plate_from))
		var cp := Vector2(0.0, plate_from)
		for i in poly.size() - 1:
			_ktri(st_d, _kw(f, a, v0, cp, 0.06), _kw(f, a, v0, poly[i], 0.06), _kw(f, a, v0, poly[i + 1], 0.06), n)
		var rc := Vector2(0.0, plate_from + (h - plate_from) * 0.48)
		var rr2 := minf(hw * 0.4, (h - plate_from) * 0.22)
		for i in 10:
			var t0 := TAU * float(i) / 10.0
			var t1 := TAU * float(i + 1) / 10.0
			_ktri(st_g, _kw(f, a, v0, rc, 0.075), _kw(f, a, v0, rc + Vector2(cos(t0), sin(t0)) * rr2, 0.075), _kw(f, a, v0, rc + Vector2(cos(t1), sin(t1)) * rr2, 0.075), n)
	_fbox(K_DRESSED, f, a, v0 - 0.09, 0.17, w + jamb * 2.0 + 0.3, 0.18, 0.34)


## The battered plinth of a face: a sloped skirt from `f0 + 2.5` out to `out` at the ground, a chamfered cap
## course on top, broken at the ground doors (`gaps`: [[a0, a1]]). Visual only.
func _keep_plinth(f: Dictionary, lo: float, hi: float, out: float, f0: float, gaps: Array) -> void:
	var segs: Array = [[lo, hi]]
	for g: Array in gaps:
		var nxt: Array = []
		for sg: Array in segs:
			if float(g[1]) <= float(sg[0]) or float(g[0]) >= float(sg[1]):
				nxt.append(sg)
				continue
			if float(g[0]) > float(sg[0]):
				nxt.append([sg[0], g[0]])
			if float(g[1]) < float(sg[1]):
				nxt.append([g[1], sg[1]])
		segs = nxt
	var n: Vector3 = f.n
	var su: float = f.su
	var top_v := f0 + 2.5
	var want := n + Vector3.UP * 0.4
	for sg: Array in segs:
		var a0: float = sg[0]
		var a1: float = sg[1]
		var tl := _kp(f, a0, top_v, 0.0)
		var tr := _kp(f, a1, top_v, 0.0)
		var br := _kp(f, a1, f0, out)
		var bl := _kp(f, a0, f0, out)
		var st := _st(K_PLINTH, tl)
		var u0 := absf(a0)
		var u1 := u0 + (a1 - a0) * (-1.0 if su < 0.0 else 1.0)
		_ktri_uv(st, tl, tr, br, Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), want)
		_ktri_uv(st, tl, br, bl, Vector2(u0, 0), Vector2(u1, 1), Vector2(u0, 1), want)
		for e in 2:
			var ae := a0 if e == 0 else a1
			var away := _kp(f, ae + (-1.0 if e == 0 else 1.0), 0.0, 0.0) - _kp(f, ae, 0.0, 0.0)
			_ktri_uv(st, _kp(f, ae, top_v, 0.0), _kp(f, ae, f0, out), _kp(f, ae, f0, 0.0), Vector2(0, 0), Vector2(0.3, 1), Vector2(0, 1), away)
		_fbox(K_DRESSED, f, (a0 + a1) * 0.5, top_v + 0.15, 0.05, a1 - a0, 0.3, 0.2)


## Long-and-short quoins up both ends of a face, where it meets the corner turrets.
func _keep_quoins(f: Dictionary, r2: Vector2, v0: float, v1: float) -> void:
	var step := 1.2
	var n := int((v1 - v0) / step)
	for e in 2:
		var edge := r2.x if e == 0 else r2.y
		var dir := 1.0 if e == 0 else -1.0
		for k in n:
			var wq := 0.95 if (k + e) % 2 == 0 else 0.55
			_fbox(K_DRESSED, f, edge + dir * (wq * 0.5 - 0.05), v0 + (float(k) + 0.5) * step, 0.06, wq, step - 0.05, 0.12)


## A flat pilaster buttress with a chamfered cap just under the corbel table.
func _keep_pilaster(f: Dictionary, a: float, w: float, out: float, v0: float, v1: float) -> void:
	_fbox(K_DRESSED, f, a, (v0 + v1) * 0.5, out * 0.5, w, v1 - v0, out)
	_fbox(K_DRESSED, f, a, v1 + 0.1, (out + 0.12) * 0.5, w + 0.2, 0.3, out + 0.12)
	_fbox(K_DRESSED, f, a, v0 + 0.2, (out + 0.1) * 0.5, w + 0.2, 0.4, out + 0.1)


## The stone machicolations round the roof walk: a lip that stands out from the wall under the parapet,
## on stepped corbels, with a dark slot between each pair. The parapet itself stays where it is.
func _keep_machicolation(f: Dictionary, lo: float, hi: float, top: float) -> void:
	_fbox(K_DRESSED, f, (lo + hi) * 0.5, top - 0.7, 0.35, hi - lo, 1.4, 0.7)
	var cnt := maxi(2, int(round((hi - lo) / 1.8)))
	var step := (hi - lo) / float(cnt)
	for i in cnt:
		var a := lo + (float(i) + 0.5) * step
		_fbox(K_DRESSED, f, a, top - 1.9, 0.275, 0.55, 1.0, 0.55)
		_fbox(K_DRESSED, f, a, top - 2.85, 0.2, 0.55, 0.9, 0.4)
		_fbox(K_DRESSED, f, a, top - 3.65, 0.125, 0.55, 0.7, 0.25)
		if i < cnt - 1:
			_fbox(_kmat("glass0"), f, a + step * 0.5, top - 2.6, 0.03, step - 0.7, 1.6, 0.04)


## A long ivory banner with the Order's red cross pattee, hung from a pole on a face.
func _keep_banner(f: Dictionary, a: float, v_top: float, w: float, h: float, d0: float) -> void:
	var d := d0 + 0.05
	_fbox(WOOD, f, a, v_top + 0.08, d0 + 0.1, w + 0.5, 0.14, 0.14)
	_fbox(CLOTH, f, a, v_top - h * 0.5, d, w, h, 0.05)
	var d2 := d + 0.035
	_fbox(RED, f, a, v_top - 0.2, d2, w, 0.34, 0.05)
	_fbox(RED, f, a, v_top - h + 0.17, d2, w, 0.3, 0.05)
	var cy := v_top - 1.9
	var bar := w * 0.2
	_fbox(RED, f, a, cy - 0.9, d2, bar, 3.1, 0.05)
	_fbox(RED, f, a, cy, d2, w * 0.62, bar, 0.05)
	for e in 2:
		var sg := -1.0 if e == 0 else 1.0
		_fbox(RED, f, a + sg * w * 0.31 * float(f.su), cy, d2, bar * 0.45, bar * 1.55, 0.05)
	_fbox(RED, f, a, cy + 0.7, d2, bar * 1.55, bar * 0.45, 0.05)
	_fbox(RED, f, a, cy - 2.4, d2, bar * 1.55, bar * 0.45, 0.05)


## A narrow slit on a round turret's wall, radial at angle `ang` (radians, in x and z).
func _keep_tloop(c: Vector2, r: float, ang: float, v: float, h: float) -> void:
	var d := Vector2(cos(ang), sin(ang))
	var b := Basis(Vector3.UP, atan2(d.x, d.y))
	_box(K_DRESSED, Transform3D(b, Vector3(c.x + d.x * r, v + h * 0.5, c.y + d.y * r)), Vector3(0.5, h + 0.3, 0.14), false)
	_box(_kmat("glass0"), Transform3D(b, Vector3(c.x + d.x * (r + 0.075), v + h * 0.5, c.y + d.y * (r + 0.075))), Vector3(0.14, h, 0.05), false)


## A turret's corbelled cap: a ring of corbels, three stepped courses, a slate cone, a lead finial and
## a pennant (or, without, a small iron vane).
func _keep_cap(c: Vector2, r: float, top: float, pennant: bool) -> void:
	var y0 := top + 8.0
	for k in 16:
		var ang := TAU * float(k) / 16.0
		var d := Vector2(cos(ang), sin(ang))
		var b := Basis(Vector3.UP, atan2(d.x, d.y))
		_box(K_DRESSED, Transform3D(b, Vector3(c.x + d.x * (r + 0.05), y0 - 1.25, c.y + d.y * (r + 0.05))), Vector3(0.5, 0.9, 0.55), false)
	_cylinder(K_DRESSED, Vector3(c.x, y0 - 0.8, c.y), r + 0.25, 0.35, 16, false)
	_cylinder(K_DRESSED, Vector3(c.x, y0 - 0.45, c.y), r + 0.45, 0.3, 16, false)
	_cylinder(K_DRESSED, Vector3(c.x, y0 - 0.15, c.y), r + 0.7, 0.3, 16, false)
	_cone(SLATE, Vector3(c.x, y0, c.y), r + 0.95, 8.0, 16)
	var lead := _kmat("lead")
	_cylinder(lead, Vector3(c.x, y0 + 7.55, c.y), 0.22, 0.5, 8, false)
	_kbeam(lead, Vector3(c.x, y0 + 8.0, c.y), Vector3(c.x, y0 + 9.4, c.y), 0.1)
	if pennant:
		_kbeam(WOOD, Vector3(c.x, y0 + 9.4, c.y), Vector3(c.x, y0 + 11.4, c.y), 0.08)
		var st := _st(RED, Vector3(c.x, y0 + 10.0, c.y))
		var pa := Vector3(c.x, y0 + 11.3, c.y)
		var pb := Vector3(c.x, y0 + 10.1, c.y)
		var tip := Vector3(c.x + 1.9, y0 + 10.7, c.y + 0.25)
		_tri(st, pa, pb, tip)
		_tri(st, pa, tip, pb)
	else:
		_box(IRON, Transform3D(Basis(), Vector3(c.x, y0 + 9.0, c.y)), Vector3(0.9, 0.22, 0.04), false)
		_box(IRON, Transform3D(Basis(), Vector3(c.x + 0.5, y0 + 9.0, c.y)), Vector3(0.3, 0.4, 0.04), false)


## The Spire Stair turret above the Throne Hall floor: the outer face is clad in the keep's ashlar (the stair's
## own wall is the fortress stone), a course of slits following the stair, and the cap.
func _keep_turret_dress(tc: Vector2, r_out: float, top: float, spec: Dictionary) -> void:
	var y0: float = float(spec.from)
	var y1: float = top + 8.0
	var rs := r_out + 0.04
	_round_side(_st(ROUND[K_ASHLAR], Vector3(tc.x, y0, tc.y)), Vector3(tc.x, y0, tc.y), rs, y1 - y0, 18, 0.75)
	for k in 7:
		_keep_tloop(tc, rs, deg_to_rad(100.0 + 25.0 * float(k)), 59.5 + 2.6 * float(k), 1.3)
	_keep_cap(tc, r_out, top, false)


## The spire above the roof: a belfry stage (louvred openings, string course, corbel table, quoins), a slate
## pyramid with lead ridge rolls, a gilt cross, the great standard on the south face, droppings under the openings.
func _keep_spire(p: Vector2, top: float) -> void:
	var s9 := Vector3(9.0, 0.0, 9.0)
	var y1 := top + 14.0
	_edge_strips(p, s9, top + 7.1, 0.4, 0.2, K_DRESSED)
	_edge_strips(p, s9, y1 - 0.3, 0.6, 0.5, K_DRESSED)
	_edge_strips(p, s9, y1 - 0.8, 0.4, 0.35, K_DRESSED)
	_edge_strips(p, s9, y1 - 1.15, 0.3, 0.2, K_DRESSED)
	for side: String in ["n", "s", "e", "w"]:
		var f := _kface(side, p, s9)
		var c: float = f.c
		_keep_quoins(f, Vector2(c - 4.5, c + 4.5), top + 0.1, y1 - 1.3)
		for sg: float in [-1.5, 1.5]:
			_kwin(f, c + sg, top + 8.0, 1.1, 3.4, "round", "glass0", 0.18, 0.2, 0.0)
			for k in 5:
				_fbox(WOOD, f, c + sg, top + 8.6 + 0.55 * float(k), 0.12, 0.98, 0.14, 0.14)
		_kuvquad(K_GUANO, f, c, top + 8.0, 4.4, 2.6, 0.08)
		_kuvquad(K_GUANO, f, c - 2.8, y1 - 1.3, 2.2, 2.2, 0.55)
		_kuvquad(K_GUANO, f, c + 2.8, y1 - 1.3, 2.2, 2.2, 0.55)
	_keep_banner(_kface("s", p, s9), p.x, top + 7.0, 2.2, 6.0, 0.0)
	_cone(SLATE, Vector3(p.x, y1, p.y), 7.0, 16.0, 4)
	var lead := _kmat("lead")
	for i in 4:
		var ang := PI * 0.25 + TAU * float(i) / 4.0
		_kbeam(lead, Vector3(p.x + cos(ang) * 7.0, y1, p.y + sin(ang) * 7.0), Vector3(p.x, y1 + 16.0, p.y), 0.28)
	var gold := _kmat("gold")
	_kbeam(gold, Vector3(p.x, y1 + 15.8, p.y), Vector3(p.x, y1 + 17.8, p.y), 0.2)
	_box(gold, Transform3D(Basis(), Vector3(p.x, y1 + 17.2, p.y)), Vector3(1.1, 0.2, 0.2), false)
	_box(gold, Transform3D(Basis(), Vector3(p.x, y1 + 17.2, p.y)), Vector3(0.2, 0.2, 1.1), false)
	for e in 4:
		var d := Vector2(1.0 if e == 0 else (-1.0 if e == 1 else 0.0), 1.0 if e == 2 else (-1.0 if e == 3 else 0.0))
		_box(gold, Transform3D(Basis(), Vector3(p.x + d.x * 0.58, y1 + 17.2, p.y + d.y * 0.58)), Vector3(0.34 if d.x != 0.0 else 0.5, 0.5, 0.34 if d.y != 0.0 else 0.5), false)


## The fire fixtures of the keep's outside, for the lighting artist: [{"kind": "torch" or "brazier", "pos": Vector3,
## the centre of the flame}]. The fixtures are drawn here (iron, a flame mesh, soot); the lights are not.
var keep_fixtures: Array = []


func _kflame(foot: Vector3, kind: String, h: float) -> void:
	# A teardrop: a short bulb that swells to its widest a third of the way up and draws to a tip (the core inside).
	for k in 2:
		var r := 0.15 * h / 0.46 * (1.0 if k == 0 else 0.5)
		var hh := h * (1.0 if k == 0 else 0.66)
		var f0y := foot + Vector3.UP * (0.0 if k == 0 else 0.03)
		var st := _st(_kmat("flame") if k == 0 else _kmat("flamecore"), f0y)
		var tip := f0y + Vector3.UP * hh
		var rim := f0y + Vector3.UP * hh * 0.3
		var low := f0y - Vector3.UP * hh * 0.04
		for i in 8:
			var a0 := TAU * float(i) / 8.0
			var a1 := TAU * float(i + 1) / 8.0
			var p0 := rim + Vector3(cos(a0) * r, 0, sin(a0) * r)
			var p1 := rim + Vector3(cos(a1) * r, 0, sin(a1) * r)
			_tri(st, p1, p0, tip)
			_tri(st, p0, p1, low)
	keep_fixtures.append({"kind": kind, "pos": foot + Vector3.UP * h * 0.45})


## An iron wall bracket with a torch on a face (`a` along, `v` the height of the bracket), soot above it.
func _keep_torch(f: Dictionary, a: float, v: float) -> void:
	_fbox(IRON, f, a, v, 0.04, 0.14, 0.62, 0.06)
	_fbox(IRON, f, a, v - 0.12, 0.2, 0.05, 0.05, 0.4)
	_fbox(IRON, f, a, v - 0.04, 0.42, 0.22, 0.1, 0.22)
	_fbox(WOOD, f, a, v + 0.2, 0.42, 0.07, 0.5, 0.07)
	_fbox(IRON, f, a, v + 0.3, 0.42, 0.2, 0.05, 0.2)
	_kflame(_kp(f, a, v + 0.44, 0.42), "torch", 0.46)
	_kuvquad(K_SOOT, f, a, v + 2.4, 1.2, 2.0, 0.045)


## A standing iron brazier (a tripod, a bowl of embers and a flame) on the ground at `foot`.
func _keep_brazier(foot: Vector3) -> void:
	for i in 3:
		var ang := TAU * float(i) / 3.0 + 0.5
		var d := Vector3(cos(ang), 0, sin(ang))
		_kbeam(IRON, foot + d * 0.45, foot + d * 0.3 + Vector3.UP * 0.85, 0.07)
	_cylinder(IRON, foot + Vector3.UP * 0.82, 0.4, 0.2, 10, false)
	_cylinder(_kmat("ember"), foot + Vector3.UP * 1.0, 0.33, 0.05, 10, false)
	_kflame(foot + Vector3.UP * 1.05, "brazier", 0.75)


## A garderobe (privy) on a face: a corbelled housing on the K2 line, its shaft down the wall and the
## stained mouth above the plinth.
func _keep_garderobe(f: Dictionary, a: float) -> void:
	_fbox(K_DRESSED, f, a, 33.35, 0.07, 0.8, 6.1, 0.14)
	_fbox(K_DRESSED, f, a, 36.2, 0.22, 1.0, 0.4, 0.45)
	_fbox(K_DRESSED, f, a, 37.55, 0.35, 1.3, 2.3, 0.7)
	_fbox(K_DRESSED, f, a, 38.8, 0.4, 1.5, 0.2, 0.9)
	_fbox(_kmat("glass0"), f, a, 37.7, 0.71, 0.16, 1.0, 0.05)
	_fbox(_kmat("glass0"), f, a, 29.9, 0.03, 0.5, 0.8, 0.04)
	_fbox(K_DRESSED, f, a, 29.9, 0.035, 0.8, 0.3, 0.07)
	_kuvquad(K_STAIN, f, a, 29.5, 1.8, 3.4, 0.06)


func _keep_outside(p: Vector2, s: Vector3, f0: float, top: float, tc: Vector2, t_out: float, floors: Array) -> void:
	var x0 := p.x - s.x * 0.5
	var x1 := p.x + s.x * 0.5
	var z0 := p.y - s.z * 0.5
	var z1 := p.y + s.z * 0.5
	var turrets: Array = [Vector3(x0, 3.2, z0), Vector3(x1, 3.2, z0), Vector3(x1, 3.2, z1), Vector3(x0, t_out, z1)]
	var rng := {"n": Vector2(x0 + 3.2, x1 - 3.2), "s": Vector2(x0 + t_out, x1 - 3.2), "e": Vector2(z0 + 3.2, z1 - 3.2), "w": Vector2(z0 + 3.2, z1 - t_out)}
	var courses: Array = []
	# String courses at the floor lines (just under each floor), and round the turrets.
	for i in range(1, floors.size()):
		var y: float = float(floors[i][0]) - 0.5
		courses.append(y)
		_edge_strips(p, s, y, 0.5, 0.22, K_DRESSED)
		_edge_strips(p, s, y - 0.34, 0.18, 0.12, K_DRESSED)
		for tq: Vector3 in turrets:
			_cylinder(K_DRESSED, Vector3(tq.x, y - 0.25, tq.z), tq.y + 0.2, 0.5, 20, false)
	# Turret feet: a battered skirt, and slits up the three solid turrets.
	for tq: Vector3 in turrets:
		_keep_skirt(Vector2(tq.x, tq.z), tq.y, f0, Vector2(p.x - tq.x, p.y - tq.z))
	for k in 3:
		var corner: Vector3 = turrets[k]
		var ang0 := atan2(signf(corner.z - p.y), signf(corner.x - p.x))
		var vs: Array = [38.0, 49.0, 61.0, 70.0]
		for j in vs.size():
			_keep_tloop(Vector2(corner.x, corner.z), corner.y, ang0 + (0.55 if j % 2 == 0 else -0.55), float(vs[j]), 1.5)
	var pil_off := {"n": [-4.0, 4.0], "e": [-4.0, 4.0], "w": [-4.0, 4.0], "s": [-6.0, 6.0]}
	var loop_off := {"n": [-7.5, 0.0, 7.5], "e": [-7.5, 7.5], "w": [-7.5, 0.0, 7.5], "s": [-3.6, 3.6]}
	var k3_off := {"n": [-6.6, 6.6], "e": [-6.6, 6.6], "w": [-6.6, 6.6], "s": [-3.0, 3.0]}
	var v1 := top - 4.3   # under the corbels
	var faces := {}
	for side: String in ["n", "s", "e", "w"]:
		var f := _kface(side, p, s)
		faces[side] = f
		var c: float = f.c
		var r2: Vector2 = rng[side]
		var gaps: Array = []
		# Dressed stone round every door.
		for fl: Array in floors:
			for dr: Array in fl[1]:
				if dr[0] != side:
					continue
				var a := c + float(dr[1])
				var w: float = dr[2]
				var sill: float = fl[0]
				if sill <= f0 + 0.1:
					gaps.append([a - w * 0.5 - 0.5, a + w * 0.5 + 0.5])
				for sg: float in [-1.0, 1.0]:
					_fbox(K_DRESSED, f, a + sg * (w * 0.5 + 0.25), sill + (DOOR_H + 0.45) * 0.5, 0.14, 0.5, DOOR_H + 0.45, 0.28)
				_fbox(K_DRESSED, f, a, sill + DOOR_H + 0.225, 0.16, w + 1.0, 0.45, 0.32)
				# Fire at every door: an iron wall bracket with a torch each side, high on the jambs' outer
				# side (above head height: nothing stands on the route), and at the ground doors a standing
				# brazier each side, clear of the doorway and of the pilasters.
				for sg: float in [-1.0, 1.0]:
					_keep_torch(f, a + sg * float(f.su) * (w * 0.5 + 1.1), sill + 2.2)
					if sill <= f0 + 0.1 and side == "e":   # not the south gate: its forecourt strip is the route
						var bp := _kp(f, a + sg * float(f.su) * (w * 0.5 + 2.1), 0.0, 1.15)
						_keep_brazier(Vector3(bp.x, _h(bp.x, bp.z), bp.z))
		_keep_plinth(f, r2.x, r2.y, 0.3 if side == "s" else 0.42, f0, gaps)
		_keep_quoins(f, r2, f0 + 2.7, top - 4.2)
		var pw := 2.2 if side == "s" else 1.6
		var po := 0.35 if side == "s" else 0.4
		for o: float in pil_off[side]:
			_keep_pilaster(f, c + o, pw, po, f0 + 0.4, v1)
		# Windows, low to high: slits, small round heads, two-lights, tall traceried lights.
		for o: float in loop_off[side]:
			_kwin(f, c + o, f0 + 2.5, 0.16, 1.6, "rect", "glass0", 0.12, 0.2, 0.0)
			_kuvquad(K_SOOT, f, c + o, f0 + 4.25, 1.6, 2.4, 0.05)
			_kwin(f, c + o, float(floors[1][0]) + 3.0, 0.5, 1.4, "round", "glass0", 0.2, 0.22, 0.0)
		for o: float in k3_off[side]:
			_kwin(f, c + o, float(floors[2][0]) + 3.0, 1.4, 2.2, "round", "glass2", 0.2, 0.22, 1.5)
			_kuvquad(K_RAIN, f, c + o, float(floors[2][0]) + 2.8, 2.2, 3.0, 0.05)
		if side == "e" or side == "w":
			for o: float in [-6.0, -2.0, 2.0, 6.0]:
				_kwin(f, c + o, float(floors[3][0]) + 6.3, 1.5, 7.4, "point", "glass3", 0.22, 0.24, 4.7)
				_kuvquad(K_RAIN, f, c + o, float(floors[3][0]) + 6.1, 2.4, 3.6, 0.05)
			_keep_banner(f, c, float(floors[3][0]) + 5.4, 1.5, 12.2, 0.0)
		elif side == "s":
			for o: float in pil_off[side]:
				_keep_banner(f, c + o, top - 4.6, 1.9, 14.0, po)
		# Stone machicolations under the parapet, and the wash below them.
		_keep_machicolation(f, r2.x, r2.y, top)
		courses.sort()
		var rc: Array = courses.duplicate()
		rc.append(top - 4.1)
		for y: float in rc:
			var cnt := maxi(1, int(round((r2.y - r2.x) / 4.4)))
			var cw := (r2.y - r2.x) / float(cnt)
			for i in cnt:
				_kuvquad(K_RAIN, f, r2.x + (float(i) + 0.5) * cw, y - 0.25, cw, 3.2, 0.05)
	_keep_garderobe(faces["w"], -86.5)
	_keep_garderobe(faces["n"], -2.0)
	_keep_spire(p, top)
	# The merlons, clad in a hair larger dressed stone (a paler top; the collision boxes stay as they are).
	for s2: float in [-1.0, 1.0]:
		for k in 8:
			var t := lerpf(-0.42, 0.42, float(k) / 7.0)
			var m1 := Vector3(p.x + t * s.x, top + 0.8, p.y + s2 * (s.z * 0.5 - 0.3))
			if Vector2(m1.x, m1.z).distance_to(tc) > t_out + 0.8:
				_box(K_DRESSED, Transform3D(Basis(), m1), Vector3(1.42, 1.62, 0.62), false)
			var m2 := Vector3(p.x + s2 * (s.x * 0.5 - 0.3), top + 0.8, p.y + t * s.z)
			if Vector2(m2.x, m2.z).distance_to(tc) > t_out + 0.8:
				_box(K_DRESSED, Transform3D(Basis(), m2), Vector3(0.62, 1.62, 1.42), false)
	# The roof's west parapet (the collision box 0.6 x 1.0 x 20.8 at x -12): its coping stone, drawn.
	var pe := t_out + 0.4
	_box(K_DRESSED, Transform3D(Basis(), Vector3(x0 + 0.3, top + 1.06, (z0 + z1 - pe) * 0.5)), Vector3(0.78, 0.12, z1 - z0 - pe + 0.1), false)
	_box(K_DRESSED, Transform3D(Basis(), Vector3(x0 + 0.3, top + 0.5, (z0 + z1 - pe) * 0.5)), Vector3(0.64, 1.02, z1 - z0 - pe + 0.02), false)


## A turret's battered foot: a frustum skirt from the ground up to f0 + 2.5, on the outside half only
## (`inward`: from the turret towards the keep's middle).
func _keep_skirt(c: Vector2, r: float, f0: float, inward: Vector2) -> void:
	var segs := 20
	var top_v := f0 + 2.5
	var st := _st(K_PLINTH, Vector3(c.x, f0, c.y))
	var sd := _st(K_DRESSED, Vector3(c.x, f0, c.y))
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var dm := Vector2(d0.x + d1.x, d0.z + d1.z).normalized()
		if dm.dot(inward.normalized()) > 0.3:
			continue
		var cc := Vector3(c.x, 0, c.y)
		var u0 := -TAU * r * float(i) / float(segs)
		var u1 := -TAU * r * float(i + 1) / float(segs)
		var t0 := cc + d0 * r + Vector3.UP * top_v
		var t1 := cc + d1 * r + Vector3.UP * top_v
		var b0 := cc + d0 * (r + 0.3) + Vector3.UP * f0
		var b1 := cc + d1 * (r + 0.3) + Vector3.UP * f0
		var want := (d0 + d1) + Vector3.UP * 0.3
		_ktri_uv(st, t0, t1, b1, Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), want)
		_ktri_uv(st, t0, b1, b0, Vector2(u0, 0), Vector2(u1, 1), Vector2(u0, 1), want)
		var lip := Vector3.UP * 0.3
		var q0 := cc + d0 * (r + 0.1) + Vector3.UP * top_v
		var q1 := cc + d1 * (r + 0.1) + Vector3.UP * top_v
		_kqf(sd, q0, q1, q1 + lip, q0 + lip, d0 + d1)


# ---- underground rooms and tunnels -------------------------------------------------------

func _room(r: Array) -> void:
	var c := Vector2(r[1], r[2])
	var floor_y: float = r[3]
	var w: float = r[4]
	var d: float = r[5]
	var hh: float = r[6]
	var doors: Array = r[7]
	var t := 1.2
	for side: String in ["n", "s", "e", "w"]:
		var along_x := side == "n" or side == "s"
		var length := (w if along_x else d) + t * 2.0
		var line := Vector2(c.x, c.y + (d * 0.5 + t * 0.5 if side == "s" else -d * 0.5 - t * 0.5)) if along_x else Vector2(c.x + (w * 0.5 + t * 0.5 if side == "e" else -w * 0.5 - t * 0.5), c.y)
		var gaps: Array = []
		for dr: Array in doors:
			if dr[0] == side:
				gaps.append(Vector2(dr[1] - dr[2] * 0.5, dr[1] + dr[2] * 0.5))
		_wall_with_gaps(line, along_x, length, t, floor_y, hh, gaps, DARK_STONE)
	_box(DARK_STONE, Transform3D(Basis(), Vector3(c.x, floor_y - 0.5, c.y)), Vector3(w + t * 2.0, 1.0, d + t * 2.0), true)
	var ground := _h(c.x, c.y)
	if floor_y + hh < ground - 0.3:
		_box(DARK_STONE, Transform3D(Basis(), Vector3(c.x, floor_y + hh + 0.5, c.y)), Vector3(w + t * 2.0, 1.0, d + t * 2.0), true)
		_indoor.append([AABB(Vector3(c.x - w * 0.5, floor_y - 1.0, c.y - d * 0.5), Vector3(w, hh + 1.0, d)), 1.0])
	# Pillars in the big rooms (the sconces and furniture are CastleDressing's).
	if w >= 20.0 and d >= 20.0:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_cylinder(TRIM, Vector3(c.x + sx * w * 0.25, floor_y, c.y + sz * d * 0.25), 0.9, hh, 10, true)
	# A room's own pillars (9th entry {"pillars": [Vector2 offsets from the centre]}): the Cistern's.
	if r.size() > 8:
		for o: Vector2 in (r[8] as Dictionary).get("pillars", []):
			_cylinder(TRIM, Vector3(c.x + o.x, floor_y, c.y + o.y), 0.6, hh, 10, true)



## A tunnel along `pts` (floor centerline): straight pieces between corner cells; the floor
## steps where it climbs; walls and a ceiling, left open above ground (a stairwell).
## `opts["gaps"]`: doorways cut in the side walls, [x, z, width] (the centre of the gap, on the wall).
func _tunnel(pts: Array, width: float, height: float, opts: Dictionary = {}) -> void:
	var hw := width * 0.5
	var gaps: Array = opts.get("gaps", [])
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var flat := Vector2(b.x - a.x, b.z - a.z)
		var len_ := flat.length()
		if len_ < 0.01:
			continue
		var dir := flat / len_
		var s0 := hw if i > 0 else 0.0
		var s1 := len_ - (hw if i < pts.size() - 2 else 0.0)
		if s1 - s0 < 0.05:
			continue
		# The flight runs between the corner cells, from one point's floor height to the next
		# (the corner cells are flat at their point's height).
		var pa := a.lerp(b, s0 / len_)
		var pb := a.lerp(b, s1 / len_)
		pa.y = a.y
		pb.y = b.y
		var pieces := maxi(1, ceili((s1 - s0) / 1.5))
		var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
		if absf(pb.y - pa.y) > 0.05:
			_stairs(pa, pb, width, false) if pb.y > pa.y else _stairs(pb, pa, width, false)
		else:
			var mid := (pa + pb) * 0.5
			_box(DARK_STONE, Transform3D(basis, mid - Vector3(0, 0.3, 0)), Vector3(width + 2.4, 0.6, s1 - s0 + 0.02), true)
		var was_under: Variant = null
		var prev_hi := 0.0
		for k in pieces:
			var q0 := pa.lerp(pb, float(k) / pieces)
			var q1 := pa.lerp(pb, float(k + 1) / pieces)
			var m := (q0 + q1) * 0.5
			var lo := minf(q0.y, q1.y)
			var hi := maxf(q0.y, q1.y) + height
			var ground := minf(_h(m.x, m.z), minf(_h(q0.x, q0.z), _h(q1.x, q1.z)))  # the lowest ground over the piece
			var under := hi < ground - 0.3
			if was_under != null and bool(was_under) != under:
				# Where the stairwell's opening ends, a wall across closes it above the roof. It is as thick
				# as the side walls and lies over the roofed side, so it also covers the cut edge of the ground.
				var yb := hi if under else prev_hi
				var yt := maxf(_h(q0.x, q0.z) + 1.0, maxf(_bank(q0, basis.x, hw), _bank(q0, -basis.x, hw)) + BANK_LIP)
				if yt > yb + 0.1:
					var into := basis.z * (0.65 if under else -0.65)
					_box(DARK_STONE, Transform3D(basis, Vector3(q0.x, (yb + yt) * 0.5, q0.z) + into), Vector3(width + 2.4, yt - yb, 1.3), true)
			was_under = under
			prev_hi = hi
			var seg := q0.distance_to(q1) if false else Vector2(q1.x - q0.x, q1.z - q0.z).length()
			for s: float in [-1.0, 1.0]:
				# Open to the sky (a stairwell): each wall stands a meter above the ground round it, and above
				# the bank beside it, so no ground pokes over or through the stone.
				var wall_top := hi
				if not under:
					var side := basis.x * s
					wall_top = maxf(ground + 1.0, maxf(_bank(m, side, hw), maxf(_bank(q0, side, hw), _bank(q1, side, hw))) + BANK_LIP)
				# (In an open stairwell the face stands 1 cm proud of the hall floor cut round it, so the
				# floor's edge cannot flicker through as a pale strip.)
				var at := Vector3(m.x, (lo - 0.6 + wall_top) * 0.5, m.z) + basis.x * s * (hw + (0.6 if under else 0.59))
				var wall_gaps: Array = []
				var along_x := absf(dir.x) > 0.5
				for g: Array in gaps:
					var rel := (float(g[0]) - at.x) if along_x else (float(g[1]) - at.z)
					var across := absf((float(g[1]) - at.z) if along_x else (float(g[0]) - at.x))
					if across < 0.9 and absf(rel) < seg * 0.5 + float(g[2]) * 0.5:
						wall_gaps.append([rel - float(g[2]) * 0.5, rel + float(g[2]) * 0.5, 0.6, maxf(wall_top - lo + 0.6, 0.2)])
				if wall_gaps.is_empty():
					_box(DARK_STONE, Transform3D(basis, at), Vector3(1.2, maxf(wall_top - lo + 0.6, 0.2), seg + 0.04), true)
				else:
					_wall_with_gaps(Vector2(at.x, at.z), along_x, seg + 0.04, 1.2, lo - 0.6, maxf(wall_top - lo + 0.6, 0.2), wall_gaps, DARK_STONE)
			if under:
				# The roof never pokes up through the ground (or a hall's floor) above it.
				var th := clampf(ground - hi - 0.03, 0.2, 1.0)
				# Over a stair it slopes with the flight (its underside meets the next piece's, and the flat
				# ceilings at both ends), so it reads as one vault of stone and not a stack of slabs.
				var climb := q1.y - q0.y
				var tilt: Basis = basis * Basis(Vector3.RIGHT, -atan2(climb, seg))
				var under_side := Vector3(m.x, (q0.y + q1.y) * 0.5 + height, m.z)
				_box(DARK_STONE, Transform3D(tilt, under_side + tilt.y * th * 0.5), Vector3(width + 2.4, th, sqrt(seg * seg + climb * climb) + 0.04), true)
				_indoor.append([AABB(Vector3(m.x - hw - 0.5, lo - 1.0, m.z - hw - 0.5), Vector3(width + 1.0, hi - lo + 1.0, width + 1.0)).merge(
					AABB(Vector3(q0.x, lo - 1.0, q0.z), Vector3.ZERO)).merge(AABB(Vector3(q1.x, hi, q1.z), Vector3.ZERO)), 1.0])
	# Where an end comes out at ground level, a stone sill runs on past it: the ground is cut in whole
	# triangles, so without it the cut shows as a row of teeth.
	for e: int in [0, pts.size() - 1]:
		var p: Vector3 = pts[e]
		var q: Vector3 = pts[1 if e == 0 else e - 1]
		if absf(_h(p.x, p.z) - p.y) > 0.3:
			continue
		var out := Vector3(p.x - q.x, 0.0, p.z - q.z).normalized()
		_box(DARK_STONE, Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), p + out * SILL * 0.5 - Vector3(0, 0.28, 0)), Vector3(width + 2.4, 0.6, SILL), true)
	# Corner cells: floor, ceiling, and walls on the sides no piece comes in from.
	for i in range(1, pts.size() - 1):
		var p: Vector3 = pts[i]
		var dir_in := Vector2((pts[i - 1] as Vector3).x - p.x, (pts[i - 1] as Vector3).z - p.z).normalized()
		var dir_out := Vector2((pts[i + 1] as Vector3).x - p.x, (pts[i + 1] as Vector3).z - p.z).normalized()
		# Only as big as the corridor: a bigger slab would stick up into the flights that start here.
		_box(DARK_STONE, Transform3D(Basis(), p - Vector3(0, 0.3, 0)), Vector3(width + 0.04, 0.6, width + 0.04), true)
		var ground := _h(p.x, p.z)
		var under := p.y + height < ground - 0.3
		var top := p.y + height if under else ground + 1.0
		if under:
			var th := clampf(ground - p.y - height - 0.03, 0.2, 1.0)
			_box(DARK_STONE, Transform3D(Basis(), Vector3(p.x, p.y + height + th * 0.5, p.z)), Vector3(width + 2.4, th, width + 2.4), true)
		for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			if d.dot(dir_in) > 0.7 or d.dot(dir_out) > 0.7:
				continue
			var at := Vector3(p.x + d.x * (hw + 0.6), (p.y - 0.6 + top) * 0.5, p.z + d.y * (hw + 0.6))
			_box(DARK_STONE, Transform3D(Basis(), at), Vector3(1.2 if d.x != 0.0 else width + 2.4, maxf(top - p.y + 0.6, 0.2), width + 2.4 if d.x != 0.0 else 1.2), true)


## The highest ground along the outer face of a tunnel wall: `side` is the unit vector from the
## centreline to that wall, `hw` the tunnel's half width.
func _bank(at: Vector3, side: Vector3, hw: float) -> float:
	var p := at + side * (hw + 1.2)
	return _h(p.x, p.z)


# ---- ledges, drawbridge, siege camp ----------------------------------------------------

## A ledge along a cliff. `opts["drop"]` is the side the cliff falls away on ("east" by default,
## or "west", "north", "south"): the rope and the posts down to the cliff go on that side.
func _ledge(pts: Array, opts: Dictionary = {}) -> void:
	var drop_dir := Vector3(1, 0, 0)
	match String(opts.get("drop", "east")):
		"west": drop_dir = Vector3(-1, 0, 0)
		"north": drop_dir = Vector3(0, 0, -1)
		"south": drop_dir = Vector3(0, 0, 1)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var flat := Vector2(b.x - a.x, b.z - a.z)
		var run := flat.length()
		var dir := flat / run
		var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
		var slope := basis * Basis(Vector3.RIGHT, -atan2(b.y - a.y, run))
		var mid := (a + b) * 0.5
		var hyp := sqrt(run * run + (b.y - a.y) * (b.y - a.y))
		_box(PLANK, Transform3D(slope, mid - slope.y * 0.15), Vector3(2.4, 0.3, hyp + 0.4), true)
		# Rails you can't see (the rope is the one you see): nobody walks off the ledge by accident.
		# They run a little past each kink, so no gap is left at the outside of a bend.
		var cut0 := 0.0 if i == 0 else -0.5
		var cut1 := 0.0 if i == pts.size() - 2 else -0.5
		var rail_len := hyp - cut0 - cut1
		if rail_len > 0.2:
			var rc := mid + slope.z * ((cut0 - cut1) * 0.5) + Vector3.UP * 0.55
			var gaps: Array = opts.get("rail_gaps", [])
			for sx: float in [-1.0, 1.0]:
				if gaps.is_empty():
					_box(WOOD, Transform3D(slope, rc + basis.x * sx * 1.25), Vector3(0.12, 1.1, rail_len), true)
					continue
				# With gaps (a door on the ledge): the rail in pieces, the ones near a gap's centre left out
				# on the side of the gap's x (the cliff side's rail stays).
				var pieces := maxi(1, ceili(rail_len / 1.0))
				for pk in pieces:
					var pc := rc + slope.z * ((pk + 0.5) / pieces - 0.5) * rail_len + basis.x * sx * 1.25
					var skip := false
					for gp: Array in gaps:
						var gc: Vector2 = gp[0]
						# The optional third entry is the side of the gap's x that loses its rail: -1 (the default)
						# the pieces west of it, +1 the pieces east of it (the tower stands on that side).
						var gside: float = float(gp[2]) if gp.size() > 2 else -1.0
						if Vector2(pc.x, pc.z).distance_to(gc) < float(gp[1]) and (pc.x - gc.x) * gside > -1.0:
							skip = true
					if not skip:
						_box(WOOD, Transform3D(slope, pc), Vector3(0.12, 1.1, rail_len / pieces + 0.02), true)
		# A ledge that ends at a tower's door ("cap_end"): a flat pad of "end_pad" metres past the last point (so the whole
		# doorway has plank in front of it), a rail on the drop side of the pad and a rail across its end (narrower than the
		# door's jambs; the other side is the door's wall).
		if i == pts.size() - 2 and opts.get("cap_end", false):
			var pad: float = opts.get("end_pad", 0.0)
			var d3 := Vector3(dir.x, 0, dir.y)
			if pad > 0.0:
				var pm := b + d3 * (pad * 0.5)
				_box(PLANK, Transform3D(basis, pm - Vector3.UP * 0.15), Vector3(2.4, 0.3, pad + 0.2), true)
				var rs := signf(basis.x.dot(drop_dir))
				_box(WOOD, Transform3D(basis, pm + basis.x * rs * 1.25 + Vector3.UP * 0.55), Vector3(0.12, 1.1, pad + 0.1), true)
			_box(WOOD, Transform3D(basis, b + d3 * (pad + 0.06) + Vector3.UP * 0.55), Vector3(2.3, 1.1, 0.12), true)
		# Posts down to the cliff, a rope rail on the open (drop) side.
		for k in int(run / 3.0) + 1:
			var p := a.lerp(b, k * 3.0 / run)
			var pf := p + drop_dir * 0.9
			var g := _h(pf.x, pf.z)
			# (No post down through a stairwell or a sewer mouth under the ledge.)
			if p.y - g > 0.4 and not _in_well(pf.x, pf.z, 1.3):
				_box(WOOD, Transform3D(Basis(), Vector3(pf.x, (p.y + g) * 0.5 - 0.2, pf.z)), Vector3(0.22, p.y - g, 0.22), false)
			_box(WOOD, Transform3D(Basis(), p + drop_dir * 1.1 + Vector3(0, 0.5, 0)), Vector3(0.1, 1.0, 0.1), false)
		_box(_rope(), Transform3D(slope, mid + drop_dir * 1.1 + Vector3(0, 0.95, 0)), Vector3(0.05, 0.05, run + 0.4), false)


func _drawbridge() -> void:
	var a: Vector3 = L.DRAWBRIDGE[0]
	var b: Vector3 = L.DRAWBRIDGE[1]
	var w: float = L.DRAWBRIDGE[2]
	var mid := (a + b) * 0.5
	# What you walk on is plain boxes; what you see is the craftsman's: planks laid across, iron-bound kerbs, great chains.
	_collision_box(Transform3D(Basis(), mid - Vector3(0, 0.2, 0)), Vector3(w, 0.4, absf(a.z - b.z) + 0.5))
	var face := 0.0   # the gatehouse's front (see _gate, "great")
	for g: Array in L.GATES:
		if g[5] == "great":
			face = g[2] + 7.0
	var ring_z := a.z - 0.55
	# The stone it rests on at both sides of the ditch: under the gatehouse's front, and in the bank by the road.
	var under := a.y - 0.64   # the bearers' underside (OakCraft.drawbridge)
	for q: Vector3 in [Vector3(face - 2.2, face - 0.06, w + 0.1), Vector3(a.z - 0.7, a.z + 1.1, w + 0.6)]:
		_box(STONE, Transform3D(Basis(), Vector3(a.x, under * 0.5, (q.x + q.y) * 0.5)), Vector3(q.z, under, q.y - q.x), true)
	_box(BAND_DARK, Transform3D(Basis(), Vector3(a.x, under - 0.2, face + 0.1)), Vector3(w + 0.1, 0.4, 0.5), true)
	_box(BAND_DARK, Transform3D(Basis(), Vector3(a.x, under - 0.2, a.z - 0.8)), Vector3(w + 1.0, 0.4, 0.5), true)
	# By the road a low stone wall on each side of the way on to the bridge. The bridge itself has open sides
	# (owner, 2026-12-26: "remove the fence thing").
	for s: float in [-1.0, 1.0]:
		var rx := a.x + s * (w * 0.5 + 0.1)
		_box(STONE, Transform3D(Basis(), Vector3(rx + s * 0.13, a.y - 1.0, a.z + 1.1)), Vector3(0.46, 3.6, 1.7), true)
		_box(TRIM, Transform3D(Basis(), Vector3(rx + s * 0.13, a.y + 0.86, a.z + 1.1)), Vector3(0.58, 0.14, 1.82), true)
	# Bevelled ends down to the road and the gate passage: no lip to trip on.
	var drop := 0.45
	var run := 1.4
	for e: Vector3 in [a, b]:
		var out := signf(e.z - mid.z)
		var edge := Vector3(e.x, e.y, e.z + out * 0.25)
		var tilt := Basis(Vector3.RIGHT, out * atan2(drop, run))
		var c := edge + Vector3(0, -drop * 0.5, out * run * 0.5) - tilt.y * 0.12
		_collision_box(Transform3D(tilt, c), Vector3(w, 0.24, sqrt(run * run + drop * drop)))
	for s: float in [-1.0, 1.0]:
		var foot := Vector3(s * (w * 0.5 - 0.25), a.y + 0.38, ring_z)
		var port := Vector3(s * (w * 0.5 + 0.1), a.y + 9.6, face)
		var top := port + Vector3(0, -0.22, 0.02)
		var x := (top - foot).normalized()
		var z := x.cross(Vector3.UP).normalized()
		_craft("chain", CRAFT.chain, [snappedf(top.distance_to(foot), 0.01), 0.4], Transform3D(Basis(x, z.cross(x), z), foot), 0.0)
		_craft("chain_port", CRAFT.chain_port, [], Transform3D(Basis(), port), 160.0)
	_craft("drawbridge", CRAFT.drawbridge, [w, absf(a.z - b.z) + 0.5, face + 0.25 - mid.z, ring_z - mid.z, drop, run], Transform3D(Basis(), mid), 0.0)


func _siege() -> void:
	_unseen = "SIEGE_LOOKS" in L and L.SIEGE_LOOKS   # drawn by levels/highcrown/highcrown_siege.gd; here only what stops a body
	for pr: Array in L.PALISADES:
		var a: Vector2 = pr[0]
		var b: Vector2 = pr[1]
		var dir := (b - a).normalized()
		var n := int(a.distance_to(b) / 0.55)
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			var y := _h(p.x, p.y)
			var hgt := 2.6 + 0.4 * sin(k * 1.7)
			_cylinder(WOOD, Vector3(p.x, y - 0.4, p.y), 0.26, hgt + 0.4, 6, false)
			_cone(WOOD, Vector3(p.x, y + hgt, p.y), 0.26, 0.45, 6)
		for k in ceili(a.distance_to(b) / 8.0):
			var p := a.lerp(b, (k + 0.5) / ceili(a.distance_to(b) / 8.0))
			_collision_box(Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), Vector3(p.x, _h(p.x, p.y) + 1.4, p.y)), Vector3(0.6, 3.0, a.distance_to(b) / ceili(a.distance_to(b) / 8.0) + 0.1))
	for sr: Array in L.STAKES:
		var a: Vector2 = sr[0]
		var b: Vector2 = sr[1]
		var n := int(a.distance_to(b) / 1.6)
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			var y := _h(p.x, p.y)
			var tilt := Basis(Vector3.UP, sin(k * 2.1) * 0.2) * Basis(Vector3.RIGHT, -0.6)
			_box(WOOD, Transform3D(tilt, Vector3(p.x, y + 0.6, p.y)), Vector3(0.14, 0.14, 2.2), false)
			_box(WOOD, Transform3D(Basis(Vector3.UP, 0.8) * tilt, Vector3(p.x + 0.4, y + 0.6, p.y)), Vector3(0.12, 0.12, 2.0), false)
		var mid := (a + b) * 0.5
		var dir := (b - a).normalized()
		_collision_box(Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), Vector3(mid.x, _h(mid.x, mid.y) + 0.8, mid.y)), Vector3(1.2, 1.6, a.distance_to(b)))
	for e: Array in L.ENGINES:
		_engine(e[0], Vector2(e[1], e[2]), deg_to_rad(e[3]))
	_unseen = false


func _engine(kind: String, p: Vector2, yaw: float) -> void:
	var y := _h(p.x, p.y)
	var basis := Basis(Vector3.UP, yaw)
	var at := Vector3(p.x, y, p.y)
	var on_wall := false
	for w: Array in L.WALLS:
		var wa: Vector2 = w[0]
		var wb: Vector2 = w[1]
		if not is_nan(_on_run(p, wa, (wb - wa).normalized(), wa.distance_to(wb))):
			at.y = w[2]  # on the wall walk
			on_wall = true
	if kind == "ballista":
		if not on_wall:
			_box(PLANK, Transform3D(basis, at + Vector3.UP * 0.9), Vector3(4.0, 1.8, 4.0), true)
			at.y += 1.8
		_box(WOOD, Transform3D(basis, at + Vector3.UP * 0.6), Vector3(0.5, 1.2, 0.5), false)
		_box(WOOD, Transform3D(basis, at + Vector3.UP * 1.3), Vector3(0.4, 0.3, 3.4), false)
		for s: float in [-1.0, 1.0]:
			_box(WOOD, Transform3D(basis.rotated(Vector3.UP, s * 0.5), at + Vector3.UP * 1.35 + basis.z * -1.2 + basis.x * s * 0.9), Vector3(0.14, 0.14, 2.0), false)
		_box(IRON, Transform3D(basis, at + Vector3.UP * 1.5), Vector3(0.08, 0.08, 3.0), false)
	else:
		for s: float in [-1.0, 1.0]:
			_box(WOOD, Transform3D(basis, at + basis.x * s * 1.6 + Vector3.UP * 3.0), Vector3(0.4, 6.0, 0.4), true)
			_box(WOOD, Transform3D(basis, at + basis.x * s * 1.6 + Vector3.UP * 0.2), Vector3(0.5, 0.4, 7.0), false)
		_box(WOOD, Transform3D(basis, at + Vector3.UP * 6.0), Vector3(3.6, 0.4, 0.4), false)
		var arm := basis * Basis(Vector3.RIGHT, 0.9)
		_box(WOOD, Transform3D(arm, at + Vector3.UP * 6.0 + basis.z * 1.0), Vector3(0.3, 0.3, 11.0), false)
		_box(IRON, Transform3D(basis, at + Vector3.UP * 3.2 - basis.z * 2.2), Vector3(1.8, 1.8, 1.8), false)


# ---- graves, props, lights, smoke, ladders, water ------------------------------------

func _grave(p: Vector2) -> void:
	var y := _h(p.x, p.y)
	var basis := Basis(Vector3.UP, sin(p.x * 3.1 + p.y * 1.7) * 0.12)
	_box(STONE, Transform3D(basis, Vector3(p.x, y + 0.45, p.y)), Vector3(0.7, 0.9, 0.18), false)
	_box(DARK_STONE, Transform3D(basis, Vector3(p.x, y + 0.08, p.y + 1.0)), Vector3(0.9, 0.18, 1.9), false)
	var pole := Vector3(p.x - 0.6, y, p.y - 0.4)
	_box(WOOD, Transform3D(Basis(), pole + Vector3.UP * 1.4), Vector3(0.08, 2.8, 0.08), false)
	_box(CLOTH, Transform3D(basis, pole + Vector3.UP * 1.95), Vector3(0.8, 1.1, 0.03), false)
	_box(RED, Transform3D(basis, pole + Vector3.UP * 2.0 + basis.z * 0.02), Vector3(0.12, 0.7, 0.03), false)


## Cover a fight is built around (layout COVER): crate stacks and wagon rows that block sight,
## low walls bolts fly over, tall screens that hide what is behind them.
func _cover(cv: Array) -> void:
	var kind: String = cv[0]
	var p := Vector2(cv[1], cv[2])
	var yaw := deg_to_rad(cv[3])
	var length: float = cv[4]
	var basis := Basis(Vector3.UP, yaw)
	var ax := Vector2(basis.x.x, basis.x.z)
	var y := minf(_h(p.x, p.y), minf(_h(p.x + ax.x * length * 0.5, p.y + ax.y * length * 0.5), _h(p.x - ax.x * length * 0.5, p.y - ax.y * length * 0.5)))
	var at := Vector3(p.x, y, p.y)
	match kind:
		"crates":
			# Four great crates with two more on top and barrels beside; the solid shape is one box for the four.
			_collision_box(Transform3D(basis, at + Vector3.UP * 0.6), Vector3(2.4, 1.2, 2.4))
			for i in 4:
				var o := basis.x * (0.605 if i % 2 else -0.605) + basis.z * (0.605 if i > 1 else -0.605)
				_craft("crate", CRAFT.crate_of, [Vector3.ONE * 1.18, posmod(i + int(p.x), 3) if i != 1 else 0], Transform3D(basis, at + o))
			for t: Array in [[0.3, basis.x * 0.4, Vector3(1.2, 1.0, 1.2), 2], [-0.2, basis.z * 0.4 - basis.x * 0.6, Vector3(1.0, 0.9, 1.0), 1]]:
				if t[3] == 1:
					t[1] -= basis.x * 0.2   # clear of the other
				var tb := basis.rotated(Vector3.UP, t[0])
				var foot: Vector3 = at + Vector3.UP * 1.18 + t[1]
				_craft("crate", CRAFT.crate_of, [t[2], t[3]], Transform3D(tb, foot))
				_collision_box(Transform3D(tb, foot + Vector3.UP * t[2].y * 0.5), t[2])
			for s: float in [-0.5, 0.6]:
				var foot := at + basis.x * 1.85 + basis.z * s
				_craft("barrel", CRAFT.barrel, [0.45, 1.1, int(s > 0.0)], Transform3D(basis, foot))
				_collision_box(Transform3D(basis, foot + Vector3.UP * 0.55), Vector3(0.8, 1.1, 0.8))
		"wagons":
			var n := maxi(1, int(length / 4.0))
			for k in n:
				var c := at + basis.x * wagon_place(k, n)
				var wb := basis.rotated(Vector3.UP, sin(k * 1.9) * 0.12)
				_craft("wagon", CRAFT.wagon, [3.4, 1.66, 0.55, k % 2 == 0], Transform3D(wb.rotated(Vector3.UP, PI * 0.5), c))
				_collision_box(Transform3D(wb, c + Vector3.UP * 1.0), Vector3(3.4, 0.7, 1.7))
				_box(CANVAS, Transform3D(wb, c + Vector3.UP * 1.62), Vector3(3.2, 1.1, 1.5), true)
		"lowwall", "screen":
			var hgt := 1.1 if kind == "lowwall" else 2.6
			var thick := 0.7 if kind == "lowwall" else 0.6
			_box(STONE, Transform3D(basis, at + Vector3.UP * (hgt * 0.5 - 0.3)), Vector3(length, hgt + 0.6, thick), true)
			_box(DARK_STONE, Transform3D(basis, at + Vector3.UP * (hgt + 0.05)), Vector3(length + 0.2, 0.15, thick + 0.15), false)


## A retaining wall beside a ramp (layout RAMP_WALLS): coursed stone with a dark plinth and coping, in 2 m
## bays that step down where the ramp falls, a pier at each end.
func _ramp_wall(w: Array) -> void:
	var x: float = w[0]
	var thick: float = w[1]
	var bays := maxi(1, roundi((float(w[3]) - float(w[2])) / 2.0))
	var bay := (float(w[3]) - float(w[2])) / bays
	var face := x - signf(x) * thick * 0.5
	for k in bays:
		var z := float(w[2]) + (k + 0.5) * bay
		var top := lerpf(w[4], w[5], (k + 0.5) / bays)
		var foot := minf(_h(face, z - bay * 0.5), _h(face, z + bay * 0.5)) - 0.6
		_box(STONE, Transform3D(Basis(), Vector3(x, (top + foot) * 0.5, z)), Vector3(thick, top - foot, bay), true)
		_box(DARK_STONE, Transform3D(Basis(), Vector3(x, top + 0.09, z)), Vector3(thick + 0.24, 0.18, bay + 0.06), false)
	for e in 2:
		var z := float(w[2]) + 0.45 if e == 0 else float(w[3]) - 0.45
		var top := float(w[4 + e]) + 0.55
		var foot := _h(face, z) - 0.6
		_box(STONE, Transform3D(Basis(), Vector3(x, (top + foot) * 0.5, z)), Vector3(thick + 0.2, top - foot, 0.9), true)
		_box(DARK_STONE, Transform3D(Basis(), Vector3(x, top + 0.1, z)), Vector3(thick + 0.45, 0.2, 1.15), false)


func _props() -> void:
	for p: Array in L.PROPS:
		_place(PROP_SCENES.get(p[0], ""), Vector3(p[1], _h(p[1], p[2]), p[2]), p[3])
	for t: Array in L.TENTS:
		_place(PROP_SCENES.tent, Vector3(t[0], _h(t[0], t[1]), t[1]), t[2])


func _place(path: String, pos: Vector3, yaw_deg: float) -> void:
	if path == "" or not ResourceLoader.exists(path):
		return
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	inst.position = pos
	inst.rotation.y = deg_to_rad(yaw_deg)
	add_child(inst)


## Round, soft puffs (the yards' chimneys use it too).
static var _smoke_mat: StandardMaterial3D
static func soft_smoke() -> StandardMaterial3D:
	if _smoke_mat == null:
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.2, 0.2, 0.195, 0.34)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		var t := GradientTexture2D.new()
		t.width = 64
		t.height = 64
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.98, 0.5)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.add_point(0.45, Color(1, 1, 1, 0.55))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
		t.gradient = g
		m.albedo_texture = t
		_smoke_mat = m
	return _smoke_mat


func _smoke() -> void:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.22, 0.21, 0.2, 0.35)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = soft_smoke().albedo_texture   # round puffs, not squares
	for s: Vector3 in L.SMOKE:
		var parts := GPUParticles3D.new()
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0.25, 1, 0)
		pm.spread = 12.0
		pm.initial_velocity_min = 2.0
		pm.initial_velocity_max = 3.5
		pm.gravity = Vector3(0.6, 0.4, 0)
		pm.scale_min = 3.0
		pm.scale_max = 6.0
		var curve := CurveTexture.new()
		var c := Curve.new()
		c.add_point(Vector2(0, 0.4))
		c.add_point(Vector2(1, 1.6))
		curve.curve = c
		pm.scale_curve = curve
		var ramp := GradientTexture1D.new()
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.0))
		g.add_point(0.15, Color(1, 1, 1, 0.8))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
		ramp.gradient = g
		pm.color_ramp = ramp
		parts.process_material = pm
		var quad := QuadMesh.new()
		quad.material = mat
		parts.draw_pass_1 = quad
		parts.amount = 40
		parts.lifetime = 14.0
		parts.visibility_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 90, 60))
		parts.position = Vector3(s.x, s.z if s.z > 0.0 else _h(s.x, s.y), s.y)
		add_child(parts)


## Ladders of the layout (LADDERS): [name, foot, height (NAN = up to the ground above, plus 0.2),
## top exit (relative to the foot; a NAN y = the ladder's height)].
func _ladders() -> void:
	for l: Array in _list("LADDERS"):
		var lad := Ladder.new()
		lad.name = l[0]
		var foot: Vector3 = l[1]
		var height: float = l[2]
		lad.height = (_h(foot.x, foot.z) - foot.y + 0.2) if is_nan(height) else height
		lad.position = foot
		var ex: Vector3 = l[3]
		lad.top_exit = Vector3(ex.x, lad.height if is_nan(ex.y) else ex.y, ex.z)
		add_child(lad)


const SewerSlime := preload("res://game/world/sewer_slime.gd")
## The one material of all the sewer water, and where slime pours into it (CastleDressing adds those).
var _sewer_water: ShaderMaterial
var _inflows := PackedVector2Array()


## Slime lands in the water at `at` (x, z): the water shows a green plume and rings there.
func add_inflow(at: Vector2) -> void:
	if _sewer_water == null or _inflows.size() >= 24:
		return
	_inflows.append(at)
	_sewer_water.set_shader_parameter("inflows", _inflows)
	_sewer_water.set_shader_parameter("inflow_count", _inflows.size())


## Sewer water (WATERS): [name, centre of the surface, size x z]. The rects meet edge to edge.
func _water() -> void:
	_sewer_water = SewerSlime.water_material()
	for w: Array in _list("WATERS"):
		var mi := MeshInstance3D.new()
		mi.name = w[0]
		var pm := PlaneMesh.new()
		pm.size = w[2]
		mi.mesh = pm
		mi.material_override = _sewer_water
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = w[1]
		add_child(mi)


# ---- mesh helpers ------------------------------------------------------------------

var _dark: StandardMaterial3D
var _rope_mat: StandardMaterial3D


func _dark_mat() -> StandardMaterial3D:
	if _dark == null:
		_dark = StandardMaterial3D.new()
		_dark.albedo_color = Color(0.01, 0.01, 0.01)
	return _dark


func _rope() -> StandardMaterial3D:
	if _rope_mat == null:
		_rope_mat = StandardMaterial3D.new()
		_rope_mat.albedo_color = Color(0.36, 0.3, 0.2)
	return _rope_mat


## The batch for a material in the district of `at`: one mesh per material per 60 m grid
## cell, and a separate set for the underground rooms and tunnels (see `_ug`).
func _st(mat: Material, at: Vector3) -> SurfaceTool:
	var key := "%s%d_%d" % ["ug_" if _ug else "", floori(at.x / DISTRICT), floori(at.z / DISTRICT)]
	if not _batches.has(key):
		_batches[key] = {}
	var d: Dictionary = _batches[key]
	if not d.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		d[mat] = st
	return d[mat]


## A triangle seen from the side where a, b, c run counter-clockwise: the normal points that way.
## Godot draws the CLOCKWISE side, so the vertices go in as a, c, b.
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(c)
	st.set_normal(n)
	st.add_vertex(b)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(st, a, b, c)
	_tri(st, a, c, d)


func _box(mat: Material, xf: Transform3D, size: Vector3, collide: bool) -> void:
	if _unseen:
		if collide:
			_collision_box(xf, size)
		return
	var st := _st(mat, xf.origin)
	var h := size * 0.5
	var c := [
		xf * Vector3(-h.x, -h.y, -h.z), xf * Vector3(h.x, -h.y, -h.z), xf * Vector3(h.x, h.y, -h.z), xf * Vector3(-h.x, h.y, -h.z),
		xf * Vector3(-h.x, -h.y, h.z), xf * Vector3(h.x, -h.y, h.z), xf * Vector3(h.x, h.y, h.z), xf * Vector3(-h.x, h.y, h.z),
	]
	_quad(st, c[4], c[5], c[6], c[7])
	_quad(st, c[1], c[0], c[3], c[2])
	_quad(st, c[5], c[1], c[2], c[6])
	_quad(st, c[0], c[4], c[7], c[3])
	_quad(st, c[7], c[6], c[2], c[3])
	_quad(st, c[0], c[1], c[5], c[4])
	if collide:
		_collision_box(xf, size)


## A piece of the craftsman's kit (oak_craft.gd), its foot at xf.
func _craft(what: String, builder: Callable, args: Array, xf: Transform3D, far := 90.0) -> void:
	if not _unseen:
		add_child(CRAFT.node(CRAFT.made(what, builder, args), xf, far))


func _collision_box(xf: Transform3D, size: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.transform = xf
	_body.add_child(cs)
	return cs


## The upright side of a round tower (or `share` of the way round it), its stones laid round it and its light smooth.
static func _round_side(st: SurfaceTool, foot: Vector3, r: float, h: float, segs: int, share := 1.0, r_top := -1.0) -> void:
	# A whole number of tiles (castle_stone.gdshader, 8 m) goes round a big tower, so the stones meet behind it.
	var round_ := TAU * r
	if round_ > 14.0:
		round_ = roundf(round_ / 8.0) * 8.0
	for i in segs:
		var f0 := share * i / segs
		var f1 := share * (i + 1) / segs
		var d0 := Vector3(cos(TAU * f0), 0, sin(TAU * f0))
		var d1 := Vector3(cos(TAU * f1), 0, sin(TAU * f1))
		var up := Vector3.UP * h
		for v: Array in [[d1, f1, 0.0], [d0, f0, 1.0], [d0, f0, 0.0], [d1, f1, 0.0], [d1, f1, 1.0], [d0, f0, 1.0]]:
			st.set_normal(v[0])
			st.set_uv(Vector2(-float(v[1]) * round_, 0))
			st.add_vertex(foot + (v[0] as Vector3) * (r_top if r_top > 0.0 and v[2] > 0.5 else r) + up * float(v[2]))


## A stepped stone bracket under a projecting course: `at` on the wall's face at the course's underside, basis.z outward.
func _corbel(basis: Basis, at: Vector3) -> void:
	for k in 3:
		var out: float = [0.4, 0.28, 0.15][k]
		_box(TRIM, Transform3D(basis, at + basis.z * (out * 0.5 - 0.02) - Vector3.UP * (0.15 + 0.3 * k)), Vector3(0.36, 0.3, out + 0.04), false)


## Dressed blocks up the four corners of a square tower, long and short by turns. `half`: its half width and depth.
func _quoins(basis: Basis, c: Vector3, half: Vector2, y0: float, y1: float) -> void:
	var n := int((y1 - y0) / 0.5)
	var h := (y1 - y0) / maxi(n, 1)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for k in n:
				var long := (k + (1 if sx * sz > 0.0 else 0)) % 2 == 0
				var lx := 0.74 if long else 0.42
				var lz := 0.42 if long else 0.74
				var at := basis.x * sx * (half.x + 0.05 - lx * 0.5) + basis.z * sz * (half.y + 0.05 - lz * 0.5)
				_box(TRIM, Transform3D(basis, Vector3(c.x, y0 + h * (k + 0.5), c.z) + at), Vector3(lx, h - 0.03, lz), false)


func _cylinder(mat: Material, foot: Vector3, r: float, h: float, segs: int, collide: bool) -> void:
	var round_mat: Material = ROUND.get(mat)
	if round_mat and not _unseen:
		var rst := _st(round_mat, foot)
		_round_side(rst, foot, r, h, segs)
		rst.set_uv(Vector2.ZERO)
		for i in segs:
			var a0 := TAU * i / segs
			var a1 := TAU * (i + 1) / segs
			_tri(rst, foot + Vector3.UP * h, foot + Vector3(cos(a1) * r, h, sin(a1) * r), foot + Vector3(cos(a0) * r, h, sin(a0) * r))
	var st := _st(mat, foot) if not round_mat else null
	for i in (0 if _unseen or round_mat else segs):
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var p0 := Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, 0, sin(a1) * r)
		_quad(st, foot + p1, foot + p0, foot + p0 + Vector3.UP * h, foot + p1 + Vector3.UP * h)
		_tri(st, foot + Vector3.UP * h, foot + p1 + Vector3.UP * h, foot + p0 + Vector3.UP * h)
	if collide:
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = r
		cyl.height = h
		cs.shape = cyl
		cs.position = foot + Vector3.UP * h * 0.5
		_body.add_child(cs)


func _cone(mat: Material, foot: Vector3, r: float, h: float, segs: int) -> void:
	var st := _st(mat, foot)
	var tip := foot + Vector3.UP * h
	var off := PI / 4.0 if segs == 4 else 0.0
	for i in segs:
		var a0 := TAU * i / segs + off
		var a1 := TAU * (i + 1) / segs + off
		_tri(st, foot + Vector3(cos(a1) * r, 0, sin(a1) * r), foot + Vector3(cos(a0) * r, 0, sin(a0) * r), tip)


func _roof(mat: Material, basis: Basis, eave_center: Vector3, w: float, d: float, rise: float, along_x: bool) -> void:
	if mat == SLATE:
		_slate_roof(basis, eave_center, w, d, rise, along_x)
		return
	var st := _st(mat, eave_center)
	var ax := basis.x
	var az := basis.z
	if along_x:
		# A quarter turn, not a swap: a mirrored roof would be drawn inside out.
		var t := ax
		ax = az
		az = -t
		var tw := w
		w = d
		d = tw
	var hw := w * 0.5
	var hd := d * 0.5
	var e := eave_center
	var r0 := e + Vector3.UP * rise - az * hd
	var r1 := e + Vector3.UP * rise + az * hd
	var a0 := e - ax * hw - az * hd
	var a1 := e - ax * hw + az * hd
	var b0 := e + ax * hw - az * hd
	var b1 := e + ax * hw + az * hd
	_quad(st, a0, a1, r1, r0)
	_quad(st, b1, b0, r0, r1)
	_quad(st, r0, r1, a1, a0)
	_quad(st, r1, r0, b0, b1)
	_tri(st, a1, b1, r1)
	_tri(st, b0, a0, r0)


func _banner(basis: Basis, top_center: Vector3, w: float, h: float) -> void:
	_box(CLOTH, Transform3D(basis, top_center - Vector3.UP * h * 0.5), Vector3(w, h, 0.05), false)
	_box(RED, Transform3D(basis, top_center - Vector3.UP * h * 0.45 + basis.z * 0.03), Vector3(w * 0.22, h * 0.7, 0.05), false)
	_box(RED, Transform3D(basis, top_center - Vector3.UP * h * 0.35 + basis.z * 0.03), Vector3(w * 0.7, h * 0.12, 0.05), false)


## A roof of stone slates over a hall: a hand's thickness of them at eaves and verge, boards underneath, a row of ridge
## stones, and the wall's own rubble in the gables.
func _slate_roof(basis: Basis, e: Vector3, w: float, d: float, rise: float, along_x: bool) -> void:
	var ax := basis.x
	var az := basis.z
	var inset := 0.2
	if along_x:
		ax = basis.z
		az = -basis.x
		var tw := w
		w = d
		d = tw
		inset = 0.3
	var hw := w * 0.5
	var hd := d * 0.5
	var lift := Vector3.UP * 0.16
	var st := _st(SLATE, e)
	var under := _st(PLANK, e)
	var edge := _st(TRIM_DARK, e)
	var gable := _st(STONE, e)
	var ridge := e + Vector3.UP * rise
	for s: float in [-1.0, 1.0]:
		var a := e + ax * hw * s - az * hd
		var b := e + ax * hw * s + az * hd
		var r0 := ridge - az * hd
		var r1 := ridge + az * hd
		var up := (ax * s * rise + Vector3.UP * hw).normalized()
		_kqf(st, a + lift, b + lift, r1 + lift, r0 + lift, up)
		_kqf(under, a, b, r1, r0, -up)
		_kqf(edge, a, b, b + lift, a + lift, ax * s)
		_kqf(edge, a, r0, r0 + lift, a + lift, -az)
		_kqf(edge, b, r1, r1 + lift, b + lift, az)
	for s: float in [-1.0, 1.0]:
		var o := az * (hd - inset) * s
		_ktri(gable, e - ax * hw + o, e + ax * hw + o, ridge + o, az * s)
	var n := maxi(1, int(d / 0.62))
	var b_ := Basis(ax, Vector3.UP, ax.cross(Vector3.UP))
	for k in n:
		var at := ridge + lift + az * (-hd + d * (k + 0.5) / n) + Vector3.UP * (0.03 + 0.02 * float((k * 7) % 3))
		_box(TRIM_DARK, Transform3D(b_, at), Vector3(0.42, 0.2, d / n - 0.025), false)


## An arrow slit: a dark gap between long and short dressed blocks under a lintel. basis.z points out of the wall, `at`
## is the middle of the slit on the wall's face. With `cross`, a crossbowman's sight gap goes across it.
func _slit(basis: Basis, at: Vector3, h: float, cross: bool) -> void:
	var put := func(mat: Material, x: float, y: float, z: float, size: Vector3) -> void:
		_box(mat, Transform3D(basis, at + basis.x * x + basis.y * y + basis.z * z), size, false)
	put.call(_dark_mat(), 0.0, 0.0, 0.0, Vector3(0.24, h, 0.04))
	put.call(TRIM, 0.0, h * 0.5 + 0.15, 0.03, Vector3(0.86, 0.3, 0.2))
	put.call(TRIM, 0.0, -h * 0.5 - 0.11, 0.04, Vector3(0.74, 0.22, 0.24))
	var runs: Array = [[-h * 0.5, h * 0.5]]
	if cross:
		runs = [[-h * 0.5, 0.12], [0.24, h * 0.5]]
		put.call(_dark_mat(), 0.0, 0.18, 0.0, Vector3(0.66, 0.2, 0.05))
	var k := 0
	for run: Array in runs:
		var n := maxi(1, roundi((float(run[1]) - float(run[0])) / 0.36))
		var step := (float(run[1]) - float(run[0])) / n
		for i in n:
			for s: float in [-1.0, 1.0]:
				var wide := 0.34 if (k + (1 if s > 0.0 else 0)) % 2 == 0 else 0.22
				put.call(TRIM, s * (0.065 + wide * 0.5), float(run[0]) + step * (i + 0.5), 0.02 + 0.006 * float((k * 5) % 3), Vector3(wide, step - 0.018, 0.18))
			k += 1


## A round-headed window on a face `f` (_kface), its sill at (a, v0): leaded glass and iron bars set back behind a ring of
## separate dressed blocks, long and short up the sides and wedge-shaped round the head, over a sill. Drawn only.
func _window(f: Dictionary, a: float, v0: float, w: float, h: float, pane := GLASS) -> void:
	var n: Vector3 = f.n
	var hw := w * 0.5
	var spring := h - hw
	var c0 := _kw(f, a, v0, Vector2(0, h * 0.5), 0.0)
	var pts := _kout(w, h, "round", 0.0)
	var glass := _st(pane, c0)
	for i in pts.size() - 1:
		_ktri(glass, _kw(f, a, v0, Vector2.ZERO, 0.02), _kw(f, a, v0, pts[i], 0.02), _kw(f, a, v0, pts[i + 1], 0.02), n)
	# The blocks: each a run of (inner, outer) points round the opening.
	var blocks: Array = []
	var nj := maxi(2, roundi(spring / 0.34))
	for k in nj:
		for s: float in [-1.0, 1.0]:
			var out := 0.30 if (k + (1 if s > 0.0 else 0)) % 2 == 0 else 0.18
			var y0 := spring * k / nj + 0.008
			var y1 := spring * (k + 1) / nj - 0.008
			blocks.append([[Vector2(s * hw, y0), Vector2(s * (hw + out), y0)], [Vector2(s * hw, y1), Vector2(s * (hw + out), y1)]])
	for k in 7:
		var bl: Array = []
		for j in 3:
			var th := PI * (float(k) + 0.03 + 0.47 * j) / 7.0
			var d := Vector2(cos(th), sin(th))
			bl.append([Vector2(0, spring) + d * hw, Vector2(0, spring) + d * (hw + (0.32 if k == 3 else 0.25))])
		blocks.append(bl)
	var st := _st(TRIM, c0)
	var joint := _st(TRIM_DARK, c0)
	var back := -0.1
	for bi in blocks.size():
		var bl: Array = blocks[bi]
		var dd := 0.13 + 0.008 * float((bi * 5) % 4)
		var mid: Vector2 = (bl[0][0] + bl[-1][1]) * 0.5
		for j in bl.size() - 1:
			var i0: Vector2 = bl[j][0]
			var i1: Vector2 = bl[j + 1][0]
			var o0: Vector2 = bl[j][1]
			var o1: Vector2 = bl[j + 1][1]
			var out_w := _kw(f, a, v0, (o0 + o1) * 0.5, 0.0) - _kw(f, a, v0, (i0 + i1) * 0.5, 0.0)
			_kqf(st, _kw(f, a, v0, i0, dd), _kw(f, a, v0, i1, dd), _kw(f, a, v0, o1, dd), _kw(f, a, v0, o0, dd), n)
			_kqf(st, _kw(f, a, v0, o0, back), _kw(f, a, v0, o1, back), _kw(f, a, v0, o1, dd), _kw(f, a, v0, o0, dd), out_w)
			_kqf(st, _kw(f, a, v0, i0, 0.0), _kw(f, a, v0, i1, 0.0), _kw(f, a, v0, i1, dd), _kw(f, a, v0, i0, dd), -out_w)
			_kqf(joint, _kw(f, a, v0, i0 + (i0 - i1) * 0.06, 0.1), _kw(f, a, v0, i1 + (i1 - i0) * 0.06, 0.1), _kw(f, a, v0, o1 + (o1 - o0) * 0.06, 0.1), _kw(f, a, v0, o0 + (o0 - o1) * 0.06, 0.1), n)
		for e: Array in [bl[0], bl[-1]]:
			var off: Vector2 = (e[0] + e[1]) * 0.5 - mid
			_kqf(st, _kw(f, a, v0, e[0], 0.0), _kw(f, a, v0, e[1], 0.0), _kw(f, a, v0, e[1], dd), _kw(f, a, v0, e[0], dd), _kw(f, a, v0, off, 0.0) - _kw(f, a, v0, Vector2.ZERO, 0.0))
	_fbox(TRIM, f, a, v0 - 0.1, 0.06, w + 0.62, 0.2, 0.36)
	# Iron: one stanchion and saddle bars let into the stone.
	_fbox(IRON, f, a, v0 + h * 0.5, 0.06, 0.03, h, 0.03)
	var nb := maxi(1, int(spring / 0.55))
	for k in nb:
		_fbox(IRON, f, a, v0 + spring * (k + 1.0) / (nb + 0.5), 0.07, w, 0.03, 0.025)


func _commit() -> void:
	for key: String in _batches:
		var d: Dictionary = _batches[key]
		var under := key.begins_with("ug_")
		for mat: Material in d:
			var st: SurfaceTool = d[mat]
			var mi := MeshInstance3D.new()
			mi.name = "District_" + key
			mi.mesh = st.commit()
			mi.material_override = mat
			add_child(mi)
			if under:
				mi.add_to_group(UG_GROUP, true)  # persistent: kept in the baked copy (_save_baked)
				_ug_nodes.append(mi)
	_batches.clear()
