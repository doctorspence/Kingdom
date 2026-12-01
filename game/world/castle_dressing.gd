class_name CastleDressing
extends Node3D
## The dressing of Highcrown Keep: the furniture of its halls (tables, throne, carpet, chandeliers,
## banners, pews, candles, altar, bunks, stalls, stores), what its underground rooms hold (tombs,
## shelves of black stone, cages, caskets), the wall torches and sconces, and the lights.
## CastleWorks (game/world/castle_works.gd) builds the structure; this node reads the same layout
## after it (it asks CastleWorks where the stairwells and doorways are) and merges its meshes per
## material and per 60 m district, like CastleWorks does. Underground pieces join the group
## CastleWorks.UG_GROUP, so CastleWorks hides them while the camera is above ground.
## Colours and light values: levels/highcrown/highcrown_dressing.gd.

@export var layout: Script
@export var terrain: ZoneTerrain
@export var works: Node3D

const D := preload("res://levels/highcrown/highcrown_dressing.gd")
const STONE := preload("res://assets/castle/materials/ashlar.tres")
const DARK_STONE := preload("res://assets/castle/materials/ashlar_dark.tres")
const FLAG := preload("res://assets/castle/materials/flagstone.tres")
const IRON := preload("res://levels/common/materials/iron.tres")
const WOOD := preload("res://levels/common/materials/dark_wood.tres")
const PLANK := preload("res://levels/common/materials/wood.tres")
const CLOTH := preload("res://levels/common/materials/cloth_white.tres")
const RED := preload("res://levels/common/materials/cloth_red.tres")
const CANVAS := preload("res://levels/common/materials/canvas.tres")
const MARBLE := preload("res://assets/castle/materials/marble.tres")
const TILE := preload("res://assets/castle/materials/tile.tres")
const HERRING := preload("res://assets/castle/materials/herringbone.tres")
const RUG_RED := preload("res://assets/castle/materials/rug_red.tres")
const RUG_BLUE := preload("res://assets/castle/materials/rug_blue.tres")
const MOSAIC := preload("res://assets/castle/materials/mosaic.tres")
const DISTRICT := 60.0
## Rooms whose furniture is built by their own function below (stage E1), not by the generic extras.
const DEDICATED := ["GreatHall", "NobleWing", "Commandery"]

var L: Script
var _lanes: Array = []      # the walk lines the room being dressed keeps clear (see highcrown_dressing.gd)
var _skipped := 0
var _glass_mats := {}
var _batches := {}
var _body: StaticBody3D
var _ug := false
var _bs_mat: StandardMaterial3D
var _gold_mat: StandardMaterial3D
var _flame: StandardMaterial3D


func _ready() -> void:
	if layout == null or terrain == null or works == null:
		return
	L = layout
	_body = StaticBody3D.new()
	_body.name = "Collision"
	add_child(_body)
	for h: Array in L.HALLS:
		_hall_dressing(h)
		match String(h[0]):
			"GreatHall":
				_great_hall(h)
			"NobleWing":
				_noble_wing(h)
			"Commandery":
				_commandery(h)
	_keep_dressing()
	_spire_stair_and_towers()
	_noble_tower()
	_armoury_tower()
	_ug = true
	for r: Array in L.ROOMS:
		_room_dressing_and_sconces(r)
	for t: Array in L.TUNNELS:
		_tunnel_torches(t[1], t[2], t[3])
		_tunnel_dressing(t)
	_ug = false
	_braziers()
	_commit()
	if _skipped > 0:
		print("CastleDressing: %d props left out to keep the walk lines clear" % _skipped)
	# Lights fade out with distance (there are hundreds), and never cast shadows.
	for c in get_children():
		var l := c as OmniLight3D
		if l:
			l.distance_fade_enabled = true
			l.distance_fade_begin = 38.0
			l.distance_fade_length = 12.0
			l.shadow_enabled = false


func _h(x: float, z: float) -> float:
	return terrain.height_at(x, z)


# ---- halls: furniture and warm light ------------------------------------------------------

func _hall_dressing(h: Array) -> void:
	var c := Vector2(h[1], h[2])
	var w: float = h[4]
	var d: float = h[5]
	var hh: float = h[6]
	var doors: Array = h[7]
	var extras: Array = h[8]
	var floor_y := _h(c.x, c.y)
	var basis := Basis()
	var open := extras.has("open")
	var door_pts: Array = works._door_points(c, w, d, doors)
	var dedicated := DEDICATED.has(h[0])
	for e: String in extras:
		if dedicated and e in ["tables", "throne", "carpet", "chandeliers", "banners"]:
			continue   # built by the room's own function (_great_hall)
		match e:
			"tables":
				for sx: float in [-1.0, 1.0]:
					var at := Vector3(c.x + sx * w * 0.13, floor_y + 0.45, c.y + d * 0.05)
					_box(PLANK, Transform3D(basis, at), Vector3(1.4, 0.12, d * 0.5), true)
					_box(WOOD, Transform3D(basis, at - Vector3(0, 0.25, 0)), Vector3(1.0, 0.5, d * 0.48), false)
			"throne":
				# A stepped dais at the far (north) end, a high-backed throne, the Order's banner behind.
				for k in 3:
					_box(FLAG, Transform3D(basis, Vector3(c.x, floor_y + 0.2 + k * 0.4, c.y - d * 0.5 + 4.5 - k * 0.8)), Vector3(12.0 - k * 2.0, 0.4, 6.0 - k * 1.6), true)
				var th := Vector3(c.x, floor_y + 1.2, c.y - d * 0.5 + 2.6)
				_box(WOOD, Transform3D(basis, th + Vector3(0, 0.3, 0)), Vector3(1.6, 0.6, 1.2), true)
				_box(WOOD, Transform3D(basis, th + Vector3(0, 1.9, -0.5)), Vector3(1.6, 3.2, 0.25), false)
				_box(RED, Transform3D(basis, th + Vector3(0, 0.62, 0.05)), Vector3(1.3, 0.06, 1.0), false)
				_banner(basis, Vector3(c.x, floor_y + hh - 1.0, c.y - d * 0.5 + 0.62), 5.0, 12.0)
			"carpet":
				_box(RED, Transform3D(basis, Vector3(c.x, floor_y + 0.18, c.y + 2.0)), Vector3(3.0, 0.03, d - 10.0), false)
				_box(_gold(), Transform3D(basis, Vector3(c.x - 1.4, floor_y + 0.19, c.y + 2.0)), Vector3(0.12, 0.03, d - 10.0), false)
				_box(_gold(), Transform3D(basis, Vector3(c.x + 1.4, floor_y + 0.19, c.y + 2.0)), Vector3(0.12, 0.03, d - 10.0), false)
			"chandeliers":
				for k in 3:
					var at := Vector3(c.x, floor_y + hh - 4.0, c.y + lerpf(-d * 0.3, d * 0.3, k / 2.0))
					_box(IRON, Transform3D(Basis(), at + Vector3(0, 2.0, 0)), Vector3(0.06, 4.0, 0.06), false)
					for a in 8:
						var ang := TAU * a / 8.0
						var p := at + Vector3(cos(ang) * 1.6, 0, sin(ang) * 1.6)
						_box(IRON, Transform3D(Basis(Vector3.UP, -ang), (at + p) * 0.5), Vector3(0.06, 0.06, 1.6), false)
						_box(_flame_mat(), Transform3D(Basis(), p + Vector3(0, 0.2, 0)), Vector3(0.08, 0.22, 0.08), false)
			"banners":
				for sx: float in [-1.0, 1.0]:
					for k in int(d / 9.0):
						var z := lerpf(-d * 0.35, d * 0.35, float(k) / maxf(int(d / 9.0) - 1, 1))
						var bh := minf(8.0, hh - 3.5)   # never longer than the wall is high
						_banner(Basis(Vector3.UP, -sx * PI * 0.5), Vector3(c.x + sx * (w * 0.5 - 0.55), floor_y + hh - 1.5, c.y + z), 2.2, bh)
			"pews":
				for k in int(d / 2.4) - 3:
					if works._in_well(c.x, c.y + d * 0.5 - 3.0 - k * 2.4, 1.8, floor_y - 0.5):
						continue  # the crypt stair goes down here
					for sx: float in [-1.0, 1.0]:
						# Rows either side of a wide middle aisle, out of the doorways.
						var at := Vector3(c.x + sx * w * 0.27, floor_y + 0.45, c.y + d * 0.5 - 3.0 - k * 2.4)
						if works._near_any(Vector2(at.x + sx * w * 0.16, at.z), door_pts, 2.6) or works._near_any(Vector2(at.x, at.z), door_pts, 3.0):
							continue
						_box(WOOD, Transform3D(basis, at), Vector3(w * 0.32, 0.12, 0.5), true)
						_box(WOOD, Transform3D(basis, at + Vector3(0, 0.45, 0.25)), Vector3(w * 0.32, 0.8, 0.1), false)
			"candles":
				for k in 14:
					var at := Vector3(c.x + 4.0 + sin(k * 2.3) * 1.4, floor_y + 1.24, c.y - d * 0.5 + 3.0 + cos(k * 1.7) * 0.5)
					_box(CLOTH, Transform3D(Basis(), at + Vector3(0, 0.12, 0)), Vector3(0.07, 0.25, 0.07), false)
					_box(_flame_mat(), Transform3D(Basis(), at + Vector3(0, 0.3, 0)), Vector3(0.05, 0.09, 0.05), false)
			"altar":
				_box(STONE, Transform3D(basis, Vector3(c.x + 4.0, floor_y + 0.6, c.y - d * 0.5 + 3.0)), Vector3(3.0, 1.2, 1.4), true)
				_box(CLOTH, Transform3D(basis, Vector3(c.x + 4.0, floor_y + 1.22, c.y - d * 0.5 + 3.0)), Vector3(3.1, 0.04, 1.5), false)
				_box(RED, Transform3D(basis, Vector3(c.x + 4.0, floor_y + 3.6, c.y - d * 0.5 + 0.62)), Vector3(1.6, 4.5, 0.05), false)
			"bunks":
				for sx: float in [-1.0, 1.0]:
					for k in int(d / 3.0):
						var z := -d * 0.5 + 1.8 + k * 3.0
						if z > d * 0.5 - 1.5:
							break
						var bp := Vector2(c.x + sx * (w * 0.5 - 1.6), c.y + z)
						if works._near_any(bp, door_pts, 3.0):
							continue
						_box(PLANK, Transform3D(basis, Vector3(bp.x, floor_y + 0.45, bp.y)), Vector3(2.0, 0.25, 1.0), true)
			"stalls":
				for k in int(d / 4.0) + 1:
					var sz := c.y - d * 0.5 + k * 4.0
					if works._in_well(c.x + w * 0.2, sz, 1.8):
						continue  # the culvert shaft comes up here
					_box(PLANK, Transform3D(basis, Vector3(c.x + w * 0.2, floor_y + 0.7, sz)), Vector3(w * 0.5, 1.4, 0.15), true)
			"stores":
				# Crates and sacks stacked along the long walls, out of the doorways.
				for sx: float in [-1.0, 1.0]:
					for k in int(d / 3.2):
						var sp := Vector2(c.x + sx * (w * 0.5 - 1.2), c.y - d * 0.5 + 1.8 + k * 3.2)
						if sp.y > c.y + d * 0.5 - 1.4 or works._near_any(sp, door_pts, 3.0):
							continue
						var hgt := 0.9 + 0.5 * float((k + int(sx)) % 3)
						_box(PLANK, Transform3D(Basis(Vector3.UP, k * 0.3), Vector3(sp.x, floor_y + hgt * 0.5, sp.y)), Vector3(1.3, hgt, 1.3), true)
						_box(CANVAS, Transform3D(Basis(), Vector3(sp.x, floor_y + hgt + 0.2, sp.y + 0.2)), Vector3(0.8, 0.4, 0.6), false)
	# Warm light inside.
	if not open:
		for k in maxi(2, int(d / 9.0)):
			var l := OmniLight3D.new()
			l.light_color = D.HALL_LIGHT_COLOR
			l.light_energy = D.HALL_LIGHT_ENERGY
			l.omni_range = minf(w, 18.0) + 8.0
			l.position = Vector3(c.x, floor_y + minf(hh - 1.0, 5.0), c.y + lerpf(-d * 0.38, d * 0.38, (k + 0.5) / maxf(maxi(2, int(d / 9.0)), 1)))
			add_child(l)


# ---- underground rooms and tunnels ----------------------------------------------------------

## A wall torch every few metres along each tunnel piece that lies below the ground.
func _tunnel_torches(pts: Array, width: float, height: float) -> void:
	var hw := width * 0.5
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var flat := Vector2(b.x - a.x, b.z - a.z)
		var len_ := flat.length()
		if len_ < 0.01:
			continue
		var dir := flat / len_
		for k in int(len_ / 9.0) + 1:
			var at := a.lerp(b, (k + 0.5) / (int(len_ / 9.0) + 1))
			if at.y < _h(at.x, at.z) - 1.0:
				_torch(at + Vector3.UP * (height - 1.2) + Vector3(-dir.y, 0, dir.x) * (hw - 0.15), D.TORCH_COLOR, 10.0)


func _braziers() -> void:
	for p: Array in L.PROPS:
		if p[0] != "brazier":
			continue
		var l := OmniLight3D.new()
		l.light_color = D.BRAZIER_LIGHT_COLOR
		l.light_energy = D.BRAZIER_LIGHT_ENERGY
		l.omni_range = D.BRAZIER_LIGHT_RANGE
		l.position = Vector3(p[1], _h(p[1], p[2]) + 1.6, p[2])
		add_child(l)


## A wall torch: a small burning head you can see, and a warm light (no shadows: cheap).
func _torch(at: Vector3, color: Color, reach: float) -> void:
	_box(WOOD, Transform3D(Basis(), at - Vector3(0, 0.35, 0)), Vector3(0.08, 0.5, 0.08), false)
	_box(_flame_mat(), Transform3D(Basis(), at), Vector3(0.18, 0.28, 0.18), false)
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = D.TORCH_ENERGY
	l.omni_range = reach
	l.omni_attenuation = 0.8
	l.position = at + Vector3.UP * 0.2
	add_child(l)


# ---- stage E1: the Great Hall ---------------------------------------------------------------

## The Great Hall: a marble floor under a red runner, the dais and throne at the north end (the banner
## hangs below the gallery and clear of the upper door), long tables, banners on the pillars (never
## across a gallery), chandeliers, braziers, torches, and the galleries' runners.
func _great_hall(h: Array) -> void:
	var c := Vector2(h[1], h[2])
	var w: float = h[4]
	var d: float = h[5]
	var hh: float = h[6]
	var fy := _h(c.x, c.y)
	var xw := c.x - w * 0.5 + 0.5
	var xe := c.x + w * 0.5 - 0.5
	var zn := c.y - d * 0.5 + 0.5
	var zs := c.y + d * 0.5 - 0.5
	var gy := 35.0
	_lanes = D.GH_LANES
	# Floors, one layer on the next: marble, tile side aisles, a mosaic medallion, the runner and its braid.
	_overlay(MARBLE, Rect2(c.x - 10.2, zn, 20.4, zs - zn), fy + 0.03, 0.01)
	_overlay(TILE, Rect2(xe - 2.8, zn, 2.8, zs - zn), fy + 0.03, 0.01)
	_overlay(TILE, Rect2(xw, zn, 2.8, -47.0 - zn), fy + 0.03, 0.01)
	_overlay(MOSAIC, Rect2(c.x - 3.4, c.y - 3.4, 6.8, 6.8), fy + 0.03, 0.03)
	_overlay(RUG_RED, Rect2(c.x - 1.6, zn + 7.0, 3.2, zs - zn - 7.0), fy + 0.03, 0.05)
	for sx: float in [-1.0, 1.0]:
		_overlay(_gold(), Rect2(c.x + sx * 1.5 - 0.06, zn + 7.0, 0.12, zs - zn - 7.0), fy + 0.03, 0.06)
	# The dais: three solid steps, the throne, the banner behind it below the gallery.
	var step_w := [13.0, 10.6, 8.2]
	var step_d := [6.0, 4.6, 3.2]
	for k in 3:
		var sh := 0.35 * (k + 1)
		_box(MARBLE, Transform3D(Basis(), Vector3(c.x, fy + sh * 0.5, zn + float(step_d[k]) * 0.5)), Vector3(step_w[k], sh, step_d[k]), true)
	for k in 3:
		var z_in := float(step_d[k + 1]) if k < 2 else 0.4
		_overlay(RUG_RED, Rect2(c.x - 1.3, zn + z_in, 2.6, float(step_d[k]) - z_in), fy + 0.35 * (k + 1), 0.0)
	_throne(Vector3(c.x, fy + 1.05, zn + 1.9), Vector2(0, 1))
	_standard(Vector3(c.x, gy - 1.4, zn + 0.06), Vector2(0, 1), 6.0, 7.4)
	_standard(Vector3(c.x, fy + 19.7, zn + 0.06), Vector2(0, 1), 3.4, 3.6)   # above the upper door (35 to 39.2)
	for sx: float in [-1.0, 1.0]:
		_standard(Vector3(c.x + sx * 5.6, fy + 19.7, zn + 0.06), Vector2(0, 1), 2.2, 6.4)
		_brazier(Vector3(c.x + sx * 5.8, fy + 0.35, zn + 4.8), true, 2.2, 12.0)

	# Pillars: bases, gold collars, capitals, banners on the aisle faces, sconces.
	var n_p := int(d / 7.0)
	for sx: float in [-1.0, 1.0]:
		for k in n_p:
			var pz := c.y + lerpf(-d * 0.4, d * 0.4, float(k) / maxf(n_p - 1, 1))
			var px := c.x + sx * w * 0.27
			_box(DARK_STONE, Transform3D(Basis(), Vector3(px, fy + 0.3, pz)), Vector3(1.8, 0.6, 1.8), false)
			_box(DARK_STONE, Transform3D(Basis(), Vector3(px, fy + hh - 0.5, pz)), Vector3(1.9, 1.0, 1.9), false)
			_cylinder(_gold(), Vector3(px, fy + 0.6, pz), 0.74, 0.16, 10, false)
			_cylinder(_gold(), Vector3(px, fy + hh - 1.3, pz), 0.74, 0.16, 10, false)
			var face := Vector2(-sx, 0)
			if k > 0 and k < n_p - 1:
				_standard(Vector3(px - sx * 0.72, fy + 16.5, pz), face, 1.9, 7.5)
			_wall_torch(Vector3(px - sx * 0.7, fy + 3.3, pz), face, k % 2 == 1 and k < n_p - 1, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, 10.0)
	# Banners on the side walls under the galleries (they hang from 33.6, below the gallery floor at 35).
	for z: float in [-62.0, -55.0, -49.5]:
		_standard(Vector3(xw + 0.06, gy - 1.4, z), Vector2(1, 0), 2.2, 7.0)
	for z: float in [-62.0, -55.0, -48.0, -41.0, -34.0]:
		_standard(Vector3(xe - 0.06, gy - 1.4, z), Vector2(-1, 0), 2.2, 7.0)
	# Long tables and benches either side of the runner (centre 3.7 m off it), candles and plates.
	for sx: float in [-1.0, 1.0]:
		var tx := c.x + sx * 4.3
		_table(Vector2(tx, -45.0), fy, Vector2(1.3, 20.0), 0.9)
		_table(Vector2(tx - sx * 1.15, -45.0), fy, Vector2(0.45, 19.0), 0.5)
		_table(Vector2(tx + sx * 1.15, -45.0), fy, Vector2(0.45, 19.0), 0.5)
		for k in 5:
			var tz := -53.0 + k * 4.0
			_candle(Vector3(tx, fy + 0.95, tz), 0.3)
			_candle(Vector3(tx + 0.12, fy + 0.95, tz + 0.1), 0.22)
			_box(_gold(), Transform3D(Basis(), Vector3(tx, fy + 0.97, tz + 1.2)), Vector3(0.34, 0.03, 0.34), false)
			_box(_gold(), Transform3D(Basis(), Vector3(tx, fy + 0.97, tz - 1.0)), Vector3(0.34, 0.03, 0.34), false)
	# Chandeliers (rings of candles on a chain), one real light under each.
	for k in 3:
		var cz := c.y + (k - 1) * 12.4
		_chandelier(Vector3(c.x, fy + hh - 5.5, cz), 2.2, 16, fy + hh)
		_light(Vector3(c.x, fy + hh - 6.5, cz), D.HALL_LIGHT_COLOR, D.CHANDELIER_LIGHT_ENERGY, 14.0)
	# The galleries (35): a red runner on each, torches and shields on the walls above the banners.
	_overlay(RUG_RED, Rect2(xw + 0.55, zn + 0.8, 1.4, -44.8 - zn - 0.8), gy, 0.01)
	_overlay(RUG_RED, Rect2(xw + 0.55, zn + 0.8, xe - xw - 1.1, 1.4), gy, 0.01)
	_overlay(RUG_RED, Rect2(xe - 1.95, zn + 0.8, 1.4, -31.0 - zn - 0.8), gy, 0.01)
	for z: float in [-60.0, -52.0]:
		_wall_torch(Vector3(xw + 0.05, gy + 2.3, z), Vector2(1, 0), z == -52.0, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, 9.0)
		_shield(Vector3(xw + 0.05, gy + 3.9, z - 4.0), Vector2(1, 0))
	for z: float in [-62.0, -54.0, -46.0, -38.0]:
		_wall_torch(Vector3(xe - 0.05, gy + 2.3, z), Vector2(-1, 0), z == -46.0, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, 9.0)
		_shield(Vector3(xe - 0.05, gy + 3.9, z - 4.0), Vector2(-1, 0))
	for sx: float in [-1.0, 1.0]:
		_wall_torch(Vector3(c.x + sx * 8.0, gy + 2.3, zn + 0.05), Vector2(0, 1), false, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, 9.0)
	_lanes = []


# ---- stage E1: the keep (K1 to K4) ------------------------------------------------------------------

func _keep_dressing() -> void:
	var kc: Vector2 = L.KEEP
	var ks: Vector3 = L.KEEP_SIZE
	var wt: float = L.KEEP_WALL
	var inner := Rect2(kc.x - ks.x * 0.5 + wt, kc.y - ks.z * 0.5 + wt, ks.x - wt * 2.0, ks.z - wt * 2.0)
	var holes: Array = []
	for hd: Dictionary in works._keep_holes():
		holes.append([float(hd.y), (hd.rect as Rect2).grow(0.45)])
	var fl: Array = L.KEEP_FLOORS
	_keep_guardroom(inner, float(fl[0][0]), float(fl[1][0]) - 1.0)
	_keep_quarters(inner, float(fl[1][0]), float(fl[2][0]) - 1.0, holes)
	_keep_command(inner, float(fl[2][0]), float(fl[3][0]) - 1.0, holes)
	_keep_throne_hall(inner, float(fl[3][0]), float(fl[3][0]) + 18.0, holes)
	_spire_walk(inner, kc, ks)
	_lanes = []


## A floor overlay minus the stair holes of that floor.
func _overlay_holes(mat: Material, r: Rect2, y: float, lift: float, holes: Array) -> void:
	var rects: Array = [r]
	for hl: Array in holes:
		if absf(float(hl[0]) - y) < 0.1:
			rects = works._rects_minus(rects, hl[1])
	for q: Rect2 in rects:
		if q.size.x > 0.05 and q.size.y > 0.05:
			_overlay(mat, q, y, lift)


func _beams(inner: Rect2, y: float, count: int, mat: Material = WOOD) -> void:
	for k in count:
		var z := lerpf(inner.position.y + 2.5, inner.end.y - 2.5, float(k) / maxf(count - 1, 1))
		_box(mat, Transform3D(Basis(), Vector3(inner.get_center().x, y, z)), Vector3(inner.size.x, 0.6, 0.55), false)


## K1: the Keep Guardroom: the winch of the Keep Gate, weapon racks, a mess table, bunks, barrels.
func _keep_guardroom(inner: Rect2, fy: float, ceil_y: float) -> void:
	_lanes = D.KEEP_LANES[24]
	var x0 := inner.position.x
	var x1 := inner.end.x
	var z0 := inner.position.y
	var z1 := inner.end.y
	_beams(inner, ceil_y - 0.3, 5)
	_lantern(Vector3(0.0, ceil_y - 3.4, -84.5 + (6.0 if fy < 30.0 else (4.0 if fy < 40.0 else 8.0))), 3.1)
	# The winch beside the south door: a drum between two posts, a crank, a chain up to the gate.
	if _prop_ok(Vector2(5.0, z1 - 1.0), Vector2(1.3, 0.7)):
		for px: float in [3.9, 6.1]:
			_box(WOOD, Transform3D(Basis(), Vector3(px, fy + 1.4, z1 - 1.0)), Vector3(0.25, 2.8, 0.7), false)
		_box(WOOD, Transform3D(Basis(), Vector3(5.0, fy + 2.2, z1 - 1.0)), Vector3(1.9, 0.8, 0.8), false)
		_box(WOOD, Transform3D(Basis(Vector3.RIGHT, PI * 0.25), Vector3(5.0, fy + 2.2, z1 - 1.0)), Vector3(1.9, 0.8, 0.8), false)
		_box(IRON, Transform3D(Basis(), Vector3(6.5, fy + 2.2, z1 - 1.0)), Vector3(0.5, 0.1, 0.1), false)
		_box(IRON, Transform3D(Basis(), Vector3(6.7, fy + 1.8, z1 - 1.0)), Vector3(0.1, 0.8, 0.1), false)
		_box(IRON, Transform3D(Basis(), Vector3(5.0, fy + 3.2, z1 - 0.7)), Vector3(0.1, 2.0, 0.1), false)
		for px: float in [3.9, 6.1]:
			_collision_box(Transform3D(Basis(), Vector3(px, fy + 1.4, z1 - 1.0)), Vector3(0.25, 2.8, 0.7))
		_collision_box(Transform3D(Basis(), Vector3(5.0, fy + 2.2, z1 - 1.0)), Vector3(1.9, 0.8, 0.8))
	for z: float in [-91.5, -89.0, -79.5, -77.0]:
		_weapon_rack(Vector2(x1 - 0.5, z), fy, true)
	_table(Vector2(5.0, -91.0), fy, Vector2(3.2, 1.1), 0.9)
	_table(Vector2(5.0, -92.2), fy, Vector2(3.0, 0.4), 0.5)
	_table(Vector2(5.0, -89.8), fy, Vector2(3.0, 0.4), 0.5)
	_candle(Vector3(4.3, fy + 0.95, -91.0), 0.3)
	_candle(Vector3(5.8, fy + 0.95, -91.1), 0.25)
	for bx: float in [-4.5, -2.0, 0.6]:
		_bunk(Vector2(bx, z0 + 0.6), fy, false, RED, 1.0)
	for p: Vector2 in [Vector2(-10.5, z0 + 0.7), Vector2(-9.6, z0 + 0.5)]:
		_barrel(Vector3(p.x, fy, p.y))
	_crate(Vector3(-10.6, fy, z0 + 2.0), 1.0)
	_crate(Vector3(-10.6, fy + 1.0, z0 + 2.0), 0.8)
	for sx: float in [-1.0, 1.0]:
		_shield(Vector3(sx * 3.8, fy + 4.3, z1 - 0.05), Vector2(0, -1))
		_shield(Vector3(sx * 7.5, fy + 4.3, z1 - 0.05), Vector2(0, -1))
	_standard(Vector3(-1.0, fy + 8.5, z0 + 0.06), Vector2(0, 1), 2.6, 4.6)
	_shield(Vector3(x1 - 0.05, fy + 4.2, -81.0), Vector2(-1, 0))
	_shield(Vector3(x1 - 0.05, fy + 4.2, -88.0), Vector2(-1, 0))
	# Torches: the lit ones throw the light.
	_wall_torch(Vector3(-5.5, fy + 3.2, z1 - 0.05), Vector2(0, -1), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(5.5, fy + 3.2, z1 - 0.05), Vector2(0, -1), false, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(x1 - 0.05, fy + 3.2, -84.5 + 3.5), Vector2(-1, 0), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(x1 - 0.05, fy + 3.2, -84.5 - 3.5), Vector2(-1, 0), false, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(x0 + 0.05, fy + 3.2, -85.0), Vector2(1, 0), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(2.0, fy + 3.2, z0 + 0.05), Vector2(0, 1), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_light(Vector3(5.0, fy + 2.2, -91.0), D.FLOOR_LIGHT_COLOR, 1.4, 6.0)


## K2: the Knights' Quarters (officers): bunks and footlockers, armour stands, spear racks, helmets on
## pegs, cross shields, a table. Herringbone floor.
func _keep_quarters(inner: Rect2, fy: float, ceil_y: float, holes: Array) -> void:
	_lanes = D.KEEP_LANES[35]
	var x0 := inner.position.x
	var x1 := inner.end.x
	var z0 := inner.position.y
	var z1 := inner.end.y
	_overlay_holes(HERRING, inner, fy, 0.0, holes)
	_overlay_holes(RUG_RED, Rect2(-1.1, -91.0, 2.2, 17.7), fy, 0.02, holes)
	_beams(inner, ceil_y - 0.3, 5)
	_lantern(Vector3(0.0, ceil_y - 3.4, -84.5 + (6.0 if fy < 30.0 else (4.0 if fy < 40.0 else 8.0))), 3.1)
	for z: float in [-77.5, -80.5, -83.5]:
		_bunk(Vector2(x0 + 1.0, z), fy, true, RED, 1.0)
		_chest(Vector2(x0 + 1.0, z + 1.5), fy, true)
	for k in 4:
		var sx: float = [-5.0, -3.3, 3.3, 5.0][k]
		_armour_stand(Vector2(sx, z0 + 0.7), fy, Vector2(0, 1))
	_table(Vector2(4.0, -82.0), fy, Vector2(1.1, 3.4), 0.9)
	_table(Vector2(5.0, -82.0), fy, Vector2(0.4, 3.2), 0.5)
	_table(Vector2(3.0, -82.0), fy, Vector2(0.4, 3.2), 0.5)
	_candle(Vector3(4.0, fy + 0.95, -82.8), 0.3)
	_candle(Vector3(4.0, fy + 0.95, -81.3), 0.22)
	for sx: float in [-1.0, 1.0]:
		_weapon_rack(Vector2(sx * 5.8, z1 - 0.5), fy, false)
	# Helmets on pegs along the south wall, cross shields over the beds, banners.
	for sx: float in [-1.0, 1.0]:
		_peg_row(Vector3(sx * 8.8, fy + 2.4, z1 - 0.1), Vector2(0, -1), 4)
	for z: float in [-78.0, -81.0, -84.0]:
		_shield(Vector3(x0 + 0.05, fy + 4.2, z), Vector2(1, 0))
	_standard(Vector3(x1 - 0.06, fy + 8.5, -75.8), Vector2(-1, 0), 1.6, 5.0)
	_standard(Vector3(0.0, fy + 8.5, z0 + 0.06), Vector2(0, 1), 3.0, 5.4)
	_wall_torch(Vector3(-4.0, fy + 3.2, z1 - 0.05), Vector2(0, -1), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(4.0, fy + 3.2, z1 - 0.05), Vector2(0, -1), false, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(x0 + 0.05, fy + 3.2, -80.0), Vector2(1, 0), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(-2.5, fy + 3.2, z0 + 0.05), Vector2(0, 1), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(2.5, fy + 3.2, z0 + 0.05), Vector2(0, 1), false, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(x1 - 0.05, fy + 3.2, -86.0), Vector2(-1, 0), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)


## K3: the Command Chambers and the Keep Shrine's room: a war table with a map on a blue rug, bookcases,
## banners, braziers either side of the north door. The Keep Shrine itself stands at (3, -86); it is left clear.
func _keep_command(inner: Rect2, fy: float, ceil_y: float, holes: Array) -> void:
	_lanes = D.KEEP_LANES[46]
	var x0 := inner.position.x
	var x1 := inner.end.x
	var z0 := inner.position.y
	var z1 := inner.end.y
	_overlay_holes(TILE, inner, fy, 0.0, holes)
	_overlay_holes(RUG_BLUE, Rect2(-7.0, -91.0, 5.4, 6.4), fy, 0.02, holes)
	_overlay_holes(RUG_BLUE, Rect2(-1.2, z0, 2.4, 6.0), fy, 0.02, holes)
	_beams(inner, ceil_y - 0.3, 5)
	_lantern(Vector3(0.0, ceil_y - 3.4, -84.5 + (6.0 if fy < 30.0 else (4.0 if fy < 40.0 else 8.0))), 3.1)
	# The war table (a map and markers) with chairs round it.
	var tc := Vector2(-4.0, -88.0)
	if _prop_ok(tc, Vector2(1.4, 1.9)):
		_table(tc, fy, Vector2(2.6, 3.6), 0.95)
		_box(CANVAS, Transform3D(Basis(), Vector3(tc.x, fy + 1.0, tc.y)), Vector3(2.4, 0.04, 3.4), false)
		for k in 9:
			var mp := Vector3(tc.x + sin(k * 2.1) * 0.8, fy + 1.07, tc.y + cos(k * 1.3) * 1.3)
			_box([RED, IRON, CLOTH][k % 3], Transform3D(Basis(Vector3.UP, k), mp), Vector3(0.14, 0.12, 0.14), false)
		_candle(Vector3(tc.x - 1.0, fy + 0.97, tc.y - 1.5), 0.28)
		_candle(Vector3(tc.x + 1.0, fy + 0.97, tc.y + 1.5), 0.28)
		for cz: float in [-89.2, -86.8]:
			_chair(Vector3(tc.x + 1.9, fy, cz), Vector2(-1, 0))
			_chair(Vector3(tc.x - 1.9, fy, cz), Vector2(1, 0))
		_chair(Vector3(tc.x, fy, tc.y - 2.3), Vector2(0, 1))
	# Bookcases on the north wall east of the door, a chest, banners and shields.
	for bx: float in [5.0, 6.8, 8.6]:
		_bookcase(Vector2(bx, z0 + 0.3), fy, Vector2(0, 1), 1.7)
	_chest(Vector2(-6.5, z0 + 0.8), fy, false)
	_standard(Vector3(x0 + 0.06, fy + 8.5, -83.0), Vector2(1, 0), 2.0, 5.5)
	_standard(Vector3(x1 - 0.06, fy + 8.5, -86.0), Vector2(-1, 0), 2.6, 6.0)   # behind the Keep Shrine
	_standard(Vector3(x1 - 0.06, fy + 8.5, -90.5), Vector2(-1, 0), 1.6, 5.0)
	_shield(Vector3(x0 + 0.05, fy + 4.2, -78.0), Vector2(1, 0))
	_shield(Vector3(x1 - 0.05, fy + 4.2, -78.0), Vector2(-1, 0))
	# The shrine's candles on the east wall (lit), the two braziers by the north door.
	for k in 4:
		_candle(Vector3(x1 - 0.5, fy + 1.0, -86.0 - 0.7 + k * 0.5), 0.35 - 0.04 * k)
	_light(Vector3(x1 - 1.4, fy + 2.0, -86.0), D.SHRINE_LIGHT, 1.8, 8.0)
	for sx: float in [-1.0, 1.0]:
		_brazier(Vector3(sx * 2.8, fy, z0 + 1.0), true, 2.0, 11.0)
	_wall_torch(Vector3(-5.5, fy + 3.2, z1 - 0.05), Vector2(0, -1), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(5.5, fy + 3.2, z1 - 0.05), Vector2(0, -1), false, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(x1 - 0.05, fy + 3.2, -80.0), Vector2(-1, 0), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(x0 + 0.05, fy + 3.2, -88.0), Vector2(1, 0), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(0.0, fy + 3.2, z1 - 0.05), Vector2(0, -1), false, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)


## K4: the Throne Hall, Aldous Grey's arena. The floor is clear: marble, a mosaic border and medallion, a
## runner; columns against the walls; the dais is 2 m deep; windows of stained glass; ribs and chandeliers
## overhead; the Order's cross pattee over the throne between red curtains.
func _keep_throne_hall(inner: Rect2, fy: float, ceil_y: float, holes: Array) -> void:
	_lanes = D.KEEP_LANES[57]
	var x0 := inner.position.x
	var x1 := inner.end.x
	var z0 := inner.position.y
	var z1 := inner.end.y
	var cx := inner.get_center().x
	var cz := inner.get_center().y
	_overlay_holes(MARBLE, inner, fy, 0.0, holes)
	_overlay_holes(MOSAIC, Rect2(x0, z0, inner.size.x, 0.9), fy, 0.02, holes)
	_overlay_holes(MOSAIC, Rect2(x0, z1 - 0.9, inner.size.x, 0.9), fy, 0.02, holes)
	_overlay_holes(MOSAIC, Rect2(x0, z0, 0.9, inner.size.y), fy, 0.02, holes)
	_overlay_holes(MOSAIC, Rect2(x1 - 0.9, z0, 0.9, inner.size.y), fy, 0.02, holes)
	_overlay_holes(MOSAIC, Rect2(cx - 4.4, cz - 4.4, 8.8, 8.8), fy, 0.02, holes)
	_overlay_holes(RUG_RED, Rect2(cx - 1.8, z0 + 2.0, 3.6, z1 - z0 - 3.4), fy, 0.04, holes)
	for sx: float in [-1.0, 1.0]:
		_overlay_holes(_gold(), Rect2(cx + sx * 1.7 - 0.07, z0 + 2.0, 0.14, z1 - z0 - 3.4), fy, 0.05, holes)
	# The dais, 2 m deep: a low step and a higher one, the throne on it.
	_box(MARBLE, Transform3D(Basis(), Vector3(cx, fy + 0.14, z0 + 1.0)), Vector3(8.0, 0.28, 2.0), true)
	_box(MARBLE, Transform3D(Basis(), Vector3(cx, fy + 0.28, z0 + 0.6)), Vector3(5.6, 0.56, 1.2), true)
	_box(_gold(), Transform3D(Basis(), Vector3(cx, fy + 0.29, z0 + 2.0)), Vector3(8.0, 0.05, 0.08), false)
	_throne(Vector3(cx, fy + 0.56, z0 + 0.95), Vector2(0, 1))
	_overlay(RUG_RED, Rect2(cx - 1.0, z0 + 1.2, 2.0, 0.8), fy + 0.28, 0.0)
	# The hanging behind the throne: ivory with the red cross pattee, flanked by red curtains.
	_standard(Vector3(cx, fy + 15.0, z0 + 0.06), Vector2(0, 1), 7.0, 11.5)
	for sx: float in [-1.0, 1.0]:
		_curtain(Vector3(cx + sx * 5.6, fy + 16.0, z0 + 0.2), Vector2(0, 1), 2.8, 15.5)
	# Columns against the walls, windows between them, banners on their faces, candelabra, torches.
	var cols := [-92.5, -88.5, -84.5, -80.5, -76.5]
	for sx: float in [-1.0, 1.0]:
		var wall_x := x1 if sx > 0.0 else x0
		var face := Vector2(-sx, 0)
		for k in cols.size():
			var pz: float = cols[k]
			var px := wall_x - sx * 0.55
			if _prop_ok(Vector2(px, pz), Vector2(0.6, 0.6)):
				_cylinder(STONE, Vector3(px, fy, pz), 0.55, 17.4, 10, true)
			_box(DARK_STONE, Transform3D(Basis(), Vector3(px, fy + 0.3, pz)), Vector3(1.3, 0.6, 1.3), false)
			_cylinder(_gold(), Vector3(px, fy + 0.6, pz), 0.58, 0.14, 10, false)
			_box(DARK_STONE, Transform3D(Basis(), Vector3(px, fy + 17.1, pz)), Vector3(1.5, 0.9, 1.5), false)
			_cylinder(_gold(), Vector3(px, fy + 16.0, pz), 0.58, 0.14, 10, false)
			_standard(Vector3(px + face.x * 0.58, fy + 15.0, pz), face, 0.95, 7.0)
			_wall_torch(Vector3(px + face.x * 0.55, fy + 3.2, pz), face, k == 1 or k == 3, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
		for k in 4:
			var wz: float = (float(cols[k]) + float(cols[k + 1])) * 0.5
			_stained_window(Vector3(wall_x + face.x * 0.04, fy + 10.0, wz), face, 1.8, 7.4, k + (0 if sx > 0.0 else 4))
			_candelabra(Vector3(wall_x - sx * 0.55, fy, wz), 2.4)
	# Ribs across the ceiling with gold bosses, corbels where they land; chandeliers hang from them.
	for z: float in [-94.0, -89.0, -84.5, -80.0, -75.0]:
		_box(STONE, Transform3D(Basis(), Vector3(cx, ceil_y - 0.8, z)), Vector3(inner.size.x, 1.4, 0.9), false)
		_box(_gold(), Transform3D(Basis(), Vector3(cx, ceil_y - 1.55, z)), Vector3(1.0, 0.2, 1.0), false)
		for sx: float in [-1.0, 1.0]:
			_box(DARK_STONE, Transform3D(Basis(), Vector3(cx + sx * (inner.size.x * 0.5 - 0.5), ceil_y - 2.2, z)), Vector3(1.0, 1.4, 1.0), false)
	for k in 3:
		var chz: float = [-89.0, -84.5, -80.0][k]
		_chandelier(Vector3(cx, ceil_y - 8.0, chz), 2.6, 16, ceil_y - 1.4)
		_light(Vector3(cx, ceil_y - 9.0, chz), D.HALL_LIGHT_COLOR, D.THRONE_LIGHT_ENERGY, D.THRONE_LIGHT_RANGE)
	# Banners hung from the ribs over the floor (6 m up, clear of every head).
	for sx: float in [-1.0, 1.0]:
		_standard(Vector3(cx + sx * 6.4, ceil_y - 1.4, -89.0 + 0.5), Vector2(0, 1), 2.0, 9.0)
		_standard(Vector3(cx + sx * 6.4, ceil_y - 1.4, -80.0 - 0.5), Vector2(0, -1), 2.0, 9.0)
	# The braziers on the dais corners.
	for sx: float in [-1.0, 1.0]:
		_brazier(Vector3(cx + sx * 3.5, fy + 0.28, z0 + 1.0), true, D.THRONE_LIGHT_ENERGY * 0.7, 13.0)


## The Spire Walk (the keep roof, 78): braziers at the corners, torches on the spire's four faces.
func _spire_walk(inner: Rect2, kc: Vector2, ks: Vector3) -> void:
	var top: float = float(L.INNER_Y) + float(ks.y)   # the roof terrace: 24 + 54
	_lanes = D.ROOF_LANES
	var x1 := inner.end.x - 0.2
	var z0 := inner.position.y + 0.2
	for p: Vector2 in [Vector2(x1 - 0.4, z0 + 0.4), Vector2(-x1 + 0.4, z0 + 0.4), Vector2(x1 - 0.4, inner.end.y - 0.4)]:
		_brazier(Vector3(p.x, top, p.y), true, 2.2, 12.0)
	var half := 4.5
	for f: Array in [[Vector3(0, 0, -half), Vector2(0, -1)], [Vector3(0, 0, half), Vector2(0, 1)], [Vector3(-half, 0, 0), Vector2(-1, 0)], [Vector3(half, 0, 0), Vector2(1, 0)]]:
		var off: Vector3 = f[0]
		var nrm: Vector2 = f[1]
		_wall_torch(Vector3(kc.x + off.x + nrm.x * 0.05, top + 2.6, kc.y + off.z + nrm.y * 0.05), nrm, nrm.y > 0.0, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, 10.0)
	_standard(Vector3(kc.x, top + 11.0, kc.y + half + 0.06), Vector2(0, 1), 3.0, 7.0)
	_lanes = []


# ---- stage E1: the spire stair and the Gorge Tower: torches up the helix --------------------------------

func _spire_stair_and_towers() -> void:
	var kc: Vector2 = L.KEEP
	var ks: Vector3 = L.KEEP_SIZE
	var tspec: Dictionary = L.KEEP_TURRET
	var tc := Vector2(kc.x - ks.x * 0.5, kc.y + ks.z * 0.5)
	_spiral_torches(tc, tspec, 0.45, 0.5, 2, [315.0])
	for ht: Dictionary in L.HOLLOW_TOWERS:
		var t: Array = L.TOWERS[int(ht.tower)]
		var tcen := Vector2(t[0], t[1])
		var sp: Dictionary = ht.spiral
		_spiral_torches(tcen, sp, 0.2, 0.34, 2, [0.0, 180.0])
		# Ground floor: two cross shields by the doors, a lit torch on each of the tower's sides (the Gorge Tower;
		# the Noble and Armoury Towers are dressed by hand below).
		if String(ht.name) != "GorgeTower":
			continue
		var fy: float = ht.floor
		var bore: float = sp.bore
		for a: float in [90.0, 270.0]:
			var ar := deg_to_rad(a)
			_wall_torch(Vector3(tcen.x + cos(ar) * (bore - 0.18), fy + 2.6, tcen.y + sin(ar) * (bore - 0.18)), Vector2(-cos(ar), -sin(ar)), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, 8.0)
		for a: float in [35.0, 145.0, 215.0, 325.0]:
			var ar2 := deg_to_rad(a)
			_shield(Vector3(tcen.x + cos(ar2) * (bore - 0.1), fy + 3.6, tcen.y + sin(ar2) * (bore - 0.1)), Vector2(-cos(ar2), -sin(ar2)))


## Torches on the outside wall of a spiral stair, one every `step` of a turn, climbing with the stair;
## every `light_every`th one throws light. Skips the doors' angles (`avoid`, degrees) near the floors.
func _spiral_torches(c: Vector2, sp: Dictionary, start: float, step: float, light_every: int, avoid: Array) -> void:
	var turns: float = sp.turns
	var rise: float = float(sp.to) - float(sp.from)
	var dirn := float(sp.get("turn", 1))
	var phi0 := deg_to_rad(float(sp.get("phi0", 0.0)))
	var r: float = float(sp.bore) - 0.14
	var t := start
	var i := 0
	while t < turns - 0.12:
		var phi := phi0 + dirn * t * TAU
		var y: float = float(sp.from) + rise * t / turns
		var deg := rad_to_deg(fposmod(phi, TAU))
		var skip := false
		for a: float in avoid:
			if absf(wrapf(deg - a, -180.0, 180.0)) < 22.0 and (y < float(sp.from) + 5.0 or y > float(sp.to) - 5.0):
				skip = true
		if not skip:
			_wall_torch(Vector3(c.x + cos(phi) * r, y + 2.5, c.y + sin(phi) * r), Vector2(-cos(phi), -sin(phi)), i % light_every == 0, D.FLOOR_LIGHT_COLOR, D.STAIR_LIGHT_ENERGY, D.STAIR_LIGHT_RANGE)
			i += 1
		t += step


# ---- stage E1: props ------------------------------------------------------------------------------

## True when a prop with collision whose footprint is the rectangle `half` round `c` keeps D.LANE_CLEAR
## from every walk line in `_lanes`; otherwise the prop is counted as left out.
func _prop_ok(c: Vector2, half: Vector2) -> bool:
	for ln: Array in _lanes:
		for i in ln.size() - 1:
			var a: Vector2 = ln[i]
			var b: Vector2 = ln[i + 1]
			var n := maxi(1, int(a.distance_to(b) / 0.25))
			for s in n + 1:
				var p := a.lerp(b, float(s) / n)
				var q := Vector2(clampf(p.x, c.x - half.x, c.x + half.x), clampf(p.y, c.y - half.y, c.y + half.y))
				if p.distance_to(q) < D.LANE_CLEAR:
					_skipped += 1
					return false
	return true


func _overlay(mat: Material, r: Rect2, y: float, lift: float) -> void:
	_box(mat, Transform3D(Basis(), Vector3(r.get_center().x, y + lift + 0.02, r.get_center().y)), Vector3(r.size.x, 0.04, r.size.y), false)


func _light(at: Vector3, color: Color, energy: float, reach: float) -> void:
	if color.g > color.r * 1.4:
		energy *= 0.4
		reach = minf(reach, 3.2)
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 0.8
	l.position = at
	add_child(l)
	_light_n += 1


## A flat cross pattee in the local xy plane of `xf`, facing local +z; `s` is its overall size.
func _pattee(xf: Transform3D, s: float, mat: Material) -> void:
	var st := _st(mat, xf.origin)
	var a := 0.11 * s
	var b := 0.21 * s
	var r1 := 0.5 * s
	_quad_n(st, xf.basis.z, xf * Vector3(-a, a, 0), xf * Vector3(a, a, 0), xf * Vector3(a, -a, 0), xf * Vector3(-a, -a, 0))   # clockwise seen from the front (Godot's front face)
	for k in 4:
		var u := Vector2.RIGHT.rotated(k * PI * 0.5)
		var v := Vector2(-u.y, u.x)
		var p0 := u * a - v * a
		var p1 := u * r1 - v * b
		var p2 := u * r1 + v * b
		var p3 := u * a + v * a
		_quad_n(st, xf.basis.z, xf * Vector3(p3.x, p3.y, 0), xf * Vector3(p2.x, p2.y, 0), xf * Vector3(p1.x, p1.y, 0), xf * Vector3(p0.x, p0.y, 0))


## A hanging standard, ivory with a red border and the red cross pattee, its top centre at `top`, its face
## (the emblem side) toward the horizontal direction `n`. Hangs flat on a wall or pillar.
func _standard(top: Vector3, n: Vector2, w: float, h: float) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	var f := b.z
	_box(CLOTH, Transform3D(b, top - Vector3.UP * h * 0.5), Vector3(w, h, 0.05), false)
	for sx: float in [-1.0, 1.0]:
		_box(RED, Transform3D(b, top - Vector3.UP * h * 0.5 + b.x * sx * (w * 0.5 - 0.07) + f * 0.012), Vector3(0.1, h - 0.1, 0.06), false)
	_box(_gold(), Transform3D(b, top - Vector3.UP * 0.09 + f * 0.015), Vector3(w + 0.1, 0.18, 0.08), false)
	_box(RED, Transform3D(b, top - Vector3.UP * (h - 0.35) + f * 0.012), Vector3(w - 0.2, 0.3, 0.06), false)
	var es := minf(w * 0.72, h * 0.5)
	_pattee(Transform3D(b, top - Vector3.UP * (0.4 + es * 0.55) + f * 0.035), es, RED)


## A heater shield with the cross pattee, on a wall: `at` is its centre, `n` the way it faces.
func _shield(at: Vector3, n: Vector2) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	_box(IRON, Transform3D(b, at - b.z * 0.01), Vector3(0.84, 1.08, 0.05), false)
	_box(CLOTH, Transform3D(b, at + b.z * 0.02), Vector3(0.72, 0.94, 0.05), false)
	_box(CLOTH, Transform3D(b, at - Vector3.UP * 0.55 + b.z * 0.02), Vector3(0.4, 0.2, 0.05), false)
	_pattee(Transform3D(b, at + Vector3(0, 0.04, 0) + b.z * 0.05), 0.55, RED)


## A wall torch: an iron arm and cup, a wooden brand, a flame you see; `lit` adds the light.
## `at` is on the wall at the height of the arm, `n` points out of the wall.
func _wall_torch(at: Vector3, n: Vector2, lit: bool, color: Color, energy: float, reach: float) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	var n3 := Vector3(n.x, 0, n.y)
	_box(IRON, Transform3D(b, at + n3 * 0.12), Vector3(0.08, 0.08, 0.26), false)
	_box(IRON, Transform3D(b, at + n3 * 0.26 + Vector3(0, 0.02, 0)), Vector3(0.18, 0.12, 0.18), false)
	_box(WOOD, Transform3D(Basis(), at + n3 * 0.26 + Vector3(0, 0.2, 0)), Vector3(0.07, 0.4, 0.07), false)
	_box(_flame_mat(), Transform3D(Basis(), at + n3 * 0.26 + Vector3(0, 0.5, 0)), Vector3(0.16, 0.28, 0.16), false)
	if lit:
		_light(at + n3 * 0.7 + Vector3(0, 0.5, 0), color, energy, reach)


func _candle(at: Vector3, height: float) -> void:
	_box(CLOTH, Transform3D(Basis(), at + Vector3(0, height * 0.5, 0)), Vector3(0.07, height, 0.07), false)
	_box(_flame_mat(), Transform3D(Basis(), at + Vector3(0, height + 0.07, 0)), Vector3(0.05, 0.1, 0.05), false)


func _collision_cylinder(foot: Vector3, r: float, h: float) -> void:
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = h
	cs.shape = cyl
	cs.position = foot + Vector3.UP * h * 0.5
	_body.add_child(cs)


## An iron brazier on a tripod, glowing; `lit` gives it a real light.
func _brazier(at: Vector3, lit: bool, energy: float, reach: float) -> void:
	if not _prop_ok(Vector2(at.x, at.z), Vector2(0.55, 0.55)):
		return
	_cylinder(IRON, at, 0.38, 0.08, 8, false)
	for k in 3:
		var a := TAU * k / 3.0
		var p := at + Vector3(cos(a) * 0.3, 0.45, sin(a) * 0.3)
		_box(IRON, Transform3D(Basis(Vector3.UP, -a), p), Vector3(0.1, 0.9, 0.1), false)
	_cylinder(IRON, at + Vector3(0, 0.86, 0), 0.52, 0.28, 10, false)
	_cylinder(_gold(), at + Vector3(0, 1.12, 0), 0.54, 0.06, 10, false)
	_cylinder(_flame_mat(), at + Vector3(0, 1.0, 0), 0.4, 0.14, 8, false)
	for k in 4:
		var a2 := k * 1.7
		_box(_flame_mat(), Transform3D(Basis(Vector3.UP, a2), at + Vector3(cos(a2) * 0.14, 1.32 + 0.06 * k, sin(a2) * 0.14)), Vector3(0.2, 0.38 - 0.04 * k, 0.2), false)
	_collision_cylinder(at, 0.5, 1.2)
	if lit:
		_light(at + Vector3(0, 1.9, 0), D.BRAZIER_LIGHT_COLOR, energy, reach)


## A standing candelabra: five candles on a gold crossbar.
func _candelabra(at: Vector3, height: float) -> void:
	if not _prop_ok(Vector2(at.x, at.z), Vector2(0.3, 0.3)):
		return
	_cylinder(IRON, at, 0.24, 0.1, 8, false)
	_box(IRON, Transform3D(Basis(), at + Vector3(0, height * 0.5, 0)), Vector3(0.08, height, 0.08), false)
	_box(_gold(), Transform3D(Basis(), at + Vector3(0, height - 0.1, 0)), Vector3(0.8, 0.06, 0.1), false)
	_box(_gold(), Transform3D(Basis(), at + Vector3(0, height * 0.55, 0)), Vector3(0.18, 0.1, 0.18), false)
	for k in 5:
		_candle(at + Vector3(lerpf(-0.36, 0.36, k / 4.0), height - 0.07, 0), 0.22)
	_collision_cylinder(at, 0.25, height)


## A ring chandelier on a chain from `chain_top_y`: an iron ring, a smaller one inside, gold hub, candles.
func _chandelier(at: Vector3, r: float, n: int, chain_top_y: float) -> void:
	var len_ := chain_top_y - at.y
	_box(IRON, Transform3D(Basis(), at + Vector3(0, len_ * 0.5, 0)), Vector3(0.08, len_, 0.08), false)
	_cylinder(_gold(), at + Vector3(0, -0.1, 0), 0.26, 0.4, 8, false)
	for ring: Array in [[r, n], [r * 0.5, n / 2]]:
		var rr: float = ring[0]
		var cnt: int = ring[1]
		for k in 12:
			var a0 := TAU * k / 12.0
			var a1 := TAU * (k + 1) / 12.0
			var p0 := at + Vector3(cos(a0) * rr, 0, sin(a0) * rr)
			var p1 := at + Vector3(cos(a1) * rr, 0, sin(a1) * rr)
			_box(IRON, Transform3D(Basis(Vector3.UP, atan2(p1.x - p0.x, p1.z - p0.z)), (p0 + p1) * 0.5), Vector3(0.09, 0.09, p0.distance_to(p1) + 0.02), false)
		for k in cnt:
			var a2 := TAU * (k + 0.5) / cnt
			_candle(at + Vector3(cos(a2) * rr, 0.05, sin(a2) * rr), 0.26)
	for k in 4:
		var a3 := TAU * k / 4.0 + PI * 0.25
		_box(IRON, Transform3D(Basis(Vector3.UP, atan2(cos(a3), sin(a3))), at + Vector3(cos(a3) * r * 0.5, 0, sin(a3) * r * 0.5)), Vector3(0.07, 0.07, r), false)
		_box(_gold(), Transform3D(Basis(), at + Vector3(cos(a3) * r, -0.15, sin(a3) * r)), Vector3(0.14, 0.2, 0.14), false)


## A table or bench: a top at height `h` on a slab base; the box collides.
func _table(c: Vector2, fy: float, size: Vector2, h: float) -> void:
	if not _prop_ok(c, size * 0.5):
		return
	_box(PLANK, Transform3D(Basis(), Vector3(c.x, fy + h - 0.05, c.y)), Vector3(size.x, 0.1, size.y), false)
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + (h - 0.1) * 0.5, c.y)), Vector3(maxf(size.x - 0.3, 0.1), h - 0.1, maxf(size.y - 0.3, 0.1)), false)
	# (The collider is the drawn base; the top overhangs it a little and is not solid.)
	_collision_box(Transform3D(Basis(), Vector3(c.x, fy + h * 0.5, c.y)), Vector3(maxf(size.x - 0.3, 0.1), h, maxf(size.y - 0.3, 0.1)))


func _chair(at: Vector3, n: Vector2) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	_box(WOOD, Transform3D(b, at + Vector3(0, 0.45, 0)), Vector3(0.5, 0.08, 0.5), false)
	_box(WOOD, Transform3D(b, at + Vector3(0, 0.22, 0)), Vector3(0.4, 0.4, 0.4), false)
	_box(WOOD, Transform3D(b, at + Vector3(0, 0.95, 0) - b.z * 0.23), Vector3(0.5, 0.9, 0.07), false)


func _barrel(foot: Vector3) -> void:
	if not _prop_ok(Vector2(foot.x, foot.z), Vector2(0.5, 0.5)):
		return
	_cylinder(WOOD, foot, 0.42, 0.9, 8, false)
	for y: float in [0.18, 0.7]:
		_cylinder(IRON, foot + Vector3(0, y, 0), 0.45, 0.06, 8, false)
	_collision_cylinder(foot, 0.45, 0.9)


func _crate(foot: Vector3, s: float) -> void:
	if not _prop_ok(Vector2(foot.x, foot.z), Vector2(s * 0.5, s * 0.5)):
		return
	_box(PLANK, Transform3D(Basis(Vector3.UP, 0.15), foot + Vector3(0, s * 0.5, 0)), Vector3(s, s, s), true)
	_box(IRON, Transform3D(Basis(Vector3.UP, 0.15), foot + Vector3(0, s * 0.5, 0)), Vector3(s + 0.04, 0.08, s + 0.04), false)


## A bunk: frame, mattress, blanket, pillow. `along_z` the long way; `head` +1/-1 the end the pillow is at.
func _bunk(c: Vector2, fy: float, along_z: bool, blanket: Material, head: float) -> void:
	var sz := Vector3(1.0, 0.3, 2.0) if along_z else Vector3(2.0, 0.3, 1.0)
	if not _prop_ok(c, Vector2(sz.x, sz.z) * 0.5):
		return
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.3, c.y)), sz, false)
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.15, c.y)), Vector3(sz.x - 0.1, 0.3, sz.z - 0.1), false)
	_box(CANVAS, Transform3D(Basis(), Vector3(c.x, fy + 0.52, c.y)), Vector3(sz.x - 0.12, 0.14, sz.z - 0.12), false)
	var long_dir := Vector3(0, 0, 1) if along_z else Vector3(1, 0, 0)
	var half_len := (sz.z if along_z else sz.x) * 0.5
	var cover := Vector3(sz.x - 0.12, 0.1, (sz.z - 0.1) * 0.6) if along_z else Vector3((sz.x - 0.1) * 0.6, 0.1, sz.z - 0.12)
	var pillow := Vector3(0.6, 0.14, 0.34) if not along_z else Vector3(0.6, 0.14, 0.34)
	if not along_z:
		pillow = Vector3(0.34, 0.14, 0.6)
	_box(blanket, Transform3D(Basis(), Vector3(c.x, fy + 0.6, c.y) - long_dir * head * 0.3), cover, false)
	_box(CLOTH, Transform3D(Basis(), Vector3(c.x, fy + 0.64, c.y) + long_dir * head * (half_len - 0.3)), pillow, false)
	_collision_box(Transform3D(Basis(), Vector3(c.x, fy + 0.35, c.y)), Vector3(sz.x, 0.7, sz.z))


func _chest(c: Vector2, fy: float, along_z: bool) -> void:
	var sz := Vector3(0.6, 0.5, 0.9) if along_z else Vector3(0.9, 0.5, 0.6)
	if not _prop_ok(c, Vector2(sz.x, sz.z) * 0.5):
		return
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.25, c.y)), sz, true)
	_box(IRON, Transform3D(Basis(), Vector3(c.x, fy + 0.25, c.y)), Vector3(sz.x + 0.04, 0.1, sz.z + 0.04), false)
	_box(IRON, Transform3D(Basis(), Vector3(c.x, fy + 0.5, c.y)), Vector3(sz.x + 0.04, 0.06, sz.z + 0.04), false)
	_box(_gold(), Transform3D(Basis(), Vector3(c.x, fy + 0.4, c.y)), Vector3(0.12, 0.12, 0.12) + Vector3(sz.x, 0, sz.z) * 0.0, false)


func _weapon_rack(c: Vector2, fy: float, along_z: bool) -> void:
	var half := Vector2(0.25, 0.95) if along_z else Vector2(0.95, 0.25)
	if not _prop_ok(c, half):
		return
	var long_v := Vector3(0, 0, 1) if along_z else Vector3(1, 0, 0)
	var sz := Vector3(0.25, 0.1, 1.8) if along_z else Vector3(1.8, 0.1, 0.25)
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.5, c.y)), sz, false)
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 1.3, c.y)), sz, false)
	for k in 6:
		var o := long_v * lerpf(-0.75, 0.75, k / 5.0)
		_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 1.1, c.y) + o), Vector3(0.05, 2.2, 0.05), false)
		_box(IRON, Transform3D(Basis(), Vector3(c.x, fy + 2.3, c.y) + o), Vector3(0.07, 0.25, 0.07), false)
	for sgn: float in [-1.0, 1.0]:
		_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.75, c.y) + long_v * sgn * 0.9), Vector3(0.12, 1.5, 0.12), false)
	# A backboard the weapons hang on: the solid part (the collider is the board).
	var bd := Vector3(0.12, 1.8, 1.9) if along_z else Vector3(1.9, 1.8, 0.12)
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.9, c.y)), bd, true)


func _armour_stand(c: Vector2, fy: float, n: Vector2) -> void:
	if not _prop_ok(c, Vector2(0.4, 0.4)):
		return
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.04, c.y)), Vector3(0.7, 0.08, 0.7), false)
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.6, c.y)), Vector3(0.08, 1.2, 0.08), false)
	_box(IRON, Transform3D(b, Vector3(c.x, fy + 1.45, c.y)), Vector3(0.5, 0.62, 0.3), false)
	_box(IRON, Transform3D(b, Vector3(c.x, fy + 1.82, c.y)), Vector3(0.76, 0.14, 0.32), false)
	_box(IRON, Transform3D(b, Vector3(c.x, fy + 2.1, c.y)), Vector3(0.28, 0.3, 0.3), false)
	_box(IRON, Transform3D(b, Vector3(c.x, fy + 1.0, c.y)), Vector3(0.5, 0.32, 0.32), false)
	_box(CLOTH, Transform3D(b, Vector3(c.x, fy + 1.15, c.y) + b.z * 0.17), Vector3(0.4, 0.8, 0.03), false)
	_pattee(Transform3D(b, Vector3(c.x, fy + 1.3, c.y) + b.z * 0.2), 0.3, RED)
	_collision_cylinder(Vector3(c.x, fy, c.y), 0.35, 2.2)


## A row of helmets on a peg bar on a wall.
func _peg_row(at: Vector3, n: Vector2, count: int) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	_box(WOOD, Transform3D(b, at + b.z * 0.08), Vector3(0.45 * count, 0.12, 0.12), false)
	for k in count:
		var o := b.x * (k - (count - 1) * 0.5) * 0.45
		_box(IRON, Transform3D(b, at + o + b.z * 0.22 + Vector3(0, 0.18, 0)), Vector3(0.28, 0.3, 0.3), false)
		_box(IRON, Transform3D(b, at + o + b.z * 0.38 + Vector3(0, 0.1, 0)), Vector3(0.2, 0.1, 0.06), false)


func _bookcase(c: Vector2, fy: float, n: Vector2, w: float) -> void:
	var along_x := absf(n.y) > 0.5
	var half := Vector2(w * 0.5, 0.3) if along_x else Vector2(0.3, w * 0.5)
	if not _prop_ok(c, half):
		return
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	_box(WOOD, Transform3D(b, Vector3(c.x, fy + 1.6, c.y)), Vector3(w, 3.2, 0.6), false)
	var books := [RED, CANVAS, IRON, _gold(), CLOTH]
	for row in 4:
		var y := fy + 0.5 + row * 0.7
		_box(PLANK, Transform3D(b, Vector3(c.x, y - 0.32, c.y) + b.z * 0.05), Vector3(w - 0.1, 0.06, 0.5), false)
		var nb := int(w / 0.18)
		for k in nb:
			var bh := 0.42 + 0.12 * float((k * 7 + row * 3) % 3)
			_box(books[(k + row) % 5], Transform3D(b, Vector3(c.x, y - 0.29 + bh * 0.5, c.y) + b.x * (k - (nb - 1) * 0.5) * 0.17 + b.z * 0.08), Vector3(0.13, bh, 0.34), false)
	_collision_box(Transform3D(b, Vector3(c.x, fy + 1.6, c.y)), Vector3(w, 3.2, 0.6))


func _throne(at: Vector3, n: Vector2) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	var f := b.z
	_box(WOOD, Transform3D(b, at + Vector3(0, 0.3, 0)), Vector3(1.6, 0.6, 1.3), true)
	_box(RED, Transform3D(b, at + Vector3(0, 0.66, 0)), Vector3(1.3, 0.14, 1.05), false)
	_box(WOOD, Transform3D(b, at + Vector3(0, 2.4, 0) - f * 0.55), Vector3(1.9, 4.4, 0.35), true)
	_box(CLOTH, Transform3D(b, at + Vector3(0, 2.9, 0) - f * 0.36), Vector3(1.3, 1.9, 0.04), false)
	_pattee(Transform3D(b, at + Vector3(0, 3.0, 0) - f * 0.33), 1.2, RED)
	_box(_gold(), Transform3D(b, at + Vector3(0, 4.7, 0) - f * 0.55), Vector3(2.1, 0.2, 0.45), false)
	for sx: float in [-1.0, 1.0]:
		_box(WOOD, Transform3D(b, at + b.x * sx * 0.85 + Vector3(0, 0.7, 0)), Vector3(0.28, 0.8, 1.3), false)
		_box(_gold(), Transform3D(b, at + b.x * sx * 0.95 + Vector3(0, 5.0, 0) - f * 0.55), Vector3(0.2, 0.6, 0.2), false)
		_box(_gold(), Transform3D(b, at + b.x * sx * 0.85 + Vector3(0, 1.15, 0) + f * 0.55), Vector3(0.3, 0.12, 0.14), false)


## Red drapes: a few slats at alternate depths so the cloth looks folded.
func _curtain(top: Vector3, n: Vector2, w: float, h: float) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	var cnt := 6
	for k in cnt:
		var off := (k - (cnt - 1) * 0.5) * w / cnt
		var depth := 0.18 if k % 2 == 0 else 0.36
		_box(RED, Transform3D(b, top - Vector3.UP * h * 0.5 + b.x * off + b.z * depth * 0.5), Vector3(w / cnt, h, depth), false)
	_box(_gold(), Transform3D(b, top + Vector3(0, 0.1, 0) + b.z * 0.2), Vector3(w + 0.3, 0.2, 0.5), false)


func _glass(col: Color) -> StandardMaterial3D:
	if not _glass_mats.has(col):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.2
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = D.GLASS_ENERGY
		_glass_mats[col] = m
	return _glass_mats[col]


## A tall pointed window of stained glass (blue, red, gold strips, gold mullions, an ivory pattee) flush on a
## wall; `c` is the centre, `n` points into the room.
func _stained_window(c: Vector3, n: Vector2, w: float, h: float, variant: int) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	var f := b.z
	var cols := [D.GLASS_BLUE, D.GLASS_RED, D.GLASS_GOLD]
	_box(DARK_STONE, Transform3D(b, c + f * 0.0), Vector3(w + 0.5, h + 0.5, 0.08), false)
	for i in 3:
		var col: Color = cols[(i + variant) % 3] if i != 1 else cols[(variant + 1) % 2]
		_box(_glass(col), Transform3D(b, c + b.x * (i - 1) * (w / 3.0) + f * 0.03), Vector3(w / 3.0 - 0.06, h, 0.05), false)
	for k in 3:
		var tw: float = w * float([0.8, 0.5, 0.22][k])
		_box(_glass(cols[(variant + k) % 3]), Transform3D(b, c + Vector3(0, h * 0.5 + 0.3 + k * 0.52, 0) + f * 0.03), Vector3(tw, 0.5, 0.05), false)
	for k in 2:
		_box(_gold(), Transform3D(b, c + b.x * (k - 0.5) * (w / 1.5) + f * 0.06), Vector3(0.07, h, 0.05), false)
	for k in 3:
		_box(_gold(), Transform3D(b, c + Vector3(0, (k - 1) * h * 0.3, 0) + f * 0.06), Vector3(w, 0.07, 0.05), false)
	_pattee(Transform3D(b, c + Vector3(0, h * 0.12, 0) + f * 0.075), w * 0.9, CLOTH)


# ---- materials ---------------------------------------------------------------------------

func _blackstone() -> StandardMaterial3D:
	if _bs_mat == null:
		_bs_mat = StandardMaterial3D.new()
		# Dark faceted stone, veins painted in the albedo (no UVs on merged meshes: triplanar). The glowing veins are the
		# thin StoneGlow slivers each piece carries (an emission map on this triplanar material rendered flat white).
		_bs_mat.albedo_color = Color.WHITE
		_bs_mat.albedo_texture = _vein_tex(false)
		_bs_mat.roughness = 0.75
		_bs_mat.metallic = 0.0
		_bs_mat.metallic_specular = 0.25
		_bs_mat.uv1_triplanar = true
		_bs_mat.uv1_scale = Vector3(0.9, 0.9, 0.9)
	return _bs_mat


func _gold() -> StandardMaterial3D:
	if _gold_mat == null:
		_gold_mat = StandardMaterial3D.new()
		_gold_mat.albedo_color = D.GOLD
		_gold_mat.metallic = 0.7
		_gold_mat.roughness = 0.4
	return _gold_mat


func _flame_mat() -> StandardMaterial3D:
	if _flame == null:
		_flame = StandardMaterial3D.new()
		_flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flame.albedo_color = D.FLAME_ALBEDO
		_flame.emission_enabled = true
		_flame.emission = D.FLAME_EMISSION
		_flame.emission_energy_multiplier = D.FLAME_ENERGY
	return _flame


# ---- mesh helpers (merged per material and per 60 m district, underground apart) ---------------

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


func _collision_box(xf: Transform3D, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.transform = xf
	_body.add_child(cs)


func _cylinder(mat: Material, foot: Vector3, r: float, h: float, segs: int, collide: bool) -> void:
	var st := _st(mat, foot)
	for i in segs:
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


func _banner(basis: Basis, top_center: Vector3, w: float, h: float) -> void:
	_box(CLOTH, Transform3D(basis, top_center - Vector3.UP * h * 0.5), Vector3(w, h, 0.05), false)
	_box(RED, Transform3D(basis, top_center - Vector3.UP * h * 0.45 + basis.z * 0.03), Vector3(w * 0.22, h * 0.7, 0.05), false)
	_box(RED, Transform3D(basis, top_center - Vector3.UP * h * 0.35 + basis.z * 0.03), Vector3(w * 0.7, h * 0.12, 0.05), false)


func _commit() -> void:
	for key: String in _batches:
		var d: Dictionary = _batches[key]
		var under := key.begins_with("ug_")
		for mat: Material in d:
			var st: SurfaceTool = d[mat]
			var mi := MeshInstance3D.new()
			mi.name = "Dressing_" + key
			mi.mesh = st.commit()
			mi.material_override = mat
			add_child(mi)
			if under:
				mi.add_to_group(CastleWorks.UG_GROUP)
	_batches.clear()


## A quad with a given normal (for the flat emblems: the winding is clockwise seen from the front, Godot's front face).
func _quad_n(st: SurfaceTool, n: Vector3, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v: Vector3 in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.add_vertex(v)


## A hanging iron lantern on a chain from `chain_len` above `at`, with a real light.
func _lantern(at: Vector3, chain_len: float) -> void:
	_box(IRON, Transform3D(Basis(), at + Vector3(0, chain_len * 0.5 + 0.3, 0)), Vector3(0.05, chain_len, 0.05), false)
	_box(IRON, Transform3D(Basis(), at + Vector3(0, 0.45, 0)), Vector3(0.5, 0.08, 0.5), false)
	_box(IRON, Transform3D(Basis(), at + Vector3(0, -0.45, 0)), Vector3(0.4, 0.08, 0.4), false)
	_box(_flame_mat(), Transform3D(Basis(), at), Vector3(0.3, 0.7, 0.3), false)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(IRON, Transform3D(Basis(), at + Vector3(sx * 0.22, 0, sz * 0.22)), Vector3(0.05, 0.9, 0.05), false)
	_light(at, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, 15.0)


# ---- stage E1: the Noble Wing and the Commandery (interiors only; the roofs and the new doors are stage 4) ----

## Noble Wing: herringbone floor with blue rugs, a dining table under the upper floor, bookcases and banners;
## upstairs (30) a canopy bed, bookcases, a portrait and a rug. The east wall and the Coffer's corner are left clear.
func _noble_wing(h: Array) -> void:
	var c := Vector2(h[1], h[2])
	var w: float = h[4]
	var d: float = h[5]
	var fy := _h(c.x, c.y)
	var x0 := c.x - w * 0.5 + 0.5
	var x1 := c.x + w * 0.5 - 0.5
	var z0 := c.y - d * 0.5 + 0.5
	var z1 := c.y + d * 0.5 - 0.5
	var up := fy + 6.0
	_lanes = D.NOBLE_LANES
	_overlay(HERRING, Rect2(56.7, z0, x1 - 56.7, z1 - z0), fy + 0.03, 0.0)
	_overlay(HERRING, Rect2(x0, z0, 56.7 - x0, -46.0 - z0), fy + 0.03, 0.0)
	_overlay(HERRING, Rect2(x0, -33.8, 56.7 - x0, z1 + 33.8), fy + 0.03, 0.0)
	_overlay(RUG_BLUE, Rect2(58.4, -42.0, 6.2, 9.6), fy + 0.03, 0.02)
	_overlay(RUG_BLUE, Rect2(59.0, -57.5, 4.4, 8.0), fy + 0.03, 0.02)
	# Under the upper floor (30): the dining table and chairs, bookcases on the north wall, banners.
	_table(Vector2(62.5, -53.0), fy, Vector2(1.5, 5.2), 0.9)
	for cz: float in [-54.6, -51.4]:
		_chair(Vector3(60.9, fy, cz), Vector2(1, 0))
		_chair(Vector3(64.1, fy, cz), Vector2(-1, 0))
	_candle(Vector3(62.5, fy + 0.95, -53.8), 0.3)
	_candle(Vector3(62.5, fy + 0.95, -52.2), 0.25)
	for bx: float in [58.0, 60.0, 65.0, 67.0]:
		_bookcase(Vector2(bx, z0 + 0.3), fy, Vector2(0, 1), 1.8)
	_standard(Vector3(x1 - 0.06, fy + 5.2, -52.0), Vector2(-1, 0), 1.6, 4.4)
	_standard(Vector3(x0 + 0.06, fy + 5.2, -54.0), Vector2(1, 0), 1.6, 4.4)
	# The south half (open to the roof): a hearth with a fire, banners, a lantern, candles.
	_standard(Vector3(x1 - 0.06, fy + 10.5, -36.0), Vector2(-1, 0), 1.8, 7.0)
	_standard(Vector3(x0 + 0.06, fy + 10.5, -34.0), Vector2(1, 0), 1.8, 7.0)
	_lantern(Vector3(62.0, fy + 8.4, -37.0), 2.6)
	_wall_torch(Vector3(x1 - 0.05, fy + 3.2, -41.0), Vector2(-1, 0), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(x0 + 0.05, fy + 3.2, -50.0), Vector2(1, 0), false, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	# Upstairs.
	_lanes = D.NOBLE_UPPER_LANES
	_overlay(RUG_BLUE, Rect2(58.6, -58.6, 5.2, 7.4), up, 0.0)
	_bed(Vector2(66.4, -57.2), up)
	for bx: float in [56.8, 58.6, 64.0]:
		_bookcase(Vector2(bx, z0 + 0.3), up, Vector2(0, 1), 1.7)
	_portrait(Vector3(61.2, up + 3.0, z0 + 0.06), Vector2(0, 1))
	_chest(Vector2(x1 - 0.6, -49.0), up, false)
	_wall_torch(Vector3(x1 - 0.05, up + 3.0, -53.0), Vector2(-1, 0), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, 10.0)
	_candle(Vector3(66.4, up + 0.9, -59.2), 0.3)
	# The flat roof (36.4): supplies in the north-west corner, a lookout's brazier and rack in the south-east.
	_lanes = D.NOBLE_ROOF_LANES
	var ry := fy + float(h[6]) + 0.4
	_crate(Vector3(53.8, ry, -59.7), 1.0)
	_crate(Vector3(55.1, ry, -59.8), 0.8)
	_crate(Vector3(53.9, ry + 1.0, -59.7), 0.7)
	_barrel(Vector3(53.8, ry, -58.2))
	_barrel(Vector3(54.8, ry, -58.6))
	_brazier(Vector3(68.2, ry, -30.7), true, 2.2, 9.0)
	_weapon_rack(Vector2(65.4, -30.1), ry, false)
	_lanes = []


## Commandery: a map table, weapon racks, chests, banners. The doors (west and south) keep their lines clear.
func _commandery(h: Array) -> void:
	var c := Vector2(h[1], h[2])
	var w: float = h[4]
	var d: float = h[5]
	var fy := _h(c.x, c.y)
	var x1 := c.x + w * 0.5 - 0.5
	var z0 := c.y - d * 0.5 + 0.5
	_lanes = D.COMMANDERY_LANES
	_overlay(TILE, Rect2(c.x - w * 0.5 + 0.5, z0, w - 1.0, d - 1.0), fy + 0.03, 0.0)
	_overlay(RUG_BLUE, Rect2(34.6, -23.4, 3.2, 4.8), fy + 0.03, 0.02)
	_table(Vector2(36.2, -21.7), fy, Vector2(2.2, 3.4), 0.95)
	_box(CANVAS, Transform3D(Basis(), Vector3(36.2, fy + 1.0, -21.7)), Vector3(2.0, 0.04, 3.2), false)
	for k in 6:
		_box([RED, IRON, CLOTH][k % 3], Transform3D(Basis(Vector3.UP, k), Vector3(36.2 + sin(k * 2.1) * 0.7, fy + 1.07, -21.7 + cos(k * 1.3) * 1.2)), Vector3(0.14, 0.12, 0.14), false)
	_candle(Vector3(35.4, fy + 0.97, -22.2), 0.28)
	for rx: float in [29.0, 31.0, 34.0]:
		_weapon_rack(Vector2(rx, z0 + 0.3), fy, false)
	_chest(Vector2(x1 - 0.5, -18.0), fy, true)
	_chest(Vector2(x1 - 0.5, -24.0), fy, true)
	_standard(Vector3(c.x + 3.0, fy + 6.2, z0 + 0.06), Vector2(0, 1), 1.8, 3.2)
	_shield(Vector3(x1 - 0.05, fy + 3.6, -21.0), Vector2(-1, 0))
	_lantern(Vector3(c.x, fy + 4.3, -21.0), 1.6)
	# The roof hatch (34.7 to 36.3, -19.3 to -17.7) drops onto the floor here: the table stands clear of it.
	_lanes = D.COMMANDERY_ROOF_LANES
	var ry := fy + float(h[6]) + 0.4
	for p: Vector2 in [Vector2(27.7, -25.4), Vector2(28.9, -25.4)]:
		_crate(Vector3(p.x, ry, p.y), 1.0)
	_crate(Vector3(27.9, ry + 1.0, -25.4), 0.8)
	_barrel(Vector3(27.5, ry, -24.0))
	_brazier(Vector3(27.8, ry, -17.0), true, 2.2, 9.0)
	_lanes = []


## A canopy bed: four posts, a red canopy and curtains, a mattress with a blue cover and pillows.
func _bed(c: Vector2, fy: float) -> void:
	if not _prop_ok(c, Vector2(1.3, 1.7)):
		return
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.35, c.y)), Vector3(2.0, 0.5, 2.8), true)
	_box(CANVAS, Transform3D(Basis(), Vector3(c.x, fy + 0.7, c.y)), Vector3(1.8, 0.2, 2.6), false)
	_box(RUG_BLUE, Transform3D(Basis(), Vector3(c.x, fy + 0.84, c.y + 0.4)), Vector3(1.85, 0.1, 1.7), false)
	for sx: float in [-1.0, 1.0]:
		_box(CLOTH, Transform3D(Basis(), Vector3(c.x + sx * 0.45, fy + 0.92, c.y - 1.0)), Vector3(0.7, 0.16, 0.4), false)
		for sz: float in [-1.0, 1.0]:
			_box(WOOD, Transform3D(Basis(), Vector3(c.x + sx * 0.98, fy + 1.3, c.y + sz * 1.38)), Vector3(0.12, 2.6, 0.12), false)
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 1.4, c.y - 1.45)), Vector3(2.0, 2.0, 0.12), false)
	_box(RED, Transform3D(Basis(), Vector3(c.x, fy + 2.62, c.y)), Vector3(2.1, 0.12, 2.9), false)
	for sx: float in [-1.0, 1.0]:
		_box(RED, Transform3D(Basis(), Vector3(c.x + sx * 1.04, fy + 1.9, c.y + 0.9)), Vector3(0.06, 1.4, 0.9), false)


## A framed portrait on a wall: gold frame, a dark panel, an ivory face and a red cross on the tabard.
func _portrait(at: Vector3, n: Vector2) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	_box(_gold(), Transform3D(b, at), Vector3(1.5, 2.0, 0.08), false)
	_box(DARK_STONE, Transform3D(b, at + b.z * 0.03), Vector3(1.3, 1.8, 0.06), false)
	_box(CLOTH, Transform3D(b, at + Vector3(0, 0.4, 0) + b.z * 0.07), Vector3(0.4, 0.46, 0.04), false)
	_box(CLOTH, Transform3D(b, at + Vector3(0, -0.4, 0) + b.z * 0.07), Vector3(0.9, 0.9, 0.04), false)
	_pattee(Transform3D(b, at + Vector3(0, -0.4, 0) + b.z * 0.1), 0.5, RED)


# ---- stage E1 follow-up: the Noble Tower and the Armoury Tower ----------------------------------

func _sack(foot: Vector3, s: float, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	_box(CANVAS, Transform3D(b, foot + Vector3(0, s * 0.3, 0)), Vector3(s * 0.8, s * 0.6, s * 0.6), true)
	_box(CANVAS, Transform3D(b, foot + Vector3(0, s * 0.68, 0)), Vector3(s * 0.5, s * 0.2, s * 0.4), false)
	_box(IRON, Transform3D(b, foot + Vector3(0, s * 0.6, 0)), Vector3(s * 0.52, s * 0.05, s * 0.42), false)


func _coin_pile(foot: Vector3) -> void:
	for k in 4:
		var r := 0.34 - 0.07 * k
		_box(_gold(), Transform3D(Basis(Vector3.UP, k * 0.7), foot + Vector3(0, 0.03 + 0.06 * k, 0)), Vector3(r * 2.0, 0.06, r * 2.0), false)


## A heavy locked chest: dark timber, iron bands, a gold padlock plate; faces `n`.
func _locked_chest(c: Vector2, fy: float, n: Vector2) -> void:
	var along_x := absf(n.y) > 0.5
	var sz := Vector3(1.1, 0.6, 0.7) if along_x else Vector3(0.7, 0.6, 1.1)
	if not _prop_ok(c, Vector2(sz.x, sz.z) * 0.5):
		return
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.3, c.y)), sz, true)
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.66, c.y)), Vector3(sz.x * 0.94, 0.12, sz.z * 0.88), false)
	for k: float in [-0.3, 0.3]:
		if along_x:
			_box(IRON, Transform3D(Basis(), Vector3(c.x + k * sz.x, fy + 0.34, c.y)), Vector3(0.08, 0.68, sz.z + 0.04), false)
		else:
			_box(IRON, Transform3D(Basis(), Vector3(c.x, fy + 0.34, c.y + k * sz.z)), Vector3(sz.x + 0.04, 0.68, 0.08), false)
	var depth := sz.z if along_x else sz.x
	_box(_gold(), Transform3D(b, Vector3(c.x, fy + 0.5, c.y) + b.z * depth * 0.5), Vector3(0.14, 0.2, 0.05), false)


## The Herald's strongbox: an iron coffer on a stone plinth, a gold lock, a cross pattee on its lid; faces `n`.
func _strongbox(c: Vector2, fy: float, n: Vector2) -> void:
	if not _prop_ok(c, Vector2(0.6, 0.8)):
		return
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	_box(DARK_STONE, Transform3D(b, Vector3(c.x, fy + 0.12, c.y)), Vector3(1.7, 0.24, 1.3), true)
	_box(IRON, Transform3D(b, Vector3(c.x, fy + 0.66, c.y)), Vector3(1.4, 0.84, 1.0), true)
	_box(WOOD, Transform3D(b, Vector3(c.x, fy + 0.66, c.y)), Vector3(1.0, 0.2, 1.04), false)
	_box(IRON, Transform3D(b, Vector3(c.x, fy + 1.12, c.y)), Vector3(1.3, 0.08, 0.9), false)
	_box(_gold(), Transform3D(b, Vector3(c.x, fy + 0.85, c.y) + b.z * 0.52), Vector3(0.28, 0.22, 0.06), false)
	_pattee(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, fy + 1.17, c.y)), 0.5, RED)


## The Noble Tower: the Herald's strongroom at 24 (8 x 8 m, ceiling 29) and the noble's study at 36.4 (the ring round the
## stair's post, under the climbing steps).
func _noble_tower() -> void:
	var ht: Dictionary = L.HOLLOW_TOWERS[1]
	var t: Array = L.TOWERS[int(ht.tower)]
	var c := Vector2(t[0], t[1])
	var h: float = float(t[2]) - float(ht.wall)
	var fy: float = ht.floor
	var x0 := c.x - h
	var x1 := c.x + h
	var z0 := c.y - h
	var z1 := c.y + h
	_lanes = [[Vector2(c.x - 5.2, c.y), Vector2(c.x, c.y)]]
	_overlay(TILE, Rect2(x0, z0, h * 2.0, h * 2.0), fy - 0.02, 0.0)
	_overlay(RUG_RED, Rect2(c.x + 0.8, c.y - 1.5, 3.0, 3.0), fy - 0.01, 0.0)
	_strongbox(Vector2(x1 - 1.2, c.y - 1.9), fy, Vector2(-1, 0))
	_coin_pile(Vector3(x1 - 1.0, fy, c.y + 1.2))
	_coin_pile(Vector3(x1 - 1.8, fy, c.y + 2.2))
	_standard(Vector3(x1 - 0.06, fy + 4.4, c.y - 1.9), Vector2(-1, 0), 2.0, 3.2)
	for cx: float in [c.x - 2.8, c.x - 1.0, c.x + 0.8, c.x + 2.6]:
		_locked_chest(Vector2(cx, z0 + 0.5), fy, Vector2(0, 1))
	_locked_chest(Vector2(c.x - 0.2, z1 - 0.5), fy, Vector2(0, -1))
	_locked_chest(Vector2(c.x + 3.0, z1 - 0.5), fy, Vector2(0, -1))
	var k := 0
	for sx: float in [c.x - 3.3, c.x - 2.5, c.x - 1.7]:
		_sack(Vector3(sx, fy, z1 - 0.5), 0.8, 0.3 * k)
		k += 1
	_sack(Vector3(c.x - 2.9, fy + 0.5, z1 - 0.5), 0.7, 0.9)
	_sack(Vector3(c.x + 1.6, fy, z1 - 0.5), 0.8, 0.5)
	for tx: float in [c.x - 2.0, c.x + 2.0]:
		_wall_torch(Vector3(tx, fy + 3.0, z0 + 0.05), Vector2(0, 1), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, 9.0)
		_wall_torch(Vector3(tx, fy + 3.0, z1 - 0.05), Vector2(0, -1), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, 9.0)
	_light(Vector3(x1 - 2.4, fy + 1.8, c.y - 1.9), D.SHRINE_LIGHT, 1.6, 5.0)
	# The study at 36.4: a writing desk with books and candles, a bookcase and a cross shield, torches on the ring wall.
	var sy: float = ht.spiral.from
	_lanes = [[Vector2(c.x - 5.2, c.y), Vector2(c.x - 2.3, c.y - 1.1)]]
	_table(Vector2(c.x + 2.7, c.y), sy, Vector2(0.7, 1.5), 0.95)
	_box(RUG_RED, Transform3D(Basis(), Vector3(c.x + 2.7, sy + 1.0, c.y + 0.3)), Vector3(0.5, 0.03, 0.8), false)
	_candle(Vector3(c.x + 2.7, sy + 0.97, c.y - 0.5), 0.3)
	_candle(Vector3(c.x + 2.6, sy + 0.97, c.y + 0.6), 0.22)
	_bookcase(Vector2(c.x, c.y + 3.05), sy, Vector2(0, -1), 1.8)
	_shield(Vector3(c.x + 3.3, sy + 1.9, c.y - 1.2), Vector2(-0.97, 0.3))
	for a: float in [40.0, 110.0]:
		var ar := deg_to_rad(a)
		_wall_torch(Vector3(c.x + cos(ar) * 3.33, sy + 2.3, c.y + sin(ar) * 3.33), Vector2(-cos(ar), -sin(ar)), true, D.FLOOR_LIGHT_COLOR, D.STAIR_LIGHT_ENERGY, D.STAIR_LIGHT_RANGE)
	_light(Vector3(c.x + 2.4, sy + 1.6, c.y), D.SHRINE_LIGHT, 1.8, 5.0)
	_lanes = []


## The Armoury Tower's lower room (12 to 24): weapon racks, armour stands, spear barrels and cross shields round the
## stair's post, under the climbing steps (the stair's foot is at 120 degrees; its first pass is low from 120 to 200).
func _armoury_tower() -> void:
	var ht: Dictionary = L.HOLLOW_TOWERS[2]
	var t: Array = L.TOWERS[int(ht.tower)]
	var c := Vector2(t[0], t[1])
	var fy: float = ht.floor
	_lanes = [[Vector2(c.x, c.y + 5.0), Vector2(c.x, c.y + 3.2), Vector2(c.x - 1.4, c.y + 2.5)]]
	_weapon_rack(Vector2(c.x, c.y - 3.45), fy, false)
	_weapon_rack(Vector2(c.x + 3.4, c.y), fy, true)
	for a: float in [235.0, 315.0]:
		var ar := deg_to_rad(a)
		_armour_stand(Vector2(c.x + cos(ar) * 3.1, c.y + sin(ar) * 3.1), fy, Vector2(-cos(ar), -sin(ar)))
	for a: float in [45.0, 345.0]:
		var ar2 := deg_to_rad(a)
		var p := Vector3(c.x + cos(ar2) * 3.1, fy, c.y + sin(ar2) * 3.1)
		if _prop_ok(Vector2(p.x, p.z), Vector2(0.45, 0.45)):
			_cylinder(WOOD, p, 0.4, 0.5, 8, false)
			_collision_cylinder(p, 0.42, 0.9)
			for j in 5:
				var q := p + Vector3(cos(j * 1.26) * 0.2, 0.3, sin(j * 1.26) * 0.2)
				_box(WOOD, Transform3D(Basis(), q + Vector3(0, 0.6, 0)), Vector3(0.05, 1.8, 0.05), false)
				_box(IRON, Transform3D(Basis(), q + Vector3(0, 1.6, 0)), Vector3(0.08, 0.3, 0.08), false)
	for a: float in [258.0, 282.0]:
		var ar3 := deg_to_rad(a)
		_shield(Vector3(c.x + cos(ar3) * 3.75, fy + 3.05, c.y + sin(ar3) * 3.75), Vector2(-cos(ar3), -sin(ar3)))
	for a: float in [20.0, 300.0, 250.0, 60.0]:
		var ar4 := deg_to_rad(a)
		_wall_torch(Vector3(c.x + cos(ar4) * 3.72, fy + 2.5, c.y + sin(ar4) * 3.72), Vector2(-cos(ar4), -sin(ar4)), true, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, 9.0)
	_lanes = []


# ======================================================================================================
# ---- stage E2: the B1 underground (crypt, vault, experiment hall, Reliquary, Gaol, Cistern, Ossuary,
# ---- Ritual Chamber, Processional, sewers). Everything here is merged geometry; the pieces with
# ---- collision keep D.LANE_CLEAR from the walk lines (door to hub); bars and chains are dressing only.
# ======================================================================================================

## Where a room's walk lines meet (default: its centre).
const ROOM_HUB := {
	"Gaol": Vector2(52.0, -12.0), "GaolersRoom": Vector2(52.0, -23.0), "Ossuary": Vector2(-43.0, -36.0),
	"RitualChamber": Vector2(20.8, -60.9), "Cistern": Vector2(80.0, 22.0),
}
## Wall torches per underground room (a flame you see and a real light each).
const ROOM_SCONCES := {
	"CulvertChamber": 4, "StablesShaft": 4, "CryptHall": 4, "Vault": 3, "ExperimentHall": 3, "Reliquary": 6,
	"Cistern": 3, "Gaol": 4, "GaolersRoom": 2, "Ossuary": 0, "RitualChamber": 2,
}
## Walls a room keeps free of wall torches (its lever, niches, shelves).
const ROOM_SKIP := {"GaolersRoom": ["e"], "Vault": ["e", "w"], "CryptHall": ["s"]}
const TUNNELS_DRESSED := ["CulvertsA", "CulvertsB", "CulvertsC", "Undercroft", "GaolPassage", "MiddenDrain", "DepthsWest", "DepthsMid"]
const GREEN_LIGHT_ENERGY := 2.6
const DRAIN_LIGHT_ENERGY := 1.4   # the sewer's slime only glows faintly
const SewerSlime := preload("res://game/world/sewer_slime.gd")
const Atmos := preload("res://game/world/crypt_atmosphere.gd")
var _sheet_mat: ShaderMaterial
var _stream_mat: ShaderMaterial
var _pool_mat: ShaderMaterial

var _mats := {}
var _texs := {}
var _rng := RandomNumberGenerator.new()
var _light_n := 0


# ---- materials ----------------------------------------------------------------------------------

func _um(key: String) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.resource_name = key
	match key:
		"bone":
			m.albedo_color = Color(0.74, 0.68, 0.54)
			m.roughness = 0.95
		"void":
			m.albedo_color = Color(0.015, 0.015, 0.02)
			m.roughness = 1.0
		"glow":
			m.albedo_color = Color(0.1, 0.32, 0.14)
			m.emission_enabled = true
			m.emission = StoneGlow.EMISSION
			m.emission_energy_multiplier = 2.2
		"vein":
			m.albedo_color = Color(0.1, 0.3, 0.13)
			m.emission_enabled = true
			m.emission = StoneGlow.EMISSION
			m.emission_energy_multiplier = 1.0
		"crystal":
			m.albedo_color = Color(0.12, 0.45, 0.2)
			m.roughness = 0.6
			m.metallic_specular = 0.2
			m.emission_enabled = true
			m.emission = StoneGlow.EMISSION
			m.emission_energy_multiplier = 1.5
		"fluid":
			m.albedo_color = Color(0.25, 0.85, 0.35, 0.5)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.2
			m.emission_enabled = true
			m.emission = Color(0.3, 0.9, 0.4)
			m.emission_energy_multiplier = 1.1
		"glass":
			m.albedo_color = Color(0.75, 0.9, 0.85, 0.14)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.05
		"runoff":
			m.albedo_color = Color(0.3, 0.8, 0.35, 0.42)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.emission_enabled = true
			m.emission = Color(0.3, 0.9, 0.4)
			m.emission_energy_multiplier = 0.8
		"slime":
			m.albedo_color = Color(0.09, 0.2, 0.09)
			m.roughness = 0.25
			m.emission_enabled = true
			m.emission = StoneGlow.EMISSION
			m.emission_energy_multiplier = 0.3
		"blood":
			m.albedo_color = Color(0.26, 0.04, 0.04)
			m.roughness = 0.6
		"straw":
			m.albedo_color = Color(0.5, 0.41, 0.2)
			m.roughness = 1.0
		"homunculus":
			m.albedo_color = Color(0.04, 0.1, 0.06)
			m.roughness = 0.6
			m.emission_enabled = true
			m.emission = StoneGlow.EMISSION
			m.emission_energy_multiplier = 0.15
		"rust":
			m.albedo_color = Color(0.3, 0.17, 0.1)
			m.roughness = 0.8
			m.metallic = 0.3
		"water_dark":
			m.albedo_color = Color(0.02, 0.05, 0.04)
	_mats[key] = m
	return m


## A seamless-ish 128 px texture of black faceted stone: dark tones in blocks, and (for the emission map) bright
## green veins that wander across it. Triplanar, so the merged meshes need no UVs.
func _vein_tex(emit: bool) -> ImageTexture:
	var key := "veinE" if emit else "veinA"
	if _texs.has(key):
		return _texs[key]
	var n := 128
	var r := RandomNumberGenerator.new()
	r.seed = 4417
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var tone := []
	for i in 64:
		tone.append(r.randf_range(0.65, 1.35))
	var veins: Array = []
	for v in 9:
		var p := Vector2(r.randf() * n, r.randf() * n)
		var dir := r.randf() * TAU
		for s in 80:
			dir += r.randf_range(-0.55, 0.55)
			p += Vector2.from_angle(dir) * 1.3
			veins.append(p)
			if s % 20 == 19 and r.randf() < 0.6:
				var q := p
				var d2 := dir + r.randf_range(-1.2, 1.2)
				for t in 18:
					d2 += r.randf_range(-0.5, 0.5)
					q += Vector2.from_angle(d2) * 1.3
					veins.append(q)
	var vmap := {}
	for p: Vector2 in veins:
		var xi := posmod(int(p.x), n)
		var yi := posmod(int(p.y), n)
		vmap[Vector2i(xi, yi)] = 1.0
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k := Vector2i(posmod(xi + o.x, n), posmod(yi + o.y, n))
			if not vmap.has(k):
				vmap[k] = 0.35
	for y in n:
		for x in n:
			var t: float = tone[(y / 16) * 8 + (x / 16)]
			var vv: float = vmap.get(Vector2i(x, y), 0.0)
			if emit:
				img.set_pixel(x, y, Color(StoneGlow.EMISSION.r * vv, StoneGlow.EMISSION.g * vv, StoneGlow.EMISSION.b * vv))
			else:
				var g := 0.055 * t + r.randf() * 0.012
				img.set_pixel(x, y, Color(g, g * 0.95, g * 1.25).lerp(Color(0.08, 0.3, 0.12), vv * 0.5))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_texs[key] = tex
	return tex


# ---- primitives: oriented boxes, frustums, ellipsoids, tubes -------------------------------------

func _bb(mat: Material, at: Vector3, basis: Basis, off: Vector3, size: Vector3, collide := false) -> void:
	_box(mat, Transform3D(basis, at + basis * off), size, collide)


func _bx(mat: Material, at: Vector3, yaw: float, off: Vector3, size: Vector3, collide := false) -> void:
	_bb(mat, at, Basis(Vector3.UP, yaw), off, size, collide)


## A (truncated) cone standing on `foot`, tilted by `basis`; `r1` 0 makes a point. Flat shaded.
func _frustum(mat: Material, foot: Vector3, r0: float, r1: float, h: float, segs: int, basis := Basis(), cap_bottom := false) -> void:
	var st := _st(mat, foot)
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var b0 := foot + basis * Vector3(cos(a0) * r0, 0, sin(a0) * r0)
		var b1 := foot + basis * Vector3(cos(a1) * r0, 0, sin(a1) * r0)
		var t0 := foot + basis * Vector3(cos(a0) * r1, h, sin(a0) * r1)
		var t1 := foot + basis * Vector3(cos(a1) * r1, h, sin(a1) * r1)
		_quad(st, b1, b0, t0, t1)
		_tri(st, foot + basis * Vector3(0, h, 0), t1, t0)
		if cap_bottom:
			_tri(st, foot, b0, b1)


func _ellipsoid(mat: Material, c: Vector3, r: Vector3, segs := 8, rings := 5, basis := Basis()) -> void:
	var st := _st(mat, c)
	for i in rings:
		var t0 := PI * i / rings
		var t1 := PI * (i + 1) / rings
		for j in segs:
			var l0 := TAU * j / segs
			var l1 := TAU * (j + 1) / segs
			var p00 := c + basis * Vector3(cos(l0) * sin(t0) * r.x, cos(t0) * r.y, sin(l0) * sin(t0) * r.z)
			var p10 := c + basis * Vector3(cos(l1) * sin(t0) * r.x, cos(t0) * r.y, sin(l1) * sin(t0) * r.z)
			var p11 := c + basis * Vector3(cos(l1) * sin(t1) * r.x, cos(t1) * r.y, sin(l1) * sin(t1) * r.z)
			var p01 := c + basis * Vector3(cos(l0) * sin(t1) * r.x, cos(t1) * r.y, sin(l0) * sin(t1) * r.z)
			_quad(st, p00, p10, p11, p01)


## A straight round bar from a to b (pipes, rods).
func _tube(mat: Material, a: Vector3, b: Vector3, r: float, segs := 6) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	var yv := d.normalized()
	var xv := yv.cross(Vector3.UP if absf(yv.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT).normalized()
	var zv := xv.cross(yv)
	_frustum(mat, a, r, r, d.length(), segs, Basis(xv, yv, zv), true)


func _flat(mat: Material, c: Vector2, y: float, size: Vector2, yaw := 0.0, lift := 0.025) -> void:
	_bx(mat, Vector3(c.x, y, c.y), yaw, Vector3(0, lift, 0), Vector3(size.x, 0.03, size.y))


## Where a point on a room's wall is: [xz on the inner face, the normal pointing into the room].
func _wp(c: Vector2, w: float, d: float, side: String, off: float) -> Array:
	match side:
		"n":
			return [Vector2(c.x + off, c.y - d * 0.5), Vector2(0, 1)]
		"s":
			return [Vector2(c.x + off, c.y + d * 0.5), Vector2(0, -1)]
		"e":
			return [Vector2(c.x + w * 0.5, c.y + off), Vector2(-1, 0)]
	return [Vector2(c.x - w * 0.5, c.y + off), Vector2(1, 0)]


func _yaw_of(n: Vector2) -> float:
	return atan2(n.x, n.y)


func _door_clear(doors: Array, side: String, off: float, margin: float) -> bool:
	for dr: Array in doors:
		if dr[0] == side and absf(off - float(dr[1])) < float(dr[2]) * 0.5 + margin:
			return false
	return true


## Wall torches along the walls, away from the doorways: up to `n_max`, spread over the walls.
func _sconces(c: Vector2, fy: float, w: float, d: float, hh: float, doors: Array, n_max: int, col: Color, reach: float, skip: Array = []) -> void:
	var cand: Array = []
	for f: float in [0.2, 0.8, 0.5]:
		for side: String in ["n", "s", "e", "w"]:
			if side in skip:
				continue
			var len_ := w if side == "n" or side == "s" else d
			var off := lerpf(-len_ * 0.5, len_ * 0.5, f)
			if _door_clear(doors, side, off, 1.3):
				cand.append([side, off])
	for i in mini(n_max, cand.size()):
		var wp := _wp(c, w, d, cand[i][0], cand[i][1])
		var p: Vector2 = wp[0]
		_wall_torch(Vector3(p.x, fy + minf(hh - 0.9, 2.3), p.y), wp[1], true, col, D.TORCH_ENERGY, reach)


# ---- pieces --------------------------------------------------------------------------------------

func _chain_v(x: float, z: float, y_top: float, y_bot: float) -> void:
	var len_ := y_top - y_bot
	if len_ < 0.1:
		return
	_box(IRON, Transform3D(Basis(), Vector3(x, (y_top + y_bot) * 0.5, z)), Vector3(0.025, len_, 0.025), false)
	for k in int(len_ / 0.2):
		_box(IRON, Transform3D(Basis(Vector3.UP, (k % 2) * PI * 0.5), Vector3(x, y_bot + 0.1 + k * 0.2, z)), Vector3(0.1, 0.06, 0.03), false)


func _candles(at: Vector3, n: int, spread: float, lit: bool) -> void:
	_box(CLOTH, Transform3D(Basis(), at + Vector3(0, 0.01, 0)), Vector3(spread * 2.0 + 0.1, 0.03, spread * 2.0 + 0.1), false)
	for k in n:
		var a := _rng.randf() * TAU
		var rr := _rng.randf() * spread
		_candle(at + Vector3(cos(a) * rr, 0.02, sin(a) * rr), _rng.randf_range(0.12, 0.34))
	if lit:
		_light(at + Vector3(0, 0.7, 0), Color(1.0, 0.68, 0.36), 1.5, 6.0)


func _skull(at: Vector3, yaw: float, s := 1.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	_ellipsoid(_um("bone"), at + Vector3(0, 0.09 * s, 0), Vector3(0.085, 0.09, 0.095) * s, 6, 4, b)
	_bb(_um("bone"), at, b, Vector3(0, 0.03 * s, 0.05 * s), Vector3(0.09, 0.05, 0.08) * s)
	for sx: float in [-1.0, 1.0]:
		_bb(_um("void"), at, b, Vector3(sx * 0.035 * s, 0.1 * s, 0.083 * s), Vector3(0.04, 0.04, 0.025) * s)


func _long_bone(at: Vector3, yaw: float, len_: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	_bb(_um("bone"), at, b, Vector3(0, 0.03, 0), Vector3(len_, 0.04, 0.045))
	for sx: float in [-1.0, 1.0]:
		_bb(_um("bone"), at, b, Vector3(sx * len_ * 0.5, 0.035, 0.02), Vector3(0.09, 0.06, 0.08))


## A heap of skulls and bones about `at`.
func _bone_pile(at: Vector3, r: float, n: int) -> void:
	_frustum(_um("bone"), at, r, r * 0.3, r * 0.4, 7)
	for k in n:
		var a := _rng.randf() * TAU
		var rr := _rng.randf() * r * 0.85
		var p := at + Vector3(cos(a) * rr, r * 0.4 * (1.0 - rr / r) * 0.9, sin(a) * rr)
		if k % 3 == 0:
			_skull(p, _rng.randf() * TAU, _rng.randf_range(0.9, 1.2))
		else:
			_long_bone(p + Vector3(0, 0.02, 0), _rng.randf() * TAU, _rng.randf_range(0.3, 0.5))


## A wall niche packed with skulls. `at` is on the wall's inner face (floor level), `yaw` faces into the room.
func _skull_niche(at: Vector3, yaw: float, w: float, h: float) -> void:
	_bx(_um("void"), at, yaw, Vector3(0, 0.12 + h * 0.5, 0.04), Vector3(w, h, 0.06))
	for sx: float in [-1.0, 1.0]:
		_bx(DARK_STONE, at, yaw, Vector3(sx * (w * 0.5 + 0.08), 0.12 + h * 0.5, 0.12), Vector3(0.16, h + 0.2, 0.24))
	_bx(DARK_STONE, at, yaw, Vector3(0, 0.12 + h + 0.1, 0.12), Vector3(w + 0.4, 0.2, 0.26))
	_bx(DARK_STONE, at, yaw, Vector3(0, 0.07, 0.14), Vector3(w + 0.4, 0.14, 0.3))
	var cols := int((w - 0.1) / 0.24)
	var rows := int((h - 0.1) / 0.24)
	for rr in rows:
		for cc in cols:
			var x := (cc - (cols - 1) * 0.5) * 0.24 + (0.06 if rr % 2 == 1 else 0.0)
			if absf(x) > w * 0.5 - 0.08:
				continue
			_skull(at + Basis(Vector3.UP, yaw) * Vector3(x, 0.16 + rr * 0.24, 0.1), yaw + _rng.randf_range(-0.3, 0.3), 1.0)


func _hanging_cage(top: Vector3, drop: float, remains: bool, glow: bool) -> void:
	_box(IRON, Transform3D(Basis(), top - Vector3(0, drop * 0.5, 0)), Vector3(0.04, drop, 0.04), false)
	var base := top - Vector3(0, drop + 1.45, 0)
	_frustum(IRON, base, 0.44, 0.44, 0.05, 8, Basis(), true)
	_frustum(IRON, base + Vector3(0, 1.3, 0), 0.46, 0.05, 0.22, 8)
	for k in 8:
		var a := TAU * k / 8.0
		_box(IRON, Transform3D(Basis(), base + Vector3(cos(a) * 0.43, 0.7, sin(a) * 0.43)), Vector3(0.035, 1.3, 0.035), false)
	for y: float in [0.35, 0.8, 1.2]:
		_frustum(IRON, base + Vector3(0, y, 0), 0.45, 0.45, 0.03, 8)
	if remains:
		_skull(base + Vector3(0, 1.0, 0), 0.0, 1.1)
		_box(_um("bone"), Transform3D(Basis(), base + Vector3(0, 0.78, 0)), Vector3(0.05, 0.4, 0.05), false)
		for k in 3:
			_box(_um("bone"), Transform3D(Basis(), base + Vector3(0, 0.9 - k * 0.1, 0.0)), Vector3(0.32 - k * 0.04, 0.03, 0.16), false)
		_box(_um("bone"), Transform3D(Basis(), base + Vector3(0, 0.38, 0)), Vector3(0.3, 0.08, 0.15), false)
		_box(_um("bone"), Transform3D(Basis(Vector3.UP, 0.4), base + Vector3(0.1, 0.12, 0.1)), Vector3(0.5, 0.04, 0.05), false)
		if glow:
			_box(_um("vein"), Transform3D(Basis(), base + Vector3(0, 0.78, 0.04)), Vector3(0.02, 0.4, 0.02), false)
			for k in 3:
				_box(_um("vein"), Transform3D(Basis(), base + Vector3(0, 0.9 - k * 0.1, 0.09)), Vector3(0.26 - k * 0.04, 0.02, 0.02), false)


## A hooded knight in robes, hands on a sword point-down. `at` is the floor centre, it faces local +z. `s` scales it.
func _hooded_statue(at: Vector3, yaw: float, s: float, glow: bool, collide: bool) -> void:
	var b := Basis(Vector3.UP, yaw)
	_bb(STONE, at, b, Vector3(0, 0.15 * s, 0), Vector3(0.95, 0.3, 0.95) * s)
	_frustum(DARK_STONE, at + Vector3(0, 0.3 * s, 0), 0.4 * s, 0.27 * s, 1.25 * s, 6, b)
	_bb(DARK_STONE, at, b, Vector3(0, 1.62 * s, 0), Vector3(0.66, 0.22, 0.32) * s)
	_ellipsoid(DARK_STONE, at + b * Vector3(0, 1.95 * s, 0), Vector3(0.2, 0.24, 0.21) * s, 6, 4, b)
	_frustum(DARK_STONE, at + Vector3(0, 1.8 * s, 0), 0.25 * s, 0.1 * s, 0.5 * s, 6, b)
	_bb(_um("void"), at, b, Vector3(0, 1.95 * s, 0.2 * s), Vector3(0.16, 0.16, 0.06) * s)
	_bb(IRON, at, b, Vector3(0, 0.95 * s, 0.34 * s), Vector3(0.05, 1.3, 0.025) * s)
	_bb(IRON, at, b, Vector3(0, 1.58 * s, 0.34 * s), Vector3(0.42, 0.06, 0.05) * s)
	_bb(DARK_STONE, at, b, Vector3(0, 1.47 * s, 0.3 * s), Vector3(0.34, 0.14, 0.14) * s)
	if glow:
		for sx: float in [-1.0, 1.0]:
			_bb(_um("vein"), at, b, Vector3(sx * 0.13 * s, 0.9 * s, 0.31 * s), Vector3(0.04, 0.8, 0.02) * s)
		_bb(_um("vein"), at, b, Vector3(0, 0.5 * s, 0.4 * s), Vector3(0.3, 0.3, 0.02) * s)
		_flat(_um("slime"), Vector2(at.x, at.z), at.y, Vector2(1.2, 1.2) * s, yaw)
	if collide:
		_collision_cylinder(at, 0.42 * s, 2.3 * s)


func _sarcophagus(at: Vector3, yaw: float, glow: bool, candles: bool, lit_candles := false) -> void:
	var b := Basis(Vector3.UP, yaw)
	_bb(STONE, at, b, Vector3(0, 0.45, 0), Vector3(1.4, 0.9, 2.4), true)
	_bb(DARK_STONE, at, b, Vector3(0, 0.62, 0), Vector3(1.56, 0.12, 2.56))
	_bb(DARK_STONE, at, b, Vector3(0, 0.98, 0), Vector3(1.2, 0.14, 2.2))
	# the effigy: a knight lying with his hands on a sword
	_bb(STONE, at, b, Vector3(0, 1.13, -0.1), Vector3(0.5, 0.16, 1.5))
	_ellipsoid(STONE, at + b * Vector3(0, 1.22, 0.92), Vector3(0.17, 0.12, 0.2), 6, 4, b)
	_bb(IRON, at, b, Vector3(0, 1.23, -0.05), Vector3(0.05, 0.03, 1.1))
	if glow:
		_bb(_um("vein"), at, b, Vector3(0.1, 1.06, 0.1), Vector3(0.03, 0.04, 1.6))
		_bb(_um("vein"), at, b, Vector3(0.7, 0.5, 0.2), Vector3(0.02, 0.6, 0.03))
	if candles:
		_candles(at + b * Vector3(0.0, 1.06, 1.0), 3, 0.18, lit_candles)


func _tank(at: Vector3, r: float, h: float, ceil_y: float, lit: bool, k: int) -> void:
	_frustum(IRON, at, r + 0.22, r + 0.14, 0.45, 10, Basis(), true)
	_frustum(_um("fluid"), at + Vector3(0, 0.5, 0), r - 0.06, r - 0.06, h - 0.1, 10)
	_frustum(_um("glass"), at + Vector3(0, 0.45, 0), r, r, h, 10)
	for a: float in [0.0, PI * 0.5, PI, PI * 1.5]:
		_box(IRON, Transform3D(Basis(Vector3.UP, a), at + Vector3(cos(a) * (r + 0.02), 0.45 + h * 0.5, sin(a) * (r + 0.02))), Vector3(0.07, h, 0.07), false)
	for y: float in [0.3, 0.55]:
		_frustum(IRON, at + Vector3(0, 0.45 + h * y, 0), r + 0.04, r + 0.04, 0.06, 10)
	# the thing inside
	var body := at + Vector3(0, 0.5 + h * 0.5, 0)
	_ellipsoid(_um("homunculus"), body, Vector3(0.3, 0.62, 0.22), 7, 5)
	_ellipsoid(_um("homunculus"), body + Vector3(0, 0.78, 0.0), Vector3(0.17, 0.2, 0.17), 6, 4)
	for sx: float in [-1.0, 1.0]:
		_box(_um("homunculus"), Transform3D(Basis(Vector3.BACK, sx * 0.3), body + Vector3(sx * 0.4, 0.2, 0.0)), Vector3(0.1, 0.8, 0.1), false)
		_box(_um("homunculus"), Transform3D(Basis(Vector3.BACK, sx * 0.1), body + Vector3(sx * 0.14, -0.9, 0.0)), Vector3(0.14, 0.9, 0.14), false)
	_frustum(IRON, at + Vector3(0, 0.45 + h, 0), r + 0.14, r + 0.06, 0.3, 10, Basis(), true)
	var top_y := at.y + 0.75 + h
	_box(IRON, Transform3D(Basis(), Vector3(at.x, (top_y + ceil_y) * 0.5, at.z)), Vector3(0.24, ceil_y - top_y, 0.24), false)
	_collision_cylinder(at, r + 0.22, h + 0.8)
	if lit:
		_light(at + Vector3(0, 0.5 + h * 0.5, 0), StoneGlow.LIGHT, GREEN_LIGHT_ENERGY, 8.0)


func _op_table(at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_bb(WOOD, at, b, Vector3(sx * 0.38, 0.4, sz * 0.95), Vector3(0.12, 0.8, 0.12))
	_bb(PLANK, at, b, Vector3(0, 0.86, 0), Vector3(0.95, 0.12, 2.3), true)
	_bb(CLOTH, at, b, Vector3(0, 0.93, 0.15), Vector3(0.8, 0.03, 1.5))
	_bb(_um("blood"), at, b, Vector3(0.1, 0.95, 0.1), Vector3(0.5, 0.02, 0.7))
	for sz: float in [-0.5, 0.2, 0.7]:
		_bb(IRON, at, b, Vector3(0, 0.96, sz), Vector3(1.0, 0.03, 0.08))
	_bb(_um("blood"), at, b, Vector3(0.6, 0.45, 0.4), Vector3(0.05, 0.5, 0.3))


func _iron_cage(at: Vector3, yaw: float, w: float, h: float, remains: bool) -> void:
	var b := Basis(Vector3.UP, yaw)
	_bb(IRON, at, b, Vector3(0, 0.05, 0), Vector3(w, 0.1, w))
	_bb(IRON, at, b, Vector3(0, h, 0), Vector3(w, 0.1, w))
	var n := int(w / 0.2)
	for i in n + 1:
		var x := -w * 0.5 + 0.03 + (w - 0.06) * i / n
		for sz: float in [-1.0, 1.0]:
			_bb(IRON, at, b, Vector3(x, h * 0.5, sz * (w * 0.5 - 0.03)), Vector3(0.04, h, 0.04))
			_bb(IRON, at, b, Vector3(sz * (w * 0.5 - 0.03), h * 0.5, x), Vector3(0.04, h, 0.04))
	for y: float in [0.5, h * 0.6]:
		for sz: float in [-1.0, 1.0]:
			_bb(IRON, at, b, Vector3(0, y, sz * (w * 0.5 - 0.03)), Vector3(w, 0.05, 0.05))
			_bb(IRON, at, b, Vector3(sz * (w * 0.5 - 0.03), y, 0), Vector3(0.05, 0.05, w))
	_collision_box(Transform3D(b, at + Vector3(0, h * 0.5, 0)), Vector3(w, h, w))
	if remains:
		_bone_pile(at + Vector3(0, 0.1, 0), w * 0.3, 5)


func _stocks(at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	_bb(WOOD, at, b, Vector3(0, 0.12, 0), Vector3(2.4, 0.24, 1.1), true)
	for sx: float in [-1.0, 1.0]:
		_bb(WOOD, at, b, Vector3(sx * 1.05, 1.0, 0), Vector3(0.14, 1.5, 0.2))
	_bb(PLANK, at, b, Vector3(0, 1.45, 0), Vector3(2.3, 0.14, 0.2))
	_bb(PLANK, at, b, Vector3(0, 1.1, 0), Vector3(2.1, 0.14, 0.2))
	for sx: float in [-0.5, 0.0, 0.5]:
		_bb(_um("void"), at, b, Vector3(sx, 1.275, 0.11), Vector3(0.18, 0.16, 0.04))
	_chain_v(at.x + b.x.x * -0.95 + b.z.x * 0.2, at.z + b.x.z * -0.95 + b.z.z * 0.2, at.y + 1.0, at.y + 0.3)


## A row of iron bars standing between a and b (floor points), `h` high. Dressing only: no collision.
## `gaps`: spans [t0, t1] (0..1 along the row) left open (a cell door).
func _bars_row(a: Vector3, bb: Vector3, h: float, gaps: Array = [], spacing := 0.16) -> void:
	var len_ := Vector2(bb.x - a.x, bb.z - a.z).length()
	if len_ < 0.2:
		return
	var yaw := atan2(bb.x - a.x, bb.z - a.z) + PI * 0.5
	var n := int(len_ / spacing)
	var dir := (bb - a) / len_
	for i in n + 1:
		var t := float(i) / n
		var open := false
		for g: Array in gaps:
			if t > g[0] and t < g[1]:
				open = true
		if open:
			continue
		_box(IRON, Transform3D(Basis(Vector3.UP, yaw), a + dir * len_ * t + Vector3(0, h * 0.5, 0)), Vector3(0.035, h, 0.035), false)
	for y: float in [0.15, h * 0.5, h - 0.08]:
		var t0 := 0.0
		var spans: Array = []
		for g: Array in gaps:
			spans.append([t0, g[0]])
			t0 = g[1]
		spans.append([t0, 1.0])
		for sp: Array in spans:
			if sp[1] - sp[0] < 0.01:
				continue
			var m: Vector3 = a + dir * len_ * (sp[0] + sp[1]) * 0.5
			_box(IRON, Transform3D(Basis(Vector3.UP, yaw + PI * 0.5), m + Vector3(0, y, 0)), Vector3(0.05, 0.05, len_ * (sp[1] - sp[0])), false)


func _crystals(at: Vector3, n: int, sc: float, light: bool) -> void:
	_ellipsoid(DARK_STONE, at + Vector3(0, 0.05, 0), Vector3(0.45, 0.2, 0.4) * sc, 7, 3)
	for k in n:
		var a := _rng.randf() * TAU
		var rr := _rng.randf_range(0.0, 0.32) * sc
		var h := _rng.randf_range(0.5, 1.4) * sc
		var rad := _rng.randf_range(0.07, 0.13) * sc
		var tb := Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), 0, _rng.randf_range(-0.4, 0.4)))
		var foot := at + Vector3(cos(a) * rr, 0.05, sin(a) * rr)
		_frustum(_um("crystal"), foot, rad, rad * 0.8, h * 0.7, 5, tb)
		_frustum(_um("crystal"), foot + tb * Vector3(0, h * 0.7, 0), rad * 0.8, 0.0, h * 0.3, 5, tb)
	if light:
		_light(at + Vector3(0, 0.8 * sc, 0), StoneGlow.LIGHT, GREEN_LIGHT_ENERGY, 7.0)


func _mushrooms(at: Vector3, n: int) -> void:
	for k in n:
		var a := _rng.randf() * TAU
		var p := at + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.0, 0.6)
		var h := _rng.randf_range(0.2, 0.55)
		_frustum(_um("slime"), p, 0.035, 0.03, h, 5)
		_frustum(_um("vein"), p + Vector3(0, h, 0), _rng.randf_range(0.16, 0.28), 0.04, 0.1, 7)


func _drip(x: float, z: float, top_y: float, len_: float) -> void:
	_box(_um("slime"), Transform3D(Basis(), Vector3(x, top_y - len_ * 0.5, z)), Vector3(0.04, len_, 0.04), false)
	_ellipsoid(_um("glow"), Vector3(x, top_y - len_ - 0.04, z), Vector3(0.05, 0.07, 0.05), 5, 3)


## A wall pipe from a to b (axis-aligned), brackets every 2 m and a valve wheel in the middle.
func _pipe(a: Vector3, b: Vector3, r: float, mat: Material = IRON) -> void:
	_tube(mat, a, b, r, 6)
	var len_ := a.distance_to(b)
	var dir := (b - a) / len_
	for k in int(len_ / 2.0) + 1:
		var p := a + dir * minf(0.4 + k * 2.0, len_)
		_box(mat, Transform3D(Basis(), p), Vector3(r * 2.6, r * 2.6, r * 2.6), false)


## A drain mouth set in a wall: stone frame, dark opening, bars, optionally green runoff falling to the floor.
func _drain_arch(at: Vector3, yaw: float, w: float, h: float, flow: bool, fall_to_y: float) -> void:
	_bx(_um("void"), at, yaw, Vector3(0, 0.1 + h * 0.5, 0.03), Vector3(w, h, 0.06))
	for sx: float in [-1.0, 1.0]:
		_bx(STONE, at, yaw, Vector3(sx * (w * 0.5 + 0.2), 0.1 + h * 0.5, 0.15), Vector3(0.4, h + 0.2, 0.3))
	_bx(STONE, at, yaw, Vector3(0, 0.1 + h + 0.15, 0.15), Vector3(w + 0.8, 0.34, 0.3))
	_bx(STONE, at, yaw, Vector3(0, 0.1 + h + 0.38, 0.12), Vector3(w + 0.2, 0.14, 0.24))
	var n := int(w / 0.16)
	for i in n + 1:
		_bx(IRON, at, yaw, Vector3(-w * 0.5 + w * i / n, 0.1 + h * 0.5, 0.1), Vector3(0.035, h, 0.035))
	for y: float in [0.3, h * 0.55, h - 0.05]:
		_bx(IRON, at, yaw, Vector3(0, 0.1 + y, 0.1), Vector3(w, 0.05, 0.05))
	if flow:
		# The runoff leaves along the foot of the grate, over a worn stone sill, not through its middle.
		_bx(STONE, at, yaw, Vector3(0, 0.1 + 0.06, 0.2), Vector3(w + 0.1, 0.12, 0.4))
		_pour(at, yaw, w, h, fall_to_y)


## Slime running out of a drain mouth: a heavy rope of it over the sill and down to `fall_to_y`,
## drops where it lands, and a spreading splash (or, into the water, a plume and rings).
func _pour(at: Vector3, yaw: float, w: float, h: float, fall_to_y: float) -> void:
	if _sheet_mat == null:
		_sheet_mat = SewerSlime.flow_material({"speed": 1.5, "wobble": 0.09})
		_stream_mat = SewerSlime.flow_material({"speed": 0.6})
		_pool_mat = SewerSlime.flow_material({"speed": 0.5, "pool": true, "opacity": 0.9})
	var out := Basis(Vector3.UP, yaw).z
	var lip := Vector3(at.x, at.y + 0.1 + 0.13, at.z) + out * 0.36
	var land := Vector3(lip.x, fall_to_y, lip.z) + out * 0.42
	var side := Vector3.UP.cross(out).normalized()
	# A film creeping along the floor of the pipe, behind the bars, and spilling over the sill in a
	# wide, low curtain; it runs thicker in the middle and trails off in thin threads at the ends.
	var inner := lip - out * 0.34
	_flow_node(SewerSlime.stream(PackedVector3Array([inner, lip - out * 0.17, lip]), Vector2(w * 0.8, w * 0.8), _stream_mat, 0.0))
	_flow_node(SewerSlime.sheet(lip, out, fall_to_y - 0.03, w * 0.78, _sheet_mat))
	for s: float in [-1.0, 1.0]:
		_flow_node(SewerSlime.sheet(lip + side * s * w * 0.4 - Vector3(0, 0.02, 0), out, fall_to_y - 0.03, w * 0.07, _sheet_mat))
	_flow_node(SewerSlime.drops(land, 0.16))
	if absf(fall_to_y - float(L.SEWER_WATER_Y)) < 0.01:
		works.add_inflow(Vector2(land.x, land.z))
		_flow_node(SewerSlime.splash(land + Vector3(0, 0.004, 0), w * 0.3, _pool_mat))
	else:
		_flow_node(SewerSlime.splash(land, w * 0.5, _pool_mat))


## A moving slime node: hidden with the rest of the underground when the camera is above it.
func _flow_node(n: Node3D) -> void:
	add_child(n)
	if _ug:
		n.add_to_group(CastleWorks.UG_GROUP)


## The visible floor (the top of the step) at `s` metres along tunnel piece `i`, as CastleWorks._tunnel builds it.
func _tunnel_floor(pts: Array, width: float, i: int, s: float) -> float:
	var a: Vector3 = pts[i]
	var b: Vector3 = pts[i + 1]
	var len_ := Vector2(b.x - a.x, b.z - a.z).length()
	var s0 := width * 0.5 if i > 0 else 0.0
	var s1 := len_ - (width * 0.5 if i < pts.size() - 2 else 0.0)
	if s <= s0:
		return a.y
	if s >= s1:
		return b.y
	if absf(b.y - a.y) <= 0.05:
		return a.y
	var low := minf(a.y, b.y)
	var rise := absf(b.y - a.y)
	var steps := maxi(2, int(rise / 0.28))
	var tread := (s1 - s0) / steps
	var from_low := (s - s0) if b.y > a.y else (s1 - s)
	return low + rise * (clampi(int(from_low / tread), 0, steps - 1) + 1) / steps


## A thin stream of slime from the foot of a drain at `s` on piece `i`, beside the wall (`off` from the
## centreline), running downhill over the steps until it reaches the water (or fading out on the flat).
func _slime_stream(pts: Array, width: float, i: int, s: float, off: float) -> void:
	var a: Vector3 = pts[i]
	var b: Vector3 = pts[i + 1]
	var len_ := Vector2(b.x - a.x, b.z - a.z).length()
	var dir := Vector3(b.x - a.x, 0, b.z - a.z) / len_
	var nrm := Vector3(-dir.z, 0, dir.x)
	var sloped := absf(b.y - a.y) > 0.05
	var way := -1.0 if sloped and b.y > a.y else 1.0
	var water := float(L.SEWER_WATER_Y)
	var path := PackedVector3Array()
	var y := _tunnel_floor(pts, width, i, s)
	var at := func(t: float, h: float) -> Vector3:
		return Vector3(a.x, h, a.z) + dir * t + nrm * off
	path.append(at.call(s, y))
	var t := s
	var last := s
	var reach := 40.0 if sloped else 3.2
	while absf(t - s) < reach and t > 0.1 and t < len_ - 0.1:
		t += way * 0.04
		var h := _tunnel_floor(pts, width, i, t)
		if absf(h - y) > 0.02:
			path.append(at.call(t, y))     # the lip of the step...
			path.append(at.call(t + way * 0.02, h))   # ...and down it
			y = h
			last = t
		elif absf(t - last) >= 0.22:
			path.append(at.call(t, y))
			last = t
		var here: Vector3 = at.call(t, y)
		if _water_at(Vector2(here.x, here.z), y):
			# Into the water: run a little way out over it and let the water take over.
			path.append(at.call(t, water + 0.002))
			path.append(at.call(t + way * 0.7, water + 0.002))
			works.add_inflow(Vector2((at.call(t + way * 0.35, 0.0) as Vector3).x, (at.call(t + way * 0.35, 0.0) as Vector3).z))
			break
	if path.size() > 2:
		_flow_node(SewerSlime.stream(path, Vector2(0.3, 0.5 if sloped else 0.2), _stream_mat))


func _banner_on(at: Vector3, n: Vector2, top_y: float, w: float, h: float) -> void:
	_banner(Basis(Vector3.UP, _yaw_of(n)), Vector3(at.x, top_y, at.z) + Vector3(n.x, 0, n.y) * 0.05, w, h)


func _giant_head(at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -1.0)
	var c := at + Vector3(0, 1.0, 0)
	_ellipsoid(STONE, c, Vector3(1.2, 1.5, 1.35), 10, 7, b)
	_bb(STONE, c, b, Vector3(0, -0.15, 1.25), Vector3(0.45, 1.0, 0.6))
	_bb(STONE, c, b, Vector3(0, 0.55, 1.0), Vector3(1.9, 0.4, 0.6))
	_bb(STONE, c, b, Vector3(0, -0.9, 0.7), Vector3(1.5, 0.8, 1.0))
	for sx: float in [-1.0, 1.0]:
		_bb(_um("void"), c, b, Vector3(sx * 0.5, 0.3, 1.18), Vector3(0.5, 0.3, 0.3))
		_bb(STONE, c, b, Vector3(sx * 1.2, 0.0, 0.0), Vector3(0.3, 0.9, 0.6))
	_bb(_um("void"), c, b, Vector3(0, -0.72, 1.05), Vector3(0.85, 0.16, 0.2))
	_bb(_um("vein"), c, b, Vector3(0.3, 0.9, 0.5), Vector3(0.05, 0.05, 1.5))
	_bb(_um("vein"), c, b, Vector3(-0.2, 1.1, 0.0), Vector3(0.05, 0.05, 1.8))
	# A ball that fits the drawn head (a box around it stood well clear of the stone at the corners).
	var hs := CollisionShape3D.new()
	var hsp := SphereShape3D.new()
	hsp.radius = 1.25
	hs.shape = hsp
	hs.position = c
	_body.add_child(hs)


# ---- the rooms ----------------------------------------------------------------------------------

func _room_dressing_and_sconces(r: Array) -> void:
	var c := Vector2(r[1], r[2])
	var fy: float = r[3]
	var w: float = r[4]
	var d: float = r[5]
	var hh: float = r[6]
	var doors: Array = r[7]
	_light_n = 0
	_rng.seed = hash(String(r[0]))
	var hub: Vector2 = ROOM_HUB.get(r[0], c)
	_lanes = []
	for p: Vector2 in works._door_points(c, w, d, doors):
		_lanes.append([p, hub])
	match String(r[0]):
		"CulvertChamber":
			_culvert_chamber(c, fy, w, d, hh)
		"CryptHall":
			_crypt_hall(c, fy, w, d, hh)
		"Vault":
			_vault(c, fy, w, d, hh)
		"ExperimentHall":
			_experiment_hall(c, fy, w, d, hh)
		"Reliquary":
			_reliquary(c, fy, w, d, hh)
		"Cistern":
			_cistern(c, fy, w, d, hh)
		"Gaol":
			_gaol(c, fy, w, d, hh)
		"GaolersRoom":
			_gaolers_room(c, fy, w, d, hh)
		"Ossuary":
			_ossuary(c, fy, w, d, hh)
		"RitualChamber":
			_ritual_chamber(c, fy, w, d, hh)
	var col: Color = D.ROOM_TORCH.get(r[0], D.TORCH_COLOR)
	var skip: Array = ROOM_SKIP.get(r[0], [])
	_sconces(c, fy, w, d, hh, doors, ROOM_SCONCES.get(r[0], 3), col, maxf(w, d) * 0.7, skip)
	_lanes = []
	_room_atmosphere(r)
	print("CastleDressing: %s has %d lights" % [r[0], _light_n])


func _crypt_hall(c: Vector2, fy: float, w: float, d: float, hh: float) -> void:
	for sx: float in [-1.0, 1.0]:
		for k in 5:
			var at := Vector3(c.x + sx * 5.2, fy, c.y - d * 0.5 + 3.0 + k * 4.0)
			if not _prop_ok(Vector2(at.x, at.z), Vector2(0.8, 1.3)):
				continue
			_sarcophagus(at, 0.0, (k + (1 if sx > 0.0 else 0)) % 3 == 1, k % 2 == 0, k == 0)
		for zo: float in [-8.5, -4.5, 3.5, 7.5, 11.5]:
			var at2 := Vector3(c.x + sx * (w * 0.5 - 0.55), fy, c.y + zo)
			if _prop_ok(Vector2(at2.x, at2.z), Vector2(0.5, 0.5)):
				_hooded_statue(at2, -sx * PI * 0.5, 1.0, zo > 0.0, true)
	for xo: float in [-4.2, 0.0, 4.2]:
		_skull_niche(Vector3(c.x + xo, fy, c.y + d * 0.5), PI, 2.4, 2.2)
	# the north corners hold the corruption: a green crystal bed, slime on the walls
	_crystals(Vector3(c.x + 6.2, fy, c.y - d * 0.5 + 0.9), 7, 1.0, true)
	_mushrooms(Vector3(c.x - 6.2, fy, c.y - d * 0.5 + 1.0), 4)
	_crystals(Vector3(c.x - 6.2, fy, c.y + d * 0.5 - 1.0), 5, 0.8, true)
	for k in 5:
		_drip(c.x + _rng.randf_range(-6.0, 6.0), c.y + _rng.randf_range(-12.0, 12.0), fy + hh, _rng.randf_range(0.3, 0.9))
	_chain_v(c.x - 2.0, c.y - 9.0, fy + hh, fy + 2.1)
	_chain_v(c.x + 2.0, c.y + 9.0, fy + hh, fy + 2.1)


func _shard(at: Vector3, sc: float) -> void:
	var tb := Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3)))
	var h := _rng.randf_range(0.28, 0.5) * sc
	var r0 := _rng.randf_range(0.12, 0.2) * sc
	_frustum(_blackstone(), at, r0, r0 * 0.55, h, 5, tb, true)
	_frustum(_blackstone(), at + tb * Vector3(0, h, 0), r0 * 0.55, 0.0, h * 0.35, 5, tb)
	_tube(_um("vein"), at + tb * Vector3(r0 * 1.0, 0.03, 0.0), at + tb * Vector3(r0 * 0.56, h * 0.98, 0.0), 0.011, 3)


func _vault(c: Vector2, fy: float, w: float, d: float, hh: float) -> void:
	for sx: float in [-1.0, 1.0]:
		for part: float in [-1.0, 1.0]:
			var zc := c.y + part * 4.2
			var x := c.x + sx * (w * 0.5 - 0.55)
			if not _prop_ok(Vector2(x, zc), Vector2(0.45, 2.3)):
				continue
			for pz: float in [-2.3, 0.0, 2.3]:
				_box(WOOD, Transform3D(Basis(), Vector3(x, fy + 1.5, zc + pz)), Vector3(0.12, 3.0, 0.12), false)
			_collision_box(Transform3D(Basis(), Vector3(x, fy + 1.5, zc)), Vector3(0.9, 3.0, 4.6))
			# A board down the aisle side, so the solid shelving is drawn where you bump it.
			_box(WOOD, Transform3D(Basis(), Vector3(x - sx * 0.43, fy + 1.5, zc)), Vector3(0.05, 3.0, 4.6), false)
			_box(WOOD, Transform3D(Basis(), Vector3(x + sx * 0.43, fy + 1.5, zc)), Vector3(0.05, 3.0, 4.6), false)
			for ez: float in [-2.3, 2.3]:
				_box(WOOD, Transform3D(Basis(), Vector3(x, fy + 1.5, zc + ez)), Vector3(0.9, 3.0, 0.05), false)
			for y: float in [0.45, 1.5, 2.55]:
				_box(WOOD, Transform3D(Basis(), Vector3(x, fy + y, zc)), Vector3(0.9, 0.08, 4.6), false)
				for n in 6:
					_shard(Vector3(x + _rng.randf_range(-0.2, 0.2), fy + y + 0.04, zc - 2.0 + n * 0.8), 1.0)
	for sx: float in [-1.0, 1.0]:
		var hp := Vector3(c.x + sx * 5.4, fy, c.y - d * 0.5 + 1.4)
		for k in 9:
			var a := TAU * k / 9.0
			_shard(hp + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.2, 0.7), 1.6)
		_collision_cylinder(hp, 0.9, 0.8)
		_light(hp + Vector3(0, 1.0, 0), StoneGlow.LIGHT, GREEN_LIGHT_ENERGY, 7.0)
		_crate(Vector3(c.x + sx * 5.6, fy, c.y + d * 0.5 - 1.4), 0.9)
	# a barred vault cell in the north wall holds the best of the confiscated stone
	var nz := c.y - d * 0.5
	_bars_row(Vector3(c.x - 2.4, fy, nz + 0.7), Vector3(c.x + 2.4, fy, nz + 0.7), 2.4)
	for k in 12:
		_shard(Vector3(c.x + _rng.randf_range(-2.1, 2.1), fy, nz + _rng.randf_range(0.15, 0.5)), 2.0)
	_light(Vector3(c.x, fy + 1.5, nz + 1.2), StoneGlow.LIGHT, GREEN_LIGHT_ENERGY, 8.0)
	# the white order's mark over it
	_bx(RED, Vector3(c.x, fy, nz), 0.0, Vector3(0, 3.4, 0.05), Vector3(0.12, 0.8, 0.05))
	_bx(RED, Vector3(c.x, fy, nz), 0.0, Vector3(0, 3.55, 0.05), Vector3(0.6, 0.12, 0.05))


func _experiment_hall(c: Vector2, fy: float, w: float, d: float, hh: float) -> void:
	var nz := c.y - d * 0.5 + 1.8
	var k := 0
	for tx: float in [-8.2, -4.2, 4.8, 8.6]:
		_tank(Vector3(c.x + tx, fy, nz), 0.95, 3.2, fy + hh, k != 2, k)
		k += 1
	# the pipes: up the north wall and across the ceiling
	for px: float in [-6.2, -2.0, 2.0, 6.5]:
		_tube(IRON, Vector3(c.x + px, fy + 0.5, nz - 1.4), Vector3(c.x + px, fy + hh - 0.5, nz - 1.4), 0.12)
	_pipe(Vector3(c.x - 10.0, fy + hh - 0.5, nz - 1.4), Vector3(c.x + 10.0, fy + hh - 0.5, nz - 1.4), 0.15)
	_pipe(Vector3(c.x - 10.0, fy + hh - 0.35, nz + 2.0), Vector3(c.x + 10.0, fy + hh - 0.35, nz + 2.0), 0.1, _um("rust"))
	# operating tables on the east side, a rack of flasks behind them
	for tz: float in [-3.6, 0.8]:
		_op_table(Vector3(c.x + 7.8, fy, c.y + tz), PI * 0.5 * 0.0)
	var ex := c.x + w * 0.5 - 0.5
	if _prop_ok(Vector2(ex, c.y + 8.0), Vector2(0.4, 2.0)):
		_collision_box(Transform3D(Basis(), Vector3(ex, fy + 1.0, c.y + 8.0)), Vector3(0.7, 2.0, 4.0))
		_box(WOOD, Transform3D(Basis(), Vector3(ex - 0.33, fy + 1.0, c.y + 8.0)), Vector3(0.05, 2.0, 4.0), false)
		_box(WOOD, Transform3D(Basis(), Vector3(ex + 0.33, fy + 1.0, c.y + 8.0)), Vector3(0.05, 2.0, 4.0), false)
		for ez: float in [-2.0, 2.0]:
			_box(WOOD, Transform3D(Basis(), Vector3(ex, fy + 1.0, c.y + 8.0 + ez)), Vector3(0.7, 2.0, 0.05), false)
		for y: float in [0.6, 1.2, 1.8]:
			_box(WOOD, Transform3D(Basis(), Vector3(ex, fy + y, c.y + 8.0)), Vector3(0.6, 0.06, 4.0), false)
			for n in 8:
				var zz := c.y + 6.3 + n * 0.48
				_cylinder(_um("fluid") if n % 3 != 1 else _um("glass"), Vector3(ex + _rng.randf_range(-0.12, 0.12), fy + y + 0.03, zz), 0.07, _rng.randf_range(0.2, 0.34), 6, false)
	# cages: two standing against the west wall, two hanging
	for cz: float in [-1.0, 4.0]:
		var cat := Vector3(c.x - w * 0.5 + 1.2, fy, c.y + cz)
		if _prop_ok(Vector2(cat.x, cat.z), Vector2(0.8, 0.8)):
			_iron_cage(cat, 0.0, 1.5, 2.3, cz > 0.0)
	_hanging_cage(Vector3(c.x - 3.0, fy + hh, c.y + 1.5), 2.4, true, true)
	_hanging_cage(Vector3(c.x + 2.5, fy + hh, c.y - 2.5), 3.0, true, false)
	_chain_v(c.x + 1.0, c.y + 5.0, fy + hh, fy + 2.3)
	_chain_v(c.x + 1.4, c.y + 5.0, fy + hh, fy + 2.5)
	# spilled fluid, crystals where it dries, the gutter
	_flat(_um("slime"), Vector2(c.x + 7.8, c.y - 1.2), fy, Vector2(2.4, 4.8))
	_flat(_um("slime"), Vector2(c.x - 4.0, c.y - 6.5), fy, Vector2(2.0, 1.6), 0.4)
	_crystals(Vector3(c.x + w * 0.5 - 1.0, fy, c.y + d * 0.5 - 1.0), 6, 0.9, true)
	_mushrooms(Vector3(c.x - w * 0.5 + 1.0, fy, c.y - d * 0.5 + 1.0), 3)
	for n in 6:
		_drip(c.x + _rng.randf_range(-9.0, 9.0), c.y + _rng.randf_range(-12.0, 12.0), fy + hh, _rng.randf_range(0.4, 1.2))


func _reliquary(c: Vector2, fy: float, w: float, d: float, hh: float) -> void:
	var x0 := c.x - w * 0.5
	var x1 := c.x + w * 0.5
	var z0 := c.y - d * 0.5
	var z1 := c.y + d * 0.5
	# the red carpet from the gate to the stair door (flat: the floor stays clear for the fight)
	_flat(RUG_RED, Vector2(c.x, c.y), fy, Vector2(3.2, d), 0.0, 0.03)
	_flat(_gold(), Vector2(c.x - 1.65, c.y), fy, Vector2(0.1, d), 0.0, 0.034)
	_flat(_gold(), Vector2(c.x + 1.65, c.y), fy, Vector2(0.1, d), 0.0, 0.034)
	# the altar on the west wall: a stone table under a red cloth, a tabernacle on the wall behind it
	var ax := x0 + 0.55
	_box(STONE, Transform3D(Basis(), Vector3(ax, fy + 0.5, c.y)), Vector3(0.95, 1.0, 3.4), true)
	_box(DARK_STONE, Transform3D(Basis(), Vector3(ax, fy + 1.04, c.y)), Vector3(1.05, 0.1, 3.5), false)
	_box(RED, Transform3D(Basis(), Vector3(ax + 0.03, fy + 1.1, c.y)), Vector3(0.8, 0.03, 2.4), false)
	_box(RED, Transform3D(Basis(), Vector3(ax + 0.49, fy + 0.7, c.y)), Vector3(0.03, 0.8, 2.4), false)
	_box(_gold(), Transform3D(Basis(), Vector3(ax + 0.5, fy + 0.34, c.y)), Vector3(0.03, 0.05, 2.4), false)
	_box(_gold(), Transform3D(Basis(), Vector3(ax + 0.5, fy + 1.05, c.y)), Vector3(0.03, 0.05, 3.4), false)
	for sz: float in [-1.0, 1.0]:
		_box(DARK_STONE, Transform3D(Basis(), Vector3(x0 + 0.3, fy + 2.4, c.y + sz * 1.5)), Vector3(0.5, 2.6, 0.5), false)
		_frustum(DARK_STONE, Vector3(x0 + 0.3, fy + 3.7, c.y + sz * 1.5), 0.3, 0.02, 1.0, 4)
	_box(DARK_STONE, Transform3D(Basis(), Vector3(x0 + 0.25, fy + 4.3, c.y)), Vector3(0.4, 0.5, 3.5), false)
	for sg: float in [-1.0, 1.0]:
		_box(DARK_STONE, Transform3D(Basis(Vector3.RIGHT, sg * 0.6), Vector3(x0 + 0.25, fy + 4.86, c.y + sg * 0.9)), Vector3(0.4, 0.22, 2.2), false)
	_box(_um("void"), Transform3D(Basis(), Vector3(x0 + 0.08, fy + 2.5, c.y)), Vector3(0.08, 2.2, 2.2), false)
	_box(_um("vein"), Transform3D(Basis(), Vector3(x0 + 0.14, fy + 2.5, c.y)), Vector3(0.04, 1.6, 0.5), false)
	_box(_um("vein"), Transform3D(Basis(), Vector3(x0 + 0.14, fy + 2.4, c.y)), Vector3(0.04, 0.5, 1.4), false)
	_bx(RED, Vector3(x0 + 0.1, fy, c.y), PI * 0.5, Vector3(0, 6.2, 0.02), Vector3(0.5, 2.2, 0.05))
	_bx(RED, Vector3(x0 + 0.1, fy, c.y), PI * 0.5, Vector3(0, 6.5, 0.02), Vector3(1.7, 0.5, 0.05))
	for sz: float in [-1.0, 1.0]:
		_candelabra(Vector3(x0 + 0.7, fy, c.y + sz * 2.4), 1.9)
		_candles(Vector3(ax, fy + 1.1, c.y + sz * 0.8), 5, 0.22, false)
	_light(Vector3(ax + 0.8, fy + 2.2, c.y), Color(1.0, 0.72, 0.4), 2.6, 9.0)
	# the heretical reliquaries along the east wall: caskets of black stone, glowing
	for zo: float in [-6.0, 0.0, 6.0]:
		var rx := x1 - 0.45
		var p := Vector3(rx, fy, c.y + zo)
		if not _prop_ok(Vector2(p.x, p.z), Vector2(0.4, 1.2)):
			continue
		_box(STONE, Transform3D(Basis(), p + Vector3(0, 0.3, 0)), Vector3(0.9, 0.6, 2.4), true)
		_box(_blackstone(), Transform3D(Basis(), p + Vector3(0, 0.78, 0)), Vector3(0.7, 0.36, 2.1), false)
		_box(_blackstone(), Transform3D(Basis(), p + Vector3(0, 1.0, 0)), Vector3(0.5, 0.1, 1.8), false)
		_box(_um("vein"), Transform3D(Basis(), p + Vector3(0, 1.06, 0)), Vector3(0.05, 0.03, 1.7), false)
		_box(_gold(), Transform3D(Basis(), p + Vector3(-0.46, 0.5, 0)), Vector3(0.03, 0.08, 2.4), false)
	_light(Vector3(x1 - 1.4, fy + 1.6, c.y - 3.0), StoneGlow.LIGHT, GREEN_LIGHT_ENERGY, 9.0)
	# hooded knights standing guard in the corners and beside the doors, pilasters between
	for sx: float in [-1.0, 1.0]:
		for zz: float in [z0 + 1.2, z0 + 5.0, z1 - 1.2, z1 - 5.0]:
			var wx := c.x + sx * (w * 0.5 - 0.5)
			if sx < 0.0 and absf(zz - c.y) < 4.5:
				continue
			_hooded_statue(Vector3(wx, fy, zz), -sx * PI * 0.5, 1.15, true, true)
	# banners
	for bx: float in [-9.0, 9.0, -5.0, 5.0]:
		for nz: float in [z0, z1]:
			var n := Vector2(0, 1) if nz == z0 else Vector2(0, -1)
			_banner_on(Vector3(c.x + bx, fy, nz), n, fy + hh - 1.2, 1.4, 4.2)
	_chandelier(Vector3(c.x, fy + hh - 2.6, c.y - 6.0), 1.6, 12, fy + hh)
	_chandelier(Vector3(c.x, fy + hh - 2.6, c.y + 6.0), 1.6, 12, fy + hh)
	_light(Vector3(c.x, fy + hh - 2.9, c.y), Color(1.0, 0.7, 0.4), 2.4, 14.0)
	_crystals(Vector3(x1 - 1.0, fy, z0 + 1.0), 8, 1.1, false)
	for n in 8:
		_drip(c.x + _rng.randf_range(-12.0, 12.0), c.y + _rng.randf_range(-11.0, 11.0), fy + hh, _rng.randf_range(0.5, 1.6))


func _cistern(c: Vector2, fy: float, w: float, d: float, hh: float) -> void:
	var water := float(L.SEWER_WATER_Y)
	# drain mouths pouring green runoff: two in the west wall, one in the south wall
	for zo: float in [-3.5, 3.5]:
		_drain_arch(Vector3(c.x - w * 0.5, fy + 2.0, c.y + zo), PI * 0.5, 1.4, 1.4, true, water)
	_drain_arch(Vector3(c.x - 3.0, fy + 2.0, c.y + d * 0.5), PI, 1.4, 1.4, true, water)
	_light(Vector3(c.x - w * 0.5 + 1.2, fy + 2.2, c.y + 3.5), StoneGlow.LIGHT, DRAIN_LIGHT_ENERGY, 7.0)
	_light(Vector3(c.x - 3.0, fy + 2.2, c.y + d * 0.5 - 1.2), StoneGlow.LIGHT, DRAIN_LIGHT_ENERGY, 7.0)
	# the fallen head, half sunk, off the walk lines
	_giant_head(Vector3(c.x - 6.4, fy, c.y), 1.2)
	_light(Vector3(c.x - 6.0, fy + 2.4, c.y - 0.6), StoneGlow.LIGHT, 2.0, 6.0)
	# pipes along the north and south walls, chains from the vaulting, mushrooms on the pillar feet
	_pipe(Vector3(c.x - w * 0.5, fy + 4.2, c.y - d * 0.5 + 0.25), Vector3(c.x - 2.0, fy + 4.2, c.y - d * 0.5 + 0.25), 0.16, _um("rust"))
	_pipe(Vector3(c.x + 2.0, fy + 4.2, c.y - d * 0.5 + 0.25), Vector3(c.x + w * 0.5, fy + 4.2, c.y - d * 0.5 + 0.25), 0.16, _um("rust"))
	_pipe(Vector3(c.x + 3.0, fy + 4.4, c.y + d * 0.5 - 0.25), Vector3(c.x + w * 0.5, fy + 4.4, c.y + d * 0.5 - 0.25), 0.12)
	for p: Vector2 in [Vector2(-4.5, -4.0), Vector2(4.5, -4.0), Vector2(-4.5, 4.0), Vector2(4.5, 4.0)]:
		_mushrooms(Vector3(c.x + p.x + 0.7, water, c.y + p.y + 0.4), 3)
		_ring_band(Vector3(c.x + p.x, fy + hh - 0.6, c.y + p.y), 0.66)
	for k in 6:
		_drip(c.x + _rng.randf_range(-7.0, 7.0), c.y + _rng.randf_range(-6.0, 6.0), fy + hh, _rng.randf_range(0.6, 1.8))
	_chain_v(c.x + 2.0, c.y + 5.0, fy + hh, fy + 3.0)
	_chain_v(c.x - 1.0, c.y - 5.5, fy + hh, fy + 2.6)
	# a drifting barrel and bones on the water
	_cylinder(WOOD, Vector3(c.x + 3.0, water - 0.1, c.y + 3.0), 0.42, 0.9, 8, false)
	_bone_pile(Vector3(c.x - 2.0, water - 0.05, c.y + 5.5), 0.5, 4)
	_crystals(Vector3(c.x + w * 0.5 - 1.0, fy, c.y + d * 0.5 - 1.2), 6, 1.0, false)


func _ring_band(at: Vector3, r: float) -> void:
	_frustum(DARK_STONE, at, r, r, 0.3, 10)


func _gaol(c: Vector2, fy: float, w: float, d: float, hh: float) -> void:
	var x0 := c.x - w * 0.5 + 1.2
	var x1 := c.x + w * 0.5 - 1.2
	var nz0 := c.y - d * 0.5
	var sz0 := c.y + d * 0.5
	var bars_h := 2.4
	# north cells: either side of the doorway to the Gaoler's Room (x 50.4 to 53.6 stays open)
	var nblocks := [[x0, (x0 + c.x - 1.6) * 0.5, c.x - 1.6], [c.x + 1.6, c.x + 4.0, x1]]
	for bi in 2:
		var xs: Array = nblocks[bi]
		for i in xs.size():
			_box(DARK_STONE, Transform3D(Basis(), Vector3(xs[i], fy + 1.2, nz0 + 1.4)), Vector3(0.25, 2.4, 2.8), true)
		for i in xs.size() - 1:
			_cell(Vector3(xs[i], fy, nz0), Vector3(xs[i + 1], fy, nz0), 2.8, bars_h, 1.0, i + bi * 2)
	# south cells and the stocks
	var sx0 := c.x - 3.6
	var cuts: Array = [sx0, sx0 + 3.6, sx0 + 7.2, x1 - 1.0]
	for i in cuts.size():
		_box(DARK_STONE, Transform3D(Basis(), Vector3(cuts[i], fy + 1.2, sz0 - 1.4)), Vector3(0.25, 2.4, 2.8), true)
	for i in cuts.size() - 1:
		_cell(Vector3(cuts[i], fy, sz0), Vector3(cuts[i + 1], fy, sz0), 2.8, bars_h, -1.0, i + 4)
	_stocks(Vector3(x0 + 1.9, fy, sz0 - 0.8), 0.0)
	# the drag channel worn into the floor, hooks and chains on the corridor wall
	_flat(_um("void"), Vector2(c.x - 4.5, c.y), fy, Vector2(8.0, 0.4), 0.0, 0.02)
	_flat(_um("blood"), Vector2(c.x - 1.0, c.y), fy, Vector2(1.4, 0.8), 0.3, 0.022)
	_light(Vector3(c.x + 3.0, fy + 1.4, nz0 + 1.2), StoneGlow.LIGHT * 0.9, 1.6, 6.0)
	_light(Vector3(c.x - 5.0, fy + 1.4, sz0 - 1.2), StoneGlow.LIGHT * 0.9, 1.6, 6.0)
	for k in 5:
		_drip(c.x + _rng.randf_range(-8.0, 8.0), c.y + _rng.randf_range(-5.0, 5.0), fy + hh, _rng.randf_range(0.3, 0.8))


## One cell: its back wall is at the wall line from a to b; `depth` deep, bars across the front, an open door in
## the middle of some, straw, a bucket, shackles on the wall, a name chalked and crossed out. `side` +1 north row, -1 south.
func _cell(a: Vector3, b: Vector3, depth: float, h: float, side: float, k: int) -> bool:
	var mid := (a + b) * 0.5
	var front_z := a.z + side * depth
	var width := absf(b.x - a.x)
	var open := k % 3 == 1
	var gaps: Array = [[0.3, 0.7]] if open else []
	_bars_row(Vector3(a.x, a.y, front_z), Vector3(b.x, b.y, front_z), h, gaps)
	var back := Vector3(mid.x, a.y, a.z)
	_flat(_um("straw"), Vector2(mid.x - 0.3, a.z + side * 0.8), a.y, Vector2(1.5, 0.9), 0.2)
	if width > 2.0:
		_cylinder(_um("rust"), Vector3(mid.x + width * 0.3, a.y, a.z + side * 0.4), 0.14, 0.26, 6, false)
		for sx: float in [-0.4, 0.4]:
			_box(IRON, Transform3D(Basis(), Vector3(mid.x + sx, a.y + 1.4, a.z + side * 0.06)), Vector3(0.12, 0.12, 0.05), false)
			_chain_v(mid.x + sx, a.z + side * 0.06, a.y + 1.4, a.y + 0.7)
	# the name plate by the door, the name crossed through with the red cross
	var plate := Vector3(mid.x + width * 0.35, a.y + 1.9, front_z - side * 0.03)
	_box(CLOTH, Transform3D(Basis(), plate), Vector3(0.4, 0.22, 0.03), false)
	if k % 2 == 0:
		_box(RED, Transform3D(Basis(Vector3.BACK, 0.5), plate + Vector3(0, 0, -side * 0.02)), Vector3(0.44, 0.03, 0.02), false)
		_box(RED, Transform3D(Basis(Vector3.BACK, -0.5), plate + Vector3(0, 0, -side * 0.02)), Vector3(0.44, 0.03, 0.02), false)
	if open:
		_box(IRON, Transform3D(Basis(Vector3.UP, side * 1.2), Vector3(mid.x - width * 0.2, a.y + h * 0.5, front_z + side * 0.55)), Vector3(0.05, h, 1.0), false)
	if k % 4 == 3:
		_bone_pile(Vector3(mid.x + 0.6, a.y, a.z + side * 1.4), 0.4, 3)
	return open


func _gaolers_room(c: Vector2, fy: float, w: float, d: float, hh: float) -> void:
	var x0 := c.x - w * 0.5
	var z0 := c.y - d * 0.5
	# desk on the west wall, with a candle, a ledger and the note
	_table(Vector2(x0 + 0.75, c.y + 0.2), fy, Vector2(0.9, 2.0), 0.85)
	_candle(Vector3(x0 + 0.7, fy + 0.85, c.y + 0.8), 0.2)
	_light(Vector3(x0 + 0.9, fy + 1.5, c.y + 0.8), Color(1.0, 0.68, 0.36), 1.8, 6.0)
	_box(RED, Transform3D(Basis(Vector3.UP, 0.2), Vector3(x0 + 0.75, fy + 0.9, c.y - 0.2)), Vector3(0.3, 0.06, 0.4), false)
	_box(CLOTH, Transform3D(Basis(Vector3.UP, -0.3), Vector3(x0 + 0.85, fy + 0.89, c.y + 0.3)), Vector3(0.25, 0.01, 0.3), false)
	_box(WOOD, Transform3D(Basis(), Vector3(x0 + 1.7, fy + 0.22, c.y + 0.1)), Vector3(0.4, 0.44, 0.4), false)
	# the key board on the north wall: a hook for every cell, most of them empty
	_box(WOOD, Transform3D(Basis(), Vector3(c.x - 1.0, fy + 1.55, z0 + 0.06)), Vector3(2.4, 1.0, 0.08), false)
	for i in 10:
		var hx := c.x - 2.0 + i * 0.22
		_box(IRON, Transform3D(Basis(), Vector3(hx, fy + 1.8, z0 + 0.13)), Vector3(0.03, 0.03, 0.1), false)
		if i == 2 or i == 6 or i == 8:
			_box(_gold(), Transform3D(Basis(), Vector3(hx, fy + 1.66, z0 + 0.14)), Vector3(0.05, 0.22, 0.03), false)
	# manacles, a stain, a barrel, a stool of tools
	for sx: float in [-0.3, 0.3]:
		_chain_v(c.x + 2.2 + sx, z0 + 0.1, fy + 2.8, fy + 1.7)
		_box(IRON, Transform3D(Basis(), Vector3(c.x + 2.2 + sx, fy + 1.65, z0 + 0.1)), Vector3(0.14, 0.1, 0.05), false)
	_flat(_um("blood"), Vector2(c.x + 1.0, c.y + 0.5), fy, Vector2(1.6, 1.2), 0.5, 0.022)
	_lantern(Vector3(c.x + 1.2, fy + 3.0, c.y + 0.5), 0.8)
	_barrel(Vector3(x0 + 0.6, fy, c.y + d * 0.5 - 0.6))
	_crate(Vector3(x0 + 0.6, fy, z0 + 0.6), 0.7)


func _ossuary(c: Vector2, fy: float, w: float, d: float, hh: float) -> void:
	var x0 := c.x - w * 0.5
	var x1 := c.x + w * 0.5
	var z0 := c.y - d * 0.5
	var z1 := c.y + d * 0.5
	for zo: float in [-2.4, 0.0, 2.4]:
		_skull_niche(Vector3(x0, fy, c.y + zo), PI * 0.5, 1.9, 2.0)
		_skull_niche(Vector3(x1, fy, c.y + zo), -PI * 0.5, 1.9, 2.0)
	for xo: float in [-3.7, 3.7]:
		_skull_niche(Vector3(c.x + xo, fy, z1), PI, 1.9, 2.0)
	for xo: float in [-3.4, 3.4]:
		_skull_niche(Vector3(c.x + xo, fy, z0), 0.0, 1.9, 2.0)
	# the relic: a plinth under a hanging cage with the early knight's remains, bones veined green
	var pz := z0 + 0.5
	_box(STONE, Transform3D(Basis(), Vector3(c.x, fy + 0.45, pz)), Vector3(1.0, 0.9, 0.9), true)
	_box(DARK_STONE, Transform3D(Basis(), Vector3(c.x, fy + 0.95, pz)), Vector3(1.15, 0.1, 1.05), false)
	_box(_um("bone"), Transform3D(Basis(Vector3.UP, 0.4), Vector3(c.x, fy + 1.04, pz)), Vector3(0.5, 0.06, 0.07), false)
	_box(_um("vein"), Transform3D(Basis(Vector3.UP, 0.4), Vector3(c.x, fy + 1.08, pz)), Vector3(0.4, 0.03, 0.03), false)
	_hanging_cage(Vector3(c.x, fy + hh, pz), 0.6, true, true)
	_light(Vector3(c.x, fy + 1.8, pz + 0.6), StoneGlow.LIGHT, 2.2, 6.5)
	# bone heaps in the corners, strewn bones, a rack of long bones
	for p: Vector2 in [Vector2(-3.7, -2.6), Vector2(3.7, -2.6), Vector2(-3.7, 2.7), Vector2(3.7, 2.7)]:
		_bone_pile(Vector3(c.x + p.x, fy, c.y + p.y), 0.8, 8)
	for k in 14:
		var bp := Vector3(c.x + _rng.randf_range(-4.2, 4.2), fy, c.y + _rng.randf_range(-3.0, 3.2))
		if absf(bp.x - c.x) < 1.6:
			continue
		if k % 3 == 0:
			_skull(bp, _rng.randf() * TAU, 1.0)
		else:
			_long_bone(bp, _rng.randf() * TAU, _rng.randf_range(0.3, 0.5))
	for sx: float in [-1.0, 1.0]:
		_wall_torch(Vector3(c.x + sx * 1.9, fy + 2.4, z0), Vector2(0, 1), true, D.TORCH_COLOR, D.TORCH_ENERGY, 8.0)
	_candles(Vector3(c.x + 1.4, fy, pz + 0.2), 4, 0.2, true)
	_candles(Vector3(c.x - 1.4, fy, pz + 0.2), 3, 0.2, false)
	_box(_um("vein"), Transform3D(Basis(), Vector3(c.x, fy + hh - 0.02, c.y)), Vector3(0.05, 0.04, d - 1.0), false)


func _ritual_chamber(c: Vector2, fy: float, w: float, d: float, hh: float) -> void:
	var cc := Vector3(c.x + 0.3, fy, c.y - 0.6)
	# the ritual circle: a raised ring of dark stone, two glowing rings, a pentagram, a bright eye
	_frustum(DARK_STONE, cc, 3.3, 3.2, 0.06, 28, Basis(), false)
	_frustum(_um("glow"), cc + Vector3(0, 0.06, 0), 3.0, 3.0, 0.014, 28)
	_frustum(DARK_STONE, cc + Vector3(0, 0.07, 0), 2.84, 2.84, 0.012, 28)
	_frustum(_um("glow"), cc + Vector3(0, 0.08, 0), 2.1, 2.1, 0.012, 28)
	_frustum(DARK_STONE, cc + Vector3(0, 0.09, 0), 1.97, 1.97, 0.012, 28)
	for k in 5:
		var a0 := TAU * k / 5.0 - PI * 0.5
		var a1 := TAU * ((k + 2) % 5) / 5.0 - PI * 0.5
		var p0 := Vector2(cos(a0), sin(a0)) * 2.1
		var p1 := Vector2(cos(a1), sin(a1)) * 2.1
		var mid := (p0 + p1) * 0.5
		_box(_um("glow"), Transform3D(Basis(Vector3.UP, atan2(p1.x - p0.x, p1.y - p0.y)), cc + Vector3(mid.x, 0.115, mid.y)), Vector3(0.07, 0.012, p0.distance_to(p1)), false)
	for k in 12:
		var a := TAU * k / 12.0
		_box(_um("glow"), Transform3D(Basis(Vector3.UP, -a + PI * 0.5), cc + Vector3(cos(a) * 2.45, 0.1, sin(a) * 2.45)), Vector3(0.1, 0.012, 0.3), false)
	_frustum(_um("glow"), cc + Vector3(0, 0.1, 0), 0.4, 0.4, 0.02, 12)
	_light(cc + Vector3(0, 1.0, 0), StoneGlow.LIGHT, 3.2, 9.0)
	# candles round the circle
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		_candles(cc + Vector3(cos(a) * 3.35, 0, sin(a) * 3.35), 3, 0.14, k == 1)
	# chains hang to shackles at four places round the circle
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		var px := cc.x + cos(a) * 2.7
		var pz := cc.z + sin(a) * 2.7
		_chain_v(px, pz, fy + hh, fy + 0.2)
		_box(IRON, Transform3D(Basis(Vector3.UP, a), Vector3(px, fy + 0.15, pz)), Vector3(0.3, 0.06, 0.3), false)
	# the containment cage in the north-east corner, glowing, an altar table on the west wall, the stocks east
	var cage := Vector3(c.x + w * 0.5 - 1.1, fy, c.y - d * 0.5 + 1.1)
	if _prop_ok(Vector2(cage.x, cage.z), Vector2(0.8, 0.8)):
		_iron_cage(cage, 0.0, 1.5, 2.4, false)
		_crystals(cage, 4, 0.5, false)
		_light(cage + Vector3(0, 1.2, 0), StoneGlow.LIGHT, GREEN_LIGHT_ENERGY, 6.0)
	var tbl := Vector2(c.x - w * 0.5 + 0.7, c.y - 0.5)
	if _prop_ok(tbl, Vector2(0.5, 1.2)):
		_box(DARK_STONE, Transform3D(Basis(), Vector3(tbl.x, fy + 0.45, tbl.y)), Vector3(0.9, 0.9, 2.3), true)
		_box(CLOTH, Transform3D(Basis(), Vector3(tbl.x, fy + 0.93, tbl.y)), Vector3(1.0, 0.04, 2.4), false)
		_box(RED, Transform3D(Basis(), Vector3(tbl.x + 0.51, fy + 0.7, tbl.y)), Vector3(0.03, 0.5, 1.4), false)
		_box(_um("blood"), Transform3D(Basis(Vector3.UP, 0.3), Vector3(tbl.x, fy + 0.96, tbl.y + 0.3)), Vector3(0.5, 0.02, 0.6), false)
		_candles(Vector3(tbl.x, fy + 0.95, tbl.y - 0.6), 5, 0.2, true)
		_candles(Vector3(tbl.x, fy + 0.95, tbl.y + 0.7), 4, 0.15, false)
	_stocks(Vector3(c.x + w * 0.5 - 0.75, fy, c.y + 2.4), -PI * 0.5)
	_banner_on(Vector3(c.x, fy, c.y - d * 0.5), Vector2(0, 1), fy + hh - 0.6, 1.2, 3.2)


func _culvert_chamber(c: Vector2, fy: float, w: float, d: float, hh: float) -> void:
	var water := float(L.SEWER_WATER_Y)
	for xo: float in [-3.0, 3.0]:
		_drain_arch(Vector3(c.x + xo, fy + 2.0, c.y + d * 0.5), PI, 1.3, 1.3, true, water)
	_light(Vector3(c.x + 3.0, fy + 2.2, c.y + d * 0.5 - 1.2), StoneGlow.LIGHT, DRAIN_LIGHT_ENERGY, 7.0)
	_pipe(Vector3(c.x - w * 0.5, fy + 4.0, c.y - d * 0.5 + 0.25), Vector3(c.x + w * 0.5, fy + 4.0, c.y - d * 0.5 + 0.25), 0.14, _um("rust"))
	for k in 4:
		_drip(c.x + _rng.randf_range(-5.0, 5.0), c.y + _rng.randf_range(-4.0, 4.0), fy + hh, _rng.randf_range(0.5, 1.4))
	_mushrooms(Vector3(c.x - w * 0.5 + 0.9, water, c.y + d * 0.5 - 0.9), 4)


# ---- tunnels ---------------------------------------------------------------------------------------

## Mist, damp, moss, puddles and green fires in a room (game/world/crypt_atmosphere.gd), by what the room is.
const ATMOS_FLAMES := {
	"CryptHall": [Vector2(-1, 1), Vector2(1, 1)],
	"Vault": [Vector2(-1, -1), Vector2(1, -1)],
	"ExperimentHall": [Vector2(-1, -1), Vector2(1, -1)],
	"Reliquary": [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
	"RitualChamber": [Vector2(-1, -1), Vector2(1, -1)],
	"Ossuary": [Vector2(-1, -1), Vector2(1, -1)],
	"Gaol": [Vector2(-1, 1), Vector2(1, 1)],
}
## Rooms with standing water (no puddles: the water is the wet) and the rooms nearest the corruption (greener, glowing mist).
const ATMOS_FLOODED := ["CulvertChamber", "Cistern"]
const ATMOS_CORRUPT := ["ExperimentHall", "Reliquary", "RitualChamber", "Ossuary", "Vault"]


func _fx(n: Node3D) -> void:
	add_child(n)
	if _ug:
		n.add_to_group(CastleWorks.UG_GROUP)


func _room_atmosphere(r: Array) -> void:
	var name_: String = r[0]
	var c := Vector2(r[1], r[2])
	var fy: float = r[3]
	var w: float = r[4]
	var d: float = r[5]
	var hh: float = r[6]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name_ + "/atmosphere")
	var flooded := name_ in ATMOS_FLOODED
	var corrupt := name_ in ATMOS_CORRUPT
	var floor_y := float(L.SEWER_WATER_Y) if flooded else fy
	# Low mist over the floor (over the water in the flooded rooms).
	var tint := Color(0.5, 0.78, 0.55) if corrupt else Color(0.62, 0.72, 0.66)
	var glow := Color(0.025, 0.12, 0.05) if corrupt else Color(0.0, 0.03, 0.015)
	_fx(Atmos.mist(Vector3(c.x, floor_y + 0.55, c.y), Vector3(w * 0.96, 1.5, d * 0.96), 0.3 if corrupt else 0.2, tint, glow))
	# Wet floor.
	if not flooded:
		for i in clampi(int(w * d / 28.0), 3, 9):
			var p := Vector2(c.x + rng.randf_range(-w * 0.5 + 1.2, w * 0.5 - 1.2), c.y + rng.randf_range(-d * 0.5 + 1.2, d * 0.5 - 1.2))
			var s := rng.randf_range(2.2, 4.4)
			_fx(Atmos.decal(Vector3(p.x, fy + 0.05, p.y), Vector2(s, s * rng.randf_range(0.6, 1.1)), rng.randf() * TAU, "puddle", i))
	# Damp and moss on the walls, low down, and moss in the corners.
	for i in clampi(int((w + d) / 3.0), 5, 12):
		var side: String = ["n", "s", "e", "w"][rng.randi() % 4]
		var along := (w if side == "n" or side == "s" else d) * 0.5 - 1.0
		var wp: Array = _wp(c, w, d, side, rng.randf_range(-along, along))
		var xz: Vector2 = wp[0]
		var n2: Vector2 = wp[1]
		var s := rng.randf_range(1.3, 3.0)
		var y := fy + rng.randf_range(0.4, minf(hh * 0.55, 2.6))
		var kind := "moss" if rng.randf() < 0.4 else "damp"
		_fx(Atmos.decal(Vector3(xz.x, y, xz.y), Vector2(s, s * rng.randf_range(0.8, 1.3)), rng.randf() * TAU, kind, i, Vector3(n2.x, 0, n2.y)))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			if rng.randf() < 0.55:
				_fx(Atmos.decal(Vector3(c.x + sx * (w * 0.5 - 0.7), fy + 0.05, c.y + sz * (d * 0.5 - 0.7)), Vector2(2.2, 2.2), rng.randf() * TAU, "moss", int(sx + sz + 3.0)))
	# Green fires.
	for k: Vector2 in ATMOS_FLAMES.get(name_, []):
		_fx(Atmos.flame(Vector3(c.x + k.x * (w * 0.5 - 1.15), fy, c.y + k.y * (d * 0.5 - 1.15))))


## Mist along a tunnel and damp, moss and puddles by its walls and floor.
func _tunnel_atmosphere(name_: String, pts: Array, width: float, height: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name_ + "/atmosphere")
	var hw := width * 0.5
	var wet := name_ in SEWER_WET
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var len_ := Vector2(b.x - a.x, b.z - a.z).length()
		if len_ < 3.0:
			continue
		var dir := Vector3(b.x - a.x, 0, b.z - a.z) / len_
		var nrm := Vector3(-dir.z, 0, dir.x)
		var sloped := absf(b.y - a.y) > 0.05
		var s := hw + 1.5
		var k := 0
		while s < len_ - hw - 1.0:
			var fy := _tunnel_floor(pts, width, i, s)
			var p := Vector3(a.x, fy, a.z) + dir * s
			if not at_ground(p):
				var side := 1.0 if k % 2 == 0 else -1.0
				var yaw := atan2(dir.x, dir.z)
				if not sloped and not wet and rng.randf() < 0.75:
					_fx(Atmos.decal(p + Vector3(nrm.x, 0, nrm.z) * rng.randf_range(-hw * 0.5, hw * 0.5) + Vector3(0, 0.05, 0),
							Vector2(rng.randf_range(1.2, 2.2), rng.randf_range(1.2, 2.0)), yaw + rng.randf_range(-0.6, 0.6), "puddle", k))
				if rng.randf() < 0.8:
					var wall_n := -nrm * side
					var at := p + nrm * side * hw + Vector3(0, rng.randf_range(0.4, minf(height * 0.6, 2.3)), 0)
					_fx(Atmos.decal(at, Vector2(rng.randf_range(1.2, 2.4), rng.randf_range(1.0, 2.0)), rng.randf() * TAU,
							"moss" if rng.randf() < 0.45 else "damp", k + i, wall_n))
				if k % 3 == 1 and not sloped:
					_fx(Atmos.mist(p + Vector3(0, 0.5, 0), Vector3(width * 0.95 + absf(dir.x) * 7.0, 1.2, width * 0.95 + absf(dir.z) * 7.0), 0.2,
							Color(0.6, 0.74, 0.62), Color(0.0, 0.05, 0.02)))
			s += 4.5
			k += 1


## Tunnels whose flat floors stand in the sewer water (L.WATERS).
const SEWER_WET := ["CulvertsA", "CulvertsB", "CulvertsC", "Undercroft"]


## Is there standing water over the floor at (x, z) = `p`? (Inside one of L.WATERS, just under its level:
## a stair can run far below that height and be perfectly dry.)
func _water_at(p: Vector2, floor_y: float) -> bool:
	var level := float(L.SEWER_WATER_Y)
	if floor_y >= level or floor_y < level - 0.5:
		return false
	for w: Array in L.WATERS:
		var c: Vector3 = w[1]
		var size: Vector2 = w[2]
		if absf(p.x - c.x) <= size.x * 0.5 + 0.05 and absf(p.y - c.z) <= size.y * 0.5 + 0.05:
			return true
	return false


## The standing water pouring away over the lip of the Undercroft stair, thinning over the first steps.
func _undercroft_spill(pts: Array, width: float) -> void:
	var a: Vector3 = pts[1]
	var b: Vector3 = pts[2]
	var len_ := Vector2(b.x - a.x, b.z - a.z).length()
	var dir := Vector3(b.x - a.x, 0, b.z - a.z) / len_
	var s := width * 0.5
	var path := PackedVector3Array([Vector3(a.x, float(L.SEWER_WATER_Y), a.z) + dir * (s - 0.05)])
	var y := _tunnel_floor(pts, width, 1, s + 0.01)
	path.append(Vector3(a.x, y, a.z) + dir * (s + 0.02))
	var t := s + 0.02
	while t < s + 3.2:
		t += 0.05
		var h := _tunnel_floor(pts, width, 1, t)
		if absf(h - y) > 0.02:
			path.append(Vector3(a.x, y, a.z) + dir * t)
			path.append(Vector3(a.x, h, a.z) + dir * (t + 0.02))
			y = h
		else:
			path.append(Vector3(a.x, y, a.z) + dir * t)
	var mat := SewerSlime.flow_material({"speed": 1.1, "glow": 0.12, "opacity": 0.8, "deep": Color(0.02, 0.05, 0.025),
			"body": Color(0.05, 0.11, 0.04), "bright": Color(0.14, 0.25, 0.09)})
	_flow_node(SewerSlime.stream(path, Vector2(width * 0.95, width * 0.75), mat, 0.01))

func _tunnel_dressing(t: Array) -> void:
	var name_: String = t[0]
	var pts: Array = t[1]
	var width: float = t[2]
	var height: float = t[3]
	_rng.seed = hash(name_)
	_tunnel_atmosphere(name_, pts, width, height)
	if name_ == "DepthsSouth":
		_processional(pts, width, height)
		return
	if not (name_ in TUNNELS_DRESSED):
		for i in pts.size() - 1:
			var run := Vector2((pts[i + 1] as Vector3).x - (pts[i] as Vector3).x, (pts[i + 1] as Vector3).z - (pts[i] as Vector3).z).length()
			var at_s := width * 0.5 + 2.2
			while at_s < run - width * 0.5 - 1.0:
				_tunnel_rib(pts, width, height, i, at_s)
				at_s += 5.5
		return
	var hw := width * 0.5
	if name_ == "Undercroft":
		_undercroft_spill(pts, width)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var flat := Vector2(b.x - a.x, b.z - a.z)
		var len_ := flat.length()
		if len_ < 1.0:
			continue
		var dir := flat / len_
		var nrm := Vector2(-dir.y, dir.x)
		var yaw0 := atan2(nrm.x, nrm.y)
		var k := 0
		var s := hw + 1.0
		while s < len_ - hw - 1.0:
			var side := 1.0 if k % 2 == 0 else -1.0
			var p2 := Vector2(a.x, a.z) + dir * s
			var wall := p2 + nrm * side * hw
			var sloped := absf(b.y - a.y) > 0.05
			var fy := a.y if not sloped else lerpf(a.y, b.y, clampf((s - hw) / maxf(len_ - hw * 2.0, 0.1), 0.0, 1.0))
			var wall3 := Vector3(wall.x, fy, wall.y)
			var into := yaw0 + (0.0 if side < 0.0 else PI)
			if at_ground(Vector3(p2.x, fy, p2.y)):
				s += 5.0
				k += 1
				continue
			match (k + posmod(hash(name_), 3)) % 4:
				0:
					if not sloped:
						_pipe(Vector3(wall.x, fy + height - 0.7, wall.y) - Vector3(dir.x, 0, dir.y) * 2.5 + Vector3(nrm.x, 0, nrm.y) * -side * 0.2, Vector3(wall.x, fy + height - 0.7, wall.y) + Vector3(dir.x, 0, dir.y) * 2.5 + Vector3(nrm.x, 0, nrm.y) * -side * 0.2, 0.12, _um("rust") if k % 2 == 0 else IRON)
				1:
					var floor_here := _tunnel_floor(pts, width, i, s)
					var wet := _water_at(p2, floor_here)
					_drain_arch(wall3 + Vector3(0, 0.6, 0), into, 0.9, 1.0, true, float(L.SEWER_WATER_Y) if wet else floor_here + 0.01)
					if not wet:
						_slime_stream(pts, width, i, s, side * (hw - 0.58))
					if k % 4 == 1:
						_light(wall3 + Vector3(nrm.x, 0, nrm.y) * -side * 0.8 + Vector3(0, 1.6, 0), StoneGlow.LIGHT, 1.0, 5.0)
				2:
					_chain_v(wall.x - nrm.x * side * 0.3, wall.y - nrm.y * side * 0.3, fy + height, fy + 2.3)
					_box(IRON, Transform3D(Basis(Vector3.UP, yaw0), wall3 + Vector3(0, 1.3, 0) + Vector3(nrm.x, 0, nrm.y) * -side * 0.06), Vector3(0.14, 0.14, 0.05), false)
					_bone_pile(wall3 + Vector3(nrm.x, 0, nrm.y) * -side * 0.5, 0.35, 3)
				3:
					_mushrooms(wall3 + Vector3(nrm.x, 0, nrm.y) * -side * 0.4, 3)
					_drip(wall.x - nrm.x * side * 0.5, wall.y - nrm.y * side * 0.5, fy + height, _rng.randf_range(0.5, 1.2))
			var step := 5.5 + _rng.randf() * 2.0
			if s + step * 0.5 < len_ - hw - 0.6:
				_tunnel_rib(pts, width, height, i, s + step * 0.5)
			s += step
			k += 1
	if name_ == "GaolPassage":
		# the drag-channel the prisoners were hauled down: worn smooth, dark, red at its edges
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var m := (a + b) * 0.5
			var l := Vector2(b.x - a.x, b.z - a.z).length()
			_bx(_um("void"), Vector3(m.x, a.y, m.z), atan2(b.x - a.x, b.z - a.z), Vector3(0, 0.022, 0), Vector3(0.32, 0.02, l))
			_bx(_um("blood"), Vector3(m.x, a.y, m.z), atan2(b.x - a.x, b.z - a.z), Vector3(0.2, 0.02, 0), Vector3(0.1, 0.02, l * 0.8))


## A stone rib across a roofed passage at `s` metres along piece `i`: two piers against the walls and
## an arch of separate stones under the ceiling. Dressing only, nothing here collides.
func _tunnel_rib(pts: Array, width: float, height: float, i: int, s: float) -> void:
	var a: Vector3 = pts[i]
	var b: Vector3 = pts[i + 1]
	var len_ := Vector2(b.x - a.x, b.z - a.z).length()
	var dir := Vector3(b.x - a.x, 0, b.z - a.z) / len_
	var s0 := width * 0.5 if i > 0 else 0.0
	var s1 := len_ - (width * 0.5 if i < pts.size() - 2 else 0.0)
	var roof := lerpf(a.y, b.y, clampf((s - s0) / maxf(s1 - s0, 0.1), 0.0, 1.0)) + height
	var p := Vector3(a.x, 0, a.z) + dir * s
	if roof > _h(p.x, p.z) - 0.4:
		return   # open to the sky: nothing to hold up
	var floor_y := _tunnel_floor(pts, width, i, s)
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.z))
	var hw := width * 0.5
	var spring := roof - 1.15
	for sx: float in [-1.0, 1.0]:
		var side := p + basis.x * sx * (hw - 0.1)
		_box(DARK_STONE, Transform3D(basis, Vector3(side.x, (floor_y - 0.3 + spring) * 0.5, side.z)), Vector3(0.22, spring - floor_y + 0.3, 0.46), false)
		_box(STONE, Transform3D(basis, Vector3(side.x, floor_y + 0.12, side.z)), Vector3(0.34, 0.3, 0.6), false)
		_box(STONE, Transform3D(basis, Vector3(side.x, spring, side.z)), Vector3(0.36, 0.16, 0.6), false)
	var rise := roof - 0.1 - spring
	var n := 9
	var prev := Vector2(-(hw - 0.1), spring)
	for k in range(1, n + 1):
		var t := PI * k / n
		var next := Vector2(-cos(t) * (hw - 0.1), spring + sin(t) * rise)
		var mid := (prev + next) * 0.5
		var d := next - prev
		var tilt: Basis = basis * Basis(Vector3.BACK, d.angle())
		var at := p + basis.x * mid.x + Vector3(0, mid.y, 0)
		# (The keystone and every other stone are the paler ones, so the joints read in the dark.)
		var key := k == (n + 1) / 2
		_box(STONE if k % 2 == 1 else DARK_STONE, Transform3D(tilt, at), Vector3(d.length() + 0.05, 0.34 if key else 0.24, 0.5 if key else 0.42), false)
		prev = next


func at_ground(p: Vector3) -> bool:
	return p.y > _h(p.x, p.z) - 0.8


## The Processional (Depths South): hooded knights every 4 m down both walls, a ribbed ceiling, banners, a marble floor
## under a red runner, and at the end the gate to the Reliquary between two great knights. Nothing here collides.
func _processional(pts: Array, width: float, height: float) -> void:
	var fy: float = (pts[0] as Vector3).y
	var hw := width * 0.5
	var z_e: float = (pts[1] as Vector3).z
	var x_end: float = (pts[2] as Vector3).x
	var x_start: float = (pts[1] as Vector3).x
	var z_gate: float = (pts[3] as Vector3).z
	# floors: marble slabs and a red runner, in pieces that do not overlap
	_flat(MARBLE, Vector2((x_start + x_end) * 0.5 + 0.0, z_e), fy, Vector2(x_start - x_end + width, width - 0.2), 0.0, 0.02)
	_flat(MARBLE, Vector2(x_end, (z_e + z_gate) * 0.5 - 0.0), fy, Vector2(width - 0.2, absf(z_gate - z_e) - hw), 0.0, 0.02)
	_flat(MARBLE, Vector2(x_start, ((pts[0] as Vector3).z + z_e) * 0.5 + hw * 0.5), fy, Vector2(width - 0.2, absf((pts[0] as Vector3).z - z_e) - hw), 0.0, 0.02)
	_flat(RUG_RED, Vector2((x_start + x_end) * 0.5, z_e), fy, Vector2(x_start - x_end + 1.4, 1.4), 0.0, 0.036)
	_flat(RUG_RED, Vector2(x_end, (z_e + z_gate) * 0.5 - 0.35), fy, Vector2(1.4, absf(z_gate - z_e) - 0.7), 0.0, 0.036)
	_flat(RUG_RED, Vector2(x_start, ((pts[0] as Vector3).z + z_e) * 0.5 + 0.35), fy, Vector2(1.4, absf((pts[0] as Vector3).z - z_e) - 0.7), 0.0, 0.036)
	# statues and ribs along the east-west run (north wall z_e - hw, south wall z_e + hw); the Ritual Chamber's archway is at x 18.8
	var x := x_start - 2.0
	var k := 0
	while x > x_end + 2.2:
		for sd: float in [-1.0, 1.0]:
			if sd < 0.0 and absf(x - 18.8) < 2.6:
				continue
			var wall_z := z_e + sd * hw
			_hooded_statue(Vector3(x, fy, wall_z - sd * 0.45), 0.0 if sd < 0.0 else PI, 0.85, k % 3 == 1, false)
		# a rib between the statues: pilasters and a beam across the vault
		var rx := x - 2.0
		if rx > x_end + 1.0:
			for sd: float in [-1.0, 1.0]:
				_box(DARK_STONE, Transform3D(Basis(), Vector3(rx, fy + height * 0.5, z_e + sd * (hw - 0.14))), Vector3(0.4, height, 0.28), false)
			_box(DARK_STONE, Transform3D(Basis(), Vector3(rx, fy + height - 0.14, z_e)), Vector3(0.4, 0.28, width), false)
			if absf(rx - 18.8) > 2.2:
				_banner_on(Vector3(rx, fy, z_e - hw), Vector2(0, 1), fy + height - 0.45, 0.8, 1.6)
			_banner_on(Vector3(rx, fy, z_e + hw), Vector2(0, -1), fy + height - 0.45, 0.8, 1.6)
		x -= 4.0
		k += 1
	# the Ritual Chamber's archway gets a frame
	for sx: float in [-1.0, 1.0]:
		_box(STONE, Transform3D(Basis(), Vector3(18.8 + sx * 1.7, fy + 1.7, z_e - hw + 0.1)), Vector3(0.35, 3.4, 0.4), false)
	_box(STONE, Transform3D(Basis(), Vector3(18.8, fy + 3.45, z_e - hw + 0.1)), Vector3(3.8, 0.35, 0.4), false)
	_light(Vector3(18.8, fy + 2.6, z_e - hw + 0.8), StoneGlow.LIGHT, 2.0, 7.0)
	# the gated door: a raised portcullis, a lintel, and two great hooded knights, glowing at the feet
	var gz := z_gate + 2.2
	_box(DARK_STONE, Transform3D(Basis(), Vector3(x_end, fy + height - 0.4, gz)), Vector3(width, 0.5, 0.5), false)
	for sx: float in [-1.0, 1.0]:
		_box(STONE, Transform3D(Basis(), Vector3(x_end + sx * (hw - 0.1), fy + (height - 0.4) * 0.5, gz)), Vector3(0.4, height - 0.4, 0.5), false)
	for i in int((width - 0.6) / 0.2) + 1:
		_box(IRON, Transform3D(Basis(), Vector3(x_end - hw + 0.4 + i * 0.2, fy + height - 1.0, gz)), Vector3(0.05, 1.2, 0.05), false)
	_box(IRON, Transform3D(Basis(), Vector3(x_end, fy + height - 1.55, gz)), Vector3(width - 0.5, 0.07, 0.07), false)
	_box(IRON, Transform3D(Basis(), Vector3(x_end, fy + height - 1.1, gz)), Vector3(width - 0.5, 0.07, 0.07), false)
	for sx: float in [-1.0, 1.0]:
		_hooded_statue(Vector3(x_end + sx * (hw - 0.35), fy, gz + 1.2), -sx * PI * 0.5, 1.1, true, false)
		_light(Vector3(x_end + sx * (hw - 0.9), fy + 1.0, gz + 1.6), StoneGlow.LIGHT, 2.2, 6.5)
