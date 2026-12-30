extends RefCounted
## The bare body every broad player character has under their clothes (owner 2026-12-15): the same
## measurements as hero_parts.gd, in linen braies. One body for all classes, so armor is fitted once
## and sits the same on the Vanguard, the Mystic and the Martial. Each look keeps its own head.
##
## It is cut into sections. A section shows only where the class clothes have come off AND the armor
## worn does not cover it (COVERS), so no skin can poke through a sleeve or a breastplate.
## eq_outcast.gd does the showing and hiding; tools/build_hero.gd -- bare builds hero_bare.scn.

const Shape := preload("res://assets/characters/bandit/bandit_shape.gd")
const Mesh_ := preload("res://assets/characters/bandit/bandit_mesh.gd")
const Body := preload("res://assets/characters/bandit/bandit_body.gd")
const Clothes := preload("res://assets/characters/bandit/bandit_clothes.gd")
const Parts := preload("res://assets/characters/hero/hero_parts.gd")

## section -> which clothes must be off before it can show (the looks' BARE tables say which armor
## slots take those off).
const PIECES := {
	"neck": "upper", "chest": "upper", "upper_arms": "upper", "forearms": "upper", "wrists": "upper",
	"hands": "hands", "hips": "lower", "legs": "lower", "shins": "feet", "feet": "feet",
}
const AO_GROUPS := {"hips": "hips"}

## Sections hidden by any armor in a slot...
const COVERS := {
	"chest": ["chest", "upper_arms"], "legs": ["hips", "legs"], "hands": ["hands"], "feet": ["shins", "feet"],
}
## ...and the extra ones hidden by armor that reaches further (by scene file name).
const COVERS_ALSO := {
	"sunseam_top": ["forearms", "wrists"],
	"chainmail_body": ["forearms"], "wizard_robe_top": ["forearms"], "mystic_robe_top": ["forearms"],
	"knight_breastplate": ["forearms"], "norman_hauberk": ["forearms"],
}


static func covers(slot: String, scene_path: String) -> Array:
	return COVERS.get(slot, []) + COVERS_ALSO.get(scene_path.get_file().get_basename(), [])


static func colors() -> Dictionary:
	var c: Dictionary = Parts.COLORS.duplicate()
	c["trousers"] = Color(0.560, 0.505, 0.395)   # undyed linen braies
	return c


static func build(m) -> void:
	m.density = 1.0
	m.group = "neck"
	Body._neck(m)
	# the root of the neck, sunk well inside the shoulders of any armor: it only fills a wide collar
	var top := []
	for r in [[1.440, -0.050], [1.490, -0.034], [1.525, -0.014], [1.552, -0.003]]:
		top.append(Shape.torso_ring(r[0], r[1], 14))
	top.append(_neck_ring())
	m.loft("skin", top, Shape.torso_weights)
	m.group = "chest"
	var rings := []
	for y in [0.96, 1.05, 1.15, 1.24, 1.33, 1.41, 1.47, 1.52, 1.552]:
		rings.append(Shape.torso_ring(y, -0.002, 14))
	rings.append(_neck_ring())
	m.loft("bare_torso", rings, Shape.torso_weights)
	for s in [1.0, -1.0]:
		# [|x|, y, z, radius up/down, radius front/back]
		m.group = "upper_arms"
		_arm(m, s, [[0.060, 1.488, -0.014, 0.046, 0.076], [0.115, 1.478, -0.026, 0.052, 0.084], [0.165, 1.462, -0.042, 0.062, 0.086], [0.210, 1.450, -0.056, 0.070, 0.082],
				[0.255, 1.444, -0.064, 0.070, 0.074], [0.310, 1.441, -0.068, 0.061, 0.063], [0.375, 1.441, -0.069, 0.060, 0.061]])
		m.group = "forearms"
		_arm(m, s, [[0.365, 1.441, -0.069, 0.060, 0.061], [0.440, 1.441, -0.070, 0.051, 0.051], [0.466, 1.441, -0.070, 0.049, 0.049],
				[0.495, 1.441, -0.070, 0.054, 0.053], [0.560, 1.441, -0.068, 0.063, 0.064], [0.640, 1.441, -0.067, 0.050, 0.057], [0.680, 1.441, -0.067, 0.040, 0.050]])
		m.group = "wrists"
		_arm(m, s, [[0.680, 1.441, -0.067, 0.040, 0.050], [0.710, 1.442, -0.067, 0.033, 0.044], [0.742, 1.443, -0.067, 0.029, 0.040]])
		m.group = "hands"
		Body._hand(m, s)
		m.group = "legs"
		_leg(m, s)
		m.group = "feet"
		_foot(m, s)
	m.group = "hips"
	_braies(m)


## Where the shoulders run up into the neck (Body._neck), so no gap shows around it.
static func _neck_ring() -> Array:
	var ring := []
	for i in 14:
		var a := PI + TAU * i / 14.0
		ring.append(Vector3(sin(a) * 0.052, 1.570, -0.010 + cos(a) * 0.052))
	return ring


static func _arm(m, s: float, rows: Array) -> void:
	var rings := []
	for r in rows:
		rings.append(Shape.arm_ring(s, r[0], r[1], r[2], r[3], r[4], 8))
	m.loft("skin", rings, Shape.arm_weights)


## Thigh, knee, calf and ankle, slimmer than the trouser legs (Clothes._leg).
static func _leg(m, s: float) -> void:
	var thigh: String = Shape.sided("thigh", s)
	var calf: String = Shape.sided("calf", s)
	var foot: String = Shape.sided("foot", s)
	# [height, |x|, centre z, half width, half depth, weights]
	var rows := [
		[0.900, 0.090, -0.007, 0.090, 0.100, {"pelvis": 0.3, thigh: 0.7}], [0.800, 0.094, -0.006, 0.088, 0.094, {"pelvis": 0.05, thigh: 0.95}],
		[0.690, 0.095, -0.004, 0.078, 0.082, {thigh: 1.0}], [0.590, 0.094, -0.004, 0.064, 0.066, {thigh: 0.8, calf: 0.2}],
		[0.535, 0.094, -0.002, 0.062, 0.070, {thigh: 0.5, calf: 0.5}], [0.480, 0.095, -0.010, 0.056, 0.061, {thigh: 0.1, calf: 0.9}],
		[0.385, 0.094, -0.021, 0.058, 0.060, {calf: 1.0}], [0.300, 0.094, -0.032, 0.056, 0.062, {calf: 1.0}],
		[0.190, 0.093, -0.038, 0.041, 0.046, {calf: 1.0}], [0.110, 0.093, -0.042, 0.037, 0.046, {calf: 0.6, foot: 0.4}], [0.085, 0.093, -0.040, 0.040, 0.054, {calf: 0.3, foot: 0.7}],
	]
	var rings := []
	var ws := []
	for r in rows:
		rings.append(Mesh_.ring(Vector3(r[1] * s, r[0], r[2]), Vector3.RIGHT, Vector3.BACK, r[3], r[4], 9, 2.2, -PI * 0.5))
		ws.append(r[5])
	# the shin is its own section: inside a boot it stays hidden
	m.loft("skin", rings.slice(0, 7), ws.slice(0, 7))
	m.group = "shins"
	m.loft("skin", rings.slice(6), ws.slice(6))


## A plain bare foot (boots always cover it in the game today).
static func _foot(m, s: float) -> void:
	var foot: String = Shape.sided("foot", s)
	var ball: String = Shape.sided("ball", s)
	# heel to toe: [z, top height, half width]
	var rings := []
	var ws := []
	for r in [[-0.095, 0.060, 0.026], [-0.080, 0.095, 0.036], [-0.020, 0.100, 0.040], [0.040, 0.072, 0.044], [0.100, 0.046, 0.048], [0.150, 0.032, 0.042], [0.168, 0.022, 0.028]]:
		var half: float = (r[1] - 0.004) * 0.5
		rings.append(Mesh_.ring(Vector3(0.095 * s, 0.004 + half, r[0]), Vector3.RIGHT, Vector3.UP, r[2], half, 8, 2.6, -PI * 0.5))
		ws.append({foot: 1.0} if r[0] < 0.08 else {foot: 0.4, ball: 0.6})
	m.loft("skin", rings, ws, {"cap_start": true, "cap_end": true})


## Short linen braies: the hips (Clothes._trousers) and the tops of the thighs.
static func _braies(m) -> void:
	Clothes._trousers(m)
	for s in [1.0, -1.0]:
		var thigh: String = Shape.sided("thigh", s)
		var rings := []
		for r in [[0.955, 0.086, -0.008, 0.095, 0.110], [0.880, 0.090, -0.007, 0.100, 0.106], [0.800, 0.094, -0.006, 0.097, 0.102]]:
			rings.append(Mesh_.ring(Vector3(r[1] * s, r[0], r[2]), Vector3.RIGHT, Vector3.BACK, r[3], r[4], 9, 2.3, -PI * 0.5))
		m.loft("trousers", rings, [{"pelvis": 0.5, thigh: 0.5}, {"pelvis": 0.2, thigh: 0.8}, {"pelvis": 0.08, thigh: 0.92}])
