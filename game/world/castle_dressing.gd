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
	_ug = true
	for r: Array in L.ROOMS:
		_room_dressing_and_sconces(r)
	for t: Array in L.TUNNELS:
		_tunnel_torches(t[1], t[2], t[3])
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

## What each underground room holds: the crypt's tombs, the vault's shelves of confiscated
## black stone, the experiment hall's cages and chains, the Reliquary's glowing caskets; then
## the sconces on its four walls (a flame you see and a light).
func _room_dressing_and_sconces(r: Array) -> void:
	var c := Vector2(r[1], r[2])
	var floor_y: float = r[3]
	var w: float = r[4]
	var d: float = r[5]
	var hh: float = r[6]
	var doors: Array = r[7]
	_room_dressing(r[0], c, floor_y, w, d, hh, works._door_points(c, w, d, doors))
	var col: Color = D.ROOM_TORCH.get(r[0], D.TORCH_COLOR)
	for p: Vector3 in [Vector3(0, 0, -d * 0.5 + 0.4), Vector3(0, 0, d * 0.5 - 0.4), Vector3(-w * 0.5 + 0.4, 0, 0), Vector3(w * 0.5 - 0.4, 0, 0)]:
		_torch(Vector3(c.x + p.x, floor_y + minf(hh - 0.8, 3.2), c.y + p.z), col, maxf(w, d) * 0.8)


func _room_dressing(name_: String, c: Vector2, floor_y: float, w: float, d: float, hh: float, door_pts: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name_)
	match name_:
		"CryptHall":
			for sx: float in [-1.0, 1.0]:
				for k in int(d / 4.0) - 1:
					var at := Vector3(c.x + sx * (w * 0.5 - 2.0), floor_y, c.y - d * 0.5 + 3.0 + k * 4.0)
					if works._near_any(Vector2(at.x, at.z), door_pts, 3.5):
						continue
					_box(STONE, Transform3D(Basis(), at + Vector3(0, 0.45, 0)), Vector3(1.4, 0.9, 2.4), true)
					_box(DARK_STONE, Transform3D(Basis(), at + Vector3(0, 0.96, 0)), Vector3(1.55, 0.14, 2.55), false)
					_box(CLOTH, Transform3D(Basis(), at + Vector3(0, 1.04, -0.3)), Vector3(0.6, 0.04, 1.0), false)
		"Vault":
			for sx: float in [-1.0, 1.0]:
				for k in 3:
					var at := Vector3(c.x + sx * (w * 0.5 - 0.7), floor_y + 0.6 + k * 1.1, c.y)
					_box(WOOD, Transform3D(Basis(), at), Vector3(0.9, 0.08, d - 3.0), false)
					for n in 6:
						_box(_blackstone(), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at + Vector3(0, 0.22, lerpf(-d * 0.4, d * 0.4, n / 5.0))), Vector3(0.3, 0.38, 0.28), false)
		"ExperimentHall":
			for k in 4:
				var at := Vector3(c.x + lerpf(-w * 0.32, w * 0.32, k / 3.0), floor_y, c.y + d * 0.3)
				if works._near_any(Vector2(at.x, at.z), door_pts, 4.5):
					continue
				for b in 9:
					var a := TAU * b / 9.0
					_box(IRON, Transform3D(Basis(), at + Vector3(cos(a) * 1.1, 1.3, sin(a) * 1.1)), Vector3(0.07, 2.6, 0.07), false)
				_cylinder(IRON, at + Vector3(0, 2.6, 0), 1.2, 0.12, 9, false)
				_collision_box(Transform3D(Basis(), at + Vector3(0, 1.3, 0)), Vector3(2.2, 2.6, 2.2))
			for k in 6:
				var at := Vector3(c.x + rng.randf_range(-w * 0.4, w * 0.4), floor_y + hh - 0.1, c.y + rng.randf_range(-d * 0.4, 0.0))
				_box(IRON, Transform3D(Basis(), at - Vector3(0, 1.2, 0)), Vector3(0.06, 2.4, 0.06), false)
			_box(WOOD, Transform3D(Basis(), Vector3(c.x, floor_y + 0.9, c.y - d * 0.25)), Vector3(4.0, 0.15, 1.6), true)
		"Reliquary":
			for k in 10:
				var a := TAU * k / 10.0
				var at := Vector3(c.x + cos(a) * w * 0.38, floor_y, c.y + sin(a) * d * 0.38)
				_box(STONE, Transform3D(Basis(), at + Vector3(0, 0.55, 0)), Vector3(0.9, 1.1, 0.9), true)
				_box(_blackstone(), Transform3D(Basis(Vector3.UP, a), at + Vector3(0, 1.4, 0)), Vector3(0.5, 0.6, 0.5), false)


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
		_collision_box(Transform3D(Basis(), Vector3(5.0, fy + 1.4, z1 - 1.0)), Vector3(2.5, 2.8, 1.2))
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
		# Ground floor: two cross shields by the doors, a lit torch on each of the tower's sides.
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
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 0.8
	l.position = at
	add_child(l)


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
	_collision_box(Transform3D(Basis(), Vector3(c.x, fy + h * 0.5, c.y)), Vector3(size.x, h, size.y))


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
	_collision_box(Transform3D(Basis(), Vector3(c.x, fy + 0.9, c.y)), Vector3(half.x * 2.0, 1.8, half.y * 2.0))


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
		_bs_mat.albedo_color = D.BLACKSTONE_ALBEDO
		_bs_mat.roughness = 0.2
		_bs_mat.emission_enabled = true
		_bs_mat.emission = D.BLACKSTONE_EMISSION
		_bs_mat.emission_energy_multiplier = D.BLACKSTONE_ENERGY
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
	_table(Vector2(36.2, -21.0), fy, Vector2(2.2, 3.4), 0.95)
	_box(CANVAS, Transform3D(Basis(), Vector3(36.2, fy + 1.0, -21.0)), Vector3(2.0, 0.04, 3.2), false)
	for k in 6:
		_box([RED, IRON, CLOTH][k % 3], Transform3D(Basis(Vector3.UP, k), Vector3(36.2 + sin(k * 2.1) * 0.7, fy + 1.07, -21.0 + cos(k * 1.3) * 1.2)), Vector3(0.14, 0.12, 0.14), false)
	_candle(Vector3(35.4, fy + 0.97, -22.2), 0.28)
	for rx: float in [29.0, 31.0, 34.0]:
		_weapon_rack(Vector2(rx, z0 + 0.3), fy, false)
	_chest(Vector2(x1 - 0.5, -18.0), fy, true)
	_chest(Vector2(x1 - 0.5, -24.0), fy, true)
	_standard(Vector3(c.x + 3.0, fy + 6.2, z0 + 0.06), Vector2(0, 1), 1.8, 3.2)
	_shield(Vector3(x1 - 0.05, fy + 3.6, -21.0), Vector2(-1, 0))
	_lantern(Vector3(c.x, fy + 4.3, -21.0), 1.6)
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
