extends Node3D
## Blackthorn Vale's found lore (ENEMIES_AND_LORE_PLAN.md section 5): six things to come across, each with
## a few lines to read, and the props that go with them. Placed by vale.gd. The texts are
## PROPOSED lore: they say what was done here, never who began it or what lies under the Abbey (OPEN).
## Also the monastery's bell, which is heard at night while the Last Brother walks.

const NOTE := preload("res://game/world/lore_note.gd")
const KIT := preload("res://levels/witch_hunter/witch_hunter_kit.gd")
const Hunter := preload("res://assets/characters/witch_hunter/hunter_model.gd")
const CAPTIVE := preload("res://assets/characters/witch_hunter/WH_captive.scn")
const BELL := preload("res://assets/audio/sfx/bell_toll.res")
const BELL_AT := Vector2(288, 100)
const BELL_EVERY := Vector2(26.0, 48.0)  # seconds between tolls

const NOTICE := "\"The widow at the mill will not marry again. Ask her why.\"\n\n\"Old Pell talks to his dog. The dog listens.\"\n\n\"My brother has the better field. He did not get it by prayer.\"\n\n\"The women who cut peat on the mire at night come home dry.\"\n\n\"Goody Marl's hens lay when mine do not.\"\n\nUnder all five, in one neat hand: Heard. Taken."
const LEDGER := "From the mill: one jar of salve. Burned.\n\nFrom the peat women: a cord of hair, nine knots. Kept. Tried on the hounds. They run longer now.\n\nFrom the Abbey: two books, black boards. Kept. Read by candle, never alone.\n\nFrom a child: one wooden horse. Not kept.\n\nThe last line is scratched out. What can still be read is: put to use."
const HERMIT := "They came and asked what I put in the water. I said, nothing that was not there already. They wrote that down.\n\nThe herbs are for fever. Take what you need.\n\nLeave the jar."
const GRAVES := "Four graves, dug this week, set apart from the others. No names.\n\nOn the smallest someone has left a wooden horse."
const STEPS := "The raiders have prised up the floor. Under it, steps go down.\n\nThey are packed with rubble to the top. It did not fall in. It was carried here, stone by stone, and the floor laid back over it."
const CAGES := "\"Don't,\" one of them says. \"They count us at dusk.\""

var place: Callable  # (map point, lift) -> position in the valley (its own metres) on the ground
var weather: Node
var enemies: Node3D
var notes := {}
var _wood: Material
var _iron: Material
var _stone: Material
var _earth: Material
var _straw: Material
var _paper: Material
var _bell: AudioStreamPlayer3D
var _next_toll := 8.0


func _ready() -> void:
	build()


func build() -> void:
	_wood = _tex(KIT.PLANK, Color(0.80, 0.80, 0.98))
	_iron = _flat(Color(0.17, 0.17, 0.19), 0.55, 0.5)
	_stone = _tex(KIT.STONE, Color(0.74, 0.76, 0.88))
	_earth = _flat(Color(0.115, 0.092, 0.078), 1.0)
	_straw = _flat(Color(0.36, 0.30, 0.19), 1.0)
	_paper = _flat(Color(0.62, 0.57, 0.46), 0.95)
	_note("NoticeBoard", Vector2(100.8, 171.0), 1.2, "Read the board", "Nailed to the board", NOTICE)
	_cages()
	_graves()
	_note("HermitNote", Vector2(194.0, 108.0), 2.2, "Read the note", "Pinned under the jar", HERMIT, Vector2(195.5, 111.0))
	var paper := _group("HermitPaper", Vector2(193.35, 108.12), 0.0)
	paper.position.y = (place.call(Vector2(195.5, 111.0), 2.30) as Vector3).y
	_box(paper, _paper, Vector3.ZERO, Vector3(0.24, 0.008, 0.18), 0.3)
	_ledger()
	_steps()
	_bell = AudioStreamPlayer3D.new()
	_bell.name = "MonasteryBell"
	_bell.stream = BELL
	_bell.unit_size = 26.0
	_bell.max_distance = 190.0
	_bell.attenuation_filter_cutoff_hz = 3500.0
	_bell.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(_bell)
	_bell.position = place.call(BELL_AT, 18.0)


## The bell is heard at night, and only while the Last Brother walks. Nobody is on the rope.
func _process(delta: float) -> void:
	_next_toll -= delta
	if _next_toll > 0.0 or _bell == null:
		return
	_next_toll = randf_range(BELL_EVERY.x, BELL_EVERY.y)
	if bell_should_ring():
		_bell.play()


func bell_should_ring() -> bool:
	if DayNight.night_at(global_position) < 0.6 or enemies == null:
		return false
	return enemies.get_children().any(func(e: Node) -> bool:
		return e is Enemy and (e as Enemy).data.id == &"enemy_vale_brother" and (e as Enemy).health > 0.0)


## `ground` : the map point whose ground height counts (else its own).
func _note(name_: String, at: Vector2, lift: float, prompt: String, title: String, text: String, ground := Vector2.INF) -> Node3D:
	var n := NOTE.new()
	n.name = name_
	n.prompt = prompt
	n.title = title
	n.text = text
	add_child(n)
	n.position = place.call(at, lift)
	if ground != Vector2.INF:
		n.position.y = (place.call(ground, lift) as Vector3).y
	notes[name_] = n
	return n


# ------------------------------------------------------------------ the props

func _group(name_: String, at: Vector2, yaw: float, lift := 0.0) -> Node3D:
	var g := Node3D.new()
	g.name = name_
	add_child(g)
	g.position = place.call(at, lift)
	g.rotation.y = deg_to_rad(yaw)
	return g


## Two cages on the grass by the Hunters' Hall, a villager in each, one sitting and one standing.
func _cages() -> void:
	var spots := [[Vector2(104.4, 188.5), 10.0, &"Sitting_Idle"], [Vector2(101.2, 188.1), -8.0, &"Idle"]]
	for i in spots.size():
		var g := _group("Cage%d" % (i + 1), spots[i][0], spots[i][1])
		var w := 2.0
		var d := 1.7
		var h := 2.25
		_box(g, _wood, Vector3(0, 0.12, 0), Vector3(w + 0.2, 0.34, d + 0.2))
		_box(g, _wood, Vector3(0, h + 0.06, 0), Vector3(w + 0.24, 0.12, d + 0.24))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_box(g, _wood, Vector3(sx * w * 0.5, h * 0.5, sz * d * 0.5), Vector3(0.15, h, 0.15))
		for y: float in [0.62, 1.55]:
			for s: float in [-1.0, 1.0]:
				_box(g, _iron, Vector3(0, y, s * d * 0.5), Vector3(w, 0.055, 0.045))
				_box(g, _iron, Vector3(s * w * 0.5, y, 0), Vector3(0.045, 0.055, d))
		for s: float in [-1.0, 1.0]:
			for k in 7:
				_box(g, _iron, Vector3(-w * 0.5 + w * (k + 1) / 8.0, h * 0.5 + 0.14, s * d * 0.5), Vector3(0.034, h - 0.28, 0.034), 0.6)
			for k in 6:
				_box(g, _iron, Vector3(s * w * 0.5, h * 0.5 + 0.14, -d * 0.5 + d * (k + 1) / 7.0), Vector3(0.034, h - 0.28, 0.034), 0.6)
		_box(g, _iron, Vector3(0.62, 1.1, d * 0.5 + 0.045), Vector3(0.16, 0.2, 0.07))  # the lock
		_box(g, _straw, Vector3(0, 0.31, 0), Vector3(w - 0.2, 0.06, d - 0.2))
		var seated: bool = spots[i][2] == &"Sitting_Idle"
		if seated:
			_box(g, _straw, Vector3(0.0, 0.52, -0.42), Vector3(0.95, 0.40, 0.5), 0.05)
		_solid(g, Vector3(0, h * 0.5, 0), Vector3(w + 0.2, h, d + 0.2))
		var who := Hunter.new()
		who.name = "Captive"
		who.outfit = CAPTIVE
		who.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
		g.add_child(who)
		who.position = Vector3(0.0 if seated else 0.15, 0.32, -0.12 if seated else 0.1)
		who.face_instantly(g.global_basis * Vector3(0.1 if seated else -0.5, 0, 1))
		who.play(spots[i][2], 0.0, 0.8)
	_note("Cages", Vector2(102.8, 187.4), 1.1, "Speak to them", "The cages", CAGES)


## The unmarked corner: four fresh mounds, one of them small, a wooden horse on it.
func _graves() -> void:
	var mounds := [[Vector2(173.6, 230.9), 1.0], [Vector2(175.3, 231.1), 0.95], [Vector2(177.0, 230.9), 1.05], [Vector2(178.4, 230.6), 0.58]]
	for i in mounds.size():
		var s: float = mounds[i][1]
		var g := _group("FreshGrave%d" % (i + 1), mounds[i][0], [4.0, -5.0, 2.0, -3.0][i])
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 14
		sm.rings = 6
		sm.material = _earth
		mi.mesh = sm
		mi.scale = Vector3(0.85 * minf(s * 1.1, 1.0), 0.56, 2.1 * s)
		g.add_child(mi)
		for k in 7:  # clods round the edge
			var a := TAU * k / 7.0 + i
			_box(g, _earth, Vector3(cos(a) * 0.47 * s, 0.04, sin(a) * 1.0 * s), Vector3(0.17, 0.13, 0.15), a)
		if i == 3:
			var toy := Node3D.new()
			toy.name = "WoodenHorse"
			toy.position = Vector3(0.02, 0.29, 0.14)
			toy.rotation = Vector3(0.0, 0.7, 0.10)
			g.add_child(toy)
			_box(toy, _straw, Vector3(0, 0.12, 0), Vector3(0.22, 0.09, 0.08))
			_box(toy, _straw, Vector3(0.115, 0.195, 0), Vector3(0.065, 0.14, 0.06))
			_box(toy, _straw, Vector3(0.155, 0.255, 0), Vector3(0.12, 0.055, 0.05))
			for sx: float in [-0.08, 0.08]:
				for sz: float in [-0.028, 0.028]:
					_box(toy, _straw, Vector3(sx, 0.04, sz), Vector3(0.028, 0.10, 0.024))
	_note("UnmarkedCorner", Vector2(177.8, 230.0), 0.7, "Look at the graves", "The unmarked corner", GRAVES)


## A lectern in the Old Keep with the hunters' own list on it.
func _ledger() -> void:
	var at := Vector2(320.4, 325.8)
	var g := _group("Lectern", at, -52.0)
	_box(g, _wood, Vector3(0, 0.05, 0), Vector3(0.62, 0.10, 0.52))
	_box(g, _wood, Vector3(0, 0.55, 0), Vector3(0.15, 1.0, 0.15))
	var top := Node3D.new()
	top.position = Vector3(0, 1.10, 0)
	top.rotation.x = 0.42
	g.add_child(top)
	_box(top, _wood, Vector3.ZERO, Vector3(0.74, 0.05, 0.54))
	_box(top, _wood, Vector3(0, 0.04, 0.26), Vector3(0.74, 0.05, 0.035))
	_box(top, _iron, Vector3(0, 0.035, 0), Vector3(0.60, 0.02, 0.40))
	for s: float in [-1.0, 1.0]:
		var page := _box(top, _paper, Vector3(s * 0.142, 0.062, 0), Vector3(0.275, 0.035, 0.37))
		page.rotation.z = -s * 0.07
		for k in 6:
			_box(top, _iron, Vector3(s * 0.142, 0.084, -0.13 + 0.05 * k), Vector3(0.20 - 0.02 * (k % 3), 0.002, 0.008))
	var flame := StandardMaterial3D.new()
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.albedo_color = Color(1.0, 0.72, 0.34)
	for s: float in [-1.0, 1.0]:
		_box(g, _paper, Vector3(s * 0.42, 1.18, -0.16), Vector3(0.05, 0.20, 0.05))
		_box(g, flame, Vector3(s * 0.42, 1.315, -0.16), Vector3(0.022, 0.06, 0.022))
		_box(g, _wood, Vector3(s * 0.40, 1.07, -0.16), Vector3(0.14, 0.03, 0.12))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.68, 0.36)
	light.light_energy = 1.3
	light.omni_range = 4.5
	light.position = Vector3(0, 1.6, 0.1)
	light.distance_fade_enabled = true
	light.distance_fade_begin = 35.0
	light.distance_fade_length = 10.0
	g.add_child(light)
	_solid(g, Vector3(0, 0.6, 0), Vector3(0.6, 1.2, 0.5))
	_note("Ledger", at, 1.1, "Read the ledger", "Seized, and put to use", LEDGER)


## The monastery floor, prised up: a stair packed with rubble, the lifted slabs beside it.
func _steps() -> void:
	var at := Vector2(302.9, 105.3)
	var g := _group("PrisedFloor", at, 12.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for s: float in [-1.0, 1.0]:
		_box(g, _stone, Vector3(s * 0.95, 0.10, 0), Vector3(0.3, 0.42, 2.9))
		_box(g, _stone, Vector3(0, 0.10, s * 1.35), Vector3(2.2, 0.42, 0.3))
	for i in 3:
		_box(g, _stone, Vector3(0, 0.20 - 0.07 * i, 1.05 - 0.32 * i), Vector3(1.6, 0.10, 0.32))
	for i in 26:
		var r := rng.randf_range(0.20, 0.46)
		var z := rng.randf_range(-1.10, 0.35)
		_box(g, _stone, Vector3(rng.randf_range(-0.68, 0.68), 0.06 + 0.10 * (0.4 - z) * rng.randf(), z), Vector3(r, r * 0.7, r * 0.85), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
	for i in 3:  # the lifted slabs
		_box(g, _stone, Vector3(1.75 + 0.10 * i, 0.10 + 0.13 * i, -0.5 + 0.16 * i), Vector3(0.95, 0.12, 1.35), 0.2 - 0.17 * i, 0.03)
	_solid(g, Vector3(0, 0.05, 0), Vector3(2.2, 0.52, 3.0))
	_solid(g, Vector3(1.85, 0.2, -0.35), Vector3(1.0, 0.5, 1.4))
	_note("FilledSteps", at, 0.6, "Look closer", "Under the floor", STEPS)


func _box(parent: Node3D, mat: Material, at: Vector3, size: Vector3, yaw := 0.0, tilt := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = at
	mi.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
	mi.visibility_range_end = 70.0
	parent.add_child(mi)
	return mi


func _solid(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	b.position = at
	parent.add_child(b)


static func _tex(source: Material, tint: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = source.duplicate()
	m.albedo_color = m.albedo_color * tint
	m.normal_enabled = false
	return m


static func _flat(tint: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = metal
	return m
