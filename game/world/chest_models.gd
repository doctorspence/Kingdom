extends RefCounted
## The loot chests' models: four kinds of 12th-century English chest, each a merged body mesh and a lid
## mesh that turns on its hinge. Built from boxes and prisms with the Gullet's Batch helper (gullet_timbers.gd),
## so they share its painted oak and dark iron. Built once per kind and shared by every chest of that kind.
##   BOARDED  a plank-and-stile chest: two wide uprights at each end run down to the floor as its feet, the
##            boards are pegged between them, the flat lid has end clamps and strap hinges with curled ends,
##            and the front is chip-carved with compass-drawn six-petal roses. The common household and
##            soldier's chest.
##   DUGOUT   a dug-out chest: one oak log hollowed with an adze, its split-off top for the lid, held together
##            by wrapped iron bands, with two locks. Old, crude and very heavy.
##   COFFER   an iron-bound coffer: oak almost hidden under iron bands and straps that end in ram's-horn
##            scrolls, studded, with three hasps and three locks (three keys held by three keepers).
##   ARK      a gable-lidded ark: a stile chest with a roof-shaped lid like a small house, the boards painted
##            in faded red ochre, an iron ridge and roses on the gable ends. For relics and records.
## Front is +Z, the hinge is at the back, the origin is the floor under the chest's middle.

const TIM := preload("res://game/world/gullet_timbers.gd")

enum { BOARDED, DUGOUT, COFFER, ARK }

const OAK := Color(0.78, 0.72, 0.66)
const OAK_DARK := Color(0.6, 0.55, 0.5)
const OAK_END := Color(0.9, 0.8, 0.68)       # end grain, paler
const CARVE := Color(0.3, 0.27, 0.24)        # the cut lines of the chip carving
const IRON := Color(0.17, 0.165, 0.16)
const IRON_HI := Color(0.26, 0.245, 0.23)    # rivet and stud heads, a touch brighter
const HOLLOW := Color(0.11, 0.095, 0.08)     # inside the chest
const OCHRE := Color(0.62, 0.3, 0.22)        # faded red paint (the ark)

static var _cache := {}


## {body: ArrayMesh, lid: ArrayMesh, hinge: Vector3, open_deg: float, size: Vector3 (collision box)}
static func build(kind: int) -> Dictionary:
	if _cache.has(kind):
		return _cache[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1150 + kind
	var d: Dictionary
	match kind:
		DUGOUT:
			d = _dugout(rng)
		COFFER:
			d = _coffer(rng)
		ARK:
			d = _ark(rng)
		_:
			d = _boarded(rng)
	_cache[kind] = d
	return d


# ---- the four chests ------------------------------------------------------------------------------

static func _boarded(rng: RandomNumberGenerator) -> Dictionary:
	var W := 1.2
	var D := 0.62
	var H := 0.66
	var b := TIM.Batch.new(rng)
	_stile_body(b, rng, W, D, H, 0.15, false)
	# Chip carving: a rose on each front stile's foot and two big roses on the upper front board.
	for s in [-1.0, 1.0]:
		_rose(b, Vector3(s * (W * 0.5 - 0.085), 0.26, D * 0.5 + 0.002), Vector3.BACK, 0.058)
		_rose(b, Vector3(s * 0.25, 0.53, D * 0.5 - 0.05 + 0.022), Vector3.BACK, 0.1)
	# A carved band of arcading along the lower front board: small round arches.
	for k in 7:
		var x := lerpf(-0.36, 0.36, k / 6.0)
		_arc(b, Vector3(x, 0.24, D * 0.5 - 0.05 + 0.022), Vector3.RIGHT, Vector3.UP, 0.05, 0.0, PI, 0.01, CARVE, 6)
		b.box(&"wood", Vector3(x - 0.05, 0.215, D * 0.5 - 0.028), Vector3(0.01, 0.05, 0.006), CARVE, Basis.IDENTITY, 0.0)
		b.box(&"wood", Vector3(x + 0.05, 0.215, D * 0.5 - 0.028), Vector3(0.01, 0.05, 0.006), CARVE, Basis.IDENTITY, 0.0)
	# The lock plate and keyhole under the lid's front edge.
	_lock_plate(b, Vector3(0, 0.57, D * 0.5 - 0.05 + 0.02), 0.13, 0.15)
	var hinge := Vector3(0, H, -D * 0.5)
	var lid := TIM.Batch.new(rng, -H)
	_flat_lid(lid, rng, W + 0.06, D + 0.04, 0.045)
	for sx in [-0.3, 0.3]:
		_strap_hinge(lid, sx, D + 0.04, 0.045, 0.42)
	_hasp(lid, Vector3(0, -0.035, D - 0.016))   # bent down under the lid's overhang onto the lock plate
	return {body = b.to_mesh(), lid = lid.to_mesh(), hinge = hinge, open_deg = -104.0, size = Vector3(W, 0.72, D)}


static func _dugout(rng: RandomNumberGenerator) -> Dictionary:
	var L := 1.32
	var hd := 0.32
	var top := 0.5
	var b := TIM.Batch.new(rng)
	# The log's section: flat sides, a rounded belly, the flat sawn top where the lid was split off.
	var body := PackedVector2Array([Vector2(hd, top), Vector2(hd, 0.25), Vector2(hd - 0.045, 0.11),
			Vector2(hd - 0.14, 0.03), Vector2(0.0, 0.0), Vector2(-hd + 0.14, 0.03), Vector2(-hd + 0.045, 0.11),
			Vector2(-hd, 0.25), Vector2(-hd, top)])
	_prism(b, &"wood", body, -L * 0.5, L * 0.5, OAK * 0.93, OAK_END)
	# The hollow, seen when the lid is up, and the rim of the walls round it.
	b.box(&"wood", Vector3(0, top + 0.002, 0), Vector3(L - 0.2, 0.004, hd * 2.0 - 0.12), HOLLOW, Basis.IDENTITY, 0.0)
	# Splits and the heart on the end grain.
	for s in [-1.0, 1.0]:
		var ex: float = s * (L * 0.5 + 0.002)
		var heart := Vector3(ex, 0.24, 0.0)
		for r in [0.06, 0.13, 0.2]:
			_arc(b, heart, Vector3(0, 0, -s), Vector3.UP, r, 0.0, TAU, 0.006, OAK_DARK * 0.8, 16)
		# Two drying cracks running out from the heart.
		for a in [rng.randf_range(0.3, 1.2), rng.randf_range(3.4, 4.4)]:
			var r := rng.randf_range(0.14, 0.22)
			b.box(&"wood", heart + Vector3(s * 0.002, sin(a), cos(a)) * Vector3(1, r * 0.5, r * 0.5), Vector3(0.004, 0.012, r), CARVE, Basis(Vector3.RIGHT, -a), 0.0)
		# A carry ring on each end.
		_ring(b, Vector3(s * (L * 0.5 + 0.035), 0.36, 0), Vector3(s, 0, 0), 0.06)
	# Two wedges under the belly so it does not rock.
	for s in [-1.0, 1.0]:
		b.box(&"wood", Vector3(s * 0.42, 0.035, 0), Vector3(0.14, 0.07, 0.46), OAK_DARK, Basis.IDENTITY, 0.1)
	# Wrapped iron bands (round the walls and belly, open over the top).
	for x in [-0.56, -0.2, 0.2, 0.56]:
		_band(b, body, x, 0.075, 0.014, true)
		for k in [1, 3, 5, 7]:
			var p := Vector3(x, body[k].y, body[k].x)
			var out := Vector3(0, body[k].y - 0.25, body[k].x).normalized()
			b.box(&"iron", p + out * 0.018, Vector3(0.03, 0.03, 0.03), IRON_HI, Basis.IDENTITY, 0.0)
	# Two locks.
	for sx in [-0.38, 0.38]:
		_lock_plate(b, Vector3(sx, 0.4, hd + 0.008), 0.12, 0.14)
	var hinge := Vector3(0, top, -hd)
	var lid := TIM.Batch.new(rng, -top)
	var lp := PackedVector2Array([Vector2(hd * 2.0, 0.0), Vector2(hd * 2.0 - 0.02, 0.05), Vector2(hd * 2.0 - 0.12, 0.1),
			Vector2(hd, 0.125), Vector2(0.12, 0.1), Vector2(0.02, 0.05), Vector2(0.0, 0.0)])
	_prism(lid, &"wood", lp, -L * 0.5, L * 0.5, OAK * 0.97, OAK_END)
	for x in [-0.56, -0.2, 0.2, 0.56]:
		_band(lid, lp, x, 0.075, 0.014, true)
	for sx in [-0.38, 0.38]:
		_hasp(lid, Vector3(sx, -0.05, hd * 2.0 + 0.02))
	return {body = b.to_mesh(), lid = lid.to_mesh(), hinge = hinge, open_deg = -100.0, size = Vector3(L, 0.64, hd * 2.0)}


static func _coffer(rng: RandomNumberGenerator) -> Dictionary:
	var W := 1.12
	var D := 0.66
	var H := 0.62
	var foot := 0.07
	var b := TIM.Batch.new(rng)
	# Oak box on four corner stiles (the stiles are its feet).
	b.box(&"wood", Vector3(0, foot + (H - foot) * 0.5, 0), Vector3(W - 0.04, H - foot, D - 0.04), OAK * 0.9, Basis.IDENTITY, 0.12)
	b.box(&"wood", Vector3(0, H + 0.002, 0), Vector3(W - 0.16, 0.004, D - 0.16), HOLLOW, Basis.IDENTITY, 0.0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.box(&"wood", Vector3(sx * (W * 0.5 - 0.045), H * 0.5, sz * (D * 0.5 - 0.045)), Vector3(0.09, H, 0.09), OAK_DARK, Basis.IDENTITY, 0.12)
			# Corner angle irons over each stile.
			b.box(&"iron", Vector3(sx * (W * 0.5 + 0.002), H * 0.5 + 0.02, sz * (D * 0.5 - 0.04)), Vector3(0.008, H - 0.04, 0.09), IRON, Basis.IDENTITY, 0.0)
			b.box(&"iron", Vector3(sx * (W * 0.5 - 0.04), H * 0.5 + 0.02, sz * (D * 0.5 + 0.002)), Vector3(0.09, H - 0.04, 0.008), IRON, Basis.IDENTITY, 0.0)
	# Bands all round, low and at the rim.
	for y in [foot + 0.05, H - 0.03]:
		b.box(&"iron", Vector3(0, y, 0), Vector3(W + 0.012, 0.055, D + 0.012), IRON, Basis.IDENTITY, 0.0)
		for k in 9:
			var x := lerpf(-W * 0.5 + 0.12, W * 0.5 - 0.12, k / 8.0)
			b.box(&"iron", Vector3(x, y, D * 0.5 + 0.009), Vector3(0.024, 0.024, 0.012), IRON_HI, Basis.IDENTITY, 0.0)
	# Front straps ending in ram's horns above the low band; three locks between them.
	var fz := D * 0.5 + 0.007
	for sx in [-0.44, -0.15, 0.15, 0.44]:
		b.box(&"iron", Vector3(sx, (H - 0.03 + 0.22) * 0.5, fz), Vector3(0.05, H - 0.03 - 0.22, 0.01), IRON, Basis.IDENTITY, 0.0)
		_horns(b, Vector3(sx, 0.22, fz), Vector3.DOWN, Vector3.BACK, 0.045)
		for y in [0.3, 0.42]:
			b.box(&"iron", Vector3(sx, y, fz + 0.005), Vector3(0.022, 0.022, 0.01), IRON_HI, Basis.IDENTITY, 0.0)
	for sx in [-0.295, 0.0, 0.295]:
		_lock_plate(b, Vector3(sx, 0.48, fz + 0.002), 0.11, 0.14)
	# Ends: two straps with horns and a carry ring; back: the hinge straps.
	for s in [-1.0, 1.0]:
		var ex: float = s * (W * 0.5 + 0.007)
		for sz in [-0.13, 0.13]:
			b.box(&"iron", Vector3(ex, (H - 0.03 + 0.22) * 0.5, sz), Vector3(0.01, H - 0.03 - 0.22, 0.05), IRON, Basis.IDENTITY, 0.0)
			_horns(b, Vector3(ex, 0.22, sz), Vector3.DOWN, Vector3(s, 0, 0), 0.04)
		_ring(b, Vector3(s * (W * 0.5 + 0.03), 0.42, 0), Vector3(s, 0, 0), 0.065)
	for sx in [-0.295, 0.0, 0.295]:
		b.box(&"iron", Vector3(sx, H - 0.12, -D * 0.5 - 0.007), Vector3(0.06, 0.2, 0.01), IRON, Basis.IDENTITY, 0.0)
		_horns(b, Vector3(sx, H - 0.22, -D * 0.5 - 0.007), Vector3.DOWN, Vector3.FORWARD, 0.035)
	var hinge := Vector3(0, H, -D * 0.5)
	var lid := TIM.Batch.new(rng, -H)
	var LD := D + 0.03
	lid.box(&"wood", Vector3(0, 0.03, LD * 0.5), Vector3(W + 0.03, 0.06, LD), OAK * 0.92, Basis.IDENTITY, 0.0)
	lid.box(&"wood", Vector3(0, 0.07, LD * 0.5), Vector3(W - 0.05, 0.03, LD - 0.08), OAK * 0.88, Basis.IDENTITY, 0.0)
	# The iron rim round the lid's edge.
	lid.box(&"iron", Vector3(0, 0.03, LD * 0.5), Vector3(W + 0.042, 0.04, LD + 0.012), IRON, Basis.IDENTITY, 0.0)
	# Three straps over the lid from the hinges to the hasps, studded, horns spreading at the back.
	for sx in [-0.295, 0.0, 0.295]:
		lid.box(&"iron", Vector3(sx, 0.088, LD * 0.5), Vector3(0.055, 0.008, LD - 0.06), IRON, Basis.IDENTITY, 0.0)
		for k in 4:
			lid.box(&"iron", Vector3(sx, 0.094, lerpf(0.12, LD - 0.08, k / 3.0)), Vector3(0.022, 0.012, 0.022), IRON_HI, Basis.IDENTITY, 0.0)
		_horns(lid, Vector3(sx, 0.089, 0.05), Vector3.FORWARD, Vector3.UP, 0.04)
		_hasp(lid, Vector3(sx, -0.04, D + 0.018))
	# A cross-strap near the front edge, joining the three.
	lid.box(&"iron", Vector3(0, 0.088, LD - 0.1), Vector3(W - 0.12, 0.008, 0.045), IRON, Basis.IDENTITY, 0.0)
	return {body = b.to_mesh(), lid = lid.to_mesh(), hinge = hinge, open_deg = -100.0, size = Vector3(W, 0.76, D)}


static func _ark(rng: RandomNumberGenerator) -> Dictionary:
	var W := 1.04
	var D := 0.58
	var H := 0.58
	var b := TIM.Batch.new(rng)
	_stile_body(b, rng, W, D, H, 0.14, true)
	for s in [-1.0, 1.0]:
		_rose(b, Vector3(s * 0.22, 0.38, D * 0.5 - 0.05 + 0.022), Vector3.BACK, 0.11)
		# Iron straps up each front stile and over the corners.
		b.box(&"iron", Vector3(s * (W * 0.5 - 0.085), H * 0.5 + 0.08, D * 0.5 + 0.005), Vector3(0.05, H - 0.16, 0.01), IRON, Basis.IDENTITY, 0.0)
		_horns(b, Vector3(s * (W * 0.5 - 0.085), 0.24, D * 0.5 + 0.005), Vector3.DOWN, Vector3.BACK, 0.035)
	_lock_plate(b, Vector3(0, 0.49, D * 0.5 - 0.05 + 0.02), 0.12, 0.14)
	var hinge := Vector3(0, H, -D * 0.5)
	var lid := TIM.Batch.new(rng, -H)
	var LD := D + 0.04
	var rh := 0.25
	# The roof: a solid gable, painted, with roof boards overhanging it.
	var gp := PackedVector2Array([Vector2(LD, 0.0), Vector2(LD * 0.5, rh), Vector2(0.0, 0.0)])
	_prism(lid, &"wood", gp, -W * 0.5 - 0.01, W * 0.5 + 0.01, _paint(rng), _paint(rng))
	var slope := Vector2(LD * 0.5, rh)
	var tilt := atan2(rh, LD * 0.5)
	var blen := slope.length() + 0.04
	for s in [-1.0, 1.0]:
		var nrm := Vector3(0, LD * 0.5, s * rh).normalized()
		var mid := Vector3(0, rh * 0.5, LD * 0.5 + s * LD * 0.25)
		lid.box(&"wood", mid + nrm * 0.016, Vector3(W + 0.08, 0.03, blen), OAK * 0.95, Basis(Vector3.RIGHT, s * tilt), 0.0)
		# Iron straps down each slope, over the hinges and the hasp.
		for sx in [-0.3, 0.3]:
			lid.box(&"iron", mid + nrm * 0.034 + Vector3(sx, 0, 0), Vector3(0.05, 0.008, blen - 0.02), IRON, Basis(Vector3.RIGHT, s * tilt), 0.0)
		# Roses on the gable ends.
		_rose(lid, Vector3(s * (W * 0.5 + 0.012), rh * 0.36, LD * 0.5), Vector3(s, 0, 0), 0.065)
	# The iron ridge and its finials.
	lid.box(&"iron", Vector3(0, rh + 0.03, LD * 0.5), Vector3(W + 0.1, 0.03, 0.045), IRON, Basis.IDENTITY, 0.0)
	for s in [-1.0, 1.0]:
		lid.blob(&"iron", Vector3(s * (W * 0.5 + 0.05), rh + 0.065, LD * 0.5), Vector3(0.028, 0.045, 0.028), IRON_HI, 0.0)
	lid.blob(&"iron", Vector3(0, rh + 0.06, LD * 0.5), Vector3(0.025, 0.035, 0.025), IRON_HI, 0.0)
	_hasp(lid, Vector3(0, -0.035, D - 0.022))
	return {body = b.to_mesh(), lid = lid.to_mesh(), hinge = hinge, open_deg = -100.0, size = Vector3(W, 0.9, D)}


# ---- shared parts ---------------------------------------------------------------------------------

## A plank-and-stile box: four wide uprights that are also the feet, two boards a side pegged between them,
## a floor inside at `foot`. Open at the top (the lid closes it). `painted`: boards in faded ochre.
static func _stile_body(b: TIM.Batch, rng: RandomNumberGenerator, W: float, D: float, H: float, foot: float, painted: bool) -> void:
	var sw := 0.17
	var st := 0.07
	var inset := 0.05                     # the boards sit behind the stiles' faces
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var c := Vector3(sx * (W * 0.5 - sw * 0.5), H * 0.5, sz * (D * 0.5 - st * 0.5))
			b.box(&"wood", c, Vector3(sw, H, st), OAK * rng.randf_range(0.88, 0.98), Basis.IDENTITY, 0.15)
			# The foot's chamfer: a darker slip at the floor.
			b.box(&"wood", c + Vector3(0, -H * 0.5 + 0.02, 0), Vector3(sw + 0.004, 0.04, st + 0.004), OAK_DARK * 0.85, Basis.IDENTITY, 0.0)
	var bw := W - 2.0 * sw + 0.04
	var mid := foot + (H - foot) * 0.5
	for sz in [-1.0, 1.0]:
		var z: float = sz * (D * 0.5 - inset)
		for k in 2:
			var y0 := foot + (H - foot) * 0.5 * k
			var col := _paint(rng) if painted else OAK * rng.randf_range(0.86, 1.0)
			b.box(&"wood", Vector3(0, y0 + (H - foot) * 0.25, z), Vector3(bw, (H - foot) * 0.5 - 0.004, 0.04), col, Basis.IDENTITY, 0.1)
		# Pegs through the stiles into the board ends.
		for sx in [-1.0, 1.0]:
			for y in [foot + 0.06, mid - 0.06, mid + 0.06, H - 0.06]:
				b.box(&"wood", Vector3(sx * (W * 0.5 - sw + 0.04), y, sz * (D * 0.5 + 0.002)), Vector3(0.022, 0.022, 0.004), CARVE, Basis.IDENTITY, 0.0)
	# The two ends: boards between the front and back stiles.
	for sx in [-1.0, 1.0]:
		var col := _paint(rng) if painted else OAK * rng.randf_range(0.86, 1.0)
		b.box(&"wood", Vector3(sx * (W * 0.5 - 0.04), mid, 0), Vector3(0.04, H - foot, D - 2.0 * st + 0.02), col, Basis.IDENTITY, 0.1)
		_ring(b, Vector3(sx * (W * 0.5 - 0.01), H - 0.17, 0), Vector3(sx, 0, 0), 0.055)
	# The floor and the dark inside.
	b.box(&"wood", Vector3(0, foot + 0.015, 0), Vector3(W - 0.1, 0.03, D - 0.1), HOLLOW * 1.6, Basis.IDENTITY, 0.0)


## A flat lid in its hinge's space (the hinge runs along X at the origin, the lid reaches to +Z): one thick
## board with a clamp across each end grain.
static func _flat_lid(b: TIM.Batch, rng: RandomNumberGenerator, W: float, D: float, t: float) -> void:
	b.box(&"wood", Vector3(0, t * 0.5, D * 0.5), Vector3(W - 0.12, t, D), OAK * rng.randf_range(0.9, 0.98), Basis.IDENTITY, 0.0)
	b.box(&"wood", Vector3(0, t + 0.001, D * 0.52), Vector3(W - 0.12, 0.002, 0.008), CARVE, Basis.IDENTITY, 0.0)  # the board's join
	for s in [-1.0, 1.0]:
		b.box(&"wood", Vector3(s * (W * 0.5 - 0.06), t * 0.5 + 0.003, D * 0.5), Vector3(0.12, t + 0.006, D), OAK_DARK, Basis.IDENTITY, 0.0)
		for z in [0.1, D * 0.5, D - 0.1]:
			b.box(&"wood", Vector3(s * (W * 0.5 - 0.06), t + 0.008, z), Vector3(0.022, 0.004, 0.022), CARVE, Basis.IDENTITY, 0.0)


## A strap hinge on a flat lid at x: the strap runs forward from the back edge and ends in ram's horns, and
## its knuckle wraps the back edge.
static func _strap_hinge(b: TIM.Batch, x: float, D: float, t: float, length: float) -> void:
	b.box(&"iron", Vector3(x, t + 0.004, length * 0.5), Vector3(0.05, 0.008, length), IRON, Basis.IDENTITY, 0.0)
	_horns(b, Vector3(x, t + 0.005, length), Vector3.BACK, Vector3.UP, 0.04)
	b.box(&"iron", Vector3(x, t * 0.5, -0.006), Vector3(0.06, t + 0.02, 0.014), IRON, Basis.IDENTITY, 0.0)
	b.pole(&"iron", Vector3(x - 0.04, 0.0, -0.012), Vector3(x + 0.04, 0.0, -0.012), 0.014, 0.014, IRON, 6, 0.0)
	for z in [0.08, 0.2, 0.32]:
		b.box(&"iron", Vector3(x, t + 0.009, z), Vector3(0.02, 0.008, 0.02), IRON_HI, Basis.IDENTITY, 0.0)


## A hasp hanging from the lid's front edge (its top at `at`): a flat bar with a slot and a ring at its foot.
static func _hasp(b: TIM.Batch, at: Vector3) -> void:
	b.box(&"iron", at + Vector3(0, -0.04, 0), Vector3(0.045, 0.12, 0.012), IRON, Basis.IDENTITY, 0.0)
	b.box(&"iron", at + Vector3(0, -0.07, 0.007), Vector3(0.016, 0.04, 0.004), Color(0.05, 0.05, 0.05), Basis.IDENTITY, 0.0)
	b.box(&"iron", at + Vector3(0, 0.02, -0.002), Vector3(0.06, 0.03, 0.016), IRON_HI, Basis.IDENTITY, 0.0)


## A lock plate centred at `c` on a front face: an iron plate with a keyhole and four rivets.
static func _lock_plate(b: TIM.Batch, c: Vector3, w: float, h: float) -> void:
	b.box(&"iron", c, Vector3(w, h, 0.012), IRON, Basis.IDENTITY, 0.0)
	b.box(&"iron", c + Vector3(0, -0.02, 0.007), Vector3(0.016, 0.045, 0.004), Color(0.03, 0.03, 0.03), Basis.IDENTITY, 0.0)
	b.box(&"iron", c + Vector3(0, 0.008, 0.007), Vector3(0.026, 0.026, 0.004), Color(0.03, 0.03, 0.03), Basis.IDENTITY, 0.0)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			b.box(&"iron", c + Vector3(sx * (w * 0.5 - 0.018), sy * (h * 0.5 - 0.018), 0.008), Vector3(0.018, 0.018, 0.008), IRON_HI, Basis.IDENTITY, 0.0)


## A drop ring for carrying, on a face whose outward normal is `n` (a staple and a hanging ring).
static func _ring(b: TIM.Batch, c: Vector3, n: Vector3, r: float) -> void:
	b.box(&"iron", c + Vector3(0, r * 0.15, 0), Vector3(0.03, 0.05, 0.03), IRON, Basis.IDENTITY, 0.0)
	var u := Vector3.UP.cross(n).normalized()
	_arc(b, c + n * 0.015 - Vector3(0, r, 0), u, Vector3.UP, r, 0.0, TAU, 0.014, IRON, 10, n)


## A pair of ram's-horn scrolls where a strap ends: `w` is the way the strap runs (the horns curl back from
## its end), `n` the face's outward normal, `r` the horn's size.
static func _horns(b: TIM.Batch, end: Vector3, w: Vector3, n: Vector3, r: float) -> void:
	var u := w.cross(n).normalized()
	_spiral(b, end + u * r, u, w, r, PI, -PI * 1.55, 0.016, n)
	_spiral(b, end - u * r, u, w, r, 0.0, PI * 1.55, 0.016, n)


## An iron scroll drawn on a face: from angle a0, sweeping `sweep`, its radius shrinking to 40 percent.
static func _spiral(b: TIM.Batch, c: Vector3, u: Vector3, v: Vector3, r: float, a0: float, sweep: float, t: float, n: Vector3) -> void:
	var segs := 9
	var prev := c + (u * cos(a0) + v * sin(a0)) * r
	for i in range(1, segs + 1):
		var f := float(i) / segs
		var a := a0 + sweep * f
		var rr := r * (1.0 - 0.6 * f)
		var p := c + (u * cos(a) + v * sin(a)) * rr
		_seg(b, &"iron", prev, p, t * (1.0 - 0.4 * f), 0.008, n, IRON)
		prev = p


## A drawn arc (carved line or iron) of radius r round c on the face spanned by u and v.
static func _arc(b: TIM.Batch, c: Vector3, u: Vector3, v: Vector3, r: float, a0: float, sweep: float, t: float,
		col: Color, segs := 8, n := Vector3.ZERO) -> void:
	var nn := u.cross(v).normalized() if n == Vector3.ZERO else n
	var key := &"iron" if col == IRON else &"wood"
	var prev := c + (u * cos(a0) + v * sin(a0)) * r
	for i in range(1, segs + 1):
		var a := a0 + sweep * float(i) / segs
		var p := c + (u * cos(a) + v * sin(a)) * r
		_seg(b, key, prev, p, t, 0.006 if key == &"wood" else 0.012, nn, col)
		prev = p


## A thin flat bar from p to q lying on a face with outward normal n: width t across, depth d out of the face.
static func _seg(b: TIM.Batch, key: StringName, p: Vector3, q: Vector3, t: float, d: float, n: Vector3, col: Color) -> void:
	var dir := q - p
	var len := dir.length()
	if len < 0.0005:
		return
	var x := dir / len
	var z := n.normalized()
	var y := z.cross(x)
	b.box(key, (p + q) * 0.5, Vector3(len + t * 0.6, t, d), col, Basis(x, y, z), 0.0)


## A compass-drawn six-petal rose (hexafoil), chip-carved: the circle and six arcs of the same radius
## centred on it, as cut lines. On a face with outward normal n.
static func _rose(b: TIM.Batch, c: Vector3, n: Vector3, R: float) -> void:
	var v := Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD
	var u := v.cross(n).normalized()
	v = n.cross(u).normalized()
	var lift := c + n * 0.003
	_arc(b, lift, u, v, R, 0.0, TAU, 0.009, CARVE, 18, n)
	_arc(b, lift, u, v, R * 1.14, 0.0, TAU, 0.006, CARVE, 18, n)
	for k in 6:
		var a := TAU * k / 6.0
		var pc := lift + (u * cos(a) + v * sin(a)) * R
		_arc(b, pc, u, v, R, a + PI - PI / 3.0, PI * 2.0 / 3.0, 0.008, CARVE, 6, n)


## An iron band wrapped round a prism section `pts` (Vector2(z, y), as in _prism) at x, width w, thickness t.
## `open_top`: no band across the closing edge (from the last point back to the first).
static func _band(b: TIM.Batch, pts: PackedVector2Array, x: float, w: float, t: float, open_top: bool) -> void:
	var cen := Vector2.ZERO
	for p in pts:
		cen += p
	cen /= pts.size()
	var n := pts.size()
	for i in (n - 1 if open_top else n):
		var p := pts[i]
		var q := pts[(i + 1) % n]
		var a := Vector3(x, p.y, p.x)
		var e := Vector3(x, q.y, q.x)
		var dir := e - a
		var len := dir.length()
		if len < 0.001:
			continue
		var m2 := (p + q) * 0.5
		var out := Vector3(0, m2.y - cen.y, m2.x - cen.x)
		var side := Vector3.RIGHT.cross(dir / len)
		if side.dot(out) < 0.0:
			side = -side
		b.box(&"iron", (a + e) * 0.5 + side * t * 0.5, Vector3(w, len + t, t), IRON,
				Basis(Vector3.RIGHT, side.cross(Vector3.RIGHT), side), 0.0)


## A solid prism along X from x0 to x1 with the convex section `pts` (each point is Vector2(z, y)).
## The two ends get `cap` (end grain).
static func _prism(b: TIM.Batch, key: StringName, pts: PackedVector2Array, x0: float, x1: float, col: Color, cap: Color) -> void:
	var s: TIM.Slot = b.slot(key)
	var cen := Vector2.ZERO
	for p in pts:
		cen += p
	cen /= pts.size()
	var n := pts.size()
	for i in n:
		var p := pts[i]
		var q := pts[(i + 1) % n]
		var m2 := (p + q) * 0.5
		var out := Vector3(0, m2.y - cen.y, m2.x - cen.x)
		var a := Vector3(x0, p.y, p.x)
		var bb := Vector3(x1, p.y, p.x)
		var c := Vector3(x1, q.y, q.x)
		var d := Vector3(x0, q.y, q.x)
		_tri(s, a, bb, c, out, col)
		_tri(s, a, c, d, out, col)
	for i in range(1, n - 1):
		var p0 := pts[0]
		var p1 := pts[i]
		var p2 := pts[i + 1]
		_tri(s, Vector3(x0, p0.y, p0.x), Vector3(x0, p1.y, p1.x), Vector3(x0, p2.y, p2.x), Vector3.LEFT, cap)
		_tri(s, Vector3(x1, p0.y, p0.x), Vector3(x1, p1.y, p1.x), Vector3(x1, p2.y, p2.x), Vector3.RIGHT, cap)


## One flat-shaded triangle facing `outward` (Godot draws the clockwise side, as in Batch._tri).
static func _tri(s: TIM.Slot, a: Vector3, b: Vector3, c: Vector3, outward: Vector3, col: Color) -> void:
	var cr := (b - a).cross(c - a)
	if cr.length() < 0.0000001:
		return
	var nn := cr.normalized()
	if nn.dot(outward) < 0.0:
		nn = -nn
	if cr.normalized().dot(nn) > 0.0:
		var t := b
		b = c
		c = t
	var base := s.v.size()
	for p in [a, b, c]:
		s.v.append(p)
		s.n.append(nn)
		s.c.append(Color(col.r, col.g, col.b, 1.0))
	s.i.append(base)
	s.i.append(base + 1)
	s.i.append(base + 2)


## Faded red ochre over oak, a little different board to board.
static func _paint(rng: RandomNumberGenerator) -> Color:
	var c := OCHRE.lerp(OAK * 0.8, rng.randf_range(0.15, 0.4))
	c.a = 1.0
	return c
