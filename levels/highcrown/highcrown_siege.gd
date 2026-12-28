extends "res://levels/highcrown/highcrown_yards.gd"
## The Siege Lines: the Order's war camp in front of Highcrown (HIGHCROWN_FORTRESS_PLAN.md, "The Siege Lines as an
## army's camp"). The White Knights defend their own walls here, so every engine faces SOUTH, away from the castle.
## Zone metres, x east, z south. From the field to the wall: engines and wagon lines (z 163..190), the outer palisade
## (160), its trench (153), stakes (147), the sleeping and command tents (137..144), the inner palisade (135), the
## crossbowmen's ground (121..134), the inner trench (119), stakes (108), the barbican.
## castle_works.gd still builds the solid shape of the palisades, stakes, engines and cover (layout SIEGE_LOOKS); this
## file draws them, and builds what is new. Uses the yards' pieces (highcrown_yards.gd), built once and then loaded.

const YARDS := "res://levels/highcrown/highcrown_yards.gd"
const PROP := "res://assets/props/"
const WATTLE := Color(0.46, 0.44, 0.4)


func _ready() -> void:
	super()
	var s := get_node_or_null(^"YardSounds")   # the yards' own, not the camp's
	if s:
		s.free()


func scene_key() -> String:
	var k := super()
	return "" if k == "" else BakeCache.key([YARDS], [k])


func _areas() -> void:
	for p: Array in L.PALISADES:
		_palisade(p[0], p[1])
	for s: Array in L.STAKES:
		_stake_row(s[0], s[1])
	for e: Array in L.ENGINES:
		_engine(e[0], e[1], e[2], e[3])
	for z: float in [118.8, 153.0]:
		for s: float in [-1.0, 1.0]:
			_trench(s, z)
	for q: Vector2 in [Vector2(-44, 153), Vector2(44, 153), Vector2(-60, 118.8), Vector2(60, 118.8)]:
		_crossing(q.x, q.y)
	for q: Vector2 in [Vector2(-15.6, 131.7), Vector2(15.6, 131.7), Vector2(-15.8, 157.6), Vector2(15.8, 157.6)]:
		_watchtower(q.x, q.y)
	_road()
	_command()
	_sleeping_lines()
	_bow_line()
	_engine_yard()
	_horse_lines()
	_wagon_park()
	_east_field()


# ---- defences ------------------------------------------------------------------------

## A palisade of split and pointed trunks, no two alike, on two lashed rails; earth packed against the outside; on the
## inside, by turns, a fighting step to stand on and a stretch of raking props. The short funnel by the road has rails only.
func _palisade(a: Vector2, b: Vector2) -> void:
	var len_ := a.distance_to(b)
	var d := (b - a) / len_
	var inn := Vector2(d.y, -d.x)   # toward the castle (north) for a run west to east
	if inn.y > 0.0:
		inn = -inn
	var barks: Array = [_ym("oak_weathered", Color(0.8, 0.76, 0.72)), _ym("oak_stained", Color(0.82, 0.78, 0.74)), _ym("oak_weathered", Color(0.6, 0.56, 0.52))]
	var n := int(len_ / 0.43)
	for k in n:
		var p := a.lerp(b, (k + 0.5) / n) + inn * _rng.randf_range(-0.05, 0.05)
		var m: Material = barks[_rng.randi() % 3]
		var r := _rng.randf_range(0.2, 0.26)
		var h := _rng.randf_range(2.7, 3.35)
		var lean := Basis(Vector3.RIGHT, _rng.randf_range(-0.035, 0.035)) * Basis(Vector3.BACK, _rng.randf_range(-0.03, 0.03)) * Basis(Vector3.UP, _rng.randf() * TAU)
		var foot := _at(p.x, p.y, -0.4)
		_frustum(m, foot, r, r * 0.9, h + 0.4, 7, lean)
		_frustum(_ym("goods_sawn", Color(0.5, 0.45, 0.4)), foot + lean * Vector3(0, h + 0.4, 0), r * 0.9, 0.02, _rng.randf_range(0.4, 0.6), 7, lean)
	var oak := _ym("oak_stained")
	var bays := maxi(1, roundi(len_ / 4.4))
	for k in bays:
		var p := a.lerp(b, float(k) / bays) + inn * 0.3
		var q := a.lerp(b, float(k + 1) / bays) + inn * 0.3
		for y: float in [1.0, 2.15]:
			_tube(oak, _at(p.x, p.y, y), _at(q.x, q.y, y + 0.04), 0.085, 6)
			var c := p.lerp(q, 0.5)
			_tube(_ym("rope"), _at(c.x - d.x * 0.07, c.y - d.y * 0.07, y + 0.02), _at(c.x + d.x * 0.07, c.y + d.y * 0.07, y + 0.02), 0.12, 6)
	if len_ < 20.0:
		return
	# Earth banked against the outside, so nobody gets a pick under it.
	var soil := _ym("goods_mud", Color(0.75, 0.7, 0.62))
	for k in bays:
		var p := a.lerp(b, float(k) / bays)
		var q := a.lerp(b, float(k + 1) / bays)
		var up0 := 0.34 + 0.12 * sin(k * 2.3)
		var up1 := 0.34 + 0.12 * sin((k + 1) * 2.3)
		var e0 := p - inn * (0.85 + 0.15 * sin(k * 1.3))
		var e1 := q - inn * (0.85 + 0.15 * sin((k + 1) * 1.3))
		_sheet(soil, _at(p.x, p.y, up0), _at(e0.x, e0.y, -0.05), _at(e1.x, e1.y, -0.05), _at(q.x, q.y, up1), Vector3.UP)
	var seg := 0
	var t := 4.0
	while t + 9.0 < len_:
		var run := minf(9.0, len_ - t - 3.0)
		if seg % 2 == 0:
			_fighting_step(a + d * t, a + d * (t + run), inn)
		else:
			for k in 3:
				var p := a + d * (t + run * (k + 0.5) / 3.0)
				var f := p + inn * 1.5
				_beam(oak, _at(f.x, f.y, -0.1), _at(p.x + inn.x * 0.25, p.y + inn.y * 0.25, 2.2), 0.15)
				_box(oak, Transform3D(Basis(), _at(f.x, f.y, 0.1)), Vector3(0.13, 0.5, 0.13), false)
		seg += 1
		t += run + 1.4


## The step behind a palisade the crossbowmen stand on: planks over a bank of logs, what they fight with beside them.
func _fighting_step(a: Vector2, b: Vector2, inn: Vector2) -> void:
	var len_ := a.distance_to(b)
	var c := a.lerp(b, 0.5) + inn * 0.92
	var yaw := Basis(Vector3.UP, -(b - a).angle())
	var y := _h(c.x, c.y)
	_collision_box(Transform3D(yaw, Vector3(c.x, y + 0.15, c.y)), Vector3(len_, 0.5, 1.15))
	for k in 5:
		_box(_ym("oak_weathered", Color(0.8, 0.77, 0.72) if k % 2 else Color.WHITE), Transform3D(yaw, Vector3(c.x, y + 0.36, c.y) + yaw * Vector3(_rng.randf_range(-0.1, 0.1), 0, (k - 2) * 0.23)), Vector3(len_, 0.08, 0.215), false)
	var e := c + inn * 0.5
	var da := (b - a) * 0.5
	for l in 2:
		_tube(_ym("oak_stained"), Vector3(e.x - da.x, y + 0.07 + l * 0.17, e.y - da.y), Vector3(e.x + da.x, y + 0.07 + l * 0.17, e.y + da.y), 0.095, 6)
	var j := 0
	for q: float in [0.18, 0.5, 0.82]:
		var p := a.lerp(b, q)
		j += 1
		match (j + absi(int(a.x))) % 3:
			0:   # spears stood ready
				for s in 3:
					var f := p + (b - a).normalized() * (s * 0.17) + inn * 0.85
					var top := p + (b - a).normalized() * (s * 0.2) + inn * 0.38
					_tube(_ym("oak_weathered"), Vector3(f.x, y + 0.4, f.y), Vector3(top.x, y + 2.75, top.y), 0.022, 5)
					_frustum(IRON, Vector3(top.x, y + 2.72, top.y), 0.045, 0.0, 0.3, 5)
			1:   # a tub of bolts
				_barrel_at(Vector3(p.x + inn.x * 1.0, y + 0.4, p.y + inn.y * 1.0), 0.2, 0.42)
				for s in 7:
					var o := Vector3(cos(s * 0.9), 0, sin(s * 0.9)) * 0.1
					var f := Vector3(p.x + inn.x, y + 0.5, p.y + inn.y) + o
					_tube(_ym("oak_weathered"), f, f + o * 0.5 + Vector3.UP * 0.55, 0.012, 4)
					_box(CLOTH, Transform3D(Basis(Vector3.UP, s * 0.9), f + o * 0.5 + Vector3.UP * 0.52), Vector3(0.05, 0.1, 0.008), false)


## Sharpened stakes through a log, crossed two ways, in lengths a crew can drag (the frise in front of each line).
func _stake_row(a: Vector2, b: Vector2) -> void:
	var len_ := a.distance_to(b)
	var d := (b - a) / len_
	var side := Vector3(-d.y, 0, d.x)
	var along := Vector3(d.x, 0, d.y)
	var n := maxi(1, roundi(len_ / 4.8))
	var log_m := _ym("oak_stained")
	var raw := _ym("oak_weathered", Color(0.85, 0.8, 0.74))
	for k in n:
		var w := len_ / n - 0.35
		var c := a.lerp(b, (k + 0.5) / n)
		var turn := Basis(Vector3.UP, _rng.randf_range(-0.05, 0.05))
		var ax := turn * along
		var up := 0.78 + _rng.randf_range(-0.05, 0.05)
		var l0 := c - Vector2(ax.x, ax.z) * w * 0.5
		var l1 := c + Vector2(ax.x, ax.z) * w * 0.5
		var p0 := _at(l0.x, l0.y, up)
		var p1 := _at(l1.x, l1.y, up)
		_tube(log_m, p0, p1, 0.13, 7)
		var m := int(w / 0.42)
		for i in m:
			var p := p0.lerp(p1, (i + 0.5) / m)
			var s := 1.0 if i % 2 else -1.0
			var dir := (side * s * 0.95 + Vector3.UP * 0.82 + ax * _rng.randf_range(-0.12, 0.12)).normalized()
			var foot := p - dir * 1.12
			var y := yaw_basis(dir)
			_frustum(raw, foot, 0.055, 0.05, 1.95, 6, y)
			_frustum(_ym("goods_sawn", Color(0.62, 0.56, 0.5)), foot + dir * 1.95, 0.05, 0.0, 0.32, 6, y)


## A basis whose y runs along `dir`.
static func yaw_basis(dir: Vector3) -> Basis:
	var x := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
	return Basis(x, dir, x.cross(dir))


## The trench's sides held with woven hurdles behind stakes, duckboards along its floor. `s`: -1 west of the road, 1 east.
func _trench(s: float, z: float) -> void:
	var wattle := _ym("wicker", WATTLE)
	var stake := _ym("oak_weathered")
	var x := 12.0
	var k := 0
	while x < 98.0:
		var w := 2.5
		var c := s * (x + w * 0.5)
		for side: float in [-1.0, 1.0]:
			if k % 7 == 5 and side > 0.0:   # here and there the earth has come down and nobody has mended it
				continue
			var lo := _at(c, z + side * 1.35, 0.1)
			var hi := _at(c, z + side * 2.45, 0.16)
			var v := hi - lo
			var up := v.normalized()
			var nrm := Vector3.RIGHT.cross(up).normalized()
			if nrm.y < 0.0:
				nrm = -nrm
			var b := Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up))
			_box(wattle, Transform3D(b, (lo + hi) * 0.5), Vector3(w - 0.05, v.length(), 0.07), false)
			_box(_ym("goods_twigs", Color(0.4, 0.37, 0.33)), Transform3D(b, hi), Vector3(w, 0.09, 0.13), false)
			for q: float in [-0.95, 0.15, 1.05]:
				_tube(stake, lo + Vector3(q, -0.1, 0) + nrm * 0.06, hi + Vector3(q, 0, 0) + nrm * 0.06 + up * _rng.randf_range(0.12, 0.35), 0.045, 5)
		var g := _at(c, z, 0.07)
		for q: float in [-0.3, 0.3]:
			_box(stake, Transform3D(Basis(), g + Vector3(0, -0.02, q)), Vector3(w, 0.07, 0.08), false)
		for i in 8:
			if (i + k * 3) % 11 == 4:
				continue
			_box(_ym("oak_weathered", Color(0.62, 0.58, 0.52)), Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.05, 0.05)), g + Vector3((i - 3.5) * 0.31, 0.04, 0)), Vector3(0.2, 0.04, 0.84), false)
		x += w
		k += 1


## Planks over a trench, level with the ground: a way across for the crews.
func _crossing(x: float, z: float) -> void:
	var y := maxf(_h(x, z - 3.4), _h(x, z + 3.4)) + 0.03
	_collision_box(Transform3D(Basis(), Vector3(x, y - 0.1, z)), Vector3(2.4, 0.2, 7.0))
	for s: float in [-0.85, 0.85]:
		_tube(_ym("oak_stained"), Vector3(x + s, y - 0.17, z - 3.5), Vector3(x + s, y - 0.17, z + 3.5), 0.13, 7)
	for k in 24:
		_box(_ym("oak_weathered", Color(0.75, 0.71, 0.65) if k % 3 else Color(0.95, 0.9, 0.84)), Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.03, 0.03)), Vector3(x + _rng.randf_range(-0.06, 0.06), y - 0.03, z + (k - 11.5) * 0.29)), Vector3(2.4, 0.07, 0.26), false)


## A timber lookout behind a palisade: four raking legs, a boarded box under a shingle hat, a ladder, a fire basket.
func _watchtower(x: float, z: float) -> void:
	var g := _h(x, z)
	var c := Vector3(x, g, z)
	var oak := _ym("oak_stained")
	var raw := _ym("oak_weathered")
	var deck := 4.7
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_beam(oak, c + Vector3(sx * 1.4, -0.3, sz * 1.4), c + Vector3(sx * 1.12, deck + 2.6, sz * 1.12), 0.24)
			_collision_box(Transform3D(Basis(), c + Vector3(sx * 1.32, 1.6, sz * 1.32)), Vector3(0.3, 3.4, 0.3))
	for s: float in [-1.0, 1.0]:   # crossed braces on all four sides
		_beam(raw, c + Vector3(-1.32, 0.5, s * 1.38), c + Vector3(1.2, deck - 0.6, s * 1.22), 0.12)
		_beam(raw, c + Vector3(1.32, 0.5, s * 1.38), c + Vector3(-1.2, deck - 0.6, s * 1.22), 0.12)
		if s > 0.0 or x > 0.0:
			_beam(raw, c + Vector3(s * 1.38, 0.5, -1.32), c + Vector3(s * 1.22, deck - 0.6, 1.2), 0.12)
			_beam(raw, c + Vector3(s * 1.38, 0.5, 1.32), c + Vector3(s * 1.22, deck - 0.6, -1.2), 0.12)
		_box(oak, Transform3D(Basis(), c + Vector3(0, deck - 0.2, s * 1.2)), Vector3(3.3, 0.22, 0.22), false)
	for k in 11:
		_box(raw, Transform3D(Basis(), c + Vector3((k - 5) * 0.29, deck, 0)), Vector3(0.27, 0.09, 3.1), false)
	_collision_box(Transform3D(Basis(), c + Vector3(0, deck - 0.1, 0)), Vector3(3.2, 0.3, 3.2))
	for side in 4:   # upright boards, their heads cut uneven, a gap to shoot through on each side
		var b := Basis(Vector3.UP, side * PI * 0.5)
		for k in 11:
			var h := 1.2 if absi(k - 5) > 1 else 0.75
			h += _rng.randf_range(-0.05, 0.05)
			_box(_ym("oak_weathered", Color(0.72, 0.68, 0.63) if k % 2 else Color(0.9, 0.86, 0.8)), Transform3D(b, c + b * Vector3((k - 5) * 0.29, deck + h * 0.5 - 0.12, 1.55)), Vector3(0.275, h, 0.06), false)
		_box(oak, Transform3D(b, c + b * Vector3(0, deck + 0.45, 1.49)), Vector3(3.1, 0.1, 0.07), false)
		_box(oak, Transform3D(b, c + b * Vector3(0, deck + 2.55, 1.12)), Vector3(2.7, 0.18, 0.18), false)
	var apex := c + Vector3(0, deck + 4.0, 0)
	for side in 4:
		var b := Basis(Vector3.UP, side * PI * 0.5)
		var e0 := c + b * Vector3(-1.85, deck + 2.45, 1.85)
		var e1 := c + b * Vector3(1.85, deck + 2.45, 1.85)
		_sheet(_ym("shingles", Color(0.62, 0.6, 0.58)), e0, e1, apex, apex, b * Vector3(0, 0.6, 1))
		_beam(oak, e0, apex, 0.12)
		_beam(oak, e0, e1, 0.1)
	# The ladder on the castle side, the Order's cloth on the field side.
	for s: float in [-0.24, 0.24]:
		_beam(raw, c + Vector3(s, 0, -2.5), c + Vector3(s, deck + 0.7, -1.62), 0.08)
	for k in 14:
		_box(raw, Transform3D(Basis(), (c + Vector3(0, 0.1, -2.48)).lerp(c + Vector3(0, deck + 0.6, -1.64), (k + 0.5) / 14.0)), Vector3(0.5, 0.05, 0.05), false)
	_put3("white_knights/WK02", Transform3D(Basis(), c + Vector3(0, deck + 0.35, 1.66)), false)
	_lamp_at(c + Vector3(0.0, deck + 2.3, 0.0), 2.6, 12.0)


# ---- engines ---------------------------------------------------------------------------

func _engine(kind: String, x: float, z: float, yaw: float) -> void:
	var at := _at(x, z)
	if kind == "trebuchet":
		_trebuchet(at)
		return
	var b := Basis(Vector3.UP, deg_to_rad(yaw) + PI)   # +z is where it shoots
	for w: Array in L.WALLS:   # on a wall walk
		var p := Vector2(x, z)
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) < 1.0:
			_ballista(Vector3(x, w[2], z), b)
			return
	_gun_platform(at, b)
	_ballista(at + Vector3.UP * 1.82 + b * Vector3(-0.98, 0, 0.6), b)   # to one side: a crossbowman stands in the middle


## The platform a ballista stands on (4 x 4 m, 1.8 m high, solid already): a crib of logs filled with earth, a plank
## deck, a breast-high screen of hurdles in front with the gap it shoots through, steps up at the back.
func _gun_platform(at: Vector3, b: Basis) -> void:
	var bark := [_ym("oak_weathered", Color(0.8, 0.76, 0.7)), _ym("oak_stained")]
	for l in 5:
		for s: float in [-1.0, 1.0]:
			var y := 0.16 + l * 0.33
			var m: Material = bark[(l + int(s > 0.0)) % 2]
			if l % 2 == 0:
				_tube(m, at + b * Vector3(-2.25, y, s * 1.86), at + b * Vector3(2.25, y, s * 1.86), 0.175, 8)
				_tube(m, at + b * Vector3(s * 1.86, y + 0.17, -2.15), at + b * Vector3(s * 1.86, y + 0.17, 2.15), 0.17, 8)
			else:
				_tube(m, at + b * Vector3(-2.15, y, s * 1.86), at + b * Vector3(2.15, y, s * 1.86), 0.165, 8)
				_tube(m, at + b * Vector3(s * 1.86, y + 0.17, -2.25), at + b * Vector3(s * 1.86, y + 0.17, 2.25), 0.165, 8)
	_box(_ym("goods_mud"), Transform3D(b, at + Vector3.UP * 0.83), Vector3(3.6, 1.66, 3.6), false)
	for k in 14:
		_box(_ym("oak_weathered", Color(0.72, 0.68, 0.62) if k % 3 else Color(0.92, 0.88, 0.8)), Transform3D(b, at + b * Vector3((k - 6.5) * 0.31, 1.77, 0)), Vector3(0.295, 0.09, 4.3), false)
	_box(_ym("wicker", WATTLE), Transform3D(b, at + b * Vector3(1.0, 2.25, 2.08)), Vector3(2.0, 0.95, 0.1), false)   # a hurdle before the crew
	for q: float in [0.05, 1.0, 1.95]:
		_box(_ym("oak_stained"), Transform3D(b, at + b * Vector3(q, 2.2, 2.0)), Vector3(0.09, 1.25, 0.09), false)
	for k in 5:   # steps at the back
		_box(_ym("oak_weathered"), Transform3D(b, at + b * Vector3(1.2, 0.25 + k * 0.33, -2.95 + k * 0.17)), Vector3(0.8, 0.07, 0.3), k % 2 == 0)
	for s: float in [0.78, 1.62]:
		_beam(_ym("oak_stained"), at + b * Vector3(s, -0.05, -3.2), at + b * Vector3(s, 1.8, -2.15), 0.1)


## A great crossbow on a post: twin skeins of rope in an iron-bound frame, two arms drawn back, the slide with a bolt on
## it, the winch behind. Shoots along b's +z; `at` is its foot.
func _ballista(at: Vector3, b: Basis) -> void:
	var oak := _ym("oak_stained", Color(1.05, 0.95, 0.85))
	var raw := _ym("oak_weathered")
	var up := 1.12
	_frustum(oak, at, 0.17, 0.14, up - 0.1, 8, b)
	for k in 4:
		var d := Vector3(cos(k * PI * 0.5 + PI * 0.25), 0, sin(k * PI * 0.5 + PI * 0.25))
		_beam(oak, at + b * (d * 0.85 + Vector3.UP * 0.06), at + b * Vector3(0, 0.75, 0), 0.12)
	var t := Transform3D(b * Basis(Vector3.RIGHT, -0.07), at + Vector3.UP * up)   # its nose a little up
	_box(oak, t * Transform3D(Basis(), Vector3(0, 0.05, -0.35)), Vector3(0.26, 0.22, 2.9), false)
	_box(raw, t * Transform3D(Basis(), Vector3(0, 0.18, -0.2)), Vector3(0.12, 0.06, 2.5), false)
	for y: float in [-0.2, 0.62]:
		_box(oak, t * Transform3D(Basis(), Vector3(0, y, 0.85)), Vector3(1.5, 0.13, 0.3), false)
		_box(IRON, t * Transform3D(Basis(), Vector3(0, y, 1.01)), Vector3(1.44, 0.07, 0.02), false)
	for s: float in [-1.0, 1.0]:
		for q: float in [0.24, 0.68]:
			_box(oak, t * Transform3D(Basis(), Vector3(s * q, 0.21, 0.85)), Vector3(0.12, 0.72, 0.28), false)
			_box(IRON, t * Transform3D(Basis(), Vector3(s * q, 0.21, 1.0)), Vector3(0.07, 0.72, 0.02), false)
		_frustum(_ym("rope"), t * Vector3(s * 0.46, -0.14, 0.85), 0.11, 0.11, 0.7, 9, t.basis)
		_frustum(IRON, t * Vector3(s * 0.46, 0.68, 0.85), 0.13, 0.13, 0.07, 9, t.basis, true)
		var tip := t * Vector3(s * 1.5, 0.21, 0.25)
		_beam(oak, t * Vector3(s * 0.4, 0.21, 0.88), tip, 0.095)
		_tube(_ym("rope"), tip, t * Vector3(0, 0.22, -0.75), 0.014, 4)
	# The bolt, as long as a man, its head past the frame.
	_tube(raw, t * Vector3(0, 0.25, -0.7), t * Vector3(0, 0.25, 1.15), 0.032, 6)
	_frustum(IRON, t * Vector3(0, 0.25, 1.13), 0.06, 0.0, 0.3, 4, t.basis * Basis(Vector3.RIGHT, PI * 0.5))
	for k in 3:
		_box(RED, t * Transform3D(Basis(Vector3.BACK, k * TAU / 3.0), Vector3(0, 0.25, -0.5)), Vector3(0.012, 0.17, 0.32), false)
	_tube(oak, t * Vector3(-0.42, 0.06, -1.55), t * Vector3(0.42, 0.06, -1.55), 0.09, 8)
	for s: float in [-1.0, 1.0]:
		for k in 2:
			_beam(raw, t * Vector3(s * 0.44, 0.06 - 0.3 * cos(k * 1.57), -1.55 - 0.3 * sin(k * 1.57)), t * Vector3(s * 0.44, 0.06 + 0.3 * cos(k * 1.57), -1.55 + 0.3 * sin(k * 1.57)), 0.045)


## A counterweight trebuchet after its shot: the great box of stone hanging low in front, the long arm standing up over
## the field with its sling. Faces south. castle_works holds its two uprights solid (x -1.6 and 1.6).
func _trebuchet(at: Vector3) -> void:
	var oak := _ym("oak_stained")
	var raw := _ym("oak_weathered", Color(0.85, 0.8, 0.74))
	var axle := 6.1
	for s: float in [-1.0, 1.0]:
		var x := s * 1.6
		_box(oak, Transform3D(Basis(), at + Vector3(x, 0.22, 0)), Vector3(0.46, 0.46, 8.0), true)
		_box(oak, Transform3D(Basis(), at + Vector3(x, axle * 0.5, 0)), Vector3(0.36, axle, 0.36), false)
		for q: float in [-1.0, 1.0]:
			_beam(oak, at + Vector3(x, 0.35, q * 3.2), at + Vector3(x, axle - 0.1, q * 0.2), 0.32, true)
			_beam(raw, at + Vector3(x, 0.4, q * 1.5), at + Vector3(x, 3.3, q * 1.42), 0.2)
			_beam(raw, at + Vector3(s * 3.1, 0.2, q * 0.6), at + Vector3(x, 4.1, q * 0.3), 0.22)   # props out to the side
		_box(raw, Transform3D(Basis(), at + Vector3(x, 3.25, 0)), Vector3(0.24, 0.24, 3.1), false)
		_box(oak, Transform3D(Basis(), at + Vector3(s * 2.35, 0.16, 0)), Vector3(1.9, 0.3, 1.7), false)
		_box(IRON, Transform3D(Basis(), at + Vector3(x, axle, 0)), Vector3(0.5, 0.42, 0.62), false)
		_box(IRON, Transform3D(Basis(), at + Vector3(x, 0.24, 0)), Vector3(0.5, 0.5, 0.16), false)
	for q: float in [-3.7, -1.2, 1.2, 3.7]:
		_box(oak, Transform3D(Basis(), at + Vector3(0, 0.22, q)), Vector3(3.3, 0.34, 0.36), false)
	_tube(IRON, at + Vector3(-2.0, axle + 0.05, 0), at + Vector3(2.0, axle + 0.05, 0), 0.11, 8)
	# The arm: up and forward, the short end down behind the box.
	var dir := Vector3(0, 0.93, 0.36).normalized()
	var piv := at + Vector3(0, axle + 0.05, 0)
	var butt := piv - dir * 2.3
	var ab := yaw_basis(dir)
	_frustum(oak, butt, 0.3, 0.13, 10.6, 8, ab, true)
	for k in 9:
		_frustum(_ym("rope") if k % 3 else IRON, butt + dir * (0.5 + k * 0.95), 0.32 - k * 0.0155, 0.317 - k * 0.0155, 0.16, 8, ab)
	# The counterweight box, planked and iron-strapped, full of rubble.
	var box := butt + Vector3(0, -1.35, 0)
	_box(raw, Transform3D(Basis(), box), Vector3(2.3, 1.7, 1.7), false)
	for q: float in [-0.85, 0.0, 0.85]:
		_box(IRON, Transform3D(Basis(), box + Vector3(q, 0, 0)), Vector3(0.13, 1.76, 1.76), false)
	for y: float in [-0.8, 0.0, 0.8]:
		_box(oak, Transform3D(Basis(), box + Vector3(0, y, 0)), Vector3(2.4, 0.16, 1.8), false)
	for k in 9:
		_ellipsoid(_ym("rubble", Color(0.6, 0.6, 0.58)), box + Vector3(((k % 5) - 2) * 0.42, 0.88, (k % 3 - 1) * 0.45), Vector3(0.34, 0.24, 0.3), 6, 4)
	for s: float in [-1.0, 1.0]:
		_beam(IRON, box + Vector3(s * 0.9, 0.8, 0), butt + Vector3(s * 0.2, 0.05, 0), 0.09)
	_collision_box(Transform3D(Basis(), box), Vector3(2.4, 1.8, 1.8))
	# Its sling, hanging from the tip.
	var tip := butt + dir * 10.6
	var pouch := tip + Vector3(0, -3.4, 0.7)
	for s: float in [-0.16, 0.16]:
		_tube(_ym("rope"), tip, pouch + Vector3(s, 0, 0), 0.028, 5)
	_ellipsoid(_ym("leather"), pouch, Vector3(0.24, 0.3, 0.16), 7, 5)
	# The winch at the back that hauls the arm down, its rope slack on the ground.
	_tube(oak, at + Vector3(-1.5, 1.0, -3.4), at + Vector3(1.5, 1.0, -3.4), 0.2, 9)
	_tube(_ym("rope"), at + Vector3(-0.5, 1.0, -3.4), at + Vector3(0.5, 1.0, -3.4), 0.26, 9)
	for s: float in [-1.0, 1.0]:
		_box(oak, Transform3D(Basis(), at + Vector3(s * 1.6, 0.75, -3.4)), Vector3(0.3, 1.1, 0.34), false)
		for k in 3:
			var o := Vector3(0, cos(k * PI / 3.0), sin(k * PI / 3.0)) * 0.95
			_beam(raw, at + Vector3(s * 1.95, 1.0, -3.4) - o, at + Vector3(s * 1.95, 1.0, -3.4) + o, 0.07)
	_collision_box(Transform3D(Basis(), at + Vector3(0, 0.8, -3.4)), Vector3(4.1, 1.6, 0.6))
	_tube(_ym("rope"), at + Vector3(0.2, 1.2, -3.35), at + Vector3(0.35, 0.45, -1.2), 0.03, 5)
	_coil(at + Vector3(0.4, 0.42, -0.9), 0.42)


# ---- tents -----------------------------------------------------------------------------

## A sheet of cloth or earth (a, b, c, d in order), drawn on both sides; `out` is roughly the way it faces.
func _sheet(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	var st := _st(mat, a)
	var n := (b - a).cross(c - a)
	if n.dot(out) < 0.0:
		var t := b
		b = d
		d = t
		n = -n
	n = n.normalized() * 0.02
	_tri(st, a, b, c)
	if not c.is_equal_approx(d):
		_tri(st, a, c, d)
		_tri(st, a - n, d - n, c - n)
	_tri(st, a - n, c - n, b - n)


## A soldiers' ridge tent, open toward `yaw` (0 = south): sagging patched cloth, guy ropes, bedrolls and kit inside.
func _ridge_tent(x: float, z: float, yaw: float, k: int, w := 1.75, h := 2.55, ln := 4.8) -> void:
	var at := _at(x, z)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var cloth := _ym("linen", [Color(0.78, 0.74, 0.66), Color(0.68, 0.64, 0.56), Color(0.85, 0.82, 0.74)][k % 3])
	var oak := _ym("oak_weathered")
	var prof := [Vector2(0, h), Vector2(w * 0.42, h * 0.56), Vector2(w * 0.8, h * 0.22), Vector2(w * 1.02, 0.04)]
	var bays := 4
	for s: float in [-1.0, 1.0]:
		for i in 3:
			for j in bays:
				var zs := [lerpf(-ln, ln, float(j) / bays) * 0.5, lerpf(-ln, ln, float(j + 1) / bays) * 0.5]
				var c: Array = []
				for q: Array in [[i, 0], [i, 1], [i + 1, 1], [i + 1, 0]]:
					var p: Vector2 = prof[q[0]]
					var t: float = float(j + int(q[1])) / bays
					var sag: float = sin(t * PI) * 0.1   # the ridge and the slopes hang between the poles
					c.append(at + b * Vector3(s * (p.x - sag * 0.4), p.y - (sag if q[0] < 2 else 0.0), zs[q[1]]))
				var m: Material = cloth
				if (k * 7 + i * 5 + j * 3 + int(s)) % 17 == 0:
					m = _ym("cloth_burlap", Color(0.7, 0.66, 0.56))   # a patch
				_sheet(m, c[0], c[1], c[2], c[3], b * Vector3(s, 0.6, 0))
		_collision_box(Transform3D(b * Basis(Vector3.BACK, s * atan2(w, h)), at + b * Vector3(s * w * 0.5, h * 0.48, 0)), Vector3(0.12, h * 1.1, ln))
		for j in 3:   # guys and pegs
			var zz := (j - 1) * ln * 0.46
			_tube(_ym("rope"), at + b * Vector3(s * w * 0.62, h * 0.38, zz), at + b * Vector3(s * (w + 0.75), 0.02, zz * 1.08), 0.012, 4)
			_box(oak, Transform3D(b * Basis(Vector3.BACK, s * 0.4), at + b * Vector3(s * (w + 0.77), 0.06, zz * 1.08)), Vector3(0.05, 0.26, 0.05), false)
		# The front flap, tied back.
		_sheet(cloth, at + b * Vector3(0.0, h - 0.02, ln * 0.5), at + b * Vector3(s * w * 0.95, 0.06, ln * 0.5), at + b * Vector3(s * (w * 0.98), 0.06, ln * 0.5 + 0.35), at + b * Vector3(s * w * 0.42, h * 0.55, ln * 0.5 + 0.1), b * Vector3(0, 0, 1))
	_sheet(cloth, at + b * Vector3(-w, 0.03, -ln * 0.5), at + b * Vector3(w, 0.03, -ln * 0.5), at + b * Vector3(0, h, -ln * 0.5), at + b * Vector3(0, h, -ln * 0.5), b * Vector3(0, 0, -1))
	_collision_box(Transform3D(b, at + b * Vector3(0, h * 0.35, -ln * 0.5)), Vector3(w * 1.5, h * 0.7, 0.12))
	for q: float in [-1.0, 1.0]:
		_tube(oak, at + b * Vector3(0, -0.1, q * ln * 0.49), at + b * Vector3(0, h + 0.22, q * ln * 0.49), 0.05, 6)
	_collision_box(Transform3D(b, at + b * Vector3(0, h * 0.5, ln * 0.49)), Vector3(0.12, h, 0.12))
	_tube(oak, at + b * Vector3(0, h - 0.03, -ln * 0.5), at + b * Vector3(0, h - 0.03, ln * 0.5), 0.04, 6)
	# Straw, two bedrolls, a kit bundle.
	_box(_ym("straw", Color(0.6, 0.56, 0.44)), Transform3D(b, at + b * Vector3(0, 0.05, -0.2)), Vector3(w * 1.5, 0.08, ln * 0.8), false)
	for s: float in [-1.0, 1.0]:
		var wool := _ym(["cloth_blanket_brown", "cloth_moss", "cloth_blanket_red"][(k + int(s > 0.0)) % 3], Color(0.75, 0.72, 0.68))
		_ellipsoid(wool, at + b * Vector3(s * 0.62, 0.13, -0.25), Vector3(0.36, 0.13, 0.98), 8, 5, b)
		_ellipsoid(_ym("cloth_burlap", Color(0.75, 0.7, 0.62)), at + b * Vector3(s * 0.62, 0.2, -1.3), Vector3(0.3, 0.13, 0.18), 7, 4, b)
	if k % 2 == 0:
		_put3("white_knights/WK05", Transform3D(b * Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, -0.3), at + b * Vector3(w * 0.72, 0.42, ln * 0.5 + 0.55)), false)


## A round pavilion: a ring wall of striped cloth with a red scalloped valance, a tall cone, a door toward the south.
func _pavilion(x: float, z: float, r: float, wall_h: float, cone: float) -> void:
	var at := _at(x, z)
	var ivory := _ym("linen", Color(0.86, 0.83, 0.75))
	var red := _ym("cloth_red", Color(0.62, 0.5, 0.48))
	var gold := _ym("gold_tarnished")
	var n := 16
	var eave := wall_h + 0.08
	var top := at + Vector3.UP * (wall_h + cone)
	for k in n:
		var a0 := TAU * (k - 0.5) / n
		var a1 := TAU * (k + 0.5) / n
		var d0 := Vector3(sin(a0), 0, cos(a0))
		var d1 := Vector3(sin(a1), 0, cos(a1))
		var out := (d0 + d1) * 0.5
		var m: Material = red if k % 4 == 2 else ivory
		if k != 0:
			_sheet(m, at + d0 * r, at + d1 * r, at + d1 * r * 0.97 + Vector3.UP * wall_h, at + d0 * r * 0.97 + Vector3.UP * wall_h, out)
			_collision_box(Transform3D(Basis(Vector3.UP, TAU * k / n), at + out * r + Vector3.UP * wall_h * 0.5), Vector3(TAU * r / n + 0.06, wall_h, 0.12))
		else:   # the door: both cloths gathered back
			for s: float in [-1.0, 1.0]:
				_ellipsoid(ivory, at + (d0 if s < 0.0 else d1) * (r + 0.05) + Vector3.UP * wall_h * 0.5, Vector3(0.13, wall_h * 0.52, 0.17), 7, 6)
		# The cone, hollowed a little by its own weight.
		var e0 := at + d0 * (r + 0.32) + Vector3.UP * eave
		var e1 := at + d1 * (r + 0.32) + Vector3.UP * eave
		var m0 := at + d0 * r * 0.43 + Vector3.UP * (wall_h + cone * 0.5)
		var m1 := at + d1 * r * 0.43 + Vector3.UP * (wall_h + cone * 0.5)
		_sheet(m, e0, e1, m1, m0, out + Vector3.UP * 0.5)
		_sheet(m, m0, m1, top, top, out + Vector3.UP * 0.3)
		var low := (e0 + e1) * 0.5 - Vector3.UP * 0.46
		_sheet(red, e0, e1, e1 - Vector3.UP * 0.26, e0 - Vector3.UP * 0.26, out)
		_sheet(red, e0 - Vector3.UP * 0.26, e1 - Vector3.UP * 0.26, low, low, out)
		_beam(gold, e0, e1, 0.05)
		if k % 2 == 0 and k != 0:
			var peg := at + d0 * (r + 1.7)
			_tube(_ym("rope"), e0, Vector3(peg.x, _h(peg.x, peg.z), peg.z), 0.016, 4)
			_box(_ym("oak_weathered"), Transform3D(Basis(Vector3.UP, a0), Vector3(peg.x, _h(peg.x, peg.z) + 0.08, peg.z)), Vector3(0.06, 0.3, 0.06), false)
	_tube(_ym("oak_stained"), at, top + Vector3.UP * 0.5, 0.09, 8)
	_ellipsoid(gold, top + Vector3.UP * 0.45, Vector3(0.14, 0.17, 0.14), 8, 6)
	_put3("white_knights/WK03", Transform3D(Basis(Vector3.UP, 0.5), top + Vector3.UP * 0.55), false)


# ---- small pieces ------------------------------------------------------------------------

## A lantern hanging at a point, and its light.
func _lamp_at(p: Vector3, energy: float, reach: float) -> void:
	_put3("castle_approach/CP17", Transform3D(Basis(), p), false)
	_light(p - Vector3.UP * 0.3, FIRE_COLOR, energy, reach)


## A lantern on a leaning post by a path.
func _lamp_post(x: float, z: float, yaw := 0.0, energy := 2.0) -> void:
	var at := _at(x, z)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var oak := _ym("oak_stained")
	_tube(oak, at - Vector3.UP * 0.3, at + Vector3.UP * 2.7, 0.075, 7)
	_beam(oak, at + Vector3.UP * 2.55, at + b * Vector3(0.7, 2.62, 0), 0.08)
	_beam(oak, at + Vector3.UP * 2.1, at + b * Vector3(0.42, 2.55, 0), 0.06)
	_collision_box(Transform3D(Basis(), at + Vector3.UP * 1.3), Vector3(0.2, 2.6, 0.2))
	_lamp_at(at + b * Vector3(0.62, 2.55, 0), energy, 11.0)


func _coil(at: Vector3, r: float) -> void:
	var m := _ym("rope")
	for l in 3:
		var rr := r - l * 0.05
		for k in 12:
			var a := TAU * k / 12.0
			var q := TAU * (k + 1) / 12.0
			_tube(m, at + Vector3(cos(a) * rr, l * 0.07, sin(a) * rr), at + Vector3(cos(q) * rr, l * 0.07, sin(q) * rr), 0.04, 5)


## A cookfire: the fire, a cauldron over it, log seats, split wood, bowls on the ground.
func _cookfire(x: float, z: float) -> void:
	_scene(O + "vfx/FX09_campfire.scn", x, z)
	_scene(PROP + "camp/CM02_cauldron_tripod.scn", x, z, 20.0)
	_fire_light(_at(x, z, 1.5), 3.6, 16.0)
	for a: float in [0.5, 2.6, 4.4]:
		var p := Vector2(x + cos(a) * 2.5, z + sin(a) * 2.5)
		var d := Vector2(-sin(a), cos(a)) * 0.95
		_tube(_ym("oak_weathered", Color(0.75, 0.7, 0.64)), _at(p.x - d.x, p.y - d.y, 0.2), _at(p.x + d.x, p.y + d.y, 0.2), 0.22, 8)
		_collision_box(Transform3D(Basis(Vector3.UP, -d.angle()), _at(p.x, p.y, 0.2)), Vector3(1.9, 0.42, 0.42))
	_put("blacksmith/BS13", x + 3.0, z - 1.9, 30.0)
	_put("props/DT12", x - 1.2, z - 1.7, 60.0, 0.0, 1.0, false)
	_scene(PROP + "table/TB02_ground_tableware.scn", x + 1.4, z + 1.5, 40.0)


## A shield wall on legs: planks as tall as a man with the Order's shield nailed on, propped from behind. Faces south.
func _pavise(x: float, z: float, yaw := 0.0) -> void:
	var at := _at(x, z)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var lean := b * Basis(Vector3.RIGHT, -0.16)
	for k in 5:
		_box(_ym("oak_weathered", Color(0.7, 0.66, 0.6) if k % 2 else Color(0.88, 0.84, 0.78)), Transform3D(lean, at + lean * Vector3((k - 2) * 0.26, 0.92, 0)), Vector3(0.25, 1.8 + 0.06 * (k % 3), 0.07), false)
	for y: float in [0.45, 1.45]:
		_box(_ym("oak_stained"), Transform3D(lean, at + lean * Vector3(0, y, -0.07)), Vector3(1.3, 0.1, 0.07), false)
	for s: float in [-0.45, 0.45]:
		_beam(_ym("oak_stained"), at + b * Vector3(s, 0, -1.0), at + lean * Vector3(s, 1.45, -0.1), 0.07)
	_put3("white_knights/WK05", Transform3D(lean, at + lean * Vector3(0, 1.05, 0.06)), false)
	_collision_box(Transform3D(b, at + Vector3(0, 0.9, 0)), Vector3(1.3, 1.8, 0.3))


# ---- the places ----------------------------------------------------------------------------

## The road through: the outer checkpoint, standards at each line, lamps to walk by, mud.
func _road() -> void:
	for s: float in [-1.0, 1.0]:
		_put("white_knights/WK04", s * 8.4, 164.0); _put("white_knights/WK04", s * 9.0, 137.6)
		_put("castle_approach/CP08", s * 10.4, 145.4, -s * 90.0)
		_lamp_at(_at(s * 8.5, 145.4, 3.32), 2.4, 12.0)
		_lamp_post(s * 6.6, 172.5, 90.0 - s * 90.0); _lamp_post(s * 6.6, 186.0, 90.0 - s * 90.0)
		_lamp_post(s * 6.4, 121.5, 90.0 - s * 90.0)
	_put("castle_approach/CP09", -6.3, 148.6, 90.0); _put("castle_approach/CP10", 7.4, 149.6, -90.0)
	_put("castle_approach/CP12", 12.9, 143.6, -90.0); _put("castle_approach/CP14", -13.0, 142.6, 40.0)
	_put("castle_approach/CP18", 8.0, 168.0, -12.0)
	_put("castle_approach/CP06", -4.6, 163.6, 0.0)   # one side of the road only: the way stays open
	_put("castle_approach/CP07", 8.8, 161.8, 15.0); _put("castle_approach/CP07", -9.0, 162.2, -12.0)
	for q: Array in [[-1.5, 170.0, 10.0], [2.0, 156.0, 80.0], [-1.0, 140.0, 0.0], [1.4, 124.0, 50.0]]:
		_scene(O + "environment/ENV07_mud_splash_decal.scn", q[0], q[1], q[2])
		_scene(O + "props/DT15_animal_tracks_and_hoofprints.scn", q[0] + 0.8, q[1] + 3.0, q[2])


## West, behind the outer trench: the commander's pavilion with his map table, the officers' tent, the first cookfire.
func _command() -> void:
	_pavilion(-57.0, 140.0, 3.3, 2.15, 2.7)
	var g := _at(-57.0, 139.4)
	_box(_ym("goods_trodden"), Transform3D(Basis(), g + Vector3(0, 0.03, 0.4)), Vector3(4.6, 0.05, 4.4), false)
	_craft_at("early_table", CRAFT.early_table, [2.0, 0.95, 0.78], Transform3D(Basis(), g + Vector3(-1.0, 0, -0.9)))
	_collision_box(Transform3D(Basis(), g + Vector3(-1.0, 0.4, -0.9)), Vector3(2.0, 0.8, 0.95))
	_box(_ym("parchment"), Transform3D(Basis(Vector3.UP, 0.06), g + Vector3(-1.0, 0.8, -0.9)), Vector3(1.35, 0.012, 0.75), false)
	for k in 6:   # counters on the map
		_frustum(RED if k % 2 else _ym("wax"), g + Vector3(-1.45 + k * 0.18, 0.806, -1.05 + 0.14 * (k % 3)), 0.03, 0.025, 0.05, 6)
	_scene(O + "vfx/FX05_candle_cluster.scn", -57.75, 138.35, 0.0, 0.8)
	_light(g + Vector3(0, 1.7, 0.2), Color(1.0, 0.72, 0.42), 2.6, 8.0)
	_put("castle_approach/CP12", -55.0, 138.6, -60.0); _put("white_knights/WK12", -54.7, 140.9, -70.0, 0.0, 1.0, false)
	for s: float in [-1.0, 1.0]:
		_put("white_knights/WK04", -57.0 + s * 2.9, 144.1)
	_ridge_tent(-36.5, 140.3, 0.0, 2, 2.0, 2.9, 5.0)
	_put("castle_approach/CP13", -39.6, 142.8, 0.0); _put("castle_approach/CP11", -33.4, 142.8, 0.0)
	_cookfire(-46.0, 140.4)
	_put("stable/ST08", -49.6, 137.6); _put("castle_approach/CP14", -42.4, 137.6, 90.0)
	_put("market/MK08", -43.6, 143.6, 20.0)
	_lamp_post(-51.8, 144.2, 0.0)
	# The sentries' fire in the trench.
	_scene(PROP + "lighting/LT01_fire_basket.scn", -51.0, 153.0)
	_fire_light(_at(-51.0, 153.0, 1.4), 2.2, 9.0)


## Rows of soldiers' tents both sides, a lane in front of them, a second cookfire in the east.
func _sleeping_lines() -> void:
	for k in 4:
		_ridge_tent(-69.5 - k * 6.2, 140.0 + 0.5 * (k % 2), [2.0, -4.0, 3.0, -2.0][k], k)
		_ridge_tent(50.5 + k * 6.2, 140.1 + 0.4 * (k % 2), [-3.0, 2.0, -1.0, 4.0][k], k + 1)
	_cookfire(42.0, 141.2)
	_put("castle_approach/CP11", -66.2, 143.4); _put("castle_approach/CP13", -78.6, 143.6); _put("castle_approach/CP10", -72.6, 144.0)
	_put("castle_approach/CP11", 59.8, 143.4); _put("castle_approach/CP15", 47.0, 137.6, 10.0); _put("castle_approach/CP10", 53.8, 144.0)
	_put("castle_approach/CP13", 72.6, 143.6)
	_lamp_post(-75.0, 144.6); _lamp_post(-91.4, 143.0); _lamp_post(56.6, 144.6); _lamp_post(73.8, 137.4)
	# Washing on a line, a bench of armour being mended, the barber-surgeon's table.
	_put("cottages/CO08", -99.5, 140.6, 80.0)
	_put("blacksmith/BS08", 77.4, 137.2); _put("blacksmith/BS03", 79.6, 138.8, 30.0); _grindstone(82.4, 138.2, 20.0)
	_scene(PROP + "camp/CM04_pack_pile.scn", -63.6, 137.6, 40.0); _scene(PROP + "camp/CM04_pack_pile.scn", 65.8, 137.4, 200.0)
	_put("cottages/CO08", 87.6, 141.0, 85.0)


## Between the inner palisade and trench: shields and bolts for the crossbowmen, covered stores at the two ends.
func _bow_line() -> void:
	for s: float in [-1.0, 1.0]:
		for k in 5:
			_pavise(s * (12.6 + k * 2.7), 122.5 + 0.25 * (k % 2), -s * 3.0 * k)
		_bolts(s * 34.6, 126.6, 90.0); _bolts(s * 34.6, 124.0, 80.0)
		_put("castle_approach/CP12", s * 28.0, 130.6); _put("castle_approach/CP11", s * 22.0, 133.0)
		_bolts(s * 84.6, 120.6 + 1.6, 70.0)
		for k in 3:
			_pavise(s * (44.0 + k * 3.0), 122.4, 0.0)
		_lamp_post(s * 40.0, 131.6); _lamp_post(s * 73.0, 131.6)
		# Stores under shingles: sacks and barrels, spare timber.
		var x := s * 112.0
		var g := _shed(_r(x - 4.5, 124.0, x + 4.5, 130.0), 2.8, _ym("shingles", Color(0.66, 0.66, 0.66)), "n", 1)
		for k in 6:
			_barrel_at(Vector3(x - 3.2 + (k % 3) * 1.0, g, 125.2 + int(k / 3.0) * 1.0), 0.42, 1.05)
		_collision_box(Transform3D(Basis(), Vector3(x - 2.2, g + 0.5, 125.7)), Vector3(3.0, 1.05, 2.0))
		for l in 3:
			for k in 4 - l:
				_ellipsoid(_ym("cloth_burlap", Color(0.72, 0.68, 0.6)), Vector3(x + 0.8 + k * 0.85 + l * 0.42, g + 0.2 + l * 0.36, 125.4), Vector3(0.48, 0.24, 0.42), 7, 4, Basis(Vector3.UP, 0.3 * (k + l)))
		_collision_box(Transform3D(Basis(), Vector3(x + 2.1, g + 0.5, 125.4)), Vector3(3.4, 1.0, 0.9))
		_put("castle_approach/CP15", x + 2.6, 128.0, 12.0)
		_lamp_at(Vector3(x, g + 2.6, 128.6), 2.2, 10.0)
		_put("carpenter/CR07", x - s * 8.0, 126.6, 85.0)
	_put("carpenter/CR11", 21.5, 114.0, 80.0)


## The west field: the crews' ground round the first trebuchet. Shot, spare beams, the crane, a carpenter's shed.
func _engine_yard() -> void:
	_shot(-69.6, 173.6, 5); _shot(-69.6, 177.0, 4); _shot(-57.4, 178.4, 4)
	_crane(-56.0, 183.0, 200.0, 5.6, 2.4, 1.4)
	_shot(-58.4, 185.0, 3)
	_put("carpenter/CR16", -53.2, 173.6, 10.0); _put("carpenter/CR07", -51.6, 178.4, 85.0); _put("carpenter/CR08", -70.2, 184.0, 5.0)
	_coil(_at(-66.6, 180.6, 0.05), 0.5); _coil(_at(-59.6, 175.2, 0.05), 0.42)
	_shed(_r(-86.0, 176.0, -78.0, 181.6), 2.8, _ym("thatch", Color(0.6, 0.56, 0.48)), "s", 1)
	_put("carpenter/CR02", -83.8, 178.0); _put("blacksmith/BS09", -80.0, 179.8, 200.0); _put("carpenter/CR10", -82.0, 177.2, 0.0, 0.02, 1.0, false)
	_lamp_at(_at(-82.0, 177.0, 2.6), 2.4, 11.0)
	_put("carpenter/CR03", -76.0, 176.4, 25.0); _grindstone(-76.4, 180.6, 80.0); _put("carpenter/CR12", -87.8, 178.6, 80.0)
	_lamp_post(-60.4, 168.0, 180.0, 2.6); _lamp_post(-72.0, 170.4, 0.0, 2.6)
	_ridge_tent(-38.5, 171.4, 75.0, 0); _ridge_tent(-39.5, 178.6, 82.0, 1)
	_ridge_tent(-92.6, 170.6, 95.0, 4); _ridge_tent(-93.4, 164.8, 88.0, 5)
	_cookfire(-85.4, 168.4)
	# East: the second engine.
	_shot(70.0, 183.6, 5); _shot(56.8, 183.0, 4); _shot(56.8, 179.6, 3)
	_put("carpenter/CR16", 53.6, 186.6, 80.0); _put("carpenter/CR08", 71.6, 187.4, 5.0); _coil(_at(67.2, 185.2, 0.05), 0.5)
	_lamp_post(69.4, 178.8, 180.0, 2.6); _lamp_post(56.0, 176.6, 0.0, 2.6)


## East, by the shrine track: the picket rope, hay and water, saddles, the dogs' kennels under the palisade.
func _horse_lines() -> void:
	var oak := _ym("oak_stained")
	var rope := _ym("rope")
	for k in 4:
		var p := _at(78.0 + k * 5.2, 164.6)
		_tube(oak, p - Vector3.UP * 0.3, p + Vector3.UP * 1.5, 0.09, 7)
		_collision_box(Transform3D(Basis(), p + Vector3.UP * 0.7), Vector3(0.24, 1.6, 0.24))
		if k < 3:
			var q := _at(78.0 + (k + 1) * 5.2, 164.6)
			var m := (p + q) * 0.5 + Vector3.UP * 1.15
			_tube(rope, p + Vector3.UP * 1.35, m, 0.025, 5); _tube(rope, m, q + Vector3.UP * 1.35, 0.025, 5)
			for s: float in [-1.0, 1.0]:   # halter ropes left hanging
				_tube(rope, m + Vector3(s, 0.05, 0), m + Vector3(s * 1.1, -1.0, 0.2), 0.016, 4)
			_put("stable/ST05", 80.6 + k * 5.2, 163.4, k * 70.0, 0.0, 1.0, false)
	_put("stable/ST08", 82.0, 167.4); _put("stable/ST06", 91.0, 162.4); _put("stable/ST26", 98.6, 164.0, 20.0)
	_put("stable/ST15", 76.0, 162.6, 30.0); _put("stable/ST17", 79.0, 162.2, 0.0, 0.0, 1.0, false); _put("stable/ST21", 100.4, 168.4)
	_put("stable/ST23", 96.6, 168.0, 50.0)
	_lamp_post(88.4, 168.0, 0.0, 2.4)
	for x: float in [80.0, 92.6]:   # kennels
		var c := _at(x, 158.0)
		for s: float in [-1.0, 1.0]:
			_box(_ym("oak_weathered"), Transform3D(Basis(), c + Vector3(s * 0.75, 0.45, 0)), Vector3(0.08, 0.9, 1.5), true)
			_sheet(_ym("shingles", Color(0.6, 0.58, 0.56)), c + Vector3(s * 0.95, 0.82, -0.85), c + Vector3(s * 0.95, 0.82, 0.85), c + Vector3(0, 1.4, 0.85), c + Vector3(0, 1.4, -0.85), Vector3(s, 1, 0))
		_box(_ym("oak_weathered"), Transform3D(Basis(), c + Vector3(0, 0.5, 0.75)), Vector3(1.5, 1.0, 0.08), true)
		_box(_ym("straw", Color(0.6, 0.55, 0.42)), Transform3D(Basis(), c + Vector3(0, 0.05, -0.2)), Vector3(1.6, 0.1, 1.9), false)
		_tube(IRON, c + Vector3(0.9, 0.5, -0.7), c + Vector3(1.8, 0.03, -1.0), 0.02, 4)
	_ridge_tent(84.4, 187.0, 10.0, 3)


## The wagons either side of the arrival (cover, solid already): stores in one row, arms in the other, and the unloading.
func _wagon_park() -> void:
	_wagons(-30.0, 186.0, 0.0, 14.0, "supply")
	_wagons(30.0, 140.0, 0.0, 12.0, "arms")
	_put("castle_approach/CP15", -20.4, 183.0, 20.0); _put("castle_approach/CP14", -23.0, 182.4, -15.0)
	_put("market/MK08", -26.0, 183.4); _put("castle_approach/CP16", -34.0, 183.4)
	_lamp_post(-20.6, 187.6, 180.0)
	_put("carpenter/CR12", 23.0, 143.0, 30.0); _put("props/DT19", 27.6, 143.4, 10.0, 0.0, 1.0, false)
	_lamp_post(22.2, 141.0, 0.0)
	# On the east verge: a store stack by the road, sheeted against the rain.
	var c := _at(20.0, 184.0)
	for k in 3:
		_craft_at("crate", CRAFT.crate_of, [Vector3(1.2, 0.95, 1.1), k % 3], Transform3D(Basis(Vector3.UP, 0.1 * k), c + Vector3((k - 1) * 1.25, 0, 0)))
	_craft_at("crate", CRAFT.crate_of, [Vector3(1.1, 0.8, 1.0), 1], Transform3D(Basis(Vector3.UP, 0.3), c + Vector3(-0.5, 0.95, 0)))
	_collision_box(Transform3D(Basis(), c + Vector3(0, 0.6, 0)), Vector3(3.8, 1.2, 1.1))
	_barrel_at(c + Vector3(2.4, 0, 0.3), 0.4, 1.0); _barrel_at(c + Vector3(2.5, 0, -0.6), 0.4, 1.0)
	_collision_box(Transform3D(Basis(), c + Vector3(2.45, 0.5, -0.15)), Vector3(0.8, 1.0, 1.7))
	_put("castle_approach/CP07", 13.4, 180.0, 80.0)


## East of the arrival: the camp of the men who came last. Tents round a fire, shields set up to dry, spare frises
## stacked by the track, felled timber waiting for the carpenters.
func _east_field() -> void:
	_cookfire(29.0, 178.0)
	_ridge_tent(36.6, 175.6, -70.0, 6); _ridge_tent(37.4, 183.0, -100.0, 7); _ridge_tent(24.6, 171.4, 25.0, 9)
	_put("castle_approach/CP13", 20.4, 176.6, 70.0); _put("castle_approach/CP11", 31.8, 172.2, 10.0)
	_scene(PROP + "camp/CM04_pack_pile.scn", 33.4, 179.6, 120.0)
	_lamp_post(18.4, 170.6, 0.0); _lamp_post(43.4, 172.6, 180.0)
	_put("white_knights/WK04", 27.4, 184.0)
	# North of the track.
	for k in 3:
		_put("castle_approach/CP07", 31.0 + k * 3.4, 163.4, 90.0 + k * 6.0)
	_put("carpenter/CR08", 46.6, 164.2, 0.0); _put("carpenter/CR07", 52.0, 164.6, 85.0); _put("carpenter/CR11", 24.4, 163.4, 100.0)
	for k in 3:
		_pavise(44.0 + k * 1.7, 178.6 + 0.4 * k, -14.0)
	_put("carpenter/CR12", 47.0, 184.4, 40.0)
