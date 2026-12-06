extends Node3D
## The quarry's workings that tell it was dug by people, built from QuarryKit: mixed stacks of
## dressed blocks on bearers, blocks half cut out of the terrace faces, a lashed shear-legs crane
## with windlass and block-and-fall on the high bench, and (Gullet art overhaul, area 1) the
## logging-and-mining supplies: spoil heaps, a worn plank cart way with churned ruts, a stone-lipped
## drainage gutter, wooden carts, a barrow, a stone-sledge, a tool rack, hand tools, buckets and
## timber props waiting to be set. Positions are world x, z; heights come from the terrain.
## Everything stays clear of the walk lines (the ladder to the adit mouth, Mill Lane's end to the
## mouth), the 5 m circles round the QuarryFloor and QuarryDeep spawns and the adit apron.

@export var terrain: SculptedTerrain

## Stacks of dressed blocks: [x, z, yaw degrees, variant].
const STACKS := [[-137.0, -107.2, 0.0, 0], [-155.0, -105.8, -6.0, 1], [-133.5, -92.5, 70.0, 2]]
## Blocks still half in the face: [x, z, yaw].
const HALF_CUT := [[-160.0, -107.6, 0.0], [-151.5, -107.7, 3.0], [-147.0, -107.5, -4.0], [-169.6, -108.0, 90.0]]
## The shear-legs crane on the high bench, leaning out over the floor: [x, z, yaw].
const CRANE := [-158.0, -114.4, 0.0]
## Spoil heaps: [x, z, yaw degrees, variant].
const SPOIL := [[-165.0, -89.2, 30.0, 0], [-131.5, -104.4, 200.0, 2], [-130.8, -88.5, 100.0, 1]]
## The cart way's ends: the adit apron and Mill Lane's end. Planks only outside the spawn circle.
const WAY := [Vector2(-167.6, -98.0), Vector2(-161.0, -95.6), Vector2(-153.5, -95.9), Vector2(-141.0, -98.6)]
const SPAWN_FLOOR := Vector2(-148.0, -98.0)
## The drainage gutter: from the mouth apron, east, with a mud pool at its end.
const GUTTER_FROM := Vector2(-167.0, -92.4)
const GUTTER_PIECES := 7


func _ready() -> void:
	_build.call_deferred()


func _build() -> void:
	if terrain == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	for s: Array in STACKS:
		var base := _ground(s[0], s[1])
		var yaw := deg_to_rad(float(s[2]))
		_put("stack_cut", int(s[3]), base + Vector3(0, -0.03, 0), yaw, true)
		if int(s[3]) != 2:
			_block("block_broken", rng.randi() % 4, base + Vector3(2.9, 0, 1.6).rotated(Vector3.UP, yaw), rng.randf() * TAU, null)
	var body := StaticBody3D.new()
	add_child(body)
	for h: Array in HALF_CUT:
		# Sits on the floor, its back buried in the terrace face behind it.
		var hx: float = h[0]
		var hz: float = h[1]
		var floor_y := terrain.height_at(hx + sin(deg_to_rad(float(h[2]))) * 1.2, hz + cos(deg_to_rad(float(h[2]))) * 1.2)
		_block("block", rng.randi() % 4, Vector3(hx, floor_y - 0.05, hz), deg_to_rad(float(h[2])), body)
	# A wedge, beetle and a pick left by the half-cut blocks, where someone stopped mid-split.
	_put("tools", 0, _ground(-149.4, -106.2), 0.3, false)
	_put("tools", 0, _ground(-158.0, -106.0), 2.6, false)
	_crane()
	_supplies()


func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, terrain.height_at(x, z), z)


## One quarry-kit piece at a world position (y from the caller), `yaw` radians.
func _put(kind: String, variant: int, pos: Vector3, yaw: float, solid: bool, shadows := true) -> void:
	QuarryKit.place(self, QuarryKit.piece(kind, variant), pos - global_position, yaw, solid, shadows)


func _block(kind: String, v: int, pos: Vector3, yaw: float, body: StaticBody3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = QuarryKit.mesh(kind, v)
	mi.position = pos - global_position
	mi.rotation.y = yaw
	add_child(mi)
	if body:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		var box := mi.mesh.get_aabb()
		sh.size = box.size * 0.95
		cs.shape = sh
		cs.position = mi.position + (box.get_center()).rotated(Vector3.UP, yaw)
		cs.rotation.y = yaw
		body.add_child(cs)


## The shear-legs crane, one merged mesh (QuarryKit "crane").
func _crane() -> void:
	_put("crane", 0, _ground(CRANE[0], CRANE[1]), deg_to_rad(float(CRANE[2])), false)


func _supplies() -> void:
	for s: Array in SPOIL:
		_put("spoil", int(s[3]), _ground(s[0], s[1]), deg_to_rad(float(s[2])), false)
	# Cart way and ruts along the line between the adit apron and Mill Lane's end.
	for k in WAY.size() - 1:
		var a: Vector2 = WAY[k]
		var dir: Vector2 = WAY[k + 1] - a
		var yaw := atan2(-dir.y, dir.x)
		var n := int(dir.length() / 2.0)
		for i in n:
			var c := a + dir * ((i + 0.5) / float(n))
			var planks := c.x < -154.5
			_put("runway" if planks else "ruts", i % 3, _ground(c.x, c.y), yaw, false, false)
	# A drainage gutter from the mouth apron, with a plank over it and a mud pool at its end.
	for i in GUTTER_PIECES:
		var c := GUTTER_FROM + Vector2(2.0 * i + 1.0, 0.0)
		_put("gutter", 1 if i == 3 else 0, _ground(c.x, c.y), 0.0, false, false)
	var end := GUTTER_FROM + Vector2(2.0 * GUTTER_PIECES + 1.2, 0.2)
	_put("mudpatch", 0, _ground(end.x, end.y), 0.4, false, false)
	# Wooden carts (no iron rails: a plank way), a hand barrow, a stone-sledge, rack, buckets, props.
	_put("cart", 1, _ground(-157.0, -102.7), PI + 0.14, true)
	_put("cart", 0, _ground(-137.8, -86.4), 0.25, true)
	_put("barrow", 1, _ground(-139.8, -104.0), 0.35, false)
	_put("barrow", 0, _ground(-163.4, -93.6), 2.4, false)
	_put("sledge", 0, _ground(-160.2, -87.6), PI + 0.1, true)
	_put("bucket", 1, _ground(-155.6, -101.7), 0.5, false)
	_put("bucket", 0, _ground(-141.6, -106.6), 1.2, false)
	_put("rack", 0, _ground(-143.6, -110.2), 0.0, true)
	_put("timber_pile", 0, _ground(-143.8, -88.6), 0.12, true)
	_put("timber_pile", 1, _ground(-146.8, -88.2), -0.1, true)
	_put("props_lean", 0, _ground(-140.6, -110.6), 0.0, false)
