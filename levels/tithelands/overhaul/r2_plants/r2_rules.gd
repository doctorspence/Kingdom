extends RefCounted
## Round 2 placement rules for env-B (hedges, crops, bushes): the cheap per-point version of keep_out.gd's
## rules (read from the scene through KeepOut.context), plus the round-1 props already standing, so plants
## never sit on a lane, a spawn, the first-view corridor, the camp rings, a marker, a gate, a building or a prop.

const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")

var terrain: ZoneTerrain
var ctx: Dictionary
var props: Array = []  # Rect2 footprints of round-1 dressing nodes
var fields: Array = []
var drops := {}


func _init(zone: Node3D, t: ZoneTerrain) -> void:
	terrain = t
	ctx = KeepOut.context(zone, t)
	if terrain.land and terrain.land.get("fields") != null:
		fields = terrain.land.fields
	for nn in ["OverhaulDressing", "Dressing", "StoryProps"]:
		var d := zone.get_node_or_null(nn)
		if d == null:
			continue
		for c in d.get_children():
			var n3 := c as Node3D
			if n3 == null or n3 is MultiMeshInstance3D or n3 is Decal or n3.has_meta("ov_skip"):
				continue
			var box := KeepOut.world_box(n3)
			if box.size == Vector3.ZERO or box.size.y < 0.25:
				continue
			props.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))


## "" when point p (radius r, height tall) is fine to plant; otherwise a short reason. lane_min: smallest
## distance from a road centre line (PlantScatter uses 3.5 for plants).
func why(p: Vector2, r: float, tall: float, lane_min := 3.5, building_margin := 0.6) -> String:
	for s in ctx.spawns:
		if (s as Vector2).distance_to(p) < 3.0 + r:
			return "spawn"
	var corridor := Rect2(-5.0, 96.0, 10.0, 30.0).grow(r)
	if corridor.has_point(p):
		return "corridor"
	if tall > 1.4 and Rect2(5.0, 100.0, 3.0, 24.0).grow(r).has_point(p):
		return "corridor2"
	var rd := terrain._distance_to_lines(terrain.roads, p)
	var rk := terrain._distance_to_lines(terrain.tracks, p)
	if rd < lane_min + r * 0.5:
		return "road"
	if tall > 1.5 and p.y < 96.0 and p.y > -45.0:
		if terrain._distance_to_lines([terrain.roads[0]] as Array[PackedVector2Array], p) < 4.5 + r * 0.5:
			return "flythrough"
	if rk < 2.6 + r * 0.6:
		return "track"
	for s in ctx.shrines:
		if (s as Vector2).distance_to(p) < 3.5 + r:
			return "shrine"
	for s in ctx.vendors:
		if (s as Vector2).distance_to(p) < 3.5 + r:
			return "vendor"
	for s in ctx.signs:
		if (s as Vector2).distance_to(p) < 1.6 + r:
			return "sign"
	for s in ctx.enemies:
		if (s as Vector2).distance_to(p) < 5.2 + r * 0.7:
			return "enemy"
	for g in ctx.gates:
		if (g as Vector2).distance_to(p) < 3.0 + r:
			return "gate"
	var hd := p.distance_to(KeepOut.HEARTH)
	if hd < 15.0 + r:
		return "camp"
	if hd < 27.0:
		var rel := p - KeepOut.HEARTH
		var ang := fposmod(rad_to_deg(atan2(rel.y, rel.x)), 360.0)
		if ang > 150.0 and ang < 210.0:
			return "campgate"
	if p.distance_to(KeepOut.BANNER) < 3.0 + r:
		return "banner"
	for b in ctx.buildings:
		if KeepOut._in_building(b, p, -(r + building_margin)):
			return "building"
	for rc: Rect2 in props:
		if rc.grow(r * 0.7 + 0.15).has_point(p):
			return "prop"
	return ""


## Inside any plough or pasture field (the polygon itself).
func in_any_field(p: Vector2) -> bool:
	for f in fields:
		if Geometry2D.is_point_in_polygon(p, f.poly):
			return true
	return false


func note(reason: String) -> void:
	drops[reason] = int(drops.get(reason, 0)) + 1
