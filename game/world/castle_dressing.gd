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
# Dressed blocks for pieces, rough stones in mortar for whole walls (tools/paint_castle_stone.gd).
const STONE: Material = preload("res://assets/castle/stone/dressed.tres")
const RUBBLE: Material = preload("res://assets/castle/stone/rubble.tres")
const RUBBLE_ROUND: Material = preload("res://assets/castle/stone/rubble_round.tres")
const DARK_STONE := preload("res://assets/castle/stone/dressed_dark.tres")
const FLAG := preload("res://assets/castle/stone/flags.tres")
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
## The Great Hall's own surfaces (tools/paint_great_hall.gd).
const GH_TILES: Material = preload("res://assets/castle/hall/tiles.tres")
const GH_RUNNER: Material = preload("res://assets/castle/hall/runner.tres")
const GH_WASH: Material = preload("res://assets/castle/hall/limewash.tres")
const GH_PILLAR: Array[Material] = [preload("res://assets/castle/hall/pillar.tres"), preload("res://assets/castle/hall/pillar_chevron.tres")]
const NW_BOARDS: Material = preload("res://assets/castle/noble/boards.tres")
const NW_DADO: Material = preload("res://assets/castle/noble/dado.tres")
const NW_RUSH: Material = preload("res://assets/castle/noble/rush.tres")
const NW_RUG: Material = preload("res://assets/castle/noble/rug.tres")
const NW_SILK: Material = preload("res://assets/castle/noble/silk.tres")
const NW_COVER: Material = preload("res://assets/castle/noble/coverlet.tres")
const NW_WOOL: Material = preload("res://assets/castle/noble/wool.tres")
## The Chapel's (tools/paint_chapel.gd).
const CH_FIELD: Material = preload("res://assets/castle/chapel/field.tres")
const CH_VAULT: Material = preload("res://assets/castle/chapel/vault.tres")
const CH_FRIEZE: Material = preload("res://assets/castle/chapel/frieze.tres")
const CH_ROUNDEL: Material = preload("res://assets/castle/chapel/roundel.tres")
const CH_STAINED: Material = preload("res://assets/castle/chapel/stained.tres")
const CM_MAP: Material = preload("res://assets/castle/commandery/map.tres")   # tools/paint_commandery.gd
const BANNER: Material = preload("res://assets/castle/hall/linen.tres")   # every hung banner in the castle
const TRIM: Material = preload("res://assets/castle/stone/dressed.tres")
const KEEP_ROOMS := [["res://game/world/keep/k1_guardroom.gd"], ["res://game/world/keep/k2_quarters.gd"], ["res://game/world/keep/k3_command.gd"],
	["res://game/world/keep/k4_hall.gd", "res://game/world/keep/k4_throne_end.gd"]]   # what fills each floor of the Great Keep
const MASON := preload("res://game/world/stone_craft.gd")   # carved stone and church pieces, made like the CRAFT oak
const TRIM_BAND: Material = preload("res://assets/castle/stone/band.tres")
## Fire in that hall: a flame's yellow, not the deep orange that turned its white walls brown.
const GH_FIRE := Color(1.0, 0.74, 0.47)
const DISTRICT := 60.0
const CHESTS := preload("res://game/world/chest_models.gd")
const CRAFT := preload("res://game/world/oak_craft.gd")
## Rooms whose furniture is built by their own function below (stage E1), not by the generic extras.
const DEDICATED := ["GreatHall", "NobleWing", "Commandery", "Chapel"]

var L: Script
var _lanes: Array = []      # the walk lines the room being dressed keeps clear (see highcrown_dressing.gd)
var _skipped := 0
var _glass_mats := {}
var _batches := {}
var _body: StaticBody3D
## Set by the open world before this node is added: its saved pieces are then left for stream_steps, a few a frame.
var streamed := false
var _steps: Array[Callable] = []
var _ug := false
var _bs_mat: StandardMaterial3D
var _gold_mat: StandardMaterial3D
var _wax_mat: StandardMaterial3D
var _plain := {}   # small things in one colour: books, pewter, bread (_plain_mat)
var _flame: StandardMaterial3D


func _ready() -> void:
	if layout == null or terrain == null or works == null:
		return
	L = layout
	# Built before with the same layout, ground and scripts: load that (BakeScene) instead.
	var key := scene_key()
	if _load_pieces(key):
		return
	_build()
	if BakeScene.save_pieces(self, scene_kind(), key):
		_load_pieces(key)


func _load_pieces(key: String) -> bool:
	var saved := BakeScene.read_pieces(scene_kind(), key)
	if saved == null:
		return false
	for piece: PackedScene in saved.get_meta(&"pieces"):
		_steps.append(BakeScene.add_piece.bind(piece, self))
	_steps.append((func() -> void: works.match_underground(self)))
	if not streamed:
		for step in stream_steps():
			step.call()
	return true


## What is left to do to put these up (each a few milliseconds), when `streamed`.
func stream_steps() -> Array[Callable]:
	var out := _steps
	_steps = []
	return out


## The saved copy (BakeScene): its kind and key (the streamer, levels/realm/realm.gd, asks too).
func scene_kind() -> String:
	return "castle_dressing_%s" % name


func scene_key() -> String:
	if layout == null or terrain == null or not terrain.has_method(&"_cache_key"):
		return ""
	var tk: String = terrain.call(&"_cache_key")
	if tk == "":
		return ""
	return BakeCache.key(["res://game/world/castle_dressing.gd", "res://levels/highcrown/highcrown_dressing.gd",
		"res://game/world/castle_works.gd", "res://game/world/bake_scene.gd", "res://game/world/keep_flicker.gd",
		"res://game/world/keep_daylight.gd", "res://game/world/keep/keep_room.gd", "res://game/world/keep/keep_floors.gd", "res://game/world/keep/carved.gd", "res://game/world/keep/carved.gdshader",
		"res://game/world/keep/k1_guardroom.gd", "res://game/world/keep/k2_quarters.gd", "res://game/world/keep/k3_command.gd", "res://game/world/keep/k4_hall.gd", "res://game/world/keep/k4_make.gd", "res://game/world/keep/k4_vault.gd", "res://game/world/keep/k4_walls.gd", "res://game/world/keep/k4_crown.gd", "res://game/world/keep/k4_floor.gd", "res://assets/castle/keep/k4/k4_stone.gdshader", "res://assets/castle/keep/k4/k4_web.gdshader", "res://assets/castle/keep/k4/k4_gilt.gdshader", "res://assets/castle/keep/k4/k4_floor.gdshader",
		"res://game/world/keep/air.gd", "res://game/world/keep/flame.gdshader", "res://game/world/keep/coals.gdshader", "res://game/world/keep/sparks.gdshader", "res://game/world/keep/stained_glass.gdshader", "res://game/world/keep/beams.gdshader", "res://game/world/keep/motes.gdshader",
		"res://game/world/keep/k4_throne_end.gd", "res://game/world/keep/ways.gd", "res://game/world/chest_models.gd", "res://game/world/oak_craft.gd", "res://game/world/stone_craft.gd", "res://game/world/gullet_timbers.gd", "res://assets/castle/hall/tiles.tres", "res://assets/castle/noble/boards.tres", "res://assets/castle/chapel/field.tres", "res://assets/castle/commandery/dado.tres", "res://game/world/stained_glass.gdshader", layout.resource_path], [tk, name])


func _build() -> void:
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
			"Chapel":
				_chapel(h)
			"Commandery":
				_commandery(h)
	_keep_dressing()
	_spire_stair_and_towers()
	_k_light_pass()
	_k_flames = []   # keep mode ends here: the rooms and towers dressed below keep their own flames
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
		if dedicated and e in ["tables", "throne", "carpet", "chandeliers", "banners", "pews", "candles", "altar"]:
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
	if not open and not h[0] in ["NobleWing", "Chapel", "Commandery"]:
		for k in maxi(2, int(d / 9.0)):
			var l := OmniLight3D.new()
			l.light_color = GH_FIRE if h[0] == "GreatHall" else D.HALL_LIGHT_COLOR
			l.light_energy = D.HALL_LIGHT_ENERGY * (0.6 if h[0] == "GreatHall" else 1.0)   # its fires make their own pools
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

## The Great Hall as an English hall of the 12th century was finished (owner, 2026-12-26): inlaid clay tiles between the
## pillars and flagstones down the aisles, a woven runner up the steps to the high seat, limewashed walls with a painted
## foot (castle_works.gd), round pillars under round arches, an oak roof. Banners never hang across a gallery.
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
	# The floor between the pillars; the works' own flagstones show in the aisles, past a kerb of dressed stone.
	_overlay(GH_TILES, Rect2(c.x - 6.3, zn, 12.6, zs - zn), fy + 0.02, 0.0)
	for sx: float in [-1.0, 1.0]:
		_overlay(TRIM, Rect2(c.x + sx * 6.42 - 0.14, zn, 0.28, zs - zn), fy + 0.025, 0.0)
	# The dais: three solid steps of dressed stone, tiled behind their edges.
	var step_w := [13.0, 10.6, 8.2]
	var step_d := [6.0, 4.6, 3.2]
	var path: Array = [Vector2(zs - 0.4, fy + 0.085)]
	for k in 3:
		var sh := 0.35 * (k + 1)
		var sw: float = step_w[k]
		var sd: float = step_d[k]
		_box(TRIM, Transform3D(Basis(), Vector3(c.x, fy + sh * 0.5, zn + sd * 0.5)), Vector3(sw, sh, sd), true)
		_overlay(GH_TILES, Rect2(c.x - sw * 0.5 + 0.32, zn, sw - 0.64, sd - 0.32), fy + sh - 0.03, 0.0)
		path.append(Vector2(zn + sd + 0.03, (path[-1] as Vector2).y))
		path.append(Vector2(zn + sd + 0.02, fy + sh + 0.03))
	path.append(Vector2(zn + 1.3, fy + 1.08))
	_gh_runner(path, c.x, 3.0)
	_gh_high_seat(Vector3(c.x, fy + 1.05, zn + 1.9))
	_standard(Vector3(c.x, gy - 1.4, zn + 0.06), Vector2(0, 1), 6.0, 7.4)
	_standard(Vector3(c.x, fy + 19.3, zn + 0.06), Vector2(0, 1), 3.4, 3.2)   # above the upper door (35 to 39.2)
	for sx: float in [-1.0, 1.0]:
		_standard(Vector3(c.x + sx * 4.8, fy + 19.0, zn + 0.06), Vector2(0, 1), 2.2, 6.0)
		_brazier(Vector3(c.x + sx * 5.8, fy + 0.35, zn + 4.8), true, 2.2, 12.0)

	_gh_arcades(c, w, d, hh, fy)
	_gh_roof(c, w, d, hh, fy)
	for g: Dictionary in (h[9] as Dictionary).get("galleries", []):
		_gh_joists(g.rect, float(g.y) - 0.5)
	# Banners on the pillars' nave faces, a torch on every one.
	var n_p := int(d / 7.0)
	for sx: float in [-1.0, 1.0]:
		for k in n_p:
			var pz := c.y + lerpf(-d * 0.4, d * 0.4, float(k) / maxf(n_p - 1, 1))
			var px := c.x + sx * w * 0.27
			var face := Vector2(-sx, 0)
			if k > 0 and k < n_p - 1:
				_standard(Vector3(px - sx * 0.76, fy + 14.0, pz), face, 1.7, 6.6)
			_wall_torch(Vector3(px - sx * 0.7, fy + 3.3, pz), face, k % 2 == 1 and k < n_p - 1, GH_FIRE, D.FLOOR_LIGHT_ENERGY, 10.0)
	# Banners on the side walls under the galleries (they hang from 33.6, below the gallery floor at 35).
	for z: float in [-62.0, -55.0, -49.5]:
		_standard(Vector3(xw + 0.06, gy - 1.4, z), Vector2(1, 0), 2.2, 6.4)
	for z: float in [-62.0, -55.0, -48.0, -41.0, -34.0]:
		_standard(Vector3(xe - 0.06, gy - 1.4, z), Vector2(-1, 0), 2.2, 6.4)
	# Long tables and benches either side of the runner (centre 3.7 m off it), laid for a meal.
	for sx: float in [-1.0, 1.0]:
		var tx := c.x + sx * 4.3
		_table(Vector2(tx, -45.0), fy, Vector2(1.3, 20.0), 0.9)
		_table(Vector2(tx - sx * 1.15, -45.0), fy, Vector2(0.45, 19.0), 0.5)
		_table(Vector2(tx + sx * 1.15, -45.0), fy, Vector2(0.45, 19.0), 0.5)
		_gh_meal(tx, fy + 0.905, -54.2, -35.8)
	# Chandeliers (rings of candles on a chain), one real light under each.
	for k in 3:
		var cz := c.y + (k - 1) * 12.4
		_chandelier(Vector3(c.x, fy + hh - 5.5, cz), 2.2, 16, fy + hh)
		_light(Vector3(c.x, fy + hh - 6.5, cz), GH_FIRE, D.CHANDELIER_LIGHT_ENERGY * 1.5, 15.0)
	# The galleries (35): a runner on each; torches and shields between the windows.
	_gh_runner([Vector2(-45.0, gy + 0.03), Vector2(zn + 0.8, gy + 0.03)], xw + 1.25, 1.4)
	_gh_runner([Vector2(-31.2, gy + 0.03), Vector2(zn + 0.8, gy + 0.03)], xe - 1.25, 1.4)
	_gh_runner([Vector2(xe - 2.1, gy + 0.03), Vector2(xw + 2.1, gy + 0.03)], zn + 1.5, 1.4, true)
	for z: float in [-59.4, -46.8]:
		_wall_torch(Vector3(xw + 0.05, gy + 2.3, z), Vector2(1, 0), true, GH_FIRE, D.FLOOR_LIGHT_ENERGY * 0.7, 9.0)
	for z: float in [-65.0, -53.0]:
		_shield(Vector3(xw + 0.05, gy + 2.6, z), Vector2(1, 0))
	for z: float in [-59.4, -46.8, -34.2]:
		_wall_torch(Vector3(xe - 0.05, gy + 2.3, z), Vector2(-1, 0), true, GH_FIRE, D.FLOOR_LIGHT_ENERGY * 0.7, 9.0)
	for z: float in [-65.0, -53.0, -40.5]:
		_shield(Vector3(xe - 0.05, gy + 2.6, z), Vector2(-1, 0))
	for sx: float in [-1.0, 1.0]:
		_wall_torch(Vector3(c.x + sx * 8.0, gy + 2.3, zn + 0.05), Vector2(0, 1), false, GH_FIRE, D.FLOOR_LIGHT_ENERGY, 9.0)
	_lanes = []


## A length of woven carpet along `path` (points [along, y] in order), its middle at `across`; it runs along z, or along
## x if `along_x`. It follows steps, and its edges are never quite straight.
func _gh_runner(path: Array, across: float, width: float, along_x := false) -> void:
	var pts: Array = [path[0]]
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var n := maxi(1, int(a.distance_to(b) / 0.8))
		for k in n:
			pts.append(a.lerp(b, (k + 1.0) / n))
	var put := func(p: Vector2, side: float, down: float) -> Vector3:
		var x := across + side * width * 0.5 + 0.018 * sin(p.x * 1.7 + side * 2.0) + 0.01 * sin(p.x * 4.1 + side)
		return Vector3(p.x, p.y - down, x) if along_x else Vector3(x, p.y - down, p.x)
	var st := _st(GH_RUNNER, put.call(pts[0], 0.0, 0.0))
	var v := 0.0
	for i in pts.size() - 1:
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[i + 1]
		var v1 := v + p0.distance_to(p1) / width
		for f: Array in [[-1.0, 0.0, 0.0, 1.0, 0.0, 1.0], [-1.0, 0.04, -0.01, -1.0, 0.0, 0.0], [1.0, 0.0, 1.0, 1.0, 0.04, 1.01]]:
			var a: Vector3 = put.call(p0, f[0], f[1])
			var b: Vector3 = put.call(p0, f[3], f[4])
			var c: Vector3 = put.call(p1, f[3], f[4])
			var e: Vector3 = put.call(p1, f[0], f[1])
			var q := [[a, Vector2(f[2], v)], [b, Vector2(f[5], v)], [c, Vector2(f[5], v1)], [e, Vector2(f[2], v1)]]
			var want := Vector3.UP if f[0] != f[3] else (put.call(p0, f[0], 0.0) - put.call(p0, 0.0, 0.0) as Vector3)
			if f[0] != f[3] and absf(p1.y - p0.y) > 0.1:
				want = Vector3.BACK   # the drop at a step's edge
			var nm := (b - a).cross(e - a).normalized()
			var order := [0, 2, 1, 0, 3, 2]
			if nm.dot(want) < 0.0:
				nm = -nm
				order = [0, 1, 2, 0, 2, 3]
			for j: int in order:
				st.set_normal(nm)
				st.set_uv(q[j][1])
				st.add_vertex(q[j][0])
		v = v1


## The lord's seat: carved oak from the craftsman's kit, a red cushion, the Order's cross painted on its back.
func _gh_high_seat(at: Vector3) -> void:
	_craft("high_seat", CRAFT.high_seat, [], at)
	_box(RED, Transform3D(Basis(), at + Vector3(0, 0.68, 0.02)), Vector3(1.36, 0.13, 1.1), false)
	_pattee(Transform3D(Basis(), at + Vector3(0, 2.72, -0.53)), 1.0, RED)
	_collision_box(Transform3D(Basis(), at + Vector3(0, 0.3, 0)), Vector3(1.6, 0.6, 1.3))
	_collision_box(Transform3D(Basis(), at + Vector3(0, 2.4, -0.55)), Vector3(1.9, 4.4, 0.35))


## A turned or carved round thing: `prof` is its outline as [radius, height] from the foot up. Smooth round, crisp where
## the outline bends, with UVs in meters round it (castle_stone.gdshader, by_uv).
func _lathe(mat: Material, foot: Vector3, prof: Array, segs := 24) -> void:
	var st := _st(mat, foot)
	var uvs := GH_PILLAR.has(mat)   # the others share their batch with boxes, which have none
	for j in prof.size() - 1:
		var p0: Vector2 = prof[j]
		var p1: Vector2 = prof[j + 1]
		var out := Vector2(p1.y - p0.y, p0.x - p1.x).normalized()
		for i in segs:
			var a0 := TAU * i / segs
			var a1 := TAU * (i + 1) / segs
			for v: Array in [[a1, p0], [a0, p1], [a0, p0], [a1, p0], [a1, p1], [a0, p1]]:
				var dir := Vector3(cos(v[0]), 0, sin(v[0]))
				st.set_normal(dir * out.x + Vector3.UP * out.y)
				if uvs:
					st.set_uv(Vector2(-float(v[0]) * 0.7, 0))
				st.add_vertex(foot + dir * (v[1] as Vector2).x + Vector3.UP * (v[1] as Vector2).y)


## A cushion capital: round below, square above, `r` and `half` its measures, `h` high.
func _cushion(mat: Material, foot: Vector3, r: float, half: float, h: float) -> void:
	var st := _st(mat, foot)
	var at := func(i: int, j: int) -> Vector3:
		var a := TAU * i / 32.0
		var t := j / 6.0
		var dir := Vector2(cos(a), sin(a))
		var sq := half / maxf(absf(dir.x), absf(dir.y))
		var out := lerpf(r, sq, sqrt(1.0 - (1.0 - t) * (1.0 - t)))
		return foot + Vector3(dir.x * out, h * t, dir.y * out)
	for j in 6:
		for i in 32:
			_quad(st, at.call(i + 1, j), at.call(i, j), at.call(i, j + 1), at.call(i + 1, j + 1))


## The two rows of pillars and the round arches they carry up to the roof: moulded bases, shafts plain and grooved by
## turns, cushion capitals, wedge-shaped arch stones, limewashed wall above. Drawn only (the shafts' solid part is the works').
func _gh_arcades(c: Vector2, w: float, d: float, hh: float, fy: float) -> void:
	var n_p := int(d / 7.0)
	var step := d * 0.8 / (n_p - 1)
	var spring := fy + 15.9
	var top := fy + hh
	for sx: float in [-1.0, 1.0]:
		var px := c.x + sx * w * 0.27
		var zs: Array = []
		for k in n_p:
			var pz := c.y - d * 0.4 + step * k
			zs.append(pz)
			var foot := Vector3(px, fy, pz)
			_box(TRIM, Transform3D(Basis(), foot + Vector3(0, 0.14, 0)), Vector3(1.76, 0.28, 1.76), false)
			_lathe(GH_PILLAR[0], foot, [Vector2(0.86, 0.28), Vector2(0.89, 0.34), Vector2(0.86, 0.42), Vector2(0.77, 0.46), Vector2(0.77, 0.52),
					Vector2(0.81, 0.57), Vector2(0.77, 0.64), Vector2(0.70, 0.68)])
			_lathe(GH_PILLAR[k % 2], foot, [Vector2(0.70, 0.68), Vector2(0.70, 14.72)])
			_lathe(GH_PILLAR[0], foot, [Vector2(0.70, 14.72), Vector2(0.77, 14.76), Vector2(0.77, 14.82), Vector2(0.70, 14.86)])
			_cushion(TRIM, foot + Vector3(0, 14.86, 0), 0.70, 0.84, 0.78)
			_box(TRIM_BAND, Transform3D(Basis(), foot + Vector3(0, 15.77, 0)), Vector3(1.86, 0.26, 1.86), false)
		for k in n_p - 1:
			_gh_arch(px, (zs[k] + zs[k + 1]) * 0.5, step * 0.5, step * 0.5 - 0.78, spring, top)
		# A small arch at each end, from the last pillar to a corbel on the wall.
		for e: Array in [[zs[0], c.y - d * 0.5 + 0.5], [zs[-1], c.y + d * 0.5 - 0.5]]:
			var gap := absf(e[1] - e[0])
			var side := signf(e[1] - e[0])
			_gh_arch(px, (float(e[0]) + float(e[1])) * 0.5 + side * 0.39, gap * 0.5 - 0.39, gap * 0.5 - 0.39, spring, top)
			_gh_fill(px, minf(e[0], e[0] + side * 0.78), maxf(e[0], e[0] + side * 0.78), spring, top)
			for j in 3:
				var out: float = [0.62, 0.42, 0.22][j]
				_box(TRIM, Transform3D(Basis(), Vector3(px, spring - 0.13 - 0.26 * j, float(e[1]) - side * out * 0.5)), Vector3(1.1 - 0.16 * j, 0.26, out), false)


func _gh_fill(px: float, z0: float, z1: float, y0: float, y1: float) -> void:
	_box(GH_WASH, Transform3D(Basis(), Vector3(px, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), Vector3(0.9, y1 - y0, z1 - z0), false)


## One arch along z: its middle at `z`, wall over it `half` to either side, opening radius `r`.
func _gh_arch(px: float, z: float, half: float, r: float, spring: float, top: float) -> void:
	var ring := 0.42 if r > 2.0 else 0.32
	var n := maxi(9, roundi(PI * r / 0.5) | 1)
	var b := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)   # x along the wall, y up, z through it
	for k in n:
		var t0 := PI * (k + 0.015) / n
		var t1 := PI * (k + 0.985) / n
		var deep := 0.52 + 0.008 * float((k * 5) % 3)
		var out := r + ring + 0.012 * float((k * 3) % 4)
		var pts := [Vector2(cos(t1), sin(t1)) * r, Vector2(cos(t0), sin(t0)) * r, Vector2(cos(t0), sin(t0)) * out, Vector2(cos(t1), sin(t1)) * out]
		var v: Array = []
		for dz: float in [-deep, deep]:
			for p: Vector2 in pts:
				v.append(Vector3(px, spring, z) + b * Vector3(p.x, p.y, dz))
		var st := _st(TRIM if k % 2 == 0 else TRIM_BAND, v[0])
		for f: Array in [[4, 5, 6, 7], [1, 0, 3, 2], [5, 1, 2, 6], [0, 4, 7, 3], [7, 6, 2, 3], [0, 1, 5, 4]]:
			_quad(st, v[f[0]], v[f[1]], v[f[2]], v[f[3]])
	# The wall over it, in upright strips that end inside the ring.
	var wash := _st(GH_WASH, Vector3(px, spring, z))
	var rr := r + ring * 0.5
	for k in 24:
		var u0 := half * (k / 12.0 - 1.0)
		var u1 := half * ((k + 1) / 12.0 - 1.0)
		var y0 := spring + sqrt(maxf(0.0, rr * rr - u0 * u0))
		var y1 := spring + sqrt(maxf(0.0, rr * rr - u1 * u1))
		for s: float in [-1.0, 1.0]:
			var a := Vector3(px + s * 0.45, y0, z + u0)
			var e := Vector3(px + s * 0.45, y1, z + u1)
			var f := Vector3(px + s * 0.45, top, z + u1)
			var g := Vector3(px + s * 0.45, top, z + u0)
			if s < 0.0:
				_quad(wash, a, e, f, g)
			else:
				_quad(wash, e, a, g, f)


## The oak roof: boards on joists on `count` heavy beams, each beam braced off a stone corbel in the wall.
func _gh_roof(c: Vector2, w: float, d: float, hh: float, fy: float, count := 10) -> void:
	var top := fy + hh
	_box(PLANK, Transform3D(Basis(), Vector3(c.x, top - 0.02, c.y)), Vector3(w - 1.0, 0.04, d - 1.0), false)
	var x := -w * 0.5 + 1.0
	while x < w * 0.5 - 0.6:
		_box(WOOD, Transform3D(Basis(), Vector3(c.x + x, top - 0.14, c.y)), Vector3(0.15, 0.2, d - 1.0), false)
		x += 0.92
	var step := d / count
	for k in count:
		var z := c.y + step * (k - (count - 1) * 0.5)
		_box(WOOD, Transform3D(Basis(), Vector3(c.x, top - 0.44, z)), Vector3(w - 1.0, 0.42, 0.38), false)
		for s: float in [-1.0, 1.0]:
			var wx := c.x + s * (w * 0.5 - 0.5)
			_box(WOOD, Transform3D(Basis(), Vector3(wx - s * 0.14, top - 1.65, z)), Vector3(0.28, 2.0, 0.3), false)
			for j in 2:
				_box(TRIM, Transform3D(Basis(), Vector3(wx - s * (0.21 - 0.07 * j), top - 2.77 - 0.24 * j, z)), Vector3(0.42 - 0.14 * j, 0.24, 0.46 - 0.08 * j), false)
			# A curved brace: three straight lengths.
			var arc: Array = []
			for j in 4:
				var a := PI * 0.5 * j / 3.0
				arc.append(Vector3(wx - s * (0.24 + 1.7 * (1.0 - cos(a))), top - 2.35 + 1.7 * sin(a), z))
			for j in 3:
				_k_beam(WOOD, arc[j], arc[j + 1], 0.24)


## What carries a gallery: joists across it with their ends out past the edge, on a beam along the front and one on the
## wall. `y` is the underside of its planks.
func _gh_joists(r: Rect2, y: float) -> void:
	var along_z := r.size.y > r.size.x
	var lng := maxf(r.size.x, r.size.y)
	var wide := minf(r.size.x, r.size.y)
	var mid := r.get_center()
	var put := func(l: float, a: float, up: float, size: Vector3) -> void:   # `l` along the gallery, `a` across it
		var at := Vector3(mid.x + a, y + up, mid.y + l) if along_z else Vector3(mid.x + l, y + up, mid.y + a)
		_box(WOOD, Transform3D(Basis(), at), Vector3(size.z, size.y, size.x) if along_z else size, false)
	var n := int(lng / 0.85)
	for k in n:
		put.call(lng * ((k + 0.5) / n - 0.5), 0.0, -0.13, Vector3(0.17, 0.26, wide + 0.22))
	for s: float in [-1.0, 1.0]:
		put.call(0.0, s * (wide * 0.5 - 0.22), -0.41, Vector3(lng, 0.3, 0.26))
		put.call(0.0, s * (wide * 0.5 - 0.1), -0.13, Vector3(lng, 0.26, 0.05))   # boards between the joists' ends


## A meal on a long table (its boards' top at `y`): pewter, turned bowls, bread, jugs, candles on iron prickets.
func _gh_meal(x: float, y: float, z0: float, z1: float) -> void:
	var pewter := _plain_mat("pewter", Color(0.36, 0.355, 0.33), 0.5, 0.75)
	var crust := _plain_mat("crust", Color(0.40, 0.235, 0.105), 0.95)
	var clay := _plain_mat("clay", Color(0.36, 0.25, 0.14), 0.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(x)
	var plate := [Vector2(0.0, 0.004), Vector2(0.10, 0.004), Vector2(0.125, 0.018), Vector2(0.165, 0.024), Vector2(0.165, 0.018), Vector2(0.10, 0.0)]
	var bowl := [Vector2(0.05, 0.0), Vector2(0.095, 0.035), Vector2(0.115, 0.08), Vector2(0.105, 0.08), Vector2(0.08, 0.035), Vector2(0.0, 0.018)]
	var cup := [Vector2(0.034, 0.0), Vector2(0.044, 0.05), Vector2(0.04, 0.115), Vector2(0.034, 0.115), Vector2(0.034, 0.03), Vector2(0.0, 0.025)]
	var jug := [Vector2(0.065, 0.0), Vector2(0.105, 0.07), Vector2(0.105, 0.13), Vector2(0.055, 0.22), Vector2(0.065, 0.29), Vector2(0.05, 0.29), Vector2(0.04, 0.2)]
	var loaf := [Vector2(0.10, 0.0), Vector2(0.135, 0.03), Vector2(0.12, 0.075), Vector2(0.07, 0.10), Vector2(0.0, 0.108)]
	plate.reverse()   # outlines run from the foot up the outside
	var z := z0
	var k := 0
	while z < z1:
		for s: float in [-1.0, 1.0]:
			if rng.randf() < 0.78:
				var at := Vector3(x + s * (0.42 + rng.randf_range(-0.03, 0.03)), y, z + rng.randf_range(-0.12, 0.12))
				if rng.randf() < 0.6:
					_lathe(pewter, at, plate, 16)
				else:
					_lathe(PLANK, at, bowl, 14)
				if rng.randf() < 0.8:
					_lathe(pewter if rng.randf() < 0.4 else clay, at + Vector3(-s * 0.16, 0, 0.2 + rng.randf_range(-0.04, 0.04)), cup, 10)
		match k % 4:
			0, 2:
				for m in 3:
					var at := Vector3(x + 0.13 * (m - 1), y, z + 0.4 + 0.09 * (m % 2))
					_lathe(IRON, at, [Vector2(0.055, 0.0), Vector2(0.05, 0.012), Vector2(0.012, 0.02), Vector2(0.012, 0.07), Vector2(0.045, 0.08), Vector2(0.0, 0.085)], 8)
					_candle(at + Vector3(0, 0.08, 0), 0.11 + 0.06 * rng.randf())
			1:
				_lathe(crust, Vector3(x + 0.05, y, z + 0.4), loaf, 14)
				_lathe(crust, Vector3(x - 0.16, y, z + 0.6), loaf, 14)
			3:
				_lathe(clay, Vector3(x + 0.08, y, z + 0.45), jug, 14)
		z += 0.92
		k += 1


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
	_k_flicker_begin()
	_commit()   # what was dressed before is not the keep's
	var floors := Node3D.new()
	floors.name = "KeepFloors"
	floors.set_script(load("res://game/world/keep/keep_floors.gd"))
	for i in 4:
		var top := float(fl[i + 1][0]) - 1.0 if i < 3 else float(fl[3][0]) + 18.0
		_k_floor(floors, i, KEEP_ROOMS[i], inner, float(fl[i][0]), top, holes)
	add_child(floors)
	_k_ways(inner, holes)
	_spire_walk(inner, kc, ks)
	_k_inner_stairs()
	_k_outside_lights()
	_k_daylight(inner)
	_lanes = []


## One floor of the keep: its room scripts (game/world/keep/) build it, everything under a node of its own.
func _k_floor(floors: Node3D, i: int, rooms: Array, inner: Rect2, fy: float, ceil_y: float, holes: Array) -> void:
	_lanes = D.KEEP_LANES[int(fy)]
	var root := Node3D.new()
	root.name = "KeepFloor%d" % (i + 1)
	root.set_meta(&"floor", i)
	var had := get_child_count()
	for path: String in rooms:
		_k_room(path, root, inner, fy, ceil_y, holes)
	_commit()
	for c in get_children().slice(had):
		if not c is OmniLight3D:   # (those join the flicker node in _k_light_pass)
			remove_child(c)
			root.add_child(c)
	floors.add_child(root)


func _k_room(path: String, root: Node3D, inner: Rect2, fy: float, ceil_y: float, holes: Array) -> void:
	var room: RefCounted = (load(path) as GDScript).new()
	room.d = self
	room.root = root
	room.inner = inner
	room.fy = fy
	room.ceil_y = ceil_y
	room.holes = holes
	room.build()


## The keep's stairs and doorways (they belong to no one floor).
func _k_ways(inner: Rect2, holes: Array) -> void:
	var root := Node3D.new()
	root.name = "KeepWays"
	add_child(root)
	_k_room("res://game/world/keep/ways.gd", root, inner, 24.0, 75.0, holes)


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


## K1: the Keep Guardroom: the gate watch's post and the tower's store. A heavy winch for the Keep Gate, weapon racks,
## a mess table on trestles, straw pallets, a store bay, a well head, a duty board, splayed arrow loops, a worn track.
func _keep_guardroom(inner: Rect2, fy: float, ceil_y: float) -> void:
	_lanes = D.KEEP_LANES[24]
	var x0 := inner.position.x
	var x1 := inner.end.x
	var z0 := inner.position.y
	var z1 := inner.end.y
	_beams(inner, ceil_y - 0.3, 5)
	_k_joists(inner, ceil_y)
	_k_lantern(Vector3(0.0, fy + 3.9, -80.5), 5.3, 4.6, 11.0)   # the watch lantern over the crossing: the only light in the room's middle
	# The flagstones: a worn, polished track from the gate to the stair foot and to the postern; straw trodden in by the pallets.
	for ln: Array in _lanes:
		for i in ln.size() - 1:
			_k_strip(_km("worn"), ln[i], ln[i + 1], 1.7, fy)
	_k_strip(_km("straw"), Vector2(-6.4, z0 + 1.9), Vector2(2.2, z0 + 1.9), 1.5, fy + 0.005)
	_k_strip(_km("straw"), Vector2(-3.0, z0 + 3.1), Vector2(-0.6, z0 + 3.0), 0.9, fy + 0.005)
	# The winch beside the south door: a timber drum on two posts with a spoked wheel, the chain up through a slot in the ceiling.
	var wz := z1 - 1.0
	if _prop_ok(Vector2(5.0, wz), Vector2(1.3, 0.7)):
		for px: float in [3.9, 6.1]:
			_box(WOOD, Transform3D(Basis(), Vector3(px, fy + 1.5, wz)), Vector3(0.34, 3.0, 0.7), false)
			_box(WOOD, Transform3D(Basis(), Vector3(px, fy + 0.15, wz)), Vector3(0.5, 0.3, 1.5), false)
			_box(IRON, Transform3D(Basis(), Vector3(px, fy + 2.2, wz)), Vector3(0.38, 0.5, 0.4), false)
			_k_beam(WOOD, Vector3(px, fy + 0.4, wz - 0.7), Vector3(px, fy + 1.9, wz - 0.1), 0.18)
		_box(WOOD, Transform3D(Basis(), Vector3(5.0, fy + 3.1, wz)), Vector3(2.6, 0.3, 0.5), false)
		_box(WOOD, Transform3D(Basis(), Vector3(5.0, fy + 2.2, wz)), Vector3(1.9, 1.0, 1.0), false)
		_box(WOOD, Transform3D(Basis(Vector3.RIGHT, PI * 0.25), Vector3(5.0, fy + 2.2, wz)), Vector3(1.9, 1.0, 1.0), false)
		for k in 4:
			_box(IRON, Transform3D(Basis(), Vector3(4.2 + k * 0.55, fy + 2.2, wz)), Vector3(0.08, 1.06, 1.06), false)
		var wc := Vector3(6.75, fy + 2.1, wz)
		for k in 8:
			var a0 := TAU * k / 8.0
			var a1 := TAU * (k + 1) / 8.0
			_k_beam(WOOD, wc + Vector3(0, cos(a0) * 0.95, sin(a0) * 0.95), wc + Vector3(0, cos(a1) * 0.95, sin(a1) * 0.95), 0.12)
			_k_beam(WOOD, wc, wc + Vector3(0, cos(a0) * 0.95, sin(a0) * 0.95), 0.07)
		_box(IRON, Transform3D(Basis(), wc + Vector3(0.1, 0, 0)), Vector3(0.12, 0.2, 0.2), false)
		_k_beam(IRON, wc + Vector3(0.15, 0.95, 0), wc + Vector3(0.5, 0.95, 0), 0.08)
		for cx: float in [4.85, 5.0, 5.15]:
			_box(IRON, Transform3D(Basis(), Vector3(cx, (fy + 2.7 + ceil_y) * 0.5, wz - 0.3)), Vector3(0.05, ceil_y - fy - 2.7, 0.05), false)
		for k in 12:
			_box(IRON, Transform3D(Basis(), Vector3(5.0, fy + 3.0 + k * 0.55, wz - 0.3)), Vector3(0.22, 0.07, 0.07), false)
		_box(_km("ink"), Transform3D(Basis(), Vector3(5.0, ceil_y, wz - 0.3)), Vector3(0.7, 0.06, 0.9), false)
		for px: float in [3.9, 6.1]:
			_collision_box(Transform3D(Basis(), Vector3(px, fy + 1.5, wz)), Vector3(0.34, 3.0, 0.7))
		_collision_box(Transform3D(Basis(), Vector3(5.0, fy + 2.2, wz)), Vector3(1.9, 1.0, 1.0))
	for z: float in [-91.5, -89.0, -79.5, -77.0]:
		_weapon_rack(Vector2(x1 - 0.5, z), fy, true)
	# The postern's north jamb: a spear rack and a weapon chest; the bar's brackets either side of the door.
	_chest(Vector2(x1 - 0.8, -87.2), fy, true)
	for k in 2:
		_box(IRON, Transform3D(Basis(), Vector3(x1 - 0.12, fy + 1.0 + k * 1.1, -86.2)), Vector3(0.1, 0.12, 0.5), false)
	_box(WOOD, Transform3D(Basis(), Vector3(x1 - 0.2, fy + 2.2, -82.3)), Vector3(0.18, 0.2, 0.2), false)
	_box(WOOD, Transform3D(Basis(), Vector3(x1 - 0.2, fy + 2.2, -86.7)), Vector3(0.18, 0.2, 0.2), false)
	# The bar itself is not drawn across the doorway: the postern opens in play, and a drawn bar would hang in the open door.
	_box(WOOD, Transform3D(Basis(), Vector3(x1 - 0.2, fy + 0.15, -87.6)), Vector3(0.14, 0.2, 2.2), false)   # the bar, laid down by the jamb
	# The mess table with benches, a dropped gauntlet and a dice cup.
	_k_table(Vector2(5.0, -91.0), fy, Vector2(3.2, 1.1), 0.9)
	_k_bench(Vector2(5.0, -92.3), fy, true, 3.0, true)
	_k_bench(Vector2(5.0, -89.7), fy, true, 3.0, true)
	_candle(Vector3(4.3, fy + 0.9, -91.0), 0.3)
	_candle(Vector3(5.8, fy + 0.9, -91.1), 0.25)
	_box(IRON, Transform3D(Basis(Vector3.UP, 0.5), Vector3(5.1, fy + 0.93, -90.8)), Vector3(0.3, 0.07, 0.14), false)
	_box(WOOD, Transform3D(Basis(), Vector3(5.6, fy + 0.98, -91.2)), Vector3(0.1, 0.12, 0.1), false)
	_box(CLOTH, Transform3D(Basis(Vector3.UP, 0.7), Vector3(5.45, fy + 0.93, -90.9)), Vector3(0.05, 0.05, 0.05), false)
	_box(WOOD, Transform3D(Basis(), Vector3(4.7, fy + 0.96, -91.3)), Vector3(0.11, 0.1, 0.11), false)
	_box(WOOD, Transform3D(Basis(), Vector3(6.2, fy + 0.96, -90.7)), Vector3(0.11, 0.1, 0.11), false)
	# Straw pallets for the gate watch on the north wall.
	for bx: float in [-4.5, -2.0, 0.6]:
		_k_bed(Vector2(bx, z0 + 0.6), fy, false, RED, 1.0)
	# The store bay along the north wall: barrels two high, crates, sacks, a plank pile.
	for k in 3:
		_barrel(Vector3(2.9 + k * 0.95, fy, z0 + 0.6))
	for k in 2:
		if _k_ok(Vector2(3.4 + k * 0.95, z0 + 0.6), Vector2(0.45, 0.45)):
			_barrel(Vector3(3.4 + k * 0.95, fy + 0.9, z0 + 0.6))
	_crate(Vector3(6.2, fy, z0 + 0.6), 0.9)
	_crate(Vector3(6.2, fy + 0.9, z0 + 0.6), 0.7)
	_crate(Vector3(7.3, fy, z0 + 0.6), 0.8)
	_k_sack(Vector3(8.4, fy, z0 + 0.6), 0.8, 0.2, true)
	_k_sack(Vector3(9.2, fy, z0 + 0.7), 0.8, -0.3, true)
	_k_sack(Vector3(8.8, fy + 0.5, z0 + 0.65), 0.7, 0.5, false)
	_k_sack(Vector3(10.2, fy, z0 + 0.9), 0.8, 0.1, true)
	for k in 5:
		_box(PLANK, Transform3D(Basis(Vector3.UP, 0.04 * k), Vector3(10.2, fy + 0.07 + k * 0.1, z0 + 2.3)), Vector3(0.28, 0.09, 1.7), false)
	# West strip: a chest and a stack of crates by the stair side, a chain bundle by the winch.
	_barrel(Vector3(-10.5, fy, z0 + 0.7))
	_barrel(Vector3(-9.6, fy, z0 + 0.5))
	_crate(Vector3(-10.6, fy, z0 + 2.0), 1.0)
	_crate(Vector3(-10.6, fy + 1.0, z0 + 2.0), 0.8)
	for k in 6:
		_box(IRON, Transform3D(Basis(Vector3.UP, k * 0.7), Vector3(7.4, fy + 0.05 + 0.06 * k, wz + 0.1)), Vector3(0.5 - 0.05 * k, 0.07, 0.3), false)
	_k_well(Vector2(-4.5, -91.0), fy)
	# The gate: a duty board with chalk tallies on the west jamb, benches either side.
	_k_panel(WOOD, Vector2(-3.0, z1), Vector2(0, -1), 1.1, fy + 1.5, fy + 3.0, 0.02)
	_k_panel(IRON, Vector2(-3.0, z1), Vector2(0, -1), 1.2, fy + 2.9, fy + 3.0, 0.035)
	_k_panel(IRON, Vector2(-3.0, z1), Vector2(0, -1), 1.2, fy + 1.45, fy + 1.55, 0.035)
	for k in 5:
		for j in 4:
			_box(CLOTH, Transform3D(Basis(), Vector3(-3.4 + k * 0.2, fy + 2.5 - j * 0.3, z1 - 0.06)), Vector3(0.015 if j % 2 == 0 else 0.06, 0.16, 0.01), false)
	_k_bench(Vector2(2.4, z1 - 0.5), fy, true, 1.0, true)
	_k_bench(Vector2(-2.5, z1 - 0.5), fy, true, 1.2, true)
	# Arrow loops, splayed inside (drawn: a pale reveal round a dark slit).
	for lx: float in [-8.0, 5.5, 9.3]:
		_k_loop(Vector2(lx, z0), Vector2(0, 1), fy + 2.2)
	for lz: float in [-79.0, -91.0]:
		_k_loop(Vector2(x0, lz), Vector2(1, 0), fy + 2.2)
	for sx: float in [-1.0, 1.0]:
		_shield(Vector3(sx * 3.8, fy + 4.3, z1 - 0.05), Vector2(0, -1))
		_shield(Vector3(sx * 7.5, fy + 4.3, z1 - 0.05), Vector2(0, -1))
	_standard(Vector3(-1.0, fy + 8.5, z0 + 0.06), Vector2(0, 1), 2.6, 4.6)
	_shield(Vector3(x1 - 0.05, fy + 4.2, -81.0), Vector2(-1, 0))
	_shield(Vector3(x1 - 0.05, fy + 4.2, -88.0), Vector2(-1, 0))
	# Sparse and functional: a lit torch at the gate (over the winch), at the stair foot, at the postern and over the store bay;
	# one brazier where the guards sit (by the mess table); candles on the table. The rest of the brackets stand cold.
	_k_torch(Vector3(-5.5, fy + 3.2, z1 - 0.05), Vector2(0, -1), true)
	_k_torch(Vector3(5.0, fy + 4.4, z1 - 0.05), Vector2(0, -1), true)   # over the winch, clear of its frame
	_k_torch(Vector3(x1 - 0.05, fy + 3.2, -84.5 + 3.5), Vector2(-1, 0), true)
	_k_torch(Vector3(x1 - 0.05, fy + 3.2, -84.5 - 3.5), Vector2(-1, 0), true)
	_k_torch(Vector3(2.0, fy + 3.2, z0 + 0.05), Vector2(0, 1), true)
	_k_brazier(Vector3(8.4, fy, -90.2), true, 3.4, 10.0)
	_k_lamp(Vector3(5.0, fy + 1.3, -91.0), K_CANDLE, 0.8, 4.5)
	_k_furnish_k1(inner, fy)


## K2: the Knights' Quarters: a hooded fireplace, box beds with chests, armour stands in a row, a long table
## on trestles, peg rows with cloaks, a rules board, limewashed walls. Herringbone floor, the red runner.
func _keep_quarters(inner: Rect2, fy: float, ceil_y: float, holes: Array) -> void:
	_lanes = D.KEEP_LANES[35]
	var x0 := inner.position.x
	var x1 := inner.end.x
	var z0 := inner.position.y
	var z1 := inner.end.y
	_overlay_holes(HERRING, inner, fy, 0.0, holes)
	_overlay_holes(RUG_RED, Rect2(-1.1, -91.0, 2.2, 17.7), fy, 0.02, holes)
	_overlay_holes(_km("pale"), Rect2(-0.5, -90.0, 1.0, 14.5), fy, 0.05, holes)
	_beams(inner, ceil_y - 0.3, 5)
	_k_joists(inner, ceil_y)
	# Limewashed walls to 5 m with a red painted line, the south door left open.
	_k_wall_ring(_km("lime"), inner, fy, fy + 5.2, {"s": [[-1.7, 1.7, fy + 4.4]]}, 0.0)
	_k_wall_ring(RED, inner, fy + 5.2, fy + 5.34, {"s": [[-1.7, 1.7, fy + 4.4]]}, 0.02)
	# The hearth: the main light of the floor (a shadow-casting fire under the hood); the other brackets stand cold, candles do the rest.
	_k_fireplace(Vector2(-4.5, z0), Vector2(0, 1), fy, ceil_y)
	_k_lamp(Vector3(-4.5, fy + 0.9, z0 + 1.0), K_HEARTH, 6.0, 14.0, true, 0.22)
	_k_logs(Vector3(-1.9, fy, z0 + 0.4), false, 1.0, 3)
	_box(WOOD, Transform3D(Basis(), Vector3(-7.0, fy + 0.25, z0 + 0.5)), Vector3(0.7, 0.5, 0.7), false)
	_box(CANVAS, Transform3D(Basis(), Vector3(-7.0, fy + 0.52, z0 + 0.5)), Vector3(0.6, 0.06, 0.6), false)
	# Beds on the west wall: box beds with a chest at each foot and a cross over each; the last stripped, its chest open and empty.
	var bz: Array = [-77.5, -80.5, -83.5]
	for k in 3:
		var z: float = bz[k]
		_k_bed(Vector2(x0 + 1.0, z), fy, true, RED, 1.0, k == 2)
		_chest(Vector2(x0 + 1.0, z + 1.5), fy, true, 1.0, k == 2)
		var cc := Vector3(x0 + 0.04, fy + 4.2, z)
		_box(_gold(), Transform3D(Basis(), Vector3(x0 + 0.06, fy + 3.3, z)), Vector3(0.05, 0.38, 0.05), false)
		_box(_gold(), Transform3D(Basis(), Vector3(x0 + 0.06, fy + 3.4, z)), Vector3(0.05, 0.05, 0.3), false)
		_shield(cc, Vector2(1, 0))
		# Boots in pairs and a folded blanket.
		_box(WOOD, Transform3D(Basis(), Vector3(x0 + 1.9, fy + 0.07, z - 0.7)), Vector3(0.14, 0.14, 0.3), false)
		_box(WOOD, Transform3D(Basis(), Vector3(x0 + 1.9, fy + 0.07, z - 0.45)), Vector3(0.14, 0.14, 0.3), false)
	# Candles by the beds: a stub on each of the first two chests, one light between them (dim and close).
	for k in 2:
		_candle(Vector3(x0 + 1.0, fy + 0.53, float(bz[k]) + 1.5), 0.26 - 0.06 * k)
	_k_lamp(Vector3(x0 + 1.5, fy + 1.5, -80.4), K_CANDLE, 1.0, 5.5)
	# The garderobe: a closed timber door in a stone surround in the west wall (does not open).
	_k_panel(DARK_STONE, Vector2(x0, -86.5), Vector2(1, 0), 1.6, fy, fy + 2.5, 0.0)
	_k_panel(WOOD, Vector2(x0, -86.5), Vector2(1, 0), 1.1, fy, fy + 2.2, 0.03)
	for k in 2:
		_k_panel(IRON, Vector2(x0, -86.5), Vector2(1, 0), 1.1, fy + 0.5 + k * 1.1, fy + 0.62 + k * 1.1, 0.05)
	_box(IRON, Transform3D(Basis(), Vector3(x0 + 0.12, fy + 1.1, -86.1)), Vector3(0.06, 0.2, 0.06), false)
	# Armour stands: three in a row on the east side facing the room, two by the north-east, two by the south-west corner.
	for az: float in [-87.5, -85.5, -83.5]:
		_armour_stand(Vector2(6.4, az), fy, Vector2(-1, 0))
	for sx: float in [3.3, 5.0]:
		_armour_stand(Vector2(sx, z0 + 0.7), fy, Vector2(0, 1))
	_armour_stand(Vector2(x0 + 0.8, z1 - 0.9), fy, Vector2(1, 0))
	_armour_stand(Vector2(x0 + 0.8, z1 - 2.2), fy, Vector2(1, 0))
	# The long table on trestles, benches, bowls and mugs, a candle; a whetstone and oil on a bench by the stands.
	_k_table(Vector2(4.0, -82.0), fy, Vector2(1.1, 3.4), 0.9)
	_k_bench(Vector2(5.0, -82.0), fy, false, 3.2, true)
	_k_bench(Vector2(3.0, -82.0), fy, false, 3.2, true)
	_candle(Vector3(4.0, fy + 0.9, -82.8), 0.3)
	_candle(Vector3(4.0, fy + 0.9, -81.3), 0.22)
	_k_lamp(Vector3(4.0, fy + 1.4, -82.0), K_CANDLE, 1.3, 6.0)
	for k in 4:
		_box(WOOD, Transform3D(Basis(), Vector3(3.8 + (k % 2) * 0.4, fy + 0.93, -83.4 + k * 0.6)), Vector3(0.14, 0.07, 0.14), false)
		_box(IRON, Transform3D(Basis(), Vector3(3.7 + (k % 2) * 0.5, fy + 0.95, -83.1 + k * 0.5)), Vector3(0.07, 0.1, 0.07), false)
	_box(IRON, Transform3D(Basis(Vector3.UP, 0.4), Vector3(6.9, fy + 0.55, -89.2)), Vector3(0.3, 0.06, 0.1), false)
	_box(WOOD, Transform3D(Basis(), Vector3(6.9, fy + 0.5, -89.2)), Vector3(0.5, 0.06, 0.2), false)
	# Weapon racks and helmets with cloaks on pegs either side of the south door.
	for sx: float in [-1.0, 1.0]:
		_weapon_rack(Vector2(sx * 5.8, z1 - 0.5), fy, false)
		_peg_row(Vector3(sx * 8.8, fy + 2.4, z1 - 0.1), Vector2(0, -1), 4)
		for k in 3:
			_box(CANVAS if k % 2 == 0 else RED, Transform3D(Basis(), Vector3(sx * 8.8 + (k - 1) * 0.45, fy + 1.55, z1 - 0.12)), Vector3(0.3, 1.0, 0.05), false)
	# The Order's rules on a board by the door (text unreadable) and a banner stand.
	_k_panel(WOOD, Vector2(-3.4, z1), Vector2(0, -1), 1.0, fy + 2.0, fy + 3.3, 0.02)
	for k in 6:
		_box(CLOTH, Transform3D(Basis(), Vector3(-3.4, fy + 2.15 + k * 0.2, z1 - 0.07)), Vector3(0.7 - 0.06 * (k % 3), 0.03, 0.01), false)
	_standard(Vector3(x1 - 0.06, fy + 8.5, -75.8), Vector2(-1, 0), 1.6, 5.0)
	_standard(Vector3(0.0, fy + 8.5, z0 + 0.06), Vector2(0, 1), 3.0, 5.4)
	_k_torch(Vector3(-4.0, fy + 3.2, z1 - 0.05), Vector2(0, -1), true)   # the bridge door
	_k_torch(Vector3(4.0, fy + 3.2, z1 - 0.05), Vector2(0, -1), true)
	_k_torch(Vector3(x0 + 0.05, fy + 3.2, -80.0), Vector2(1, 0), true)
	_k_torch(Vector3(-0.5 - 2.0, fy + 3.2, z0 + 0.05), Vector2(0, 1), false)
	_k_torch(Vector3(2.5, fy + 3.2, z0 + 0.05), Vector2(0, 1), false)
	_k_torch(Vector3(x1 - 0.05, fy + 3.2, -89.0), Vector2(-1, 0), true)   # clear of the east hanging (z -87.1..-83.9)
	_k_furnish_k2(inner, fy)


## K3: the Command Chambers: a war table with a map on the blue rug, a clerk's desk and a lectern, shelves and a
## pigeonhole rack, a painted cloth map on the west wall, oak panelling, braziers by the north door. The Keep
## Shrine (3, -86) and the ground round it stay quiet.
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
	_k_joists(inner, ceil_y)
	# Oak panelling to 1.9 m all round (the north door left open), a moulded rail on top.
	var gaps := {"n": [[-1.7, 1.7, fy + 4.4]]}
	_k_wall_ring(_km("wain"), inner, fy, fy + 1.9, gaps, 0.0)
	_k_wall_ring(PLANK, inner, fy + 1.9, fy + 2.02, gaps, 0.04)
	_k_wall_ring(DARK_STONE, inner, fy, fy + 0.14, gaps, 0.045)
	# The war table (a map and markers, dividers, an ink pot) with chairs round it; the colliders match what is drawn.
	var tc := Vector2(-4.0, -88.0)
	_k_table(tc, fy, Vector2(2.6, 3.6), 0.95)
	_box(CANVAS, Transform3D(Basis(), Vector3(tc.x, fy + 0.96, tc.y)), Vector3(2.4, 0.04, 3.4), false)
	_box(_km("parch"), Transform3D(Basis(), Vector3(tc.x, fy + 0.985, tc.y)), Vector3(2.2, 0.01, 3.2), false)
	for k in 6:
		var ua := Vector3(tc.x - 0.9 + sin(k * 1.9) * 0.2, fy + 0.995, tc.y - 1.4 + k * 0.55)
		var ub := ua + Vector3(0.55 + 0.3 * sin(k * 2.3), 0, 0.35 * cos(k * 1.1))
		_k_beam(_km("ink"), ua, ub, 0.02)
	for k in 9:
		var mp := Vector3(tc.x + sin(k * 2.1) * 0.8, fy + 1.04, tc.y + cos(k * 1.3) * 1.3)
		_box([RED, IRON, CLOTH][k % 3], Transform3D(Basis(Vector3.UP, k), mp), Vector3(0.14, 0.1, 0.14), false)
	_box(PLANK, Transform3D(Basis(Vector3.UP, 0.35), Vector3(tc.x + 0.5, fy + 1.0, tc.y - 1.0)), Vector3(0.05, 0.02, 0.9), false)   # a ruler
	_k_beam(IRON, Vector3(tc.x - 0.3, fy + 1.0, tc.y + 0.2), Vector3(tc.x - 0.1, fy + 1.0, tc.y + 0.6), 0.025)   # dividers
	_box(_km("ink"), Transform3D(Basis(), Vector3(tc.x + 1.0, fy + 1.04, tc.y - 1.6)), Vector3(0.1, 0.1, 0.1), false)
	_k_table_candelabra(Vector3(tc.x + 0.35, fy + 0.99, tc.y + 0.35))   # the brightest spot of the floor
	_candle(Vector3(tc.x - 1.0, fy + 0.97, tc.y - 1.5), 0.28)
	_candle(Vector3(tc.x + 1.0, fy + 0.97, tc.y + 1.5), 0.28)
	for cz: float in [-89.2, -86.8]:
		_k_chair(Vector3(tc.x + 1.9, fy, cz), Vector2(-1, 0))
		_k_chair(Vector3(tc.x - 1.9, fy, cz), Vector2(1, 0))
	_k_chair(Vector3(tc.x, fy, tc.y - 2.3), Vector2(0, 1), true)
	# The clerk's desk on the south wall (a sloped top, a stool, an ink horn, a seal press, stacked notices) and a lectern with the great ledger.
	_k_desk(Vector2(4.0, z1 - 0.6), fy)
	_k_lectern(Vector2(-4.0, z1 - 0.5), fy)
	# Bookcases on the north wall east of the door, a chest of scrolls, a pigeonhole rack.
	for bx: float in [5.0, 6.8, 8.6]:
		_bookcase(Vector2(bx, z0 + 0.3), fy, Vector2(0, 1), 1.7)
	_chest(Vector2(-10.2, z0 + 0.8), fy, false)
	_k_pigeonholes(Vector2(-8.4, z1 - 0.3), fy)
	# The painted cloth map of the country south of Highcrown, hung high on the west wall.
	_k_map(Vector2(x0, -84.0), fy)
	_standard(Vector3(x0 + 0.06, fy + 8.5, -80.0), Vector2(1, 0), 1.5, 5.0)
	_standard(Vector3(x1 - 0.06, fy + 8.5, -86.0), Vector2(-1, 0), 2.6, 6.0)   # behind the Keep Shrine
	_standard(Vector3(x1 - 0.06, fy + 8.5, -90.5), Vector2(-1, 0), 1.6, 5.0)
	_shield(Vector3(x0 + 0.05, fy + 4.2, -77.5), Vector2(1, 0))
	_shield(Vector3(x1 - 0.05, fy + 4.2, -78.0), Vector2(-1, 0))
	for sx: float in [3.4]:   # (the one at -3.6 gave way to the hearth)
		_standard(Vector3(sx, fy + 6.4, z0 + 0.06), Vector2(0, 1), 0.9, 4.6)
	# The shrine's candles on the east wall (lit), the two braziers by the north door.
	for k in 4:
		_candle(Vector3(x1 - 0.5, fy + 1.0, -86.0 - 0.7 + k * 0.5), 0.35 - 0.04 * k)
	_k_lamp(Vector3(x1 - 0.9, fy + 1.5, -85.5), K_CANDLE, 1.7, 6.0)
	# The hearth on the north wall west of the door: soot above it, the light comes from the fire.
	_k_fireplace(Vector2(-6.2, z0), Vector2(0, 1), fy, ceil_y)
	_k_lamp(Vector3(-6.2, fy + 0.9, z0 + 1.0), K_HEARTH, 4.2, 12.0, true, 0.22)
	for sx: float in [-1.0, 1.0]:
		_k_brazier(Vector3(sx * 2.8, fy, z0 + 1.0), true, 2.0, 8.5)
	_k_torch(Vector3(-5.5, fy + 3.2, z1 - 0.05), Vector2(0, -1), true)
	_k_torch(Vector3(5.5, fy + 3.2, z1 - 0.05), Vector2(0, -1), true)
	_k_torch(Vector3(x1 - 0.05, fy + 3.2, -80.0), Vector2(-1, 0), true)
	_k_torch(Vector3(x0 + 0.05, fy + 3.2, -88.0), Vector2(1, 0), true)
	_k_torch(Vector3(0.0, fy + 3.2, z1 - 0.05), Vector2(0, -1), false)
	_k_furnish_k3(inner, fy)


## K4: the Throne Hall (the hall of audience at the top of the tower). The floor is clear: inlaid two-colour tiles, a
## mosaic border and medallion, a runner worn pale down its middle; columns against the walls, limewash painted
## with red masonry lines over a red dado, a blind arcade on the north and south walls, windows with stone reveals
## and pointed heads, the dais with a cloth canopy hung from the wall; ribs and chandeliers overhead; the Order's
## cross pattee over the throne between red curtains. Dressed neutral (decision D-005; the T1/T2/T3 choice stays open).
func _keep_throne_hall(inner: Rect2, fy: float, ceil_y: float, holes: Array) -> void:
	_lanes = D.KEEP_LANES[57]
	var x0 := inner.position.x
	var x1 := inner.end.x
	var z0 := inner.position.y
	var z1 := inner.end.y
	var cx := inner.get_center().x
	var cz := inner.get_center().y
	_overlay_holes(_km("tile4"), inner, fy, 0.0, holes)
	_overlay_holes(MOSAIC, Rect2(x0, z0, inner.size.x, 0.9), fy, 0.02, holes)
	_overlay_holes(MOSAIC, Rect2(x0, z1 - 0.9, inner.size.x, 0.9), fy, 0.02, holes)
	_overlay_holes(MOSAIC, Rect2(x0, z0, 0.9, inner.size.y), fy, 0.02, holes)
	_overlay_holes(MOSAIC, Rect2(x1 - 0.9, z0, 0.9, inner.size.y), fy, 0.02, holes)
	_overlay_holes(MOSAIC, Rect2(cx - 4.4, cz - 4.4, 8.8, 8.8), fy, 0.02, holes)
	_overlay_holes(RUG_RED, Rect2(cx - 1.8, z0 + 2.0, 3.6, z1 - z0 - 3.4), fy, 0.04, holes)
	_overlay_holes(_km("pale"), Rect2(cx - 0.55, z0 + 3.0, 1.1, z1 - z0 - 5.4), fy, 0.07, holes)
	for sx: float in [-1.0, 1.0]:
		_overlay_holes(_gold(), Rect2(cx + sx * 1.7 - 0.07, z0 + 2.0, 0.14, z1 - z0 - 3.4), fy, 0.05, holes)
	# Walls: limewash painted with red masonry lines to 6 m over a red dado, a painted band on top (the turret's opening in the SW corner is left).
	var gaps := {"s": [[x0, -8.4, 1000.0]], "w": [[-77.0, z1, 1000.0]]}
	_k_wall_ring(_km("lime"), inner, fy, fy + 6.0, gaps, 0.0)
	_k_wall_ring(RED, inner, fy, fy + 1.6, gaps, 0.03)
	_k_wall_ring(_gold(), inner, fy + 1.6, fy + 1.72, gaps, 0.04)
	_k_wall_ring(RED, inner, fy + 6.0, fy + 6.16, gaps, 0.03)
	# Blind arcade on the north and south walls (the hanging and curtains cover the middle of the north).
	for ax: float in [-5.0, 7.0]:   # (the middle two gave way to the great hearth)
		_k_blind_arch(Vector2(ax, z1), Vector2(0, -1), 2.6, fy + 8.4, 4.4)
	for ax: float in [-9.0, 9.0]:
		_k_blind_arch(Vector2(ax, z0), Vector2(0, 1), 2.4, fy + 8.4, 4.4)
	# The dais, 2 m deep: a low step and a higher one, the throne on it, a cloth canopy hung from the wall.
	_box(MARBLE, Transform3D(Basis(), Vector3(cx, fy + 0.14, z0 + 1.0)), Vector3(8.0, 0.28, 2.0), true)
	_box(MARBLE, Transform3D(Basis(), Vector3(cx, fy + 0.28, z0 + 0.6)), Vector3(5.6, 0.56, 1.2), true)
	_box(_gold(), Transform3D(Basis(), Vector3(cx, fy + 0.29, z0 + 2.0)), Vector3(8.0, 0.05, 0.08), false)
	_box(_km("pale"), Transform3D(Basis(), Vector3(cx, fy + 0.296, z0 + 1.7)), Vector3(3.0, 0.012, 0.5), false)   # the step, polished by kneeling
	_throne(Vector3(cx, fy + 0.56, z0 + 0.95), Vector2(0, 1))
	_overlay(RUG_RED, Rect2(cx - 1.0, z0 + 1.2, 2.0, 0.8), fy + 0.28, 0.0)
	_box(RED, Transform3D(Basis(), Vector3(cx, fy + 6.1, z0 + 0.95)), Vector3(3.6, 0.1, 1.8), false)
	_box(RED, Transform3D(Basis(), Vector3(cx, fy + 5.78, z0 + 1.84)), Vector3(3.6, 0.5, 0.06), false)
	_box(_gold(), Transform3D(Basis(), Vector3(cx, fy + 5.5, z0 + 1.86)), Vector3(3.6, 0.07, 0.09), false)
	for sx: float in [-1.0, 1.0]:
		_k_beam(IRON, Vector3(cx + sx * 1.7, fy + 6.9, z0 + 0.1), Vector3(cx + sx * 1.7, fy + 6.1, z0 + 1.8), 0.07)
	# The hanging behind the throne: ivory with the red cross pattee, flanked by red curtains.
	_standard(Vector3(cx, fy + 15.0, z0 + 0.06), Vector2(0, 1), 7.0, 11.5)
	for sx: float in [-1.0, 1.0]:
		_curtain(Vector3(cx + sx * 5.6, fy + 16.0, z0 + 0.2), Vector2(0, 1), 2.8, 15.5)
	# Columns against the walls, windows between them (stone reveals, pointed heads), banners on the columns, candelabra, torches.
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
			_k_torch(Vector3(px + face.x * 0.55, fy + 3.2, pz), face, k == 1 or k == 3, false)
		for k in 4:
			var wz: float = (float(cols[k]) + float(cols[k + 1])) * 0.5
			var wc := Vector3(wall_x + face.x * 0.04, fy + 10.0, wz)
			_k_stained_window(wc, face, 1.8, 7.4, k + (0 if sx > 0.0 else 4))
			_k_window_frame(wc, face, 1.8, 7.4)
			_k_candelabra(Vector3(wall_x - sx * 0.55, fy, wz), 2.4)
			if k % 2 == 1:
				_k_lamp(Vector3(wall_x - sx * 0.55, fy + 2.5, wz), K_CANDLE, 1.1, 5.0)
	# Ribs across the ceiling with gold bosses and carved corbels where they land; chandeliers hang from them.
	for z: float in [-94.0, -89.0, -84.5, -80.0, -75.0]:
		_box(STONE, Transform3D(Basis(), Vector3(cx, ceil_y - 0.8, z)), Vector3(inner.size.x, 1.4, 0.9), false)
		_box(DARK_STONE, Transform3D(Basis(), Vector3(cx, ceil_y - 1.55, z)), Vector3(inner.size.x, 0.14, 1.1), false)
		_box(_gold(), Transform3D(Basis(), Vector3(cx, ceil_y - 1.6, z)), Vector3(1.0, 0.2, 1.0), false)
		for sx: float in [-1.0, 1.0]:
			var kx := cx + sx * (inner.size.x * 0.5 - 0.5)
			_box(DARK_STONE, Transform3D(Basis(), Vector3(kx, ceil_y - 2.2, z)), Vector3(1.0, 1.4, 1.0), false)
			_box(STONE, Transform3D(Basis(), Vector3(kx - sx * 0.08, ceil_y - 3.1, z)), Vector3(0.7, 0.4, 0.7), false)
			_box(DARK_STONE, Transform3D(Basis(Vector3.UP, 0.78), Vector3(kx - sx * 0.08, ceil_y - 3.4, z)), Vector3(0.4, 0.3, 0.4), false)
	for k in 3:
		var chz: float = [-89.0, -84.5, -80.0][k]
		_chandelier(Vector3(cx, ceil_y - 8.0, chz), 2.6, 16, ceil_y - 1.4)
		_k_lamp(Vector3(cx, ceil_y - 9.0, chz), K_CANDLE, 1.6, 12.0, false, 0.14)   # the candles of the ring above
	# Banners hung from the ribs over the floor (6 m up, clear of every head).
	for sx: float in [-1.0, 1.0]:
		_standard(Vector3(cx + sx * 6.4, ceil_y - 1.4, -89.0 + 0.5), Vector2(0, 1), 2.0, 9.0)
		_standard(Vector3(cx + sx * 6.4, ceil_y - 1.4, -80.0 - 0.5), Vector2(0, -1), 2.0, 9.0)
	# The great hearth in the middle of the south wall, facing the throne down the hall (soot above, a banner-wide stone surround).
	var hx := 1.0
	_k_fireplace(Vector2(hx, z1), Vector2(0, -1), fy, ceil_y, 1.3)
	for sx: float in [-1.0, 1.0]:
		_box(STONE, Transform3D(Basis(), Vector3(hx + sx * 3.1, fy + 4.6, z1 - 0.3)), Vector3(0.9, 9.2, 0.6), false)
		_box(DARK_STONE, Transform3D(Basis(), Vector3(hx + sx * 3.1, fy + 0.35, z1 - 0.35)), Vector3(1.2, 0.7, 0.7), false)
		_box(DARK_STONE, Transform3D(Basis(), Vector3(hx + sx * 3.1, fy + 9.35, z1 - 0.35)), Vector3(1.2, 0.3, 0.7), false)
	_box(DARK_STONE, Transform3D(Basis(), Vector3(hx, fy + 9.75, z1 - 0.4)), Vector3(7.4, 0.7, 0.8), false)
	_box(_gold(), Transform3D(Basis(), Vector3(hx, fy + 9.35, z1 - 0.62)), Vector3(7.0, 0.08, 0.08), false)
	_k_lamp(Vector3(hx, fy + 1.0, z1 - 1.0), K_HEARTH, 5.0, 16.0, true, 0.22)
	_k_torch(Vector3(-7.0, fy + 3.2, z1 - 0.05), Vector2(0, -1), true, true, 1.0, 5.5)   # by the turret door (a close wall: a lower, shorter pool so the door does not blow out)
	# The braziers on the dais corners.
	for sx: float in [-1.0, 1.0]:
		_k_brazier(Vector3(cx + sx * 3.5, fy + 0.28, z0 + 1.0), true, 3.2, 14.0, true)


## The Spire Walk (the keep roof, 78): grey lead with rolled seams and drainage channels to gargoyle spouts,
## plinth braziers at the corners, firewood under canvas, a watch post (bench, lantern, horn on a post), torches on the spire.
func _spire_walk(inner: Rect2, kc: Vector2, ks: Vector3) -> void:
	var top: float = float(L.INNER_Y) + float(ks.y)   # the roof terrace: 24 + 54
	_lanes = D.ROOF_LANES
	var x1 := inner.end.x - 0.2
	var z0 := inner.position.y + 0.2
	# The lead roof (inside the parapet; the turret's corner is left stone) and the gutters to the spouts.
	var lead := Rect2(inner.position.x + 0.6, inner.position.y + 0.6, inner.size.x - 1.2, inner.size.y - 1.2)
	for r: Rect2 in works._rects_minus([lead], Rect2(inner.position.x - 0.4, inner.end.y - 4.8, 5.4, 5.4)):
		if r.size.x > 0.05 and r.size.y > 0.05:
			_overlay(_km("lead"), r, top, 0.0)
	for k in 3:
		var gx: float = [-6.5, 0.0, 6.5][k]
		_box(DARK_STONE, Transform3D(Basis(), Vector3(gx, top + 0.05, z0 - 0.1 + 0.4)), Vector3(0.3, 0.06, 1.0), false)
	var spouts := [[Vector2(0, inner.position.y - 0.7), Vector2(0, -1)], [Vector2(inner.end.x + 0.7, -84.5), Vector2(1, 0)],
		[Vector2(inner.position.x - 0.7, -88.0), Vector2(-1, 0)], [Vector2(5.0, inner.end.y + 0.7), Vector2(0, 1)]]
	for sp: Array in spouts:
		var sc: Vector2 = sp[0]
		var sn: Vector2 = sp[1]
		var sb := _k_basis(sn)
		var sv := Vector3(sc.x, top + 0.32, sc.y)
		_box(STONE, Transform3D(sb, sv), Vector3(0.5, 0.5, 1.9), false)
		_box(DARK_STONE, Transform3D(sb, sv + sb.z * 1.0 + Vector3(0, -0.06, 0)), Vector3(0.36, 0.34, 0.5), false)
		_box(_km("ink"), Transform3D(sb, sv + sb.z * 1.28 - Vector3(0, 0.02, 0)), Vector3(0.2, 0.16, 0.06), false)
		_box(_km("ink"), Transform3D(sb, Vector3(sc.x, top + 0.1, sc.y) - sb.z * 1.9), Vector3(0.22, 0.05, 1.6), false)
	for p: Vector2 in [Vector2(x1 - 0.4, z0 + 0.4), Vector2(-x1 + 0.4, z0 + 0.4), Vector2(x1 - 0.4, inner.end.y - 0.4)]:
		_box(DARK_STONE, Transform3D(Basis(), Vector3(p.x, top + 0.2, p.y)), Vector3(1.3, 0.4, 1.3), _k_ok(p, Vector2(0.65, 0.65)))
		var beacon := p.x > 0.0 and p.y < -90.0   # the north-east corner: the keep's beacon, taller flames and a wider reach
		_k_brazier(Vector3(p.x, top + 0.4, p.y), true, 4.0 if beacon else 2.4, 15.0 if beacon else 11.0)
		if beacon:
			_box(_flame_mat(), Transform3D(Basis(Vector3.UP, 0.6), Vector3(p.x, top + 2.2, p.y)), Vector3(0.34, 0.8, 0.34), false)
			_box(_flame_mat(), Transform3D(Basis(Vector3.UP, 1.2), Vector3(p.x + 0.1, top + 2.7, p.y - 0.05)), Vector3(0.2, 0.6, 0.2), false)
			_k_halo(Vector3(p.x, top + 2.4, p.y), 3.6)
	# Firewood under a canvas by the NE corner (the north-east brazier's fuel).
	_k_logs(Vector3(8.8, top, -94.3), true, 1.6, 3)
	_box(CANVAS, Transform3D(Basis(Vector3.FORWARD, 0.2), Vector3(8.8, top + 0.75, -94.3)), Vector3(1.9, 0.06, 0.8), false)
	var half := 4.5
	for f: Array in [[Vector3(0, 0, -half), Vector2(0, -1)], [Vector3(0, 0, half), Vector2(0, 1)], [Vector3(-half, 0, 0), Vector2(-1, 0)], [Vector3(half, 0, 0), Vector2(1, 0)]]:
		var off: Vector3 = f[0]
		var nrm: Vector2 = f[1]
		var tp := Vector3(kc.x + off.x + nrm.x * 0.05, top + 2.6, kc.y + off.z + nrm.y * 0.05)
		_wall_torch(tp, nrm, nrm.y > 0.0, D.FLOOR_LIGHT_COLOR, D.FLOOR_LIGHT_ENERGY, 10.0)
		_k_panel(_km("soot"), Vector2(tp.x, tp.z), nrm, 0.9, tp.y + 0.5, tp.y + 2.4, 0.01)
	_standard(Vector3(kc.x, top + 11.0, kc.y + half + 0.06), Vector2(0, 1), 3.0, 7.0)
	# The watch post on the spire's south face: a bench, a lantern on a bracket, a horn on a post.
	var sfz := kc.y + half
	_k_bench(Vector2(3.2, sfz + 0.42), top, true, 1.6, true)
	_box(IRON, Transform3D(Basis(), Vector3(3.2, top + 2.9, sfz + 0.2)), Vector3(0.05, 0.05, 0.4), false)
	_box(IRON, Transform3D(Basis(), Vector3(3.2, top + 2.55, sfz + 0.45)), Vector3(0.3, 0.4, 0.3), false)
	_box(_flame_mat(), Transform3D(Basis(), Vector3(3.2, top + 2.55, sfz + 0.45)), Vector3(0.16, 0.26, 0.16), false)
	var hp := Vector3(-3.4, top, sfz + 0.4)
	_box(WOOD, Transform3D(Basis(), hp + Vector3(0, 0.9, 0)), Vector3(0.22, 1.8, 0.22), false)
	_box(IRON, Transform3D(Basis(), hp + Vector3(0, 1.6, 0)), Vector3(0.3, 0.08, 0.3), false)
	_k_beam(_gold(), hp + Vector3(-0.35, 1.78, 0.0), hp + Vector3(0.1, 1.72, 0.0), 0.1)
	_k_beam(_gold(), hp + Vector3(0.1, 1.72, 0.0), hp + Vector3(0.4, 1.95, 0.0), 0.15)
	_k_beam(IRON, hp + Vector3(-0.38, 1.8, 0.0), hp + Vector3(-0.45, 1.74, 0.0), 0.06)
	if _k_ok(Vector2(hp.x, hp.z), Vector2(0.12, 0.12)):
		_collision_box(Transform3D(Basis(), hp + Vector3(0, 0.9, 0)), Vector3(0.22, 1.8, 0.22))
	# Two torches on iron stakes by the turret door (the stair head), guttering in the wind: a pool to step out into.
	for sp: Vector2 in [Vector2(-6.9, -74.9), Vector2(-10.7, -79.2)]:
		_box(IRON, Transform3D(Basis(), Vector3(sp.x, top + 0.9, sp.y)), Vector3(0.07, 1.8, 0.07), false)
		_box(IRON, Transform3D(Basis(), Vector3(sp.x, top + 0.12, sp.y)), Vector3(0.4, 0.24, 0.4), false)
		_box(IRON, Transform3D(Basis(), Vector3(sp.x, top + 1.82, sp.y)), Vector3(0.2, 0.1, 0.2), false)
		_box(_flame_mat(), Transform3D(Basis(Vector3.UP, 0.7), Vector3(sp.x, top + 2.05, sp.y)), Vector3(0.15, 0.34, 0.15), false)
		_k_halo(Vector3(sp.x, top + 2.1, sp.y), 1.1)
		_k_lamp(Vector3(sp.x, top + 2.4, sp.y), K_TORCH, 3.4, 9.5, false, 0.4)
	# A sentry's chalk tally on the south-east merlon.
	for k in 5:
		_box(CLOTH, Transform3D(Basis(), Vector3(kc.x + ks.x * 0.5 - 0.62, top + 1.2 + (k % 2) * 0.1, kc.y + ks.z * 0.5 - 6.5 + k * 0.1)), Vector3(0.01, 0.2, 0.03), false)
	_lanes = []


# ---- stage E1: the spire stair and the Gorge Tower: torches up the helix --------------------------------

func _spire_stair_and_towers() -> void:
	var kc: Vector2 = L.KEEP
	var ks: Vector3 = L.KEEP_SIZE
	var tspec: Dictionary = L.KEEP_TURRET
	var tc := Vector2(kc.x - ks.x * 0.5, kc.y + ks.z * 0.5)
	_spiral_torches(tc, tspec, 0.45, 0.5, 2, [315.0])
	_k_spire_stair(tc, tspec)
	# The other hollow towers are not the keep: switch the keep's flame materials and glow sprites off for them.
	var k_fl: Array = _k_flames
	_k_flames = []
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
	_k_flames = k_fl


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
	_box(BANNER, Transform3D(b, top - Vector3.UP * h * 0.5), Vector3(w, h, 0.05), false)
	# The hem's fringe, and the oak pole it hangs from.
	var tufts := maxi(8, int(w / 0.11))
	for k in tufts:
		_box(RED if k % 3 == 0 else BANNER, Transform3D(b, top - Vector3.UP * (h + 0.06) + b.x * w * ((k + 0.5) / tufts - 0.5)), Vector3(w / tufts * 0.6, 0.15 + 0.02 * (k % 2), 0.025), false)
	for sx: float in [-1.0, 1.0]:
		_box(RED, Transform3D(b, top - Vector3.UP * h * 0.5 + b.x * sx * (w * 0.5 - 0.07) + f * 0.012), Vector3(0.1, h - 0.1, 0.06), false)
	_box(WOOD, Transform3D(b, top - Vector3.UP * 0.05 + f * 0.02), Vector3(w + 0.24, 0.09, 0.09), false)
	_box(RED, Transform3D(b, top - Vector3.UP * (h - 0.35) + f * 0.012), Vector3(w - 0.2, 0.3, 0.06), false)
	var es := minf(w * 0.72, h * 0.5)
	_pattee(Transform3D(b, top - Vector3.UP * (0.4 + es * 0.55) + f * 0.035), es, RED)


## A heater shield with the cross pattee, on a wall: `at` is its centre, `n` the way it faces.
func _shield(at: Vector3, n: Vector2) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	var half := func(y: float) -> float:
		return 0.40 if y > 0.12 else 0.40 * sqrt(maxf(0.0, 1.0 - pow((0.12 - y) / 0.72, 2.0)))
	var put := func(i: int, j: int) -> Vector3:   # bowed from side to side, as if bent over a barrel
		var y := lerpf(-0.60, 0.44, j / 12.0)
		var x: float = (i / 3.0 - 1.0) * float(half.call(y))
		return at + b * Vector3(x, y + (0.05 - 0.3 * x * x if j == 12 else 0.0), 0.11 - 0.55 * x * x)
	var st := _st(CLOTH, at)
	for j in 12:
		for i in 6:
			_face(st, b.z, put.call(i, j), put.call(i + 1, j), put.call(i + 1, j + 1), put.call(i, j + 1))
	for j in 12:
		for i: int in [0, 6]:
			_k_beam(IRON, put.call(i, j), put.call(i, j + 1), 0.035)
	for i in 6:
		_k_beam(IRON, put.call(i, 12), put.call(i + 1, 12), 0.035)
	# The cross follows the bow: each arm is laid on it in strips.
	var red := _st(RED, at)
	for arm in 2:
		for k in 8:
			var e0 := lerpf(-0.30, 0.30, k / 8.0)
			var e1 := lerpf(-0.30, 0.30, (k + 1) / 8.0)
			var w0 := 0.055 + 0.27 * absf(e0)
			var w1 := 0.055 + 0.27 * absf(e1)
			var q: Array = []
			for p: Vector2 in [Vector2(e0, -w0), Vector2(e1, -w1), Vector2(e1, w1), Vector2(e0, w0)]:
				var u := p if arm == 0 else Vector2(p.y, p.x)
				q.append(at + b * Vector3(u.x, u.y + 0.04, 0.122 - 0.55 * u.x * u.x))
			_face(red, b.z, q[0], q[1], q[2], q[3])


## A wall torch: an iron arm and cup, a wooden brand, a flame you see; `lit` adds the light.
## `at` is on the wall at the height of the arm, `n` points out of the wall.
func _wall_torch(at: Vector3, n: Vector2, lit: bool, color: Color, energy: float, reach: float) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	var n3 := Vector3(n.x, 0, n.y)
	_box(IRON, Transform3D(b, at + n3 * 0.12), Vector3(0.08, 0.08, 0.26), false)
	_box(IRON, Transform3D(b, at + n3 * 0.26 + Vector3(0, 0.02, 0)), Vector3(0.18, 0.12, 0.18), false)
	_box(WOOD, Transform3D(Basis(), at + n3 * 0.26 + Vector3(0, 0.2, 0)), Vector3(0.07, 0.4, 0.07), false)
	if _k_flames.is_empty():
		_k_flame(at + n3 * 0.26 + Vector3(0, 0.36, 0), 0.5, 0.24, atan2(at.x, at.z))
	else:
		_k_torch_fire(at + n3 * 0.26 + Vector3(0, 0.38, 0), 1.0)
	_k_halo(at + n3 * 0.26 + Vector3(0, 0.5, 0), 0.9)
	if lit:
		_light(at + n3 * 0.7 + Vector3(0, 0.5, 0), color, energy, reach)


func _candle(at: Vector3, height: float) -> void:
	_lathe(_wax(), at, [Vector2(0.036, 0.0), Vector2(0.034, height - 0.025), Vector2(0.029, height), Vector2(0.008, height - 0.012)], 10)
	if _k_flames.is_empty():
		_k_flame(at + Vector3(0, height, 0), 0.15, 0.06, 0.0, 2)
	else:
		_k_flame(at + Vector3(0, height + 0.01, 0), 0.2, 0.09, 0.0, 2, false)   # a small teardrop flame you can see
	_k_halo(at + Vector3(0, height + 0.1, 0), 0.4)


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
	# (A stout central stem under the bowl: the collider is a post, not a gap between three legs.)
	_cylinder(IRON, at, 0.14, 0.9, 8, false)
	for k in 3:
		var a := TAU * k / 3.0
		var p := at + Vector3(cos(a) * 0.3, 0.45, sin(a) * 0.3)
		_box(IRON, Transform3D(Basis(Vector3.UP, -a), p), Vector3(0.1, 0.9, 0.1), false)
	_cylinder(IRON, at + Vector3(0, 0.86, 0), 0.52, 0.28, 10, false)
	_cylinder(_gold(), at + Vector3(0, 1.12, 0), 0.54, 0.06, 10, false)
	if _k_flames.is_empty():
		_cylinder(WOOD, at + Vector3(0, 1.0, 0), 0.4, 0.16, 8, false)
		for k in 5:
			var a2 := k * 2.3
			_k_flame(at + Vector3(cos(a2) * 0.16, 1.1, sin(a2) * 0.16), 0.75 - 0.08 * k, 0.4 - 0.03 * k, a2)
	else:
		_k_bowl_fire(at + Vector3(0, 1.0, 0))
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
## A piece of the craftsman's kit (oak_craft.gd), its foot at `at`.
func _craft(what: String, builder: Callable, args: Array, at: Vector3, basis := Basis.IDENTITY) -> void:
	var mi := CRAFT.node(CRAFT.made(what, builder, args), Transform3D(basis, at))
	add_child(mi)
	if _ug:
		mi.add_to_group(CastleWorks.UG_GROUP, true)


## Which of the kit's variants stands at a spot: always the same one there.
func _variant(x: float, z: float, count: int) -> int:
	return absi(int(roundf(x * 7.0)) * 3 + int(roundf(z * 5.0))) % count


## A table's woodwork; one too long for a single pair of trestles is several set end to end. Small ones (not `fine`)
## are the old trestle kind here and there. `solid`: its top and its trestles stop a body, the open space under it is just that.
func _craft_table(c: Vector2, fy: float, size: Vector2, h: float, solid: bool, fine := false) -> void:
	var long_z := size.y >= size.x
	var lng := maxf(size.x, size.y)
	var n := ceili(lng / 5.5)
	var args := [snappedf(lng / n, 0.01), minf(size.x, size.y), h]
	var early := not fine and h > 0.6 and _variant(c.x, c.y, 3) == 0
	for k in n:
		var off := (k - (n - 1) * 0.5) * lng / n
		_craft("early_table" if early else "table", CRAFT.early_table if early else CRAFT.table, args,
				Vector3(c.x, fy, c.y) + (Vector3(0, 0, off) if long_z else Vector3(off, 0, 0)), CRAFT.turn(long_z))
	if not solid:
		return
	_collision_box(Transform3D(Basis(), Vector3(c.x, fy + h - 0.05, c.y)), Vector3(size.x, 0.1, size.y))
	var l: float = args[0]
	var d: float = args[1]
	for k in n:
		for sgn: float in [-1.0, 1.0]:
			var x := (k - (n - 1) * 0.5) * lng / n + sgn * (l * 0.345 if early else l * 0.5 - minf(0.34, l * 0.22))
			for z: float in ([-0.38, 0.38] if early else [0.0]):   # an old trestle has two legs, the other kind one board
				var at := Vector2(z * d, x) if long_z else Vector2(x, z * d)
				var foot := Vector2(0.1, 0.1) if early else (Vector2(d * 0.52, 0.09) if long_z else Vector2(0.09, d * 0.52))
				_collision_box(Transform3D(Basis(), Vector3(c.x + at.x, fy + (h - 0.1) * 0.5, c.y + at.y)), Vector3(foot.x, h - 0.1, foot.y))


func _table(c: Vector2, fy: float, size: Vector2, h: float) -> void:
	if not _prop_ok(c, size * 0.5):
		return
	_craft_table(c, fy, size, h, true)


func _chair(at: Vector3, n: Vector2, lord := false) -> void:
	_craft("late_chair" if lord else "chair", CRAFT.late_chair if lord else CRAFT.chair, [], at, Basis(Vector3.UP, atan2(n.x, n.y)))


func _barrel(foot: Vector3) -> void:
	if not _prop_ok(Vector2(foot.x, foot.z), Vector2(0.5, 0.5)):
		return
	_craft("barrel", CRAFT.barrel, [0.44, 0.9, 1 if _variant(foot.x, foot.z, 3) == 0 else 0], foot, Basis(Vector3.UP, foot.x * 2.0 + foot.z))
	_collision_cylinder(foot, 0.45, 0.9)


func _crate(foot: Vector3, s: float) -> void:
	if not _prop_ok(Vector2(foot.x, foot.z), Vector2(s * 0.5, s * 0.5)):
		return
	var b := Basis(Vector3.UP, 0.15)
	_craft("crate", CRAFT.crate_of, [Vector3.ONE * s, _variant(foot.x, foot.z, 3)], foot, b)
	_collision_box(Transform3D(b, foot + Vector3(0, s * 0.5, 0)), Vector3(s, s, s))


## A bunk: frame, mattress, blanket, pillow. `along_z` the long way; `head` +1/-1 the end the pillow is at.
func _bunk(c: Vector2, fy: float, along_z: bool, blanket: Material, head: float) -> void:
	var sz := Vector3(1.0, 0.3, 2.0) if along_z else Vector3(2.0, 0.3, 1.0)
	if not _prop_ok(c, Vector2(sz.x, sz.z) * 0.5):
		return
	var long_dir := Vector3(0, 0, 1) if along_z else Vector3(1, 0, 0)
	var foot_way := -long_dir * head
	_craft("bed", CRAFT.bed, [1.0, 2.0, 0.5, 0.95, 1.0, _variant(c.x, c.y, 2)], Vector3(c.x, fy, c.y), Basis(Vector3.UP, atan2(foot_way.x, foot_way.z)))
	_box(CANVAS, Transform3D(Basis(), Vector3(c.x, fy + 0.52, c.y)), Vector3(sz.x - 0.2, 0.14, sz.z - 0.2), false)
	var half_len := (sz.z if along_z else sz.x) * 0.5
	var cover := Vector3(sz.x - 0.12, 0.1, (sz.z - 0.1) * 0.6) if along_z else Vector3((sz.x - 0.1) * 0.6, 0.1, sz.z - 0.12)
	var pillow := Vector3(0.6, 0.14, 0.34) if not along_z else Vector3(0.6, 0.14, 0.34)
	if not along_z:
		pillow = Vector3(0.34, 0.14, 0.6)
	_box(blanket, Transform3D(Basis(), Vector3(c.x, fy + 0.6, c.y) - long_dir * head * 0.3), cover, false)
	_box(CLOTH, Transform3D(Basis(), Vector3(c.x, fy + 0.64, c.y) + long_dir * head * (half_len - 0.3)), pillow, false)
	_collision_box(Transform3D(Basis(), Vector3(c.x, fy + 0.35, c.y)), Vector3(sz.x, 0.7, sz.z))


## A decorative household chest (it does not open), facing `yaw`; `open`: its lid thrown back.
func _chest_model(kind: int, at: Vector3, yaw: float, size: float, open := false) -> void:
	var m: Dictionary = CHESTS.build(kind)
	var root := Node3D.new()
	root.name = "DecorChest"
	root.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	var body := MeshInstance3D.new()
	body.mesh = m.body
	root.add_child(body)
	var lid := MeshInstance3D.new()
	lid.mesh = m.lid
	lid.position = m.hinge
	if open:
		lid.rotation_degrees.x = m.open_deg
	root.add_child(lid)
	add_child(root)
	if _ug:
		body.add_to_group(CastleWorks.UG_GROUP, true)
		lid.add_to_group(CastleWorks.UG_GROUP, true)


## `front`: which way the front looks along the short side (+1 or -1).
func _chest(c: Vector2, fy: float, along_z: bool, front := 0.0, open := false) -> void:
	var sz := Vector3(0.6, 0.5, 0.9) if along_z else Vector3(0.9, 0.5, 0.6)
	if not _prop_ok(c, Vector2(sz.x, sz.z) * 0.5):
		return
	_collision_box(Transform3D(Basis(), Vector3(c.x, fy + 0.25, c.y)), sz)
	var yaw := PI * 0.5 * (front if front != 0.0 else -1.0) if along_z else (0.0 if front >= 0.0 else PI)
	_chest_model(CHESTS.BOARDED, Vector3(c.x, fy, c.y), yaw, 0.75, open)


func _weapon_rack(c: Vector2, fy: float, along_z: bool) -> void:
	var half := Vector2(0.25, 0.95) if along_z else Vector2(0.95, 0.25)
	if not _prop_ok(c, half):
		return
	var long_v := Vector3(0, 0, 1) if along_z else Vector3(1, 0, 0)
	_craft("rack", CRAFT.rack, [1.9], Vector3(c.x, fy, c.y), CRAFT.turn(along_z))
	for k in 6:   # three weapons a side, standing in the rails' notches
		var o := long_v * lerpf(-0.7, 0.7, k / 5.0) + Vector3(long_v.z, 0, long_v.x) * (0.1 if k % 2 else -0.1)
		var top := 2.05 + 0.06 * ((k * 5) % 3)
		_lathe(WOOD, Vector3(c.x, fy, c.y) + o, [Vector2(0.018, 0.0), Vector2(0.022, 0.3), Vector2(0.022, top - 0.3), Vector2(0.018, top)], 8)
		var steel := _plain_mat("steel", Color(0.36, 0.365, 0.37), 0.42, 0.85)
		var head := Transform3D(Basis(long_v, Vector3.UP, long_v.cross(Vector3.UP)), Vector3(c.x, fy + top, c.y) + o)
		_lathe(steel, head.origin - Vector3(0, 0.12, 0), [Vector2(0.027, 0.0), Vector2(0.024, 0.14), Vector2(0.012, 0.24)], 8)
		if k % 3 == 2:   # an axe among the spears
			var side := 1.0 if k < 3 else -1.0
			_blade(steel, head * Transform3D(Basis(), Vector3(0, -0.05, 0)), [Vector2(0, 0.07), Vector2(side * 0.10, 0.09), Vector2(side * 0.21, 0.17), Vector2(side * 0.245, 0.04), Vector2(side * 0.235, -0.09), Vector2(side * 0.18, -0.20), Vector2(side * 0.09, -0.07), Vector2(0, -0.05)], 0.035)
		else:
			_blade(steel, head, [Vector2(0.012, 0.0), Vector2(0.050, 0.13), Vector2(0.036, 0.25), Vector2(0.0, 0.42), Vector2(-0.036, 0.25), Vector2(-0.050, 0.13), Vector2(-0.012, 0.0)], 0.026)
	# The backboard is the solid part.
	_collision_box(Transform3D(Basis(), Vector3(c.x, fy + 0.9, c.y)), Vector3(0.12, 1.8, 1.9) if along_z else Vector3(1.9, 1.8, 0.12))


## Riveted mail: the White Knights' own links, laid on by position so any shape can wear it.
func _mail_mat() -> Material:
	var m: StandardMaterial3D = _plain_mat("mail", Color(1.0, 1.0, 1.0), 0.6, 0.35)
	if m.albedo_texture == null:
		m.albedo_texture = load("res://assets/characters/white_knight/textures/wkv_mail.png")
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * 4.5
	return m


func _armour_stand(c: Vector2, fy: float, n: Vector2) -> void:
	if not _prop_ok(c, Vector2(0.4, 0.4)):
		return
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	var foot := Vector3(c.x, fy, c.y)
	var steel := _plain_mat("steel", Color(0.36, 0.365, 0.37), 0.42, 0.85)
	var mail := _mail_mat()
	for k in 2:
		_box(WOOD, Transform3D(b * Basis(Vector3.UP, PI * 0.25 + PI * 0.5 * k), foot + Vector3(0, 0.05, 0)), Vector3(0.78, 0.1, 0.12), false)
	_lathe(WOOD, foot, [Vector2(0.05, 0.08), Vector2(0.04, 0.5), Vector2(0.04, 1.75)], 8)
	# A mail shirt with a linen surcoat over it, belted, falling in folds.
	var flat := Transform3D(b.scaled_local(Vector3(1.0, 1.0, 0.62)), foot)
	_form(mail, flat, [Vector2(0.27, 0.62), Vector2(0.265, 0.72), Vector2(0.25, 0.9)], 18)
	_form(BANNER, flat, [Vector2(0.315, 0.72), Vector2(0.285, 0.95), Vector2(0.235, 1.08), Vector2(0.27, 1.22), Vector2(0.29, 1.42), Vector2(0.27, 1.55), Vector2(0.12, 1.64), Vector2(0.07, 1.66)], 18)
	for k in 9:
		var a := TAU * k / 9.0 + 0.2
		var dir := flat.basis * Vector3(cos(a), 0, sin(a))
		_k_beam(BANNER, foot + dir * 0.315 + Vector3(0, 0.72, 0), foot + dir * 0.24 + Vector3(0, 1.06, 0), 0.045)
	_form(_plain_mat("calf", Color(0.24, 0.11, 0.06), 0.8), flat, [Vector2(0.24, 1.05), Vector2(0.255, 1.06), Vector2(0.255, 1.10), Vector2(0.24, 1.11)], 18)
	_box(steel, Transform3D(b, foot + b.z * 0.165 + Vector3(0, 1.08, 0)), Vector3(0.07, 0.065, 0.02), false)
	_pattee(Transform3D(b * Basis(Vector3.RIGHT, 0.04), foot + b.z * 0.182 + Vector3(0, 1.36, 0)), 0.22, RED)
	for s: float in [-1.0, 1.0]:   # its sleeves hang from the cross-piece
		_form(mail, Transform3D(b * Basis(Vector3.BACK, s * 0.17), foot + b.x * s * 0.335 + Vector3(0, 0.98, 0)), [Vector2(0.07, 0.0), Vector2(0.085, 0.3), Vector2(0.10, 0.55), Vector2(0.05, 0.62)], 12)
	# The great helm on top: a flat crown, a ridge down its front, the slits and breaths.
	_form(mail, flat, [Vector2(0.17, 1.60), Vector2(0.12, 1.72), Vector2(0.10, 1.78)], 14)
	_form(steel, Transform3D(b.scaled_local(Vector3(0.92, 1, 1.08)), foot + Vector3(0, 1.72, 0)), [Vector2(0.135, 0.0), Vector2(0.145, 0.02), Vector2(0.142, 0.18), Vector2(0.148, 0.19), Vector2(0.148, 0.22), Vector2(0.138, 0.23), Vector2(0.122, 0.33), Vector2(0.0, 0.345)], 18)
	var black := _plain_mat("black", Color(0.01, 0.01, 0.01))
	for s: float in [-1.0, 1.0]:
		_box(black, Transform3D(b * Basis(Vector3.UP, s * 0.36), foot + Vector3(0, 1.925, 0) + b * Vector3(s * 0.058, 0, 0.142)), Vector3(0.085, 0.014, 0.02), false)
		for k in 6:
			_box(black, Transform3D(b * Basis(Vector3.UP, s * 0.4), foot + Vector3(0, 1.79 + 0.035 * (k % 3), 0) + b * Vector3(s * (0.045 + 0.03 * (k / 3)), 0, 0.146 - 0.01 * (k / 3))), Vector3(0.010, 0.010, 0.012), false)
	_box(_gold(), Transform3D(b, foot + b.z * 0.155 + Vector3(0, 1.88, 0)), Vector3(0.022, 0.28, 0.012), false)
	_box(_gold(), Transform3D(b, foot + b.z * 0.152 + Vector3(0, 1.955, 0)), Vector3(0.15, 0.022, 0.012), false)
	_collision_cylinder(Vector3(c.x, fy, c.y), 0.35, 2.2)


## A row of helmets on a peg bar on a wall.
func _peg_row(at: Vector3, n: Vector2, count: int) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	_box(WOOD, Transform3D(b, at + b.z * 0.08), Vector3(0.45 * count, 0.12, 0.12), false)
	for k in count:
		var o := b.x * (k - (count - 1) * 0.5) * 0.45
		_box(IRON, Transform3D(b, at + o + b.z * 0.22 + Vector3(0, 0.18, 0)), Vector3(0.28, 0.3, 0.3), false)
		_box(IRON, Transform3D(b, at + o + b.z * 0.38 + Vector3(0, 0.1, 0)), Vector3(0.2, 0.1, 0.06), false)


## A press from the craftsman's kit with what a lord keeps on its shelves.
func _bookcase(c: Vector2, fy: float, n: Vector2, w: float) -> void:
	var along_x := absf(n.y) > 0.5
	var half := Vector2(w * 0.5, 0.3) if along_x else Vector2(0.3, w * 0.5)
	if not _prop_ok(c, half):
		return
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	_craft("press", CRAFT.press, [w], Vector3(c.x, fy, c.y), b)
	_press_things(Transform3D(b, Vector3(c.x, fy, c.y)), w)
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


func _wax() -> StandardMaterial3D:
	if _wax_mat == null:
		_wax_mat = StandardMaterial3D.new()
		_wax_mat.resource_name = "wax"
		_wax_mat.albedo_color = Color(0.72, 0.62, 0.42)
		_wax_mat.roughness = 0.55
	return _wax_mat


func _fire_mat() -> Material:
	if not _plain.has("hearth_fire"):
		var m := ShaderMaterial.new()
		m.resource_name = "hearth_fire"
		m.shader = load("res://game/world/hearth_fire.gdshader")
		_plain["hearth_fire"] = m
	return _plain["hearth_fire"]


func _plain_mat(name_: String, col: Color, rough := 0.9, metal := 0.0) -> Material:
	if not _plain.has(name_):
		var m := StandardMaterial3D.new()
		m.resource_name = name_
		m.albedo_color = col
		m.roughness = rough
		m.metallic = metal
		_plain[name_] = m
	return _plain[name_]


func _gold() -> StandardMaterial3D:
	if _gold_mat == null:
		_gold_mat = StandardMaterial3D.new()
		_gold_mat.albedo_color = D.GOLD
		_gold_mat.metallic = 0.7
		_gold_mat.roughness = 0.4
	return _gold_mat


func _flame_mat() -> StandardMaterial3D:
	if not _k_flames.is_empty():   # inside the keep: three flame materials in turn, so they flicker out of step
		_k_fi = (_k_fi + 1) % _k_flames.size()
		return _k_flames[_k_fi]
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
			if mat == GH_RUNNER or mat == NW_RUG:   # laid by UV with a normal map
				st.generate_tangents()
			mi.mesh = st.commit()
			mi.material_override = mat
			add_child(mi)
			if under:
				mi.add_to_group(CastleWorks.UG_GROUP, true)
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

## Noble Wing: a lord's own hall and bedchamber of the 12th century (owner, 2026-12-26): broad oak boards, limewash over
## a painted arcade, a stone hearth, a woven rug, rush matting under a table laid for supper, a carved stair up to the
## chamber (30) with its curtained bed, silk hangings and presses. The Coffer's corner and the walk lines are left clear.
func _noble_wing(h: Array) -> void:
	var c := Vector2(h[1], h[2])
	var w: float = h[4]
	var d: float = h[5]
	var hh: float = h[6]
	var fy := _h(c.x, c.y)
	var x0 := c.x - w * 0.5 + 0.5
	var x1 := c.x + w * 0.5 - 0.5
	var z0 := c.y - d * 0.5 + 0.5
	var z1 := c.y + d * 0.5 - 0.5
	var up := fy + 6.0
	var edge := c.y - 0.5   # where the upper floor ends
	_lanes = D.NOBLE_LANES
	_overlay(NW_BOARDS, Rect2(56.7, z0, x1 - 56.7, z1 - z0), fy + 0.03, 0.0)
	_overlay(NW_BOARDS, Rect2(x0, z0, 56.7 - x0, -46.0 - z0), fy + 0.03, 0.0)
	_overlay(NW_BOARDS, Rect2(x0, -33.8, 56.7 - x0, z1 + 33.8), fy + 0.03, 0.0)
	for r: Rect2 in [Rect2(56.62, -46.0, 0.16, 12.2), Rect2(x0, -46.08, 56.78 - x0, 0.16), Rect2(x0, -33.88, 56.78 - x0, 0.16)]:
		_overlay(WOOD, r, fy + 0.035, 0.0)
	_rug(Rect2(58.4, -42.0, 6.2, 9.6), fy + 0.105)
	_overlay(NW_RUSH, Rect2(59.9, -57.0, 5.2, 8.0), fy + 0.03, 0.02)
	# The upper floor's timbers, its posts and parapet, and the stair (their solid shapes are the works').
	var under := up - 0.4
	for k in 18:
		_box(WOOD, Transform3D(Basis(), Vector3(lerpf(x0 + 0.3, x1 - 0.3, k / 17.0), under - 0.13, (z0 + edge) * 0.5)), Vector3(0.17, 0.26, edge - z0), false)
	for bz: float in [c.y - 0.8, -50.6, -55.2, z0 + 0.2]:
		_craft("beam", CRAFT.beam, [w - 1.0, 0.36, 0.34], Vector3(c.x, under - 0.44, bz))
		for s: float in [-1.0, 1.0]:
			for j in 2:
				_box(TRIM, Transform3D(Basis(), Vector3(c.x + s * (w * 0.5 - 0.5 - 0.26 + 0.09 * j), under - 0.74 - 0.24 * j, bz)), Vector3(0.52 - 0.18 * j, 0.24, 0.46 - 0.08 * j), false)
	for bz: float in [c.y - 0.8, z0 + 0.06]:   # boards between the joists' ends
		_box(WOOD, Transform3D(Basis(), Vector3(c.x, under - 0.13, bz)), Vector3(w - 1.0, 0.26, 0.06), false)
	_craft("beam", CRAFT.beam, [w - 1.0, 0.42, 0.1], Vector3(c.x, up - 0.215, edge + 0.045))
	for k in 4:
		_craft("post", CRAFT.post, [snappedf(under - 0.62 - fy, 0.01)], Vector3(c.x + lerpf(-w * 0.35, w * 0.35, k / 3.0), fy, c.y - 0.8))
	_craft("parapet", CRAFT.parapet, [w - 3.8, 1.1], Vector3(c.x + 1.4, up, c.y - 0.6))
	_craft("stair", CRAFT.stair, [2.4, 10.4, 6.0, -1.0], Vector3(x0 + 1.5, fy, c.y + 10.0), Basis(Vector3.UP, PI))
	_gh_roof(c, w, d, hh, fy)
	# Under the upper floor: supper laid on the rushes, silk on the wall behind it, presses, banners.
	_table(Vector2(62.5, -53.0), fy, Vector2(1.5, 5.2), 0.9)
	_gh_meal(62.5, fy + 0.905, -55.0, -51.2)
	for cz: float in [-54.4, -53.0, -51.6]:
		_chair(Vector3(61.35, fy + 0.07, cz), Vector2(1, 0))
		_chair(Vector3(63.65, fy + 0.07, cz), Vector2(-1, 0))
	_chair(Vector3(62.5, fy + 0.07, -56.2), Vector2(0, 1), true)
	for bx: float in [58.0, 60.0, 65.0, 67.0]:
		_bookcase(Vector2(bx, z0 + 0.3), fy, Vector2(0, 1), 1.8)
	_hanging(Vector3(62.5, fy + 4.0, z0 + 0.05), Vector2(0, 1), 3.0, 3.0)
	_standard(Vector3(x1 - 0.06, fy + 4.7, -52.0), Vector2(-1, 0), 1.6, 3.9)
	_standard(Vector3(x0 + 0.06, fy + 4.7, -54.0), Vector2(1, 0), 1.6, 3.9)
	# The south half (open to the roof): the hearth, banners between the windows, a lantern.
	_hearth(Vector3(x1, fy, -42.1), Vector2(-1, 0), fy + hh)
	_standard(Vector3(x1 - 0.06, fy + 10.5, -36.3), Vector2(-1, 0), 1.8, 7.0)
	_standard(Vector3(x0 + 0.06, fy + 10.5, -36.3), Vector2(1, 0), 1.8, 7.0)
	_lantern(Vector3(62.0, fy + 8.4, -37.0), 2.6)
	_wall_torch(Vector3(x0 + 0.05, fy + 3.2, -50.0), Vector2(1, 0), false, GH_FIRE, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_wall_torch(Vector3(x0 + 0.05, fy + 2.7, -42.4), Vector2(1, 0), true, GH_FIRE, 2.6, 8.0)   # under the stair, by the door
	_wall_torch(Vector3(x1 - 0.05, fy + 3.2, -48.6), Vector2(-1, 0), false, GH_FIRE, D.FLOOR_LIGHT_ENERGY, D.FLOOR_LIGHT_RANGE)
	_light(Vector3(61.5, fy + 5.2, -36.5), GH_FIRE, 1.9, 20.0)
	_light(Vector3(61.0, fy + 3.0, -49.5), GH_FIRE, 2.2, 13.0)
	_light(Vector3(62.5, fy + 2.1, -53.4), GH_FIRE, 2.4, 9.0)   # the supper's candles
	# Upstairs: the bedchamber.
	_lanes = D.NOBLE_UPPER_LANES
	_box(NW_BOARDS, Transform3D(Basis(), Vector3(c.x, up - 0.012, (z0 + edge) * 0.5)), Vector3(w - 1.0, 0.05, edge - z0), false)
	_box(NW_DADO, Transform3D(Basis(), Vector3(c.x, up + 1.0, z0 + 0.005)), Vector3(w - 1.0, 2.0, 0.02), false)
	for sx: float in [x0 + 0.005, x1 - 0.005]:
		_box(NW_DADO, Transform3D(Basis(), Vector3(sx, up + 1.0, (z0 + edge) * 0.5)), Vector3(0.02, 2.0, edge - z0), false)
	_rug(Rect2(58.6, -58.6, 5.2, 7.4), up + 0.045)
	_bed(Vector2(66.4, -57.2), up)
	for bx: float in [56.8, 58.6, 64.0]:
		_bookcase(Vector2(bx, z0 + 0.3), up, Vector2(0, 1), 1.7)
	_hanging(Vector3(61.5, up + 4.0, z0 + 0.05), Vector2(0, 1), 3.0, 3.0)
	_chest(Vector2(x1 - 0.6, -49.0), up, false)
	# A washing table: a jug, a bowl, a candle.
	_table(Vector2(x1 - 0.55, -51.4), up, Vector2(0.75, 1.3), 0.8)
	_craft("stool", CRAFT.early_stool, [], Vector3(x1 - 1.5, up, -51.5))
	_lathe(_plain_mat("pewter", Color(0.36, 0.355, 0.33), 0.5, 0.75), Vector3(x1 - 0.5, up + 0.805, -51.2),
			[Vector2(0.09, 0.0), Vector2(0.2, 0.05), Vector2(0.24, 0.11), Vector2(0.23, 0.115), Vector2(0.18, 0.055), Vector2(0.0, 0.03)], 18)
	_lathe(_plain_mat("clay", Color(0.36, 0.25, 0.14), 0.6), Vector3(x1 - 0.42, up + 0.805, -51.75),
			[Vector2(0.065, 0.0), Vector2(0.115, 0.08), Vector2(0.11, 0.15), Vector2(0.055, 0.25), Vector2(0.07, 0.33), Vector2(0.05, 0.33), Vector2(0.04, 0.2)], 14)
	_candle(Vector3(x1 - 0.75, up + 0.805, -51.75), 0.18)
	_wall_torch(Vector3(x1 - 0.05, up + 2.7, -53.4), Vector2(-1, 0), true, GH_FIRE, D.FLOOR_LIGHT_ENERGY * 0.8, 10.0)
	_light(Vector3(60.0, up + 3.2, -52.5), GH_FIRE, 2.0, 13.0)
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


## The Chapel, a Norman one: a nave under an oak roof, a great zigzag arch, and past it the altar and the crypt stair under
## a painted vault. The pews, the altar and the stair stand where they always did; only the arch's piers are new and solid.
func _chapel(h: Array) -> void:
	var c := Vector2(h[1], h[2])
	var w: float = h[4]
	var d: float = h[5]
	var hh: float = h[6]
	var fy := _h(c.x, c.y)
	var x0 := c.x - w * 0.5 + 0.5
	var x1 := c.x + w * 0.5 - 0.5
	var z0 := c.y - d * 0.5 + 0.5
	var z1 := c.y + d * 0.5 - 0.5
	var za := -48.1   # the arch wall, 1 m thick
	var door_pts: Array = works._door_points(c, w, d, h[7])
	# Tiles down the aisle, to the door and round the altar; the works' flagstones show under the pews.
	_overlay(GH_TILES, Rect2(c.x - 1.4, za + 0.5, 2.8, z1 - za - 0.5), fy + 0.02, 0.0)
	_overlay(GH_TILES, Rect2(c.x + 1.4, -35.8, x1 - c.x - 1.4, 3.2), fy + 0.02, 0.0)
	_overlay(GH_TILES, Rect2(x0, za - 0.5, w - 1.0, 1.0), fy + 0.02, 0.0)
	for sx: float in [-1.0, 1.0]:
		_overlay(GH_TILES, Rect2(x0 if sx < 0.0 else c.x + 2.1, z0, w * 0.5 - 2.6, za - 0.5 - z0), fy + 0.02, 0.0)
	_overlay(TRIM, Rect2(c.x - 1.54, za + 0.5, 0.14, z1 - za - 0.5), fy + 0.025, 0.0)
	for r: Rect2 in [Rect2(c.x + 1.4, za + 0.5, 0.14, -35.8 - za - 0.5), Rect2(c.x + 1.4, -32.6, 0.14, z1 + 32.6), Rect2(c.x + 1.4, -35.94, x1 - c.x - 1.4, 0.14), Rect2(c.x + 1.4, -32.6, x1 - c.x - 1.4, 0.14)]:
		_overlay(TRIM, r, fy + 0.025, 0.0)
	# Stone arches along the foot of every wall, a painted ribbon above them.
	for a: Array in [[Vector3(x0, fy, za + 0.5), Vector3(x0, fy, z1), Vector3.RIGHT], [Vector3(x1, fy, za + 0.5), Vector3(x1, fy, -36.3), Vector3.LEFT],
			[Vector3(x1, fy, -32.1), Vector3(x1, fy, z1), Vector3.LEFT], [Vector3(x0, fy, z1), Vector3(x1, fy, z1), Vector3.FORWARD],
			[Vector3(x0, fy, z0), Vector3(x0, fy, za - 0.5), Vector3.RIGHT], [Vector3(x1, fy, z0), Vector3(x1, fy, za - 0.5), Vector3.LEFT],
			[Vector3(x0, fy, z0), Vector3(x1, fy, z0), Vector3.BACK]]:
		var run: float = (a[0] as Vector3).distance_to(a[1])
		var out: Vector3 = a[2]
		_craft("wall_arcade", MASON.wall_arcade, [snappedf(run, 0.01), 2.0, roundi(run / 0.86)], ((a[0] as Vector3) + (a[1] as Vector3)) * 0.5, Basis(Vector3.UP.cross(out), Vector3.UP, out))
	for sx: float in [x0 + 0.005, x1 - 0.005]:
		_box(CH_FRIEZE, Transform3D(Basis(), Vector3(sx, fy + 4.46, c.y)), Vector3(0.02, 0.8, d - 1.0), false)
	for sz: float in [z0 + 0.005, z1 - 0.005]:
		_box(CH_FRIEZE, Transform3D(Basis(), Vector3(c.x, fy + 4.46, sz)), Vector3(w - 1.0, 0.8, 0.02), false)
	_ch_great_arch(Vector3(c.x, fy + 5.2, za), w * 0.5 - 0.5, fy, fy + hh)
	_ch_vault(Vector3(c.x, fy + 6.4, (z0 + za - 0.5) * 0.5), w * 0.5 - 0.5, (za - 0.5 - z0) * 0.5, 6.4, fy)
	_gh_roof(Vector2(c.x, (za + 0.5 + z1) * 0.5), w, z1 - za + 0.5, hh, fy, 6)
	# Coloured glass in the works' window openings.
	for k in 4:
		var wz := c.y + lerpf(-d * 0.38, d * 0.38, k / 3.0)
		_ch_glass(Vector3(x0, fy + hh * 0.62 - 1.1, wz), Vector3.RIGHT, 0.8, 2.3)
		_ch_glass(Vector3(x1, fy + hh * 0.62 - 1.1, wz), Vector3.LEFT, 0.8, 2.3)
	for wx: float in CastleWorks.CHAPEL_GABLE:
		_ch_glass(Vector3(c.x + wx, fy + 5.3, z0), Vector3.BACK, 1.1, 3.5)
		_ch_glass(Vector3(c.x + wx, fy + 5.3, z1), Vector3.FORWARD, 1.1, 3.5)
		_craft("window_frame", MASON.window_frame, [1.1, 3.5], Vector3(c.x + wx, fy + 5.3, z0))
		_craft("window_frame", MASON.window_frame, [1.1, 3.5], Vector3(c.x + wx, fy + 5.3, z1), Basis(Vector3.UP, PI))
	# The pews: solid where they always were (the seat), carved oak to look at.
	for k in int(d / 2.4) - 3:
		if works._in_well(c.x, c.y + d * 0.5 - 3.0 - k * 2.4, 1.8, fy - 0.5):
			continue  # the crypt stair goes down here
		for sx: float in [-1.0, 1.0]:
			var at := Vector3(c.x + sx * w * 0.27, fy, c.y + d * 0.5 - 3.0 - k * 2.4)
			if works._near_any(Vector2(at.x + sx * w * 0.16, at.z), door_pts, 2.6) or works._near_any(Vector2(at.x, at.z), door_pts, 3.0):
				continue
			_craft("pew", CRAFT.pew, [snappedf(w * 0.32, 0.01)], at, Basis(Vector3.UP, PI))
			_collision_box(Transform3D(Basis(), at + Vector3(0, 0.45, 0)), Vector3(w * 0.32, 0.12, 0.5))
	# The mason's kit: the altar, a knight's tomb across from it with a gilt shrine behind, the reading desk, the doorway.
	var alt := Vector3(c.x + 4.0, fy, z0 + 2.5)
	_craft("altar", MASON.altar, [2.7, 0.7, false], alt)
	_collision_box(Transform3D(Basis(), alt + Vector3(0, 0.6, 0)), Vector3(3.0, 1.2, 1.3))
	for sx: float in [-0.55, 0.55]:
		_candle(alt + Vector3(sx, 1.41, -0.1), 0.28)
	_open_book(alt + Vector3(0.0, 1.17, 0.24), Basis())
	_craft("tomb", MASON.tomb, [0.7], Vector3(c.x - 4.0, fy, z0 + 3.0))
	_collision_box(Transform3D(Basis(), Vector3(c.x - 4.0, fy + 0.45, z0 + 3.0)), Vector3(2.34, 0.9, 1.04))
	_craft("shrine_stand", MASON.shrine_stand, [], Vector3(c.x - 4.0, fy, z0 + 0.75))
	_craft("shrine", MASON.shrine, [0.7], Vector3(c.x - 4.0, fy + 1.1, z0 + 0.75))
	_collision_box(Transform3D(Basis(), Vector3(c.x - 4.0, fy + 0.55, z0 + 0.75)), Vector3(1.4, 1.1, 0.86))
	_collision_box(Transform3D(Basis(), Vector3(c.x - 4.0, fy + 1.5, z0 + 0.75)), Vector3(1.02, 0.8, 0.5))
	_craft("lectern", MASON.lectern, [], Vector3(c.x + 5.5, fy, za - 2.4), Basis(Vector3.UP, PI))
	_collision_box(Transform3D(Basis(), Vector3(c.x + 5.5, fy + 0.7, za - 2.4)), Vector3(0.95, 1.4, 0.85))
	for dr: Array in h[7]:
		var dz: float = c.y + float(dr[1])   # its one door, in the east wall
		_craft("door_surround", MASON.door_surround, [float(dr[2]), CastleWorks.DOOR_H], Vector3(x1, fy, dz), Basis(Vector3.UP, -PI * 0.5))
		_craft("church_porch", MASON.church_door, [float(dr[2]), CastleWorks.DOOR_H, 0.7, false], Vector3(x1 + 1.36, fy, dz), Basis(Vector3.UP, PI * 0.5))
		for e: float in [-1.0, 1.0]:
			_collision_box(Transform3D(Basis(), Vector3(x1 - 0.15, fy + 2.0, dz + e * (float(dr[2]) * 0.5 + 0.2))), Vector3(0.34, 4.0, 0.36))
			_collision_box(Transform3D(Basis(), Vector3(x1 + 1.36, fy + 2.0, dz + e * (float(dr[2]) * 0.5 + 0.36))), Vector3(0.6, 4.0, 0.66))
	_hanging(Vector3(c.x + 4.0, fy + 4.9, z0 + 0.06), Vector2(0, 1), 3.0, 2.6)
	_hanging(Vector3(c.x - 4.0, fy + 4.9, z0 + 0.06), Vector2(0, 1), 3.0, 2.6)
	for p: Vector2 in [Vector2(c.x + 2.65, z0 + 3.9), Vector2(c.x + 5.7, z0 + 3.9), Vector2(c.x - 2.7, z0 + 1.0), Vector2(c.x - 5.3, z0 + 1.0)]:
		_ch_candles(Vector3(p.x, fy, p.y), 1.5)
	_craft("font", MASON.font, [0.8], Vector3(c.x, fy, z1 - 1.3))
	_collision_cylinder(Vector3(c.x, fy, z1 - 1.3), 0.6, 1.3)
	for z: float in [-43.2, -35.9]:
		_standard(Vector3(x0 + 0.06, fy + 9.7, z), Vector2(1, 0), 1.5, 4.4)
		_standard(Vector3(x1 - 0.06, fy + 9.7, z), Vector2(-1, 0), 1.5, 4.4)
	for z: float in [-41.7, -35.2]:
		_craft("candle_crown", MASON.candle_crown, [1.5, 2.2, 16, hh - 8.56, false], Vector3(c.x, fy + 6.3, z))
		for k in 16:
			_candle(Vector3(c.x, fy + 6.51, z) + Vector3.RIGHT.rotated(Vector3.UP, -TAU * k / 16.0) * 1.5, 0.2 + 0.03 * ((k * 5) % 4))
		_light(Vector3(c.x, fy + 5.4, z), GH_FIRE, 2.3, 15.0)
	_light(Vector3(c.x + 3.6, fy + 3.2, z0 + 3.6), GH_FIRE, 2.4, 9.0)
	_light(Vector3(c.x - 4.0, fy + 2.9, z0 + 2.2), GH_FIRE, 1.9, 8.0)
	_light(Vector3(c.x, fy + 7.2, z0 + 4.2), GH_FIRE, 2.6, 11.0)   # up into the vault
	# Two torches by the font: they light the carved backs of the pews for whoever comes in.
	for sx: float in [-1.0, 1.0]:
		_wall_torch(Vector3(c.x + sx * 2.2, fy + 2.75, z1 - 0.05), Vector2(0, -1), true, GH_FIRE, 2.6, 11.0)


## A flat face seen from `out`, whichever way round its corners come.
func _face(st: SurfaceTool, out: Vector3, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) < 0.0:
		_quad(st, a, d, c, b)
	else:
		_quad(st, a, b, c, d)


## Half a ring standing on its ends: middle `c`, `u` along its opening, `n` through it from `back` to `front`. Two
## materials by turns make its wedge-shaped stones.
func _ring(mats: Array, c: Vector3, u: Vector3, n: Vector3, r0: float, r1: float, back: float, front: float, segs: int) -> void:
	for k in segs:
		var st := _st(mats[k % mats.size()], c)
		var a0 := PI * k / segs
		var a1 := PI * (k + 1) / segs
		var e0 := u * cos(a0) + Vector3.UP * sin(a0)
		var e1 := u * cos(a1) + Vector3.UP * sin(a1)
		_face(st, n, c + e0 * r0 + n * front, c + e1 * r0 + n * front, c + e1 * r1 + n * front, c + e0 * r1 + n * front)
		_face(st, -n, c + e0 * r0 + n * back, c + e1 * r0 + n * back, c + e1 * r1 + n * back, c + e0 * r1 + n * back)
		_face(st, -e0 - e1, c + e0 * r0 + n * back, c + e1 * r0 + n * back, c + e1 * r0 + n * front, c + e0 * r0 + n * front)
		_face(st, e0 + e1, c + e0 * r1 + n * back, c + e1 * r1 + n * back, c + e1 * r1 + n * front, c + e0 * r1 + n * front)


## The great arch between the nave and the altar: `c` is the middle of its opening at the height its curve starts.
func _ch_great_arch(c: Vector3, half: float, fy: float, top: float) -> void:
	var r := 5.2
	_ring([TRIM, TRIM_BAND], c, Vector3.RIGHT, Vector3.BACK, r, r + 0.46, -0.36, 0.36, 33)
	_ring([CH_FIELD], c, Vector3.RIGHT, Vector3.BACK, r + 0.44, r + 1.0, -0.46, 0.46, 40)
	_ring([TRIM_BAND], c, Vector3.RIGHT, Vector3.BACK, r + 0.98, r + 1.18, -0.6, 0.6, 40)
	for s: float in [-1.0, 1.0]:
		# Two zigzags cut round it, and a row of beads.
		_craft("arch_carving", MASON.arch_carving, [r], c + Vector3(0, 0, s * 0.46), Basis(Vector3.UP, 0.0 if s > 0.0 else PI))
		var wash := _st(GH_WASH, c)
		var rr := r + 0.9
		for k in 32:
			var u0 := half * (k / 16.0 - 1.0)
			var u1 := half * ((k + 1) / 16.0 - 1.0)
			var y0 := sqrt(maxf(0.0, rr * rr - u0 * u0))
			var y1 := sqrt(maxf(0.0, rr * rr - u1 * u1))
			_face(wash, Vector3(0, 0, s), c + Vector3(u0, y0, s * 0.42), c + Vector3(u1, y1, s * 0.42), Vector3(c.x + u1, top, c.z + s * 0.42), Vector3(c.x + u0, top, c.z + s * 0.42))
	for sx: float in [-1.0, 1.0]:
		var foot := Vector3(c.x, fy, c.z)
		_box(TRIM, Transform3D(Basis(), foot + Vector3(sx * (r + 0.25), 2.6, 0)), Vector3(0.5, 5.2, 0.72), false)
		_box(TRIM, Transform3D(Basis(), foot + Vector3(sx * (r + half + 0.45) * 0.5, 2.6, 0)), Vector3(half - r - 0.45, 5.2, 0.96), false)
		_box(TRIM_BAND, Transform3D(Basis(), foot + Vector3(sx * (r + half - 0.12) * 0.5, 0.15, 0)), Vector3(half - r + 0.12, 0.3, 1.1), false)
		_box(TRIM_BAND, Transform3D(Basis(), foot + Vector3(sx * (r + half - 0.16) * 0.5, 5.1, 0)), Vector3(half - r + 0.16, 0.22, 1.24), false)
		_collision_box(Transform3D(Basis(), foot + Vector3(sx * (r + half) * 0.5, 2.6, 0)), Vector3(half - r, 5.2, 1.0))
		for s: float in [-1.0, 1.0]:
			for q: Array in [[r + 0.30, 0.47, 0.13, 1], [r + 0.72, 0.56, 0.13, 0]]:
				_craft("column", MASON.column_piece, [q[2], 4.69, 3 if q[3] == 1 else 1, 1 if q[3] == 1 else 2], foot + Vector3(sx * float(q[0]), 0.3, s * float(q[1])))
		_fan(_st(CH_ROUNDEL, c), c + Vector3(sx * 5.62, 5.15, 0.44), Vector3.RIGHT, Vector3.BACK, 0.94)


## A painted disc, or any round thing laid by UV (0 to 1 across it): `u` to its right, `n` the way it faces.
func _fan(st: SurfaceTool, c: Vector3, u: Vector3, n: Vector3, r: float) -> void:
	var v := n.cross(u)
	for k in 40:
		var a0 := TAU * k / 40.0
		var a1 := TAU * (k + 1) / 40.0
		for e: Vector2 in [Vector2.ZERO, Vector2(cos(a1), sin(a1)), Vector2(cos(a0), sin(a0))]:
			st.set_normal(n)
			st.set_uv(Vector2(0.5 + e.x * 0.5, 0.5 - e.y * 0.5))
			st.add_vertex(c + (u * e.x + v * e.y) * r)


## The vault over the altar: two barrels crossing, painted, with ribs down the creases and round the walls. `c` is its
## middle at the height it springs from, `hx`, `hz` and `rise` its measures.
func _ch_vault(c: Vector3, hx: float, hz: float, rise: float, fy: float) -> void:
	var st := _st(CH_VAULT, c)
	var n := 24
	var at := func(i: int) -> float:
		return sin(PI * 0.5 * (i / float(n) * 2.0 - 1.0))
	var put := func(u: float, v: float, across: bool) -> void:   # `across`: this part curves along x
		var t := u if across else v
		var y := sqrt(maxf(0.0, 1.0 - t * t))
		st.set_normal((Vector3(-t / hx, -y / rise, 0) if across else Vector3(0, -y / rise, -t / hz)).normalized())
		st.add_vertex(c + Vector3(u * hx, y * rise, v * hz))
	for i in n:
		for j in n:
			var u0: float = at.call(i)
			var u1: float = at.call(i + 1)
			var v0: float = at.call(j)
			var v1: float = at.call(j + 1)
			var a := Vector2(u0, v0)
			var b := Vector2(u1, v0)
			var e := Vector2(u1, v1)
			var f := Vector2(u0, v1)
			# Split along the crease; seen from below.
			var tris := [[a, b, e], [a, e, f]] if (i < n / 2) == (j < n / 2) else [[a, b, f], [b, e, f]]
			for t: Array in tris:
				var m: Vector2 = (t[0] + t[1] + t[2]) / 3.0
				var across := absf(m.x) < absf(m.y)
				for p: Vector2 in [t[0], t[2], t[1]]:
					put.call(p.x, p.y, across)
	for s: float in [-1.0, 1.0]:
		for rib: Array in [[Vector2(-1, -s), Vector2(1, s), 0.26, 0.10], [Vector2(-1, s), Vector2(1, s), 0.2, 0.08], [Vector2(s, -1), Vector2(s, 1), 0.2, 0.08]]:
			var last := Vector3.ZERO
			for k in 25:
				var t := sin(PI * 0.5 * (k / 12.0 - 1.0))
				var q: Vector2 = (rib[0] as Vector2).lerp(rib[1], (t + 1.0) * 0.5) * Vector2(hx - 0.08, hz - 0.08)
				var p := c + Vector3(q.x, sqrt(maxf(0.0, 1.0 - t * t)) * rise - float(rib[3]), q.y)
				if k > 0:
					_k_beam(TRIM if k % 2 else TRIM_BAND, last, p, rib[2])
				last = p
	# Its keystone, and a column in every corner.
	_lathe(TRIM, c + Vector3(0, rise - 0.34, 0), [Vector2(0.0, 0.0), Vector2(0.62, 0.0), Vector2(0.70, 0.06), Vector2(0.62, 0.14), Vector2(0.5, 0.3)], 24)
	_fan(_st(CH_ROUNDEL, c), c + Vector3(0, rise - 0.35, 0), Vector3.RIGHT, Vector3.DOWN, 0.6)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var foot := Vector3(c.x + sx * (hx - 0.17), fy, c.z + sz * (hz - 0.17))
			_craft("column", MASON.column_piece, [0.14, c.y - fy - 0.12, 2, 2], foot)
			_box(TRIM_BAND, Transform3D(Basis(), foot + Vector3(0, c.y - fy - 0.04, 0)), Vector3(0.5, 0.16, 0.5), false)


## Coloured glass in a round-headed window: `foot` is the middle of its sill on the wall, `n` points into the room.
func _ch_glass(foot: Vector3, n: Vector3, w: float, h: float) -> void:
	var st := _st(CH_STAINED, foot)
	var u := Vector3.UP.cross(n)
	var hw := w * 0.5
	var pts: Array = [Vector2(-hw, 0), Vector2(hw, 0)]
	for k in 13:
		pts.append(Vector2(0, h - hw) + Vector2(cos(PI * k / 12.0), sin(PI * k / 12.0)) * hw)
	var mid := Vector2(0, h * 0.5)
	for k in pts.size():
		for p: Vector2 in [mid, pts[(k + 1) % pts.size()], pts[k]]:
			st.set_normal(n)
			st.set_uv(p)
			st.set_uv2(Vector2(w, h))
			st.add_vertex(foot + u * p.x + Vector3.UP * p.y + n * 0.045)


## An open book, its leaves bowed, lines of writing down both.
func _open_book(at: Vector3, b: Basis) -> void:
	var page := _plain_mat("page", Color(0.66, 0.58, 0.42), 0.95)
	var ink := _plain_mat("ink", Color(0.16, 0.11, 0.08), 0.95)
	_box(_plain_mat("calf", Color(0.24, 0.11, 0.06), 0.8), Transform3D(b, at), Vector3(0.62, 0.025, 0.42), false)
	for s: float in [-1.0, 1.0]:
		var leaf := b * Basis(Vector3.BACK, -s * 0.10)
		_box(page, Transform3D(leaf, at + b * Vector3(s * 0.145, 0.04, 0)), Vector3(0.28, 0.035, 0.38), false)
		for k in 9:
			_box(ink, Transform3D(leaf, at + b * Vector3(s * 0.145, 0.0585, -0.14 + 0.035 * k)), Vector3(0.21 if k % 4 else 0.14, 0.001, 0.010), false)


## A turned form like _lathe's, but laid out by `xf`: squashed, leaning, however it is needed.
func _form(mat: Material, xf: Transform3D, prof: Array, segs := 16) -> void:
	var st := _st(mat, xf.origin)
	var nb := xf.basis.inverse().transposed()
	for j in prof.size() - 1:
		var p0: Vector2 = prof[j]
		var p1: Vector2 = prof[j + 1]
		var out := Vector2(p1.y - p0.y, p0.x - p1.x).normalized()
		for i in segs:
			var a0 := TAU * i / segs
			var a1 := TAU * (i + 1) / segs
			for v: Array in [[a1, p0], [a0, p1], [a0, p0], [a1, p0], [a1, p1], [a0, p1]]:
				var dir := Vector3(cos(v[0]), 0, sin(v[0]))
				st.set_normal((nb * (dir * out.x + Vector3.UP * out.y)).normalized())
				st.add_vertex(xf * (dir * (v[1] as Vector2).x + Vector3.UP * (v[1] as Vector2).y))


## A flat blade: the outline `pts` (convex, in xf's xy plane) `th` thick, thinning to nothing at its rim.
func _blade(mat: Material, xf: Transform3D, pts: Array, th: float) -> void:
	var st := _st(mat, xf.origin)
	var mid := Vector2.ZERO
	for p: Vector2 in pts:
		mid += p / pts.size()
	for k in pts.size():
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[(k + 1) % pts.size()]
		for s: float in [-1.0, 1.0]:
			var m := xf * Vector3(mid.x, mid.y, s * th * 0.5)
			var pa := xf * Vector3(a.x, a.y, 0)
			var pb := xf * Vector3(b.x, b.y, 0)
			if (pa - m).cross(pb - m).dot(xf.basis.z * s) > 0.0:
				_tri(st, m, pa, pb)
			else:
				_tri(st, m, pb, pa)


## A standing iron candle holder: a turned stem on three curled feet, a tray, seven tapers.
func _ch_candles(foot: Vector3, h: float) -> void:
	_lathe(IRON, foot, [Vector2(0.03, 0.12), Vector2(0.022, 0.4), Vector2(0.05, h * 0.5 - 0.04), Vector2(0.05, h * 0.5), Vector2(0.022, h * 0.5 + 0.06), Vector2(0.022, h - 0.12), Vector2(0.06, h - 0.06),
			Vector2(0.27, h - 0.03), Vector2(0.29, h + 0.02), Vector2(0.26, h), Vector2(0.0, h)], 14)
	for k in 3:
		var u := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 3.0 + 0.4)
		var pts := [foot + Vector3(0, 0.26, 0), foot + u * 0.12 + Vector3(0, 0.20, 0), foot + u * 0.2 + Vector3(0, 0.06, 0), foot + u * 0.27 + Vector3(0, 0.02, 0)]
		for j in 3:
			_k_beam(IRON, pts[j], pts[j + 1], 0.04)
	for k in 7:
		var u := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 6.0) * (0.19 if k < 6 else 0.0)
		_candle(foot + Vector3(0, h, 0) + u, 0.16 + 0.05 * ((k * 5) % 4))
	_collision_cylinder(foot, 0.25, h)


## The Commandery's oak ceiling under its flat roof, open at the hatch: boards on joists, a stout frame round the hole, two
## braced beams. `top` is the ceiling's height, `r` the room, `hole` the hatch.
func _cm_ceiling(r: Rect2, top: float, hole: Rect2) -> void:
	for p: Rect2 in works._rects_minus([r], hole):
		_box(PLANK, Transform3D(Basis(), Vector3(p.get_center().x, top - 0.02, p.get_center().y)), Vector3(p.size.x, 0.04, p.size.y), false)
	var n := roundi(r.size.x / 0.85)
	for k in n:
		var x := r.position.x + r.size.x * (k + 0.5) / n
		var runs := [Vector2(r.position.y, r.end.y)]
		if x > hole.position.x - 0.2 and x < hole.end.x + 0.2:
			runs = [Vector2(r.position.y, hole.position.y - 0.1), Vector2(hole.end.y + 0.1, r.end.y)]
		for q: Vector2 in runs:
			_box(WOOD, Transform3D(Basis(), Vector3(x, top - 0.14, (q.x + q.y) * 0.5)), Vector3(0.16, 0.2, q.y - q.x), false)
	for s: float in [-1.0, 1.0]:
		_box(WOOD, Transform3D(Basis(), Vector3(hole.get_center().x, top - 0.17, hole.get_center().y + s * (hole.size.y * 0.5 + 0.1))), Vector3(hole.size.x + 0.4, 0.34, 0.2), false)
		_box(WOOD, Transform3D(Basis(), Vector3(hole.get_center().x + s * (hole.size.x * 0.5 + 0.1), top - 0.17, hole.get_center().y)), Vector3(0.2, 0.34, hole.size.y), false)
	for z: float in [-23.3, -20.2]:
		_craft("beam", CRAFT.beam, [r.size.x, 0.38, 0.36], Vector3(r.get_center().x, top - 0.43, z))
		for s: float in [-1.0, 1.0]:
			var wx := r.get_center().x + s * r.size.x * 0.5
			_box(WOOD, Transform3D(Basis(), Vector3(wx - s * 0.13, top - 1.2, z)), Vector3(0.26, 1.16, 0.28), false)
			_box(TRIM, Transform3D(Basis(), Vector3(wx - s * 0.2, top - 1.89, z)), Vector3(0.4, 0.22, 0.44), false)
			_box(TRIM, Transform3D(Basis(), Vector3(wx - s * 0.13, top - 2.1, z)), Vector3(0.26, 0.2, 0.36), false)
			_k_beam(WOOD, Vector3(wx - s * 0.2, top - 1.6, z), Vector3(wx - s * 0.55, top - 0.95, z), 0.2)
			_k_beam(WOOD, Vector3(wx - s * 0.52, top - 1.0, z), Vector3(wx - s * 1.15, top - 0.6, z), 0.2)


## The war table: the campaign map on joined skins, turned oak counters, small pennons, a dagger holding a corner down.
func _cm_map_table(c: Vector2, fy: float) -> void:
	_table(c, fy, Vector2(2.2, 3.4), 0.95)
	var y := fy + 0.953
	var st := _st(CM_MAP, Vector3(c.x, y, c.y))
	var n := 12
	var at := func(i: int, j: int) -> Array:   # one corner curls up
		var u := i / float(n)
		var v := j / float(n)
		var curl := maxf(0.0, u + v - 1.72)
		return [Vector3(c.x + (u - 0.5) * 2.0, y + 0.004 + 0.003 * sin(u * 9.0) * sin(v * 13.0) + curl * curl * 1.6, c.y + (v - 0.5) * 3.2), Vector2(u, v)]
	for i in n:
		for j in n:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var a: Array = at.call(i + q.x, j + q.y)
				st.set_normal(Vector3.UP)
				st.set_uv(a[1])
				st.add_vertex(a[0])
	var red := _plain_mat("counter_red", Color(0.36, 0.06, 0.045), 0.5)
	var pale := _plain_mat("counter_bone", Color(0.62, 0.56, 0.43), 0.45)
	var pawn := [Vector2(0.040, 0.0), Vector2(0.042, 0.012), Vector2(0.028, 0.022), Vector2(0.018, 0.06), Vector2(0.026, 0.068), Vector2(0.024, 0.09), Vector2(0.0, 0.105)]
	for p: Array in [[-0.10, -1.02, 0], [0.05, -1.10, 0], [0.16, -0.98, 0], [-0.50, -0.14, 0], [-0.62, -0.24, 0], [0.66, -0.20, 1], [0.74, -0.32, 1], [0.10, 0.34, 1], [0.22, 0.42, 1], [0.02, 0.48, 1], [-0.34, 0.88, 0]]:
		_lathe(red if p[2] == 0 else pale, Vector3(c.x + p[0], y + 0.006, c.y + p[1]), pawn, 10)
	for p: Array in [[-0.04, -1.24, 0], [0.62, 1.10, 1], [-0.62, 0.78, 0]]:   # pennons on pins
		var foot := Vector3(c.x + p[0], y + 0.006, c.y + p[1])
		_lathe(IRON, foot, [Vector2(0.03, 0.0), Vector2(0.028, 0.012), Vector2(0.005, 0.016), Vector2(0.005, 0.26)], 6)
		_blade(RED if p[2] == 0 else BANNER, Transform3D(Basis(Vector3.UP, 0.5 + p[0]), foot + Vector3(0, 0.20, 0)), [Vector2(0.0, 0.05), Vector2(0.17, 0.0), Vector2(0.0, -0.05)], 0.004)
	# Weights on the corners: a dagger, a stone, a cup; two candles to read by.
	var steel := _plain_mat("steel", Color(0.36, 0.365, 0.37), 0.42, 0.85)
	var dg := Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x - 0.72, y + 0.022, c.y + 1.38))
	_blade(steel, dg, [Vector2(-0.022, 0.0), Vector2(-0.018, 0.2), Vector2(0.0, 0.31), Vector2(0.018, 0.2), Vector2(0.022, 0.0)], 0.012)
	_box(steel, dg * Transform3D(Basis(), Vector3(0, -0.008, 0)), Vector3(0.14, 0.02, 0.022), false)
	_box(WOOD, dg * Transform3D(Basis(), Vector3(0, -0.07, 0)), Vector3(0.026, 0.11, 0.026), false)
	_ellipsoid(steel, dg * Vector3(0, -0.14, 0), Vector3(0.024, 0.02, 0.024))
	_ellipsoid(STONE, Vector3(c.x - 0.8, y + 0.03, c.y - 1.4), Vector3(0.09, 0.045, 0.065), 10, 6)
	_lathe(_plain_mat("pewter", Color(0.36, 0.355, 0.33), 0.5, 0.75), Vector3(c.x + 0.82, y + 0.004, c.y - 1.36), [Vector2(0.034, 0.0), Vector2(0.044, 0.05), Vector2(0.04, 0.115), Vector2(0.034, 0.115), Vector2(0.034, 0.03), Vector2(0.0, 0.025)], 12)
	for p: Vector2 in [Vector2(-0.96, -0.5), Vector2(0.96, 0.45)]:
		var foot := Vector3(c.x + p.x, y, c.y + p.y)
		_lathe(IRON, foot, [Vector2(0.075, 0.0), Vector2(0.07, 0.015), Vector2(0.014, 0.03), Vector2(0.014, 0.12), Vector2(0.06, 0.135), Vector2(0.0, 0.14)], 12)
		_candle(foot + Vector3(0, 0.135, 0), 0.2)


## The Commandery, the Order's war room: painted shields round the walls, the map table on its rug, arms along the north
## wall, the scribe's corner. The doors (west and south) keep their lines clear.
func _commandery(h: Array) -> void:
	var c := Vector2(h[1], h[2])
	var w: float = h[4]
	var d: float = h[5]
	var hh: float = h[6]
	var fy := _h(c.x, c.y)
	var x0 := c.x - w * 0.5 + 0.5
	var x1 := c.x + w * 0.5 - 0.5
	var z0 := c.y - d * 0.5 + 0.5
	var z1 := c.y + d * 0.5 - 0.5
	_lanes = D.COMMANDERY_LANES
	_cm_ceiling(Rect2(x0, z0, w - 1.0, d - 1.0), fy + hh, (h[9] as Dictionary).hatch[0])
	_rug(Rect2(34.2, -24.3, 4.0, 5.2), fy + 0.08)
	_cm_map_table(Vector2(36.2, -21.7), fy)
	for rx: float in [29.0, 31.0, 34.0]:
		_weapon_rack(Vector2(rx, z0 + 0.3), fy, false)
		_shield(Vector3(rx, fy + 3.3, z0 + 0.03), Vector2(0, 1))
	_bookcase(Vector2(36.4, z0 + 0.3), fy, Vector2(0, 1), 1.7)
	_chest(Vector2(x1 - 0.5, -18.0), fy, true)
	_chest(Vector2(x1 - 0.5, -24.0), fy, true)
	# The scribe's corner: a table with the muster book, a candle, an inkhorn; two suits of armour by the south wall.
	_table(Vector2(29.75, z1 - 0.5), fy, Vector2(1.7, 0.8), 0.82)
	_craft("stool", CRAFT.early_stool, [], Vector3(29.75, fy, z1 - 1.35))
	_open_book(Vector3(29.65, fy + 0.845, z1 - 0.5), Basis(Vector3.UP, PI + 0.1))
	_lathe(_plain_mat("horn", Color(0.10, 0.075, 0.05), 0.4), Vector3(30.2, fy + 0.825, z1 - 0.35), [Vector2(0.03, 0.0), Vector2(0.035, 0.03), Vector2(0.028, 0.09), Vector2(0.018, 0.09), Vector2(0.0, 0.05)], 10)
	_k_beam(BANNER, Vector3(30.2, fy + 0.88, z1 - 0.35), Vector3(30.29, fy + 1.12, z1 - 0.30), 0.012)
	for k in 3:
		_form(BANNER, Transform3D(Basis(Vector3.UP, 0.3 * k) * Basis(Vector3.BACK, PI * 0.5), Vector3(29.35, fy + 0.86 + 0.045 * (k / 2), z1 - 0.2 - 0.06 * (k % 2))), [Vector2(0.0, -0.01), Vector2(0.028, 0.0), Vector2(0.028, 0.34), Vector2(0.0, 0.35)], 10)
	_candle(Vector3(29.1, fy + 0.825, z1 - 0.62), 0.2)
	_armour_stand(Vector2(28.1, z1 - 0.55), fy, Vector2(0, -1))
	_armour_stand(Vector2(31.18, z1 - 0.5), fy, Vector2(0, -1))
	_ch_candles(Vector3(x1 - 0.45, fy, -19.7), 1.5)
	# The Order's colours over the table, shields either side.
	_standard(Vector3(x1 - 0.06, fy + 5.8, -21.4), Vector2(-1, 0), 2.0, 3.3)
	for z: float in [-23.3, -19.5]:
		_shield(Vector3(x1 - 0.03, fy + 3.3, z), Vector2(-1, 0))
	_standard(Vector3(30.0, fy + 5.6, z1 - 0.06), Vector2(0, -1), 1.7, 3.0)
	_wall_torch(Vector3(x0 + 0.05, fy + 2.75, -23.5), Vector2(1, 0), true, GH_FIRE, 1.8, 8.0)
	_wall_torch(Vector3(x0 + 0.05, fy + 2.75, -18.5), Vector2(1, 0), true, GH_FIRE, 1.8, 8.0)
	_chandelier(Vector3(32.0, fy + 4.7, -21.7), 1.1, 10, fy + hh - 0.6)
	_light(Vector3(32.0, fy + 4.0, -21.4), GH_FIRE, 2.0, 12.0)
	_light(Vector3(35.6, fy + 2.9, -21.4), GH_FIRE, 2.0, 7.0)
	# The roof hatch (34.7 to 36.3, -19.3 to -17.7) drops onto the floor here: the table stands clear of it.
	_lanes = D.COMMANDERY_ROOF_LANES
	var ry := fy + float(h[6]) + 0.4
	for p: Vector2 in [Vector2(27.7, -25.4), Vector2(28.9, -25.4)]:
		_crate(Vector3(p.x, ry, p.y), 1.0)
	_crate(Vector3(27.9, ry + 1.0, -25.4), 0.8)
	_barrel(Vector3(27.5, ry, -24.0))
	_brazier(Vector3(27.8, ry, -17.0), true, 2.2, 9.0)
	_lanes = []


## A lord's bed from the craftsman's kit, its head to the north: linen, two pillows, a silk coverlet, a woollen tester with
## a scalloped edge and curtains drawn back to the posts.
func _bed(c: Vector2, fy: float) -> void:
	if not _prop_ok(c, Vector2(1.3, 1.7)):
		return
	_craft("bed", CRAFT.bed, [2.08, 2.9, 0.68, 2.3, 2.56], Vector3(c.x, fy, c.y))
	_collision_box(Transform3D(Basis(), Vector3(c.x, fy + 0.35, c.y)), Vector3(2.0, 0.5, 2.8))
	var at := Vector3(c.x, fy, c.y)
	_box(BANNER, Transform3D(Basis(), at + Vector3(0, 0.71, 0)), Vector3(1.84, 0.2, 2.62), false)
	for sx: float in [-1.0, 1.0]:
		_ellipsoid(BANNER, at + Vector3(sx * 0.46, 0.89, -1.0), Vector3(0.41, 0.13, 0.25), 14, 8, Basis(Vector3.UP, sx * 0.09))
	_spread(NW_COVER, at + Vector3(0, 0.83, 0.38), Vector2(0.93, 0.95), 0.26)
	_spread(BANNER, at + Vector3(0, 0.845, -0.52), Vector2(0.935, 0.12), 0.2)   # the sheet folded back over it
	var top := fy + 2.62
	_box(NW_WOOL, Transform3D(Basis(), Vector3(c.x, top, c.y)), Vector3(2.14, 0.08, 2.96), false)
	for side: Array in [[Vector3(0, 0, 1.48), Vector2(0, 1), 2.14], [Vector3(-1.07, 0, 0), Vector2(-1, 0), 2.96], [Vector3(1.07, 0, 0), Vector2(1, 0), 2.96]]:
		var b := Basis(Vector3.UP, atan2(side[1].x, side[1].y))
		var n := roundi(float(side[2]) / 0.24)
		var sw := float(side[2]) / n
		for k in n:   # the scallops
			var o: Vector3 = Vector3(c.x, top, c.y) + side[0] + b.x * sw * (k - (n - 1) * 0.5)
			_box(NW_COVER, Transform3D(b, o - Vector3(0, 0.12, 0)), Vector3(sw, 0.2, 0.03), false)
			_cylinder_flat(NW_COVER, o - Vector3(0, 0.22, 0), b, sw * 0.5, 0.03)
	for sx: float in [-1.0, 1.0]:
		_drape(NW_WOOL, Vector3(c.x + sx * 0.99, top - 0.05, c.y + 1.08), Vector2(sx, 0), 0.62, 2.2, 4)
		_drape(NW_WOOL, Vector3(c.x + sx * 0.99, top - 0.05, c.y - 1.02), Vector2(sx, 0), 0.74, 2.2, 5)


## Half a disc hanging down, `r` round, `th` thick, its face along b.z.
func _cylinder_flat(mat: Material, at: Vector3, b: Basis, r: float, th: float) -> void:
	var st := _st(mat, at)
	for k in 6:
		var a0 := PI + PI * k / 6.0
		var a1 := PI + PI * (k + 1) / 6.0
		var p0 := at + b * Vector3(cos(a0) * r, sin(a0) * r, 0)
		var p1 := at + b * Vector3(cos(a1) * r, sin(a1) * r, 0)
		var z := b.z * th * 0.5
		_tri(st, at + z, p0 + z, p1 + z)
		_tri(st, at - z, p1 - z, p0 - z)


## A cloth lying on a bed: flat over `half`, falling `drop` over both sides and the foot, never quite smooth.
func _spread(mat: Material, at: Vector3, half: Vector2, drop: float) -> void:
	var st := _st(mat, at)
	var nx := 20
	var nz := 14
	var p := func(i: int, j: int) -> Vector3:
		var u := lerpf(-half.x - drop, half.x + drop, float(i) / nx)
		var v := lerpf(-half.y, half.y + drop, float(j) / nz)
		var over := maxf(absf(u) - half.x, 0.0)
		var foot := maxf(v - half.y, 0.0)
		var y := 0.012 * sin(u * 7.0 + v * 3.0) * sin(v * 5.0 - u * 2.0) - over - foot
		var wave := 0.02 * sin(v * 21.0) * minf(1.0, over * 8.0)
		return at + Vector3(clampf(u, -half.x, half.x) + signf(u) * (minf(over, 0.02) + wave), y, minf(v, half.y) + minf(foot, 0.02))
	for i in nx:
		for j in nz:
			_quad(st, p.call(i, j), p.call(i, j + 1), p.call(i + 1, j + 1), p.call(i + 1, j))


## Cloth hanging in deep folds from `top`, `w` wide, seen from both sides.
func _drape(mat: Material, top: Vector3, n: Vector2, w: float, h: float, folds: int) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	var st := _st(mat, top)
	var cols := folds * 6
	var p := func(i: int, j: int) -> Vector3:
		var t := float(i) / cols
		var down := j / 6.0
		var tie := 1.0 - 0.42 * exp(-pow((down - 0.55) / 0.16, 2.0))   # gathered by a cord
		return top + b.x * w * (t - 0.5) * tie + b.z * 0.055 * sin(t * folds * TAU + down * 0.6) * (0.7 + 0.5 * down) - Vector3.UP * h * down
	for i in cols:
		for j in 6:
			_quad(st, p.call(i, j + 1), p.call(i + 1, j + 1), p.call(i + 1, j), p.call(i, j))
			_quad(st, p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1))
	_box(BANNER, Transform3D(b, top - Vector3.UP * h * 0.55), Vector3(w * 0.62, 0.05, 0.15), false)


## A silk hanging on a pole, `top` the middle of its top edge. The silk's rings are 1 m apart, on whole meters of the map.
func _hanging(top: Vector3, n: Vector2, w: float, h: float) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	_box(NW_SILK, Transform3D(b, top - Vector3.UP * h * 0.5), Vector3(w, h, 0.05), false)
	for sx: float in [-1.0, 1.0]:
		_box(NW_WOOL, Transform3D(b, top - Vector3.UP * h * 0.5 + b.x * sx * (w * 0.5 + 0.06)), Vector3(0.12, h + 0.24, 0.056), false)
	for y: float in [0.06, -h - 0.06]:
		_box(NW_WOOL, Transform3D(b, top + Vector3.UP * y), Vector3(w + 0.24, 0.12, 0.056), false)
	var tufts := int(w / 0.1)
	for k in tufts:
		_box(BANNER if k % 2 else NW_WOOL, Transform3D(b, top - Vector3.UP * (h + 0.18) + b.x * w * ((k + 0.5) / tufts - 0.5) * 1.06), Vector3(0.055, 0.13 + 0.02 * (k % 3), 0.02), false)
	_tube(WOOD, top + b.x * (w * 0.5 + 0.28) + Vector3.UP * 0.2 + b.z * 0.06, top - b.x * (w * 0.5 + 0.28) + Vector3.UP * 0.2 + b.z * 0.06, 0.035, 8)
	for k in 7:
		_box(IRON, Transform3D(b, top + Vector3.UP * 0.16 + b.x * (w + 0.1) * (k / 6.0 - 0.5) + b.z * 0.04), Vector3(0.04, 0.14, 0.1), false)


## A woven rug over `r`, its top at `y`: the picture's 0.6 m border, and its middle repeated an even number of times.
func _rug(r: Rect2, y: float) -> void:
	const EDGE := 192.0 / 1024.0
	const CELL := 320.0 / 1024.0
	const IN := 6.0 / 1024.0   # keeps the border's colour from bleeding in where the middle repeats
	var cuts := func(a: float, len_: float) -> Array:   # [where, picture from, picture to] along one side
		var n := maxi(2, roundi((len_ - 1.2) / 2.4) * 2)
		var out: Array = [[a, a + 0.6, 0.0, EDGE]]
		for k in n:
			out.append([a + 0.6 + (len_ - 1.2) * k / n, a + 0.6 + (len_ - 1.2) * (k + 1) / n, EDGE + (CELL if k % 2 else IN), EDGE + (CELL * 2.0 - IN if k % 2 else CELL)])
		out.append([a + len_ - 0.6, a + len_, 1.0 - EDGE, 1.0])
		return out
	var st := _st(NW_RUG, Vector3(r.get_center().x, y, r.get_center().y))
	var wob := func(x: float, z: float, down := 0.0) -> Vector3:   # the edges are never quite straight
		var ex := 0.022 * sin(z * 2.1) if x < r.position.x + 0.01 or x > r.end.x - 0.01 else 0.0
		var ez := 0.022 * sin(x * 2.6) if z < r.position.y + 0.01 or z > r.end.y - 0.01 else 0.0
		return Vector3(x + ex, y - down, z + ez)
	var put := func(q: Array, n: Vector3) -> void:
		for j: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv(q[j][1])
			st.add_vertex(q[j][0])
	var xs: Array = cuts.call(r.position.x, r.size.x)
	var zs: Array = cuts.call(r.position.y, r.size.y)
	for a: Array in xs:
		for b: Array in zs:
			put.call([[wob.call(a[0], b[0]), Vector2(a[2], b[2])], [wob.call(a[1], b[0]), Vector2(a[3], b[2])],
					[wob.call(a[1], b[1]), Vector2(a[3], b[3])], [wob.call(a[0], b[1]), Vector2(a[2], b[3])]], Vector3.UP)
	for a: Array in xs:
		put.call([[wob.call(a[0], r.end.y), Vector2(a[2], 1)], [wob.call(a[1], r.end.y), Vector2(a[3], 1)],
				[wob.call(a[1], r.end.y, 0.05), Vector2(a[3], 0.99)], [wob.call(a[0], r.end.y, 0.05), Vector2(a[2], 0.99)]], Vector3.BACK)
		put.call([[wob.call(a[1], r.position.y), Vector2(a[3], 0)], [wob.call(a[0], r.position.y), Vector2(a[2], 0)],
				[wob.call(a[0], r.position.y, 0.05), Vector2(a[2], 0.01)], [wob.call(a[1], r.position.y, 0.05), Vector2(a[3], 0.01)]], Vector3.FORWARD)
	for b: Array in zs:
		put.call([[wob.call(r.end.x, b[1]), Vector2(1, b[3])], [wob.call(r.end.x, b[0]), Vector2(1, b[2])],
				[wob.call(r.end.x, b[0], 0.05), Vector2(0.99, b[2])], [wob.call(r.end.x, b[1], 0.05), Vector2(0.99, b[3])]], Vector3.RIGHT)
		put.call([[wob.call(r.position.x, b[0]), Vector2(0, b[2])], [wob.call(r.position.x, b[1]), Vector2(0, b[3])],
				[wob.call(r.position.x, b[1], 0.05), Vector2(0.01, b[3])], [wob.call(r.position.x, b[0], 0.05), Vector2(0.01, b[2])]], Vector3.LEFT)
	var n_f := int(r.size.x / 0.1)
	for k in n_f:   # the warp's ends, knotted
		for s: float in [-1.0, 1.0]:
			_box(BANNER, Transform3D(Basis(Vector3.UP, 0.25 * sin(k * 2.7)), Vector3(r.position.x + r.size.x * (k + 0.5) / n_f, y - 0.028, r.get_center().y + s * (r.size.y * 0.5 + 0.06))), Vector3(0.03, 0.02, 0.15), false)


## A stone hearth against a wall (`at` its foot's middle on the wall's face, `n` out of the wall): a round arch on two
## small columns, a hood drawn in to a flue that climbs to `top`, a log fire. The fire itself stops you.
func _hearth(at: Vector3, n: Vector2, top: float) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	var xf := Transform3D(b, at)
	var put := func(mat: Material, p: Vector3, size: Vector3) -> void:
		_box(mat, Transform3D(b, xf * p), size, false)
	const DEEP := 0.66
	const R := 0.82
	const SPRING := 1.25
	put.call(TRIM, Vector3(0, 0.055, 0.62), Vector3(3.0, 0.11, 1.24))
	put.call(_plain_mat("soot", Color(0.035, 0.03, 0.027), 1.0), Vector3(0, 1.05, 0.02), Vector3(1.66, 2.1, 0.03))
	for s: float in [-1.0, 1.0]:
		for k in 3:
			put.call(TRIM if (k + int(s > 0.0)) % 2 else TRIM_BAND, Vector3(s * 1.07, 0.11 + 0.38 * (k + 0.5), DEEP * 0.5), Vector3(0.5 - 0.012 * (k % 2), 0.372, DEEP))
		var foot := xf * Vector3(s * 1.07, 0.11, DEEP + 0.12)
		_box(TRIM, Transform3D(b, foot + Vector3(0, 0.05, 0)), Vector3(0.32, 0.1, 0.28), false)
		_lathe(GH_PILLAR[0], foot, [Vector2(0.13, 0.1), Vector2(0.14, 0.13), Vector2(0.10, 0.17), Vector2(0.085, 0.2), Vector2(0.085, 0.86), Vector2(0.105, 0.88), Vector2(0.085, 0.91)], 14)
		_cushion(TRIM, foot + Vector3(0, 0.9, 0), 0.085, 0.14, 0.14)
		put.call(TRIM_BAND, Vector3(s * 1.07, SPRING - 0.05, DEEP * 0.5 + 0.09), Vector3(0.56, 0.1, DEEP + 0.2))
	# The arch, and the wall over it up to the mantel.
	for k in 11:
		var t0 := PI * (k + 0.02) / 11.0
		var t1 := PI * (k + 0.98) / 11.0
		var out := R + 0.33 + 0.012 * (k * 3 % 4)
		var v: Array = []
		for z: float in [0.03, DEEP + 0.05 + 0.008 * (k * 5 % 3)]:
			for q: Vector2 in [Vector2(cos(t1), sin(t1)) * R, Vector2(cos(t0), sin(t0)) * R, Vector2(cos(t0), sin(t0)) * out, Vector2(cos(t1), sin(t1)) * out]:
				v.append(xf * Vector3(q.x, SPRING + q.y, z))
		var st := _st(TRIM if k % 2 == 0 else TRIM_BAND, v[0])
		for f: Array in [[4, 5, 6, 7], [5, 1, 2, 6], [0, 4, 7, 3], [7, 6, 2, 3], [0, 1, 5, 4]]:
			_quad(st, v[f[0]], v[f[1]], v[f[2]], v[f[3]])
	var fill := _st(TRIM, at)
	var rr := R + 0.15
	const HIGH := 2.55
	for k in 24:
		var u0 := 1.32 * (k / 12.0 - 1.0)
		var u1 := 1.32 * ((k + 1) / 12.0 - 1.0)
		_quad(fill, xf * Vector3(u0, SPRING + sqrt(maxf(0.0, rr * rr - u0 * u0)), DEEP), xf * Vector3(u1, SPRING + sqrt(maxf(0.0, rr * rr - u1 * u1)), DEEP),
				xf * Vector3(u1, HIGH, DEEP), xf * Vector3(u0, HIGH, DEEP))
	for s: float in [-1.0, 1.0]:
		var q := [xf * Vector3(s * 1.32, SPRING, DEEP), xf * Vector3(s * 1.32, SPRING, 0), xf * Vector3(s * 1.32, HIGH, 0), xf * Vector3(s * 1.32, HIGH, DEEP)]
		if s < 0.0:
			q.reverse()
		_quad(fill, q[0], q[1], q[2], q[3])
	put.call(TRIM_BAND, Vector3(0, HIGH + 0.08, 0.43), Vector3(2.96, 0.16, 0.9))
	# The hood and the flue.
	var y0 := HIGH + 0.16
	var y1 := y0 + 2.7
	var hood := _st(TRIM, at)
	var lo := [xf * Vector3(-1.3, y0, 0), xf * Vector3(-1.3, y0, 0.76), xf * Vector3(1.3, y0, 0.76), xf * Vector3(1.3, y0, 0)]
	var hi := [xf * Vector3(-0.52, y1, 0), xf * Vector3(-0.52, y1, 0.34), xf * Vector3(0.52, y1, 0.34), xf * Vector3(0.52, y1, 0)]
	for k in 3:
		_quad(hood, lo[k], lo[k + 1], hi[k + 1], hi[k])
	put.call(TRIM_BAND, Vector3(0, y1 + 0.05, 0.19), Vector3(1.18, 0.12, 0.44))
	put.call(GH_WASH, Vector3(0, (y1 + top - at.y) * 0.5, 0.17), Vector3(1.04, top - at.y - y1, 0.34))
	_pattee(Transform3D(b * Basis(Vector3.RIGHT, -0.154), xf * Vector3(0, y0 + 1.1, 0.605)), 0.62, RED)
	for k in 3:
		_candle(xf * Vector3([-1.2, -1.05, 1.15][k], HIGH + 0.16, 0.8 - 0.05 * k), 0.16 + 0.05 * k)
	# Iron dogs, logs, embers, the fire.
	for s: float in [-1.0, 1.0]:
		put.call(IRON, Vector3(s * 0.42, 0.26, 0.62), Vector3(0.05, 0.36, 0.05))
		put.call(IRON, Vector3(s * 0.42, 0.24, 0.36), Vector3(0.04, 0.04, 0.5))
	put.call(_plain_mat("ash", Color(0.11, 0.10, 0.092), 1.0), Vector3(0, 0.13, 0.36), Vector3(1.2, 0.05, 0.5))
	for l: Array in [[0.26, 0.31, 0.075], [0.45, 0.31, 0.07], [0.35, 0.43, 0.07]]:
		_tube(WOOD, xf * Vector3(-0.6, l[1], l[0]), xf * Vector3(0.62, l[1] + 0.02, l[0] + 0.04), l[2], 9)
	for k in 7:
		_box(_flame_mat(), Transform3D(Basis(b.y, k * 1.3), xf * Vector3(-0.42 + 0.14 * k, 0.165, 0.36 + 0.07 * sin(k * 2.0))), Vector3(0.1, 0.05, 0.07), false)
	var fire := _st(_fire_mat(), at)
	for f: Array in [[0.25, 1.14, 1.12], [0.35, 1.26, 0.92], [0.46, 1.1, 0.72], [0.55, 0.9, 0.46]]:   # sheets of flame: depth, width, height
		var sheet := float(roundi(float(f[0]) * 10.0))
		var q: Array = []
		for p: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			q.append([xf * Vector3((p.x - 0.5) * float(f[1]), 0.2 + p.y * float(f[2]), f[0]), Vector2(sheet + clampf(p.x, 0.001, 0.999), 1.0 - p.y)])
		for k: int in [0, 2, 1, 0, 3, 2]:
			fire.set_normal(b.z)
			fire.set_uv(q[k][1])
			fire.add_vertex(q[k][0])
	_light(xf * Vector3(0, 1.0, 1.7), GH_FIRE, 2.8, 13.0)
	for s: float in [-1.0, 1.0]:
		_collision_box(Transform3D(b, xf * Vector3(s * 1.085, 1.35, 0.4)), Vector3(0.53, 2.7, 0.8))
	_collision_box(Transform3D(b, xf * Vector3(0, 1.35, 0.26)), Vector3(1.7, 2.7, 0.52))   # the fire
	_collision_box(Transform3D(b, xf * Vector3(0, 2.36, 0.4)), Vector3(1.7, 0.68, 0.8))


## What stands on a press's shelves: books lying flat as they were kept then, a few on edge, rolls, jugs and bowls.
func _press_things(xf: Transform3D, w: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(snappedf(xf.origin.x * 3.0 + xf.origin.z, 0.1))
	var skins := [_plain_mat("calf", Color(0.23, 0.13, 0.07), 0.75), _plain_mat("madder", Color(0.27, 0.085, 0.06), 0.8), _plain_mat("moss", Color(0.15, 0.165, 0.10), 0.8),
			_plain_mat("vellum", Color(0.50, 0.43, 0.30), 0.85)]
	var page := _plain_mat("page", Color(0.52, 0.46, 0.34), 0.95)
	var clay := _plain_mat("clay", Color(0.36, 0.25, 0.14), 0.6)
	var pewter := _plain_mat("pewter", Color(0.36, 0.355, 0.33), 0.5, 0.75)
	var book := func(at: Vector3, size: Vector3, turn_: Basis) -> void:   # `size`: along the spine, thick, deep
		var skin: Material = skins[rng.randi() % 4]
		var b := xf.basis * turn_
		_box(page, Transform3D(b, xf * at), Vector3(size.x - 0.02, size.y - 0.02, size.z - 0.012), false)
		for s: float in [-1.0, 1.0]:
			_box(skin, Transform3D(b, xf * at + b.y * s * (size.y * 0.5 - 0.006)), Vector3(size.x, 0.012, size.z), false)
		_box(skin, Transform3D(b, xf * at + b.z * (size.z * 0.5 - 0.002)), Vector3(size.x, size.y, 0.012), false)
	for y: float in [1.243, 1.813, 2.373]:
		var x := -w * 0.5 + 0.16
		while x < w * 0.5 - 0.3:
			match rng.randi() % 7:
				0, 1, 2:   # a pile
					var h := y
					for k in 2 + rng.randi() % 3:
						var th := rng.randf_range(0.05, 0.095)
						book.call(Vector3(x + 0.15, h + th * 0.5, 0.05), Vector3(rng.randf_range(0.25, 0.31), th, rng.randf_range(0.2, 0.26)), Basis(Vector3.UP, rng.randf_range(-0.14, 0.14)))
						h += th
					x += 0.36
				3:   # some on edge, the last one leaning
					for k in 4:
						var th := rng.randf_range(0.045, 0.08)
						var tall := rng.randf_range(0.27, 0.36)
						book.call(Vector3(x + 0.05 + 0.085 * k, y + tall * 0.5, 0.06), Vector3(tall, th, 0.23), Basis(Vector3.BACK, PI * 0.5 + (0.13 if k == 3 else 0.0)))
					x += 0.42
				4:   # rolls
					for k in 3:
						var at := Vector3(x + 0.07 + 0.075 * (k % 2) + 0.037 * (k / 2), y + 0.036 + 0.062 * (k / 2), 0)
						_tube(page, xf * (at + Vector3(0, 0, 0.21)), xf * (at - Vector3(0, 0, 0.14)), 0.035, 9)
					x += 0.24
				5:
					_lathe(clay if rng.randf() < 0.6 else pewter, xf * Vector3(x + 0.12, y, 0.04), [Vector2(0.065, 0.0), Vector2(0.105, 0.07), Vector2(0.105, 0.13), Vector2(0.055, 0.22), Vector2(0.065, 0.29), Vector2(0.05, 0.29), Vector2(0.04, 0.2)], 12)
					x += 0.3
				6:
					_lathe(pewter if rng.randf() < 0.4 else PLANK, xf * Vector3(x + 0.14, y, 0.05), [Vector2(0.06, 0.0), Vector2(0.11, 0.04), Vector2(0.14, 0.095), Vector2(0.13, 0.095), Vector2(0.095, 0.04), Vector2(0.0, 0.02)], 14)
					x += 0.33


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
	_collision_box(Transform3D(Basis(), Vector3(c.x, fy + 0.3, c.y)), sz)
	_chest_model(CHESTS.COFFER, Vector3(c.x, fy, c.y), atan2(n.x, n.y), 1.0)


## The Herald's strongbox: a great iron-bound coffer on a stone plinth, a cross pattee painted on its lid; faces `n`.
func _strongbox(c: Vector2, fy: float, n: Vector2) -> void:
	if not _prop_ok(c, Vector2(0.6, 0.8)):
		return
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	_box(DARK_STONE, Transform3D(b, Vector3(c.x, fy + 0.12, c.y)), Vector3(1.7, 0.24, 1.3), true)
	_collision_box(Transform3D(b, Vector3(c.x, fy + 0.72, c.y)), Vector3(1.5, 0.96, 0.95))
	_chest_model(CHESTS.COFFER, Vector3(c.x, fy + 0.24, c.y), atan2(n.x, n.y), 1.35)
	_pattee(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, fy + 1.196, c.y)), 0.5, RED)   # on the lid's boards, under the straps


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
	"CulvertChamber": 4, "StablesShaft": 4, "CryptHall": 6, "Vault": 3, "ExperimentHall": 3, "Reliquary": 6,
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
	# Flat iron straps round the cage at knee, chest and head height, so the wall you bump into has a face.
	for sy: float in [0.28, 1.03, 1.57]:
		var sh := 0.55 if sy < 0.5 else 0.3
		for sz: float in [-1.0, 1.0]:
			_bb(IRON, at, b, Vector3(0, sy, sz * (w * 0.5 - 0.02)), Vector3(w, sh, 0.06))
			_bb(IRON, at, b, Vector3(sz * (w * 0.5 - 0.02), sy, 0), Vector3(0.06, sh, w))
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
		n.add_to_group(CastleWorks.UG_GROUP, true)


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
	_chain_v(c.x + 5.0, c.y + 9.0, fy + hh, fy + 2.1)
	# the Vigil Knight's arena (the south end, past the fog gate at z -23.5): two pale green lights over the floor so he can be read
	_light(Vector3(c.x, fy + 4.6, c.y + d * 0.5 - 4.5), Color(0.78, 0.9, 0.84), 2.6, 13.0)
	_light(Vector3(c.x, fy + 4.6, c.y + d * 0.5 - 10.5), Color(0.85, 0.9, 0.84), 2.0, 12.0)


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
		# (A rock mound as high as the collider, the shards growing out of its top: the solid is drawn.)
		_frustum(_blackstone(), hp, 0.9, 0.72, 0.8, 9, Basis(), true)
		for k in 9:
			var a := TAU * k / 9.0
			_shard(hp + Vector3(0, 0.8, 0) + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.15, 0.4), 1.6)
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
		n.add_to_group(CastleWorks.UG_GROUP, true)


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


# ---- Keep look overhaul (2026-12): interiors ----------------------------------------------------------
# Helpers for the keep's four floors, the stairs and the roof walk. Everything is merged boxes (drawn through
# _box); collision is added only where the thing is solid and matches what is drawn. `_k_ok` is the quiet
# version of `_prop_ok` (it does not count a prop as left out): where it says no, the piece is drawn without collision.

var _kmats := {}


func _km(key: String) -> Material:
	if _kmats.has(key):
		return _kmats[key]
	var m := StandardMaterial3D.new()
	m.roughness = 0.92
	match key:
		"lime":
			m.albedo_texture = _k_tex(0)
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(0.5, 0.5, 0.5)
		"tile4":
			m.albedo_texture = _k_tex(1)
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(0.5, 0.5, 0.5)
			m.roughness = 0.6
		"wain":
			m.albedo_texture = _k_tex(2)
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(0.5, 0.5, 0.5)
		"lead":
			m.albedo_texture = _k_tex(3)
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(0.5, 0.5, 0.5)
			m.roughness = 0.7
			m.metallic = 0.25
		"worn":
			m.albedo_color = Color(0.05, 0.035, 0.025, 0.5)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		"soot":
			m.albedo_color = Color(0.02, 0.02, 0.02, 0.42)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		"straw":
			m.albedo_color = Color(0.5, 0.4, 0.2, 0.55)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		"pale":
			m.albedo_color = Color(0.94, 0.9, 0.78, 0.09)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		"parch":
			m.albedo_color = Color(0.8, 0.7, 0.48)
		"recess":
			m.albedo_color = Color(0.2, 0.15, 0.12)
		"arch":
			m.albedo_color = Color(0.5, 0.4, 0.3)
		"plaster":
			m.albedo_color = Color(0.83, 0.79, 0.68)
		"firebox":
			m.albedo_color = Color(0.045, 0.04, 0.037)   # sooted firebrick: near black
		"char":
			m.albedo_color = Color(0.09, 0.065, 0.05)   # charred logs
		"ink":
			m.albedo_color = Color(0.05, 0.04, 0.04)
		"wax":
			m.albedo_color = Color(0.88, 0.84, 0.7)
	_kmats[key] = m
	return m


func _k_hash(x: int, y: int) -> float:
	var n: int = (x * 374761393 + y * 668265263) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 1023) / 1023.0


## Painted textures, 256 px = 2 m, tiling (triplanar on merged meshes): 0 limewash with red ochre ashlar lines,
## 1 inlaid two-colour floor tiles, 2 oak panelling, 3 lead sheets with rolled seams.
func _k_tex(kind: int) -> ImageTexture:
	var sz := 256
	var img := Image.create(sz, sz, false, Image.FORMAT_RGB8)
	for y in sz:
		for x in sz:
			var u := float(x) / sz
			var v := float(y) / sz
			var nz := 0.5 + 0.28 * sin(u * TAU * 3.0 + sin(v * TAU * 2.0) * 1.7) * cos(v * TAU * 2.0 + sin(u * TAU * 4.0)) + 0.1 * sin((u * 7.0 + v * 5.0) * TAU)
			var gr := (_k_hash(x, y) - 0.5) * 0.06
			var col := Color.WHITE
			match kind:
				0:
					col = Color(0.88, 0.85, 0.75) * (0.88 + 0.16 * nz)
					var row := y / 64
					var xo := (x + (row % 2) * 64) % 128
					if y % 64 < 3 or xo < 3:
						col = Color(0.62, 0.29, 0.23) * (0.9 + 0.12 * nz)
				1:
					var tx := x % 64
					var ty := y % 64
					var odd := ((x / 64) + (y / 64)) % 2 == 1
					var cream := Color(0.86, 0.81, 0.68) * (0.92 + 0.1 * nz)
					var grey := Color(0.72, 0.68, 0.58) * (0.92 + 0.1 * nz)
					var red := Color(0.55, 0.22, 0.19) * (0.92 + 0.1 * nz)
					var d := absi(tx - 32) + absi(ty - 32)
					col = grey if odd else cream
					if d < 14 and not odd:
						col = red
					if d < 6 and odd:
						col = cream
					if tx < 2 or ty < 2:
						col = Color(0.36, 0.3, 0.24)
				2:
					var px := x % 64
					var py := y % 128
					col = Color(0.27, 0.17, 0.09) * (0.9 + 0.2 * nz + 0.08 * sin(float(x) * 0.7 + nz * 5.0))
					if px < 3 or py < 3:
						col = Color(0.11, 0.065, 0.04)
					elif px >= 10 and px < 54 and py >= 12 and py < 116:
						col = Color(0.32, 0.2, 0.11) * (0.92 + 0.14 * nz)
						if px < 13 or py < 15:
							col = Color(0.42, 0.28, 0.16)
						elif px >= 51 or py >= 113:
							col = Color(0.17, 0.1, 0.06)
				3:
					col = Color(0.43, 0.46, 0.5) * (0.82 + 0.3 * nz)
					if x % 128 < 5:
						col = Color(0.64, 0.66, 0.69)
						if x % 128 == 4:
							col = Color(0.25, 0.27, 0.3)
					if y % 128 < 2:
						col = Color(0.27, 0.29, 0.32)
			col = Color(clampf(col.r + gr, 0.0, 1.0), clampf(col.g + gr, 0.0, 1.0), clampf(col.b + gr, 0.0, 1.0))
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## The quiet `_prop_ok`: true when the rectangle keeps D.LANE_CLEAR from the walk lines.
func _k_ok(c: Vector2, half: Vector2) -> bool:
	for ln: Array in _lanes:
		for i in ln.size() - 1:
			var a: Vector2 = ln[i]
			var b: Vector2 = ln[i + 1]
			var n := maxi(1, int(a.distance_to(b) / 0.25))
			for s in n + 1:
				var p := a.lerp(b, float(s) / n)
				var q := Vector2(clampf(p.x, c.x - half.x, c.x + half.x), clampf(p.y, c.y - half.y, c.y + half.y))
				if p.distance_to(q) < D.LANE_CLEAR:
					return false
	return true


func _k_basis(n: Vector2) -> Basis:
	return Basis(Vector3.UP, atan2(n.x, n.y))


## A point in a wall's frame: on the wall at `p`, `u` along it (the frame's x), height `y`, `d` out of the wall.
func _k_at(p: Vector2, n: Vector2, u: float, y: float, d: float) -> Vector3:
	var b := _k_basis(n)
	return Vector3(p.x, y, p.y) + b.x * u + b.z * d


## A thin box between two points (square section `th`).
func _k_beam(mat: Material, a: Vector3, b: Vector3, th: float) -> void:
	var d := b - a
	var ln := d.length()
	if ln < 0.001:
		return
	var z := d / ln
	var up := Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT
	var x := up.cross(z).normalized()
	var y := z.cross(x)
	_box(mat, Transform3D(Basis(x, y, z), (a + b) * 0.5), Vector3(th, th, ln), false)


## A vertical slab standing on the line p0 to p1 (their y is the foot), `h` tall, `th` thick.
func _k_slab(mat: Material, p0: Vector3, p1: Vector3, h: float, th: float) -> void:
	var d := p1 - p0
	d.y = 0.0
	var ln := d.length()
	if ln < 0.001:
		return
	_box(mat, Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), (p0 + p1) * 0.5 + Vector3(0, h * 0.5, 0)), Vector3(th, h, ln), false)


## A flat strip on the floor between two points (worn track, straw), `y` the floor.
func _k_strip(mat: Material, a: Vector2, b: Vector2, w: float, y: float) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	_box(mat, Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3((a.x + b.x) * 0.5, y + 0.02, (a.y + b.y) * 0.5)), Vector3(w, 0.03, d.length() + w * 0.3), false)


## Cross joists over the beams: the ceiling reads as a timber frame.
func _k_joists(inner: Rect2, ceil_y: float) -> void:
	for k in 9:
		var x := lerpf(inner.position.x + 1.2, inner.end.x - 1.2, k / 8.0)
		_box(WOOD, Transform3D(Basis(), Vector3(x, ceil_y - 0.12, inner.get_center().y)), Vector3(0.26, 0.34, inner.size.y), false)


## A wall panel laid a few cm in front of a wall: `p` is on the wall, `n` points into the room, `w` wide.
func _k_panel(mat: Material, p: Vector2, n: Vector2, w: float, y0: float, y1: float, off: float) -> void:
	var b := _k_basis(n)
	var c := Vector3(p.x, (y0 + y1) * 0.5, p.y) + b.z * (0.015 + off)
	_box(mat, Transform3D(b, c), Vector3(w, y1 - y0, 0.03), false)


## A panel along one wall ("n", "s", "e", "w" of the room `inner`) from `a` to `b` (x for n/s, z for e/w).
func _k_wall_span(mat: Material, side: String, inner: Rect2, a: float, b: float, y0: float, y1: float, off: float) -> void:
	if b - a < 0.05 or y1 - y0 < 0.02:
		return
	var m := (a + b) * 0.5
	match side:
		"n":
			_k_panel(mat, Vector2(m, inner.position.y), Vector2(0, 1), b - a, y0, y1, off)
		"s":
			_k_panel(mat, Vector2(m, inner.end.y), Vector2(0, -1), b - a, y0, y1, off)
		"w":
			_k_panel(mat, Vector2(inner.position.x, m), Vector2(1, 0), b - a, y0, y1, off)
		"e":
			_k_panel(mat, Vector2(inner.end.x, m), Vector2(-1, 0), b - a, y0, y1, off)


## Panels round all four walls from y0 to y1, leaving the `gaps` ({side: [[a, b, top y], ...]}: nothing below `top y`).
func _k_wall_ring(mat: Material, inner: Rect2, y0: float, y1: float, gaps: Dictionary, off: float) -> void:
	for side: String in ["n", "s", "w", "e"]:
		var lo := inner.position.x if side == "n" or side == "s" else inner.position.y
		var hi := inner.end.x if side == "n" or side == "s" else inner.end.y
		var gl: Array = gaps.get(side, [])
		gl.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
		var cur := lo
		for g: Array in gl:
			_k_wall_span(mat, side, inner, cur, float(g[0]), y0, y1, off)
			_k_wall_span(mat, side, inner, float(g[0]), float(g[1]), maxf(y0, float(g[2])), y1, off)
			cur = float(g[1])
		_k_wall_span(mat, side, inner, cur, hi, y0, y1, off)


## A wall torch in an iron bracket with a soot streak above it (the flame and light are `_wall_torch`).
func _k_torch(at: Vector3, n: Vector2, lit: bool, soot := true, energy := 0.0, reach := 0.0) -> void:
	var b := _k_basis(n)
	var n3 := Vector3(n.x, 0, n.y)
	# An unlit bracket holds a cold, dark brand: no flame, no glow, no light.
	_box(IRON, Transform3D(b, at + n3 * 0.12), Vector3(0.08, 0.08, 0.26), false)
	_box(IRON, Transform3D(b, at + n3 * 0.26 + Vector3(0, 0.02, 0)), Vector3(0.18, 0.12, 0.18), false)
	_box(WOOD if lit else _km("ink"), Transform3D(Basis(), at + n3 * 0.26 + Vector3(0, 0.2, 0)), Vector3(0.07, 0.4, 0.07), false)
	if lit:
		_k_torch_fire(at + n3 * 0.26 + Vector3(0, 0.38, 0), 1.0)
		_k_halo(at + n3 * 0.26 + Vector3(0, 0.5, 0), 0.9)
		var low := at.y < 56.0   # floors 1-3 and their stairs: a wider, brighter pool (the Throne Hall keeps its own balance)
		_k_lamp(at + n3 * 0.7 + Vector3(0, 0.5, 0), K_TORCH, energy if energy > 0.0 else (3.0 if low else 2.3), reach if reach > 0.0 else (9.0 if low else 7.5), false, 0.2, 1.6 if low else 1.9)
	else:
		soot = false
	_box(IRON, Transform3D(b, at + n3 * 0.03 - Vector3(0, 0.1, 0)), Vector3(0.16, 0.5, 0.04), false)
	_box(IRON, Transform3D(b, at + n3 * 0.2 + Vector3(0, 0.34, 0)), Vector3(0.22, 0.05, 0.22), false)
	_k_beam(IRON, at + n3 * 0.05 - Vector3(0, 0.3, 0), at + n3 * 0.24 - Vector3(0, 0.04, 0), 0.05)
	if soot:
		_k_panel(_km("soot"), Vector2(at.x, at.z), n, 0.75, at.y + 0.9, at.y + 2.6, 0.02)
		_k_panel(_km("soot"), Vector2(at.x, at.z), n, 0.4, at.y + 2.6, at.y + 3.4, 0.02)


## A table on trestles; the collider is the whole top (so the drawn top never stands in a gap).
func _k_table(c: Vector2, fy: float, size: Vector2, h: float) -> void:
	_craft_table(c, fy, size, h, _prop_ok(c, size * 0.5), size.x * size.y > 4.0)


func _k_bench(c: Vector2, fy: float, long_x: bool, len_: float, collide: bool) -> void:
	var sz := Vector3(len_, 0.08, 0.36) if long_x else Vector3(0.36, 0.08, len_)
	_craft("bench", CRAFT.bench, [len_], Vector3(c.x, fy, c.y), CRAFT.turn(not long_x))
	if collide and _k_ok(c, Vector2(sz.x, sz.z) * 0.5):
		_collision_box(Transform3D(Basis(), Vector3(c.x, fy + 0.46, c.y)), sz)
		for sgn2: float in [-1.0, 1.0]:
			var o2 := (len_ * 0.5 - 0.25) * sgn2
			_collision_box(Transform3D(Basis(), Vector3(c.x + (o2 if long_x else 0.0), fy + 0.21, c.y + (0.0 if long_x else o2))), Vector3(0.08, 0.42, 0.3) if long_x else Vector3(0.3, 0.42, 0.08))


## A chair with a collider the size of the seat and back; it is left out only where it would stand in a lane.
func _k_chair(at: Vector3, n: Vector2, lord := false) -> void:
	_chair(at, n, lord)
	if _k_ok(Vector2(at.x, at.z), Vector2(0.27, 0.27)):
		var cb := Basis(Vector3.UP, atan2(n.x, n.y))
		_collision_box(Transform3D(Basis(), Vector3(at.x, at.y + 0.25, at.z)), Vector3(0.5, 0.5, 0.5))
		_collision_box(Transform3D(cb, Vector3(at.x, at.y + 0.95, at.z) - cb.z * 0.23), Vector3(0.5, 0.9, 0.07))


## A box bed: side boards, head and foot boards, a straw tick, linen and a blanket. Head at the +local z end
## (`head` > 0: +z for along_z, +x otherwise). The collider is the bed's outline, no more.
func _k_bed(c: Vector2, fy: float, along_z: bool, cover: Material, head: float, stripped := false) -> void:
	var yaw := 0.0 if along_z else PI * 0.5
	var b := Basis(Vector3.UP, yaw if head > 0.0 else yaw + PI)
	var o := Vector3(c.x, fy, c.y)
	var half := Vector2(0.5, 1.0) if along_z else Vector2(1.0, 0.5)
	_craft("bed", CRAFT.bed, [1.02, 2.02, 0.5, 1.15, 1.2, _variant(c.x, c.y, 2)], o, b.rotated(Vector3.UP, PI))
	_box(CANVAS, Transform3D(b, o + b * Vector3(0, 0.42, 0)), Vector3(0.84, 0.16, 1.82), false)
	if stripped:
		_box(CANVAS, Transform3D(b, o + b * Vector3(0, 0.56, -0.7)), Vector3(0.7, 0.14, 0.4), false)
	else:
		_box(CLOTH, Transform3D(b, o + b * Vector3(0, 0.52, 0.2)), Vector3(0.86, 0.05, 1.0), false)
		_box(cover, Transform3D(b, o + b * Vector3(0, 0.56, -0.38)), Vector3(0.9, 0.1, 1.15), false)
		_box(cover, Transform3D(b, o + b * Vector3(0, 0.35, -0.38)), Vector3(0.96, 0.3, 1.15), false)
		_box(CLOTH, Transform3D(b, o + b * Vector3(0, 0.6, 0.72)), Vector3(0.6, 0.13, 0.34), false)
	var ch := 0.5 if stripped else 0.6
	_collision_box(Transform3D(Basis(), o + Vector3(0, ch * 0.5, 0)), Vector3(half.x * 2.0, ch, half.y * 2.0))


## An iron brazier on a tripod; its colliders follow the drawn shape (the legs, then the wider bowl).
func _k_brazier(at: Vector3, lit: bool, energy: float, reach: float, shadow := false) -> void:
	if not _prop_ok(Vector2(at.x, at.z), Vector2(0.55, 0.55)):
		return
	_lathe(IRON, at, [Vector2(0.45, 0.0), Vector2(0.45, 0.05), Vector2(0.38, 0.09), Vector2(0.17, 0.15), Vector2(0.09, 0.24), Vector2(0.08, 0.46), Vector2(0.14, 0.51), Vector2(0.14, 0.59),
		Vector2(0.08, 0.64), Vector2(0.10, 0.76), Vector2(0.30, 0.85), Vector2(0.49, 0.96), Vector2(0.55, 1.10), Vector2(0.57, 1.15), Vector2(0.53, 1.16), Vector2(0.49, 1.08), Vector2(0.45, 1.02)], 28)
	_lathe(_gold(), at, [Vector2(0.14, 0.52), Vector2(0.17, 0.55), Vector2(0.14, 0.58)], 20)
	_lathe(_gold(), at, [Vector2(0.56, 1.10), Vector2(0.585, 1.125), Vector2(0.565, 1.15)], 28)
	_k_bowl_fire(at + Vector3(0, 1.0, 0))
	_collision_cylinder(at, 0.34, 0.86)
	_collision_cylinder(at + Vector3(0, 0.86, 0), 0.52, 0.28)
	_k_halo(at + Vector3(0, 1.5, 0), 1.9)
	if lit:
		_k_lamp(at + Vector3(0, 1.9, 0), K_BRAZIER, energy, reach, shadow, 0.16)


## A candelabra whose colliders are its foot and its stem (not a full-height drum).
func _k_candelabra(at: Vector3, height: float) -> void:
	_lathe(IRON, at, [Vector2(0.24, 0.0), Vector2(0.24, 0.04), Vector2(0.10, 0.09), Vector2(0.05, 0.16), Vector2(0.03, 0.3), Vector2(0.026, height * 0.5), Vector2(0.06, height * 0.5 + 0.03),
		Vector2(0.06, height * 0.5 + 0.08), Vector2(0.026, height * 0.5 + 0.11), Vector2(0.024, height - 0.12)], 14)
	_lathe(_gold(), at + Vector3(0, height * 0.5, 0), [Vector2(0.058, 0.035), Vector2(0.075, 0.055), Vector2(0.058, 0.075)], 14)
	_box(IRON, Transform3D(Basis(), at + Vector3(0, height - 0.12, 0)), Vector3(0.78, 0.035, 0.035), false)
	for k in 5:
		var c := at + Vector3(lerpf(-0.36, 0.36, k / 4.0), height - 0.11, 0)
		_lathe(_gold(), c, [Vector2(0.015, 0.0), Vector2(0.05, 0.02), Vector2(0.075, 0.05), Vector2(0.06, 0.045), Vector2(0.03, 0.035)], 12)   # a pan for the wax
		_candle(c + Vector3(0, 0.035, 0), 0.22)
	# Wax built up under it.
	_box(_km("wax"), Transform3D(Basis(Vector3.UP, 0.4), at + Vector3(0.1, 0.012, 0.05)), Vector3(0.5, 0.025, 0.4), false)
	if _k_ok(Vector2(at.x, at.z), Vector2(0.3, 0.3)):
		_collision_cylinder(at, 0.24, 0.12)
		_collision_box(Transform3D(Basis(), at + Vector3(0, height * 0.5, 0)), Vector3(0.1, height, 0.1))


func _k_sack(foot: Vector3, s: float, yaw: float, collide: bool) -> void:
	var b := Basis(Vector3.UP, yaw)
	_box(CANVAS, Transform3D(b, foot + Vector3(0, s * 0.3, 0)), Vector3(s * 0.8, s * 0.6, s * 0.6), false)
	_box(CANVAS, Transform3D(b, foot + Vector3(0, s * 0.68, 0)), Vector3(s * 0.5, s * 0.2, s * 0.4), false)
	_box(IRON, Transform3D(b, foot + Vector3(0, s * 0.6, 0)), Vector3(s * 0.52, s * 0.05, s * 0.42), false)
	if collide:
		_collision_box(Transform3D(b, foot + Vector3(0, s * 0.3, 0)), Vector3(s * 0.8, s * 0.6, s * 0.6))


## A log stack (firewood): rows of round-ish logs, drawn only.
func _k_logs(foot: Vector3, along_x: bool, len_: float, rows: int) -> void:
	for r in rows:
		var cnt := int(len_ / 0.22) - r
		for k in cnt:
			var o := (k - (cnt - 1) * 0.5) * 0.22
			var p := foot + Vector3(o if along_x else 0.0, 0.1 + r * 0.19, 0.0 if along_x else o)
			_box(WOOD if (k + r) % 2 == 0 else PLANK, Transform3D(Basis(), p), Vector3(0.2, 0.19, 0.5) if along_x else Vector3(0.5, 0.19, 0.2), false)


## A hanging on a wall: a rod, a cloth with a trim border, a diamond pattern and a fringe; drawn only (no collision).
## `p` is on the wall, `n` points into the room; `y0` the bottom, `y1` the top.
func _k_hanging(p: Vector2, n: Vector2, w: float, y0: float, y1: float, cloth: Material, trim: Material) -> void:
	var b := _k_basis(n)
	var ctr := Vector3(p.x, (y0 + y1) * 0.5, p.y)
	var hh := y1 - y0
	_box(WOOD, Transform3D(b, Vector3(p.x, y1 + 0.05, p.y) + b.z * 0.1), Vector3(w + 0.3, 0.08, 0.08), false)
	_box(cloth, Transform3D(b, ctr + b.z * 0.06), Vector3(w, hh, 0.04), false)
	_box(trim, Transform3D(b, ctr + Vector3(0, -hh * 0.5 + 0.12, 0) + b.z * 0.085), Vector3(w, 0.18, 0.03), false)
	_box(trim, Transform3D(b, ctr + Vector3(0, hh * 0.5 - 0.1, 0) + b.z * 0.085), Vector3(w, 0.12, 0.03), false)
	for sgn: float in [-1.0, 1.0]:
		_box(trim, Transform3D(b, ctr + b.x * sgn * (w * 0.5 - 0.08) + b.z * 0.085), Vector3(0.12, hh, 0.03), false)
	var rows := maxi(1, int((hh - 0.8) / 0.9))
	for r in rows:
		var yy := y1 - 0.7 - (float(r) + 0.5) * (hh - 1.0) / float(rows)
		_box(trim, Transform3D(b * Basis(Vector3.BACK, PI * 0.25), Vector3(p.x, yy, p.y) + b.z * 0.09), Vector3(0.42, 0.42, 0.025), false)
	for k in maxi(2, int(w / 0.16)):
		var u := ((float(k) + 0.5) / maxf(2.0, floorf(w / 0.16)) - 0.5) * (w - 0.1)
		_box(trim, Transform3D(b, Vector3(p.x, y0 - 0.06, p.y) + b.x * u + b.z * 0.07), Vector3(0.04, 0.14, 0.03), false)


## A wall shelf: two planks on brackets with crocks, jars, bowls and a few books; drawn only. `y` the lower plank.
func _k_shelf(p: Vector2, n: Vector2, y: float, w: float) -> void:
	var b := _k_basis(n)
	for r in 2:
		var yy := y + r * 0.75
		_craft("shelf", CRAFT.shelf, [w], Vector3(p.x, yy + 0.03, p.y), b)
		var cnt := int(w / 0.34)
		for k in cnt:
			var u := (float(k) + 0.5 - cnt * 0.5) * (w / cnt)
			var foot := Vector3(p.x, yy + 0.03, p.y) + b.x * u + b.z * 0.18
			match (k + r) % 4:
				0:
					_cylinder(CANVAS, foot, 0.09, 0.2 + 0.06 * (k % 2), 7, false)
				1:
					_cylinder(WOOD, foot, 0.11, 0.14, 7, false)
				2:
					_box([RED, CLOTH, IRON][k % 3], Transform3D(b, foot + Vector3(0, 0.12, 0)), Vector3(0.14, 0.24, 0.2), false)
				3:
					_cylinder(IRON, foot, 0.07, 0.27, 6, false)


## A standing iron torch stand (a tripod foot, a pole, a cup) with its flame drawn but no light: a furniture piece the
## lighting step can light. Skipped where it would stand in a lane; a small collider on the pole.
func _k_torch_stand(at: Vector3, fy_cup := 1.75) -> void:
	if not _k_ok(Vector2(at.x, at.z), Vector2(0.4, 0.4)):
		return
	_cylinder(IRON, at, 0.32, 0.08, 8, false)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		_k_beam(IRON, at + Vector3(cos(a) * 0.3, 0.05, sin(a) * 0.3), at + Vector3(0, 0.7, 0), 0.05)
	_box(IRON, Transform3D(Basis(), at + Vector3(0, fy_cup * 0.5, 0)), Vector3(0.07, fy_cup, 0.07), false)
	_cylinder(IRON, at + Vector3(0, fy_cup - 0.05, 0), 0.17, 0.2, 8, false)
	_cylinder(_gold(), at + Vector3(0, fy_cup + 0.1, 0), 0.19, 0.05, 8, false)
	_cylinder(_k_emb, at + Vector3(0, fy_cup + 0.12, 0), 0.14, 0.04, 8, false)
	_k_torch_fire(at + Vector3(0, fy_cup + 0.14, 0), 1.2)
	_k_halo(at + Vector3(0, fy_cup + 0.4, 0), 1.2)
	_k_lamp(at + Vector3(0, fy_cup + 0.65, 0), K_TORCH, 3.0, 10.0, false, 0.22, 1.6)   # the stand's own fire: a pool on the floor and the wall behind it
	_collision_cylinder(at, 0.22, fy_cup + 0.2)


## A splayed arrow loop on a wall, drawn: a dark slit, widening cheeks, a stepped sill and a lintel.
func _k_loop(p: Vector2, n: Vector2, y: float) -> void:
	var b := _k_basis(n)
	var base := Vector3(p.x, y, p.y)
	_k_panel(_km("recess"), p, n, 0.18, y + 0.15, y + 1.9, 0.0)
	for sgn: float in [-1.0, 1.0]:
		_k_slab(STONE, base + b.x * sgn * 0.12 + b.z * 0.03, base + b.x * sgn * 0.62 + b.z * 0.42, 2.1, 0.07)
		_k_slab(DARK_STONE, base + b.x * sgn * 0.66 + b.z * 0.42, base + b.x * sgn * 0.66 + b.z * 0.2, 2.2, 0.1)
	_box(STONE, Transform3D(b, base + Vector3(0, 2.18, 0) + b.z * 0.22), Vector3(1.5, 0.22, 0.46), false)
	_box(STONE, Transform3D(b, base + Vector3(0, -0.06, 0) + b.z * 0.2), Vector3(1.3, 0.12, 0.4), false)
	_box(DARK_STONE, Transform3D(b, base + Vector3(0, 0.06, 0) + b.z * 0.1), Vector3(0.9, 0.12, 0.2), false)


## A hooded fireplace on a wall: jambs, corbelled hood stepping in to a chimney breast to the ceiling, a hearth,
## logs and a fire. `p` is on the wall at the middle of the opening, `n` points into the room.
func _k_fireplace(p: Vector2, n: Vector2, fy: float, top_y: float, fs := 1.0) -> void:
	var b := _k_basis(n)
	var o := Vector3(p.x, fy, p.y)
	for sgn: float in [-1.0, 1.0]:
		_box(STONE, Transform3D(b, o + b * Vector3(sgn * 1.3, 1.15, 0.36)), Vector3(0.4, 2.3, 0.72), true)
		_box(DARK_STONE, Transform3D(b, o + b * Vector3(sgn * 1.3, 0.1, 0.42)), Vector3(0.5, 0.2, 0.86), false)
	_box(DARK_STONE, Transform3D(b, o + b * Vector3(0, 0.1, 0.0)), Vector3(2.2, 0.2, 0.05), false)
	# The firebox: back, cheeks, roof and floor of near-black sooted firebrick (the opening is a dark mouth, not a lit panel),
	# an iron fire-back, a pair of firedogs with a cross bar, charred logs, an ember bed and crossed flames.
	var fb := _km("firebox")
	_box(fb, Transform3D(b, o + b * Vector3(0, 1.1, 0.04)), Vector3(2.2, 2.2, 0.05), false)
	for sgn: float in [-1.0, 1.0]:
		_box(fb, Transform3D(b, o + b * Vector3(sgn * 1.07, 1.1, 0.42)), Vector3(0.06, 2.2, 0.76), false)
	_box(fb, Transform3D(b, o + b * Vector3(0, 2.2, 0.42)), Vector3(2.2, 0.06, 0.76), false)
	_box(fb, Transform3D(b, o + b * Vector3(0, 0.07, 0.42)), Vector3(2.15, 0.05, 0.76), false)
	_box(DARK_STONE, Transform3D(b, o + b * Vector3(0, 0.025, 0.7)), Vector3(3.8, 0.05, 1.5), false)
	_box(IRON, Transform3D(b, o + b * Vector3(0, 0.75, 0.08)), Vector3(1.5, 1.2, 0.04), false)
	for sgn: float in [-1.0, 1.0]:
		_box(IRON, Transform3D(b, o + b * Vector3(sgn * 0.62, 0.17, 0.4)), Vector3(0.07, 0.08, 0.7), false)
		_box(IRON, Transform3D(b, o + b * Vector3(sgn * 0.62, 0.42, 0.72)), Vector3(0.08, 0.55, 0.08), false)
		_box(IRON, Transform3D(b, o + b * Vector3(sgn * 0.62, 0.73, 0.72)), Vector3(0.15, 0.12, 0.15), false)
	_box(IRON, Transform3D(b, o + b * Vector3(0, 0.2, 0.7)), Vector3(1.3, 0.05, 0.05), false)
	_k_log_fire(o + b * Vector3(0, 0.1, 0.42), b, 1.75, 1.05 * fs, 0.66)
	# The mantel course, then the hood narrowing to the breast.
	_box(DARK_STONE, Transform3D(b, o + b * Vector3(0, 2.35, 0.42)), Vector3(3.5, 0.22, 0.86), false)
	_box(STONE, Transform3D(b, o + b * Vector3(0, 2.7, 0.38)), Vector3(3.2, 0.5, 0.76), false)
	_box(STONE, Transform3D(b, o + b * Vector3(0, 3.35, 0.3)), Vector3(2.7, 0.8, 0.6), false)
	_box(DARK_STONE, Transform3D(b, o + b * Vector3(0, 3.82, 0.34)), Vector3(2.3, 0.16, 0.68), false)
	_box(STONE, Transform3D(b, o + b * Vector3(0, (3.9 + top_y - fy) * 0.5, 0.22)), Vector3(1.8, top_y - fy - 3.9, 0.44), false)
	for sgn: float in [-1.0, 1.0]:
		_box(DARK_STONE, Transform3D(b, o + b * Vector3(sgn * 1.6, 2.12, 0.38)), Vector3(0.3, 0.3, 0.6), false)   # corbels
	# Soot above the opening: dark streaks up the hood and the breast, and a black lip under the mantel.
	_box(_km("soot"), Transform3D(b, o + b * Vector3(0, 2.26, 0.5)), Vector3(2.7, 0.04, 0.85), false)
	_box(_km("soot"), Transform3D(b, o + b * Vector3(0, 2.7, 0.765)), Vector3(2.9, 0.42, 0.03), false)
	_box(_km("soot"), Transform3D(b, o + b * Vector3(0, 3.35, 0.605)), Vector3(2.3, 0.7, 0.03), false)
	_box(_km("soot"), Transform3D(b, o + b * Vector3(0, minf(5.6, (3.9 + top_y - fy) * 0.5), 0.445)), Vector3(1.5, minf(3.4, top_y - fy - 3.9), 0.03), false)


## A shallow blind arch on a wall (jambs, stepped round head, a dark recess), drawn only.
func _k_blind_arch(p: Vector2, n: Vector2, w: float, y0: float, h: float) -> void:
	var b := _k_basis(n)
	var o := Vector3(p.x, y0, p.y)
	_box(_km("arch"), Transform3D(b, o + b * Vector3(0, h * 0.5 - 0.3, 0.05)), Vector3(w - 0.4, h - 0.6, 0.06), false)
	for sgn: float in [-1.0, 1.0]:
		_box(_km("plaster"), Transform3D(b, o + b * Vector3(sgn * (w * 0.5 - 0.1), (h - 0.6) * 0.5, 0.12)), Vector3(0.22, h - 0.6, 0.24), false)
	for k in 4:
		var ww := (w - 0.1) * float([1.0, 0.92, 0.72, 0.4][k])
		var yy := h - 0.6 + 0.16 + 0.28 * k
		_box(_km("plaster"), Transform3D(b, o + b * Vector3(0, yy, 0.12)), Vector3(ww, 0.3, 0.24), false)
		if k < 3:
			_box(_km("arch"), Transform3D(b, o + b * Vector3(0, yy, 0.25)), Vector3(ww - 0.5, 0.3, 0.04), false)
	_box(DARK_STONE, Transform3D(b, o + b * Vector3(0, -0.02, 0.1)), Vector3(w, 0.1, 0.2), false)


## Stone reveals round a tall stained window: jambs, a sill, a pointed head of two leaning stones.
func _k_window_frame(c: Vector3, n: Vector2, w: float, h: float) -> void:
	var b := _k_basis(n)
	var f := b.z
	for sgn: float in [-1.0, 1.0]:
		_box(STONE, Transform3D(b, c + b.x * sgn * (w * 0.5 + 0.2) + f * 0.12), Vector3(0.4, h + 0.3, 0.26), false)
		_box(DARK_STONE, Transform3D(b, c + b.x * sgn * (w * 0.5 + 0.42) + f * 0.1), Vector3(0.06, h + 0.3, 0.34), false)
		var a0 := c + b.x * sgn * (w * 0.5 + 0.2) + Vector3(0, h * 0.5 - 0.05, 0) + f * 0.12
		var a1 := c + Vector3(0, h * 0.5 + 1.9, 0) + f * 0.12
		_k_beam(STONE, a0, a1, 0.36)
	_box(STONE, Transform3D(b, c - Vector3(0, h * 0.5 + 0.15, 0) + f * 0.2), Vector3(w + 1.0, 0.24, 0.5), false)
	_box(DARK_STONE, Transform3D(b, c - Vector3(0, h * 0.5 + 0.34, 0) + f * 0.2), Vector3(w + 1.1, 0.14, 0.56), false)
	_box(_gold(), Transform3D(b, c + Vector3(0, h * 0.5 + 1.95, 0) + f * 0.2), Vector3(0.22, 0.22, 0.2), false)


## Worn treads on a straight stair (drawn on the step tops; the stair's collision is untouched).
func _k_stair_wear(a: Vector3, bb: Vector3, width: float) -> void:
	var flat := Vector2(bb.x - a.x, bb.z - a.z)
	var run := flat.length()
	var rise := bb.y - a.y
	var dir := flat / run
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
	var steps := maxi(2, int(absf(rise) / 0.28))
	var tread := run / steps
	for i in steps:
		var c := Vector2(a.x, a.z) + dir * (tread * (i + 0.5))
		var y := a.y + rise * (i + 1) / steps
		_box(_km("worn"), Transform3D(basis, Vector3(c.x, y + 0.012, c.y)), Vector3(width * 0.5, 0.025, tread * 0.7), false)
		if i % 3 == 1:
			_box(_km("pale"), Transform3D(basis, Vector3(c.x, y + 0.016, c.y + 0.0)), Vector3(width * 0.3, 0.025, tread * 0.3), false)


## The Spire Stair's wall furniture: slit loops every half turn, iron staples and a rope handrail, roll mouldings
## on the newel, a few feathers by the top. All drawn.
func _k_spire_stair(tc: Vector2, sp: Dictionary) -> void:
	var turns: float = sp.turns
	var rise: float = float(sp.to) - float(sp.from)
	var dirn := float(sp.get("turn", 1))
	var phi0 := deg_to_rad(float(sp.get("phi0", 0.0)))
	var r: float = float(sp.bore) - 0.1
	var prev := Vector3.ZERO
	var have := false
	var t := 0.1
	while t < turns - 0.16:
		var phi := phi0 + dirn * t * TAU
		var y: float = float(sp.from) + rise * t / turns
		var pt := Vector3(tc.x + cos(phi) * r, y + 1.05, tc.y + sin(phi) * r)
		if have:
			_k_beam(CANVAS, prev, pt, 0.05)
		prev = pt
		have = true
		var q := roundi(t * 8.0)
		if absf(t * 8.0 - q) < 0.16 and q % 2 == 0:
			_box(IRON, Transform3D(Basis(Vector3.UP, atan2(-cos(phi), -sin(phi))), pt + Vector3(cos(phi), 0, sin(phi)) * 0.03), Vector3(0.1, 0.16, 0.08), false)
		t += 0.05
	# Slit loops half a turn apart (dark slits with pale surrounds, flat on the curved wall).
	t = 0.3
	while t < turns - 0.3:
		var phi2 := phi0 + dirn * t * TAU
		var y2: float = float(sp.from) + rise * t / turns
		var wall := Vector2(tc.x + cos(phi2) * (float(sp.bore) - 0.02), tc.y + sin(phi2) * (float(sp.bore) - 0.02))
		var nrm := Vector2(-cos(phi2), -sin(phi2))
		_k_panel(_km("recess"), wall, nrm, 0.16, y2 + 1.7, y2 + 3.3, 0.0)
		_k_panel(STONE, wall, nrm, 0.5, y2 + 1.6, y2 + 3.4, -0.012)
		t += 0.5
	# Roll mouldings on the newel, three per turn of the stair's height band.
	var ry: float = float(sp.from) + 0.1
	while ry < float(sp.to):
		_cylinder(DARK_STONE, Vector3(tc.x, ry, tc.y), float(sp.post) + 0.1, 0.14, 12, false)
		ry += 3.5
	# Jackdaw droppings and feathers near the top steps.
	for k in 7:
		var phi3 := phi0 + dirn * (turns - 0.42 + k * 0.05) * TAU
		var y3: float = float(sp.from) + rise * (turns - 0.42 + k * 0.05) / turns
		_box(_km("wax"), Transform3D(Basis(Vector3.UP, k * 1.3), Vector3(tc.x + cos(phi3) * (r - 0.4 - 0.15 * (k % 3)), y3 + 0.02, tc.y + sin(phi3) * (r - 0.4 - 0.15 * (k % 3)))), Vector3(0.14, 0.012, 0.09), false)


## The well head: a stone kerb, a dark mouth, two posts with a windlass and a little roof, a bucket on the rim.
func _k_well(c: Vector2, fy: float) -> void:
	var foot := Vector3(c.x, fy, c.y)
	_cylinder(DARK_STONE, foot, 0.86, 0.14, 14, false)
	_cylinder(STONE, foot, 0.78, 0.9, 14, true)
	_cylinder(_km("ink"), foot + Vector3(0, 0.9, 0), 0.5, 0.02, 14, false)
	_cylinder(DARK_STONE, foot + Vector3(0, 0.88, 0), 0.62, 0.04, 14, false)
	for sx: float in [-1.0, 1.0]:
		_box(WOOD, Transform3D(Basis(), foot + Vector3(sx * 0.7, 1.7, 0)), Vector3(0.16, 1.6, 0.16), false)
	_box(WOOD, Transform3D(Basis(), foot + Vector3(0, 1.9, 0)), Vector3(1.6, 0.2, 0.2), false)
	_box(IRON, Transform3D(Basis(), foot + Vector3(1.0, 1.9, 0)), Vector3(0.4, 0.07, 0.07), false)
	_box(IRON, Transform3D(Basis(), foot + Vector3(1.2, 1.65, 0)), Vector3(0.07, 0.5, 0.07), false)
	for sg: float in [-1.0, 1.0]:
		_k_beam(WOOD, foot + Vector3(sg * 0.85, 2.5, 0), foot + Vector3(0, 3.0, 0), 0.12)
	_box(WOOD, Transform3D(Basis(), foot + Vector3(0, 2.6, 0)), Vector3(0.12, 0.7, 0.12), false)
	_box(CANVAS, Transform3D(Basis(), foot + Vector3(0, 1.4, 0)), Vector3(0.03, 1.0, 0.03), false)
	_cylinder(WOOD, foot + Vector3(0, 0.78, 0), 0.16, 0.24, 8, false)
	_cylinder(WOOD, foot + Vector3(0.62, 0.9, 0.25), 0.15, 0.22, 8, false)


## The clerk's desk: two pedestals and a sloped writing top, an ink horn, a seal press, notices; a stool.
func _k_desk(c: Vector2, fy: float) -> void:
	for sx: float in [-0.55, 0.55]:
		_box(WOOD, Transform3D(Basis(), Vector3(c.x + sx, fy + 0.5, c.y)), Vector3(0.55, 1.0, 0.72), false)
		_box(IRON, Transform3D(Basis(), Vector3(c.x + sx, fy + 0.55, c.y + 0.37)), Vector3(0.08, 0.1, 0.02), false)
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.48, c.y + 0.0)), Vector3(0.62, 0.96, 0.7), false)
	_box(WOOD, Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(c.x, fy + 1.14, c.y)), Vector3(1.72, 0.07, 0.95), false)
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.95, c.y - 0.1)), Vector3(0.5, 0.1, 0.5), false)
	_box(_km("ink"), Transform3D(Basis(), Vector3(c.x + 0.55, fy + 1.24, c.y + 0.05)), Vector3(0.08, 0.1, 0.08), false)
	_k_beam(CLOTH, Vector3(c.x + 0.55, fy + 1.3, c.y + 0.05), Vector3(c.x + 0.7, fy + 1.55, c.y - 0.1), 0.02)
	_box(IRON, Transform3D(Basis(), Vector3(c.x - 0.2, fy + 1.24, c.y + 0.2)), Vector3(0.14, 0.14, 0.14), false)
	_box(RED, Transform3D(Basis(), Vector3(c.x - 0.2, fy + 1.15, c.y + 0.2)), Vector3(0.1, 0.03, 0.1), false)
	for k in 3:
		_box(CLOTH, Transform3D(Basis(Vector3.UP, 0.15 * k) * Basis(Vector3.RIGHT, 0.4), Vector3(c.x - 0.6, fy + 1.22 + k * 0.035, c.y + 0.15)), Vector3(0.4, 0.03, 0.3), false)
	_cylinder(WOOD, Vector3(c.x, fy, c.y + 1.2), 0.22, 0.5, 8, false)
	if _prop_ok(c, Vector2(0.9, 0.5)):
		_collision_box(Transform3D(Basis(), Vector3(c.x, fy + 0.55, c.y)), Vector3(1.65, 1.1, 0.75))


func _k_lectern(c: Vector2, fy: float) -> void:
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.6, c.y)), Vector3(0.42, 1.2, 0.42), false)
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 0.08, c.y)), Vector3(0.6, 0.16, 0.6), false)
	_box(WOOD, Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(c.x, fy + 1.3, c.y)), Vector3(0.75, 0.06, 0.6), false)
	_box(RED, Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(c.x, fy + 1.37, c.y + 0.02)), Vector3(0.58, 0.1, 0.42), false)
	_box(_gold(), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(c.x, fy + 1.4, c.y + 0.22)), Vector3(0.14, 0.05, 0.03), false)
	if _prop_ok(c, Vector2(0.3, 0.3)):
		_collision_box(Transform3D(Basis(), Vector3(c.x, fy + 0.65, c.y)), Vector3(0.6, 1.3, 0.6))


## A pigeonhole rack for scrolls on a wall (faces -z, standing at the south wall).
func _k_pigeonholes(c: Vector2, fy: float) -> void:
	_box(WOOD, Transform3D(Basis(), Vector3(c.x, fy + 1.2, c.y)), Vector3(2.2, 2.4, 0.4), false)
	for r in 4:
		for k in 4:
			var px := c.x + (k - 1.5) * 0.52
			var py := fy + 0.45 + r * 0.55
			_box(_km("recess"), Transform3D(Basis(), Vector3(px, py, c.y - 0.19)), Vector3(0.44, 0.45, 0.04), false)
			if (r + k) % 2 == 0:
				_box(CANVAS, Transform3D(Basis(), Vector3(px, py - 0.08, c.y - 0.22)), Vector3(0.36, 0.14, 0.05), false)
				_box(RED, Transform3D(Basis(), Vector3(px + 0.14, py - 0.08, c.y - 0.25)), Vector3(0.05, 0.05, 0.02), false)
	if _prop_ok(c, Vector2(1.1, 0.2)):
		_collision_box(Transform3D(Basis(), Vector3(c.x, fy + 1.2, c.y)), Vector3(2.2, 2.4, 0.4))


## A painted cloth map hung on a wall: a coast, a river, red markers clustered round the Tithelands.
func _k_map(p: Vector2, fy: float) -> void:
	var n := Vector2(1, 0)
	_k_panel(PLANK, p, n, 4.3, fy + 3.2, fy + 6.35, 0.012)
	_k_panel(_km("parch"), p, n, 3.9, fy + 3.35, fy + 6.2, 0.03)
	_k_panel(RED, p, n, 3.9, fy + 6.1, fy + 6.2, 0.04)
	_k_panel(RED, p, n, 3.9, fy + 3.35, fy + 3.45, 0.04)
	var coast := [Vector2(-1.7, 3.8), Vector2(-1.3, 4.5), Vector2(-0.95, 5.1), Vector2(-0.3, 5.45), Vector2(0.3, 5.1), Vector2(0.6, 4.55), Vector2(1.1, 4.3), Vector2(1.7, 4.9)]
	for k in coast.size() - 1:
		var a: Vector2 = coast[k]
		var b: Vector2 = coast[k + 1]
		_k_beam(_km("ink"), _k_at(p, n, a.x, fy + a.y, 0.06), _k_at(p, n, b.x, fy + b.y, 0.06), 0.035)
	var river := [Vector2(-0.3, 5.4), Vector2(-0.2, 4.7), Vector2(0.2, 4.2), Vector2(0.05, 3.6)]
	for k in river.size() - 1:
		var a2: Vector2 = river[k]
		var b2: Vector2 = river[k + 1]
		_k_beam(IRON, _k_at(p, n, a2.x, fy + a2.y, 0.06), _k_at(p, n, b2.x, fy + b2.y, 0.06), 0.03)
	var marks := [Vector2(-0.3, 4.4), Vector2(0.0, 4.55), Vector2(0.25, 4.25), Vector2(-0.05, 4.1), Vector2(0.45, 4.7), Vector2(-0.5, 4.1), Vector2(0.7, 4.0)]
	for k in marks.size():
		var m: Vector2 = marks[k]
		_box(RED if k % 3 != 2 else IRON, Transform3D(_k_basis(n), _k_at(p, n, m.x, fy + m.y, 0.07)), Vector3(0.1, 0.1, 0.05), false)
	_box(WOOD, Transform3D(_k_basis(n), _k_at(p, n, 0.0, fy + 6.4, 0.04)), Vector3(4.4, 0.1, 0.1), false)
	for sgn: float in [-1.0, 1.0]:
		_box(_gold(), Transform3D(_k_basis(n), _k_at(p, n, sgn * 2.2, fy + 6.4, 0.04)), Vector3(0.14, 0.14, 0.14), false)


## A tall pointed window of stained glass in the Order's colours only (red, gold, ivory, grey: no blue, no green),
## gold mullions and an ivory cross pattee, flush on a wall; `c` is the centre, `n` points into the room.
func _k_stained_window(c: Vector3, n: Vector2, w: float, h: float, variant: int) -> void:
	var b := Basis(Vector3.UP, atan2(n.x, n.y))
	var f := b.z
	var cols := [D.GLASS_RED, D.GLASS_GOLD, Color(0.88, 0.83, 0.66), Color(0.52, 0.54, 0.56)]
	_box(DARK_STONE, Transform3D(b, c), Vector3(w + 0.5, h + 0.5, 0.08), false)
	for i in 3:
		var col: Color = cols[(i * 2 + variant) % 4] if i != 1 else cols[(variant + 1) % 2]
		_box(_k_glass(col), Transform3D(b, c + b.x * (i - 1) * (w / 3.0) + f * 0.03), Vector3(w / 3.0 - 0.06, h, 0.05), false)
	for k in 3:
		var tw: float = w * float([0.8, 0.5, 0.22][k])
		_box(_k_glass(cols[(variant + k) % 4]),Transform3D(b, c + Vector3(0, h * 0.5 + 0.3 + k * 0.52, 0) + f * 0.03), Vector3(tw, 0.5, 0.05), false)
	for k in 2:
		_box(_gold(), Transform3D(b, c + b.x * (k - 0.5) * (w / 1.5) + f * 0.06), Vector3(0.07, h, 0.05), false)
	for k in 3:
		_box(_gold(), Transform3D(b, c + Vector3(0, (k - 1) * h * 0.3, 0) + f * 0.06), Vector3(w, 0.07, 0.05), false)
	_pattee(Transform3D(b, c + Vector3(0, h * 0.12, 0) + f * 0.075), w * 0.9, CLOTH)


## Round-2 furnishing of K1: things grouped against walls and piers (racks, hangings, shelves, barrels, standing torch
## stands whose flames are drawn but unlit); the middle of the floor and every lane stay clear.
func _k_furnish_k1(inner: Rect2, fy: float) -> void:
	var x0 := inner.position.x
	var z0 := inner.position.y
	var z1 := inner.end.y
	for z: float in [-87.8, -85.6, -83.4]:
		_weapon_rack(Vector2(x0 + 0.5, z), fy, true)
	_k_hanging(Vector2(x0, -85.6), Vector2(1, 0), 2.8, fy + 3.0, fy + 6.0, RED, _gold())   # below the stair torch at y 32.1
	_k_hanging(Vector2(x0, -80.6), Vector2(1, 0), 1.6, fy + 4.9, fy + 8.1, _km("ink"), RED)
	_barrel(Vector3(x0 + 0.7, fy, -77.7))
	_barrel(Vector3(x0 + 0.7, fy, -78.9))
	_k_torch_stand(Vector3(x0 + 0.8, fy, -81.2))   # lightable: K1 west wall
	_k_torch_stand(Vector3(-6.4, fy, z0 + 1.2))   # lightable: K1 north wall, by the pallets
	_k_shelf(Vector2(9.0, z1), Vector2(0, -1), fy + 1.4, 2.2)
	_k_shelf(Vector2(-2.6, z1), Vector2(0, -1), fy + 1.6, 1.5)
	_k_shelf(Vector2(8.0, z0), Vector2(0, 1), fy + 3.4, 2.0)
	_k_hanging(Vector2(-8.0, z0), Vector2(0, 1), 2.0, fy + 4.2, fy + 8.0, RED, _gold())


func _k_furnish_k2(inner: Rect2, fy: float) -> void:
	var x0 := inner.position.x
	var x1 := inner.end.x
	var z0 := inner.position.y
	_bookcase(Vector2(-9.9, z0 + 0.3), fy, Vector2(0, 1), 2.2)
	_k_hanging(Vector2(x1, -85.5), Vector2(-1, 0), 3.2, fy + 2.0, fy + 5.0, RED, _gold())
	_k_hanging(Vector2(10.0, z0), Vector2(0, 1), 1.4, fy + 1.9, fy + 4.9, CANVAS, RED)
	_barrel(Vector3(10.5, fy, -94.7))
	_barrel(Vector3(9.5, fy, -95.0))
	_crate(Vector3(10.6, fy, -93.3), 0.8)
	_k_sack(Vector3(9.2, fy, -94.1), 0.8, 0.4, false)
	_k_torch_stand(Vector3(x0 + 0.8, fy, -90.6))   # lightable: K2 west wall by the garderobe
	_k_torch_stand(Vector3(x1 - 0.8, fy, -80.2))   # lightable: K2 east wall
	_k_shelf(Vector2(x0, -89.6), Vector2(1, 0), fy + 1.6, 1.6)
	_k_torch_stand(Vector3(-0.2, fy, z0 + 1.0))   # lightable: K2 north wall between the hearth and the stands (skipped if in a lane)


func _k_furnish_k3(inner: Rect2, fy: float) -> void:
	var x0 := inner.position.x
	var x1 := inner.end.x
	var z0 := inner.position.y
	var z1 := inner.end.y
	for z: float in [-77.4, -79.2]:
		_bookcase(Vector2(x0 + 0.3, z), fy, Vector2(1, 0), 1.7)
	_k_shelf(Vector2(x0, -82.4), Vector2(1, 0), fy + 1.4, 1.5)
	_armour_stand(Vector2(x1 - 0.8, -92.0), fy, Vector2(-1, 0))
	_armour_stand(Vector2(x1 - 0.8, -94.4), fy, Vector2(-1, 0))
	_weapon_rack(Vector2(x1 - 0.5, -89.4), fy, true)
	_k_torch_stand(Vector3(x1 - 0.8, fy, -82.2))   # lightable: K3 east wall
	_k_torch_stand(Vector3(-5.0, fy, -93.8))   # lightable: K3 north side, behind the war table
	_k_hanging(Vector2(9.2, z1), Vector2(0, -1), 2.2, fy + 2.2, fy + 5.4, RED, _gold())
	_k_hanging(Vector2(-9.9, z1), Vector2(0, -1), 1.4, fy + 2.4, fy + 5.2, _km("ink"), RED)
	_k_hanging(Vector2(x0, -94.4), Vector2(1, 0), 1.6, fy + 2.4, fy + 5.4, RED, _gold())
	_k_table(Vector2(6.6, -93.3), fy, Vector2(1.8, 0.9), 0.85)
	_k_bench(Vector2(6.6, -94.2), fy, true, 1.6, true)
	_candle(Vector3(6.2, fy + 0.85, -93.3), 0.26)
	_box(_km("parch"), Transform3D(Basis(Vector3.UP, 0.2), Vector3(7.0, fy + 0.86, -93.3)), Vector3(0.5, 0.02, 0.35), false)


## The keep's three inner flights: worn, dished treads (drawn on the step tops; the stair collision is untouched)
## and an unlit torch in an iron bracket at the foot and at the head of each.
func _k_inner_stairs() -> void:
	for st: Array in L.STAIRS:
		if works._stair_opts(st).get("keep", false):
			_k_stair_wear(st[0], st[1], float(st[2]))
	var ts: Array = [
		[Vector3(-8.6, 27.2, -73.35), Vector2(0, -1)], [Vector3(-8.6, 38.2, -95.65), Vector2(0, 1)],
		[Vector3(8.6, 38.2, -95.65), Vector2(0, 1)], [Vector3(8.6, 49.2, -73.35), Vector2(0, -1)],
		[Vector3(-8.6, 49.2, -73.35), Vector2(0, -1)], [Vector3(-8.6, 60.2, -95.65), Vector2(0, 1)],
	]
	for i in ts.size():
		var t: Array = ts[i]
		_k_torch(t[0], t[1], true)   # a lit torch at the foot and at the head of every flight: a pool where you step on and where you arrive
	# Half way up each flight, on the outer wall, one more (the long climb is never a dark gap).
	for m: Array in [[-11.15, 24.0, 1.0], [11.15, 35.0, -1.0], [-11.15, 46.0, 1.0]]:
		_k_torch(Vector3(float(m[0]), float(m[1]) + 5.5 + 2.6, -84.75), Vector2(float(m[2]), 0), true)


# ---- Keep look overhaul (2026-12): light --------------------------------------------------------------
# Cold daylight only through the windows (pale emissive panes, narrow cool beams), warm pools round the fires
# (tighter falloff), dust shafts in the Throne Hall. All drawn: no collision, no shadows, nothing green.

var _k_dglass: StandardMaterial3D


func _k_day_glass() -> StandardMaterial3D:
	if _k_dglass == null:
		_k_dglass = StandardMaterial3D.new()
		var col := Color(0.64, 0.74, 0.90)
		_k_dglass.albedo_color = Color(0.2, 0.26, 0.38)   # dark blue glass: at night (emission dimmed) the pane reads dark blue, not white
		_k_dglass.resource_name = "KeepPane"
		_k_dglass.roughness = 0.3
		_k_dglass.emission_enabled = true
		_k_dglass.emission = col
		_k_dglass.emission_energy_multiplier = 1.1
	return _k_dglass


## The K4 stained glass: the keep's OWN material per colour (so the lighting artist can dim all of them with the day
## without touching the Great Hall's). Reached through the KeepDaylight node's meta "stained" (an Array of materials).
func _k_glass(col: Color) -> StandardMaterial3D:
	if not _k_sg.has(col):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.2
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = D.GLASS_ENERGY
		_k_sg[col] = m
	return _k_sg[col]


## An inside window with depth: the glass at the wall face in a wooden frame, a splayed reveal and a deep sill leaning
## into the room, and either iron bars (small windows) or leaded diamonds with a stone mullion (`leaded`).
## `c` is the centre of the pane on the wall, `n` points into the room, `rev` is the reveal's material.
func _k_inner_window(c: Vector3, n: Vector2, w: float, h: float, rev: Material, leaded: bool) -> void:
	var b := _k_basis(n)
	var f := b.z
	_box(DARK_STONE, Transform3D(b, c + f * 0.02), Vector3(w + 0.2, h + 0.2, 0.04), false)
	_box(_k_day_glass(), Transform3D(b, c + f * 0.05), Vector3(w, h, 0.03), false)
	var sp := 0.3
	var dp := 0.55
	var foot := Vector3(0, -h * 0.5 - 0.1, 0)
	for sgn: float in [-1.0, 1.0]:
		_k_slab(rev, c + b.x * sgn * (w * 0.5 + 0.1) + f * 0.03 + foot, c + b.x * sgn * (w * 0.5 + 0.1 + sp) + f * dp + foot, h + 0.2, 0.08)
	_box(rev, Transform3D(b, c + Vector3(0, h * 0.5 + 0.18, 0) + f * (dp * 0.5)), Vector3(w + 0.4 + sp * 2.0, 0.16, dp), false)
	_box(STONE, Transform3D(b, c + Vector3(0, -h * 0.5 - 0.18, 0) + f * ((dp + 0.15) * 0.5)), Vector3(w + 0.5 + sp * 2.0, 0.16, dp + 0.15), false)
	_box(DARK_STONE, Transform3D(b, c + Vector3(0, -h * 0.5 - 0.3, 0) + f * (dp + 0.15)), Vector3(w + 0.55 + sp * 2.0, 0.1, 0.06), false)
	# The wooden frame at the glass.
	_box(WOOD, Transform3D(b, c + Vector3(0, h * 0.5, 0) + f * 0.08), Vector3(w + 0.12, 0.07, 0.06), false)
	_box(WOOD, Transform3D(b, c + Vector3(0, -h * 0.5, 0) + f * 0.08), Vector3(w + 0.12, 0.07, 0.06), false)
	for sgn: float in [-1.0, 1.0]:
		_box(WOOD, Transform3D(b, c + b.x * sgn * w * 0.5 + f * 0.08), Vector3(0.07, h, 0.06), false)
	if not leaded:
		for k in maxi(2, int(w / 0.14)):
			var u := (float(k) + 0.5) / maxf(2.0, floorf(w / 0.14)) - 0.5
			_box(IRON, Transform3D(b, c + b.x * u * w + f * 0.2), Vector3(0.035, h + 0.2, 0.035), false)
		for t: float in [-0.2, 0.25]:
			_box(IRON, Transform3D(b, c + Vector3(0, t * h, 0) + f * 0.2), Vector3(w + 0.1, 0.035, 0.035), false)
		return
	_box(rev, Transform3D(b, c + f * 0.2), Vector3(0.14, h, 0.28), false)
	for t: float in [-0.28, 0.28]:
		_box(IRON, Transform3D(b, c + Vector3(0, t * h, 0) + f * 0.1), Vector3(w, 0.04, 0.04), false)
	var m := 1.6
	var step := 0.5
	for sgn: float in [-1.0, 1.0]:
		var cc := -(h * 0.5 + m * w * 0.5)
		while cc <= h * 0.5 + m * w * 0.5:
			var u1 := (-h * 0.5 - cc) / (sgn * m)
			var u2 := (h * 0.5 - cc) / (sgn * m)
			var lo := maxf(minf(u1, u2), -w * 0.5)
			var hi := minf(maxf(u1, u2), w * 0.5)
			if hi - lo > 0.03:
				_k_beam(IRON, c + b.x * lo + Vector3(0, sgn * m * lo + cc, 0) + f * 0.1, c + b.x * hi + Vector3(0, sgn * m * hi + cc, 0) + f * 0.1, 0.022)
			cc += step


## A narrow cool beam of daylight through a window or slit: a SpotLight3D from just inside the opening to a patch on the
## floor (the only way cool light enters a room). Faded with DayNight by keep_daylight.gd.
func _k_spot(parent: Node3D, from: Vector3, to: Vector3, angle: float, energy: float) -> void:
	var l := SpotLight3D.new()
	l.light_color = K_COOL
	l.light_energy = energy
	l.spot_angle = angle
	l.spot_angle_attenuation = 2.0
	l.spot_attenuation = 0.5
	l.spot_range = from.distance_to(to) * 1.3
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 34.0
	l.distance_fade_length = 10.0
	l.transform = Transform3D(Basis.looking_at(to - from, Vector3.UP), from)
	l.set_meta("e", energy)
	parent.add_child(l)
	_light_n += 1
	_k_nspots += 1


# ---- Keep lighting rework (2026-12): fire. Every warm light here is made by _k_lamp and drives one visible flame. ----

const K_TORCH := Color(1.0, 0.61, 0.31)     # about 2400 K: a little paler than real, or every stone in the keep turns the same orange
const K_HEARTH := Color(1.0, 0.50, 0.20)    # about 1900 K
const K_BRAZIER := Color(1.0, 0.58, 0.28)
const K_CANDLE := Color(1.0, 0.71, 0.43)    # about 2800 K
const K_COOL := Color(0.60, 0.73, 1.0)      # window daylight, grey-blue

var _k_flk: Node3D
var _k_flames: Array = []
var _k_fi := 0
var _k_halos: Array = []
var _k_glow: StandardMaterial3D
var _k_nspots := 0
var _k_emb: Material      # a bed of coals
var _k_emb2: Material     # the same, burning hotter
var _k_char: Material     # a log in the fire: glowing underneath
var _k_shader_mats := {}
var _k_sg := {}   # the K4 stained glass: one material per colour, the keep's own (the Great Hall's `_glass` set is separate)


## Starts the keep's fire: the flicker node (it drives every warm light made by _k_lamp) and three flame materials
## that the shared flame helpers hand out in turn, so the flames pulse out of step.
func _k_flicker_begin() -> void:
	_k_flk = Node3D.new()
	_k_flk.name = "KeepFlicker"
	_k_flk.set_script(load("res://game/world/keep_flicker.gd"))
	_k_flames.clear()
	_k_halos.clear()
	_k_nspots = 0
	for i in 3:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.6, 0.28, 0.06)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.46, 0.12)
		m.emission_energy_multiplier = 1.5 * (0.9 + 0.1 * i)
		_k_flames.append(m)
	_k_fi = 0
	# The coals (coals.gdshader breathes by itself, so keep_flicker leaves them alone).
	_k_emb = _k_shader("coals", {"heat": 1.1, "size": 0.034})
	_k_emb2 = _k_shader("coals", {"heat": 1.7, "size": 0.028})
	_k_char = _k_shader("coals", {"heat": 1.35, "under": 1.0, "size": 0.04})
	_k_sg.clear()
	_k_glow = StandardMaterial3D.new()
	_k_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_k_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_k_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_k_glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	_k_glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_k_glow.billboard_keep_scale = true
	_k_glow.albedo_texture = _k_halo_tex()
	_k_glow.albedo_color = Color(1.0, 0.46, 0.16, 0.2)
	_k_glow.proximity_fade_enabled = true   # no hard line where the glow meets a wall
	_k_glow.proximity_fade_distance = 0.5
	_k_glow.disable_receive_shadows = true


func _k_halo_tex() -> ImageTexture:
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2((x + 0.5) / n - 0.5, (y + 0.5) / n - 0.5).length() * 2.0
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 2.2)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


## A material made with one of the keep's own shaders (game/world/keep/), one for each set of values.
func _k_shader(which: String, values := {}) -> ShaderMaterial:
	var key := which + str(values)
	if not _k_shader_mats.has(key):
		var m := ShaderMaterial.new()
		m.resource_name = "keep_" + which
		m.shader = load("res://game/world/keep/%s.gdshader" % which)
		for k: String in values:
			m.set_shader_parameter(k, values[k])
		_k_shader_mats[key] = m
	return _k_shader_mats[key]


## A flame: one sheet that turns to the eye and burns by itself (game/world/keep/flame.gdshader). `at` is its foot, `h` its height, `w` its width
## at the belly; under 0.25 m it is a candle's still drop, above that it rolls and tears. (`yaw`, `planes` and `core` are from the old flames
## of crossed sheets: a `core` is now part of every flame.)
func _k_flame(at: Vector3, h: float, w: float, _yaw := 0.0, _planes := 3, core := false) -> void:
	if core:
		return
	var st := _st(_k_shader("flame"), at)
	for k: int in [0, 1, 2, 0, 2, 3]:
		var u := Vector2(float(k == 1 or k == 2), float(k > 1))
		st.set_normal(Vector3.UP)
		st.set_uv(u)
		st.set_uv2(Vector2(h, w))
		st.add_vertex(at + Vector3((u.x - 0.5) * w, u.y * h, 0))


## A torch head's fire: two flames rolling round each other, and a spark now and then. `at` is the top of the torch.
func _k_torch_fire(at: Vector3, s: float) -> void:
	_k_flame(at - Vector3(0, 0.05 * s, 0), 0.66 * s, 0.25 * s)
	_k_flame(at + Vector3(0.03 * s, -0.04 * s, 0.025 * s), 0.46 * s, 0.2 * s)
	_k_sparks(at + Vector3(0, 0.2 * s, 0), 1.1 * s, 4)


## The fire in a brazier bowl whose coals sit at `c` (the rim is a little above): heaped coals, flames, sparks.
func _k_bowl_fire(c: Vector3) -> void:
	_cylinder(_k_emb, c, 0.46, 0.09, 14, false)
	_k_coals(c + Vector3(0, 0.1, 0), Basis.IDENTITY, Vector2(0.74, 0.74), 0.13, 26, int(c.x * 7.0 + c.z), true)
	_k_flame(c + Vector3(0.0, 0.1, 0.0), 0.98, 0.44)
	_k_flame(c + Vector3(0.17, 0.1, -0.08), 0.66, 0.34)
	_k_flame(c + Vector3(-0.15, 0.1, 0.10), 0.72, 0.36)
	_k_flame(c + Vector3(0.02, 0.1, 0.19), 0.5, 0.3)
	_k_sparks(c + Vector3(0, 0.45, 0), 2.6, 14)


## Heaped coals: broken lumps, higher in the middle. `c` the centre of the bed's top, `b` how it lies, `size` x/z, `heap` its height.
func _k_coals(c: Vector3, b: Basis, size: Vector2, heap: float, count: int, seed_: int, round_ := false) -> void:
	for k in count:
		var u := _k_hash(seed_ + k * 7, 3 + k) * 2.0 - 1.0
		var v := _k_hash(seed_ + k * 3, 11 + k * 5) * 2.0 - 1.0
		if round_ and u * u + v * v > 0.92:
			u *= 0.6
			v *= 0.6
		var r := 0.045 + 0.04 * _k_hash(seed_ + k, 40 + k * 3)
		var o := c + b * Vector3(u * size.x * 0.5, heap * (1.0 - (u * u + v * v) * 0.5) * 0.8, v * size.y * 0.5)
		var mat := _k_emb2 if k % 3 == 0 else _k_emb
		var st := _st(mat, o)
		var t := Basis(Vector3(u, 1.0, v).normalized(), v * 9.0 + k)
		var p: Array = []
		for q: Vector3 in [Vector3(1, 0.1, 0), Vector3(-0.1, 0, 1), Vector3(-1, -0.1, 0.1), Vector3(0, 0.1, -1), Vector3(0.15, 0.75, 0.1), Vector3(0, -0.7, 0)]:
			p.append(o + t * (q * r * (0.75 + 0.5 * _k_hash(k * 5 + int(q.x * 9.0), seed_ + int(q.z * 7.0) + k))))
		for f: int in 4:
			_tri(st, p[f], p[4], p[(f + 1) % 4])
			_tri(st, p[f], p[(f + 1) % 4], p[5])


## An ember bed: a glowing slab with coals heaped on it. `c` the centre of its top, `b` the facing, `size` x/z.
func _k_embers(c: Vector3, b: Basis, size: Vector2, chips: int, seed_: int) -> void:
	_box(_k_emb, Transform3D(b, c), Vector3(size.x, 0.07, size.y), false)
	_k_coals(c + Vector3(0, 0.05, 0), b, size * 0.92, 0.07, maxi(chips, int(size.x * size.y * 40.0)), seed_)


## Sparks that rise up to `high` metres from `at` (sparks.gdshader; they cost nothing to simulate).
func _k_sparks(at: Vector3, high: float, count: int) -> void:
	var st := _st(_k_shader("sparks"), at)
	for i in count:
		var n := (float(i) + 0.5) / count
		for k: int in [0, 1, 2, 0, 2, 3]:
			var u := Vector2(float(k == 1 or k == 2), float(k > 1))
			st.set_normal(Vector3.UP)
			st.set_uv(u)
			st.set_uv2(Vector2(high, n))
			st.add_vertex(at + Vector3((u.x - 0.5) * 0.02, high * n, 0))


## A log fire for a hearth: a bed of coals, burning logs crossed on it, a wall of flame and sparks. `foot` is the middle of the hearth floor,
## `b` its facing (+z out of the wall), `w` its width along the wall, `h` the height of the tallest flames, `deep` front to back.
## With `energy` it also throws light (a hearth 2 m wide wants about 7 and a reach of 15; `shadow` for the one or two that matter).
func _k_log_fire(foot: Vector3, b: Basis, w: float, h: float, deep := 0.7, energy := 0.0, reach := 14.0, shadow := false) -> void:
	var at := func(x: float, y: float, z: float) -> Vector3: return foot + b * Vector3(x, y, z)
	var seed_ := int(foot.x * 5.0 + foot.z)
	_k_embers(at.call(0, 0.05, 0), b, Vector2(w * 0.94, deep), int(w * deep * 34.0), seed_)
	var r := clampf(h * 0.1, 0.07, 0.15)
	var hw := w * 0.42
	for l: Array in [[-hw, 0.16, -0.24, hw * 0.96, 0.17, -0.2, 1.15], [-hw * 0.94, 0.15, 0.27, hw, 0.16, 0.22, 1.0], [-hw * 0.7, 0.4, -0.12, hw * 0.55, 0.42, 0.16, 0.9],
			[hw * 0.75, 0.36, -0.2, -hw * 0.45, 0.5, 0.1, 0.8], [-hw * 0.3, 0.6, 0.02, hw * 0.35, 0.56, -0.08, 0.7]]:
		_k_log(at.call(l[0], l[1] * h + r * 0.4, l[2] * deep), at.call(l[3], l[4] * h + r * 0.4, l[5] * deep), r * float(l[6]), seed_)
	var n := maxi(5, int(w / 0.24))
	for k in n:
		var u := (k + 0.5) / n * 2.0 - 1.0
		var tall := h * (1.0 - 0.55 * u * u) * (0.72 + 0.36 * _k_hash(seed_ + k * 3, k))
		_k_flame(at.call(u * w * 0.42, h * 0.1, (0.18 if k % 2 == 0 else -0.16) * deep), tall, clampf(tall * 0.42, 0.24, 0.62))
	for k in n / 2 + 1:   # low licks along the front, under and between the logs
		var u := (k + 0.5) / (n / 2 + 1) * 2.0 - 1.0
		_k_flame(at.call(u * w * 0.4, h * 0.04, 0.36 * deep), h * (0.3 + 0.16 * _k_hash(k, seed_)), 0.26)
	_k_sparks(at.call(0, h * 0.45, 0), h * 2.0, 16)
	_k_halo(at.call(0, h * 0.55, 0), h * 2.4)
	if energy > 0.0:
		_k_lamp(at.call(0, h * 0.75, deep * 0.5 + 0.35), K_HEARTH, energy, reach, shadow, 0.16, 1.5)


## A burning log: bark black and split, glowing underneath.
func _k_log(a: Vector3, z: Vector3, r: float, seed_: int) -> void:
	var st := _st(_k_char, a)
	var dir := (z - a).normalized()
	var x := dir.cross(Vector3.UP).normalized()
	var y := x.cross(dir)
	const SIDES := 9
	const PARTS := 5
	var ring := func(i: int, k: int) -> Vector3:
		var f := float(i) / PARTS
		var an := TAU * k / SIDES
		var rr := r * (0.86 + 0.24 * _k_hash(seed_ + i * 5 + int(a.x * 31.0), (k % SIDES) * 3)) * (0.8 if i == 0 or i == PARTS else 1.0)
		return a.lerp(z, f) + (x * cos(an) + y * sin(an)) * rr + y * r * 0.3 * sin(f * 5.0 + seed_)
	for i in PARTS:
		for k in SIDES:
			_quad(st, ring.call(i, k + 1), ring.call(i, k), ring.call(i + 1, k), ring.call(i + 1, k + 1))
	for k in SIDES:
		_tri(st, a, ring.call(0, k), ring.call(0, k + 1))
		_tri(st, z, ring.call(PARTS, k + 1), ring.call(PARTS, k))


## A soft glow sprite on a flame (a billboard, one draw call for all of them); only while the keep is being dressed.
func _k_halo(at: Vector3, size: float) -> void:
	if not _k_flames.is_empty():
		_k_halos.append([at, size])


## A warm light from a visible flame: tight falloff (a pool, then dark), flickers (keep_flicker.gd). `shadow` marks the
## few that may cast shadows (ShadowBudget lets only the nearest three do so).
func _k_lamp(at: Vector3, color: Color, energy: float, reach: float, shadow := false, depth := 0.2, atten := 1.9) -> void:
	if _k_flk == null:
		return
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = atten
	l.position = at
	l.shadow_enabled = shadow
	l.distance_fade_enabled = true
	l.distance_fade_begin = 36.0
	l.distance_fade_length = 10.0
	l.set_meta("e", energy)
	l.set_meta("p", _k_hash(int(at.x * 7.0), int(at.z * 13.0) + int(at.y)) * TAU)
	l.set_meta("a", depth)
	_k_flk.add_child(l)
	_light_n += 1


## The hanging iron lantern (chain, cage, flame you see) with a modest flickering light.
func _k_lantern(at: Vector3, chain_len: float, energy: float, reach: float) -> void:
	_box(IRON, Transform3D(Basis(), at + Vector3(0, chain_len * 0.5 + 0.3, 0)), Vector3(0.05, chain_len, 0.05), false)
	_box(IRON, Transform3D(Basis(), at + Vector3(0, 0.45, 0)), Vector3(0.5, 0.08, 0.5), false)
	_box(IRON, Transform3D(Basis(), at + Vector3(0, -0.45, 0)), Vector3(0.4, 0.08, 0.4), false)
	_k_flame(at + Vector3(0, -0.3, 0), 0.62, 0.26, 0.3, 3, false)
	_k_flame(at + Vector3(0, -0.3, 0), 0.34, 0.14, 0.9, 2, true)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(IRON, Transform3D(Basis(), at + Vector3(sx * 0.22, 0, sz * 0.22)), Vector3(0.05, 0.9, 0.05), false)
	_k_halo(at, 1.3)
	_k_lamp(at, K_TORCH, energy, reach)


## A short table candelabra (five candles on a gold bar) with one bright candle light: the war table's centre.
func _k_table_candelabra(at: Vector3) -> void:
	_cylinder(IRON, at, 0.13, 0.04, 8, false)
	_box(IRON, Transform3D(Basis(), at + Vector3(0, 0.22, 0)), Vector3(0.04, 0.44, 0.04), false)
	_box(_gold(), Transform3D(Basis(), at + Vector3(0, 0.44, 0)), Vector3(0.62, 0.04, 0.06), false)
	_box(_gold(), Transform3D(Basis(), at + Vector3(0, 0.18, 0)), Vector3(0.12, 0.06, 0.12), false)
	for k in 5:
		_candle(at + Vector3(lerpf(-0.26, 0.26, k / 4.0), 0.46, 0.0), 0.16)
	_box(_km("wax"), Transform3D(Basis(Vector3.UP, 0.3), at + Vector3(0.05, 0.005, 0.0)), Vector3(0.3, 0.012, 0.24), false)
	_k_lamp(at + Vector3(0, 0.85, 0), K_CANDLE, 3.6, 8.5, false, 0.12)


func _k_soft_tex(radial: bool) -> ImageTexture:
	var w := 32
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u := (x + 0.5) / w
			var v := (y + 0.5) / h
			var a := 0.0
			if radial:
				var d := Vector2(u - 0.5, v - 0.5).length() * 2.0
				a = pow(clampf(1.0 - d, 0.0, 1.0), 1.6)
			else:
				var across := pow(sin(u * PI), 0.9)
				var along := smoothstep(0.0, 0.14, v) * (1.0 - smoothstep(0.35, 1.0, v))
				a = across * along
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _k_add_mat(tex: Texture2D, a: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.albedo_texture = tex
	m.albedo_color = Color(0.66, 0.77, 1.0, a)
	return m


func _k_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3) -> void:
	# p0 p1 across the start (u 0 and 1), p3 p2 across the end.
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var ps := [p0, p1, p2, p3]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uv[i])
		st.add_vertex(ps[i])


const K4_WINDOWS := [-90.5, -86.5, -82.5, -78.5]   # along both long walls; number 0..3 east, 4..7 west (as in the shaders and the pictures)


## The Throne Hall's eight painted windows and the day that falls through them: panes (stained_glass.gdshader), beams in the dusty air, motes,
## and one narrow light a window, far outside, that throws its picture on the floor. keep_daylight.gd moves them all with the sun.
func _k_great_windows(root: Node3D, f4: float, inner: Rect2) -> void:
	const LIGHT := "res://assets/castle/keep/light/"
	var panes: Array = []
	var haze: Texture2D = load(LIGHT + "haze.png")
	for k in 8:
		var side := 1.0 if k < 4 else -1.0
		var c := Vector3(side * 11.14, f4 + 6.3, float(K4_WINDOWS[k % 4]))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rim: Array = [Vector2(-0.9, 0.0), Vector2(0.9, 0.0)]
		for i in 25:
			rim.append(Vector2(cos(PI * i / 24.0), sin(PI * i / 24.0)) * 0.9 + Vector2(0, 6.5))
		for i in rim.size():
			for q: Vector2 in [Vector2(0, 3.7), rim[(i + 1) % rim.size()], rim[i]]:
				st.set_normal(Vector3(-side, 0, 0))
				st.set_uv(Vector2(0.5 + q.x / 1.8, 1.0 - q.y / 7.4))
				st.add_vertex(c + Vector3(0, q.y, q.x * side))
		var pane := MeshInstance3D.new()
		pane.name = "Window%d" % (k + 1)
		pane.mesh = st.commit()
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pane.visibility_range_end = 60.0
		var m := ShaderMaterial.new()
		m.resource_name = "KeepWindow%d" % (k + 1)
		m.shader = load("res://game/world/keep/stained_glass.gdshader")
		m.set_shader_parameter("glass", load(LIGHT + "window_%d.webp" % (k + 1)))
		m.set_shader_parameter("haze", haze)
		pane.material_override = m
		panes.append(m)
		pane.set_meta("k4", true)
		root.add_child(pane)
		var l := SpotLight3D.new()
		l.name = "Picture%d" % (k + 1)
		l.light_projector = load(LIGHT + "floor_%d.png" % (k + 1))
		l.position = c + Vector3(side * 30.0, 30.0, 0)
		l.spot_range = 90.0
		l.spot_attenuation = 0.0
		l.spot_angle = rad_to_deg(atan(2.95 / 45.0))   # the picture is 5.9 m across, 45 m from the light
		l.spot_angle_attenuation = 14.0
		l.light_volumetric_fog_energy = 0.0
		l.light_energy = 0.0
		l.shadow_enabled = true   # a projector needs one; only the people in the hall cast it (keep_daylight.gd), so it costs next to nothing
		l.shadow_caster_mask = K_CASTERS
		l.shadow_blur = 1.5
		l.set_meta("own_shadow", true)   # ShadowBudget: hands off
		l.set_meta("win", k)
		root.add_child(l)
	var small: Texture2D = load(LIGHT + "glass_small.png")
	var beams := SurfaceTool.new()
	beams.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dust := SurfaceTool.new()
	dust.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 8:
		var o := Vector3(0, f4 + 9.0, float(K4_WINDOWS[k % 4]))
		var v := func(i: int) -> Vector3: return Vector3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1))
		for f: Array in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
			var order := [0, 1, 2, 0, 2, 3]
			if k < 4:
				order.reverse()   # the east beams are the mirror of the west ones
			for i: int in order:
				var q: Vector3 = v.call(f[i])
				beams.set_uv(Vector2(q.x, q.y))
				beams.set_uv2(Vector2(q.z, k))
				beams.add_vertex(o + q)
		for i in 170:
			for j: int in [0, 1, 2, 0, 2, 3]:
				dust.set_uv(Vector2(float(j == 1 or j == 2), float(j > 1)))
				dust.set_uv2(Vector2(float(i) + 0.5, k))
				dust.add_vertex(o)
	var air_mats: Array = []
	for t: Array in [["beams", beams], ["motes", dust]]:
		var mi := MeshInstance3D.new()
		mi.name = "K4" + String(t[0]).capitalize()
		mi.mesh = (t[1] as SurfaceTool).commit()
		var m := ShaderMaterial.new()
		m.resource_name = "keep_" + String(t[0])
		m.shader = load("res://game/world/keep/%s.gdshader" % t[0])
		m.set_shader_parameter("small", small)
		m.set_shader_parameter("floor_y", f4)
		if t[0] == "beams":
			m.set_shader_parameter("haze", haze)
			m.render_priority = 5
		mi.material_override = m
		mi.custom_aabb = AABB(Vector3(inner.position.x, f4, inner.position.y), Vector3(inner.size.x, 18.0, inner.size.y))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = K_AIR_LAYER
		mi.set_meta("k4", true)
		air_mats.append(m)
		root.add_child(mi)
	# The soft light of the sky itself, from each wall of windows (an area light would be truer, but cost 4 ms).
	for side: float in [1.0, -1.0]:
		var a := OmniLight3D.new()
		a.name = "SkyEast" if side > 0.0 else "SkyWest"
		a.position = Vector3(side * 8.6, f4 + 10.0, -84.5)
		a.omni_range = 17.0
		a.omni_attenuation = 0.9
		a.light_energy = 0.0
		a.light_specular = 0.0
		a.light_volumetric_fog_energy = 0.0
		a.set_meta("sky", side)
		root.add_child(a)
	root.set_meta("panes", panes)
	root.set_meta("air", air_mats)


const K_CASTERS := 1 << 17     # who throws a shadow in the light of the painted windows
const K_AIR_LAYER := 1 << 18   # beams and dust: left out of the reflection probe


## The room's own air (game/world/keep/air.gd): the mood of each floor, and what its polished things reflect.
func _k_air(f4: float, inner: Rect2) -> void:
	var air := Node3D.new()
	air.name = "KeepAir"
	air.set_script(load("res://game/world/keep/air.gd"))
	var p := ReflectionProbe.new()
	p.name = "K4Reflections"
	p.position = Vector3(inner.get_center().x, f4 + 9.0, inner.get_center().y)
	p.size = Vector3(inner.size.x + 0.2, 18.2, inner.size.y + 0.2)
	p.origin_offset = Vector3(0, -5.5, 0)   # seen from a little above a man's head
	p.box_projection = true
	p.interior = true
	p.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT   # the shadows get the colour of the room itself: gold low down, blue by the windows
	p.max_distance = 40.0
	p.cull_mask = 0xFFFFF & ~K_AIR_LAYER
	p.intensity = 1.0
	p.set_meta("floor", 3)
	air.add_child(p)
	add_child(air)


## Daylight for the whole keep: pale panes where the outside windows are, and only narrow cool beams (SpotLight3D) from
## the windows and slits onto patches of floor; the Throne Hall's painted windows.
func _k_daylight(inner: Rect2) -> void:
	var fl: Array = L.KEEP_FLOORS
	var f1 := float(fl[0][0])
	var f2 := float(fl[1][0])
	var f3 := float(fl[2][0])
	var f4 := float(fl[3][0])
	var x0 := inner.position.x
	var x1 := inner.end.x
	var z0 := inner.position.y
	var root := Node3D.new()
	root.name = "KeepDaylight"
	root.set_script(load("res://game/world/keep_daylight.gd"))
	# K1: a pale line down each arrow loop's slit; two of them throw a thin beam (onto the mess table, onto the floor by the stair).
	for lx: float in [-8.0, 5.5, 9.3]:
		_box(_k_day_glass(), Transform3D(_k_basis(Vector2(0, 1)), Vector3(lx, f1 + 3.3, z0 + 0.06)), Vector3(0.1, 1.5, 0.03), false)
	for lz: float in [-79.0, -91.0]:
		_box(_k_day_glass(), Transform3D(_k_basis(Vector2(1, 0)), Vector3(x0 + 0.06, f1 + 3.3, lz)), Vector3(0.1, 1.5, 0.03), false)
	_k_spot(root, Vector3(5.5, f1 + 3.3, z0 + 0.4), Vector3(4.4, f1 + 0.9, z0 + 5.2), 7.0, 6.5)
	_k_spot(root, Vector3(x0 + 0.4, f1 + 3.3, -79.0), Vector3(-6.0, f1, -77.8), 7.0, 6.5)
	# K2: small round-headed windows (only where nothing hangs over them); three of them throw a patch.
	for wz: float in [-92.0, -77.0]:
		_k_inner_window(Vector3(x1, f2 + 3.7, wz), Vector2(-1, 0), 0.5, 1.4, _km("plaster"), false)
	for wz: float in [-92.0, -84.5]:
		_k_inner_window(Vector3(x0, f2 + 3.7, wz), Vector2(1, 0), 0.5, 1.4, _km("plaster"), false)
	for wx: float in [-7.5, 7.5]:
		_k_inner_window(Vector3(wx, f2 + 3.7, z0), Vector2(0, 1), 0.5, 1.4, _km("plaster"), false)
	_k_spot(root, Vector3(x1 - 0.4, f2 + 3.7, -92.0), Vector3(6.6, f2, -90.0), 8.0, 6.5)
	_k_spot(root, Vector3(-7.5, f2 + 3.7, z0 + 0.4), Vector3(-7.0, f2, z0 + 5.5), 8.0, 6.5)
	_k_spot(root, Vector3(x0 + 0.4, f2 + 3.7, -84.5), Vector3(-6.0, f2, -85.5), 8.0, 6.5)
	# K3: the two-lights; the west one throws its beam onto the war table, the north ones onto the doorway and the stair-foot walk.
	_k_inner_window(Vector3(x0, f3 + 4.1, -91.1), Vector2(1, 0), 1.4, 2.2, STONE, true)
	for wx: float in [-9.6, 6.6]:
		_k_inner_window(Vector3(wx, f3 + 4.1, z0), Vector2(0, 1), 1.4, 2.2, STONE, true)
	_k_spot(root, Vector3(x0 + 0.4, f3 + 4.1, -91.1), Vector3(-5.0, f3 + 0.9, -89.5), 12.0, 5.5)
	_k_spot(root, Vector3(6.6, f3 + 4.1, z0 + 0.4), Vector3(3.8, f3, -89.7), 10.0, 6.0)
	_k_spot(root, Vector3(-9.6, f3 + 4.1, z0 + 0.4), Vector3(-8.4, f3, z0 + 7.0), 10.0, 6.0)
	# K4: the eight painted windows, their beams and the pictures they throw.
	_k_great_windows(root, f4, inner)
	_k_air(f4, inner)
	# The Great Hall: the two west windows with no gallery under them throw a patch across the floor.
	for wz: float in [-37.4, -31.1]:
		_k_spot(root, Vector3(-12.6, 36.6, wz), Vector3(1.5, 24.0, wz - 1.0), 7.0, 14.0)
	# The Noble Wing: two over the stair onto the hall's floor, one across the bedchamber.
	_k_spot(root, Vector3(53.9, 31.6, -39.2), Vector3(61.5, 24.0, -38.2), 7.0, 9.0)
	_k_spot(root, Vector3(53.9, 31.6, -33.4), Vector3(61.5, 24.0, -33.8), 7.0, 9.0)
	_k_spot(root, Vector3(68.5, 31.6, -50.8), Vector3(62.5, 30.0, -51.6), 9.0, 6.0)
	# The Chapel: the coloured windows throw their colours on the floor and the altar.
	for s: Array in [[Vector3(-53.1, 31.9, -39.55), Vector3(-60.2, 24.0, -38.7), Color(1.0, 0.52, 0.44)], [Vector3(-53.1, 31.9, -46.85), Vector3(-60.6, 24.0, -44.9), Color(0.55, 0.68, 1.0)],
			[Vector3(-65.7, 31.9, -32.26), Vector3(-59.4, 24.0, -33.6), Color(1.0, 0.76, 0.45)], [Vector3(-56.0, 31.6, -56.7), Vector3(-55.6, 24.6, -51.9), Color(0.62, 0.72, 1.0)]]:
		_k_spot(root, s[0], s[1], 7.5, 9.0)
		(root.get_child(-1) as Light3D).light_color = s[2]
	root.set_meta("inside", [works.GLASS_IN, CH_STAINED])
	root.set_meta("glass", _k_day_glass())   # the pale panes of K1 (slits), K2 and K3: ONE shared material
	root.set_meta("stained", _k_sg.values())   # the K4 stained glass: Array of the keep's own StandardMaterial3D, one per colour
	root.set_meta("outside", [works.GLASS, works.GLASS_DIM, works.GLASS_BRIGHT])   # the outside window glass of the keep and the halls (castle_works): dimmed by day, warm at night by keep_daylight.gd
	root.add_to_group("keep_glass")
	add_child(root)


## True where a point lies inside the keep (its four rooms and the roof walk) or the Spire Stair's turret.
func _k_inside(p: Vector3) -> bool:
	if p.y < 23.5:
		return false
	var kc: Vector2 = L.KEEP
	var ks: Vector3 = L.KEEP_SIZE
	var half := ks.x * 0.5 - float(L.KEEP_WALL) + 0.2
	if absf(p.x - kc.x) < half and absf(p.z - kc.y) < half:
		return true
	return p.y > 56.0 and Vector2(p.x - (kc.x - ks.x * 0.5), p.z - (kc.y + ks.z * 0.5)).length() < 3.6


## Finishes the keep's fire: the lights the shared helpers made inside the keep (the turret's spiral torches, the roof
## torch) join the flicker node at half strength with the tight falloff; the glow sprites go in as one MultiMesh;
## the flicker node is added. Prints how many lights each floor has.
func _k_light_pass() -> void:
	if _k_flk == null:
		return
	var take: Array = []
	for c in get_children():
		var l := c as OmniLight3D
		if l and _k_inside(l.position):
			take.append(l)
	for l: OmniLight3D in take:
		remove_child(l)
		var tur: bool = l.position.y > 56.0 and Vector2(l.position.x + 12.6, l.position.z + 71.9).length() < 3.6   # the turret's narrow spiral: one small torch light per turn
		l.light_energy *= 0.2 if tur else 0.5
		l.omni_range = minf(l.omni_range, 5.0 if tur else 7.0)
		l.omni_attenuation = 1.9
		l.shadow_enabled = false
		l.set_meta("e", l.light_energy)
		l.set_meta("p", _k_hash(int(l.position.x * 7.0), int(l.position.z * 13.0)) * TAU)
		l.set_meta("a", 0.2)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 36.0
		l.distance_fade_length = 10.0
		_k_flk.add_child(l)
	if not _k_halos.is_empty():
		var quad := QuadMesh.new()
		quad.size = Vector2(1, 1)
		quad.material = _k_glow
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = quad
		mm.instance_count = _k_halos.size()
		for i in _k_halos.size():
			var h: Array = _k_halos[i]
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(h[1])), h[0]))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "KeepGlow"
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 60.0
		add_child(mmi)
	_k_flk.set_meta("flames", _k_flames.duplicate())
	_k_flk.set_meta("glow", _k_glow)
	add_child(_k_flk)
	# What there is, per floor (y bands: stairs count with the floor they stand on).
	var per := {}
	var shad := 0
	for c in _k_flk.get_children():
		var l := c as Light3D
		if l == null or l.has_meta("out"):
			continue
		var key := "roof" if l.position.y > 77.0 else ("K4" if l.position.y > 57.0 else ("K3" if l.position.y > 46.0 else ("K2" if l.position.y > 35.0 else "K1")))
		per[key] = int(per.get(key, 0)) + 1
		if l.shadow_enabled:
			shad += 1
	print("CastleDressing: keep lights (K1 %d, K2 %d, K3 %d, K4 %d, roof %d; %d window beams; %d may cast shadows; %d flame glows)" % [
		int(per.get("K1", 0)), int(per.get("K2", 0)), int(per.get("K3", 0)), int(per.get("K4", 0)), int(per.get("roof", 0)), _k_nspots, shad, _k_halos.size()])
	_k_flames.clear()
	_k_halos.clear()


## The warm light of the keep's OUTSIDE fires (castle_works draws the iron, flame and soot and records each one in
## `works.keep_fixtures`): one flickering omni per torch or brazier, a hand's breadth off the wall in front of its own
## flame, no shadows, visible from the whole ward (late distance fade). Without them the doors and the base are dark at dusk.
func _k_outside_lights() -> void:
	if _k_flk == null:
		return
	var kc: Vector2 = L.KEEP
	var n_lit := 0
	for fx: Dictionary in works.keep_fixtures:
		var p: Vector3 = fx.pos
		var d := Vector2(p.x - kc.x, p.z - kc.y)
		var out := Vector3(signf(d.x), 0, 0) if absf(d.x) > absf(d.y) else Vector3(0, 0, signf(d.y))
		var brazier := String(fx.kind) == "brazier"
		var l := OmniLight3D.new()
		l.light_color = K_BRAZIER if brazier else K_TORCH
		l.light_energy = 4.0 if brazier else 3.4
		l.omni_range = 11.0 if brazier else 9.5
		l.omni_attenuation = 1.6
		l.position = p + out * 0.7 + Vector3(0, 0.2, 0)
		l.shadow_enabled = false
		l.distance_fade_enabled = true
		l.distance_fade_begin = 34.0
		l.distance_fade_length = 10.0
		l.set_meta("e", l.light_energy)
		l.set_meta("p", _k_hash(int(p.x * 7.0), int(p.z * 13.0) + int(p.y)) * TAU)
		l.set_meta("a", 0.18)
		l.set_meta("out", true)
		_k_flk.add_child(l)
		_light_n += 1
		n_lit += 1
	print("CastleDressing: keep outside fires lit: %d" % n_lit)
