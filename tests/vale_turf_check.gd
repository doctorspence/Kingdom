extends Node
## Does the filler grass in Blackthorn Vale still fit the valley? It reads a ready-made map of the ground (vale_turf.res),
## so this fails when the roads, buildings, shrines or water moved and tools/build_vale.gd wasn't run again.
##   Godot_console --headless --path . --script res://tests/run.gd -- vale_turf_check

const ZONE := preload("res://levels/witch_hunter/witch_hunter_zone.gd")
var _bad := 0
var _ground: Image
var _cell := 1.0


func _ready() -> void:
	var zone := ZONE.new()
	var g := zone.turf_ground()
	_check(not g.is_empty(), "the map of the ground is there")
	if not g.is_empty():
		_ground = g.ground
		_cell = g.cell
		var n: int = g.n
		_check(_ground.get_size() == Vector2i(n, n) and g.heights.get_size() == Vector2i(n, n) and g.litter.get_size() == Vector2i(n, n), "every map has one point for each point of the ground")
		var worst := 0.0
		for k in 200:
			var c := Vector2i(randi_range(0, n - 1), randi_range(0, n - 1))
			worst = maxf(worst, absf(g.heights.get_pixelv(c).r - zone.height_at(c.x * _cell - 180.0, c.y * _cell - 180.0)))
		_check(worst < 0.02, "it stands on the ground (%.3f m off at most)" % worst)
		var grown := 0
		var wet := 0
		var under := 0
		for y in range(2, n - 2, 5):
			for x in range(2, n - 2, 5):
				grown += int(_ground.get_pixel(x, y).r > 0.5)
				if zone.height_at(x * _cell - 180.0, y * _cell - 180.0) < zone.water_level() - 0.3:
					under += 1
					wet += int(_ground.get_pixel(x, y).r > 0.2)
		var share := float(grown) / (101 * 101)
		_check(share > 0.4 and share < 0.85, "most of the valley is green (%d%%)" % roundi(share * 100.0))
		_check(under > 100 and wet == 0, "none under water (%d of %d points)" % [wet, under])
		var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ZONE.DIR + "layout.json"))
		for kind: String in ["main", "path"]:
			var on := 0
			var all := 0
			for road: Dictionary in layout.roads:
				if road.kind == kind:
					for p: Array in road.points:
						all += 1
						on += int(_grass(p[0], p[1]) > 0.3)
			_check(all > 100 and on < all * 0.05, "none on the %s roads (%d of %d points)" % [kind, on, all])
		for s: Dictionary in layout.shrines:
			_check(_grass(s.x, s.y) < 0.05, "none at the foot of the %s" % s.title)
		var whole := (load("res://levels/witch_hunter/vale_scenery.scn") as PackedScene).instantiate()
		var floors: Array = whole.get_meta(&"no_grass", [])
		whole.free()
		var inside := 0
		for k: Array in floors:
			var mid := (k[0] as Transform3D).affine_inverse() * Vector3.ZERO
			inside += int(_grass(mid.x + 180.0, 180.0 - mid.z) > 0.05)
		_check(floors.size() > 50 and inside == 0, "none on the floors of the buildings (%d of %d)" % [inside, floors.size()])
	zone.free()
	print("vale_turf_check: %s" % ("PASS" if _bad == 0 else "FAIL (%d problems)" % _bad))
	get_tree().quit(0 if _bad == 0 else 1)


## How grassy the map says a point is (map metres), 0..1.
func _grass(x: float, y: float) -> float:
	return _ground.get_pixelv(Vector2i(roundi(x / _cell), roundi((360.0 - y) / _cell)).clampi(0, _ground.get_width() - 1)).r


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "BAD ", what])
	_bad += int(not ok)
